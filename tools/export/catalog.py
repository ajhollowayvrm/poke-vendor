"""Export the sealed product catalog for the iOS app.

Usage: python3 tools/export/catalog.py

Run tools/export/rip_set.py for each set first, and tools/ppt/sealed_contents.py --json.

Writes app/PokeVendor/Resources/catalog.json: every sealed product that the game sells, with
- the pack mix by set (only sets that the app has, see SETS);
- the promo cards, with the market price, the graded prices, and the image. An SVP promo gets its price from
  its promo set's TCGCSV group (PROMO_GROUPS, tools/cardlist/cache/tcgcsv/). A set card gets the price of its print in that set. A
  Surprise Box promo has a Prismatic Evolutions stamp, so it gets the stamped print from TCGCSV group 2374
  (Miscellaneous Cards & Products), with its own price and image, and no graded prices;
- the market price (tools/ppt/cache/sealed/, or TCGCSV when PPT has none, or tools/ppt/sealed_pricecharting.json when
  neither has one), an estimated MSRP, and the image;
- "mixGuess": true when the contents name no set, or only a series. Then the packs come from the newest sets of that
  series (or of any series) that were out at the product's release (guess_mix).
  When the name holds a set name, a set that released 0 to 2 years before the product wins (newest first). A series base
  set, for example Scarlet & Violet, counts only when it released 0 to 6 months before. A product with no date borrows
  the date of a product with the same base name. With no date at all, the name match is not used.

A product is in the catalog when its pack mix is exact, every pack comes from a set the app has, and it has a
price. "inPrint" is true when every pack is from a Scarlet & Violet set. Only in-print product sells at retail.
"""
import datetime, glob, json, os, random, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path.insert(0, HERE)
import rip_set as R  # noqa: E402  (the graded prices of a PPT card)
APP_SETS = os.path.join(ROOT, "app", "PokeVendor", "Resources", "Sets")
OUT = os.path.join(ROOT, "app", "PokeVendor", "Resources", "catalog.json")
CONTENTS = os.path.join(ROOT, "tools", "ppt", "cache", "sealed_contents.json")
OVERRIDES = os.path.join(ROOT, "tools", "ppt", "sealed_overrides.json")
PROMO_DRAWS = os.path.join(HERE, "promo_draws.json")
# PriceCharting prices for old sealed product with no TCGplayer price (tools/ppt/pricecharting_sealed.py).
PRICECHARTING = os.path.join(ROOT, "tools", "ppt", "sealed_pricecharting.json")
# Real sold prices for loose packs and booster boxes with no fresh price (tools/ppt/pricecharting_sales.py).
SALES = os.path.join(ROOT, "tools", "ppt", "sealed_sales.json")
SEALED = os.path.join(ROOT, "tools", "ppt", "cache", "sealed")
TCGCSV = os.path.join(ROOT, "tools", "cardlist", "cache", "tcgcsv")
TCGDEX_MAP = os.path.join(ROOT, "tools", "cardlist", "tcgdex-map.json")
TCGDEX_SETS = os.path.join(ROOT, "tools", "cardlist", "cache", "tcgdex", "sets")
SVP_GROUP = "22872"
SWSH_GROUP = "2545"
# The promo sets that the promo text names, for example "Rowlet (SM Promo 1)": (TCGCSV group, set name, number format).
PROMO_GROUPS = {
    "SVP Promo": (SVP_GROUP, "SVP Black Star Promos", "SVP {:03d}"),
    "SWSH Promo": (SWSH_GROUP, "SWSH Black Star Promos", "SWSH{:03d}"),
    "SM Promo": ("1861", "SM Black Star Promos", "SM{:02d}"),
    "XY Promo": ("1451", "XY Black Star Promos", "XY{:02d}"),
    "BW Promo": ("1407", "BW Black Star Promos", "BW{:02d}"),
    "DP Promo": ("1421", "DP Black Star Promos", "DP{:02d}"),
    "MEP Promo": ("24451", "Mega Evolution Black Star Promos", "MEP {:03d}"),
    "SVE Energy": ("24382", "Scarlet & Violet Energies", "SVE {:03d}"),
    "Nintendo Promo": ("1423", "Nintendo Black Star Promos", "{:03d}"),
}
# A full-art promo has art on the whole card. TCGCSV marks most of them with "(Full Art)" or "(Full Art Promo)" in the
# product name. These promos have no mark, so they are listed here: (set name, number).
FULL_ART_PROMOS = {
    ("Mega Evolution Black Star Promos", "MEP 023"),
    ("Mega Evolution Black Star Promos", "MEP 032"),
    ("Mega Evolution Black Star Promos", "MEP 033"),
    ("Mega Evolution Black Star Promos", "MEP 107"),
    ("Mega Evolution Black Star Promos", "MEP 108"),
    ("Mega Evolution Black Star Promos", "MEP 109"),
    ("Mega Evolution Black Star Promos", "MEP 110"),
}
MISC_GROUP = "2374"
# A promo text that ends with this names the copy with a Pokemon Center stamp, for example
# "Mimikyu (SVP Promo 75) [Pokemon Center stamp]". A Pokemon Center Elite Trainer Box holds one plain copy and one
# stamped copy (tools/ppt/sealed_overrides.json). TCGplayer lists the stamped copy as its own product.
PC_TAG = " [Pokemon Center stamp]"
PC_VARIANT = "Holo · Pokémon Center Stamp"
STAMP = "Prismatic Evolutions Stamp"
CLASSIC_PACK = "30th-classic-collection"
HOME = "prismatic-evolutions"
# A box median from fewer sales than this does not count, so one odd sale cannot set a box price (AJ, 2026-11-26).
MIN_BOX_SALES = 3
# A PPT price this many days older than the newest PPT price of the pull is stale.
STALE_DAYS = 30
# Special expansions (docs/sets/: "special set" or "special expansion"). Their packs sell only in their own products,
# so a product with assorted Series packs never holds one by chance. guess_mix leaves them out of its pools.
SPECIAL_SETS = {"151", "30th-celebration", "ascended-heroes", "black-bolt", "celebrations", "champions-path", "crown-zenith",
                "detective-pikachu", "double-crisis", "dragon-majesty", "dragon-vault", "generations", "hidden-fates",
                "paldean-fates", "pokemon-go", "prismatic-evolutions", "shining-fates", "shining-legends", "shrouded-fable",
                "white-flare"}
