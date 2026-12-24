# Chase a Card

**Status: built** (`Model/ChaseCard.swift`, `Social/ChaseViews.swift`, verify check `chase`). AJ asked for it on
2026-12-24: "Maybe we have one where we're chasing a specific card?"

"Rip until I hit" chases a value. The Pokédex challenge chases a Pokémon. The master set chase chases a set. This
format chases **one printing of one card**, and it follows the packs that the player opens to pull it.

## Setup

- The player picks the target: first the set, then the card. Each card shows the set, the rarity, the market price,
  and the sealed products that can pull it.
- A card that no product can pull from a pack cannot be a target. A promo of a product is not a pack card. An error
  print is not in the picker.
- The player picks a schedule ([52-series-update.md](52-series-update.md)). There is no day limit.
- The format counts in the limit of 4 scheduled series. Only one hunt runs at a time.
- The game names the series from the target, for example "Chasing Umbreon ex (SIR)".

## Episodes

- An episode is a Record & Rip of **eligible product only**: each picked item can pull the target. An assorted box is
  eligible when one of its pools has the set. The game does not look inside the box.
- A rip that is not recorded is not an episode. A mystery pack is never an episode.
- One episode a day. Missed days, momentum, and creator fatigue follow the other daily formats.

### Quality

| Part | Value |
| --- | --- |
| Base | The best card of the rip, as a pull reveal |
| A different printing of the same card or Pokémon, from the same set | +0.2 |
| A pull at 70% or more of the market price of the target | +0.3 |
| The long hunt | +0.1 for each 25 packs of the series, at most +0.5 |

The two near-miss parts do not apply to the finale.

## The ledger

Each episode has the full line:

`Day 12 · 6 packs (148 total) · spent $812.00 all-in · pulls $655.00 vs sealed $790.00 · best: [card] [value] · the card costs $410.00`

- "Spent all-in" is what the player paid for the opened product, for the series.
- "Pulls vs sealed" is the opening verdict of the rips in this episode. It is the same `OpeningVerdict` that Opening
  Cool Stuff uses.
- "The card costs" is the quoted price on the day of the post.
- When the spend first passes that price, the line of that episode adds "past buying it (price)". It happens one time.
- A Chase episode gets no second sealed line, unlike other rip episodes
  ([18-ripping.md](18-ripping.md#the-opening-verdict)): the ledger
  already carries it.

The series card shows the line of the last episode. The game does not show pull odds or an expected number of packs.

## Endings

1. **Pulled it.** A recorded rip pulls the exact printing from a pack. The rip summary offers the finale: a long video
   with 2× reach, +0.5 quality, and +0.1 more for each 25 packs of the hunt. The player can give the card away, on the
   terms of the "Rip until I hit" finale.
2. **Bought it.** The player gets a copy that did not come from a pack. The series does not end. The series card notes
   the copy and offers "Post the bought ending": a normal video, with no penalty. It ends the series.
3. **Quit.** "End series" costs authenticity −0.05. After 10 episodes, it costs nothing.

## Gambling backlash

It is the rule of "Rip until I hit": after $1,000 spent with no pull, each episode has a 20% chance of "this is just
gambling" comments. The authenticity drops 0.03, and the drama bait rises 0.15.
