# Proposal: the early game, before the store

**Status: built** (2026-11-30). AJ asked for the features ("Make a plan to add all of those"), then answered the open
choices (section 10) and removed the weekly goal board ("Goals aren't realistic. Remove it"). Each system has its own
doc: 43 to 49. Section 11 lists the changes from this plan.

## The problem

Most new systems start when the player signs a store lease (`docs/proposals/store-business.md`). Before the lease,
the player has the job, store runs, sales, meets, shows, online listings, social media, grading, and vending. The jump
from "sell online and at shows" to "run a store" is large, and the early game has few goals of its own.

## The rule for the whole proposal

- **Each feature works before the store.** A feature can stay after the lease, but it must not need the store.
- **Use the travel map** (`docs/proposals/travel.md`). A new place gets a position in `point(of:)` in
  `Model/Travel.swift`, a `Place` case, and a name in `placeName`. A timed action at a place calls
  `slot(for:at:)` and `spendHours(_:at:)`, or `goTo(_:startingAt:)` with the real start hour (memory
  `project_travel_system.md`).
- **An existing save keeps its numbers.** A new save field is optional or has a default, and the `GameData` decoder
  reads it with `v(.key, default)`. A new field in a nested type with a synthesized decoder must be optional.
- Rejected features stay out: Japanese product, preorders, new set releases, and group breaks (memory
  `feedback_rejected_features.md`).
- Each phase ends with `-test` at `TEST OK` (read `Documents/test-result.txt`), a commit straight to main, and a push.

## 1. A rented showcase or a booth

**What.** Before the store, the player can rent selling space in someone else's shop:
- **A showcase at a game shop** (Cardboard Castle or Top Deck Games): one glass case, about 30 cards or slabs.
- **A booth at an antique mall** (a new place): a booth of shelves, about 60 items, sealed product too.

**How it differs from consignment.** The game shop already consigns cards (`Model/Consignment.swift`): a few cards,
the shop takes 15% to 25%, and the sale is slow. A rented space is bigger and cheaper per sale, but it has a fixed rent
that the player pays even with no sales. The player sets each price.

| Value | Showcase | Booth |
|---|---|---|
| Rent | $60 for each 4 weeks | $120 for each 4 weeks |
| Host cut on each sale | 8% | 10% |
| Room | 30 cards or slabs | 60 items, sealed included |
| Traffic | The game shop's walk-ins, players and collectors | Casual buyers and collectors, more on weekends |
| Theft | 0.5% of the items each 4 weeks, less with the camera upgrade | 1% of the items each 4 weeks |
| Restock | Drive there (a stop on a store run, or alone) | Drive there |

- **Sales:** each day at End Day, each item can sell. Use the store's shelf-sale math as a model
  (`rollStoreSales` in `Model/CardStore.swift`) with a lower traffic number, or the consignment sale-day roll. The
  price against market sets the chance, the same as the store shelves (`Model/StorePricing.swift`).
- **The items:** a new `ItemStatus` case, for example `.rented(RentedSpot)`, so Inventory shows "In your showcase" or
  "In your booth". Add an `InventoryFilter` case.
- **Restock and pricing need a visit:** moving items in or out happens at the place. Price changes can happen by
  phone (the host updates the tags).
- **Rent:** a `WalletBill` (`Model/Bills.swift`). An unpaid rent ends the rental, and the items come home.
- **After the lease:** the game shops refuse a showcase to a store owner (the same rule as consignment). The booth can
  stay.
- **UI:** a section on the game shop screen (`.shop(s)`) and a new antique mall screen. A hub alert when the rent is
  due and the account cannot pay, and a Today row for items sold overnight (the morning report lists them).
- **Tests:** rent charged on its day, a sale pays the price less the cut, an unpaid rent sends the items home, theft
  takes items, and a store owner cannot rent a showcase.

## 2. Seller levels on eBay and TCGplayer

**What.** Each platform gives the player a seller level from the last 90 days of sales: sales count, late shipments,
and buyer problems (`Model/SaleProblems.swift`).

| Level | Needs (90 days) | Effect |
|---|---|---|
| New | Start | Base fees. Listings sell at the base chance |
| Rated | 20 sales, under 4% problems | Fees −0.5 points. Sell chance × 1.05 |
| Top Rated | 75 sales, under 2% problems, no late shipment in 30 days | Fees −1.5 points. Sell chance × 1.12. A "Top Rated" tag on listings |
| Below standard | Over 8% problems, or 3 late shipments in 30 days | Fees +2 points. Sell chance × 0.85. A warning in the morning report |

- **Where:** the sell day is rolled when the player lists (`list(...)` in `Model/GameStore.swift`, about line 1286,
  `Listing.sellDay`). The fees come from `saleCosts`. Both take the level.