# Only product from these eras is still in print, so only it sells at retail.
IN_PRINT_ERAS = {"scarlet-violet", "mega-evolution"}

# Estimated MSRP. The first name match wins, so the longer names come first. Starting values for balancing.
MSRP_BY_NAME = [("30th Celebration Ultra-Premium Collection Set", 359.98), ("30th Celebration Ultra-Premium Collection", 179.99),
                ("Super-Premium Collection", 119.99), ("Premium Figure Collection", 59.99), ("Premium Collection", 39.99),
                ("Binder Collection", 29.99), ("[Set of 3]", 44.97), ("[Set of 4]", 17.96), ("Surprise Box", 24.99)]
MSRP_BY_KIND = {"Booster pack": 4.49, "Blister": 9.99, "Tin": 9.99, "Booster bundle": 26.94, "Elite Trainer Box": 54.99,
                "Collection": 24.99, "Booster box": 161.64}


def load_sets():
    sets = {}
    for f in glob.glob(os.path.join(APP_SETS, "*.json")):
        d = json.load(open(f))
        sets[d["slug"]] = d
    # The 3-card pack of the 30th Celebration Ultra-Premium Collections. It is no set file (SetLibrary.classicPack).
    sets[CLASSIC_PACK] = {"slug": CLASSIC_PACK, "name": "30th Celebration Classic Collection", "era": "mega-evolution",
                          "prints": []}
    return sets


def sealed_prices():
    out = {}
    for f in glob.glob(os.path.join(SEALED, "*.json")):
        data = json.load(open(f))
        for p in (data.get("data", []) if isinstance(data, dict) else data):
            out[str(p.get("tcgPlayerId") or p.get("id"))] = p
    return out


def svp_promos(group=SVP_GROUP, pokemon_center=False):
    """The Black Star promos of one TCGCSV group, by number: SVP (22872) or SWSH (2545). With `pokemon_center`, only the
    copies with a Pokemon Center stamp ("(Pokemon Center Exclusive)", "(Pokemon Center)", or "Pokémon")."""
    products = json.load(open(os.path.join(TCGCSV, f"{group}-products.json")))
    prices = json.load(open(os.path.join(TCGCSV, f"{group}-prices.json")))
    products = products.get("results", products) if isinstance(products, dict) else products
    prices = prices.get("results", prices) if isinstance(prices, dict) else prices
    price = {p["productId"]: p.get("marketPrice") for p in prices}
    out = {}
    for p in products:
        num = next((e["value"] for e in p.get("extendedData", []) if e.get("name") == "Number"), None)
        if not num:
            continue
        key = int(re.sub(r"\D", "", num) or 0)
        if pokemon_center:
            if not re.search(r"\(Pok[eé]mon Center", p["name"]):
                continue
        else:
            # The plain print wins over a stamped or exclusive print with the same number.
            plain = "(" not in p["name"]
            if key in out and not plain:
                continue
        out[key] = {"name": p["name"].split(" - ")[0], "market": price.get(p["productId"]),
                    "image": f"https://tcgplayer-cdn.tcgplayer.com/product/{p['productId']}_in_800x800.jpg",
                    "productId": p["productId"], "fullArt": "(Full Art" in p["name"]}
    return out


