#!/usr/bin/env python3
"""Give each card its real gem rate (docs/77-gem-rates-plan.md).

Usage: python3 tools/export/gem_rates.py [--report]

Run it after rip_set.py and fill_graded.py, because rip_set.py writes the set files again. It needs the counts of
tools/ppt/gemrate_pop.py. --report writes nothing.

- The target of a card is its PSA 10 count as a share of its PSA 7 to 10 counts. A card from a pack is not played, and
  the grades below 7 are mostly played cards (AJ, 2026-12-22).
- A small count moves toward the rate of its group: the same set, rarity, and finish. A group moves toward its set, and
  a set toward its era. The weight of the real count is n / (n + PRIOR). A set with no GemRate page uses its era.
- `quality` is one number for each card. It is 0 for the condition that packFresh() had before this tool. The tool finds the
  quality that gives the target with the game's own formula (the functions below copy Model/Inventory.swift,
  Condition.packFresh(quality:), and GameStore.gradeScore). Change both places together.
- Writes the list `gem` to each set file: the quality of each print, in the order of `prints`.
"""
import bisect, collections, glob, html, json, math, os, re, sys, unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
SETS = os.path.join(ROOT, "app", "PokeVendor", "Resources", "Sets")
POP = os.path.join(ROOT, "tools", "ppt", "cache", "gemrate")
PRIOR = 200

# MARK: the game formula

CORNERS = [(0.361, (10,)), (0.426, (9.5,)), (0.157, (9,)), (0.040, (8.5,)), (0.016, (7.5, 8))]
SURFACE = [(0.386, (10,)), (0.345, (9.5,)), (0.137, (9,)), (0.117, (8.5,)), (0.015, (7.5, 8))]
WEAR_TILT = 0.5     # corners and edges move half as much as the surface
WIDEN = 0.12        # how much a low quality widens the cut
LOW, HIGH = -5.0, 6.0
# (share, quality, surface, widen) of each print batch (PrintBatch in Model/Inventory.swift).
BATCHES = [(0.80, 0, 0, 1), (0.10, 1.2, 0, 0.8), (0.06, 0, 0, 1.8), (0.03, 0, -2.5, 1), (0.01, -1.5, 0, 1.6)]


def widen(q):
    return math.exp(-WIDEN * q)


def wear_table(q):
    """The last step can show as Light wear, so its share does not move."""
    w = [p * math.exp(-q * WEAR_TILT * i) for i, (p, _) in enumerate(CORNERS[:-1])]
    k = (1 - CORNERS[-1][0]) / sum(w)
    return [(x * k, v) for x, (_, v) in zip(w, CORNERS)] + [CORNERS[-1]]


def surface_table(q):
    w = [p * math.exp(-q * i) for i, (p, _) in enumerate(SURFACE)]
    return [(x / sum(w), v) for x, (_, v) in zip(w, SURFACE)]


def spread_out(table):
    out = collections.Counter()
    for p, values in table:
        for v in values:
            out[v] += p / len(values)
    return out


def front(w):
    return next((g for top, g in ((55, 10), (57, 9.5), (60, 9), (62, 8.5), (65, 8), (70, 7), (75, 6)) if w <= top), 5)


def back(w):
    return next((g for top, g in ((65, 10), (70, 9.5), (75, 9), (80, 8.5), (85, 8), (90, 7)) if w <= top), 6)


def worse_cdf(sd):
    """P(the worse side of one axis is w or less), for each w. The game rounds the share and stops at 80."""
    phi = lambda x: 0.5 * (1 + math.erf(x / math.sqrt(2)))
    return {w: 1.0 if w >= 80 else 2 * phi((w - 50 + 0.5) / sd) - 1 for w in range(50, 81)}


def face(sd_a, sd_b, grade):
    a, b, out, last = worse_cdf(sd_a), worse_cdf(sd_b), collections.Counter(), 0
    for w in range(50, 81):
        out[grade(w)] += a[w] * b[w] - last
        last = a[w] * b[w]
    return out


def centering(k):
    out = collections.Counter()
    f, b = face(3.6 * k, 5.3 * k, front), face(7 * k, 7 * k, back)
    for x, p in f.items():
        for y, r in b.items():
            out[min(x, y + 0.5)] += p * r
    return out


def scores(quality):
    """{score before the company's bias: chance}, over all the batches."""
    out = collections.Counter()
    for share, more, surface, wide in BATCHES:
        q = quality + more
        for s, p in batch_scores(q, q + surface, widen(q) * wide).items():
            out[s] += share * p
    return out