- **History:** save a small record per platform: the days of sales, problems, and late shipments, trimmed to 90 days
  (the same trim as `trimHistory`). A Rip & Ship late order counts as a late shipment on Whatnot only.
- **UI:** the level and its progress on the selling screen and in the listing sheet. A morning line when a level
  changes.
- **Tests:** levels from known histories, the fee and sell-chance changes, and the 90-day trim.

## 3. Thrift stores, antique malls, and pawn shops (buying)

**What.** New places on the map to hunt for cards. Each one has a weekly stock, rolled from the week's seed.

| Place | Stock | Prices | Fakes |
|---|---|---|---|
| Thrift store (2 on the map) | Old binders, bulk lots, loose packs | Very low, but most items are worthless | Medium |
| Antique mall (the same place as the booth in section 1) | Vintage singles, old sealed, collections | Near market, sometimes under | Medium to high |
| Pawn shop (1 on the map) | Slabs and sealed that people did not pay back | 70% to 90% of market | Low on slabs, medium on sealed |

- **Quality by place:** each place has a hidden quality number, seeded per run. The player learns it over visits
  (a note on the place: "Good finds here" after 3 visits with a find). It gives a reason to explore the map.
- **Visit:** a short visit screen like a game shop stop: browse, buy, leave. A visit costs a look-around time (10
  minutes, plus 1.5 minutes an item) like a store visit (`visitMinutes` in `Model/StoreTrips.swift`). The places can
  be stops on a store run: add them to the stop list in `StoreTripPicker` and the Leave sheet.
- **Items:** use the vendor floor makers in `Model/Shows.swift` (`VendorFloor.lot`, `VendorFloor.stock`) and the
  collection lots in `Model/Collections.swift`. Fakes use the counterfeit rolls (`Model/Counterfeits.swift`).
- **The pawn shop loan stays** (`Model/Debt.swift`). The same place now also sells.
- **Positions (first pass):** thrift stores at (2.5, 6) and (9.5, 10); antique mall at (1.5, 4); pawn shop at (8.5, 8).
- **Tests:** the weekly stock repeats on a reload, a visit spends its time, the quality note appears, and a pawn shop
  slab is under market.

## 4. A weekend flea market

**What.** A market every Saturday and Sunday morning, 7 AM to 1 PM, at the fairgrounds (a new place at (10.5, 4.5)).
The player can rent a table or walk in.

| Value | Prototype |
|---|---|
| Table fee | $25 a day, booked the day before or at the gate at 7 AM |
| Walk-in | $3 parking |
| Buyers | Many casual buyers and kids, lower budgets, more haggling. Fewer collectors than a show |
| Sellers | Some vendors with old cards and bulk |

- **Build it as a venue:** use the small show (`ShowSize.small`, `Model/Shows.swift`) as the model, or a new
  `Venue.Kind`. The show session (`ShowSession`) already runs a table, buyers, haggling, and a floor.
- **Calendar:** an entry each weekend (`calendarEntries` in `Model/Shows.swift`), a Today row, and a plan stop
  (`plannablePlaces` in `Model/DayPlan.swift`).
- **Tests:** the table fee, the hours, and a session from a drive.

## 5. Deals at work

**What.** The job is a place now. On some work days, a coworker comes to the player at lunch.

| Kind | Example |
|---|---|
| Sell | "My kid wants a Charizard for his birthday. Do you have one under $40?" |
| Buy | "I found my old binder from 1999. Want it?" |
| Trade | A coworker trades cards with the player |

- **Chance:** 12% of work days, more with a higher reputation. The encounter happens at End Day of a work day, or when
  the player reaches 5 PM, as a message or an opportunity (`Model/Messages.swift`, `Model/Opportunities.swift`). The
  shop encounter (`Model/ShopEncounters.swift`) is a good model.
- **The boss:** more than 2 deals at work in one week gives a warning. A third warning in 8 weeks is a skipped day
  (the existing unexcused skip rules in `Model/Job.swift`).
- **Only with a job:** no job, no deals at work.
- **Tests:** the chance, a sale pays, and the boss warning.

## 6. A delivery side job

**What.** A delivery app, unlocked from the job board. The player can work a delivery shift in a free block of time.
Each delivery is a drive on the map.

| Value | Prototype |
|---|---|
| Pay | $4 a drop, plus $1.10 a mile, plus a tip of 0 to 30% |
| Shift | 1 to 4 hours, chosen at the start |
| Drops | About 2.5 an hour, fewer in heavy traffic, more at dinner (5 to 8 PM) |
| Costs | Gas from the real drives (`drive(...)` in `Model/Travel.swift`) |
| Risk | A small chance of a bad rating day (less pay) |