_PPT_BY_TCG = None


def promo_graded(product_id):
    """Return ({grade key: price}, {grade key: sale count}) for a promo, from the PPT card with this TCGplayer ID."""
    global _PPT_BY_TCG
    if _PPT_BY_TCG is None:
        _PPT_BY_TCG = {}
        groups = {str(g) for g, _, _ in PROMO_GROUPS.values()}
        for folder in (os.path.join(ROOT, "tools", "ppt", "cache"), os.path.join(ROOT, "tools", "ppt", "cache_ebay")):
            for gid in groups:
                path = os.path.join(folder, f"{gid}.json")
                if not os.path.exists(path):
                    continue
                data = json.load(open(path))
                for c in (data.get("data", []) if isinstance(data, dict) else data):
                    if not c.get("tcgPlayerId"):
                        continue
                    key = int(c["tcgPlayerId"])
                    # A newer card replaces an older one only when it has sales. This is the rule of rip_set.ebay_sales.
                    if key not in _PPT_BY_TCG or (c.get("ebay") or {}).get("salesByGrade"):
                        _PPT_BY_TCG[key] = c
    pc = _PPT_BY_TCG.get(int(product_id)) if product_id else None
    return R.graded_from_sales((pc.get("ebay") or {}).get("salesByGrade") or {}) if pc else ({}, {})


def stamped_promos():
    """The prints with a Prismatic Evolutions stamp, by name and number, for example ("Umbreon ex", 60)."""
    products = json.load(open(os.path.join(TCGCSV, f"{MISC_GROUP}-products.json")))
    prices = json.load(open(os.path.join(TCGCSV, f"{MISC_GROUP}-prices.json")))
    products = products.get("results", products) if isinstance(products, dict) else products
    prices = prices.get("results", prices) if isinstance(prices, dict) else prices
    price = {p["productId"]: p.get("marketPrice") for p in prices}
    out = {}
    for p in products:
        m = re.match(r"^(.*) - (\d+)/\d+ \(" + STAMP + r"\)$", p["name"])
        if m:
            out[(m.group(1), int(m.group(2)))] = {
                "market": price.get(p["productId"]),
                "image": f"https://tcgplayer-cdn.tcgplayer.com/product/{p['productId']}_in_800x800.jpg"}
    return out


_tcgcsv_prices = {}


def tcgcsv_price(group, product_id):
    """The TCGCSV market price of a product, when PPT has no sealed price. TCGCSV is free and covers most sealed."""
    if group not in _tcgcsv_prices:
        path = os.path.join(TCGCSV, f"{group}-prices.json")
        table = {}
        if os.path.exists(path):
            rows = json.load(open(path))
            for r in rows.get("results", rows) if isinstance(rows, dict) else rows:
                price = r.get("marketPrice") or r.get("midPrice")
                if price:
                    table[r["productId"]] = price
        _tcgcsv_prices[group] = table
    return _tcgcsv_prices[group].get(int(product_id))


def tcgcsv_market(group, product_id):
    """The TCGCSV market price only: a price from real sales. The midPrice is an ask."""
    path = os.path.join(TCGCSV, f"{group}-prices.json")
    if group not in _tcgcsv_markets:
        rows = json.load(open(path)) if os.path.exists(path) else []
        _tcgcsv_markets[group] = {r["productId"]: r["marketPrice"] for r in (rows.get("results", rows) if isinstance(rows, dict) else rows)
                                  if r.get("marketPrice")}
    return _tcgcsv_markets[group].get(int(product_id))


_tcgcsv_markets = {}


def newest_scrape(prices):
    """The date of the newest PPT sealed price in the pull."""
    dates = [p["lastScrapedAt"][:10] for p in prices.values() if p.get("unopenedPrice") and p.get("lastScrapedAt")]
    return datetime.date.fromisoformat(max(dates)) if dates else None


def fresh_price(ppt, group, product_id, newest):
    """A price from recent real sales, or None: a PPT price at most STALE_DAYS older than the pull, else the TCGCSV
    market price. A stale PPT price, a TCGCSV ask, and a PriceCharting set-page price do not count."""
    price, date = ppt.get("unopenedPrice"), (ppt.get("lastScrapedAt") or "")[:10]
    if price and date and newest and (newest - datetime.date.fromisoformat(date)).days <= STALE_DAYS:
        return price
    return tcgcsv_market(group, product_id)


