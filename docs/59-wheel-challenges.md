# 59. Challenge rules, the Pokémon master set, and the wheels

Built 2026-12-07 (all five phases of [proposals/wheel-challenges.md](proposals/wheel-challenges.md)). This file is the
complete reference for the feature: the rules, the goals, the wheels, the pack sourcing, the giveaway pile, the quality
table, and the values table. [52-series-update.md](52-series-update.md) and [19-prototype-values.md](19-prototype-values.md)
point here.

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
- **The size factor** applies to all three goals: x1.2 for the floor Illustration rare or Shiny Ultra Rare, x1.35 for
  Special illustration rare or rarer, and x1.1 for pulls only (`ChallengeRules.sizeFactor`, read by
  `GameStore.sizeFactor`). The Pokédex also keeps its region factor. The master set chase and the Pokémon master set have
  no region factor. An old series has the rules of its saved fields, so a chase from before the rules keeps a factor of 1.
  The factor multiplies the reach and the fatigue of each episode.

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
counts, through `Pokedex.dex(for:)`). The series has `dexPokemon`. Since 2026-12-08 the Pokémon master set is also a real binder, and a challenge runs on a binder that exists: see [60-master-set-challenges.md](60-master-set-challenges.md). One challenge runs on each binder, and several run at once.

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

## Wheel mode

Wheel mode is a start-time setting of `ChallengeRules` (`wheel`, a `PackRange`). The Pokédex challenge and both master set
goals have it. The code is in `Model/WheelChallenge.swift`, `Social/WheelSpinView.swift`, and
`Social/RecordEpisodeSheet.swift`. With wheel mode off, the series works as before.

| Goal | Wheel 1 (target) | Wheel 2 |
| --- | --- | --- |
| Set master set | none | The pack count |
| Pokémon master set | A set with a missing slot of the Pokémon | The pack count |
| Pokédex | A missing Pokémon of the goal | The pack count |

- **Pack ranges:** 1–10, 10–30, 20–40, and "Rip till you hit". Rip till you hit has no pack wheel. The episode opens
  every counting pack in hand, pack after pack, until the packs run out. For a set master set, it has no wheel at all:
  the target is any empty slot.
- **The spin** is on the series (`ShortSeries.spin`: the day, the Pokémon or set, the packs, and the re-spins used). It
  holds until the end of the day. The next day, it is gone and the player spins again. A day with no episode is a missed
  day, as before.
- **The re-spin** spins wheel 1 again. It picks another target. The first re-spin of a day is free. Each later re-spin
  costs 0.02 authenticity (`Balance.wheelRespinAuthenticity`). The pack count stays.
- **The spin screen** (`WheelSpinView`) is a full-screen cover. The wheel turns, slows, and lands, with haptic ticks that
  follow the slices, so they slow down. A hit haptic marks the result. It has no sound. With Reduce Motion, the wheel
  lands at once. The result is saved before the wheel turns. Reading the sets of a Pokémon is slow, so the screen reads
  the wheel 1 options off the main thread.
- **Counting packs:** set master set, the packs of the set. Pokémon master set, the packs of the wheel 1 set. Pokédex, the
  packs of every set that has a card of the target under the rules (`Pokedex.sets(for:rules:)`). A product counts the
  packs of those sets in its contents (`wheelPackCount`). The player opens whole products. A closed case counts none.
- **Record today's episode** shows the spin, the packs in hand that count, and the shortfall. It lists only the products
  that count. With fewer packs than the wheel says, the player can record a partial episode. Inventory "Record & Rip"
  lists a wheel series when every item counts. In Rip till you hit, the sheet picks every counting product and the
  player cannot pick fewer. Inventory "Record & Rip" lists the series only when the selection holds every counting
  product in hand.
- **Every wheel rip is Hits only.** `AppNav.startRip` makes a rip for a wheel series Hits only. The rip keeps the cards
  and the series counts them, as for any rip.
- **The episode** comes from the recorded rip (`RipEpisode.pulls`, `known`). `wheelOutcome` counts the packs that count
  and finds the first pack with a hit.

| Event | Quality |
| --- | --- |
| A pull of the target | + 0.6, and a celebrate haptic |
| Each pack over the wheel | - 0.03 |
| A partial episode | x the share of the packs opened, at least x0.5 |
| Any of them | The quality never goes below 0.2 |