def batch_scores(q, surface, wide):
    wear, surf, out = spread_out(wear_table(q)), spread_out(surface_table(surface)), collections.Counter()
    center = centering(wide)
    pair = collections.Counter()
    for a, p in wear.items():
        for b, r in wear.items():
            pair[(min(a, b), a + b)] += p * r
    for (lo, total), p in pair.items():
        for c, r in center.items():
            for s, t in surf.items():
                out[round(0.7 * min(lo, c, s) + 0.3 * (total + c + s) / 4, 4)] += p * r * t
    return out


def over(score, need, spread):
    """P(score + noise is `need` or more). The noise is a triangle from -2 x spread to 2 x spread."""
    x = (need - score) / (2 * spread)
    if x <= -1:
        return 1.0
    if x >= 1:
        return 0.0
    return 0.5 * (1 - x) ** 2 if x >= 0 else 1 - 0.5 * (1 + x) ** 2


def psa(sc, grade):
    return sum(p * over(s + 0.04, grade - 0.5, 0.62) for s, p in sc.items())


def cgc10(sc):
    return sum(p * over(s + 0.18, 9.4, 0.43) for s, p in sc.items())


GRID = [LOW + i * 0.1 for i in range(int((HIGH - LOW) * 10) + 1)]
MODEL = [scores(q) for q in GRID]
TENS = [psa(s, 10) / psa(s, 7) for s in MODEL]


def fit(rate):
    """The quality that gives this PSA 10 share."""
    if rate <= TENS[0]:
        return LOW
    if rate >= TENS[-1]:
        return HIGH
    i = bisect.bisect_left(TENS, rate)
    return GRID[i - 1] + 0.1 * (rate - TENS[i - 1]) / (TENS[i] - TENS[i - 1])


# MARK: the counts

def plain(t):
    t = unicodedata.normalize("NFKD", html.unescape(t)).encode("ascii", "ignore").decode().lower().replace("'", "")
    return re.sub(r"[^a-z0-9]+", " ", t).strip()


def number(n):
    n = str(n).split("/")[0].lower().strip()
    m = re.match(r"([a-z]*)0*(\d*)([a-z]*)$", n)
    return "".join(m.groups()) if m else plain(n)


def finish(variant):
    v = variant.lower().replace("é", "e")
    ball = re.search(r"master ball|poke ball|friend ?ball|love ?ball|dusk ?ball|quick ?ball|energy", v)
    if "reverse" in v:
        return ball.group(0) if ball else "reverse"
    return "holo" if v.startswith("holo") else "normal"


def edition(slug, variant):
    return "first" if slug.endswith("-1st-edition") or "1st edition" in variant.lower() else "unlimited"


def counts(slug):
    """{(number, finish, edition): [(name, card, tens, n)]} of the GemRate page of a set."""
    path = os.path.join(POP, slug.removesuffix("-1st-edition") + ".json")
    if not os.path.exists(path):
        return None
    out = collections.defaultdict(list)
    for r in json.load(open(path))["cards"]:
        if "Error" in (r["parallel"] or "") or r["card_set"] not in (None, "", "Unlimited", "1st Edition"):
            continue
        ed = "first" if r["card_set"] == "1st Edition" else "unlimited"
        n = sum(r.get(f"psa_{g}", 0) for g in (7, 8, 9, 10))
        c = sum(r.get(f"cgc_{g}", 0) for g in ("7", "75", "8", "85", "9", "95", "10", "10p", "10per"))
        out[(number(r["card_number"]), finish(r["parallel"] or ""), ed)].append(
            (plain(r["name"]), r.get("psa_10", 0), n, sum(r.get(f"cgc_{g}", 0) for g in ("10", "10p", "10per")), c))
    return out


def lookup(table, slug, p):
    """(PSA 10, PSA 7 to 10, CGC 10, CGC 7 to 10) of a print, or None when the page does not have it."""
    num, fin, ed = number(p["num"]), finish(p["variant"]), edition(slug, p["variant"])
    want = set(plain(p["name"]).split())
    for f in (fin, {"holo": "normal", "normal": "holo"}.get(fin, "reverse")):
        rows = [r for r in table.get((num, f, ed), []) if want & set(r[0].split())]
        if rows:
            return tuple(sum(r[i] for r in rows) for i in range(1, 5))
    # Another number system (the Celebrations Classic Collection): the one card of the page with the same name and finish.
    rows = [(k, r) for k, rs in table.items() if k[1:] == (fin, ed) for r in rs if r[0] == plain(p["name"])]
    if len({k for k, _ in rows}) == 1:
        return tuple(sum(r[i] for _, r in rows) for i in range(1, 5))
    return None