def set_releases(sets):
    """The release date of each set, from its TCGdex set (tools/cardlist/tcgdex-map.json)."""
    tcgdex = json.load(open(TCGDEX_MAP))
    out = {}
    for slug in sets:
        for tid in tcgdex.get(slug, []):
            path = os.path.join(TCGDEX_SETS, f"{tid}.json")
            if os.path.exists(path):
                date = json.load(open(path)).get("releaseDate")
                if date:
                    out[slug] = date
                    break
    return out


def product_date(release):
    """The latest date a product can be from, for example "2021 Q4" gives the end of 2021 Q4."""
    m = re.search(r"(\d{4})\s*Q([1-4])", release or "")
    if m:
        return f"{m.group(1)}-{int(m.group(2)) * 3:02d}-28"
    m = re.search(r"\b(\d{4})\b", release or "")
    return f"{m.group(1)}-12-31" if m else None


# A "<series> Series" pack in the contents, for example "four XY Series booster packs".
SERIES_ERAS = [("scarlet", "scarlet-violet"), ("mega", "mega-evolution"), ("sword", "sword-shield"), ("sun & moon", "sun-moon"),
               ("sun and moon", "sun-moon"), ("xy", "xy"), ("black", "black-white"), ("heartgold", "heartgold-soulsilver"),
               ("diamond", "diamond-pearl-platinum"), ("platinum", "diamond-pearl-platinum"), ("ex ", "ex")]


def series_era(label):
    low = label.lower() + " "
    return next((era for key, era in SERIES_ERAS if key in low), None)


# A series base set has the name of its series, so a product name often holds it only as the series name.
SERIES_BASE_SETS = {"scarlet-violet", "sword-shield", "sun-moon", "xy", "black-white", "diamond-and-pearl",
                    "heartgold-soulsilver", "mega-evolution"}


def months_before(date, months):
    """The date a number of months before an ISO date, for example 2025-12-31 minus 24 months gives 2023-12-31."""
    y, m = divmod(int(date[:4]) * 12 + int(date[5:7]) - 1 - months, 12)
    return f"{y:04d}-{m + 1:02d}-{date[8:10]}"


def named_set(name, sets, releases, date):
    """The set that a product's name holds, or None. A set matches only when it released 0 to 2 years before the
    product date. A series base set matches only when it released 0 to 6 months before. The newest match wins, and
    the longest name breaks a tie, so "Base Set 2" wins over "Base Set". The check uses whole months, because a
    quarter date is only the end of the quarter. Without a date, no set matches."""
    if date is None:
        return None
    low = name.lower()
    hits = []
    for slug, d in sets.items():
        release = releases.get(slug)
        if not release or slug.startswith("mcdonalds"):
            continue
        window = 6 if slug in SERIES_BASE_SETS else 24
        if not months_before(date, window)[:7] <= release[:7] <= date[:7]:
            continue
        set_name = d["name"].lower()
        if re.search(r"(?<![\w])" + re.escape(set_name) + r"(?![\w])", low):
            hits.append((release, len(set_name), slug))
    return max(hits)[2] if hits else None


def base_dates(contents):
    """{base_name: latest product date} for every product with a release, so a product with no date can borrow one."""
    out = {}
    for it in contents:
        date = product_date(it.get("release"))
        if date:
            key = base_name(it["name"])
            out[key] = max(out.get(key, date), date)
    return out


