# Quotes

**Status: built, flag on** (2026-12-04; `Model/Quotes.swift`; the plan is in `proposals/realism.md`, section 1).

The player sees a quote, not the true price. A quote is a recent sold price with an error and a lag. The true price is
what items really sell for. Good price data is an edge, and a bad quote can cost the player money.

`Balance.quotesOn` is the flag, and it is on. With it off, every quote function returns the true price, and the game
plays as before. The DEBUG launch argument `-quotesoff` turns it off, to compare `-bench` and `-showbench`. The tests
turn it off for the checks of the old behavior.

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
| Pawn shop, antique mall (hunting asks) | `makeHuntStock` | Quote of the normal print, with a noise rolled once |
| Game shop shelf, buy-ins, display case | `Market.shelf`, `buyIns`, `displayCase` | Quote, with a stable noise of the shop |
| Gray market plug | `plugOffers` | Quote, with a stable noise of the plug (only the floor on the market) |
| Stream start price, Buy Now price | `StreamView` (`StreamItem.quoted`) | Quote |
| Auction reserve, seller fee, estimate | `consignToAuction`, `consignSealedToAuction` | Quote |
| Showcase minimum ($1,000) | `showcaseBlock`, `storeShowcaseBlock` | Quote |
| Gouge line (1.25× market) | `noteGouge` (shelf and table) | Quote |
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

## The screens (steps 3 and 4)

The helpers are in `Support/QuotedPrice.swift`.

| Helper | Use |
|---|---|
| `quoteText(_:spread:)` | The text of a quote: "~$12.00" when the spread is over 5% (`Quotes.tildeAbove`), and "$12.00" when it is not |
| `spreadText(_:)` | "±8%", or nil when the price is exact |
| `OwnedCard.seen`, `.quoteSpread` | The quote of a card (a known fake is 0), and its shown spread |
| `SealedItem.quoteSpread`, `Product.quoteSpread`, `CardPrint.quoteSpread(wear:)`, `CardPrint.quoteSpread(graded:)` | The shown spread of an item |
| `VendorGoods.seen(_:)`, `.quoteSpread` | The quote of a market value that goods hold, and its spread |
| `VendorItem.seen`, `StoreOffer.seen`, `AuctionLot.seen`, `ShopEncounter.seen` | The quote of the item's market |
| `GameStore.seenPrice(ofItem:market:)`, `quoteSpread(ofItem:)` | The same, for a row that holds only an item ID and a market (a rental, a loan, a store row) |
| `CompsLookupRow` | The spread label and the "Look up comps" button |

- **The shown spread** is not the table spread. It is 0 with the flag off and 0 after a lookup, and half with the
  comps subscription. Use `Quotes.shown(_:key:)` for a new item type.
- **A price that the player sees as "market"** goes through `quoteText`. A number that feeds a model call, a sort key, or
  a filter uses the quote too, so the order of a list does not show the true price. A sort uses `sorted(byKey:)`.
- **A total** (the collection value, the market value) has no "~". The next step changes it.
- **The detail screen** of a card and of a sealed item shows `CompsLookupRow`. The button needs the quotes on, and it
  is off when the lookup does not fit in the day.
- **Left on the true price.** Some numbers come from a model function that the screens must match: the pawn loan, the
  kid's fair offer at a game shop, the Open EV, and the price of a customer's consigned card. See section 14 of the
  proposal.

## The show, rip, stream, and social screens (step 5)

