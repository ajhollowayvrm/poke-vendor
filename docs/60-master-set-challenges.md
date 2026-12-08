# 60. Master set challenges

Built 2026-12-08. AJ asked for this after the wheel challenges ([59-wheel-challenges.md](59-wheel-challenges.md)).
A master set challenge runs on a master set that already exists. It can record any rip. A rip fills the binder
by itself, and a regular rip can offer to do the same.

## Plan (the steps)

1. **A real Pokémon master set.** A binder in Inventory, Master sets, beside the set binders.
2. **A challenge starts on an existing binder.** It never makes a copy. Several run at once, one for each binder.
3. **Recording.** A challenge records any rip of product that counts for it. With several challenges, the player picks one first.
4. **The fill.** After a challenge rip, each pulled card that fills an empty slot goes into the binder. A review shows the cards, and they fly into the binder one by one.
5. **The offer.** After a regular rip, a button adds the cards that fill empty slots of a started master set.
6. **Tests and the walker.**

## The Pokémon binder

- `PokemonBinder` (`Model/PokemonBinders.swift`) holds the Pokédex number, the rarity floor, and the promos rule. The
  save field is `GameData.pokemonBinders` (optional). A binder that completes pays reputation and followers, once, as a
  set binder does (`completedPokemonBinders`).
- **The slots** are one for each print that shows the Pokémon, through `Pokedex.dex(for:)`, with the slot logic of
  `Pokedex.slotKey`. A TAG TEAM or a LEGEND counts.
- **Promos.** A product promo is a slot only when the binder has the promos rule on. The player picks the rule when the
  binder starts, and it does not change. With the rule off, a promo is never a slot, so a promo never fills the binder.
- **The cards.** A card in a Pokémon binder has `OwnedCard.dexBinder` (optional). A set binder card keeps `masterSet`.
  `inMasterSet` is true for both. `inSetBinder` is true for a set binder only, so the set binders do not change.
- **Stopping** a binder sends its cards back to Inventory and ends its challenge.
- **Old saves.** A Pokémon master set challenge from before this change gets a binder at load
  (`migratePokemonBinders`). The binder has the floor and the promos rule of the challenge. Each slot that the challenge
  got moves its free card into the binder. The challenge keeps `slotGot`, so its progress does not change.

## The challenge on a binder

- `ShortSeries.binder` gives the binder of a master set challenge: a set or a Pokémon. `masterSetSeries(for:)` finds the
  challenge of a binder. `series(id:)` finds any series. Master set code no longer uses `series(.masterSet)`.
- `startMasterSetSeries` and `startPokemonMasterSet` need a started binder. The Pokémon challenge takes the floor and
  the promos rule from its binder. The challenge sets only pulls only and the wheel.
- **The limit.** One challenge runs on each binder. The limit of four scheduled series at a time (docs/52) stays. It does
  not block two challenges.
- A challenge does not make the binder complete, and ending a challenge keeps the binder.

## Recording

- A master set challenge can record any rip, with wheel mode or without it. Without wheel mode, the rip is a normal
  filmed rip (Normal or Fast mode). Wheel mode keeps its own rules (Hits only, the spin, the counting packs of the spin).
- **Counting product.** Without wheel mode, a product counts when it holds a pack of a set in `binderSets`. A set binder:
  its set. A Pokémon binder: every set that has a print of the Pokémon under the rules of the binder. A set counts
  whether its slots are filled or not, because a pack always gives a chance and the rule stays simple. A closed case counts
  none: it opens first.
- **The choice.** The series card has a record button for each challenge. The Inventory Record & Rip tile asks which
  challenge when more than one can take the rip. The record sheet lists only the products that count for the chosen
  challenge. With more than one challenge, the sheet starts with a picker.

## The fill

- `masterFillPlans(ripID:)` lists, for each open binder, the cards of the rip that fill its empty slots. These are the
  raw cards of the rip with no status, and the bulk cards of the rip. One card fills one slot of one binder.
  The binders come in order: set binders first, then Pokémon binders.
- A copy of a filled slot has no plan. It stays in Inventory, or it goes to the giveaway pile when a challenge has a pile
  (Model/GiveawayPile.swift). The pile sorts the cards before the fill, so the fill never meets a pile card.
- **A challenge rip** fills the binder of the challenge by itself, at the last summary (`RipModel.runMasterFill`). The fill
  takes every empty slot of the binder, whatever the rarity floor of the challenge. The "New to the master set" review
  shows the cards. Then the episode posts as before, and the episode counts the new cards.
- **A regular rip** shows "Add N to <master set>" for each started master set that has cards to add. A tap runs the same
  fill and shows the same review. If the player skips, the cards stay in Inventory.
- **The review** (`Rip/MasterFillViews.swift`) shows up to 12 cards. Each card flies into the binder bar, one by one, with a
  haptic tick. The count in the bar goes up. A set that completes plays a ring, confetti, and a bigger haptic. It has no
  sound and no full-screen flash. With Reduce Motion, the cards go in at once.

## Tests

`masterSetChallenges` in `Hub/GameTests.swift`: a challenge on an existing binder makes no second binder, two challenges
run at once, the record sheet lists only counting products, a challenge rip fills empty slots and leaves duplicates out,
the regular "Add N" moves only empty-slot cards, and an old save with a Pokémon challenge gets a binder with the same
progress.