- **A hit** is a pull that fills an empty slot of the target. Pokédex: a card of the Pokémon that counts under the rules,
  when the Pokédex had no card of it before the rip. Pokémon master set: a missing slot from the wheel 1 set. Set master
  set in Rip till you hit: any empty slot. A set master set with a pack wheel has no target.
- **Rip till you hit** has no wheel number, so it has no over-the-wheel penalty, no shortfall, and no partial episode.
  The rip opens every counting pack in hand and does not stop at a hit. The line says the pack of the first hit and the
  total. All the packs count for the series as usual. A run with no hit is still an episode.
- **The episode line:** "Kanto Pokédex (wheel 10–30), day 12: the wheel says Gengar and 8 packs. 49 of 151, +1 (...). No
  Gengar." A partial episode adds "I only found 4 of the 8 packs." Rip till you hit: "Got Gengar on pack 3 of 14." or "No
  Gengar in 14 packs."
- **A wheel series posts only from a recorded rip.** The card hides "Post today's episode". Only the finale can post from
  the card.
- **Old saves:** `ChallengeRules.wheel` and `ShortSeries.spin` are optional.

### Hits only and the god pack

The Hits only rip kept a card when it was in a hit slot or a hit. A god pack holds an Energy card, which is neither, so the
Energy went aside and did not show. The rip now keeps every card of a god pack (`RipModel.openAll`), as docs/18 says.

## The giveaway pile

Code: `Model/GiveawayPile.swift`. The Pokédex challenge and the master set chase have a pile, with the wheel on or off.

- **What goes in.** A raw card that a rip makes goes to the pile when it matches the rules of a running challenge but
  fills no empty slot. That is a duplicate of a filled slot, or a card of a Pokémon that the Pokédex has. The same rules
  decide each case: the rarity floor, promos, and the goal. Bulk (commons and uncommons that go to bulk) never goes in
  the pile. A card that fills a slot in one series stays out, even when it is a duplicate in the other.
- **How.** `commitPack` lists the new raw cards in `pendingPulls`. `registerPokedex` calls `sortPulls` first, so the
  records still show the slots as they were before the pack. A Hits only rip sorts all its packs in pull order. The set
  chase counts a slot as filled when the binder holds the print, or an earlier card of the chase does (a card pulled on or
  after the start day).
- **The status.** `.inGiveawayPile` has the rules of `.inGiveaway`: the card stays home, takes home space, and the
  insurance and the loss rules count it. `canProtect` is true. No sell, list, shelf, show, grade, rip, or trade path
  offers it, because each path takes only a card with no status. The Inventory filter is "In the giveaway pile". The
  series keeps the list (`ShortSeries.pile`). A card that left by another path drops out of the count.
- **The pile giveaway.** The series card shows "Give away the pile (N cards, $X)". It posts one giveaway of the whole
  pile (`SocialGiveaway.itemIDs`, optional, so an old save loads). The prize value is the sum of the cards. It runs 3 days
  and draws at End Day. The player pays one postage and one set of shipping supplies for the pile. Hunters, fatigue,
  and the one-giveaway-at-a-time limit work as in [58-social-giveaway.md](58-social-giveaway.md). Each card's cost goes to
  the costs. A cancel gives the cards back to the pile and costs trust, as for one item.
- **It is an episode.** The post counts as an episode of the series on its post day (`postShort`), so fatigue, the
  schedule, momentum, and the missed-day rule work. Its quality is 0.5, plus up to 0.8 for the pile value
  (`log10(value + 1) x 0.3`). It needs a day with no episode yet. For a wheel series, the pile episode uses that day, so
  the player cannot record a rip on the same day.
- **The finale waits.** With the goal complete, the finale cannot post while the pile has a card or a pile giveaway
  runs. The series card says why (`finaleWait`). The post functions refuse too.
- **Taking a card back.** The item detail of a pile card has "Take it back", with a warning that viewers may notice. It
  clears the status and adds the hidden act `pileTakeBack` ("Kept a card from the giveaway pile") to the log of
  [35-callouts.md](35-callouts.md). Witnesses: the series viewers. Weight: `log10(market) x 1.2 - 0.5`, from 0.1 to 3.
  Comes out each day: 2% at weight 1 and no witnesses. Decay: 5% a day. Proof chance: 80%. When it comes out, the callout
  system applies its costs and its four replies. The callout type is Fair openings.
