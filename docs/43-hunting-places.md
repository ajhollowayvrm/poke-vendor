# Thrift Stores, the Antique Mall, and the Pawn Shop

**Status: built** (`Model/Hunting.swift`, `Buy/StoreRunViews.swift`). From the early-game plan, section 3
(`docs/proposals/early-game.md`).

## The places

| Place | Map point | Stock | Prices | Fakes |
|---|---|---|---|---|
| Second Chance Thrift | (2.5, 6) | A picked-over binder, a bulk box, loose packs, cheap singles | Very low. Most items are worthless | 8% base rate |
| Hope Thrift Store | (9.5, 10) | The same as the other thrift store | Very low | 8% base rate |
| Old Mill Antique Mall | (1.5, 4) | Vintage singles, old sealed product, an old collection | Near market. Some items are under it | 10% base rate |
| Center Street Pawn | (8.5, 8) | Slabs and sealed product | 75% to 92% of market | Slabs: the shop case rate (1%). Sealed: 10% base rate |

- Each place is a store on the map and a stop on a store run. The trip list and the Leave sheet show it.
- The base fake rate goes up for vintage and older sets and goes down for sealed product (`Counterfeit.rate`).
- The pawn shop loan stays in Loans (`Model/Debt.swift`). The same shop now also sells.

## The weekly stock

- The first visit of a week rolls the stock. The save keeps it, so a reload and a second visit show the same stock.
- A lot (a binder, a bulk box, or a collection) sells whole. It goes to Inventory the same as a collection from a table,
  with its bulk.
- Each item sells once a week (`GameData.weekBought`).

## The visit

- A visit takes 10 minutes to look, 1.5 minutes for each item, and the checkout line when the player buys.
- A hunting place has no vendor day, no limit, and no strictness.

## The hidden quality

- Each place has a hidden quality from 0.6 to 1.4. The run's seed sets it.
- A thrift store with a higher quality keeps more good cards in its binder and has a good old single more often. The
  antique mall prices more items under market. The pawn shop asks a lower share of market.
- A buy is a find when its market is at least 1.3 times the price and at least $3 over it. The first find of a day
  counts as one visit with a find.
- After 3 visits with a find, the place shows a note: "Good finds here" at a quality of 1 or more, else "Some finds here,
  but not many". After 6 visits with fewer than 2 finds, the note is "Mostly junk here".
