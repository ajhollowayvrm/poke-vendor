# 72. The floor runner

**Status: built (2026-12-13).** Code: `Model/FloorRunner.swift`, `rollStoreSales` in `Model/CardStore.swift`,
`refillFloor` in `Model/Shows.swift`, and the setting row in `Hub/CardStoreView.swift`. Test: `floorRunner` in
`Hub/GameTests.swift`. It is the ninth store upgrade of docs/64-store-back-room-and-upgrades.md, Part 2.

AJ said on 2026-12-13: "There should be an upgrade to the store that automatically takes the highest raw card or sealed
in the backroom and moves it to the floor during the sales day. So that way you could theoretically sell out every raw
card you have in a single day even from the backroom."

## The rules

- **Price and need.** $1,500. It needs the back room. The price matches the snack bar ($1,500) and the back room racking
  ($1,500). It is more than the trade-in kiosk ($1,200), because it can sell a whole back room in one day. It is less than
  the vault ($2,500), which protects stock but does not sell it.
- **When it works.** During the sales of an open day, the runner fills the free spaces on the shelf. It fills them when
  the sales start, and again after each sale that frees a space. It repeats all day. A busy day can sell every raw card
  in the back room.
- **Who must be there.** A clerk on duty, or the player at the counter. With no one at the store, nothing moves.
- **What it moves.** The dearest item first, by its true market (`realMarket`). Raw cards fill the card spaces. Sealed
  items fill the sealed shelf, and loose packs fill the pack display first. It moves two kinds of item: the player's own
  items in the back room (status `stockroom`), and the store's loose back stock (`backRoom` on a store sealed item).
- **What it never moves.** A kept item (docs/70-keep-tags.md), an item with an online listing, a slab, a case (the night
  restock opens cases), a missing item, a known fake, and an item in the PC or a binder.
- **How it moves.** The player's items go through `stockStore`, with the flag `floorRunner`. The room rules of
  docs/66-inventory-by-place.md hold, because `stockPlan` checks the room. The flag skips the stop at the store, the log
  line, and the save. A moved item becomes store stock at the store price. A sale pays the business account. This is the
  rule of the "To store" move. The store's loose back stock goes out as the Move sheet does it (`backRoom = nil`).
  Each moved item gets a trail line.
- **The setting.** The Shelves tab has "Floor runner refills": Both (the default), Singles, or Sealed. It is an Optional
  field, `BusinessState.floorRunner` ("Singles" or "Sealed"; nil means Both).
- **The report.** The morning report has a line: "Floor runner put 14 cards and 2 sealed items out." The store day
  record has `runnerCards` and `runnerSealed` (Optional). The Shelves tab shows the last day that the runner worked.
- **Prices.** The shelf price and the screen text use the usual quotes. Only the choice of item uses the true market.

## As built

- The clerk pass is `rollStoreSales`. It runs only when staff are at work, so "someone at the store" holds there. The
  runner has a queue for the pass, sorted one time (`makeFloorRunner`). A refill reads the free room, takes the head of
  the queue, and builds the shelf list again. Each day, one sort covers all the sales.
- The counter shift has its own queue in `ShowSession.floorRunner`. `nextVisitor` and the register sales call
  `refillFloor`, which also puts the moved items on the table. The shift writes its moves to the day record and the log
  when it ends (`finishCounter`).
- Choices that the plan left open:
  - The runner also fills the free spaces at the start of the pass, not only after a sale. With an empty shelf no sale
    could happen, so the runner would never start.
  - The word in the line is "sealed items", not "boxes", because a loose pack or a tin is sealed product too.
  - "Highest value" uses the market of the item in the back room, with no fake discount: known fakes are not moved.
  - A refill that cannot place an item (no room for its kind) keeps it in the queue for the next refill.
  - The day record shows the moves of the clerk pass and the counter shift together.
- Old saves: the new fields are Optional. `BusinessState` has a custom decoder, so it reads `floorRunner` with
  `decodeIfPresent`. The test removes the keys and decodes both types.
- Test hook (Debug only): `GameStore.forceStoreCustomers` sets the number of customers of the clerk pass.
- Walker recipes: `state-floor-runner-shelves`, `state-floor-runner-upgrade`, `state-floor-runner-report`, and
  `state-floor-runner-day`. Fixtures: `-uistate floorrunner`, `floorrunnerbuy`, `floorrunnerreport`, `floorrunnerday`.
- Not built: the runner does not move slabs, and it does not open cases.
- Collector lots (docs/proposals/business-funding.md, phase 13): a card of a collector's lot is not in `data.raw`. It uses a card slot (`storeCardsUsed`), so the runner has less room, and the runner never moves it. A test checks this (`fundingCollector`).