- **A series that ends with cards in the pile** (a quit, or death by missed days) keeps the pile (`keepPile`,
  `ShortsState.leftoverPiles`). The cards stay in the pile, and no take-back act is logged. The End dialog says that the
  pile stays. The Shorts box shows a card for each leftover pile, with "Give away the pile (N cards, $X)". That giveaway is
  a plain giveaway post, not an episode, because the series is gone. A cancel gives the cards back to the leftover pile.
  "Take it back" still logs the act, with the views of the ended series as the witnesses. The finale cannot end a series
  with a pile, because the pile is empty then. AJ chose this rule on 2026-12-10. The old rule sent the cards home as
  take-back acts, and one quit with 79 cards caused 6 callouts.

## Quality and values

The quality of an episode starts from the goal. The wheel and the pile then change it. Each value is a constant in the
code: `Balance` in `Model/Shorts.swift` (`chase...`), `Model/WheelChallenge.swift` (`wheel...`), and
`Model/GiveawayPile.swift` (`pile...`).

| Goal | Quality of an episode |
| --- | --- |
| Pokédex | 0.5, plus 0.2 for each new pulled Pokémon and 0.1 for each new bought one (at most 1.0), plus the share done x 0.4, plus 1.0 for the finale |
| Master set chase, set goal | 0.5, plus 0.15 for each new pulled slot and 0.07 for each new bought slot (at most 1.0), plus `log10(value added + 1) x 0.25` (at most 0.6), plus the share done x 0.4, plus 1.0 for the finale |
| Pokémon master set | 0.5, plus 0.15 for each new pulled slot and 0.07 for each new bought slot (at most 1.0), plus the share done x 0.4, plus 1.0 for the finale |
| Pile giveaway | 0.5, plus `log10(value + 1) x 0.3` (at most 0.8) |

The wheel changes the quality of a recorded rip. The order is: the goal quality, plus 0.6 for a hit, less 0.03 for each pack
over the wheel, then x the share for a partial episode, with a floor of 0.2 (the quality table in "Wheel mode").

| Value | Number |
| --- | --- |
| Size factor, floor Illustration rare or Shiny Ultra Rare | x1.2 |
| Size factor, floor Special illustration rare or rarer | x1.35 |
| Size factor, pulls only | x1.1 |
| Pack ranges | 1–10, 10–30, 20–40, Rip till you hit |
| Free re-spins in one episode | 1 |
| A later re-spin | -0.02 authenticity |
| Hit of the target | +0.6 quality |
| Each pack over the wheel | -0.03 quality |
| Partial episode | x the share of the packs, at least x0.5 |
| Quality floor of a wheel episode | 0.2 |
| Pile giveaway episode | 0.5 + up to 0.8 |
| Take-back act weight | `log10(market) x 1.2 - 0.5`, from 0.1 to 3 |
| Take-back chance each day | 2% at weight 1, with no witnesses |
| Take-back decay and proof chance | 5% a day, 80% |

## Tests

`challengeRules` in `Hub/GameTests.swift`: the floor lists, the goal sizes, the size factors, the sizes above, the slot
lists, an old series and its save, pulls only, promos on and off, the Pokémon master set (slot fill, episode, finale),
the chase with a floor, and the size factor of both master set goals (and an old chase).

`wheelMode`: a series with no wheel mode, the suffix and an old save, the spin that holds for the day and resets the next
day, the free first re-spin and the paid second one, the counting packs for each goal (a product that does not count is
out), the Hits only start from the nav, the quality rules (hit, over, partial, the half floor), the episode line, Rip
till you hit (the first hit pack and the total, no hit, every counting product in the rip), the Pokémon master set hit, the set master set in both modes, and a Hits only
god pack that shows every card.

`giveawayPile`: a new slot pull stays out of the pile, a duplicate goes in (in the same pack and in a later pack), bulk never
goes in, no show, store, or giveaway path offers a pile card, a pile card can be protected, the Inventory filter, the
take-back (the status, the act, the weight that grows with the market), the pile giveaway (an episode, the pile value, one
postage, every card gone), the finale that waits for an empty pile, a series that ends with a pile (the pile stays, a cancel, a take-back, the draw), the Pokémon master set
pile, and an old save with a one-item giveaway that loads and draws.
