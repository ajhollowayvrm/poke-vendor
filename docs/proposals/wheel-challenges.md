# Proposal: wheel challenges for the master set chase and the Pokédex challenge

**Status: built** (2026-12-07). All five phases are built. The reference is [59-wheel-challenges.md](../59-wheel-challenges.md). AJ asked for it: "There's a format I love watching on YouTube where you start with
either a particular in-progress masterset or a particular Pokemon (Pokédex challenge) and you're trying to finish the
masterset or get a card for each Pokemon. Sometimes it's all IRs and SIRs, sometimes promos count etc. the extra cards
or dupes get given away. Then you pick a random Pokemon if you're doing the Pokédex and a random amount of packs. Of
course you need to be able to source the packs to do the challenge but I love that content and wanna do it in game.
Let's plan it."

## AJ's choices (2026-12-07)

| Topic | Choice |
| --- | --- |
| Structure | Upgrade the existing **Master set chase** and **Pokédex challenge**. Do not add a new format. |
| Goals | Three goals: a **set master set** (exists), a **Pokémon master set** (new: every card of one Pokémon), and the **Pokédex** (exists). |
| Rules | All of these are settings, and the player can combine them: a **rarity floor**, **promos count**, and **pulls only**. |
| Rarity floor | One list of the top rarities, rarest last. The player picks one, and that rarity or a rarer one counts. |
| Pile cards | The player can take a pile card back, but people may notice: a callout costs trust, viewers, and credibility. |
| Extras | A **giveaway pile**. The player gives the pile away with the giveaway post ([58-social-giveaway.md](../58-social-giveaway.md)). |
| Pack ranges | 1–10, 10–30, 20–40, and **Rip till you hit**: open every counting pack in hand, with no wheel count. |
| Re-spin | One free re-spin each episode. A second re-spin costs a little trust. |
| Day limit | No day limit. |
| Rips | Every challenge rip is **Hits only**. A god pack shows all its cards. |

## What exists now

- **Master set chase** ([32-short-form-video.md](../32-short-form-video.md), [52-series-update.md](../52-series-update.md)):
  a daily episode about one master set that the player started. Pulled and bought cards fill the binder.
- **Pokédex challenge:** one region or the National Dex, with "any card" or "IR or better". Pulled and bought cards
  count. `Model/Pokedex.swift` reads `Resources/pokedex.json` from `tools/pokedex/build_dex.py`.
- **Record & Rip** (`Social/RecordEpisodeSheet.swift`): the player picks sealed product in hand, and the rip is the
  episode.
- **The giveaway post** (`Model/Giveaway.swift`): one item, 3 days of entries, a draw at End Day, hunters, and limits.

What is missing: the Pokémon master set, the SIR rule, the promo rule, the pulls-only rule, the two wheels, the pack
sourcing check, and the giveaway pile.

## 1. The three goals

| Goal | What fills it | Example size (any / IR+ / SIR+) |
| --- | --- | --- |
| Set master set | One copy of each print of one set: each number in each variant (exists) | Depends on the set |
| Pokémon master set (new) | One copy of each print in the game that shows one Pokémon | Umbreon 56 / 4 / 1 · Gengar 75 / 5 / 2 · Charizard 106 / 16 / 7 · Pikachu 183 / 16 / 7 |
| Pokédex | One card of each Pokémon in a region or the National Dex (exists) | Kanto 151 with any card, 81 with IR+ |

The example sizes come from the game's set data on 2026-12-07, before promos. The built SIR+ sizes are 4, 5, 16, and 15, because the ladder counts Secret Rare (see 59).

- **The Pokémon master set** uses the card-to-Pokémon map that the Pokédex already has (`Pokedex.dex(for:)`). A
  TAG TEAM or a LEGEND that shows the Pokémon counts. The player picks the Pokémon from a searchable list that shows
  the goal size under each rule.
- A Pokémon master set has a **binder screen** like the set master set: each slot by set, filled or missing, with the
  sets that have the missing cards. It is a challenge goal, not a new kind of binder. The cards stay in the regular
  Inventory, so the set master set binders do not change.

## 2. The rules

The player sets the rules at the start, and the rules do not change after the start. The series name shows them, for
example "Umbreon master set (SIR+, pulls only)".

| Rule | What counts |
| --- | --- |
| Rarity floor | The player picks one rarity in the list below, or "any card". That rarity and every rarer one count. |
| Promos count | The promo cards of products (1,072 catalog products have promos) count as slots: a stamped promo in an ETB, a collection box, or a blister. With the rule off, promos are not in the goal. |
| Pulls only | Only cards that the player pulls on or after the start day count. A bought single, a trade, and bought bulk do not count. |

