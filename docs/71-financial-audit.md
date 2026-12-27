# 71. Financial audit: the fix plan

**Status: fixed (2026-12-13). Group A, and Groups B and C, are fixed (see "As built: Group A" and "As built: Groups B and C" at the end).** AJ said on 2026-12-13: "let's do a financial audit of the system to
make sure we're being accurate in all our financial metrics."

Two code reviews ran. One read the metrics and the reports. One read the money flows and the ledger. The main thread
checked the main findings in the code. Each finding has a worked example. "Test" says whether a game test covers it now.

The ledger itself is sound. The defects are in the totals that read it, in the cost basis of items, and at the edges:
the store close, the End Day order, and the category of a few entries.

## AJ's decisions (2026-12-13)

| Question | AJ chose |
|---|---|
| Card fees at shows (`.paymentFees`), supplies, and gas: do they lower income tax? | **Yes, all three.** They are business costs. |
| Can a sale reversal (a chargeback, a refund for a fake) go on the credit card? | **Never.** It comes out of the account that took the sale. This matches docs/51. |
| Personal buys on the business purchase card | **Book an owner's draw.** The personal part is a draw from the business. Its interest is personal interest and does not lower tax. |
| The month-end net (from docs/proposals/business-funding.md, choice 1.6) | **Take off the cost of goods.** |
| Stock bought with the distributor or the business card goes to the player's own inventory, and the business pays (asked 2026-12-13, after the funding review; the shop tab it named is removed) | **Keep it.** The player and the store share one inventory, and the player picks what goes to the store. It is not an owner's draw. |

## Group A. Money that is made, lost, or taxed wrong

