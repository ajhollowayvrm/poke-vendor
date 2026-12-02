"""Builds app/PokeVendor/Resources/pokedex.json for the Pokedex challenge (docs/52-series-update.md).

Input: species_names.csv (PokeAPI data/v2/csv/pokemon_species_names.csv) and every set file in Resources/Sets.
Output:
  species: [[dex, name], ...] for dex 1 to 1025.
  cards:   {card name: [dex, ...]} for each card name that shows a Pokemon.
  sets:    {dex: [[set slug, ...any rarity], [set slug, ...IR or better]]}.
Run: python3 -I tools/pokedex/build_dex.py tools/pokedex/species_names.csv app/PokeVendor/Resources
"""
import csv
import glob
import json
import os
import re
import sys

# The rarities that count as "IR or better" (Model/Pokedex.swift keeps the same list).
IR_PLUS = {"Illustration rare", "Special illustration rare", "Hyper rare", "Mega Hyper Rare", "Secret Rare", "Shiny Ultra Rare"}
# Trainer and energy cards that carry a Pokemon name but do not show the Pokemon as a card.
NOT_POKEMON = re.compile(r"\b(energy|doll|bag|fossil|candy|incense|stadium|tower|gym|lab|ball)\b", re.I)


def norm(text):
    text = text.replace("’", "'").replace("é", "e").lower()
    text = re.sub(r"\s+([♀♂])", r"\1", text)
    return text


def main(csv_path, resources):
    species = []
    for row in csv.DictReader(open(csv_path, encoding="utf-8")):
        dex = int(row["pokemon_species_id"])
        if row["local_language_id"] == "9" and dex <= 1025:
            species.append((dex, row["name"]))
    species.sort()
    patterns = [(dex, re.compile(r"(?<![a-z0-9])" + re.escape(norm(name)) + r"(?![a-z0-9])")) for dex, name in species]

    def match(card_name):
        if NOT_POKEMON.search(card_name):
            return []
        text = norm(card_name)
        hits = []
        for dex, pattern in patterns:
            for m in pattern.finditer(text):
                hits.append((m.start(), m.end(), dex))
        # A short name inside a longer match does not count (Porygon inside Porygon-Z).
        kept = [h for h in hits if not any(o != h and o[0] <= h[0] and h[1] <= o[1] for o in hits)]
        return sorted({h[2] for h in kept})

    cards = {}
    sets = {}
    for path in sorted(glob.glob(os.path.join(resources, "Sets", "*.json"))):
        data = json.load(open(path, encoding="utf-8"))
        slug = data["slug"]
        for p in data["prints"]:
            name = p["name"]
            if name not in cards:
                cards[name] = match(name)
            for dex in cards[name]:
                entry = sets.setdefault(dex, [[], []])
                if slug not in entry[0]:
                    entry[0].append(slug)
                if p.get("rarity") in IR_PLUS and slug not in entry[1]:
                    entry[1].append(slug)
    out = {
        "species": [[dex, name] for dex, name in species],
        "cards": {name: dexes for name, dexes in sorted(cards.items()) if dexes},
        "sets": {str(dex): sets[dex] for dex in sorted(sets)},
    }
    with open(os.path.join(resources, "pokedex.json"), "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, separators=(",", ":"))
    missing_any = [name for dex, name in species if dex not in sets]
    missing_ir = [name for dex, name in species if dex not in sets or not sets[dex][1]]
    print(f"card names with a Pokemon: {len(out['cards'])} of {len(cards)}")
    print(f"species with no card in the game: {len(missing_any)} {missing_any[:30]}")
    print(f"species with no IR+ card: {len(missing_ir)}")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
