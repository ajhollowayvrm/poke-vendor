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

## Theme binders

Built 2026-12-13. AJ said on 2026-12-13: "2 master sets I want to do that aren't represented is 1) all of the team ups that
exist and 2) all of the mega attack rares. How can we show that in game." AJ explained: "The mega attack rares are like the
Scrafty, Gengar, Gardevoir, Lucario from Ascended Heroes that have the Japanese text of the attack on their front." AJ then
said to build it, and to leave out the 2019 World Championship deck cards.

A theme binder is a master set across sets. A rule picks the prints from all set files and from the promos of products.
It is a third binder kind, `BinderRef.theme(key)`, and it uses the code of the Pokémon binder. Nothing was copied: the slots,
the fill, the progress, the value, the tag, the completion reward, and the challenge take the new case.

### The two rules (`BinderTheme`, `Model/ThemeBinders.swift`)

| Theme | Rule | Slots |
| --- | --- | --- |
| TAG TEAM GX | The name holds " & " and ends in "GX" ("Pikachu & Zekrom GX" in a set, "Pikachu & Zekrom-GX" in a product) | 120 |
| Mega Attack Rare | The print has the rarity "Mega Attack Rare", or it is a product promo MEP 023, MEP 032, or MEP 033 | 10 |

- A slot is one print. A full art and an alternate art are separate slots. There is no rarity floor and no promos switch.
- Each theme lists the sets that can hold its prints (`BinderTheme.sets`). The test `themeBinders` reads every set file and
  fails when a set that the list does not name has a print of the theme.
- **TAG TEAM GX, 120 slots:** 103 set prints (Team Up 20, Unbroken Bonds 26, Unified Minds 24, Cosmic Eclipse 29, Hidden Fates
  3, 30th Celebration 1), 16 SM Black Star promos (SM166, SM167, SM168, SM169, SM191, SM192, SM193, SM201, SM210, SM217,
  SM229, SM230, SM240, SM241, SM247, SM248), and 143a/236 Togepi & Cleffa & Igglybuff-GX.
- **Mega Attack Rare, 10 slots:** Ascended Heroes 265 to 271 (Mega Froslass, Eelektross, Diancie, Hawlucha, Gengar, Scrafty,
  Dragonite), MEP 023 Mega Charizard X ex, MEP 032 Mega Gardevoir ex, and MEP 033 Mega Lucario ex.
- **Left out:** the 6 prints of the 2019 World Championship decks (AJ), the Jumbo (oversize) promos (memory
  `feedback_no_oversize_cards`), and the Japanese-only Mega Attack Rare cards.

### The save and the cards

- `GameData.themeBinders` and `GameData.completedThemeBinders` are Optional. `OwnedCard.themeBinder` and
  `ShortSeries.themeBinder` are Optional. An old save has none of them and loads.
- `inMasterSet` is true for a card in a theme binder. A card leaves its theme binder when it goes to the PC or the
  display case (`OwnedCard.binderRef` names its Pokémon or theme binder).
- The first completion pays reputation and followers, once, as a Pokémon binder does.

### In the game

- **Start.** Inventory, Collection, Sets: the button "New theme" beside "New set" and "New Pokémon" (`StartThemeBinderSheet`).
- **The binder.** `PokemonBinderView(ref:)` shows both kinds. The note under the bar tells the rule of the theme.
- **The fill.** `masterFillPlans`, `applyFill`, and the "Add N" offer take the theme binder. A pack of a set in
  `BinderTheme.sets` counts for a challenge rip.
- **The marks.** A theme binder hunts as each other binder does (Hunting, below).
- **The challenge.** A challenge on a theme binder is a slot challenge, as the Pokémon challenge is (`ShortSeries.isSlotSet`,
  `slotSetFits`). It has no rarity floor and no wheel mode. Pulls only works. The finale is the full binder.

### The relabel of Ascended Heroes 265 to 271

- The set file said "Ultra Rare". The pack odds already name the outcome "Mega Attack Rare" (7 prints, 0.0345 of a pack, in
  the Rare slot), so the odds do not change. The pack slots hold print indexes, so no pack code reads the rarity string.
- `tools/export/rip_set.py` has `RELABEL`: it changes only the label of the print. The odds still match on the card list
  rarity. A price refresh keeps the label. `fill_graded.py` puts the label in the "ultra" bucket, as before.
- The places that read the rarity string and now take "Mega Attack Rare": `Rip/CardFinish.swift` (same finish as Ultra Rare),
  `Model/RipCard.swift` (`hitTier`: medium), `Model/SetData.swift` (`rarityCodes`: "MAR"). The Pokédex ladder
  (`tools/pokedex/build_dex.py`) holds neither label, so a rarity floor does not change.

### The two missing cards

- `tools/export/extra_promos.json` holds them with real prices. `tools/export/add_extra_promos.py` adds them to
  `catalog.json`, and `fill_graded.py --new` fills the other grades. Run both after `catalog.py` and `fill_graded.py`.