- **How it runs:** the shift picks drops from the town map, adds up the drives with the traffic, and pays at the end.
  It is a time block like a stream (`slot(for:)`), and the player ends it at a random spot, then drives home or goes
  on.
- **Not on work hours:** the work shift blocks it, the same as other blocks.
- **Ledger:** a new category "Side job". It is take-home pay, not taxed, the same as the paycheck (AJ, section 10).
- **Tests:** pay from known drops, gas from the drives, and the work-shift block.

## 7. A business name and business cards

**What.** The player names the business (a text field, once, free; a rename costs $50). Business cards cost $20 for
250.

- **Effects:** with cards in hand at a show, a meet, or the flea market, a buyer who bought keeps the player's
  contact more often (a contact chance × 1.25, `Model/Relationships.swift`). Repeat buyers message more
  (`Model/Messages.swift`). Cards run out (1 for each buyer who gets one).
- **Online orders** (AJ, 2026-12-23): each shipped order (listing sale, message sale, stream sale, Rip & Ship) takes
  one card. The buyer becomes a contact at a 5% chance. There is no rush price for a card.
- **The name shows** on the hub header, receipts, the store name default at the lease, and social posts.
- **Supplies:** business cards are a supply item (`Model/Supplies.swift`).
- **Tests:** the card use, the contact chance, and the lease default name.

## 8. Build order

| Phase | Content | Why first |
|---|---|---|
| 1 | Section 3: thrift stores, the antique mall, the pawn shop as buying places | It uses the new map at once, and the antique mall place is needed by section 1 |
| 2 | Section 1: the showcase and the booth | The biggest gap before the store |
| 3 | Section 2: seller levels | Online progress |
| 4 | Section 4: the flea market | A venue on the existing show code |
| 5 | Sections 5 and 7: deals at work and the business name | Small and independent |
| 6 | Section 6: the delivery side job | The most separate from cards |
| 7 | Balance with `-retailsim` and play. Values into `docs/19-prototype-values.md`. Docs for each system. Mark this proposal built | |

Each phase: the model with its tests in `Hub/GameTests.swift`, the UI, a screenshot aid in `Hub/HubView+Debug.swift`
when the screen needs a state, `-bench` lines for anything on the hub, then commit and push.

## 9. Speed

The hub recomputes on every data change (memory `project_view_performance.md`). A new hub row or alert must not scan
the whole collection more than once per body. The weekly stock comes from seeds, so it is cheap.

## 10. Answers (AJ, 2026-11-30)

1. **The showcase and booth values:** as planned in section 1.
2. **Seller levels:** as planned in section 2. eBay and TCGplayer only; Facebook Marketplace gets no rating.
3. **The delivery side job:** its pay does not count for the game's income tax, the same as the job's paycheck.
   Book it as take-home income in its own ledger category ("Side job"), and leave it out of `taxableCategories`.
4. **The weekly goal board:** removed. AJ: "Goals aren't realistic. Remove it."
5. **Deals at work:** yes, the boss warning as planned in section 5.
6. **The business name:** free once, then $50 for each rename, as planned in section 7.

## 11. Changes from the plan (2026-11-30)

The build follows the plan. These points differ, because the code works another way or because the plan left a gap:

1. **The hunting stock:** the first visit of a week rolls the stock, and the save keeps it. A reload shows the same
   stock. The plan said "rolled from the week's seed".
2. **The pawn shop and the antique mall caps:** the first balance run gave a weekly stock of $8,000 to $15,000. The
   build caps pawn slabs at $1,500, pawn sealed at $600, and antique sealed at $800. The antique mall sells an old
   collection, not an estate collection.
3. **The camera upgrade:** no camera upgrade exists before the store. The Locked display case upgrade halves the
   showcase theft.
4. **The antique mall screen:** the booth box is at the antique mall stop. The Rented space screen holds every rental.
5. **The Today row for overnight sales:** the morning report lists each sale and each theft.
6. **Late shipments:** eBay and TCGplayer had no late shipment. A sale ships late on 0.5% of sales, and on 15% of sales
   when the player has no shipping supplies. Whatnot has no level (answer 2), so a late Rip & Ship order changes no
   level.
7. **The sell chance:** the game rolls a listing's sale each day (`rollSale`), not once at the listing. The level factor
   multiplies the daily roll.
8. **The flea market gate:** a table at the gate needs an arrival by 7:30 AM.
9. **Deals at work:** the message comes at End Day of the work day, not at 5 PM. A trade is a new message kind.
10. **Receipts:** the game has no receipt screen. The business name shows on the hub title, the social screen, and the
    lease default.
11. **Delivery trips:** the restaurant is 0.3 to 2.5 miles from the driver. With a restaurant anywhere in town, a shift
    made only 1.3 drops an hour.
