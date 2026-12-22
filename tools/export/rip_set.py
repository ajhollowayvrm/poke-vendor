"""Export one set for the rip screen of the iOS app.

Usage: python3 tools/export/rip_set.py <set> [<set> ...]
       python3 tools/export/rip_set.py --first <set> [<set> ...]   (the 1st Edition run, as <set>-1st-edition)

Writes app/PokeVendor/Resources/Sets/<set>.json with:
- the slots of one pack, in pack order (front card first), each with its outcomes and final odds
  (tools/slotmap/odds.py, with the era fallback);
- every print that an outcome can produce, with its market price, its TCGplayer image URL (tools/ppt/cache/),
  its real graded prices for each PSA, CGC, and BGS grade that the app uses, and the eBay sale count of each
  graded price (`gradedSales`). The graded data comes from tools/ppt/cache_ebay/ when that folder has the set
  (a newer pull), else from tools/ppt/cache/. tools/export/fill_graded.py fills the other grades and removes
  `gradedSales`;
- the cost of one pack: the market price of the loose booster pack (tools/ppt/cache/sealed/).

A set with a 1st Edition run (Jungle to Neo Destiny) also has a 1st Edition set file, made with --first: the same
slots, the 1st Edition prints with their 1st Edition prices, and the 1st Edition pack. All image sources show the 1st
Edition scan for these sets, so an Unlimited print whose image has a patch in Resources/destamp.json gets "#destamp" on
its image URL, and the app lays the patch over the stamp (tools/images/destamp.py).

A card with two printings or more (two runs, or Normal and Reverse holo) gets the eBay sales of its own printing
(run_sales). The prices of the two runs keep their order:
1st Edition at or above Unlimited (run_order). A raw price from a played copy is not used (near_mint).

tools/export/catalog.py writes the sealed products.

The rows with no card (Basic Energy, code card) are not exported. The app adds the Basic Energy.
"""
import collections, glob, json, math, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path.insert(0, os.path.join(ROOT, "tools", "slotmap"))
sys.path.insert(0, os.path.join(ROOT, "tools", "ppt"))
import validate as V  # noqa: E402
import odds as O  # noqa: E402
import join as J  # noqa: E402

OUT = os.path.join(ROOT, "app", "PokeVendor", "Resources", "Sets")

# The physical card order of a pack for each era, front card first, as slot kinds. "energy" is the Basic Energy card.
# The pack trick moves every card behind the rare slot from the back to the front, so the rare slot comes last.
# Sources: docs/sets/eras/<era>.md, section "Pack order". The confidence is low before Sun & Moon.
# - Scarlet & Violet, Mega Evolution: 4 commons, 3 uncommons, reverse holo 1, reverse holo 2, rare slot, Energy.
# - Sun & Moon, Sword & Shield: 5 commons, reverse holo, rare slot, Energy, 3 uncommons (trick 4).
# - XY, Black & White, HeartGold & SoulSilver, Diamond & Pearl: 5 commons, reverse holo, rare slot, 3 uncommons (trick 3).
# - Wizards of the Coast: commons, Energy, rare slot, 3 uncommons (trick 3).
# - e-Card: commons, reverse holo, rare slot, 2 uncommons (trick 2; Skyridge has one source for 3).
# - EX: the reverse holo and the rare slot are the last two cards, so the pack needs no trick.
SV_ME = ["common", "uncommon", "extra", "reverse", "rare", "energy"]
SM_SWSH = ["common", "extra", "reverse", "rare", "energy", "uncommon"]
BW_XY = ["common", "extra", "reverse", "rare", "uncommon"]
ERA_ORDERS = {
    "scarlet-violet": SV_ME, "mega-evolution": SV_ME,
    "sun-moon": SM_SWSH, "sword-shield": SM_SWSH,
    "xy": BW_XY, "black-white": BW_XY, "heartgold-soulsilver": BW_XY, "diamond-pearl-platinum": BW_XY,
    "wizards-of-the-coast": ["common", "energy", "extra", "reverse", "rare", "uncommon"],
    "e-card": BW_XY,
    "ex": ["common", "uncommon", "extra", "reverse", "rare"],
}


# A set whose pack order breaks its era order: slot names, front card first. Source: the set file, section "Pack order".
# - 30th Celebration: the Pikachu card comes after the rare slot (docs/sets/30th-celebration.md).
SET_ORDERS = {
    "30th-celebration": ["Common", "Common", "Third card", "Rare slot", "Pikachu", "ENERGY"],
}