- **143a/236** is a promo in the Small But Mighty Premium Collection (226128). The player opens the product to get it.
- **MEP 023** is a promo in the Mega Charizard X ex Ultra Premium Collection (654213, new in the catalog). The pack mix names
  16 of 18 packs. The product names the 16 as `known` and draws 2 packs from Phantasmal Flames and Mega Evolution
  (`mixGuess`). MEP 024 Oricorio ex is not in the product: it has no price data.
- The script marks MEP 023, 032, and 033 as full art (`catalog.py`, `FULL_ART_PROMOS`).

### Tests and screens

- `themeBinders` in `Hub/GameTests.swift`: the slot counts, the sets lists, a rip that fills an empty slot, the tag, a
  challenge, stop, an old save, and the Ascended Heroes odds (0.0345 of a pack, 20,000 packs, the finish and the code).
- The Charizard promo count in the sizes test went from 25 to 26: MEP 023 is a Charizard slot.
- Walker recipes: `route-themeBinder`, `state-theme-list`, `state-theme-fill-review`, and the sheet of "New theme". The
  fixture is `-uifx themes`.

### As built

Built as planned. One code path serves the Pokémon binder and the theme binder (`binderCards`, `binderSpares`,
`addToBinder`, `stopBinder`, `binderProgress`). A challenge on a theme binder has no wheel mode: the wheel needs a Pokémon or
a set. The Mega Charizard X ex Ultra Premium Collection has a guessed mix for 2 packs.

## Hunting

Built 2026-12-24. AJ asked: "Let's expand master set hunting. Like if we find a card at a show or something — in the rip
itself should show that it's a master set hit."

### The hit and the slot states

- A **master set hit** is a raw card whose exact printing (the slot key of the binder) fills an empty slot of a started
  binder: set, Pokémon, or theme. A slab is never a hit. A copy of a filled slot is never a hit. Condition has no effect.
- A slot is **filled** (a card is in the binder), **in inventory** (the player holds a raw copy), or **missing** (no copy).
  A mark on something for sale means missing only.
- One copy covers one slot. The set binders come first, then the Pokémon binders, then the theme binders.
- A copy that is on the way, listed, at a grader, or in a case is a copy, so its slot is not missing. A copy that is sold
  or promised (Rip & Ship, a giveaway, a mystery pack) is not.

### One computation

`MasterHunt` (`Model/MasterHunt.swift`) holds the empty slots of each open binder. `GameStore.masterHunt` builds it once for
each state of the data and the prices. Every mark, count, hunt list, and Add button reads it. The rip is the exception: it
reads `masterFillPlans` (`RipModel.masterHitList`), so the banner, the summary count, and the fill always agree.

The rip counts a card as a hit when the slot is not filled, also when the player holds another loose copy. The show marks
do not: there, a held copy means the player does not need one more.

### The rip

- A pulled card that is a hit gets the banner "MASTER SET HIT · <binder>" on the card and in the panel under it. A bulk card
  gets it too. A hit card also gets a ring and a star. The banner is static with Reduce Motion. No sound.
- The summary shows "Master set hits: N" with the cards and binders, above the fill. A challenge rip still fills by itself,
  and a regular rip still offers "Add N".

### The show

The floor header ("Master set: 5 needed on this floor"), each floor row, the vendor header (with the binder names), each
group row, and each item row carry the mark. The item row says "Master set hit · <binder>" and "fills slot 143 of 198". The
trade sheet, the trade binder, the trade offer, and the stash show the same badge. The trade sheet also counts the hits that
the picked trade brings. The spotter marks stay as they are: a card can carry both.

### The other places

Online listings, auction lots and the bid sheet, the card auction, game shop cases and buy-ins, saved items, hunting places,
collections and eBay lots, contacts, trade messages, and break results. A collection also says "Contains N master set hits
(~$X of the asking price)". The share is by market value. Rip & Ship, unopened mystery packs, and the player's own shelves
have no mark.

### Bringing it home

- **After a buy.** A panel offers "Put in <binder>" for each bought raw card that fills a slot. `GameStore.save` finds the
  new bought cards (`noteBoughtCards`), so each way to buy is covered. A card on its way waits, and the panel shows when it
  arrives. Skip keeps the card in Inventory.
- **Inventory.** The detail of a free card that fills a slot has "Add to <binder>".
- Each fill runs `applyFill`, with the review and the completion celebration of a rip fill.

### The hunt list

- Each binder screen has "Missing list": "23 to go · ~$412 at market", the cards in inventory with an Add button, and each
  missing card with its number, variant, and market price.
- "Hunt list" in Inventory, Collection, Sets merges all binders. It sorts by price or by binder.

### Tests

`master-hunting` (`Verify/MasterHuntingChecks.swift`): the marks at a show vendor, the offer and fill after a buy, the rip
hits against the fill plan, and the hunt list total.
