# Seller Levels

**Status: built** (`Model/SellerLevels.swift`, `Hub/SellerLevelViews.swift`). From the early-game plan, section 2.

eBay and TCGplayer each give the player a seller level from the last 90 days. Facebook Marketplace and Whatnot have no
level (AJ, 2026-11-30).

| Level | Needs | Fees | Sell chance |
|---|---|---|---|
| New | The start | Base | × 1 |
| Rated | 20 sales in 90 days, under 4% problems | −0.5 points | × 1.05 |
| Top Rated | 75 sales in 90 days, under 2% problems, no late shipment in 30 days | −1.5 points | × 1.12 |
| Below standard | Over 8% problems, or 3 or more late shipments in 30 days that are also over 8% of the sales in those days | +2 points | × 0.85 |

- **The problem rate** divides the problems by the sales, with at least 10 sales, so one problem on a new account is not
  100%.
- **A problem** is a buyer problem that costs the player a refund or a claim: a lost package, a lost item-not-received
  claim, a return, and a lost scam return (`Model/SaleProblems.swift`). A won claim is not a problem.
- **A late shipment:** 0.5% of sales ship late. With no shipping supplies in hand, the player buys them first, and 15%
  of those sales ship late.
- **The player knows:** the listing and lot sheets warn when the stock cannot ship the listed items, with a button to buy
  the packs. The sale line says when a package shipped late.
- **The effects:** the fee change is in `saleCosts`. The sell chance factor multiplies the daily sale roll of a listing
  (`rollSale`). An eBay auction gets the fee change only.
- **End Day** trims each record to 90 days, and the morning report has a line when a level changes.
- **The screens:** the listing sheet shows the level of the chosen platform. Finances shows both levels and the next
  step.