def main():
    files = {}
    for f in sorted(glob.glob(os.path.join(SETS, "*.json"))):
        files[f] = json.load(open(f))
    era, eras, sets, groups, cold = (collections.defaultdict(lambda: [0, 0]) for _ in range(5))
    real, seen, total, unmatched = {}, 0, 0, collections.Counter()

    def keys(s, p):
        ed, fin = edition(s["slug"], p["variant"]), finish(p["variant"])
        return ((s["era"], ed), (s["era"], ed, p["rarity"], fin), (s["slug"],), (s["slug"], p["rarity"], fin))

    for s in files.values():
        table = counts(s["slug"])
        if table is None:
            continue
        for i, p in enumerate(s["prints"]):
            total += 1
            got = lookup(table, s["slug"], p)
            if not got:
                unmatched[s["slug"]] += 1
                continue
            seen += 1
            real[(s["slug"], i)] = got
            for d, k in zip((era, eras, sets, groups), keys(s, p)):
                d[k][0] += got[0]
                d[k][1] += got[1]

    def blend(count, prior):
        return (count[0] + PRIOR * prior) / (count[1] + PRIOR)

    all10, alln = (sum(v[i] for v in era.values()) for i in (0, 1))
    check, targets = collections.defaultdict(lambda: [0, 0, 0, 0, 0]), {}
    for f, s in files.items():
        gem = []
        for i, p in enumerate(s["prints"]):
            ke, kr, ks, kg = keys(s, p)
            e = blend(era[ke], all10 / alln)
            # A set with a page: its own rate. A set with no page: the same rarity and finish in its era.
            up = blend(eras[kr], e) if ks not in sets else blend(sets[ks], e)
            rate = blend(groups[kg], up)
            got = real.get((s["slug"], i))
            if got:
                rate = blend(got, rate)
            q = round(fit(rate), 2)
            targets[(s["slug"], p["num"], p["name"], p["variant"])] = (rate, q, got)
            gem.append(q)
            if got and got[3] >= 50:
                m = MODEL[min(range(len(GRID)), key=lambda j: abs(GRID[j] - q))]
                c = check[s["era"]]
                c[0] += got[2]; c[1] += got[3]; c[2] += cgc10(m) * got[3]
        s["gem"] = gem
    print("quality -> PSA 10 share:", " ".join(f"{q:.0f}:{t:.1%}" for q, t in list(zip(GRID, TENS))[::10]))
    print(f"{seen} of {total} prints of the sets with a page have a row. Most without a row: {unmatched.most_common(8)}")
    print("CGC 10 share, real and game:")
    for e, c in check.items():
        print(f"  {e}: {c[0] / c[1]:.1%} {c[2] / c[1]:.1%}")
    ends = collections.Counter("low" if q <= LOW else "high" if q >= HIGH else "in" for _, q, _ in targets.values())
    print("quality at the ends of the range:", dict(ends))
    for name in (("base-set", "Charizard"), ("base-set", "Doduo"), ("neo-genesis", "Lugia"), ("evolutions", "Charizard"), ("evolving-skies", "Umbreon VMAX"),
                 ("151", "Charizard ex"), ("surging-sparks", "Pikachu ex"), ("gym-heroes", "Erika's Dragonair"), ("30th-celebration", "Mew ex")):
        for k, (rate, q, got) in targets.items():
            if k[0] == name[0] and k[2] == name[1]:
                print(f"  {k}: target {rate:.1%} quality {q} counts {got}")
    if "--report" not in sys.argv:
        for f, s in files.items():
            text = re.sub(r',\n "gem": \[[^\]]*\]', "", open(f).read())
            body = text.rstrip().removesuffix("}").rstrip()
            text = body + ',\n "gem": ' + json.dumps(s["gem"], separators=(",", ":")) + "\n}\n"[: 3 if text.endswith("\n") else 2]
            assert json.loads(text)["gem"] == s["gem"]
            open(f, "w").write(text)
        print("wrote", len(files), "set files")


if __name__ == "__main__":
    main()
