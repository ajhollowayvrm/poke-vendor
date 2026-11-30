# Proposal: the early game, before the store

**Status: plan, not built** (2026-11-30). AJ asked for all 8 features ("Make a plan to add all of those"). The open
choices in section 11 need AJ's answer before or during the build. Build it in a new session, phase by phase.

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
- **Ledger:** a new category "Side job". It counts as income for tax only if AJ wants it (open choice).
- **Tests:** pay from known drops, gas from the drives, and the work-shift block.

## 7. A business name and business cards

**What.** The player names the business (a text field, once, free; a rename costs $50). Business cards cost $20 for
250.

- **Effects:** with cards in hand at a show, a meet, or the flea market, a buyer who bought keeps the player's
  contact more often (a contact chance × 1.25, `Model/Relationships.swift`). Repeat buyers message more
  (`Model/Messages.swift`). Cards run out (1 for each buyer who gets one).
- **The name shows** on the hub header, receipts, the store name default at the lease, and social posts.
- **Supplies:** business cards are a supply item (`Model/Supplies.swift`).
- **Tests:** the card use, the contact chance, and the lease default name.

## 8. A weekly goal board

**What.** Each Monday, 3 goals for the week, from a list that fits the player's stage. A reward for each, and a bonus
for all 3.

| Example goal | Reward |
|---|---|
| Sell $300 online | $25 |
| Grade 5 cards | A free supply pack |
| Visit 3 new places | +2 reputation |
| Post 3 videos | +50 followers |
| Make $100 profit at a show | $40 |

- **Where:** a new model next to `Model/Milestones.swift`, seeded per week so a reload does not change it. The goals
  read the ledger and the counts the game already keeps.
- **Stage:** before the store, the goals fit the early game. After the lease, the board can pick store goals or stop
  (open choice).
- **UI:** a box on the hub (the Progress box in `Hub/HubOverview.swift` can show it) and a screen with the week's goals.
- **Tests:** the seeded choice, progress from known actions, and the reward.

## 9. Build order

| Phase | Content | Why first |
|---|---|---|
| 1 | Section 3: thrift stores, the antique mall, the pawn shop as buying places | It uses the new map at once, and the antique mall place is needed by section 1 |
| 2 | Section 1: the showcase and the booth | The biggest gap before the store |
| 3 | Section 2: seller levels | Online progress |
| 4 | Section 4: the flea market | A venue on the existing show code |
| 5 | Section 8: the weekly goal board | It can count the new actions from phases 1 to 4 |
| 6 | Sections 5 and 7: deals at work and the business name | Small and independent |
| 7 | Section 6: the delivery side job | The most separate from cards |
| 8 | Balance with `-retailsim` and play. Values into `docs/19-prototype-values.md`. Docs for each system. Mark this proposal built | |

Each phase: the model with its tests in `Hub/GameTests.swift`, the UI, a screenshot aid in `Hub/HubView+Debug.swift`
when the screen needs a state, `-bench` lines for anything on the hub, then commit and push.

## 10. Speed

The hub recomputes on every data change (memory `project_view_performance.md`). A new hub row or alert must not scan
the whole collection more than once per body. Weekly stock and goals come from seeds, so they are cheap.

## 11. Open choices (AJ to answer)

1. **The showcase and booth values** in section 1: rent, cut, and room.
2. **Seller levels:** the thresholds and effects in section 2. Should Facebook Marketplace have a rating too?
3. **The delivery side job:** does its pay count as income for the game's income tax? A proposal: no, the same as
   the job's paycheck (the game taxes only the card business).
4. **The weekly goal board after the lease:** switch to store goals, or stop?
5. **Deals at work:** is the boss warning (more than 2 deals a week) right, or should deals at work have no risk?
6. **The business name:** free once, then $50 to rename. Right?
