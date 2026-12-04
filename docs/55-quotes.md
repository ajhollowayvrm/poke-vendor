# Quotes

**Status: steps 1 and 2 built, flag off** (`Model/Quotes.swift`; the plan is in `proposals/realism.md`, section 1).

The player sees a quote, not the true price. A quote is a recent sold price with an error and a lag. The true price is
what items really sell for. Good price data is an edge, and a bad quote can cost the player money.

`Balance.quotesOn` is the flag. While it is off, every quote function returns the true price, and the game plays as
before. The last step of the proposal turns it on.

## The spread

| Item | Spread (±) |
|---|---|
| Raw card, Near Mint, price under $50 | 4% |
| Raw card, Near Mint, price $50 and up | 8% |
| Raw card, played (Lightly Played to Damaged) | 15% |
| Slab with a real graded price (`gradedReal` has the key) | 10% |
| Slab with an estimated graded price | 25% |
| Sealed product in print | 5% |
| Sealed product out of print | 12% |
| Error card | 30% |

An error card has 30% on every grade and wear. The Near Mint price for the 4% and 8% rows is the lagged price.

## The lag

A quote starts from the true price of 2 days ago. `CardPrint.market(day:)`, `CardPrint.gradedPrice(_:day:)`, and
`Product.market(day:)` read a day. `boosts` and `walkCache` cover only today, so the lagged price leaves them out. A
boost reaches the quote 2 days late.

`PriceCycle.lagged` caches the factor of a day before today. The key is the print, its base price, and the day. The
cache clears when `PriceCycle.version` changes. A list does not sum the daily steps again for each read.

## The error

One roll in -1...1 for each item and each week: `PriceCycle.unit(PriceCycle.hash("quote", key), salt: week)`. The hash is
FNV-1a, so it is the same on every launch. The key is `CardPrint.quoteKey` (set, number, name, variant) or the product ID.
The roll does not hold the grade, so the quoted ladder keeps the order of the true ladder. The same item shows the same
quote all week on every screen.

A quoted grade is never under the quoted grade below it (same company). `Quotes.price(of:graded:)` runs up the ladder and
keeps the highest quote.

## Better quotes

| Way | Effect |
|---|---|
| Comps subscription | Spread × 0.5, lag 0. $15 every 28 days. It unlocks at a Rated seller level on eBay or TCGplayer. |
| Look up comps | The quote of one item is the true price until End Day. It costs 10 minutes. |

- **The subscription** is the upgrade `.compsSubscription`. The first $15 is paid when the player buys it. End Day bills
  $15 each 28 days (`quotesEndDay`, `data.compsNextDay`). The charge is in the ledger as "Comps subscription". A player who
  cannot pay loses it. `cancelComps()` ends it. The Wallet lists it as a bill.
- **The lookup** is `data.compsLookups` (key to day). End Day drops the keys of past days. A lookup covers every grade and
  wear of one print.

## The API

| Function | Use |
|---|---|
| `Quotes.price(of: CardPrint, wear:)` | The quote of a raw card in a wear |
| `Quotes.price(of: CardPrint, graded:)` | The quote of a graded price by key, or nil |
| `Quotes.price(of: Product)` | The quote of a sealed product |
| `Quotes.spread(of:)` | The spread, for a "±" label |
| `GameStore.seenPrice(of: OwnedCard)` and `seenPrice(of: SealedItem)` | The quote of an item the player owns. A known fake is 0 |
| `GameStore.seenRealPrice(of:)` | The same, as if the item were real |
| `GameStore.lookUpComps(_:)` | Look up comps (a print or a product). False when the time does not fit |
| `GameStore.compsRevealed(_:)` | The player looked up this item today |
| `GameStore.syncQuotes()` | Call it after a direct change to `data.upgrades` or `data.compsLookups` |

## Who uses which price (step 2)

A price that the player sets, or that the game sets for the player, starts from the quote. A price that a buyer or a seller
decides starts from the true price. With the flag off, every row reads the true price.

| Path | Code | Price |
|---|---|---|
| Table asking price | `ShowSession.asking` (`ShowItem.quoted`) | Quote |
| Listing sheet default | `SellGradeSheets` (`reference`, `GameStore.tcgLowest(seen:)`) | Quote |
| Consignment price | `consign` | Quote |
| Store shelf price | `shelfPrice`, `storePrice` | Quote |
| Showcase default price | `showcasePrice` | Quote |
| Rental start price, pull box price | `rentalStartPrice`, `pullPrice` | Quote |
| Buylist and trade-instead value | `buylistPrice`, `sellToShop`, `tradeInsteadValue` | Quote |
| Vendor asking price at a show | `VendorFloor.price` | Quote, with the vendor's noise |
| Stash items, saved items of a contact | `showStash`, `relationshipsEndDay` | Quote, with the vendor's noise |
| Online store offers | `Market.offers` | Quote, with the store's noise |
| Rival table price | `ShowSession.init(show:)` | Quote, with the rival's noise |
| Text that prints a price | `seenPrice(of:)` | Quote |
| Buyer decision | `rollSale`, `Haggle.fair`, `goodsMarket` | True |
| Auctions | `AuctionBuying`, `AuctionHouse` | True |
| Store customers and the clerk | `CardStore` | True |
| TCGplayer repricer | `reprice` in End Day | True (the live lowest listing) |

- **`ShowItem.quoteRatio`** is the quote of the item as a share of its market. `showItems` sets it. `quoted` is `market` times
  the ratio. A buyer reads `market`. Handling wear moves both.
- **`StoreShelfItem.seen`** holds the quote of a shelf item for its shelf price.
- **The vendor's noise** is ±5% (`Balance.quoteDealerNoise`). A vendor item holds its price, so the noise is rolled once
  when the item is made. An online store offer and a rival table are rebuilt from a seed, so they use a stable roll
  (`Quotes.dealerRoll`) of the dealer, the item, and the week.