# Cards that come as a pair: when a pack draws one card of a pair, the next card of the same slot is the other card.
# - Delta Reign: each Legendary Stadium has a left half and a right half (docs/sets/delta-reign.md).
PAIRED_CARDS = {
    "delta-reign": [(("094/103", "Normal"), ("095/103", "Normal")), (("096/103", "Normal"), ("097/103", "Normal")),
                    (("098/103", "Normal"), ("099/103", "Normal"))],
}


def paired_cards(slug, index):
    out = []
    for a, b in PAIRED_CARDS.get(slug, []):
        if a not in index or b not in index:
            sys.exit(f"{slug}: the pair {a}, {b} names prints that no slot produces")
        out.append([index[a], index[b]])
    return out


def slot_kind(name):
    """The kind of a slot in ERA_ORDERS. A slot with no known kind is "extra"."""
    n = name.lower()
    if name == "ENERGY" or n in ("energy", "basic energy"):
        return "energy"
    if n.startswith("rare") or n in ("holofoil", "confetti holofoil"):
        return "rare"
    if n.startswith("reverse holo"):
        return "reverse"
    if n.startswith("uncommon"):
        return "uncommon"
    if n.startswith("common") or n in ("regular", "card", "base card", "non-holofoil"):
        return "common"
    return "extra"


# A print whose rarity label differs from the card list: (set slug, base number) -> label. The pack odds match on the card
# list rarity (Ultra Rare), so the slots and the odds do not change. Only the label of the print changes.
# The Mega Attack Rare cards of Ascended Heroes (265 to 271) have the Japanese attack text on their front.
RELABEL = {("ascended-heroes", str(n)): "Mega Attack Rare" for n in range(265, 272)}


def print_rarity(slug, card):
    return RELABEL.get((slug, card["num"].split("/")[0].lstrip("0")), card["rarity"])


# Rare pack types that replace the slot map. Sources and confidence: docs/sets/<set>.md (Where an ex can be).
# - A demigod pack puts a card from the pool at each slot in "slots". No card comes twice.
# - A god pack is "cards", front card first. The app shuffles the cards between the first card and the last card.
# The odds are placeholders for balancing. No source gives the odds of a demigod pack, and tcgtalk estimates a
# god pack at 1 in 1,500 to 1 in 4,000 packs.
EEVEELUTION_SIRS = ["144/131", "146/131", "149/131", "150/131", "153/131", "155/131", "156/131", "161/131"]
SPECIAL_PACKS = {
    "prismatic-evolutions": [
        {"kind": "demigod", "odds": 1 / 1500, "slots": ["Reverse holo slot 1", "Reverse holo slot 2", "Rare slot"],
         "rarity": "Special illustration rare"},
        {"kind": "god", "odds": 1 / 2500,
         "cards": [("074/131", "Reverse holo (Master Ball pattern)")] + [(n, "Holo") for n in EEVEELUTION_SIRS]
                  + [("167/131", "Holo")]},
    ],
}


def special_packs(slug, prints, index):
    out = []
    for rule in SPECIAL_PACKS.get(slug, []):
        pack = {"kind": rule["kind"], "odds": round(rule["odds"], 8)}
        if "rarity" in rule:
            pack["slots"] = rule["slots"]
            pack["pool"] = [i for i, p in enumerate(prints) if p["rarity"] == rule["rarity"]]
        else:
            missing = [key for key in rule["cards"] if key not in index]
            if missing:
                sys.exit(f"{slug}: the {rule['kind']} pack names prints that no slot produces: {missing}")
            pack["cards"] = [index[key] for key in rule["cards"]]
        out.append(pack)
    return out


def slot_count(slot, text):
    """The number of cards in a slot. A count like "4 or 5" is a conflict between sources (docs/sets/eras/ex.md,
    Conflicts in the template). The only source that names a set gives 5 commons and 2 uncommons, so the common
    slot takes the larger number and every other slot takes the smaller one. The pack total stays the same."""
    nums = [int(n) for n in re.findall(r"\d+", text)]
    if not nums:
        sys.exit(f"slot {slot}: count {text!r} is not a number")
    return max(nums) if slot == "Common" else min(nums)