def guess_mix(it, sets, releases, dates=None):
    """A pack mix for a product whose contents name no set, or only a series. Real products like these hold
    assorted packs. Returns (mix, known, pools), or None when no guess fit:
    - known: {slug: packs} for the packs that the product names;
    - pools: [{"packs": n, "slugs": [...]}], the sets that the other packs come from, newest first. A pool holds the
      newest 4 sets of one era that were out when the product came out, so a box never mixes two eras by chance;
    - mix: the expected mix, the known packs plus one draw from its pool for each other pack. The same product
      always gives the same mix. The game draws again for each copy (app/PokeVendor/Model/BoxContents.swift).
    The era of a pool: the named series, else the era of the named packs, else the era of the newest set out.
    "dates" is base_dates(): a product with no release borrows the date of a product with the same base name."""
    packs = it["packs"]
    mix = dict(it.get("mix") or {})
    known = {k: n for k, n in mix.items() if k in sets}
    buckets = {k: n for k, n in mix.items() if k not in sets}
    left = packs - sum(mix.values())
    if left < 0:
        return None
    if not mix and it.get("slug") in sets:
        return {it["slug"]: packs}, {it["slug"]: packs}, []
    if left:
        buckets["unknown"] = buckets.get("unknown", 0) + left
    # A product named for a set, for example "Darkness Ablaze 3 Pack Blister", holds packs of that set.
    date = product_date(it.get("release"))
    named = named_set(it["name"], sets, releases, date or (dates or {}).get(base_name(it["name"])))
    if named and "unknown" in buckets:
        known[named] = known.get(named, 0) + buckets.pop("unknown")
    rng = random.Random(int(it["id"]))
    out = dict(known)
    pools = []
    known_eras = {sets[k].get("era") for k in known}
    for key, n in buckets.items():
        era = series_era(key) if key != "unknown" else None
        # With no named series and no date, no guess fits.
        if era is None and date is None:
            return None
        # Assorted packs come from the era of the packs that the product names.
        if era is None and len(known_eras) == 1:
            era = next(iter(known_eras))
        out_then = [s for s in sets if releases.get(s) and (date is None or releases[s] <= date)
                    and not s.startswith("mcdonalds") and s not in SPECIAL_SETS]
        if era is None:
            if not out_then:
                return None
            era = sets[max(out_then, key=lambda s: releases[s])].get("era")
        pool = [s for s in out_then if sets[s].get("era") == era]
        if not pool:
            return None
        pool = sorted(pool, key=lambda s: releases[s], reverse=True)[:4]
        pools.append({"packs": n, "slugs": pool})
        for _ in range(n):
            s = rng.choice(pool)
            out[s] = out.get(s, 0) + 1
    return out, known, pools


ALT_GROUP = "1938"


def alternate_prints():
    """The alternate prints with a letter after the number, for example "Aegislash EX - 65a/119", from the TCGCSV
    Alternate Art Promos group: {(number, letter): [products]}."""
    products = json.load(open(os.path.join(TCGCSV, f"{ALT_GROUP}-products.json")))
    prices = json.load(open(os.path.join(TCGCSV, f"{ALT_GROUP}-prices.json")))
    products = products.get("results", products) if isinstance(products, dict) else products
    prices = prices.get("results", prices) if isinstance(prices, dict) else prices
    price = {}
    for r in prices:
        price[r["productId"]] = price.get(r["productId"]) or r.get("marketPrice")
    out = {}
    for p in products:
        m = re.search(r"(\d+)([a-z])(?:/|$)", p["name"].split(" - ")[-1])
        if m:
            out.setdefault((int(m.group(1)), m.group(2)), []).append(
                {"name": p["name"].split(" - ")[0], "market": price.get(p["productId"]),
                 "image": f"https://tcgplayer-cdn.tcgplayer.com/product/{p['productId']}_in_800x800.jpg"})
    return out


def norm(name):
    return re.sub(r"[^a-z0-9]", "", name.lower())


def resolve_alternate(text, sets, alternates):
    """A promo text with a letter number, for example "Aegislash-EX (Phantom Forces 65a)"."""
    m = re.match(r"^(.*) \((.+) (\d+)([a-z])\)$", text)
    if not m:
        return None
    name, source, num, letter = m.group(1), m.group(2), int(m.group(3)), m.group(4)
    hits = [p for p in alternates.get((num, letter), []) if norm(p["name"]).startswith(norm(name)[:6])]
    priced = [p for p in hits if p["market"] is not None]
    if not priced:
        return None
    p = priced[0]
    total = next((pr["num"].split("/")[1] for s in sets.values() if s["name"] == source for pr in s["prints"] if "/" in pr["num"]), None)
    return {"name": name, "num": f"{num}{letter}" + (f"/{total}" if total else ""), "setName": source, "rarity": "Promo",
            "variant": "Holo", "market": p["market"], "graded": {}, "image": p["image"]}


def promo_groups():
    """{promo set name in the promo text: {number: product}} for every set in PROMO_GROUPS."""
    out = {source: svp_promos(group) for source, (group, _, _) in PROMO_GROUPS.items()}
    out["pokemonCenter"] = {source: svp_promos(group, pokemon_center=True) for source, (group, _, _) in PROMO_GROUPS.items()}
    out["alternates"] = alternate_prints()
    return out


