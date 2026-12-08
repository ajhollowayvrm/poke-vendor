# 59. Challenge rules and the Pokémon master set

Built 2026-12-07 (phases 1 and 2 of [proposals/wheel-challenges.md](proposals/wheel-challenges.md)). The wheels, the pack
sourcing, and the giveaway pile are not built yet.

## The rules

The Pokédex challenge, the master set chase, and the Pokémon master set share one set of rules. The player sets them
on the start sheet. They do not change after the start. `ChallengeRules` (`Model/ChallengeRules.swift`) holds them.

| Rule | What counts |
| --- | --- |
| Rarity floor | The rarity and every rarer one. "Any card" counts all. |
| Promos count | Product promos count as slots, whatever their rarity. With the rule off, a promo never counts. |
| Pulls only | Only cards that the player pulls on or after the start day. A bought card does not count. |

- **The rarity ladder**, rarest last: Illustration rare, Shiny Ultra Rare, Special illustration rare, Secret Rare, Hyper
  rare, Mega Hyper Rare. The list is `LADDER` in `tools/pokedex/build_dex.py`. A new rarity is one line there. The
  file `Resources/pokedex.json` carries it to the game.
- **The floor "Illustration rare"** equals the old "IR or better" list.
- **A product promo** is a print with no set (`setSlug` nil) whose name, number, and variant are in a catalog product
  (`ProductPromos`). A promo copy of a set card is a separate slot from the set card.
- **Pulled** means `paid == nil` for a card and a slab. A bulk group is pulled when it came from a rip.
- **The series name** shows the rules, for example "Kanto Pokédex (SIR+, pulls only)". A name has "promos" when promos
  count.
- **A goal of size 0 cannot start.** The start sheet says why.
- **The size factor** applies to the Pokédex only: x1.2 for the floor Illustration rare or Shiny Ultra Rare, x1.35 for
  Special illustration rare or rarer, and x1.1 for pulls only. The region factor stays.

## Old saves

`ShortSeries.rules` is optional. A series with no rules reads `challengeRules`: `dexIRPlus` true gives the floor
Illustration rare with promos off. Any other old series gives any card with promos on. The old behavior stays.

## The Pokédex

`pokedex.json` holds, for each Pokémon, the sets by rarity (`sets`) and the number of prints by rarity (`prints`).
`Pokedex.goalDex(_:rules:)` and `Pokedex.sets(for:rules:)` take the rules. With promos on, a Pokémon that has a promo is
in the goal. The card map also holds the names of product promos.

## The master set chase on a set

The chase counts only the slots of the set at or above the floor (`chaseSlotCount`). With pulls only, it counts only the
binder cards that the player pulled on or after the start day (`chaseCards`). The finale uses the same count. The binder
does not change. Promos do not apply to a set, so the start sheet hides the toggle.

## The Pokémon master set

A goal inside the master set chase: one Pokémon, and every print in the game that shows it (a TAG TEAM or a LEGEND
counts, through `Pokedex.dex(for:)`). The series has `dexPokemon`. Only one master set chase runs at a time.

- **The slots** are one for each number and variant in each set, at or above the floor. With promos on, the promos of
  products that show the Pokémon are slots too. `Pokedex.slotCount` gives the size from the table. `Pokedex.slots`
  lists the slots from the set files.
- **Recording** follows the Pokédex (`registerPokemonSet`, called by `registerPokedex`): after each pack, before each
  sale, at each episode, and at End Day. A matching card that came in on or after the start day fills its slot, as
  pulled or bought. A pull replaces a bought mark. The cards stay in the regular Inventory.
- **Episodes** follow the master set chase: a new pulled slot adds 0.15, a new bought slot adds 0.07, and a goal near
  complete adds up to 0.4. The finale is the complete list: a long video, and the series ends. The binder value term
  does not apply.
- **The screens:** the start sheet has a Goal picker (Set master set or Pokémon master set), a search field with the
  size of each Pokémon under the rules, and the rule fields. The series card has "Open the slots": the slots by set,
  filled or missing, with a "Missing only" toggle. The slot list loads off the main thread.

### Sizes

Any card, Illustration rare or better, and Special illustration rare or better, before promos. The proposal listed
1/2/7/7 for the last column. That count left out Secret Rare. The ladder counts it, as the proposal text says.

| Pokémon | Any | IR+ | SIR+ | Promos |
| --- | --- | --- | --- | --- |
| Umbreon | 56 | 4 | 4 | 9 |
| Gengar | 75 | 5 | 5 | 10 |
| Charizard | 106 | 16 | 16 | 25 |
| Pikachu | 183 | 16 | 15 | 44 |

## Tests

`challengeRules` in `Hub/GameTests.swift`: the floor lists, the goal sizes, the size factors, the sizes above, the slot
lists, an old series and its save, pulls only, promos on and off, the Pokémon master set (slot fill, episode, finale),
and the chase with a floor.