| # | Defect | Where | Example | Test |
|---|---|---|---|---|
| A1 | The month-end net has no cost of goods sold and leaves out card fees from the overhead. The month grade, the note, `MonthReview.net`, and the investor's 15% read it. | `Model/StoreBusiness.swift:388-411`, `Model/StoreOpening.swift:239` | Revenue $12,000, cost of goods $7,800, wages $2,000, rent $1,500, overhead $400, card fees $300, marketing $100. Shown: net $8,000, investor takes $1,200. Correct: net −$100, investor takes $0. | none |
| A2 | A negative business balance disappears when the store closes. The buyout check runs before the deposit refunds. Some debits skip `bizAfford` (`payConsignedTheft`, the trade refund at `StoreFloor.swift:247`, the roof repair at `:256`). | `Model/BusinessAccount.swift:235-243`, `Model/CardStore.swift:408, 439, 445` | Business $1,000, buyout $1,000, deposits $150: balance −$150, dropped. The game makes $150. | none |
| A3 | The returned lease deposit is booked as `.refund`, which is taxable. The deposit went out as `.storeSetup`. | `Model/CardStore.swift:448` | A $2,000 deposit back adds $2,000 to taxable profit. | none |
| A4 | A reversal of a store-account sale comes out of the player's own account. `PaymentReversal` and `BadSale` do not record the account. | `Model/Payments.swift:71, 244`, `Model/Counterfeits.swift:371` | A $200 counter sale to the business, reversed: −$200 from personal cash. | none |
| A5 | Sale reversals can go on the credit card (AJ: never). `.refund` is not a cash-only category. | `Model/CreditCard.swift:408-410` | With "Card first", a $200 chargeback is a $200 card charge. | none |
| A6 | The investor buyout is booked as `.businessCosts`, so it lowers tax. A buyout buys back equity. | `Model/StoreOpening.swift:232` | A $10,000 buyout cuts tax by $2,000. Correct: $0. | none |
| A7 | A skipped investor share is never paid. | `Model/StoreOpening.swift:242` | The business cannot pay $300 this month. The $300 is lost. It must carry to the next month. | none |
| A8 | Card fees at shows, supplies, and gas are not deductible (AJ: deduct all three). | `Model/Taxes.swift:66` | A $100 card sale at a show with a $2.90 fee is $100 taxable. Correct: $97.10. | none |
| A9 | A special-order or hold deposit posts as `.sale`. It is a liability until the customer pays. Sales tax is not collected on it, and a consigned store sale collects no sales tax. | `Model/CounterEvents.swift:448-464`, `Model/CardStore.swift:1074` | A $50 deposit counts as $50 of sales today. A $100 consigned card sold at the store collects $0 tax. Correct: $7. | deposits only |
| A10 | A short business account blocks the sales tax that the player's own cash could pay. The penalty goes on `salesTaxOwed` only. | `Model/Taxes.swift:142-151` | The store owes $70 and has $20, the player owes $50 and has $5,000. Nothing is paid, and the penalty is $12. Correct: pay $50, and the penalty is $7. | none |
| A11 | Personal buys on the business card (AJ: book an owner's draw). Personal interest is booked as `.businessInterest`. | `Model/CreditCard.swift:146, 458` | Personal interest lowers income tax. | none |
| A12 | A refund after a statement keeps its cash back. | `Model/CreditCard.swift:427-431` | A $1,000 refund after the statement keeps $30 of cash back. | none |
| A13 | The landlord discount does not apply to the first rent, the deposit, or the cost to sign. | `Model/CardStore.swift:378-388` | Rent $2,000 at 15% off: the first rent is $2,000. Correct: $1,700. | rent only |
| A14 | A debt paid through collections loses its first category. | `Model/Debt.swift:354-363` | A tax bill paid through the collector posts as `.loan`. | none |

## Group B. Cost basis: the profit of each sale

| # | Defect | Where | Example | Test |
|---|---|---|---|---|
| B1 | Pulled cards have `paid: nil`, so a sale of a pulled card shows the full price as profit. | `Model/GameStore.swift:1246, 1265` | A $100 box gives $60 of pulls, sold for $60. Shown: −$40 at the rip, +$60 at the sales. Correct: −$40 in total. | none |
| B2 | `openedPaid` only goes up, so Unrealized drops forever after a rip. Fix B1, then remove `openedPaid` from `paid` with a save migration. | `Model/GameStore.swift:776, 781` | Rip a $100 box and sell every pull: Unrealized −$100. Correct: $0. | none |
| B3 | The grading fee and any upcharge are not in the slab's cost basis. | `Model/GameStore.swift:1719-1733, 2048-2063` | Raw $50, fee $25, net sale $150. Shown profit: $100. Correct: $75. | none |
| B4 | A trade gain uses the quote of the received card, but its basis is the true price. | `Model/Shows.swift:456` | True $100, quote $80, basis given $50. The trade shows +$30, and the later $100 sale shows $0. Correct lifetime total: $50. | none |

Spread the cost at the rip by the market share of each pull. A pull with no market gets a basis of $0.

## Group C. Net worth and the money screens

| # | Defect | Where | Example | Test |
|---|---|---|---|---|
| C1 | An item sold from the storage unit counts two times until it ships: the cash is in, and `computeMarketValue` still counts the item. | `Model/GameStore.swift:764-772`, `Model/Storage.swift:355` | A $400 slab sells for $350 net. Net worth counts $350 cash and the $400 slab. | none |
| C2 | Net worth leaves out vehicles and the lease deposit, but it takes off the car loan. | `Model/Debt.swift:243-246` | An $8,000 car on a loan shows −$8,000. Correct: −$3,200 (resale share 0.6). | none |
| C3 | The Finances 7-day and 28-day ledger leaves out every card purchase. | `Hub/WalletView.swift:17-19` | $500 on the card shows $0 out. | none |
| C4 | Personal worth plus store worth is not the hub net worth. `placeWorth` leaves out bulk, lots, and vending machine stock, and counts sold sealed items. A set-aside card in the store is in neither part. | `Hub/FinanceViews.swift:15-30` | Bulk $300 and machines $1,000: the parts are $1,300 short. | none |
| C5 | The store "Next 30 days" box shows personal cash as "Cash now". | `Hub/BusinessView.swift:112` | Business $2,000, checking $15,000: shown $15,000. Correct: $2,000. | none |
| C6 | The store "Wages" row holds rent, overhead, prize packs, and league promos. "Last 7 days" covers 8 days there. | `Hub/BusinessView.swift:69-77` | — | none |
| C7 | The Stock tile detail uses `storeStockWorth`, at the true price and with known fakes. The headline is at quotes. | `Hub/HubView.swift:838` | — | none |
| C8 | The hub mover shows the true price and trend. Screens show quotes (docs/55). | `Model/HubSummary.swift:96` | — | none |
| C9 | `owedToPlayer` leaves out the refunds for missing shipments. Net worth does not accrue the income tax of this quarter. | `Model/Debt.swift:227` | — | none |
| C10 | The 91-day loan window covers 92 days. | `Model/Debt.swift:279` | The loan cap is 1.1% too high. | none |
| C11 | End Day pays held PSA bills and won auction lots before home rent. Missed rent ends the run. | `Model/GameStore.swift:1845, 1871, 1895` | Cash $1,500, rent $1,400, held PSA bill $300: PSA takes $300 first, and the rent can fail. | none |

## The checks that passed

Both reviews list what they checked and found correct. In short: the account transfers, `addLedger` and `asBusiness`,
the pay-from choices, the credit card statement, interest, minimum, autopay, and cash advance, every loan type, the
pawn shop, bank interest and overdraft, store wages and rent, net-30 payables, store credit, online fees and shipping,
the storage unit late cancel, consignment, vending, grading bills, auctions, the plug, income tax estimate against the
settlement, card utilization, the case split, and the lot cost split.

## The fix order

1. **A1 to A14:** money that is made, lost, or taxed wrong. A1 also unblocked the business funding build (removed 2026-12-14, docs/proposals/business-funding.md).
2. **B1 to B4:** cost basis. B2 needs a save migration: an old save keeps its `openedPaid`, and only new rips spread
   the cost.
3. **C1 to C11:** net worth and the screens.

Each fix gets a game test that uses the example in its row. A fix that changes a past number (B2) must not change an
old save's cash.

## As built: Group A (2026-12-13)

Each fix has a game test in the group `auditMoney` (`Hub/GameTests.swift`). Each test uses the example of its row.
Every row was true in the code. No row was skipped. Every new saved field is Optional, so an old save loads.

| # | Result | What the code does now |
|---|---|---|
| A1 | Fixed | `StoreDay.cogs` is Optional. `sellFromStore` adds the paid cost of the item to `storeCogsMeter`. The callers that write the day record by hand (`rollStoreSales`, the set poll ask, the contact want, and the line of scalpers) take the change in the meter. `finishCounter` sums the cost of `session.sold` instead, because the register sales are in both lists. The accessory shelf adds the cost of each accessory. `monthReviewIfDue` takes off the cost of goods, and the card fees of the window (revenue times `cardFeeRate`) on top of the fixed overhead. An old save has no cost of goods for its past days, so those days count as 0, and its first month review after the update is too high. Not counted: the pull box pickups (`PullBoxes.swift`) put no revenue in the day record either, and the bulk box has no cost basis. |
| A2 | Fixed | `coverBusinessDeficit` brings a negative business balance to 0. The player's own cash moves in with a transfer. The rest goes to `sendToCollections` (a collection account). That is the closest fit in `Model/Debt.swift`: an unpaid bill, the same as an unpaid living cost, with the collection fee and the score hit. A loan needs a lender and a payment schedule, and a payday loan is too small. `closeBusinessAccount` runs it before the account closes, so an eviction cannot drop a deficit. `payConsignedTheft` runs it too, because the payout is a debt. A voluntary close checks `bizAfford(buyout + deposits)`. This is the buyout check after the deposit refunds, without a side effect when the check fails. The trade refund and the roof repair now need the money: with less, the decision stays open and the log says so. |
| A3 | Fixed | The deposit back is `.storeSetup`, the category that it went out as. |
| A4 | Fixed | `PaymentReversal.account` and `BadSale.account` are Optional. `settlePayment` and `recordBadSale` set `.business` when the business account is active. `sellFromStore` passes `.business` itself. The chargeback and the fake refund come out of that account. Nil means the player's own account. |
| A5 | Fixed | `.refund` is a cash-only category. docs/51 said "refunds that the player pays" can go on the card. That line is gone. |
| A6 | Fixed | The buyout books as `.startingCapital` (the investor's money came in under it). A share that was owed is a business cost, as each month. |
| A7 | Fixed | `Investor.owed` is Optional. A share that the account cannot pay carries to the next month, and a month with no profit still pays the carried share. The buyout cost includes it. |
| A8 | Fixed | `.paymentFees`, `.supplies`, and `.gas` are in `taxableCategories`. docs/26 lists them. |
| A9 | Fixed | A new category `.deposit` ("Customer deposits") holds the deposits and their refunds. It is not a sale, and income tax does not count it. When the customer pays the rest, `applyDeposit` moves the deposit to `.sale` and the store collects sales tax on it. A forfeited hold deposit becomes a sale with no sales tax. `sellConsigned` collects sales tax on the whole price. Not done: net worth does not subtract the deposits that the store holds (that is group C). |
| A10 | Fixed | `remitSalesTax` pays the player's own part when the business part is short. The penalty goes on the unpaid part only. The player's own cash pays the penalty at the next remit. |
| A11 | Fixed | See the choices below. |
| A12 | Fixed | `refundPurchase` takes the pending cash back first. A part that a statement already paid comes back as a `.refund` charge on the card, and `rewardsEarned` goes down. |
| A13 | Fixed | `leaseRent` and `leaseUpfront` apply the landlord cut. The first rent, the deposit (`CardStoreState.deposit`), the cost to sign, `canSignLease`, and the two sign buttons use them. |
| A14 | Fixed | `CollectionAccount.category` is Optional. The IRS audit, the living bills, and the life bills set it. A payment, a garnishment, and a bank levy book under it. Nil means a loan. |

### Choices that the audit did not decide

- **A1, the card fees:** the review takes the fees from the revenue of its own 28 days. The rent day charges the fees from the same sales.
- **A2, a free close:** a close with no buyout also needs the deposits in the account. The player moves money in first.
- **A4, the default:** a reversal with no account is the player's own account. This is the old behavior, so an old save does not change.
- **A9, the new category:** `.deposit` is a new case, because no old category fits: `.sale` is income, and `.transfer` is an owner's transfer in the business flow.
- **A11, the owner's draw:** a personal buy is a buy in `.living`, `.car`, `.transit`, `.medical`, or `.rent`. Such a buy on the business card
  gets the label "Owner's draw" and raises `CreditCard.drawBalance`. The draw share is the draw divided by the card balance. A payment or a credit
  lowers the draw by the same share. At the statement, the interest times the draw share is booked as `.interest` (personal, not deductible). The rest
  stays `.businessInterest`. The late fee, the cash advance fee, and the annual fee stay business costs. Only buys made while the card is the business
  card count: a balance from an earlier card is not a draw. The card payment still comes from the business account (docs/51).
- **A14, the collection fee:** the fee and the old interest of a collected debt book under the same category as its principal.

### Tests that changed

None. No old check had a wrong number. The new checks are in `auditMoney`: `auditMonthNet` (A1, A6, A7), `auditLease` (A2, A3, A13),
`auditReversals` (A4, A5), `auditTaxAndDraw` (A8, A11), `auditDeposits` (A9), `auditSalesTaxShare` (A10), `auditCashBackRefund` (A12),
and `auditCollectionsCategory` (A14).

## As built: Groups B and C (2026-12-13)

Each fix has a game test in the group `auditWorth` (`Hub/GameTests.swift`). Each test uses the example of its row. Every row
was true in the code. Every new saved field is Optional, so an old save loads.

| # | Result | What the code does now |
|---|---|---|
| B1 | Fixed | `commitPack` builds the pulls first. `GameStore.costShares` spreads the cost of the pack over the pulls by market share, in cents. A pull with no market gets $0. The shares add up to the cost. A pull holds its share in `OwnedCard.paid`, and the Optional flag `OwnedCard.pulled` is true. `isPulled` (no cost, or the flag) replaces `paid == nil` in every place that asks "is this a pulled card" (the badges, the challenge rules, the Pokédex, the shorts, the stack key, the Authenticity box). Because `paid` is the basis now, every reader of the basis (sale receipts, the trade basis, the store cost of goods, consignment) sees the share with no other change. A pack with no pull that has a market keeps its cost in `openedPaid`, as before. |
| B2 | Fixed | A new rip adds nothing to `openedPaid`. Sell every pull and Unrealized is $0 again. See "The migration rule" below. |
| B3 | Fixed | `OwnedCard.gradeFee` (Optional) holds the fee of one card from the day that it goes to the grader (`submit` and `resubmit`). When the card comes back, `takeGradeFee` adds the fee to `paid`. A PSA upcharge goes to `paid` on the same day as it goes on the bill. This holds for a PSA bill, for a grader that takes the fee at once, for a resubmit (also when the grade does not change), and for a card that the grader flags as a fake. A pull that has no cost gets the fee as its whole basis and keeps the `pulled` flag. An order that was at the grader before this build has no `gradeFee`, so its basis stays as it is. |
| B4 | Fixed | The basis of a card that comes in on a trade is the value that the trade gain counts for it. That value is the price of the deal: the tag of a vendor item, or the asking price of a collection (changed 2026-12-26, because AJ saw the quote as "Paid"). A trader's cards cost the agreed deal: the value of the items given, less the cash that the trader adds, or plus the cash that the player adds (`tradeCardsCost`). A shop encounter and a trade-up keep the quote. A later sale at the true price books the rest, and the two add up to the true profit. In the example, the trade shows +$30, the later $100 sale shows +$20, and the total is $50. The paths: `tradeAtShow` (the trader's cards), `tradeWithVendor` (every vendor, trade-up, and trade-in path: the basis is `price`, the same number as `got`), the shop encounter trade, and the trade for a collection (`receiveCollection` gets the asking price). With the quotes off, the quote is the true price and nothing changes. |
| C1 | Fixed | `soldToViewer` now also holds `.shipFromStorage`. `computeMarketValue` (true and seen), `paid`, and `placeWorth` skip such an item, the same as a Rip & Ship item. This covers the hub net worth, the worth history, the week bars, the Stock tile, Unrealized, and the Finances cards. A late cancel gives the status back, and the item counts again. |
| C2 | Fixed | `vehiclesWorth` is the car and every other vehicle at the resale share, less the repair that each needs (`carSaleValue`, `vehicleSaleValue`). `leaseDepositHeld` is the lease deposit while the store stands and the business account is not in the red. Both are in `netWorth`. The Finances cards show them as "Vehicles" (personal) and "Lease deposit" (store). |
| C3 | Fixed | The personal ledger on Finances counts the entries of the card account. A card payment is a transfer, and a loan from the card (a cash advance) is not spending, so neither one counts. The store side still shows only the business account. |
| C4 | Fixed | `GameStore.worthParts` holds every part of both cards, and both cards read it. `placeWorth` now counts bulk (not a Rip & Ship order), lots, and the stock of the machines (at home, or "Away" with a host). It skips sold sealed items. A set-aside card that sits in the store counts in the store part. The sales tax is split with the store part limited to the total. The test builds bulk, lots, machines, a Rip & Ship order, a set-aside store card, a kept card, a collection slab, a sold item in the unit, a car, a refund, a deposit, and taxes. The two parts add up to `seenNetWorth` to the cent, with the quotes on and off. |
| C5 | Fixed | The "Cash now" row of "Next 30 days" is the business account (`storeForecastCash`). |
| C6 | Fixed | The row is now "Costs". It holds what `StoreDay.costs` holds (wages, rent, overhead, prize packs, and league promos). `storeDays(_:last:)` holds today and the days before it, so "Last 7 days" is 7 days and "Last 28 days" is 28. |
| C7 | Fixed | The Stock tile detail reads `seenStoreStockWorth` (the quote, a known fake at $0). It equals the store part of `placeWorth`. `storeStockWorth` (the true price) stays for the model checks. |
| C8 | Fixed | The hub mover picks and shows the quote (`card.seen`). The percent change is the trend of the true price, the same number that the card detail shows. |
| C9 | Fixed, with one part left | `owedToPlayer` holds the refunds for missing shipments. `billsOwed` holds the customer deposits (`counterDepositsOwed`, the `.deposit` liability from Group A), so `owedTotal` and the net worth take them off. The store card shows them under "The store owes". Not done: the income tax of this quarter is not a liability. docs/26 and docs/68 do not say that it is one: the tax box shows it as an estimate, and net worth takes off only the tax that is owed. |
| C10 | Fixed | `businessSales` counts the days after `data.day - 91` and up to today, so the window is 91 days. |
| C11 | Fixed | On the rent day, `endDay` runs the bank and `homeRentEndDay` right after the cards advance, before `gradingBillsEndDay` and `auctionLotsEndDay`. The rest of the day runs as before. A held PSA bill and a won auction lot do not run after a missed rent (the run is over). |

### The migration rule (B2)

- A new save and an old save run the same code. There is no migration step and no changed number at load.
- `openedPaid` stays in `paid`. An old save keeps its value, so its Unrealized and its cash do not move.
- An old pull (`paid` nil) stays a pull with no cost. Its sale still shows the full price as profit. This is the old number, and the old
  `openedPaid` still holds the pack cost for it.
- A new rip adds nothing to `openedPaid`. The cost goes to the pulls.
- A write-off still adds the basis of the item to `openedPaid`: a scam, a seizure, a giveaway, a thrown-away fake, a lent card that does not come back,
  and a card that moves to bulk. A new pull now carries its share into that add. The result is the same as before the change: the cost stays in
  Unrealized, and this is the old rule for write-offs. B2 is about the sale of a pull.

### Choices that the audit did not decide

- **B1, what carries the cost:** the cost spreads over the pulls that become cards (the hits). The bulk cards of the pack carry none, because bulk has no cost
  basis. A pack with no card that has a market keeps its cost in `openedPaid`. A promo card from an opened product has no cost, as before.
- **B1, a Rip & Ship order:** the product left `paid` at the sale, and its pulls belong to the buyer. They get no share. The refund path
  (`refundRipShipOrder`) still returns the cost of the opened packs to `openedPaid`, so a chargeback keeps `paid` whole. It is the same rule as before.
- **B1, the display:** a new pull shows "Pulled from a pack" with "Its share of the pack cost". A receipt for a new pull says "paid" with the share.
- **B3, the fake that the grader flags:** the fee is in the basis of the raw card that stays. The fee is not refunded.
- **B4, the value:** the price of the deal (the tag), or the quote where there is no tag. The gain and the basis are one number.
- **C2, "good standing":** the store stands and the business account is not below $0. A close with a buyout loses the deposit, so the
  value is the best case while the lease runs.
- **C3, the business card:** a purchase on the card has no mark for the personal or the business side. The personal ledger shows all of them.
- **C6, the fix:** the row has a new name. It is not split into wages and other costs, because `StoreDay.costs` is one number.
- **C11, the order:** only the rent day changes. Money that arrives after the rent (a payout, a vending box) cannot cover the rent on that day. The
  card advance and the savings overdraft still cover it, as before.

### Tests that changed

None. No old check had a wrong number. The new checks are in `auditWorth`: `auditRipCost` (B1, B2), `auditGradeCost` (B3), `auditTradeBasis` (B4),
`auditStorageSold` (C1), `auditVehiclesWorth` (C2), `auditCardLedger` (C3), `auditWorthSplit` (C4, C7), `auditStockTile` (C7), `auditMoverQuote` (C8),
`auditOwedParts` (C9), `auditStoreNumbers` (C5, C6), `auditLoanWindow` (C10), and `auditRentOrder` (C11).