def resolve_promo(text, sets, promos, stamped=None):
    pc = text.endswith(PC_TAG)
    if pc:
        text = text[:-len(PC_TAG)]
    m = re.match(r"^(.*) \((.+) (\d+)\)$", text)
    if not m:
        return resolve_alternate(text, sets, promos["alternates"])
    name, source, num = m.group(1), m.group(2), int(m.group(3))
    if source in PROMO_GROUPS:
        _, set_name, fmt = PROMO_GROUPS[source]
        p = (promos["pokemonCenter"][source] if pc else promos[source]).get(num)
        if not p or p["market"] is None:
            return None
        prices, sales = promo_graded(p.get("productId"))
        out = {"name": name, "num": fmt.format(num), "setName": set_name, "rarity": "Promo",
               "variant": PC_VARIANT if pc else "Holo", "market": p["market"], "graded": prices, "gradedSales": sales,
               "image": p["image"]}
        if p.get("fullArt") or (set_name, out["num"]) in FULL_ART_PROMOS:
            out["fullArt"] = True
        return out
    for s in sets.values():
        if s["name"] != source:
            continue
        # Subset numbers such as "TG01" or "SV001" are not the plain number that the promo text gives.
        prints = [p for p in s["prints"] if p["num"].split("/")[0].isdigit() and int(p["num"].split("/")[0]) == num]
        prints.sort(key=lambda p: (p["variant"] not in ("Holo", "Normal"), p["variant"]))
        if prints:
            p = prints[0]
            if stamped is not None:
                s = stamped.get((name, num))
                if not s or s["market"] is None:
                    return None
                return {"name": name, "num": p["num"], "setName": source, "rarity": p["rarity"],
                        "variant": f"{p['variant']} · {STAMP}", "market": s["market"], "graded": {}, "image": s["image"]}
            out = {"name": name, "num": p["num"], "setName": source, "rarity": p["rarity"], "variant": p["variant"],
                   "market": p["market"], "graded": p["graded"], "image": p["image"]}
            # A missing field stays missing. A set file with no counts means MIN_SALES in fill_graded, not 1 sale.
            for field in ("gradedSales", "gradedReal"):
                if field in p:
                    out[field] = p[field]
            return out
    return None


def named_promos(name, raw_promos):
    """The promos that match a variant name, for example "[Basculin]" matches "Hisuian Basculin". Nil when the name
    has no variant in brackets or nothing matches."""
    bracket = re.search(r"\[([^\]]+)\]", name)
    if not bracket:
        return None
    # "[Reshiram/Moltres]" and "[Cufant & Copperajah]" name two promos.
    wants = [w for w in re.split(r"\s*(?:/|&|,)\s*", bracket.group(1)) if w]
    # "Xerneas EX" matches "Xerneas-EX", and "Basculin" matches "Hisuian Basculin".
    named = [t for t in raw_promos if any(norm(t.split(" (")[0]).endswith(norm(w)) for w in wants)]
    return named or None


def base_name(name):
    """The product name without its variant: "Silver Tempest Single Pack Blister [Basculin]" gives
    "Silver Tempest Single Pack Blister"."""
    return re.sub(r"\s*\(International Version\)|\s*\[[^\]]*\]", "", name).strip()


def add_promo_draws(out):
    """A product in promo_draws.json gives a random part of its promos. "one" is 1 random promo. A card is "name|num"."""
    draws = json.load(open(PROMO_DRAWS))
    for x in out:
        d = draws.get(x["id"])
        if d == "one":
            x["pickOnePromo"] = True
        elif d:
            at = {f"{p['name']}|{p['num']}": i for i, p in enumerate(x["promos"])}
            x["promoDraw"] = {"groups": [[at[c] for c in g] for g in d["groups"]],
                              **({"extra": [at[c] for c in d["extra"]]} if "extra" in d else {}),
                              **{k: d[k] for k in ("decks", "boxes") if k in d}}


