# EX FireRed & LeafGreen (2004)

Set-specific data for EX FireRed & LeafGreen, the sixth set of the EX
Series. The shared pack template, pack order, and rarity system are in
[eras/ex.md](eras/ex.md). This file records the set data and every
exception. See [../13-sets.md](../13-sets.md) for the general
approach.

EX FireRed & LeafGreen has no Rare Holo ☆. Rare Holo ☆ starts with the
next set, EX Team Rocket Returns (see
[eras/ex.md](eras/ex.md#sets-that-break-the-template)).

## Release

| Field | Value | Source |
|---|---|---|
| English release date | August 30, 2004 | Bulbapedia |
| Japanese source set | Flight of Legends, April 9, 2004 | Bulbapedia |
| Set number | #21 (English), #22 (Japanese) | Bulbapedia |
| Set code | Not confirmed in a fetched source | — |
| Total | 116 cards (English), 82 cards (Japanese) | Bulbapedia |

### Cards per rarity

| Rarity | Count | Source |
|---|---|---|
| Common | 36 | Bulbapedia set list (wiki text, 2026-09-12) |
| Uncommon | 36 | Bulbapedia set list (wiki text, 2026-09-12) |
| Rare | 14 | Bulbapedia set list (wiki text, 2026-09-12) |
| Rare Holo | 17 | Bulbapedia set list (wiki text, 2026-09-12) |
| Rare Holo ex | 9 | Bulbapedia set list (wiki text, 2026-09-12) |
| Secret Rare | 4 | Bulbapedia set list (wiki text, 2026-09-12) |
| **Total** | **116** | Sum of the rows |

Bulbapedia also lists 2 additional cards that do not come from booster
packs: a Wartortle (50/112) with a "Prerelease" stamp, and a Prof. Oak's
Research (98/112) from the Professor Program 2004–2005. The table does
not count them.

Secret Rare cards, numbered past the printed 112-card main set
(Bulbapedia):

| Number | Card | Type |
|---|---|---|
| 113/112 | Charmander | Fire |
| 114/112 | Articuno ex | Water |
| 115/112 | Moltres ex | Fire |
| 116/112 | Zapdos ex | Lightning |

## Pack structure

Follows the era's pack template
([eras/ex.md](eras/ex.md#pack-contents)): 9 cards per pack.
**Confidence: community estimate.** A box-count source (Elite Fourum)
gives this set 5 commons and 2 uncommons per pack, worked out below.

| Slot | Count | Can hold |
|---|---|---|
| Common | 5 | Common |
| Uncommon | 2 | Uncommon |
| Rare slot | 1 | Rare, Rare Holo, Rare Holo ex, or Secret Rare |
| Reverse holo slot | 1 | Reverse Holo of a Common, Uncommon, or Rare |

Box: 36 packs (Bulbapedia merchandise page). The box-count source gives
180 commons and 72 uncommons per box, which divide evenly to 5 and 2
per pack.

## Pack order

**Confidence: unknown.** No primary source (a photo or video of an
opened pack) was found for this set. See
[eras/ex.md](eras/ex.md#pack-order) for the one low-confidence
secondary claim that applies to the era in general.

### Where the hit sits

Not confirmed. If the era's one secondary claim holds, the hit sits at
position 8 or 9 of 9, inside the last three cards. No source confirms
this for EX FireRed & LeafGreen specifically. A Secret Rare, when
pulled, occupies the rare slot in place of a Rare, Rare Holo, or Rare
Holo ex.

## Rarities and hit odds

Source: Elite Fourum's "Guide to early EX Series pull rates," as a
36-pack (one box) breakdown. **Confidence: community estimate** for
every row. This is one of the five sets that
[eras/ex.md](eras/ex.md#open-topics) flagged as unresolved; this
research pass extracted the box counts directly from the thread.

| Rarity | Count per 36-pack box | Odds per pack | Confidence |
|---|---|---|---|
| Common | 180 | Every pack | Community estimate |
| Uncommon | 72 | Every pack | Community estimate |
| Rare | 24 | 1 in 1.5 | Community estimate |
| Rare Holo | 8 | 1 in 4.5 | Community estimate |
| Rare Holo ex | 3 | 1 in 12 | Community estimate |
| Secret Rare | 1 | 1 in 36 | Community estimate |

The Rare, Rare Holo, Rare Holo ex, and Secret Rare counts (24 + 8 + 3 +
1 = 36) add up to exactly one card per pack across the 36-pack box,
matching a single rare slot.

**Default for the simulation:** use the box-count column above.

## Special subsets and mechanics

- **Kanto focus.** Bulbapedia: the set covers Generation I Pokémon and
  is described as "the first main expansion from the PCG Era."
- **Two Theme Decks:** FireRed (Water/Fire) and LeafGreen
  (Grass/Lightning) (Bulbapedia).
- **Legendary bird trio as Secret Rares.** Articuno ex, Moltres ex, and
  Zapdos ex sit past the printed 112-card total, alongside a Secret
  Rare Charmander (Bulbapedia).
- **No Rare Holo ☆.** Rare Holo ☆ starts with the next set, EX Team
  Rocket Returns (see
  [eras/ex.md](eras/ex.md#sets-that-break-the-template)).
- **God packs:** no source found. Confidence: unknown.

## Error prints in the game

- Magikarp 67/112 has two error prints: "Normal (Rarity error)" (10% of the pulls, price × 2.75) and "Reverse holo (Rarity error, Energy)" (10%).
- The reverse holo has no real sales. Its price is the normal reverse holo price × 1.0, and it shows "est." (AJ approved this estimate on 2026-12-03).
- A dealer prices the error print at the error price. A naive seller prices it as the normal print. The set file lists the error prints in its `errors` list, and `tools/export/add_errors.py` writes it from `tools/export/errors.json` (docs/13-sets.md, Error prints). An error print is not in the master set count.

## Sealed products

Follows the era's sealed product template
([eras/ex.md](eras/ex.md#sealed-product-template)).

| Product | Packs | Notes |
|---|---|---|
| Booster Box | 36 | Standard box. |
| Theme Deck | 0 (fixed 60-card deck) | FireRed and LeafGreen versions (Bulbapedia). |

Collation: unknown. Model each pack as an independent draw.

<!-- product-catalog:start (generated by tools/ppt/sealed_catalog.py; do not edit) -->
### Product catalog

Every physical sealed product that the TCGplayer catalog (TCGCSV) lists for this set, fetched 2026-09-12. Code cards, and deck products with no booster pack (fixed cards, no random pull), are left out.

- **Packs** is the number of booster packs. **Packs from** names the source: the TCGplayer description, the product name, the Bulbapedia TCG merchandise page for the series, the set file's own table (Build & Battle Stadium: boxes × 4 plus the extra packs), or a default for the kind (booster box 36, booster bundle 6, Build & Battle Box 4). Check a default before the game uses it. "Research" means a researched entry in `tools/ppt/sealed_overrides.json`, with its sources. "(raised)" means that Bulbapedia and the TCGplayer description show a higher count than the first read. For a listing of several units, such as "[Set of 3]" or "Mini Tins 5-Pack", Packs is the total for all units.
- **Pack mix** is the number of packs from each set, from `tools/ppt/sealed_contents.py`. Mixes are typical, not guaranteed. "unknown set" means that no source names the set. "<series> Series (set unknown)" means that the source names only the series.
- **Mix confidence**: Exact (every pack has a named set), Partial (some packs have no named set), Product set (a single-set product with no mix stated), Conflict (the sources disagree), or Unknown (no mix).
- **Holds** is what a case or a display holds.
- **Release** is the quarter from the TCGplayer release date. "(set)" means the quarter of the set's release date.
- **PPT price** is Yes when PokemonPriceTracker has a price. Prices are in `tools/ppt/cache/sealed/`, not in the docs.

TCGplayer group `1419`: 3 products.

| TCGplayer ID | Product | Kind | Packs | Packs from | Pack mix | Mix confidence | Holds | Release | PPT price |
|---|---|---|---|---|---|---|---|---|---|
| 488312 | FireRed & LeafGreen Single Pack Blister | Blister | 1 | Description | 1 EX FireRed & LeafGreen | Exact | — | 2004 Q3 (set) | No |
| 98945 | FireRed & LeafGreen Booster Box | Booster box | 36 | Kind default | 36 EX FireRed & LeafGreen | Product set | — | 2004 Q3 (set) | No |
| 98946 | FireRed & LeafGreen Booster Pack | Booster pack | 1 | Kind default | 1 EX FireRed & LeafGreen | Product set | — | 2004 Q3 (set) | Yes |
<!-- product-catalog:end -->

## Card list

Every card in the set, with its variants. Source: the TCGdex API (set `ex6`), fetched 2026-09-12. The list has 116 cards.

- **Rarity** is the TCGdex rarity name. It can differ from the name in the rarity list below.
- **Variants** are the print versions that TCGdex records for the card. A pattern in parentheses is the foil pattern, for example "Reverse holo (Poké Ball pattern)". "1st Edition" is a stamp.
- A variant in this list can come from a product other than a booster pack.
- Where TCGdex records no Normal, Holo, or Reverse holo version of a card, the list adds that print type from the TCGplayer catalog (TCGCSV group `1419`, fetched 2026-09-12). This added 23 variants.

| No. | Card | Category | Rarity | Variants |
|---|---|---|---|---|
| 1/112 | Beedrill | Pokémon (Grass) | Rare | Holo, Reverse holo (Energy), Normal |
| 2/112 | Butterfree | Pokémon (Grass) | Rare | Holo, Reverse holo (Energy), Normal |
| 3/112 | Dewgong | Pokémon (Water) | Rare | Holo, Holo (Energy), Normal, Reverse holo |
| 4/112 | Ditto | Pokémon (Colorless) | Rare | Holo, Reverse holo (Energy), Normal |
| 5/112 | Exeggutor | Pokémon (Psychic) | Rare | Holo, Reverse holo (Energy), Normal |
| 6/112 | Kangaskhan | Pokémon (Colorless) | Rare | Holo, Reverse holo (Energy), Normal |
| 7/112 | Marowak | Pokémon (Fighting) | Rare | Holo, Reverse holo (Energy), Normal |
| 8/112 | Nidoking | Pokémon (Fighting) | Rare | Holo, Reverse holo (Energy), Normal |
| 9/112 | Nidoqueen | Pokémon (Fighting) | Rare | Holo, Reverse holo (Energy), Holo (Jeremy maron), Normal |
| 10/112 | Pidgeot | Pokémon (Colorless) | Rare | Holo, Reverse holo (Energy), Holo (Takashi yoneda), Holo (Jeremy maron), Holo (Hiroki yano), Holo (Jimmy ballard), Normal |
| 11/112 | Poliwrath | Pokémon (Water) | Rare | Holo, Reverse holo (Energy) |
| 12/112 | Raichu | Pokémon (Lightning) | Rare | Holo, Reverse holo (Energy), Normal |
| 13/112 | Rapidash | Pokémon (Fire) | Rare | Holo, Reverse holo (Energy), Normal |
| 14/112 | Slowbro | Pokémon (Psychic) | Rare | Holo, Reverse holo (Energy), Normal |
| 15/112 | Snorlax | Pokémon (Colorless) | Rare | Holo, Reverse holo (Energy) |
| 16/112 | Tauros | Pokémon (Colorless) | Rare | Holo, Reverse holo (Energy), Normal |
| 17/112 | Victreebel | Pokémon (Grass) | Rare | Holo, Reverse holo (Energy) |
| 18/112 | Arcanine | Pokémon (Fire) | Rare | Normal, Reverse holo (Energy) |
| 19/112 | Chansey | Pokémon (Colorless) | Rare | Normal, Reverse holo (Energy) |
| 20/112 | Cloyster | Pokémon (Water) | Rare | Normal, Reverse holo (Energy) |
| 21/112 | Dodrio | Pokémon (Colorless) | Rare | Normal, Reverse holo (Energy) |
| 22/112 | Dugtrio | Pokémon (Fighting) | Rare | Normal, Reverse holo (Energy) |
| 23/112 | Farfetch'd | Pokémon (Colorless) | Rare | Normal, Reverse holo (Energy) |
| 24/112 | Fearow | Pokémon (Colorless) | Rare | Normal, Reverse holo (Energy) |
| 25/112 | Hypno | Pokémon (Psychic) | Rare | Normal, Reverse holo (Energy) |
| 26/112 | Kingler | Pokémon (Water) | Rare | Normal, Reverse holo (Energy) |
| 27/112 | Magneton | Pokémon (Lightning) | Rare | Normal, Reverse holo (Energy) |
| 28/112 | Primeape | Pokémon (Fighting) | Rare | Normal, Reverse holo (Energy) |
| 29/112 | Scyther | Pokémon (Grass) | Rare | Normal, Reverse holo (Energy) |
| 30/112 | Tangela | Pokémon (Grass) | Rare | Normal, Reverse holo (Energy) |
| 31/112 | Charmeleon | Pokémon (Fire) | Uncommon | Normal, Reverse holo (Energy) |
| 32/112 | Drowzee | Pokémon (Psychic) | Uncommon | Normal, Holo (Energy), Reverse holo |
| 33/112 | Exeggcute | Pokémon (Psychic) | Uncommon | Normal, Reverse holo (Energy) |
| 34/112 | Haunter | Pokémon (Psychic) | Uncommon | Normal, Reverse holo (Energy) |
| 35/112 | Ivysaur | Pokémon (Grass) | Uncommon | Normal, Reverse holo (Energy) |
| 36/112 | Kakuna | Pokémon (Grass) | Uncommon | Normal, Reverse holo (Energy) |
| 37/112 | Lickitung | Pokémon (Colorless) | Uncommon | Normal, Reverse holo (Energy) |
| 38/112 | Mankey | Pokémon (Fighting) | Uncommon | Normal, Reverse holo (Energy) |
| 39/112 | Metapod | Pokémon (Grass) | Uncommon | Normal, Reverse holo (Energy) |
| 40/112 | Nidorina | Pokémon (Grass) | Uncommon | Normal, Reverse holo (Energy), Normal (Jeremy maron) |
| 41/112 | Nidorino | Pokémon (Grass) | Uncommon | Normal, Reverse holo (Energy) |
| 42/112 | Onix | Pokémon (Fighting) | Uncommon | Normal, Reverse holo (Energy) |
| 43/112 | Parasect | Pokémon (Grass) | Uncommon | Normal, Reverse holo (Energy) |
| 44/112 | Persian | Pokémon (Colorless) | Uncommon | Normal, Reverse holo (Energy) |
| 45/112 | Pidgeotto | Pokémon (Colorless) | Uncommon | Normal, Reverse holo (Energy), Normal (Takashi yoneda), Normal (Jeremy maron), Normal (Hiroki yano), Normal (Jimmy ballard) |
| 46/112 | Poliwhirl | Pokémon (Water) | Uncommon | Normal, Reverse holo (Energy) |
| 47/112 | Porygon | Pokémon (Colorless) | Uncommon | Normal, Reverse holo (Energy) |
| 48/112 | Raticate | Pokémon (Colorless) | Uncommon | Normal, Reverse holo (Energy) |
| 49/112 | Venomoth | Pokémon (Grass) | Uncommon | Normal, Reverse holo (Energy) |
| 50/112 | Wartortle | Pokémon (Water) | Uncommon | Normal, Reverse holo (Energy), Normal (Prerelease), Normal (Hiroki yano) |
| 51/112 | Weepinbell | Pokémon (Grass) | Uncommon | Normal, Reverse holo (Energy) |
| 52/112 | Wigglytuff | Pokémon (Colorless) | Uncommon | Normal, Reverse holo (Energy) |
| 53/112 | Bellsprout | Pokémon (Grass) | Common | Normal, Reverse holo (Energy) |
| 54/112 | Bulbasaur | Pokémon (Grass) | Common | Normal, Reverse holo (Energy) |
| 55/112 | Bulbasaur | Pokémon (Grass) | Common | Normal, Reverse holo (Energy) |
| 56/112 | Caterpie | Pokémon (Grass) | Common | Normal, Reverse holo (Energy) |
| 57/112 | Charmander | Pokémon (Fire) | Common | Normal, Reverse holo (Energy) |
| 58/112 | Charmander | Pokémon (Fire) | Common | Normal, Reverse holo (Energy) |
| 59/112 | Clefairy | Pokémon (Colorless) | Common | Normal, Reverse holo (Energy) |
| 60/112 | Cubone | Pokémon (Fighting) | Common | Normal, Reverse holo (Energy) |
| 61/112 | Diglett | Pokémon (Fighting) | Common | Normal, Reverse holo (Energy) |
| 62/112 | Doduo | Pokémon (Colorless) | Common | Normal, Reverse holo (Energy) |
| 63/112 | Gastly | Pokémon (Psychic) | Common | Normal, Reverse holo (Energy) |
| 64/112 | Growlithe | Pokémon (Fire) | Common | Normal, Reverse holo (Energy) |
| 65/112 | Jigglypuff | Pokémon (Colorless) | Common | Normal, Reverse holo (Energy) |
| 66/112 | Krabby | Pokémon (Water) | Common | Normal, Reverse holo (Energy) |
| 67/112 | Magikarp | Pokémon (Water) | Common | Normal, Reverse holo (Energy), Normal (Rarity error), Reverse holo (Rarity error, Energy) |
| 68/112 | Magnemite | Pokémon (Lightning) | Common | Normal, Reverse holo (Energy) |
| 69/112 | Meowth | Pokémon (Colorless) | Common | Normal, Reverse holo (Energy) |
| 70/112 | Nidoran♀ | Pokémon (Grass) | Common | Normal, Reverse holo (Energy), Normal (Jeremy maron) |
| 71/112 | Nidoran♂ | Pokémon (Grass) | Common | Normal, Reverse holo (Energy) |
| 72/112 | Paras | Pokémon (Grass) | Common | Normal, Reverse holo (Energy) |
| 73/112 | Pidgey | Pokémon (Colorless) | Common | Normal, Reverse holo (Energy), Normal (Takashi yoneda), Normal (Jeremy maron), Normal (Hiroki yano), Normal (Jimmy ballard) |
| 74/112 | Pikachu | Pokémon (Lightning) | Common | Normal, Reverse holo (Energy) |
| 75/112 | Poliwag | Pokémon (Water) | Common | Normal, Reverse holo (Energy) |
| 76/112 | Ponyta | Pokémon (Fire) | Common | Normal, Reverse holo (Energy) |
| 77/112 | Rattata | Pokémon (Colorless) | Common | Normal, Reverse holo (Energy) |
| 78/112 | Seel | Pokémon (Water) | Common | Normal, Reverse holo (Energy) |
| 79/112 | Shellder | Pokémon (Water) | Common | Normal, Reverse holo (Energy) |
| 80/112 | Slowpoke | Pokémon (Psychic) | Common | Normal, Reverse holo (Energy) |
| 81/112 | Spearow | Pokémon (Colorless) | Common | Normal, Reverse holo (Energy) |
| 82/112 | Squirtle | Pokémon (Water) | Common | Normal, Reverse holo (Energy) |
| 83/112 | Squirtle | Pokémon (Water) | Common | Normal, Reverse holo (Energy), Normal (Hiroki yano) |
| 84/112 | Venonat | Pokémon (Grass) | Common | Normal, Reverse holo (Energy) |
| 85/112 | Voltorb | Pokémon (Lightning) | Common | Normal, Reverse holo (Energy) |
| 86/112 | Weedle | Pokémon (Grass) | Common | Normal, Reverse holo (Energy) |
| 87/112 | Bill's Maintenance | Trainer (Supporter) | Uncommon | Normal, Reverse holo (Energy), Normal (Takashi yoneda), Normal (Jimmy ballard) |
| 88/112 | Celio's Network | Trainer (Supporter) | Uncommon | Normal, Reverse holo (Energy), Normal (Takashi yoneda), Normal (Jeremy maron), Normal (Hiroki yano), Normal (Jimmy ballard), Normal (Michael gonzalez) |
| 89/112 | Energy Removal 2 | Trainer (Item) | Uncommon | Normal, Reverse holo (Energy), Normal (Curran hill) |
| 90/112 | Energy Switch | Trainer (Item) | Uncommon | Normal, Reverse holo (Energy) |
| 91/112 | EXP. ALL | Trainer (Tool) | Uncommon | Normal, Reverse holo (Energy) |
| 92/112 | Great Ball | Trainer (Item) | Uncommon | Normal, Reverse holo (Energy), Normal (Jeremy maron) |
| 93/112 | Life Herb | Trainer (Item) | Uncommon | Normal, Reverse holo (Energy) |
| 94/112 | Mt. Moon | Trainer (Stadium) | Uncommon | Normal, Reverse holo (Energy) |
| 95/112 | Poké Ball | Trainer (Item) | Uncommon | Normal, Reverse holo (Energy) |
| 96/112 | PokéDex (HANDY909) | Trainer (Item) | Uncommon | Normal, Reverse holo (Energy) |
| 97/112 | Pokémon Reversal | Trainer (Item) | Uncommon | Normal, Reverse holo (Energy), Normal (Curran hill), Normal (Michael gonzalez) |
| 98/112 | Prof. Oak's Research | Trainer (Supporter) | Uncommon | Normal, Reverse holo (Energy), Normal (Professor program) |
| 99/112 | Super Scoop Up | Trainer (Item) | Uncommon | Normal, Reverse holo (Energy) |
| 100/112 | VS Seeker | Trainer (Item) | Uncommon | Normal, Reverse holo (Energy) |
| 101/112 | Potion | Trainer (Item) | Common | Normal, Reverse holo (Energy) |
| 102/112 | Switch | Trainer (Item) | Common | Normal, Reverse holo (Energy) |
| 103/112 | Multi Energy | Energy (Special) | Rare | Normal, Reverse holo (Energy) |
| 104/112 | Blastoise ex | Pokémon (Water) | Rare | Holo, Normal (Hiroki yano) |
| 105/112 | Charizard ex | Pokémon (Fire) | Rare | Holo |
| 106/112 | Clefable ex | Pokémon (Colorless) | Rare | Holo, Normal |
| 107/112 | Electrode ex | Pokémon (Lightning) | Rare | Holo |
| 108/112 | Gengar ex | Pokémon (Psychic) | Rare | Holo |
| 109/112 | Gyarados ex | Pokémon (Water) | Rare | Holo, Normal |
| 110/112 | Mr. Mime ex | Pokémon (Psychic) | Rare | Holo, Normal |
| 111/112 | Mr. Mime ex | Pokémon (Psychic) | Rare | Holo, Normal |
| 112/112 | Venusaur ex | Pokémon (Grass) | Rare | Holo |
| 113/112 | Charmander | Pokémon (Fire) | Rare | Holo, Normal |
| 114/112 | Articuno ex | Pokémon (Water) | Rare | Holo |
| 115/112 | Moltres ex | Pokémon (Fire) | Rare | Holo, Normal |
| 116/112 | Zapdos ex | Pokémon (Lightning) | Rare | Holo, Normal |

## Slot map

How the game builds one pack from the card list. Each row is one
outcome of one slot. The game picks one outcome for each card in the
slot, then picks one card at random from the cards that match the row.

- **Slot** and **Count** come from the pack structure above.
- **Rarity list entry** links the outcome to the stop rule.
- **TCGdex rarity** and **Variant** match the card list exactly.
- **Cards** limits the matching cards: `All`, `Nos. a–b`, `Not nos. a–b`,
  `Part: <card list table>`, or `Category: <category>`.
- **Odds in slot** is the chance of the outcome for one card in the
  slot. `Rest` is the remainder. `—` means no source gives the odds.
- A variant that no row uses does not come from booster packs.

TCGdex lists one "Rare" rarity for this set, holding the non-holo
Rares (Normal variant), the Rare Holo (Holo variant), the 9 Rare Holo
ex cards, and the 4-card Secret Rare group (both Holo variant). The
Cards column picks the ex cards out by number, from the 104–112/112
range Bulbapedia gives, and the Secret Rare cards from the 113–116/112
range.

| Slot | Count | Outcome | Rarity list entry | TCGdex rarity | Variant | Cards | Odds in slot |
|---|---|---|---|---|---|---|---|
| Common | 5 | Common | Common | Common | Normal | All | 100% |
| Uncommon | 2 | Uncommon | Uncommon | Uncommon | Normal | All | 100% |
| Reverse holo | 1 | Reverse holo | Reverse holo | Common, Uncommon, Rare | Reverse holo (Energy) | All | 100% |
| Rare slot | 1 | Secret Rare | Secret Rare | Rare | Holo | Nos. 113–116 | 1 in 36 |
| Rare slot | 1 | Rare Holo ex | Rare Holo ex | Rare | Holo | Nos. 104–112 | 1 in 12 |
| Rare slot | 1 | Rare Holo | Rare Holo | Rare | Holo | Not nos. 104–116 | 1 in 4.5 |
| Rare slot | 1 | Rare | Rare | Rare | Normal | Not nos. 104–116 | Rest |

## Rarity list

The stop rule menu on the rip screen shows this list (see
[../18-ripping.md](../18-ripping.md#the-stop-rule)). The list goes from
the most common entry to the rarest entry. This set's box-count data
keeps the rarity order Rare > Rare Holo > Rare Holo ex > Secret Rare,
matching the era rarity system's usual order. This set has no Rare
Holo ☆.

| # | Entry | Type | Odds per pack | Default stop |
|---|---|---|---|---|
| 1 | Common | Rarity | Every pack | No |
| 2 | Uncommon | Rarity | Every pack | No |
| 3 | Reverse holo | Variant | Every pack | No |
| 4 | Rare | Rarity | 1 in 1.5 | Yes |
| 5 | Rare Holo | Rarity | 1 in 4.5 | Yes |
| 6 | Rare Holo ex | Rarity | 1 in 12 | Yes |
| 7 | Secret Rare | Rarity | 1 in 36 | Yes |

## Sources

- [Bulbapedia — EX FireRed & LeafGreen (TCG)](https://bulbapedia.bulbagarden.net/wiki/EX_FireRed_%26_LeafGreen_(TCG))
- [Bulbapedia — Booster pack (TCG)](https://bulbapedia.bulbagarden.net/wiki/Booster_pack_(TCG))
- [Bulbapedia — EX TCG Series merchandise](https://bulbapedia.bulbagarden.net/wiki/EX_TCG_Series_merchandise)
- [Elite Fourum — Guide to early EX Series pull rates](https://www.elitefourum.com/t/guide-to-early-ex-series-pull-rates/30710)
- [NinePocket — The Pokémon Pack Trick](https://www.ninepocket.net/guides/pokemon-pack-trick)

## Open topics

- **Two unlabeled promotional cards.** A fetched summary mentions 2
  further cards tied to this set with no stated rarity. Searched
  2026-09-12: no source found that names or classifies them.
- **Set code.** Not confirmed in a fetched source.
- **Pack order and hit position.** Searched 2026-09-12: no source
  found beyond the one low-confidence secondary claim in
  [eras/ex.md](eras/ex.md#pack-order).
- **Rarity list odds:** no source gives odds for Rare beyond the
  computed 1 in 1.5. The era's rarity system decides the place of any
  entry with no odds.
