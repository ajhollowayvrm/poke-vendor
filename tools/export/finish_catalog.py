"""Make a refreshed catalog.json safe for the saves in progress. The last catalog step of a price refresh.

Usage: python3 -I tools/export/finish_catalog.py [old catalog.json]   (default: the committed file, git show HEAD)

- Removes each product that is not released yet. The game has no preorders (AJ, 2026-09-13). The dates come from the TCGCSV
  presale data (tools/cardlist/cache/tcgcsv/).
- Puts back each product that the old catalog had and the new one lost. A product can lose its price source, but a save can
  still hold it. It keeps its old price and contents.

It is idempotent. Run it after add_extra_promos.py, then run tools/export/cases.py again.
"""
import datetime, glob, json, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fill_graded as F  # noqa: E402

ROOT = os.path.join(HERE, "..", "..")
PATH = "app/PokeVendor/Resources/catalog.json"
FILE = os.path.join(ROOT, PATH)


def unreleased():
    today = datetime.date.today().isoformat()
    out = set()
    for path in glob.glob(os.path.join(ROOT, "tools", "cardlist", "cache", "tcgcsv", "*-products.json")):
        for p in json.load(open(path))["results"]:
            day = (p.get("presaleInfo") or {}).get("releasedOn")
            if day and day[:10] > today:
                out.add(str(p["productId"]))
    return out


def main():
    old = json.load(open(sys.argv[1])) if len(sys.argv) > 1 else json.loads(
        subprocess.run(["git", "-C", ROOT, "show", f"HEAD:{PATH}"], capture_output=True, text=True, check=True).stdout)
    new = json.load(open(FILE))
    early = unreleased()
    removed = [p["name"] for p in new if p["id"] in early]
    new = [p for p in new if p["id"] not in early]
    have = {p["id"] for p in new}
    back = [p for p in old if p["id"] not in have and p["id"] not in early]
    new += back
    with open(FILE, "w") as f:
        f.write(F.compact(json.dumps(new, ensure_ascii=False, indent=1)))
    print(f"removed {len(removed)} products that are not released: {removed}")
    print(f"put back {len(back)} products with their old price: {[p['name'] for p in back]}")


if __name__ == "__main__":
    main()
