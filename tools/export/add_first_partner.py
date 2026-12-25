#!/usr/bin/env python3
"""Put the special promo pack into the First Partner Illustration Collections of 2026 (docs/sets/first-partner-2026.md).

Each box holds one promo pack of 3 cards out of the 9 of its series. catalog.py gives the box all 9 cards. This script
moves them to the pool of the promo pack product, and adds that pack to the pack mix of the box. It is idempotent.

Run it after add_extra_promos.py and fill_graded.py --new. Use: python3 -I tools/export/add_first_partner.py
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
CATALOG = os.path.join(ROOT, "app", "PokeVendor", "Resources", "catalog.json")
SEALED = os.path.join(ROOT, "tools", "ppt", "cache", "sealed", "24584.json")

sys.path.insert(0, HERE)
import fill_graded  # noqa: E402

# Series number: (box ID, promo pack ID, first and last MEP number).
SERIES = {1: ("673436", "694977", 37, 45), 2: ("688712", "701484", 46, 54), 3: ("695400", "701485", 55, 63)}


def main():
    catalog = json.load(open(CATALOG))
    by_id = {p["id"]: p for p in catalog}
    sealed = json.load(open(SEALED))
    sealed = {str(p["tcgPlayerId"]): p for p in (sealed.get("data", []) if isinstance(sealed, dict) else sealed)}
    for series, (box_id, pack_id, first, last) in SERIES.items():
        box = by_id[box_id]
        slug = f"first-partner-{series}"
        pack = by_id.get(pack_id)
        cards = box["promos"] or (pack or {}).get("pool", [])
        want = [f"MEP {n:03d}" for n in range(first, last + 1)]
        if [c["num"] for c in cards] != want:
            raise SystemExit(f"Series {series}: the cards are {[c['num'] for c in cards]}, not {want}")
        for card in cards:
            card["rarity"] = "Illustration rare"
            card["fullArt"] = True
        if pack is None:
            price = sealed[pack_id]
            pack = {"id": pack_id, "name": price["name"], "kind": "Booster pack", "packs": 1, "inPrint": False,
                    "mix": [{"slug": slug, "packs": 1}], "promos": [], "pickOnePromo": False,
                    "market": price["unopenedPrice"], "msrp": None, "image": price["imageCdnUrl800"], "mixGuess": False}
            catalog.append(pack)
        pack["pool"] = cards
        box["promos"] = []
        if all(m["slug"] != slug for m in box["mix"]):
            box["mix"] = sorted(box["mix"] + [{"slug": slug, "packs": 1}], key=lambda m: (-m["packs"], m["slug"]))
            box["packs"] += 1
    with open(CATALOG, "w") as f:
        f.write(fill_graded.compact(json.dumps(catalog, ensure_ascii=False, indent=1)))


if __name__ == "__main__":
    main()
