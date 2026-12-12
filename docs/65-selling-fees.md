# 65. Selling fees, buyer shipping, and postage

**Status: built (2026-12-11).** AJ asked for the most accurate fee and shipping system for each channel. The numbers
come from the platforms' own fee pages and the USPS price list, fetched 2026-12-11. The sources are in the memory
reference `reference_selling_fee_sources.md`. Whatnot was not researched (AJ: "Don't do whatnot"). Code:
`GameStore.saleCosts` (Model/GameStore.swift), `Balance.shippingCost`, `Balance.buyerShipping`, and
`Balance.insuranceCost` (Model/Balance.swift), and `SellerLevel.feePoints(on:)` (Model/SellerLevels.swift). Test:
`tcgPayout` in `Hub/GameTests.swift`.

## The rule

The net of a sale is: price + the shipping the buyer pays - the fees - the postage - the insurance. The supplies (a
sleeve, a top loader, a mailer, a box) come out of the player's stock, or at the rush price. A fee is never more than
the order.

## Channels

| Channel | Fee | Fee base | Buyer pays shipping |
| --- | --- | --- | --- |
| TCGplayer | 10.75% commission, capped at $75 an item, plus 2.5% + $0.30 processing | Price + buyer shipping | Card $1.49 (tracked from $50: $4.99, a common seller rate). Sealed $2.99 under $20, $8.99 from $20 |
| eBay (and auctions) | 13.25% up to $7,500, 2.35% above. Plus $0.30 for an order of $10 or less, $0.40 above | Price + buyer shipping | The postage |
| Store website | 2.9% + $0.30 (Shopify Basic) | Price + buyer shipping | The postage |
| Social post | 2.99% (PayPal or Venmo Goods and Services, AJ's choice) | Price | No |
| Facebook Marketplace | None (in person) | — | No shipping |
| Whatnot | Unchanged: 10.9% + $0.30 | Price | No |

## Seller levels

TCGplayer has no fee change by level. eBay Top Rated takes 10% off the rate (13.25% to 11.925%). eBay Below Standard
adds 6 points. Rated changes no fee. The levels still change how many buyers see a listing on both platforms. The Pro
seller upgrade stays as it was (AJ): 2.5 points off the TCGplayer fee.

## Postage (USPS base prices, without the holiday surcharge, AJ's choice)

| Item | Postage |
| --- | --- |
| A card under $50, in a stamped envelope with a top loader | $1.31 (Forever stamp + nonmachinable surcharge) |
| A card of $20 or less on eBay (Standard Envelope) | $0.82 |
| A tracked card (from $50; on eBay from $20) | $5.50 (Ground Advantage, base) |
| Sealed under $20 | $5.50 |
| Sealed from $20 | $8.50 (estimate) |

## Insurance (USPS tiers)

$2.80 up to $50, $3.50 to $100, $4.50 to $200, $4.55 to $300, $6.05 to $400, $7.55 to $500, then about $1.50 for
each more $100 (estimate).

## Examples

- A 1 cent card on TCGplayer: the order is $1.50. The fees are $0.50, so TCGplayer pays out $1.00. After $1.31
  postage and the supplies, the sale loses about $0.60.
- A $5 card on eBay: the buyer pays $0.82. The fees are 13.25% of $5.82 + $0.30 = $1.07.

## Not confirmed

- The base Ground Advantage price after the 2026 holiday surcharge ($5.50 is the April 2026 price).
- What eBay buyers pay for shipping in practice (the game uses the postage).
- The Facebook shipped-sale fee (not used: the game's Facebook sales are in person).
