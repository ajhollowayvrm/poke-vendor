"""List the sealed products whose pack mix needs a check. Read only: it writes no file.

Usage:
  python3 tools/ppt/audit_guesses.py          print both lists, each with a count
  python3 tools/ppt/audit_guesses.py --json   print both lists as JSON to stdout, nothing else

List 1 (guessed): each catalog product with "mixGuess": true and no entry in tools/ppt/sealed_overrides.json.
Fields: ID, name, kind, packs, guessed mix, release, and the TCGplayer image URL.

List 2 (dates): each catalog product, guessed or not, with a mix set that released after the product, or more than
3 years before it. This finds a wrong "Exact" mix. The release date of a set comes from catalog.set_releases().
A product with no release date is not in list 2.

List 3 (own set): each booster box, booster bundle, Build & Battle, and booster pack with no entry in
tools/ppt/sealed_overrides.json whose mix is not only packs of its own set. A description that says "36 Scarlet & Violet
booster packs" for a Journey Together box makes the parser read the base set (found 2026-12-08).

List 4 (typical): each catalog product with no entry in tools/ppt/sealed_overrides.json whose Bulbapedia section has a
"(typically two of Perfect Order and six of Chaos Rising)" note that adds up to the pack total, and the note gives a
different mix than the catalog (found 2026-12-08: the parser read "from the Mega Evolution Series" as the Mega Evolution set).

Reads app/PokeVendor/Resources/catalog.json and tools/ppt/cache/sealed_contents.json (for the product release).
"""
import collections, glob, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path.insert(0, os.path.join(ROOT, "tools", "export"))
import catalog

IMAGE = "https://tcgplayer-cdn.tcgplayer.com/product/{}_in_1000x1000.jpg"
MAX_AGE_MONTHS = 36
SINGLE_SET_KINDS = {"Booster box", "Booster bundle", "Build & Battle", "Booster pack"}


def row(x, release):
    return {"id": x["id"], "name": x["name"], "kind": x["kind"], "packs": x["packs"],
            "mix": {m["slug"]: m["packs"] for m in x["mix"]}, "guess": x["mixGuess"], "release": release,
            "image": IMAGE.format(x["id"])}


def lists():
    products = json.load(open(catalog.OUT))
    overrides = json.load(open(catalog.OVERRIDES))
    contents = json.load(open(catalog.CONTENTS))
    releases = {str(it["id"]): it.get("release") for it in contents}
    own_set = {str(it["id"]): it.get("slug") for it in contents}
    set_dates = catalog.set_releases(catalog.load_sets())
    guessed, dates, other_set = [], [], []
    for x in products:
        release = releases.get(x["id"])
        if x["mixGuess"] and x["id"] not in overrides:
            guessed.append(row(x, release))
        own = own_set.get(x["id"])
        if (x["kind"] in SINGLE_SET_KINDS and own and x["id"] not in overrides
                and any(m["slug"] not in (own, own + "-1st-edition") for m in x["mix"])):
            other_set.append(row(x, release))
        date = catalog.product_date(release)
        if not date:
            continue
        bad = {}
        for m in x["mix"]:
            when = set_dates.get(m["slug"])
            if when and (when > date or when < catalog.months_before(date, MAX_AGE_MONTHS)):
                bad[m["slug"]] = when
        if bad:
            entry = row(x, release)
            entry["badSets"] = bad
            dates.append(entry)
    return guessed, dates, other_set


NUMBER_WORDS = {"one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9,
                "ten": 10, "eleven": 11, "twelve": 12}
TYPICAL = re.compile(r"\((?:typically|usually|normally)[^)]*\)")
COUNT = re.compile(r"\b(one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|\d+)\s+(?:each\s+)?(?:of\s+)?"
                   r"([A-Z0-9][\w&'’:. -]*?)(?=,|\band\b|$|\))")


def typical_mismatches():
    """Products whose Bulbapedia 'typically ...' note gives a different pack mix than the catalog."""
    import sealed_catalog as C
    import sealed_contents as SC
    names = {n.lower(): s for n, s in SC.SETS.items()}
    sections = {}
    for path in glob.glob(os.path.join(C.BULBAPEDIA, "*.wiki")):
        parts = re.split(r"^==([^=].*?)==\s*$", open(path, errors="ignore").read(), flags=re.M)
        for i in range(1, len(parts) - 1, 2):
            sections[parts[i].strip()] = sections.get(parts[i].strip(), "") + " " + C.bp_clean(parts[i + 1]).split("Product images:")[0]
    overrides = json.load(open(catalog.OVERRIDES))
    sources = {str(it["id"]): it.get("source", "") for it in json.load(open(catalog.CONTENTS))}
    out = []
    for x in json.load(open(catalog.OUT)):
        m = re.match(r"Bulbapedia: (.+?)( \(.*\))?$", sources.get(x["id"], ""))
        if not m or x["id"] in overrides:
            continue
        mix = {k["slug"]: k["packs"] for k in x["mix"]}
        for note in TYPICAL.findall(sections.get(m.group(1).strip(), "")):
            got = collections.Counter()
            for c in COUNT.finditer(note):
                name = re.sub(r"\s+(booster packs?|packs?)$", "", c.group(2).strip().rstrip(".").lower())
                if name in names:
                    got[names[name]] += NUMBER_WORDS.get(c.group(1).lower()) or int(c.group(1))
            if got and sum(got.values()) == x["packs"] and dict(got) != mix:
                out.append({"id": x["id"], "name": x["name"], "kind": x["kind"], "packs": x["packs"], "mix": mix,
                            "text": dict(got), "image": IMAGE.format(x["id"])})
                break
    return out


def mix_text(mix):
    return ", ".join(f"{n} {s}" for s, n in mix.items())


def main():
    guessed, dates, other_set = lists()
    if "--json" in sys.argv:
        print(json.dumps({"guessed": guessed, "dates": dates, "otherSet": other_set, "typical": typical_mismatches()},
                         ensure_ascii=False, indent=1))
        return
    print("List 1: guessed mix, no override")
    for r in guessed:
        print(f"  {r['id']} | {r['name']} | {r['kind']} | {r['packs']} packs | {mix_text(r['mix'])} | {r['release']} | {r['image']}")
    print(f"{len(guessed)} guessed products without an override\n")
    print("List 2: mix set released after the product, or more than 3 years before it")
    for r in dates:
        bad = ", ".join(f"{s} ({d})" for s, d in r["badSets"].items())
        flag = "guess" if r["guess"] else "exact"
        print(f"  {r['id']} | {r['name']} | {r['kind']} | {r['packs']} packs | {mix_text(r['mix'])} | {r['release']} | {flag} | {bad} | {r['image']}")
    print(f"{len(dates)} products with a date problem\n")
    print("List 3: a single-set product with packs of another set, no override")
    for r in other_set:
        print(f"  {r['id']} | {r['name']} | {r['kind']} | {r['packs']} packs | {mix_text(r['mix'])} | {r['image']}")
    print(f"{len(other_set)} single-set products with packs of another set\n")
    typical = typical_mismatches()
    print("List 4: the Bulbapedia 'typically' note gives another mix than the catalog, no override")
    for r in typical:
        print(f"  {r['id']} | {r['name']} | {r['kind']} | {r['packs']} packs | catalog {mix_text(r['mix'])} | text {mix_text(r['text'])} | {r['image']}")
    print(f"{len(typical)} products where the note and the catalog differ")


if __name__ == "__main__":
    main()
