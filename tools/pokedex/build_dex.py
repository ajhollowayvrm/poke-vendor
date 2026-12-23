"""Builds app/PokeVendor/Resources/pokedex.json for the Pokedex challenge (docs/52-series-update.md).

Input: species_names.csv (the English rows of PokeAPI data/v2/csv/pokemon_species_names.csv) and every set file in
Resources/Sets.
Output (Model/Pokedex.swift decodes it):
  ladder:  the rarities of a rarity floor, rarest last. This file is the one source of the list. A floor counts its
           rarity and every rarer one. "Any card" is not in the list.
  species: {dex: name} for dex 1 to 1025.
  cards:   {card name: [dex, ...]} for each card name in a set or in a product promo that shows a Pokemon.
  sets:    {dex: {"any": [set slug, ...], "<ladder rarity>": [set slug, ...]}}.
  prints:  {dex: {"any": n, "<ladder rarity>": n}}. The slots of the Pokemon master set: one for each number and
           variant in each set. It does not count product promos.
Run: python3 -I tools/pokedex/build_dex.py tools/pokedex/species_names.csv app/PokeVendor/Resources
"""
import csv
import glob
import json
import os
import re
import sys

# The rarity ladder, rarest last (docs/proposals/wheel-challenges.md). A new rarity is one line.
LADDER = ["Illustration rare", "Shiny Ultra Rare", "Special illustration rare", "Secret Rare", "Hyper rare", "Mega Hyper Rare", "RGB Rare"]
# Trainer, tool, and energy cards that carry a Pokemon name but do not show the Pokemon as a card.
NOT_POKEMON = re.compile(r"\b(energy|doll|bag|fossil|candy|incense|stadium|tower|gym|lab|ball|spirit link|bike|dex|phone)\b", re.I)


def norm(text):
    text = text.replace("’", "'").replace("é", "e").lower()
    return re.sub(r"\s+([♀♂])", r"\1", text)


def load_species(csv_path):
    with open(csv_path, encoding="utf-8") as f:
        rows = [r for r in csv.DictReader(f) if r["local_language_id"] == "9"]
    return sorted((int(r["pokemon_species_id"]), r["name"]) for r in rows if int(r["pokemon_species_id"]) <= 1025)


def main(csv_path, resources):
    species = load_species(csv_path)
    patterns = [(dex, re.compile(r"(?<![a-z0-9])" + re.escape(norm(name)) + r"(?![a-z0-9])")) for dex, name in species]

    def match(card_name):
        if NOT_POKEMON.search(card_name):
            return []
        text = norm(card_name)
        hits = [(m.start(), m.end(), dex) for dex, pattern in patterns for m in pattern.finditer(text)]
        # A short name inside a longer match does not count (Porygon inside Porygon-Z).
        kept = [h for h in hits if not any(o != h and o[0] <= h[0] and h[1] <= o[1] for o in hits)]
        return sorted({h[2] for h in kept})

    cards, sets, prints = {}, {}, {}
    for path in sorted(glob.glob(os.path.join(resources, "Sets", "*.json"))):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        slug = data["slug"]
        seen = set()
        for p in data["prints"]:
            name = p["name"]
            if name not in cards:
                cards[name] = match(name)
            slot = (p["num"], p["variant"])
            if slot in seen:
                continue
            seen.add(slot)
            keys = ["any"] + ([p["rarity"]] if p.get("rarity") in LADDER else [])
            for dex in cards[name]:
                entry = sets.setdefault(dex, {})
                count = prints.setdefault(dex, {})
                for key in keys:
                    count[key] = count.get(key, 0) + 1
                    if slug not in entry.setdefault(key, []):
                        entry[key].append(slug)
    # The product promos. Their names go in the card map. The game lists the promo slots from the catalog.
    with open(os.path.join(resources, "catalog.json"), encoding="utf-8") as f:
        for product in json.load(f):
            for promo in product.get("promos", []):
                if promo["name"] not in cards:
                    cards[promo["name"]] = match(promo["name"])
    out = {
        "ladder": LADDER,
        "species": {str(dex): name for dex, name in species},
        "cards": {name: dexes for name, dexes in sorted(cards.items()) if dexes},
        "sets": {str(dex): sets[dex] for dex in sorted(sets)},
        "prints": {str(dex): prints[dex] for dex in sorted(prints)},
    }
    with open(os.path.join(resources, "pokedex.json"), "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, separators=(",", ":"))
    missing = [name for dex, name in species if dex not in sets]
    no_ir = [name for dex, name in species if dex not in sets or not any(r in sets[dex] for r in LADDER)]
    print(f"card names with a Pokemon: {len(out['cards'])} of {len(cards)}")
    print(f"species with no card in the game: {len(missing)} {missing[:30]}")
    print(f"species with no card of the ladder: {len(no_ir)}")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
