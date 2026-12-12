# 68. Money on the hub and the Finances screen

**Status: built (2026-12-12).** AJ said on 2026-12-12: "On the main page needs to show all the financial data a bit
better." The mockup: https://claude.ai/artifact/VhtiaBSSAA7qKeYK5w1iXk. AJ chose option B for the hub "because there's
room for the other stuff", and said option A "feels like what the actual financial page looks like. That financial page
should be broken into personal and store."

Code: `Hub/HubView.swift` (`tiles`, `HubWeekBox`, `HubMoneyRows`), `Hub/FinanceViews.swift` (`MoneyCard`,
`PersonalMoneyCard`, `StoreMoneyCard`, `placeWorth`), `Hub/WalletView.swift`, `Model/HubSummary.swift`
(`worthHistory`, `weekWorthChanges`, `nextBill`, `owedTotal`). Test: `moneyScreens` in `Hub/GameTests.swift`.

## The hub (option B)

- **Net worth** on a full-width tile with a large number (with the change since yesterday). Then **Cash** (checking, the business account, and savings,
  with "You $58.6K · Biz $3.0K"), and **Stock** (the stock at market, with the store's part) share one row. AJ asked for bigger tiles, because a store's amounts grow.
- **The last 7 days**: one bar for the change in net worth on each End Day. A loss is orange. The bars fill in after each
  End Day. End Day records the net worth (`worthHistory`, the last 28 days).
- One box: **You owe**, the **next bill** with its day, **Sales today**, and **All finances ›**.
- **Followers** and **Reputation** stay as two small tiles. The PC tile is gone: the collection is on the Finances screen
  and in Inventory, Collection.

## The Finances screen (option A, split)

- With a store, a switch at the top: **Personal** and **Store**. Without a store, only Personal shows.
- **Personal**: a money card with your net worth and a row for each part: cash, savings, the stock that is yours (with
  Home, Unit, Back room, and Away), the collection, what is owed to you, and what you owe (debt, taxes, PSA). A row with a
  screen opens it. Then the bank, getting around, your bills, coming in, the last 7 or 28 days of your ledger, taxes,
  debt, insurance, payments, and seller levels.
- **Store**: a money card with the store's worth: the business account, the store stock (floor and back room), and what
  the store owes (distributor, customer credit, sales tax). Then the business account transfers, the store numbers, the
  store's bills, and the last 7 or 28 days of the business ledger.
- The personal worth and the store worth add up to the net worth on the hub.