def main():
    sets = load_sets()
    prices = sealed_prices()
    promos_by_set = promo_groups()
    stamped = stamped_promos()
    releases = set_releases(sets)
    out, skipped = [], []
    guessed = 0
    contents = json.load(open(CONTENTS))
    pricecharting = json.load(open(PRICECHARTING)) if os.path.exists(PRICECHARTING) else {}
    sales = json.load(open(SALES)) if os.path.exists(SALES) else {}
    newest = newest_scrape(prices)
    # The products whose price came from sold listings, and the boxes that the floor checks after the loop.
    sold_price, open_boxes, ask_boxes = {}, set(), set()
    dates = base_dates(contents)
    # A researched promo list (tools/ppt/sealed_overrides.json) is exact, so the name filter below does not touch it.
    overrides = {k: v for k, v in json.load(open(OVERRIDES)).items() if not k.startswith("_")}
    researched = {k for k, v in overrides.items() if "promos" in v}
    # An override with "exclude" names a product that the game cannot model, for example 3-card mini packs.
    excluded = {k for k, v in overrides.items() if v.get("exclude")}
    # A "[Set of N]" product holds one of each variant, so it gets the promos that its variants match.
    variant_promos = {}
    for it in contents:
        if re.search(r"\[Set of \d+\]", it["name"]):
            continue
        named = named_promos(it["name"], it.get("promos", []))
        if named:
            key = base_name(it["name"])
            variant_promos[key] = variant_promos.get(key, []) + [t for t in named if t not in variant_promos.get(key, [])]
    for it in contents:
        mix = it.get("mix") or {}
        packs = it.get("packs")
        if not packs or it.get("kind") in ("Case or display", "Prize pack", "Deck") or "Dollar General" in it["name"] \
                or str(it["id"]) in excluded:
            continue
        # A product with no stated mix, or with only a series named, gets a guessed mix (guess_mix).
        guess = False
        known, pools = None, []
        # Researched production waves (tools/ppt/sealed_overrides.json "pools"): the named packs, plus one pool for each
        # other pack. The expected mix draws once from each pool, the same way as guess_mix.
        if it.get("pools"):
            pools = [{"packs": q["packs"], "slugs": list(q["slugs"])} for q in it["pools"]]
            if any(slug not in sets for slug in mix) or any(slug not in sets for q in pools for slug in q["slugs"]) \
                    or sum(mix.values()) + sum(q["packs"] for q in pools) != packs:
                skipped.append(f"{it['name']}: bad pools {it['pools']}")
                continue
            known = dict(mix)
            rng = random.Random(int(it["id"]))
            mix = dict(known)
            for q in pools:
                for _ in range(q["packs"]):
                    slug = rng.choice(q["slugs"])
                    mix[slug] = mix.get(slug, 0) + 1
        elif it.get("confidence") not in ("Exact", "Product set") or not mix or sum(mix.values()) != packs \
                or any(slug not in sets for slug in mix):
            guessed_mix = guess_mix(it, sets, releases, dates)
            if not guessed_mix:
                continue
            mix, known, pools = guessed_mix
            if any(slug not in sets for slug in mix) or sum(mix.values()) != packs:
                continue
            guess = True
        # PPT gives the sealed price and image. TCGCSV fills in when PPT has no price, then PriceCharting.
        p = prices.get(str(it["id"])) or {}
        market = p.get("unopenedPrice") or tcgcsv_price(it["group"], it["id"]) or (pricecharting.get(str(it["id"])) or {}).get("market")
        # AJ's rules (2026-11-26): a loose pack or a booster box with no fresh price uses real sold listings. A loose
        # pack gets its median sale of the last 6 months. A box gets the floor below, after every loose pack is known.
        if fresh_price(p, it["group"], it["id"], newest) is None:
            sale = sales.get(str(it["id"]))
            if it.get("kind") == "Booster pack" and packs == 1 and sale:
                market = sold_price[str(it["id"])] = sale["median"]
            elif it.get("kind") == "Booster box" and len(mix) == 1:
                open_boxes.add(str(it["id"]))
        elif it.get("kind") == "Booster box" and len(mix) == 1 and tcgcsv_market(it["group"], it["id"]) is None:
            # Only PPT has a price, and TCGplayer has no market price. It can be an ask with a new scrape date (Neo Destiny
            # 1st Edition, 2026-12-21: $49,949 for $118,242 of packs). It stays, but never under its own packs.
            ask_boxes.add(str(it["id"]))
        if not market and str(it["id"]) not in open_boxes:
            continue
        image = p.get("imageCdnUrl800") or p.get("imageUrl") or f"https://tcgplayer-cdn.tcgplayer.com/product/{it['id']}_in_800x800.jpg"
        guessed += guess
        # Shadowless product stays out. A 1st Edition product rips the 1st Edition set file of its set
        # (tools/export/rip_set.py --first). With no such file, it stays out too.
        if "Shadowless" in it["name"]:
            continue
        if "1st Edition" in it["name"]:
            first = {f"{s}-1st-edition": n for s, n in mix.items()}
            if not first or any(s not in sets for s in first):
                continue
            mix = first
            # The pools name Unlimited sets, so a 1st Edition product keeps its one mix.
            pools = []
        raw_promos = it.get("promos", [])
        # A single variant, for example "[Glaceon]", holds only the promo that matches its name. The source often
        # lists every promo of the product wave. A "[Set of N]" holds the promos of its variants.
        if str(it["id"]) in researched:
            pass
        elif re.search(r"\[Set of \d+\]", it["name"]):
            raw_promos = variant_promos.get(base_name(it["name"])) or raw_promos
        else:
            raw_promos = named_promos(it["name"], raw_promos) or raw_promos
        # A Surprise Box promo has a Prismatic Evolutions stamp.
        stamp = stamped if "Surprise Box" in it["name"] else None
        promos = [resolve_promo(t, sets, promos_by_set, stamp) for t in raw_promos]
        if any(x is None for x in promos):
            skipped.append(f"{it['name']}: promo not found in {raw_promos}")
            promos = [x for x in promos if x]
        name = re.sub(r"\s+", " ", it["name"])
        msrp = overrides.get(str(it["id"]), {}).get("msrp") or next(
            (v for k, v in MSRP_BY_NAME if k in name), MSRP_BY_KIND.get(it["kind"]))
        # The loose Classic Collection pack comes only from opened Ultra-Premium Collections, so no store sells it.
        if list(mix) == [CLASSIC_PACK]:
            msrp = None
        # The mix lists the home set first, then the rest by count.
        order = sorted(mix.items(), key=lambda kv: (kv[0] != HOME, -kv[1], kv[0]))
        in_print = list(mix) != [CLASSIC_PACK] and all(sets[s].get("era") in IN_PRINT_ERAS for s in mix)
        out.append({"id": str(it["id"]), "name": name, "kind": it["kind"], "packs": packs, "inPrint": in_print,
                    "mix": [{"slug": s, "packs": n} for s, n in order],
                    "promos": promos, "pickOnePromo": "Surprise Box" in name,
                    "market": market, "msrp": msrp, "image": image, "mixGuess": guess,
                    **({"known": [{"slug": k, "packs": n} for k, n in sorted(known.items())], "pools": pools}
                       if pools else {})})
    # A "[Set of N]" holds one box of each variant, so it gets the promos of its variants in the catalog, each print once.
    for x in out:
        if x["id"] in researched or not re.search(r"\[Set of \d+\]", x["name"]):
            continue
        variants = [v for v in out if v is not x and not re.search(r"\[Set of \d+\]", v["name"])
                    and base_name(v["name"]) == base_name(x["name"]) and v["name"].endswith("(International Version)") == x["name"].endswith("(International Version)")]
        if variants:
            union = []
            for p in (p for v in variants for p in v["promos"]):
                if all((p["name"], p["num"]) != (q["name"], q["num"]) for q in union):
                    union.append(p)
            x["promos"] = union
    add_promo_draws(out)
    out.sort(key=lambda x: (x["mix"][0]["slug"] != HOME, x["kind"], x["name"]))
    # The box floor: a booster box with no fresh price gets the larger of its median sale of the last 12 months (from
    # MIN_BOX_SALES sales or more) and its packs at the loose-pack price. A sealed box is never worth less than its own packs. The loose pack is the first one
    # in the catalog for the set, the same as SetLibrary.loosePack in the app, else the set's pack cost.
    loose = {}
    for x in out:
        if x["kind"] == "Booster pack" and x["packs"] == 1:
            loose.setdefault(x["mix"][0]["slug"], x["market"])
    floored = []
    for x in out:
        if x["id"] not in open_boxes and x["id"] not in ask_boxes:
            continue
        slug = x["mix"][0]["slug"]
        each = loose.get(slug) or (sets.get(slug) or {}).get("packCost")
        packs_value = round(each * x["packs"], 2) if each else None
        record = sales.get(x["id"]) or {}
        sale = record.get("median") if len(record.get("sales", [])) >= MIN_BOX_SALES else None
        new = max(v for v in (sale, packs_value) if v) if (sale or packs_value) else x["market"]
        if x["id"] in ask_boxes:
            new = max(x["market"], packs_value or 0)
        if new and new != x["market"]:
            floored.append(f"{x['name']}: ${x['market']} -> ${new} (sales {sale}, packs {packs_value})")
            x["market"] = new
    out = [x for x in out if x["market"]]
    json.dump(out, open(OUT, "w"), ensure_ascii=False, indent=1)
    print(f"{len(out)} products ({guessed} with a guessed pack mix) -> {os.path.relpath(OUT, ROOT)}")
    for x in out:
        mix = ", ".join(f"{m['packs']} {m['slug']}" for m in x["mix"])
        promos = "; ".join(f"{p['name']} {p['num']} ${p['market']}" for p in x["promos"])
        print(f"  {x['id']} {x['name']} | {mix} | ${x['market']} | {promos}")
    for s in skipped:
        print("  SKIPPED PROMO:", s)
    for k, v in sorted(sold_price.items()):
        print(f"  PACK FROM SALES: {k} ${v}")
    for f in floored:
        print("  BOX FLOOR:", f)


if __name__ == "__main__":
    main()
