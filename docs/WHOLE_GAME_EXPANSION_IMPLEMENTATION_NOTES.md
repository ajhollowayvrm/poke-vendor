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

## Phase 4 (section B)

- **The errand list goes round.** The unit and the back room always have work, so a strict "first errand that has work"
  never reaches the second errand. The runner starts after the last errand and does the next one with work. The order is
  the order of the player.
- **The player packs the grading box for the runner, and only for PSA.** The hard limits forbid an order that the player
  did not pack, and the check forbids a runner who spends money. PSA bills on return, so the drop-off costs nothing. CGC
  and BGS take the fee at the drop-off. The player still sends those orders with the button. The card savers go in when the
  player packs.
- **A runner is not on the floor.** Coverage, sales, theft, reviews, and the "someone staffs the store" flag count the
  clerks and the managers only.
- **Two small rates have no number in the plan.** "A 1-star review is a little more likely" with a hustler is 3% of the
  reviews. A sale by the staff gives a good treatment event at 25%, or at 40% with a talker or an expert.

## Phase 5 (section C and the "Store operating costs" rule)

- **The theme shares add to the customer mix in the same way as a floor setup** (`floorTypeBoost`): +0.08 to the share, then
  the mix scales to 1. A share stops at 0.
- **The event hall uses existing numbers.** The plan names the event and the table fees, and gives no amount. The fee is the
  table fee of a local show ($40), and the traffic of the day is the grand opening bonus (×1.5). It has 8 to 16 vendors, on
  the first Saturday of each month.
- **An appointment needs the player at the counter.** Staff never buy a collection (section B), so a seller who does not
  find the player leaves.
- **The window gallery is on sale in this phase, and it shows a binder from Phase 9 on.** The plan puts the display with the
  binder yields in section I.1.
- **The rent text of the next space step has the annex share now.** It left the back room annex out before.

## Phase 6 (sections J, F, and I.2, and the World rules)

- **The holiday sealed price follows the row of the season table** (center week 47.5). Before, it had its own bump with the
  center at week 48.
- **Store traffic reads the traffic column only.** Before, it was the mean of the sealed and the singles demand.
- **The holiday playtest was a run of the real End Day, not a hand-played season.** It ran 70 days with a full store, all
  fixtures, and 4 staff. The result is in the commit message of the phase.
- **A spotlight prefers a set that can get a reprint wave.** `announcePrintChange` reprints out-of-print sets from Sun & Moon
  on. In print, a set has nothing to reprint. Without a candidate, a newer set gets the week and the hype only.
- **A tournament rush scene comes on Friday only.** The other scenes keep a weight above 0 on each day.
- **40 variants and 10 new kinds:** 8 variants and 2 kinds for each of the 5 contexts. A variant whose scene has a clue in its
  usual line keeps that line, so the right answer stays readable.

## Phase 7 (section E, and the rules "Rival arcs" and "Rival at your show")

- **The limits cover the old rival actions too.** The plan says "at most 1 rival action against the player in 7 days" and
  "a rival never acts in the first 28 days". Before this phase, a rival could take a table at the player's show, take a unit
  off the vendor's cart, and post a callout at any time. These three now use the same limit as the two races. The limits
  hold also with "Rival arcs" off. A callout that the player starts with no proof is not a rival action.
- **One win and one loss count for the stature in a week.** The shelves and the camp lines give many meetings in a week. With
  each one at 0.05, a rival would retire in two weeks.
- **The price at a rival's table follows the undercut** (97%, 95%, or 92% of the dealer price), because the plan gives one
  number for both.
- **The rival events wait for the news of the creators.** `rivalsEndDay` runs before `influencersEndDay`, and `publishAmbient`
  has caps for the day. So `influencersEndDay` publishes both lists in one call, and the caps hold.
- **A buyout race comes with 35% of the posted sales** that the limits allow. The rival comes 30 to 90 minutes after the
  doors open. The plan gives no number for these two.

## Phase 8 (sections K.1, K.2, and K.4, and the Packs rules)

- **A cracked case has no cash make-good.** The cash is the lost value × 1.2, and a slab loses no value (decision 9). The
  favor and the forgive stay.
- **The favor for damage uses the current ledger.** An entry of `FavorEntry` is already a favor that the influencer owes the
  player. The new direction `theyOwe` marks an entry that came from damage, and it unlocks a collab in the same way.
- **The blame counts one time for each cause and run.** A run of 40 units has some 1-star reviews by chance. With −20 for each
  one, a good shared pack would end each friendship. The first 1-star review costs 20 relationship and 5 trust. The refund
  of the whole run costs 20 relationship and 15 trust.
- **The partner gets the share when the money comes in.** A refund after that takes the partner's part back. The two shares add
  to the net on each day (`escrow`).
- **A drop-in has an 8% chance on each open day** for each friend who did not visit in 28 days, one friend in a day. The plan
  gives no number for the chance.
- **`loans` runs 20 rounds of 2,000 loans** for each case, so the noise stays under the tolerance.

## Phase 9 (section I.1)

- **The LV.X rarity has the name "Rare Holo LV.X" in the set files**, not "Holo Rare LV.X". It gives the 59 slots of the plan.
- **Eeveelutions has exactly the 110 slots of the plan.** The set files hold 117 prints of Eevee and its evolutions above Holo
  Rare. The rule leaves out the 6 "Shiny rare" cards of the Hidden Fates shiny vault and the 1 Classic Collection reprint.
- **The player picks one yield for each completed binder.** The plan says "add one of these". The window and the title can change
  places later. The collector is a person, so that pick stays.
- **The collector buys at 110% of market, at most 3 spares in 7 days.** The plan says "pays well", with no number.
- **`catalog-lint` also compares the slot counts of the six themes with the plan**, so a change of the set data shows.

## Phase 10 (section H)

- **A chapter that cannot run now waits.** A chapter about the store waits for a store. "The rivalry" waits while the house rule
  "Rival arcs" is off, because no rival retires then. The next chapter takes the open place.
- **A step counts while its chapter is open.** The tests read the state of the game, so work from before counts on the first
  End Day that the chapter is open.
- **"Full binder" gives the price back when the player owns the window gallery already.** The gallery is free in both cases.
- **A won callout** is a callout about the player that failed, or a callout by the player with proof.
- **A holiday season has a profit** when the ledger of its days adds to more than zero. Loans do not count.
