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