# The series name on the wrapper, for each era.
SERIES = {"wizards-of-the-coast": "Wizards of the Coast", "e-card": "e-Card", "ex": "EX", "diamond-pearl-platinum": "Diamond & Pearl",
          "heartgold-soulsilver": "HeartGold & SoulSilver", "black-white": "Black & White", "xy": "XY", "sun-moon": "Sun & Moon",
          "sword-shield": "Sword & Shield", "scarlet-violet": "Scarlet & Violet", "mega-evolution": "Mega Evolution"}


def pack_order(era, slots, has_energy_row, slug=None):
    """Return (order, trick, series). The order uses each slot exactly as often as the slot map says. The trick is
    the number of cards behind the last rare slot, so the rare slot is the last card after the trick. A pack with
    no rare slot, or with the rare slot at the back, has a trick of 0."""
    series = SERIES.get(era, era.replace("-", " ").title() if era else "")
    names = [s["name"] for s in slots for _ in range(s["count"])] + (["ENERGY"] if has_energy_row else [])
    kinds = ERA_ORDERS.get(era)
    if slug in SET_ORDERS:
        order = SET_ORDERS[slug]
        if sorted(order) != sorted(names):
            sys.exit(f"{slug}: SET_ORDERS {order} does not use each slot as often as the slot map {names}")
    elif kinds:
        order = [n for kind in kinds for n in names if slot_kind(n) == kind]
    else:
        order = names
    rares = [i for i, n in enumerate(order) if slot_kind(n) == "rare"]
    trick = len(order) - 1 - rares[-1] if rares else 0
    return order, trick, series


SEALED = os.path.join(ROOT, "tools", "ppt", "cache", "sealed")
EBAY_CACHE = os.path.join(ROOT, "tools", "ppt", "cache_ebay")


def app_grades():
    """The keys of the app (SlabGrade.priceKey): PSA 1 to 10, and CGC and BGS 1 to 10 in steps of 0.5."""
    keys = [f"psa{g}" for g in range(10, 0, -1)]
    for company in ("cgc", "bgs"):
        for i in range(18, -1, -1):
            g = 1 + i * 0.5
            keys.append(company + (str(int(g)) if g == int(g) else str(g).replace(".", "_")))
    return tuple(keys)


GRADES = app_grades()
_EBAY = None


def ebay_of(pc):
    """The eBay data of a PPT card. The newer pull in tools/ppt/cache_ebay wins when it has sales for the card.
    Without them, the older pull in tools/ppt/cache gives the data."""
    global _EBAY
    if _EBAY is None:
        _EBAY = {}
        for f in glob.glob(os.path.join(EBAY_CACHE, "*.json")):
            data = json.load(open(f))
            for c in (data.get("data", []) if isinstance(data, dict) else data):
                if c.get("id") and (c.get("ebay") or {}).get("salesByGrade"):
                    _EBAY[c["id"]] = c["ebay"]
    return _EBAY.get(pc.get("id")) or pc.get("ebay") or {}


def two_runs(pc):
    """True when a PPT card has a 1st Edition printing and a printing that is not 1st Edition."""
    firsts = [J.ppt_print(p)[1] for p in (pc.get("variants") or {})]
    return any(firsts) and not all(firsts)


def ebay_sales(pc, printing=None):
    """The eBay sales by grade of a PPT card. A card with two printings or more gets the sales of `printing`
    (run_sales). The sales of all the printings mix them: a 1st Edition slab sells for about 2x an Unlimited slab, and
    a Reverse holo slab of an old set can sell for 20x a Normal slab (Crystal Guardians Grovyle δ 19, 2026-11-22)."""
    e = ebay_of(pc)
    if printing and two_runs(pc):
        return run_sales(e, printing)
    if printing and len(pc.get("variants") or {}) > 1:
        return run_sales(e, printing, keep=True)
    return e.get("salesByGrade") or {}


def run_sales(e, printing, keep=False):
    """The sales by grade of one printing. eBay lists the sales of some printings in `salesByPrinting`, often of
    one printing only. A printing that is not in the list gets the other sales of each grade: the count and the total
    value of all the sales, minus those of the listed printings. A grade with no other sales has no price. With no
    list, the sales of all the printings stay.

    The two lists do not always cover the same days. Then the difference is not a set of real sales, and the grade
    has no price. The check: the average of the other sales must be between the lowest and the highest sale of all
    the sales. With `keep` (Normal and Reverse holo of one run), such a grade keeps the sales of all the printings, as
    before the split, so the Normal print keeps a real price."""
    every = e.get("salesByGrade") or {}
    listed = e.get("salesByPrinting") or {}
    if printing in listed:
        return listed[printing].get("salesByGrade") or {}
    if not listed:
        return every
    out = {}
    for g, a in every.items():
        others = [(v.get("salesByGrade") or {}).get(g) or {} for v in listed.values()]
        count = (a.get("count") or 0) - sum(o.get("count") or 0 for o in others)
        total = (a.get("totalValue") or 0) - sum(o.get("totalValue") or 0 for o in others)
        average = total / count if count >= 1 and total > 0 else -1
        if (a.get("minPrice") or 0) <= average <= (a.get("maxPrice") or math.inf):
            out[g] = {"averagePrice": average, "count": count}
        elif keep:
            out[g] = a
    return out


