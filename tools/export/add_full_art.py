"""Set "fullArt": true on the full-art promos of the committed catalog.json, and change nothing else.

catalog.py sets the same flag when it builds a promo. A full catalog.py run changes prices (memory
project_price_refresh), so this script patches the committed file in place. It is idempotent.

Use: python3 -I tools/export/add_full_art.py
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import catalog as C  # noqa: E402
import fill_graded as F  # noqa: E402

PATH = os.path.join(os.path.dirname(os.path.dirname(HERE)), "app", "PokeVendor", "Resources", "catalog.json")


def main():
    full = set()
    for group, set_name, fmt in C.PROMO_GROUPS.values():
        for key, p in C.svp_promos(group).items():
            if p.get("fullArt"):
                full.add((set_name, fmt.format(key)))
    full |= C.FULL_ART_PROMOS
    data = json.load(open(PATH))
    count = 0
    for product in data:
        for promo in product.get("promos", []):
            if promo["rarity"] == "Promo" and (promo["setName"], promo["num"]) in full and not promo.get("fullArt"):
                promo["fullArt"] = True
                count += 1
    with open(PATH, "w") as f:
        f.write(F.compact(json.dumps(data, ensure_ascii=False, indent=1)))
    print(f"{count} promos flagged")


if __name__ == "__main__":
    main()