| Item | Quote and spread |
|---|---|
| `ShowItem` | `quoted` (market times `quoteRatio`), `shownSpread`, `quotedText`, `dealQuoted` (with the PC premium) |
| `StreamItem` | `quoted`, `shownSpread`, `quotedText` (same fields, set in `streamStock` and `streamItem(for:)`) |
| `RipCard` | `seen`, `quoteSpread`, `seenText` (a card in its pack condition) |
| `FloorListing` | `seen`, `quoteSpread`, `seenText` (a trader's card) |
| `CollectionLot` | `seenPiecesMarket`, `seenDealValue`; `ShowSession.collectionSeen(_:_:)` |
| `PostSubject` | `value` stays true for the post model. `seen` and `spread` are for the list and the sale price |

- **The offer sliders start from the quote.** `CounterSlider` and the collection panel get the quote as their "market". They
  send a price in dollars, so the model sees the player's price. A seller or a buyer judges that price against the true value.
- **The stream start price and the Buy Now price are a share of the quote.** `startShare` is the price over the true market,
  so the auction starts at the price that the screen shows.
- **`GradedPricesGrid` shows quoted graded prices** (the card detail screen, the show goods sheet, the rip). The Black Label and
  the CGC Pristine 10 come from the quotes of their base grades.
- **The trade value of the player's items to a seller is a quote.** `tradeValue` (a collection) and `tradeInsteadValue`
  (one item) use the quote × 110%, so the screen does not show the true price.
- **Left on the true price.** The credit that a trade-in pays: the model pays it. The Rip & Ship buyer meter (`shipValue`) and the Cool Stuff verdict
  line: the post model prints the true numbers. Hit tiers and hit effects: the game's own drama reads the true price.

## The totals, the leftover paths, and the flag (step 6)

- **The shown totals are the sum of the quotes.** `seenMarketValue`, `seenCollectionValue`, `seenNet`, and `seenNetWorth` use
  `OwnedCard.seen` and `seenPrice(of:)`. They are memoized on `dataRevision` and `PriceCycle.version`, like the true totals.
  The Hub, the Finances screen, the Loans screen, the Inventory header, and the morning report show them. A lot, a bulk
  box, and a pawned item stay on the true price in the seen total.
- **The model reads the true totals.** `collectionValue` stays true, because the goals check it (`goalProgress`), and
  so does the made-it screen. `marketValue` and `netWorth` stay for the model.
- **Naive sellers do not use the quote.** Thrift stores, garage sales, estate sales, private sellers in messages,
  `ShopEncounters`, and the `Opportunities` liquidation price from the true price.
- **A dealer rule for the pawn shop and the antique mall.** They price the normal print of an error card, so the quote
  is the quote of the normal print. The slab price at a pawn shop is under the quote, not always under the true price.
- **The gouge line reads the quote.** The player sets a shelf price as a share of the quote. The line of 1.25× market
  uses the same number, so a share on the screen means the same share in the rule.
- **The reserve of an auction, its seller fee, and its estimate start from the quote.** The hammer price reads the true
  price.
- **The cache.** `Quotes.cached` holds a quote for each print, wear or grade, and base price. It clears when the price
  version, the day, the flag, the subscription, or the lookups change. A total over 3,000 cards and 500 slabs takes
  about 4 ms more than the true total (`-bench`: "totals": 3.2 ms true, 6.8 to 7.0 ms seen, after the dealer and error
  views). The seen line computes three totals (market, collection, and net worth). The true line computes two.
- **A test that turns the flag on or off** sets it back to on at the end. The memoized totals do not clear when the
  flag changes, so such a test changes the data first.

## Dealers and error cards (second review, 2026-12-04)

- **A dealer ignores the comps of the player.** A dealer price starts from `Quotes.dealerQuote(of:)` or
  `Quotes.dealerRatio(of:)`. These use the lag of 2 days, the full spread, and no lookup, so the subscription and a
  lookup do not move a dealer price. `Quotes.asDealer { }` runs any quote read in this view. The cache has its own key
  for it. The paths: `Market.offers`, `shelf`, `buyIns`, `displayCase`, `plugOffers`, the rival table, `VendorFloor`,
  the stashes, the saved items of a contact, and the hunting stock. The player's own view keeps the player's quote.
- **The auction gate reads the quote.** `auctionBlock` and the Auction tile read the same quote. The consignment is the
  decision of the player. The hammer price reads the true price.
- **An error card shows the normal print until the player sees the error.** Until the Error card guide, or one day of
  ownership for a card of the player, the quote, the spread, the "est." mark, and the graded grid are those of the
  normal print (`Quotes.seenPrint`). A card of the player reads them inside `Quotes.withErrors(known: errorKnown)`
  (`OwnedCard.seenRealPrice`, `seenRaw`, `scoped`). Goods that the player does not own (a table, a lot) read them inside
  `Quotes.asListing`. A dealer and a buyer use the true price. The cache key holds the dealer view and the error view.
- **The PSA upcharge preview is an estimate.** The grader decides the upcharge from the true value of the card
  (`psaUpcharge(tier:value: card.market)`). The grading sheet shows a preview from the quote, marked "est." with the line
  "The bill can differ." The model keeps the true value, so the screen does not show the true price.