def ppt_matches(slug, cards):
    """Return {card number: [PPT cards]} with the match order of tools/ppt/join.py. When the set has one TCGCSV group
    for each card list part, a card matches only inside the group of its part."""
    groups = J.ppt_groups(slug)
    ids = J.TCGDEX_MAP.get(slug, [])
    t = open(os.path.join(ROOT, "docs", "sets", f"{slug}.md")).read()
    parts = [l[4:].strip() for l in (V.section(t, "Card list") or "").splitlines() if l.startswith("### ")] or ["main"]
    scoped = len(groups) == len(parts) > 1
    by_ext, by_num, by_name, by_pid = (collections.defaultdict(list) for _ in range(4))
    for gi, (gid, data) in enumerate(groups):
        scope = gi if scoped else 0
        for pc in data:
            pc["_group"] = gid
            if pc.get("externalCatalogId"):
                by_ext[pc["externalCatalogId"]].append(pc)
            if pc.get("tcgPlayerId"):
                by_pid[int(pc["tcgPlayerId"])].append(pc)
            by_num[(scope, J.num_key(pc.get("cardNumber")))].append(pc)
            by_name[(scope, J.norm_name(pc.get("name")))].append(pc)
    out = {}
    for c in cards:
        pi = parts.index(c["part"]) if c.get("part") in parts else 0
        sid = ids[pi] if pi < len(ids) else (ids[0] if ids else "")
        scope = pi if scoped else 0
        local = c["num"].split("/")[0].split(" ")[-1]
        pid = J.PRODUCT_IDS.get(sid, {}).get(local)
        if pid:
            out[c["num"]] = list(by_pid.get(pid, []))
            continue
        m = list(by_ext.get(f"{ids[0]}-{local}", [])) if ids else []
        if not m:
            m = list(by_num.get((scope, J.num_key(local)), []))
        if not m:
            cand = by_name.get((scope, J.norm_name(c["name"])), [])
            base = [x for x in cand if "(" not in (x.get("name") or "")]
            m = cand if len(base) == 1 else []
        out[c["num"]] = m
    return out


def graded(pc, printing=None):
    """Return ({grade key: price}, {grade key: sale count}) for the grades with sales."""
    return graded_from_sales(ebay_sales(pc, printing))


def graded_from_sales(sales):
    """Return ({grade key: price}, {grade key: sale count}) for a salesByGrade map."""
    prices, counts = {}, {}
    for g in GRADES:
        s = sales.get(g) or {}
        p = (s.get("smartMarketPrice") or {}).get("price") or s.get("medianPrice") or s.get("averagePrice")
        if p:
            prices[g] = round(p, 2)
            counts[g] = s.get("count") or 1
    return prices, counts


def near_mint(v):
    """True when the market price of a PPT printing comes from Near Mint sales. PPT uses a played condition (Lightly
    Played to Damaged) when the printing has no Near Mint sales. A played price is not the price of the card in the
    app, so the print gets no raw price, and tools/export/fill_graded.py estimates one from its graded prices."""
    return (v.get("conditionUsed") or "Near Mint").startswith("Near Mint")


def price_print(matches, variant, run=None):
    """Return (market price, graded prices, graded sale counts, image URL) for one print of a card. `run` True or
    False asks for the 1st Edition or the Unlimited printing of the print, in place of the run of `variant`."""
    kind, first, _, _ = J.list_print(variant)
    if run is not None:
        first = run
    pat = J.pattern_of(variant)
    for pc in matches:
        if (J.pattern_of(pc.get("name")) or None) != pat:
            continue
        for printing, v in (pc.get("variants") or {}).items():
            pk, pfirst = J.ppt_print(printing)
            if pat and pk == "Holo" and kind == "Reverse holo":
                pk = "Reverse holo"
            if pk == kind and pfirst == first:
                prices, counts = graded(pc, printing)
                market = v.get("marketPrice") if near_mint(v) else None
                return market, prices, counts, pc.get("imageCdnUrl800") or pc.get("imageUrl")
    return None, {}, {}, None


