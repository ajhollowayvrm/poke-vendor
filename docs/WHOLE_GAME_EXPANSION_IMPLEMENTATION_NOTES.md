# Whole-game expansion: implementation notes

This file lists each place where the code made the build differ from `docs/WHOLE_GAME_EXPANSION_PLAN.md`. No entry
changes a number, a formula, a limit, or a decided item. The commit of a phase adds its entries.

## Phase 0 (section L, Economy)

- **Store rent and staff wages are saved amounts.** The plan says that a rule replaces a `static let` with a computed
  value, and that a change applies mid-run. The lease and each employee save their own rent and wage, so a computed
  constant does not reach them. `applyHouseRules` scales the saved amounts by the change of the rule at End Day.
- **The wage rule does not move morale.** `weekEndMorale` compares the wage with the fair wage in dollars. The code
  divides the gap by the wage rule, so the morale formula gives the same result as at the default.
- **A rule has a picked value and an active value.** The plan gives one list of changed values. A change must wait for
  the next End Day, also after the app restarts, so `GameData.houseRules` holds both lists.
- **The House Rules stay after "Reset save".** "Starting cash" applies to new runs only, so it must reach the new run.

## Phase 1 (section A)

- **The online defaults are 100%, not 110%.** The plan says "Defaults are equal to today: singles 1.10, sealed 1.00". The
  store shelf has those defaults today. The listing sheet starts at 100% today. The code keeps the rule "equal to
  today" for each group. At 110%, a TCGplayer listing sells on about 1 day in 800, so the sheet would stop selling.
- **A raw card on TCGplayer counts from the lowest listing.** The plan says "the factor times the quoted market". The
  listing sheet already prices a raw card on TCGplayer against the quoted lowest listing, so the factor multiplies that
  quote. All other channels use the quoted market.
- **A typed price locks the listing, and `shelfFactor` locks the item.** `Listing.locked` holds the first, because a new
  listing of the same item must not keep an old typed price.
- **The old store-wide factors are gone.** `singlesFactor`, `sealedFactor`, and `packFactor` had the same job as the
  in-person factors. Store reviews and the price-war rule read `singlesLevel`: the average factor of the singles on the
  shelf.
- **A sweep also skips a Facebook listing with an open offer or a meetup.** The plan names only an open Best Offer. The
  buyer agreed on a price in both cases.
- **A sweep that changes a social listing also changes the price on its post.**
- **`verify.sh --only <check>#<k>/<n>` runs one part of a long check.** The phase gates run each check of the registry
  on three simulators at the same time, with `house-rules` in 6 parts. The cases are the same.

## Phase 2 (section G and the Grading rules)

- **`gradesDay` is on the card too, not only on `GradingBill`.** Only PSA has a bill. CGC and BGS orders have a ledger
  entry, so the card holds the grades day and the days of its service (`gradeDays`).
- **The reveal moved to the night the grades post.** The morning report revealed the slabs on the return day. The player
  knows the grade from the post day now, so the reveal and its hidden lines are there. The return day has a plain line.
- **The upcharge goes on the bill at the post.** The value of the graded card on that day sets it, one time.
- **A pre-listed card of an order that PSA holds waits for the payment.** The plan says that a pending sale completes on
  the return day. When the cash does not cover the bill, PSA keeps the card, so it cannot ship. The sale completes when
  the bill is paid, by End Day or by hand. No step ships it before the return day.
- **A rush reads the market value of each card as it is now** for the value cap. The grade is not known at that time.
- **A slab at a grader (a review or a crossover) follows the same rules** as a raw card: post, rush, pre-listing, and plan.
- **`grading-agency` rolls each of its 10,000 cards 4 times**, so the noise of the sample stays far under the 1 point.

## Phase 3 (section D)

- **The style table sets the patience of buyers only for the first offer rows.** The plan gives "other types" patience 2 and
  "current values". A seller or a trader has patience 1 today (2 for a closet cleaner), so those values stay. The
  concession of the table applies to all three.
- **"Walks if rushed"** (vintage fan): a final offer with no counter before it, that does not fit, ends the visit.
- **A treatment event speaks on one visit only.** Without this, one low offer lowers the patience of each later visit.
- **A generous sale is a price more than 10% under market** (`generousMargin`), the rule that `recordDeal` uses today.
- **A good scene is a scene that raises the store loyalty.**
