# Grading

## The four subgrades

Real card grading scores four independent things about a card, then
combines them into one overall number. The game mirrors this exactly,
because it is what makes grading a real skill rather than a dice roll:

- **Centering** — how evenly the border frames the artwork, tracked
  separately for front and back.
- **Corners** — the sharpness of all four corners.
- **Edges** — the condition of all four edges.
- **Surface** — scratches, print lines, indentations, and other
  surface defects.

## Eyeball vs. paid reveal vs. permanent upgrade, for every subgrade

Each subgrade follows the same pattern (first designed for centering,
see below, now generalized to all four):

- **A free eyeball estimate**, of varying reliability depending on the
  subgrade.
- **A paid, precise reading** for a single card, from an online
  grading/inspection service.
- **A permanent upgrade** (see [09-upgrades.md](09-upgrades.md)) that
  reveals that subgrade precisely, for free, on every card, forever.

What differs per subgrade is how much the eyeball estimate can tell
you:

- **Centering**: front is reasonably eyeballable. Back cannot be
  eyeballed at all — the card back's design is uniform across every
  card, so there is no visual cue to judge it by eye. Back centering
  shows as unknown until measured. (This was the first subgrade
  designed; see the Inventory detail screen in
  [08-ui-direction.md](08-ui-direction.md#3-inventory--decisions-recorded-lo-fi-mockup-reviewed)
  for the current UI treatment.)
- **Corners**: obvious whitening is eyeballable. Fine fraying is not —
  it needs magnification (a loupe).
- **Edges**: visible chips are eyeballable. Micro-whitening along an
  edge is not — it also needs a loupe.
- **Surface**: the hardest to eyeball. Most real surface defects
  (fine scratches, print lines, light indentations) are genuinely
  invisible without a raking light or similar tool.

A player can own some subgrade-revealing upgrades and not others —
e.g., own the centering tool but still be blind on surface condition —
so meaningful risk persists even for an experienced player until every
upgrade is bought.

## Cut and wear

**Cut** is the centering of a card, as two numbers on each face: left
to right (LR) and top to bottom (TB). Each number is the share of one
border, for example LR 55/45. Every card has a true cut from the moment
it is made, and the true cut never changes. The centering subgrade
comes from the worse axis of each face. The front allows 55/45 for a
10, and the back allows 65/35 for a 10.

What the player can read of the cut depends on the centering tool (see
[09-upgrades.md](09-upgrades.md#centering-tools)):

| Tool | Front | Back |
| --- | --- | --- |
| None (eyeball) | Words only | "Can't tell by eye" |
| Centering ruler | Numbers, off by up to about 2 points, for example "LR ≈54/46 ±2" | Words only |
| Centering scanner | Exact numbers | Exact numbers |

- **No numbers show until the player owns the centering ruler.** The
  words come from the worse axis: "Looks centered" (53/47 or better),
  "Slightly off center" (to 57/43), "Off center" (to 63/37), and "Way
  off center" (worse). The back words start 10 points later, because
  the back allows more.
- The eye can be wrong: the words use the cut as the player sees it,
  off by up to 3 points on the front and 6 on the back. So a card near
  the line between two words can read as either one.
- The error of a reading is fixed for each card, so the same card
  always gives the same reading.
- The rip screen shows the front cut of the card in hand. The card
  detail screen shows both faces.
- **Inventory, to pick cards for grading:** each raw card row shows its
  wear and its front cut. The grade sheet shows the wear, the front
  cut, and the back cut of each card before the player pays. Raw copies
  of the same card stack only when they look the same, so the player
  can grade the better copy. The Raw tab sorts by **Best condition**:
  wear first, then the front cut, then the back cut, as the player can
  read them. The sort never uses the hidden values.

**Wear** is what anyone can see on a raw card without a tool. The game
shows it in words: "Looks clean" (Near Mint), "Light wear" (Lightly
Played), "Heavy wear" (Moderately Played), "Very heavy wear" (Heavily
Played), or "Damaged". It comes from the corners, edges, and surface.
Almost every card from a pack is Near Mint. About 1 card in 30 is
Lightly Played. Values: see
[19-prototype-values.md](19-prototype-values.md#grading).

## Condition grades

Buyers do not price a raw card by its subgrades. They price it by the
standard TCGplayer condition scale. The game has one scale, the `Wear`
type in code, and the wear above is the condition grade. The grades,
best first:

| Grade | Short | Wear in words | Price |
| --- | --- | --- | --- |
| Near Mint | NM | Looks clean | 100% |
| Lightly Played | LP | Light wear | 80% |
| Moderately Played | MP | Heavy wear | 65% |
| Heavily Played | HP | Very heavy wear | 45% |
| Damaged | DMG | Damaged | 30% |

- **The condition comes from the hidden subgrades.** The corners, edges,
  and surface set it. The centering does not change it. Centering has
  its own reading (see Cut and wear).
- **The price is a share of the Near Mint market value.** Every raw
  card is valued with it: on TCGplayer, eBay, and Facebook Marketplace,
  at the game shop buylist, at show buyers, on vendor tables, and on the
  shelf of the player's own store. A slab has no condition price. Its
  grade sets its price.
- **The label shows in the same places as the wear:** Inventory, the
  sell sheet, the grade sheet, the rip screen, and vendor and show
  tables. It reads as the short grade and the wear in words, for
  example "NM · Looks clean".
- **The player sets the listed condition when they list a raw card
  online.** The sell sheet has one condition choice for each stack. The
  default is the condition the player sees. The listed condition sets
  the reference price, and the buyer judges the price against it. A
  listing at a better condition has a higher price, and it still sells.
- **The overstated condition flag.** A listing is overstated when its
  condition is better than the true condition. The game sets
  `Listing.overstatedCondition` (a `Bool?`) to true when it creates
  the listing. The `Listing` also keeps `listedWear`. A sale of an
  overstated listing records `overstatedCondition = true` on the sale
  receipt (`SaleReceipt` in `Model/Sales.swift`). The game records the
  flag and does nothing more with it. The returns system reads the flag
  to decide a "not as described" return. Facebook Marketplace and the
  store online listing record the flag too. The social posts and
  Whatnot always list the true condition.
- **Old saves** load. A listing with no `listedWear` uses the true
  condition.

## How the four combine into one grade

The overall grade is dominated by the *worst* subgrade, not an
average — mirroring real grading, where a single trashed corner caps
an otherwise pristine card. A card that looks perfect on centering,
corners, and edges can still come back capped by one hidden surface
flaw.

## Grading companies

Three real companies, each with a different speed/cost/trust
tradeoff:

- **PSA** — the slowest and most expensive, but carries the highest
  market-trust multiplier: the same physical grade is worth more with
  a PSA slab than any other company's. Publishes only the overall
  number on the label, not the four subgrades.
- **BGS (Beckett Grading Services)** — mid speed and cost. Publishes
  all four subgrades directly on the label, including the possibility
  of an all-10s "Black Label" perfect card. Worth choosing when a
  player wants to prove exceptional condition, not just claim a grade.
- **CGC (Certified Guaranty Company)** — the fastest and cheapest, but
  a lower resale multiplier than PSA for the same numeric grade on the
  same physical card. Good for volume-grading lower-value cards where
  speed matters more than squeezing out maximum resale value. CGC gives
  a 10 most easily. The best CGC 10s are **Pristine 10**, a grade above
  Gem Mint 10.

## Measured grade rates

The grade rolls are fitted to real population counts, not to guesses.
The counts are the grades of the cards that people sent in. The player
also picks which cards to send, so the game uses these rates as they
are.

| Grade | Modern sets | 1999 Base Set | Game, modern | Game, vintage |
| --- | --- | --- | --- | --- |
| PSA 10 | 28–39% | 9.8% | 35.0% | 8.6% |
| PSA 9 | 48–54% | 24.2% | 51.1% | 24.4% |
| PSA 8 | 10–17% | 20.7% | 13.2% | 17.4% |
| PSA 7 and below | 1.5–3.6% | 45.3% | 0.7% | 49.6% |
| CGC Pristine 10 | 4.6–9.3% | 0.8% | 7.7% | 1.1% |
| CGC 10 | 35–44% | 7.2% | 41.3% | 10.8% |
| BGS 10 Pristine | 0.6–2.6% | 0.05% | 1.6% | 0.19% |
| BGS Black Label | 0.11% | 0% | 0.13% | 0.01% |
| BGS 9.5 | 28–41% | 6.7% | 29.5% | 5.4% |

- **Modern sets:** SV 151, Prismatic Evolutions, Surging Sparks, and
  Paldean Fates. The PSA and CGC counts come from the PSA and CGC
  population APIs. The BGS counts come from GemRate. All were read on
  2026-10-04. The Black Label rate is 38 Black Labels in about 34,000
  BGS grades.
- **How the game gets there.** Pack-fresh corners and edges are 10 for
  36% of cards, 9.5 for 43%, and 9 for 16%. The surface is 10 for 39%
  of cards. About 39% of fronts are past 55/45. This agrees with the 37%
  of older PSA 10s that measure past 55/45 (Centering Check, 2026-07).
- **Each company has its own rules.** The overall grade is 70% the worst
  subgrade and 30% the average, plus the company's bias and a random
  spread. PSA rounds to a whole grade. CGC gives a 10 from 9.4, and a
  Pristine 10 from 10.12. BGS gives a 9.5 from 9.4 and a 10 from 10.02.
  A Black Label needs four 10 subgrades and a 4.3% roll, because BGS
  rarely gives a perfect subgrade.
- **Vintage cards** are a mix. 40% were kept well. The rest were handled
  for years and carry heavy wear.
- **Not measured:** the grade rates of unscreened cards, and the
  centering of cards straight from a pack. No public source has them.
- The tuning scripts and the Swift check are not in the repo. To check
  the rates again, grade 200,000 `Condition.packFresh()` and
  `Condition.played()` cards with `GameStore.gradeResult`.

### The rate of each card

The tables above are for a card of quality 0. Each print has its own
quality, so that its PSA 10 share agrees with its real grade counts
([77-gem-rates-plan.md](77-gem-rates-plan.md)). The rate is the PSA 10
count as a share of the PSA 7 to 10 counts, because the lower grades are
mostly played cards.

| Card | Real rate | Quality |
| --- | --- | --- |
| Base Set Charizard | 1.1% | -3.56 |
| XY Evolutions Charizard (holo) | 1.2% | -3.47 |
| SV 151 Charizard ex 199 | 27.4% | -0.39 |
| Surging Sparks Pikachu ex 238 | 36.0% | 0.06 |
| Evolving Skies Umbreon VMAX 215 | 71.0% | 3.80 |

- A low quality gives a wider cut and more flaws on the surface, the
  corners, and the edges. A card from a pack still looks clean.
- The counts come from GemRate (2026-12-22, `tools/ppt/gemrate_pop.py`).
  `tools/export/gem_rates.py` fits the quality and writes the `gem` list
  of each set file. Run it last after each export.
- A card with a small count moves toward the rate of its set, rarity,
  and finish. 19 sets have no GemRate page, and they use their era.
- A promo has quality 0.
- Old cards use the same quality, and then their wear lowers the grade.
- The fit uses PSA only. The game gives more CGC 10s than the real
  counts for some eras: 68% and 41% for Sword & Shield, 62% and 29% for
  Sun & Moon, 30% and 9% for XY.

### Print batches

Each sealed product has one hidden print batch (`PrintBatch` in
`Model/Inventory.swift`). The ID of the product gives the batch. All
boxes of a case and all packs of a box have the same batch. The fit
includes the batches, so they do not change the average rate.

| Batch | Share | Effect |
| --- | --- | --- |
| Normal | 80% | None |
| Clean | 10% | Quality +1.2, cut 0.8 times as wide |
| Off-center | 6% | Cut 1.8 times as wide |
| Print lines | 3% | Surface quality -2.5 |
| Factory error | 1% | Quality -1.5, cut 1.6 times as wide |

The shares and the effects are estimates. The game shows no message.
Only a factory error box has error copies (miscuts, crimps, and ink
errors). See [77-gem-rates-plan.md](77-gem-rates-plan.md).

## Slabs on screen

A graded card always shows in its slab: a clear case with the label of
the company on top. `SlabView` in `Inventory/SlabViews.swift` draws it.
Inventory rows, the card detail screen, show tables, vendor tables, and
the stream camera use it.

- **PSA:** a white label with a red frame. The label shows the name, the
  grade words (for example "GEM MT"), the grade, and a cert number.
- **CGC:** a blue label with a white grade box. A Pristine 10 has a gold
  grade box.
- **BGS:** a silver label with the four subgrades. A BGS 10 (Pristine)
  label is gold. A Black Label is black with gold text.
- The cert number comes from the card ID, so the same slab always shows
  the same number.

## Black Label and Pristine prices

The price data (PPT) has no Black Label sales and no CGC Pristine 10
sales. Its BGS 10 and CGC 10 prices mix all the 10s. So the game
computes these two prices from real sales elsewhere, and it always marks
them as estimates:

- **A Black Label** is 8 times the BGS 10 price, and never less than 2
  times the PSA 10 price. The 8 is the median of 37 modern cards on
  pokeinvest (2026-10-04). The range was 1.4x to 26.6x.
- **A CGC Pristine 10** is 2.3 times the CGC 10 price, and never more
  than the PSA 10 price. It always stays at least 5% above the CGC 10
  price. The 2.3 is the median of 286 modern cards on pokeinvest
  (2026-10-04). The value tier does not change it.

The price grids show them as "BL" in the BGS column and "P10" in the
CGC column. The grade sheet shows the Black Label when the player picks
BGS.

## Grader variance

Even with all four subgrades known precisely before submission, the
returned grade still carries a small amount of random variance,
representing real human subjectivity at the grading company. PSA is
the most consistent (tightest variance) — part of why it's the
default trusted choice. CGC's speed/cost advantage comes with
slightly looser consistency. BGS sits in between, offset by the
transparency of its published subgrades.

## Data source

No hardcoded fees, turnaround times, multipliers, or prices live in
this doc — any specific number written down today is stale tomorrow.
Instead:

- **Card prices and grading population data** (raw price, price per
  grade, gem-rate/population counts) come from PokemonPriceTracker
  (PPT), pulled live/current rather than frozen into a design doc. See
  [05-pricing-and-market.md](05-pricing-and-market.md) for the data
  source and [11-card-archetypes-and-scaling.md](11-card-archetypes-and-scaling.md)
  for how gaps in PPT's coverage are handled.
- **Grading company fees, declared-value tiers, and turnaround times**
  (PSA / BGS / CGC service pricing) are a different kind of data —
  the grading companies' own current pricing, not card market data —
  and should be pulled from those companies directly whenever the game
  actually needs current figures, rather than baked into this doc.

CGC and BGS have three speed tiers each. PSA has its real service
levels (see [PSA levels and upcharges](#psa-levels-and-upcharges)).
The dollar figures and day counts are in
[19-prototype-values.md](19-prototype-values.md#grading).

## PSA levels and upcharges

PSA prices by the value of the card. Each level has a value cap. The
figures are PSA's in November 2026: Value Bulk $24.99 (up to $500),
Regular $79.99 ($1,500), Express $199 ($2,500), Super Express $349
($5,000), Walk-Through $599 ($10,000), Premium 1 $999 ($25,000),
Premium 2 $1,999 ($50,000), Premium 3 $2,999 ($100,000), Premium 5
$4,999 ($250,000), and Premium 10 $9,999 (no cap). Sources disagree on
Express: $149 before September 29, 2026, and $199 after. PSA paused its
other Value levels in June 2026, so the game leaves them out.

- **Value Bulk** is open from the start of a run, with 20 cards or more
  in one order. It needs no membership (AJ, 2026-11-30). The PSA
  membership upgrade makes every PSA level cheaper and faster.
- **The days are game days**, about a third of PSA's business days, so
  a run does not wait months.
- **Upcharge.** When a card comes back worth more than its level's cap,
  PSA moves it to the cheapest level that covers its value. The player
  pays the fee difference. The upcharge goes on the PSA bill (see
  [Paying PSA](#paying-psa)), and the morning report names each one.
  The PSA membership discount applies to upcharges too.
- **The grade sheet** shows each level with its fee, cap, and days. For
  each card, it shows the upcharge if the card gets a PSA 10 or a PSA
  9, and the total upcharge if every card gets a PSA 10.
- An order sent before upcharges has no upcharge.

## Estimated prices

The app can ask for 48 grade keys: PSA 1 to 10, and CGC and BGS 1 to 10
in steps of 0.5. The real sales data holds 15 of them (PSA 6 to 10, CGC
8 to 10, BGS 8 to 10), and only for some cards. So the export tool
`tools/export/fill_graded.py` fills every other price with an estimate:

- It fits the median price ratios to the real prices. It uses era,
  rarity bucket, and raw price tier as the groups. The ratios are in
  [19-prototype-values.md](19-prototype-values.md#graded-prices).
- A missing grade comes from the real grades of the same card. For
  example, a missing PSA 9 comes from the PSA 10 and PSA 8 of the card.
  A missing CGC price comes from the raw price and the real CGC prices.
- A card with no real graded price gets a cautious estimate from its
  raw price. A card with sales is a card that people want, so the
  script uses the lower quartile of the real ratios.
- A real price wins over the math. The script never changes a real
  price. It fills only the grades with no real price.
- An estimate never falls when the grade rises, inside one company. An
  estimate is at least the slab floor and each real price below it, and
  at most each real price above it. When these disagree, the real price
  above wins, so an estimate can be below the slab floor.
- A higher grade is never cheaper, and a grade 10 is always above the
  grade below it (at least 5 percent). The sales data is thin and noisy,
  so real prices can break this rule, for example a real PSA 9 above a
  real PSA 10. Then the real prices with the most sales stay real, and
  the others become estimates.
- A card with no raw price gets an estimate too. The raw price is the
  Near Mint price. When PPT has no Near Mint sales for a print, it gives
  the price of a played copy (Lightly Played to Damaged). The export
  tool `tools/export/rip_set.py` does not use that price, so the print
  gets an estimate from its real graded prices.
- A 1st Edition price is at least the Unlimited price of the same print,
  at the same grade and at each lower grade. See
  [13-sets.md](13-sets.md#1st-edition-and-unlimited).

**Each printing gets its own slab sales.** A card with a Normal and a
Reverse holo printing gets the eBay sales of each printing from PPT
`salesByPrinting` (`run_sales` in `tools/export/rip_set.py`). The
listed printing, usually the Reverse holo, gets its own sales. The other
printing gets all the sales minus the listed sales. When that remainder
is not a clean set of sales, it keeps the sales of all the printings.
Before 2026-11-22, both printings got the mixed sales, so a Reverse holo
slab of an old set showed the price of the Normal slab. AJ chose to keep
every split price as PPT gives it, also the very high ones.

Each print in a set file has the optional list `gradedReal`: the keys
with a real price. Every other key is an estimate. A print also has
`marketEstimated` when the raw price is an estimate. An old file has
neither field, and the app treats every price in it as real. The app
shows "est." next to an estimated price in the card detail screen and
in the grade sheet. Run the script after each export, then run
`tools/export/fill_graded.py --check`.

## Turnaround

Submission is a free action (see
[01-premise-and-loop.md](01-premise-and-loop.md)) — no day-budget cost
to drop a card in the mail. The result comes back after a turnaround
measured in game days (current turnaround figures per company, pulled
when needed rather than hardcoded here). Each tap on End Day moves
every open grading submission forward by 1 day (see
[16-time-and-day.md](16-time-and-day.md#game-days)). The turnaround
does not use the day's hour budget. It shows up as an event in the recent-activity feed once
the card returns (see the Wallet screen mockup in
[08-ui-direction.md](08-ui-direction.md)).

## Paying PSA

PSA bills an order when the grades come back, as real PSA does. CGC and
BGS take the fee when the cards go in. The grading booth at a show
takes its fee on the spot.

- **Submit.** A PSA order takes no cash when the cards go in. The grade
  sheet shows "Bill when the grades come back", the day the bill comes
  due, and the unpaid PSA bills so far. The player can send cards to
  PSA with no cash in hand.
- **The grades come back.** At End Day, PSA charges the cash for the
  whole order when the cash covers it. Then the slabs come back to
  Inventory.
- **No cash for the bill.** PSA holds the whole order: the slabs, and
  any card that PSA flagged as fake. A held card shows its grade and
  the tag "PSA · UNPAID". It stays in the Grading tab, and it cannot
  be sold, listed, or taken to a show. Each End Day, PSA tries the
  charge again, oldest order first. The player can also pay from the
  Grading tab or from the card's status box.
- **The PSA bills box** at the top of the Grading tab lists each held
  order with Pay, and each order still at PSA with its bill and the
  days until it comes due. It shows the total due against the cash.
- **Why:** the player must keep a reserve for the bills to come. A
  player who spends every dollar finds the best slabs held at PSA.

A held order has no deadline and no storage fee.

## The grading box

The player sets cards aside in a grading box and sends them as one
order, to any company at any level (AJ, 2026-11-27). PSA's Value Bulk
level needs 20 cards or more in one order, and only a PSA member can use
it, so the box shows the progress toward 20:

- The **Grading box** action on raw cards puts them in the box. A card in
  the box has the status "In your grading box". It stays home: no sell,
  list, shelf, show, or trade path offers it. **Leave box** takes it
  out.
- **In the rip**, the bar under the table shows only the name and the raw
  price (AJ, 2026-12-31). A tap opens a sheet with the wear, the cut, the
  corners, the edges, the surface, and the graded prices. A subgrade shows
  only with its reveal tool. The sheet has a **Keep it for grading**
  button (AJ, 2026-12-29). It puts the card in the box, and a second tap
  takes it out. A common card comes out of the bulk as a raw card, and
  goes back when the player takes the mark off. A Rip & Ship rip and a
  giveaway card have no button.
- The Raw and Grading tabs show the box: the count against 20, the Value
  Bulk fee for the cards in it, and the cards whose PSA 10 price is over
  the $500 cap, which PSA could upcharge.
- **Send the box to a grader** opens the grade sheet with the box's
  cards. It opens on Value Bulk when the box has 20 cards, and on PSA
  Regular otherwise.

### Bills on the hub

Plans for today lists each PSA bill under Rent: the fees, the days until
the grades come back, and "up to" the fees plus the most that the
upcharges could add. That most is each card at PSA graded a 10, against
its level's cap. A bill shows in orange when PSA holds the order, or when
the cash does not cover the most it could come to.

## Counterfeit interaction

Submitting a card for grading also authenticates it: PSA/BGS/CGC reject
and flag a counterfeit during submission instead of returning a numeric
grade. This makes grading submission a real, if slow and non-free,
backstop against fakes even before a player owns any dedicated
authentication upgrade — see
[14-counterfeit-risk.md](14-counterfeit-risk.md#detection-the-same-reveal-pattern-as-grading)
for the full counterfeit mechanic, including why a grading company's
real/fake call is treated as final.

## Crack and resubmit

AJ asked for this on 2026-11-22. It replaces the old rule that a returned grade is final. Code:
`Model/Resubmit.swift`.

- **Crack.** The Crack tile on a slab breaks the case. The card goes back to Raw with its true hidden
  condition. The grade is gone for good. A grader already checked the card, so it stays verified. A
  crack nicks a corner or an edge by 0.5 on 3% of cards (`GameStore.crackDamageChance`). The player
  can then grade the raw card again at any company, with the normal fee and card saver.
- **Resubmit.** The Resubmit tile sends the slab in its case. The grade sheet takes the slab. The fee,
  the days, PSA billing, and PSA upcharges are the same as for a raw card. A slab needs no card saver.
- **Review (the same company).** The company grades the card again. The slab takes the new grade only
  when it is higher. A review never lowers a grade.
- **Crossover (another company).** The new company grades the card in its old slab. The card moves to
  the new slab at the same grade number or better. If not, it comes back in its old slab.
- **The order of grades.** A Black Label and a Pristine 10 are above a plain 10 (`SlabGrade.rank`).
- **The fee stays paid** in every case. A grader flags a fake slab, and the fee stays paid.
- **Only a free slab** can be cracked or resubmitted: no status, and not in the PC, a master set, or
  the showcase.

**Why the fee is the limit:** the worst subgrade still caps the grade, so a resubmit gains only the
grader's random spread. Each try costs the full fee and days.

## The grade reveal

The slabs that come back show in the morning report with the label
covered. A tap on a slab opens the full-screen reveal
(`Hub/GradeRevealStage.swift`):

1. The slab comes up close. A haptic rumble grows, the cover shakes more
   and more, and light leaks out at its edges.
2. The cover flies off, and the grade lands with its words, for example
   "GEM MINT".
3. The effect follows the grade. A 10, a Pristine, or a Black Label gets
   turning rays, sparkles, a shine, a gold or white edge, and the big
   celebrate haptic. A 9 or 9.5 gets a smaller glow. A 7 to 8.5 gets a
   few sparkles. A 6 or lower lands with a thud and the loss haptic.
4. The slab value counts up, with the raw price and the difference.

"Reveal all" keeps the quick reveal in the strip.
