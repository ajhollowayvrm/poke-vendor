#!/usr/bin/env python3
"""Add the promo cards and products that catalog.py misses (docs/60-master-set-challenges.md, Theme binders).

Run it after catalog.py and before fill_graded.py --new. It reads tools/export/extra_promos.json and edits
app/PokeVendor/Resources/catalog.json. The script is idempotent: a product or a promo that is in the catalog stays as it
is. A new card holds only real graded prices and `gradedSales`. Then `fill_graded.py --new` fills the other grades.

It also marks the Mega Attack Rare promos (MEP 023, 032, 033) as full art. TCGplayer does not mark them.

Use: python3 -I tools/export/add_extra_promos.py && python3 -I tools/export/fill_graded.py --new
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
CATALOG = os.path.join(ROOT, "app", "PokeVendor", "Resources", "catalog.json")
EXTRA = os.path.join(HERE, "extra_promos.json")
MEGA_ATTACK_PROMOS = {"MEP 023", "MEP 032", "MEP 033"}

sys.path.insert(0, HERE)
import fill_graded  # noqa: E402


def main():
    extra = json.load(open(EXTRA))
    catalog = json.load(open(CATALOG))
    by_id = {p["id"]: p for p in catalog}
    for product in extra["products"]:
        if product["id"] not in by_id:
            catalog.append(product)
            by_id[product["id"]] = product
            print(f"added product {product['id']} {product['name']}")
    for entry in extra["promos"]:
        product = by_id[entry["product"]]
        card = entry["card"]
        if any(p["num"] == card["num"] and p["name"] == card["name"] for p in product["promos"]):
            continue
        product["promos"].append(card)
        print(f"added promo {card['num']} {card['name']} to {product['name']}")
    for product in catalog:
        for p in product["promos"]:
            if p["num"] in MEGA_ATTACK_PROMOS:
                p["fullArt"] = True
    with open(CATALOG, "w") as f:
        f.write(fill_graded.compact(json.dumps(catalog, ensure_ascii=False, indent=1)))


if __name__ == "__main__":
    main()