def run_order(price, other, first):
    """Apply the order of the two print runs to the prices of one print. `price` is the result of price_print for
    this run, and `other` is the result for the other run. The 1st Edition run was far smaller, so a 1st Edition
    price is never below the Unlimited price of the same print at the same grade or a lower grade (of the same
    grading company). When two real prices break this order, the price with fewer sales becomes missing, and
    tools/export/fill_graded.py estimates it. On a tie, and for the raw price (it has no sale count), the 1st Edition
    price becomes missing."""
    market, grades, counts, image = price
    o_market, o_grades, o_counts, _ = other
    if first and market and o_market and market < o_market:
        market = None

    def broken(g, p, h, o):
        """True when this price p at grade key g and the other price o at grade key h break the order."""
        if company_of(g) != company_of(h):
            return False
        if first:
            return grade_of(h) <= grade_of(g) and p < o
        return grade_of(h) >= grade_of(g) and p > o

    grades, counts = dict(grades), dict(counts)
    for g, p in list(grades.items()):
        mine = counts.get(g, 1)
        for h, o in o_grades.items():
            theirs = o_counts.get(h, 1)
            if broken(g, p, h, o) and (mine < theirs or (mine == theirs and first)):
                del grades[g]
                counts.pop(g, None)
                break
    return market, grades, counts, image


def company_of(key):
    """The grading company of a grade key: "psa9" -> "psa"."""
    return re.match(r"[a-z]+", key).group(0)


def grade_of(key):
    """The grade of a grade key: "cgc9_5" -> 9.5."""
    return float(key[len(company_of(key)):].replace("_", "."))


def pack_cost(slug, first=False):
    """The market price of a plain loose booster pack: the cheapest one that is not sleeved or a bundle. `first` picks
    the 1st Edition pack, else a pack that is not 1st Edition."""
    groups = {str(g) for g in J.TCGCSV_MAP.get(slug, [])}
    skip = re.compile(r"Sleeved|Art Bundle|Blister|Bundle|Box|Case|Set of|Display" + ("" if first else r"|1st Edition"), re.I)
    best = None
    for f in glob.glob(os.path.join(SEALED, "*.json")):
        if os.path.basename(f)[:-5] not in groups:
            continue
        data = json.load(open(f))
        for p in (data.get("data", []) if isinstance(data, dict) else data):
            name = p.get("name", "")
            if "Booster Pack" in name and not skip.search(name) and p.get("unopenedPrice") and (not first or "1st Edition" in name):
                if best is None or p["unopenedPrice"] < best[0]:
                    best = (p["unopenedPrice"], p.get("imageCdnUrl800") or p.get("imageUrl"))
    return best or (None, None)


def pack_image(slug, first=False):
    """The image of a booster pack of the set from the TCGCSV product list, for a set whose pack has no price. A set
    that was never sold in packs (Southern Islands) has none."""
    for gid in J.TCGCSV_MAP.get(slug, []):
        path = os.path.join(ROOT, "tools", "cardlist", "cache", "tcgcsv", f"{gid}-products.json")
        if not os.path.exists(path):
            continue
        for p in json.load(open(path)).get("results", []):
            name = p.get("name", "")
            if re.search(r"Booster Pack|Pack\b", name) and not re.search(r"Box|Case|Display|Blister|Sleeved|Bundle|Code Card|Sampling", name) \
                    and ("1st Edition" in name) == first:
                return f"https://tcgplayer-cdn.tcgplayer.com/product/{p['productId']}_in_800x800.jpg"
    return None


DESTAMP = os.path.join(ROOT, "app", "PokeVendor", "Resources", "destamp.json")
MISSING_PHOTOS = os.path.join(ROOT, "tools", "images", "missing_photos.json")


def borrow_photos(prints):
    """A pattern print with no photo at TCGplayer (tools/images/check_photos.py) shows the photo of another print of the
    same card: the plain reverse holo first."""
    if not os.path.exists(MISSING_PHOTOS):
        return
    missing = set(json.load(open(MISSING_PHOTOS)))

    def has_photo(p):
        m = re.search(r"/product/(\d+)_", p["image"] or "")
        return bool(p["image"]) and not (m and m.group(1) in missing)

    for p in prints:
        if p["image"] and not has_photo(p):
            same = [q for q in prints if q["num"] == p["num"] and has_photo(q)]
            same.sort(key=lambda q: q["variant"] != "Reverse holo")
            if same:
                p["image"] = same[0]["image"]