- **The rarity list** (AJ), in the order of the game's pull rates (median packs for one pull, from `Resources/Sets`):

  | Rarity | Packs for one pull | Sets |
  | --- | --- | --- |
  | Any card | — | all |
  | Illustration rare | about 12 | 23 |
  | Shiny Ultra Rare (Paldean Fates only) | 13 | 1 |
  | Special illustration rare | about 80 | 24 |
  | Secret Rare (sets before Scarlet & Violet) | about 94 | 82 |
  | Hyper rare | about 150 | 21 |
  | Mega Hyper Rare | about 1,100 | 7 |

  For example, the floor "Special illustration rare" counts SIR, Secret Rare, Hyper rare, and Mega Hyper Rare. The
  floor "Illustration rare" is today's "IR or better". The order is a table in the code, so a new rarity takes one
  line.
- **The goal size** comes from the rules. A goal with no card under the rules cannot start. The start sheet shows the
  size before the player starts.
- **A set master set with a rarity rule** chases only the slots of that rarity. For example, "Prismatic Evolutions,
  SIR+" is the SIR and better slots of that set.
- **Pulls only** marks each slot with how it filled. The binder still takes a bought card, but the challenge count does
  not.
- **The size factor** (`docs/52`) grows with a harder rule: × 1.2 for the Illustration rare floor or the Shiny Ultra
  Rare floor (as now), × 1.35 for the SIR floor or a rarer one, and × 1.1 for pulls only. A harder challenge reaches more people but adds more creator fatigue.

## 3. The wheels (challenge mode)

At the start, the player turns on **Wheel mode** and picks a **pack range**. Without wheel mode, the series works as
it does now.

Each scheduled episode starts with a spin on the series card. The spin result holds until the end of that day.

| Goal | Wheel 1 | Wheel 2 |
| --- | --- | --- |
| Set master set | none | The pack count |
| Pokémon master set | The set: a set that has a missing card of the Pokémon | The pack count |
| Pokédex | The Pokémon: a missing Pokémon of the goal | The pack count |

- **The pack ranges** (AJ): 1–10, 10–30, or 20–40 packs. The wheel lands on one number in the range.
- **Rip till you hit** (AJ, "pack after pack until we run out"): no pack wheel and no stop at the hit. The episode
  opens every counting pack in hand. For a set master set, the target is any empty slot. The episode line says the pack
  of the first hit and the total, for example "Got Gengar on pack 3 of 14". A run with no hit is still an episode.
- **Hits only** (AJ): every challenge rip uses the Hits only rip (docs/18). A god pack plays its own moment and shows
  all its cards, as the Hits only rip does now. Phase 3 checks that a god pack shows every card.
- **The target** (the set or the Pokémon from wheel 1) is the episode's story. A pull of the target makes the episode
  a "hit" episode: quality + 0.6 and a celebrate moment. A miss is still content.
- **The wheel spin** is a full-screen moment: the wheel turns, slows, and lands, with haptic ticks that slow down and a
  hit haptic on the result. It has no sound (memory `feedback_haptics_not_sounds.md`).

## 4. Sourcing the packs

The spin says what to open. The player must have the packs in hand to record the episode.

- **Which packs count:**
  - Set master set: packs of that set.
  - Pokémon master set: packs of the set from wheel 1.
  - Pokédex: packs of any set that has a card of the target Pokémon under the rules (`Pokedex.sets(for:irPlus:)`,
    extended for SIR+ and promos).
- **A product counts its packs:** its pack count in the catalog, for example 9 for most modern ETBs and 36 for a booster box. The player opens whole
  products. Opening more packs than the wheel says is allowed. Each extra pack lowers the quality a little, because the
  wheel is the format.
- **Record today's episode** shows the spin result, the packs in hand that count, and the shortfall. When the packs in
  hand cover the count, the rip can start.
- **A shortfall** sends the player to source the packs: a store run, a game shop, a show vendor, or an online order
  that arrives in time. The spin result holds for the day, so the player can drive out, buy, come back, and record.
- **Open a partial episode:** the player can record with fewer packs than the wheel says. The episode posts at lower
  quality ("I only found 4 of the 8 packs").
- **A day with no episode** follows the existing missed-day rule. Three missed scheduled days in a row end the series.
- **An old target** that no store sells in print (for example, a Kanto Pokémon with only vintage cards) is the hard
  part of the format. The player can buy vintage packs, buy the single (it counts when pulls only is off), or re-spin.
