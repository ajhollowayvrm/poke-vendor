#!/usr/bin/env python3
"""Writes app/PokeVendor/Resources/card-types.json: the energy type of each card, for type breaks (docs/85-breaks.md).

The source is the TCGdex cache (tools/cardlist/download.py). The set files hold no type.
Run it from the repository root, after an export that adds a set or a promo.

Format: {"sets": {slug: {num: code, "num|name": code}}, "names": {name: code}}.
A "num|name" key exists only where two cards of a set share a number and not a type.
"names" covers the promos of sealed products, which have no set file.
Codes: G R W L P F D M N (Dragon) C (Colorless) Y (Fairy) T (Trainer, Energy, or no type).
"""
import collections, glob, json, os, re, sys, unicodedata

CACHE = "tools/cardlist/cache/tcgdex"
SETS = "app/PokeVendor/Resources/Sets"
CATALOG = "app/PokeVendor/Resources/catalog.json"
OUT = "app/PokeVendor/Resources/card-types.json"
CODES = {"Grass": "G", "Fire": "R", "Water": "W", "Lightning": "L", "Psychic": "P", "Fighting": "F",
         "Darkness": "D", "Metal": "M", "Dragon": "N", "Colorless": "C", "Fairy": "Y"}


def norm(name):
    name = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode().lower()
    name = re.sub(r"\(.*?\)|\[.*?\]", "", name)
    return re.sub(r"[^a-z0-9]", "", name)


def local_id(num):
    num = str(num).split("/")[0].strip().upper()
    return re.sub(r"^([A-Z]*)0+(?=\d)", r"\1", num)


def code(card):
    if card.get("category") != "Pokemon":
        return "T"
    types = card.get("types") or []
    return CODES.get(types[0], "T") if types else "T"


def main():
    slug_map = json.load(open("tools/cardlist/tcgdex-map.json"))
    cards = {}
    for path in glob.glob(f"{CACHE}/cards/*.json"):
        card = json.load(open(path))
        cards[card["id"]] = card
    set_cards = {}
    for path in glob.glob(f"{CACHE}/sets/*.json"):
        data = json.load(open(path))
        set_cards[data["id"]] = [c["id"] for c in data["cards"]]

    by_name = collections.defaultdict(collections.Counter)
    for card in cards.values():
        by_name[norm(card["name"])][code(card)] += 1
    names = {name: counts.most_common(1)[0][0] for name, counts in by_name.items()}

    out, missing = {}, []
    for path in sorted(glob.glob(f"{SETS}/*.json")):
        slug = os.path.basename(path)[:-5]
        base = slug.removesuffix("-1st-edition")
        index = collections.defaultdict(list)
        for sid in slug_map.get(base, []):
            for cid in set_cards.get(sid, []):
                if cid in cards:
                    index[local_id(cards[cid]["localId"])].append(cards[cid])
        entries = collections.defaultdict(dict)
        for p in json.load(open(path))["prints"]:
            name = norm(p["name"])
            hit = next((c for c in index.get(local_id(p["num"]), []) if norm(c["name"]) == name), None)
            if hit:
                value = code(hit)
            elif name in names:
                value = names[name]
            else:
                value = "T"
                missing.append((slug, p["num"], p["name"]))
            entries[p["num"]][p["name"]] = value
        flat = {}
        for num, found in entries.items():
            values = list(found.values())
            flat[num] = values[0]
            for name, value in found.items():
                if value != values[0]:
                    flat[f"{num}|{name}"] = value
        out[slug] = flat

    promo_names = {}
    for product in json.load(open(CATALOG)):
        for promo in (product.get("promos") or []) + (product.get("pool") or []):
            promo_names[promo["name"]] = names.get(norm(promo["name"]), "T")

    json.dump({"sets": out, "names": promo_names}, open(OUT, "w"), ensure_ascii=False, separators=(",", ":"), sort_keys=True)
    print(f"{len(out)} sets, {len(promo_names)} promo names, {len(missing)} prints with no source", missing[:10])
    if missing:
        sys.exit(1)


if __name__ == "__main__":
    main()