def destamped(image, patches):
    """The image URL of an Unlimited print: with "#destamp" when its 1st Edition stamp has a patch."""
    m = re.search(r"/product/(\d+)_", image or "")
    return f"{image}#destamp" if m and m.group(1) in patches else image


def export(slug, first=False):
    sets, eras = O.load(), O.era_map()
    s = sets[slug]
    t = open(os.path.join(ROOT, "docs", "sets", f"{slug}.md")).read()
    name = re.match(r"^# (.+?)(?: \(\d{4}\))?$", t.splitlines()[0]).group(1)
    matches = ppt_matches(slug, s["cards"])
    # A pack holds one print run. The app rips the first run that the set file lists (for Base Set, Unlimited).
    # --first rips the 1st Edition run into its own set file.
    run = next((i for i, r in enumerate(s["runs"]) if "1st Edition" in r), None) if first else 0
    if run is None:
        sys.exit(f"{slug}: the set file lists no 1st Edition run")
    runs = s["runs"][run:run + 1]
    out_slug, out_name = (f"{slug}-1st-edition", f"{name} 1st Edition") if first else (slug, name)
    patches = {} if first or not os.path.exists(DESTAMP) else json.load(open(DESTAMP))
    two_runs_set = any("1st Edition" in r for r in s["runs"])
    prints, index, slots = [], {}, []
    has_energy_row = False
    for slot, res in O.final_odds(slug, s, O.era_pool(sets, eras), eras).items():
        rows = [(r, p) for r, p, _ in res if r[4] != "—"]
        if not rows:
            has_energy_row = has_energy_row or slot.startswith("Basic Energy")
            continue
        outcomes = []
        for r, p in rows:
            names = [x.strip() for x in r[4].split(",")]
            options = [o.strip() for o in r[5].split(" or ")]
            ids = []
            for c in s["cards"]:
                if c["rarity"] not in names or not V.in_filter(c, r[6]):
                    continue
                for option in options:
                    hits = [v for v in c["variants"] if V.variant_matches(v, option, runs)]
                    # The match also takes the plain variant name. A 1st Edition file keeps only 1st Edition prints.
                    if first:
                        hits = [v for v in hits if "1st Edition" in v]
                    if not hits:
                        continue
                    for v in hits:
                        key = (c["num"], v)
                        if key not in index:
                            price = price_print(matches[c["num"]], v)
                            if two_runs_set:
                                price = run_order(price, price_print(matches[c["num"]], v, run=not first), first)
                            market, grades, sales, image = price
                            image = destamped(image, patches)
                            index[key] = len(prints)
                            prints.append({"num": c["num"], "name": c["name"], "rarity": print_rarity(slug, c),
                                           "variant": v, "market": market, "graded": grades,
                                           "gradedSales": sales, "image": image})
                        ids.append(index[key])
                    break
            outcomes.append({"name": r[2], "entry": r[3], "odds": round(p / 100, 6), "prints": ids})
        slots.append({"name": slot, "count": slot_count(slot, rows[0][0][1]), "outcomes": outcomes})
    borrow_photos(prints)
    cost, image = pack_cost(slug, first)
    image = image or pack_image(slug, first)
    os.makedirs(OUT, exist_ok=True)
    order, trick, series = pack_order(eras.get(slug), slots, has_energy_row, slug)
    out = {"slug": out_slug, "name": out_name, "era": eras.get(slug), "series": series, "packCost": cost, "packImage": image,
           "slots": slots, "order": order, "trick": trick, "prints": prints}
    specials = special_packs(slug, prints, index)
    if specials:
        out["specialPacks"] = specials
    pairs = paired_cards(slug, index)
    if pairs:
        out["pairs"] = pairs
    path = os.path.join(OUT, f"{out_slug}.json")
    json.dump(out, open(path, "w"), ensure_ascii=False, indent=1)
    unpriced = sum(1 for p in prints if p["market"] is None)
    print(f"{out_slug}: {len(slots)} slots, {len(prints)} prints ({unpriced} with no price), pack cost {cost}, "
          f"trick {trick}, order {order} -> {os.path.relpath(path, ROOT)}")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    first = "--first" in sys.argv
    for a in sys.argv[1:]:
        if a != "--first":
            export(a, first)