- **Re-spin** (AJ): one free re-spin of wheel 1 each episode. A second re-spin costs 0.02 trust, because the viewers see
  it.

## 5. The giveaway pile

- **What goes in the pile:** during a challenge rip, a pulled card that matches the rules but does not fill an empty
  slot goes to the pile: a duplicate of a filled slot, or a card of a Pokémon that the Pokédex has already. Bulk
  (commons and uncommons that go to bulk) does not go in the pile.
- **The pile is promised to the viewers.** Pile cards get a new status, `.inGiveawayPile`. No sell, list, shelf, show,
  grade, rip, or trade path offers them. They stay home, so home space, losses, and insurance count them.
- **Taking a card back** (AJ): the player can take a pile card back, but people may notice. The take-back goes into the
  callout hidden log ([35-callouts.md](../35-callouts.md)) as a new act, `pileTakeBack` ("Kept a card from the
  giveaway pile"). Its witnesses are the series viewers. Its weight grows with the card's market, so a $300 SIR is more
  likely to come out than a $3 card. When it comes out, the callout costs trust, followers, and reputation, as every
  callout does, and the player answers with one of the four replies. The proof chance is high (80%), because the
  viewers saw the card go in the pile.
- **The pile giveaway** is a giveaway post with the pile as the prize. The giveaway system takes a list of items in
  place of one item. The prize value is the sum of the pile. It runs 3 days and draws at End Day, as now. Shipping is
  one package for the pile. Hunters unfollow as now.
- **The pile giveaway counts as an episode** of the series on its post day.
- **Before the finale,** the pile must be empty. The finale waits until the last pile giveaway draws.
- **The current giveaway limits stay:** one giveaway at a time, and fatigue within 14 days. A pile giveaway counts for
  both.

## 6. Episodes and quality

Each episode keeps today's quality rules, with these changes:

| Event | Quality |
| --- | --- |
| A new slot filled by a pull | + 0.15 (as now; Pokédex + 0.2) |
| A new slot filled by a purchase (pulls only off) | + 0.07 (as now; Pokédex + 0.1) |
| A pull of the wheel's target | + 0.6 |
| The packs match the wheel | none |
| Each pack over the wheel | − 0.03 |
| A partial episode (fewer packs) | × the share of the packs opened, at least × 0.5 |
| The goal nears complete | up to + 0.4 (as now) |
| A pile giveaway episode | 0.5, plus up to 0.8 for the pile value |

The episode line shows the wheel, for example: "Kanto Pokédex, day 12: the wheel says Gengar and 8 packs. 49 of 151,
+1. No Gengar."

## 7. Build plan

Each phase ends with `-test` at `TEST OK` (read `Documents/test-result.txt`), a commit straight to main, and a push.
New save fields are optional, so an existing save keeps its series.

1. **Rules. Done 2026-12-07.** A `ChallengeRules` struct on `ShortSeries`: rarity (any, IR+, SIR+), promos, pulls only, wheel mode,
   and pack range. An old series reads `dexIRPlus` into the rarity. `tools/pokedex/build_dex.py` adds the SIR+ set
   lists and the promo cards for each Pokémon. The goal sizes come from the rules. Tests: the goal sizes under each
   rule, and an old save.
2. **The Pokémon master set. Done 2026-12-07.** The goal list (every print of one Pokémon under the rules), the picker with the sizes,
   and the binder screen. Records follow the Pokédex: after each pack, before each sale, at each episode, and at End
   Day. Test: a pull of a matching print fills its slot, and a bought card does not count with pulls only.
3. **The wheels and the sourcing. Done 2026-12-07.** The spin state on the series (the day, the target, and the pack count), the spin
   screen with its haptics, and the Record sheet with the counting packs and the shortfall. Tests: the spin holds for
   the day, the counting packs per goal, and the partial episode quality.
4. **The giveaway pile. Done 2026-12-07.** The `.inGiveawayPile` status, a list prize in `SocialGiveaway`, the pile giveaway as an
   episode, and the finale gate. Tests: a duplicate pull goes to the pile, the pile giveaway gives every card away,
   and the finale waits for an empty pile.
5. **Numbers and docs. Done 2026-12-07.** The quality changes in section 6, the size factors, `docs/52-series-update.md`, and a new
   doc for the feature.

## 8. Open choices for AJ

None. AJ answered every choice on 2026-12-07.
