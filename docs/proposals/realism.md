# Proposal: the realism pass

**Status: built** (2026-12-04). AJ chose 9 features: "Let's add 1, 2, 4, 5, 6, 7, 8, 9,
10. Make a plan to add those. Challenge the plan and correct." Feature 3 (weather at the park swap) is out. An
independent review checked the first draft against the code. Section 12 lists what it found and what changed.

## The rules for the whole proposal

- **AJ's exception to the store rule.** Memory `project_store_business.md` says that nothing before the lease may
  change. AJ chose features 1, 2, 4, 5, 9, and 10, and they change the game before the lease. This proposal is the
  record of that choice. Features 6, 7, and 8 are store-only. They read `data.cardStore` and do nothing without it.
- **A legacy store stays at ×1.** A store from an older save (`business.legacy`, or `lease == nil`) gets no new store
  factor.
- **An existing save keeps its numbers.** A new save field is optional or has a default, and the decoder reads it with
  `decodeIfPresent` or `v(.key, default)`.
- **Real prices win** (memory `feedback_real_prices_win.md`). No feature edits a stored real price. A quoted ladder
  always rises with the grade, and a quoted 10 is always above the quoted 9.
- **Rejected features stay out**: Japanese product, preorders, new set releases, group breaks, oversize cards.
- **End Day closures** read `data.day` into a local first (memory `project_exclusivity_and_soak.md`). Features 2, 6,
  7, and 9 change End Day or money.
- **Speed** (memory `project_view_performance.md`): no model objects in view inits, no scan of the whole collection
  for each row, and slow totals go through `memoized(_:_:)`.
- **Each phase** ends with its named checks in `Hub/GameTests.swift`, `-test` at `TEST OK` (read
  `Documents/test-result.txt`), a doc update, a commit straight to main, and a push. A new source file needs
  `xcodegen generate` in `app/`.

## 1. Uncertain prices

**What.** The player sees a quote, not the true price. A quote is the public price: a recent sold price with an
error and a lag. The true price is what items really sell for. Good price data is an edge, and a bad quote can cost
the player money.

**The spread depends on how often the item sells.**

| Item | Spread (±) | Why |
|---|---|---|
| Raw card, Near Mint, market under $50 | 4% | Many sales each day |
| Raw card, Near Mint, $50 and up | 8% | Fewer sales |
| Raw card, played (LP to DMG) | 15% | Played sales are few, and conditions vary |
| Slab with a real graded price (`gradedReal`) | 10% | Some sales |
| Slab with an estimated graded price | 25% | No real sales |
| Sealed, in print | 5% | Many sales |
| Sealed, out of print | 12% | Fewer sales |
| Error card (feature 10) | 30% | Very few sales |

**The lag.** A quote shows the true price from 2 days ago.
- `cardFactor` and `sealedFactor` take `day:` now. `CardPrint.market` and `gradedPrice` do not. Add `day:` to both.
- `boosts` apply only on today. The lagged price leaves them out, so a boost reaches the quote 2 days late. That is
  correct.
- `walkCache` caches only today. Add a cache for the lagged factor of each print, keyed on `PriceCycle.version` and
  the day. A row or a sort must not sum 16 daily steps again for each read.

**The quote is stable, and the ladder rises.** The error comes from a seed of the print ID (or product ID) and the
week number. The seed does not include the grade. One error roll applies to every grade of a print, so the quoted
ladder keeps the order of the true ladder. The same item shows the same quote all week on every screen.

**Who uses which price.** Every price path gets a label. The rule: a price that the player sets, or that the game
sets for the player, starts from the quote. A price that a buyer or a seller decides starts from the true price.

| Path | Code | Price |
|---|---|---|
| Table asking price (markup) | `Shows.swift:1241` | Quote |
| Listing sheet default | `Inventory/SellGradeSheets.swift:102-105` | Quote |
| Consignment price | `Consignment.swift:34` | Quote |
| Store shelf price | `StorePricing.swift:121-131` | Quote |
| Player buylist and trade value | `GameStore.swift:1377`, `Shows.swift:2481` | Quote |
| Buyer decision, haggling fair band | `rollSale`, `Haggle.fair`, `goodsMarket` | True |
| Auctions (eBay, the houses) | `AuctionBuying.swift:122`, `AuctionHouse.swift:154-269` | True |
| Vendor asking price | `Vendors.swift:400-401` | Quote, with the vendor's own noise |
| Rival table price | `Shows.swift:1077` | Quote, with the rival's own noise |
| Store customers and the clerk | `CardStore.swift:760-838` | True |

Vendors and rivals price from the quote, because real dealers check the same comps. Buyers pay for what an item is
really worth, so they use the true price.

**Text.** Model text that prints a price goes through the quote, or drops the number. The known places:
`Opportunities.swift:155,175`, `GameStore.swift:1855,1861`, `Shows.swift:330,426`, `Resubmit.swift:132`,
`Collections.swift:647`.

**Better quotes.**

| Way | Effect |
|---|---|
| Comps subscription (new upgrade, $15 every 4 weeks) | Spread ×0.5, lag 0 days. It unlocks at seller level 2, so a new player does not pay a tax on day 1. |
| Look up comps (new action on an item's detail screen, 10 minutes) | Shows the true price of that item for the rest of the day. The name is not "price check", because a counter event already has that name (`CounterEvents.swift:43`). |

**The size.** A grep for `.market`, `market(of:`, `realMarket`, `rawMarket`, and `gradedPrice` outside `Model/` finds
about 696 lines in 100 files. Use this grep as the work list. A `Balance.quotesOn` flag keeps every screen on the true
price until the last commit, so main never shows mixed prices. The steps, one commit each:

1. `day:` on `market` and `gradedPrice`, the lag cache, `Model/Quotes.swift`, and the flag (off).
2. The model paths in the table above.
3. Buy screens.
4. Inventory and selling.
5. Show, counter, and store screens.
6. Totals, rip, stream, social, and model text. Then turn the flag on.

**Tests.** The quote of an item is the same on two reads in one week. A quoted PSA 10 is above the quoted PSA 9. With
the flag on, `rollSale` still reads the true price.

**Doc.** New `docs/55-quotes.md`. Update `docs/05`, `docs/08`, `docs/09`, and `docs/19`.

## 2. Handling wear

**What.** A raw card with no sleeve can lose a little condition when a buyer handles it and gives it back.

- **Sleeves stay on the card.** `OwnedCard` gets `sleeved: Bool?` (nil means no). A card from a pack or a vendor has
  no sleeve. The player sleeves cards in the Inventory with one action: it takes one penny sleeve for each card. A
  sleeved card keeps its sleeve.
- **The table supplies.** `useTableSupplies()` stays as it is. Before the table opens, the setup screen offers
  "Sleeve the load". It takes one penny sleeve for each raw card in the load that has no sleeve. If the stock is
  short, the rush rule of `useSupplies` (`Supplies.swift:192-216`) buys the rest at the rush price, as it does now.
  The player can skip the step and pay nothing.
- **The roll.** A roll happens only on a declined deal: a buyer looks at the card, then does not buy it. A sale moves
  the card out of the stock, so a roll there has no effect. The chance is 3% for each declined look. A hit takes 0.5
  off corners or edges. The floor is 3.
- **The effect.** A hit can drop the wear level (for example, a card at 8.5 drops from NM to LP), and it lowers the
  chance of a high grade. The summary says both.
- Slabs and sealed items do not wear.

**Code.** `ShowItem.condition` is `let condition: Condition?` (`Shows.swift:716`). Make it a `var`. On a hit, change the
table copy and the card in `data.raw`.

**Tests.** A hit lowers one subgrade by 0.5 and updates both copies. A sleeved card never wears.

**Doc.** Update `docs/29` (remove the row from "Not in this change"), `docs/23` (a sleeve now protects a card), and
`docs/19`.

## 4. A helper at the table

**What.** The player can bring a helper to a show or a meet with a table.

| Helper | Cost | Limit |
|---|---|---|
| A friend | Free | 1 show day every 4 weeks. A 2-day show uses 2 of the friend's days, so the friend can do 1 day only. |
| A paid helper | $90 for each show day | None |

- Setup time ×0.6.
- **While the player walks the floor, the helper works the table.** For each arrival in that time:
  - A buyer: the helper sells at the asking price with no haggle. The chance uses the clerk factor
    (`clerkSalesFactor`, `CardStore.swift:247`). The payment method rolls with `rollPayment`.
  - A seller, a trader, or a counter event: the helper says "come back later". The visitor waits up to 30 minutes, as
    a buyer waits now. If the player comes back in time, the visitor is still there.
- No buyer goes into `missed` while the helper is at the table.
- Show theft rolls only at a `.show` venue (`Shows.swift:2661`). With a helper, the time with no one at the table is
  0, so the theft chance is 0. At a meet, the helper changes only sales.

**Code.** A new model function `helperSells(until:)` in `Model/Shows.swift`. `spend()` calls it. It builds each
arrival with `makeBuyer`, and sells with `sellAtShow`. `ShowAutoplay.swift` is a DEBUG benchmark with no sale code, so
the plan does not use it. `ShowSession.helper: ShowHelper?` is saved in `ShowSessionSnapshot` as optional. The pay is
`addLedger(-90, .showFees, "Table helper")` from personal cash at `openTable()`. `data.friendHelperDay: Int?` holds the
friend's last day.

**Tests.** A walk of 2 hours with a helper leaves `missed` empty and records at least one helper sale over a fixed seed.

**Doc.** Update `docs/20` and `docs/29`.

## 5. Rumors and trade bait

**Rumors.** One or two days before a show or a meet, a direct message can say what the crowd wants: "Heard the
Saturday meet has a lot of vintage collectors." 75% of rumors are true. A true rumor raises the weight of one visitor
type ×1.6 for that event. A false rumor changes nothing.
- A rumor comes at 25% for each event on the calendar. Notoriety raises the chance (`messagesEndDay`).
- A rumor is a new `MessageKind.rumor`. `DirectMessage` gets optional fields: the event day, the venue key, the visitor
  type, and `isTrue`. `MessagesView` shows a rumor with no answer buttons.
- `ShowSessionSnapshot` saves the crowd weights that the rumor changed, so a saved show keeps them.

**Trade bait.** Each venue has a want for the day: an era, a set, or a Pokémon name. A trader at that venue weights
table items that match the want ×3, and gives 10% more trade value for them. The venue info card shows the want.
- `pick()` is shared by buyers, pack buyers, and traders (`Shows.swift:1579, 1651, 1672, 1750`). Only `makeTrader`
  passes the want.

**Tests.** A true rumor changes the crowd weights of its event only. `makeTrader` picks a matching item more often over
a fixed seed.

**Doc.** Update `docs/28` and `docs/29`.

## 6. Rent goes up at lease renewal

**What.** A store lease renews at a higher rent. The landlord sends the offer early, and the player can answer.

- **The notice** comes 60 days before the end day. A 6-period lease (168 days) gets it at the start of period 4.
- **The rise** is about 3% for each year of the term: 1.5% for a 6-period lease and 3% for a 12-period lease, plus or
  minus 1%.
- **A high ask.** With a 10% chance, the landlord asks for a rise of 10% to 15%. A real landlord can ask a high rent to
  make a tenant leave.
- **The answers.**
  - Accept: the new rent starts on the renewal day.
  - Negotiate: one try. The chance to cut the rise by half is 50%, plus 10% for each full year in the space. A failed
    try leaves the offer as it is.
  - Leave: close in the 7-day notice window, as now.
- A legacy store (no lease, month to month) has no rise.

**Code.** `StoreLease.rent` is a `let`. Make it a `var` (the synthesized decoder keeps its key). Add
`offer: LeaseOffer?` (optional): the new rent, the day, and whether the player negotiated. In `storeRentDue()`, the
renewal moves above the rent charge, so the first period of the new term is billed at the new rent. Fix the
same-terms text in `Hub/CardStoreView.swift:137`, `:185`, and `:866`.

**Tests.** The first rent of a renewed term is the new rent. A legacy store's rent does not change.

**Doc.** Update `docs/22`.

## 7. Clerk problems

Hired staff can already steal cash ("Register short") and quit (`Model/StoreStaff.swift:143-194`). This feature fixes
a bug and adds what is missing.

- **The bug (its own commit, first).** `updateBusiness` creates a legacy `BusinessState` with `staff == nil`
  (`StoreBusiness.swift:213`). The `staff` getter falls back to `[.standard]` (`StoreStaff.swift:62-66`). The weekly
  `staffWeekEnd` (`StoreBusiness.swift:310`) calls `setStaff(list)` (`StoreStaff.swift:192`), and that writes the list
  (`:70-71`). After one week, the guards at `StoreStaff.swift:147` and `StoreHours.swift:262` pass, and a legacy clerk
  can steal and call in sick. The fix: `staffWeekEnd` starts with
  `guard data.cardStore?.business?.staff != nil`. `setClerk(true)` on a legacy store (`CardStore.swift:419-424`) keeps
  the legacy rules too. The regression check: a legacy store plays 3 weeks, and `staff` stays nil.
- **Stock theft.** A dishonest clerk can take an item: a pack, a single, or a slab, up to $200 of market value. The
  chance uses the cash-theft formula.
  - The item gets a hidden `missing` day (`missingDay: Int?` on the item). A missing item still shows in the
    Inventory, but every sale, listing, load, and shelf path skips it. A buyer who asks for it hears "we cannot find
    it". The value totals keep it until the count.
  - **Cameras** catch a stock thief at once, the same as a cash thief (`StoreStaff.swift:157-160`). The item comes back.
- **The stock count.** A new store action, 2 hours. It removes the missing items, shows the loss since the last count
  (shrink), and books it in the Wallet. One count every 7 days.
- **Two weeks' notice.** A clerk who quits gives 14 days' notice, with a 70% chance. Otherwise the clerk stops coming
  with no notice. The standard clerk still never quits.

**Code.** `staffDay` gets the stock-theft roll. `BusinessState` gets `lastCountDay: Int?`. `Employee` gets
`quitDay: Int?`.

**Tests.** The legacy check above. A missing item cannot sell. A count removes it and books the loss.

**Doc.** Update `docs/22` and `docs/39`.

## 8. A rival store with a life

The `newShop` rival move already exists: "Pallet Town Cards", ×0.95 traffic, once, and permanent
(`StoreFloor.swift:72-113`, `:279-322`). This feature gives it a life.

- **Notice.** A market news line comes 14 days before the opening: "A new card shop is coming to the mall."
- **The location.** One of the three locations. Same location as the player: ×0.85 traffic. Another location: ×0.93.
- **The grand opening.** For the first 4 weeks, the factor is ×0.8 (same location) or ×0.9 (other location).
- **The end.** Each month, the rival can close. The chance is 4%, plus 4% for each 0.25 stars of the player's rating
  above 4.0 (the rating is 1 to 5 stars, `StoreBusiness.swift:170-174`). A rival that closes ends its factor. After a
  close, a new rival can come again.
- A legacy store keeps the old `newShop` rule.

**Code.** `RivalMove` gets `location`, `openDay`, and `closedDay` (optional). `rivalTrafficFactor` and `rivalMoves`
(`StoreFloor.swift:276`) skip a rival that has not opened or has closed. The "only once" guard (`:312`) checks for an
open rival, not any rival.

**Tests.** A rival before its open day has no effect. A closed rival has no effect.

**Doc.** Update `docs/22`.

## 9. Tax audit

**What.** Today every sale counts as income. This feature adds a choice and its risk.

- **A new setting: "Report cash sales"** (default: on). On means no change from today.
- **Which sales are cash.** A sale is cash when its payment method is cash or Friends and Family. The method comes
  from these channels:

  | Channel | Method |
  |---|---|
  | Show, meet, and store counter deals (`ShowSession.accept`, `Shows.swift:1899`) | The rolled method. Pass `pay.method` into `sellAtShow` and `completeSaleNow`. |
  | Facebook meetups (`Meetups.swift:142`) | The rolled method. |
  | Clerk sales (`CardStore.swift:955`) | Roll a method with the counter shares. |
  | Vending cash box (`Vending.swift:227`) | Cash. The card reader share is card. |
  | Private buyers (`Opportunities.swift:268`) | Cash. |
  | Consignment, buylist, pawn | Not cash. The shop pays with a record. |
  | TCGplayer, eBay, Whatnot, the website, auction houses | Not cash. A 1099-K reports them. |

- **The total.** With the setting off, cash sales do not count for income tax. The ledger keeps only 182 days
  (`Balance.swift:27`), so `TaxState` gets `unreportedByQuarter: [Int: Double]?`, the gross of each quarter. The game
  keeps 12 quarters.
- **The audit.** At each income tax date (every 91 days), the game rolls an audit. The chance is 1%, plus 1% for each
  $5,000 of unreported gross in the last 4 quarters, up to 20%.
- **The result.** The audit looks back 3 years (12 quarters). The back tax is 20% of the unreported gross, because the
  player kept no records of costs for those sales. The penalty is 75% of the back tax (the civil fraud penalty for an
  income that the player left out on purpose). Interest is 8% a year. A player who cannot pay goes to collections
  (`sendToCollections(creditor: "IRS", ...)`).
- An audit with no unreported income costs only 4 hours. A bookkeeper (`LateGame.swift`) does it with no time cost.
- **The loss carry.** Unreported sales are gross only. Their buy costs stay deductible, as now. The back tax on the
  gross removes the gain of a loss carry that the hidden sales made.

**Tests.** With a fixed seed, an audit charges 20% × 1.75 of the unreported gross plus interest. With the setting on,
`unreportedByQuarter` stays empty.

**Doc.** Update `docs/26`.

## 10. Error cards

**Research gate first.** The PPT cache has no price for any card on the list. Its only error prints are Base Set
"Charizard (Black Dot Error)" (no market price) and "Cynthia's Gible (ERROR)". The research comes before any code:
- Find a real raw price and graded prices on PriceCharting for each card below.
- A card with no real price gets an estimate (AJ's answer in section 13). AJ sees the list of estimates before the
  code.

**The list to research** (names from the set docs):

| Set | Card | Error |
|---|---|---|
| Jungle | 16 holos | Missing expansion symbol |
| Gym Challenge | Blaine's Charizard | Energy symbol error |
| Team Rocket | Dark Dragonite | No holo error |
| Fossil | Zapdos | Evolution box error |
| Neo Destiny | Dark Exeggutor 33/105 | Typo in the name |
| FireRed & LeafGreen | Magikarp | Rarity error |
| Call of Legends | Phanpy | "Phanphy" |
| Triumphant | Psyduck 74, Weepinbell 53 | "Filp" for "Flip" |

Dialga G LV.X (Platinum) is out. `docs/sets/platinum.md:342` does not confirm that the misprint came in boosters.

**The data.** `rip_set.py` writes the set JSON again at each price refresh, so a print added by hand is lost. The
exporter adds each error print, from a new file `tools/export/errors.json` (card, variant, pull share, sources).

**How the player finds one.**
- An error print looks like its normal print in lists. The card detail shows "Something looks different" when the
  player has the error guide, or after the player owns the card for one day. This is the `looksOff` pattern of fakes.
- A new upgrade, **Error card guide** ($40, one time): the player sees errors at vendor tables and in lots.
- Naive sellers (collectors, garage sales, estate sales, thrift stores) price an error as the normal print. Dealers
  know the well-known errors and price them right.
- Error prints are not in the master-set counts.

**The pull.** An error print takes the place of its normal print at the researched share. Vendor pools weight error
prints by the same share.

**Tests.** A naive seller prices an error at the normal print's price. A dealer prices it at the error price.

**Doc.** Update each set doc, `docs/13`, and `docs/09`.

## 11. Build order

| Phase | Work | Why this order |
|---|---|---|
| 1 | 7: the legacy staff bug | Fixes a live bug. Its own commit. |
| 2 | 7: stock theft, the count, notice | Store-only. |
| 3 | 6: rent at renewal | Small, store-only. |
| 4 | 8: the rival store | Store-only. |
| 5 | 2: handling wear | Small, before the lease. |
| 6 | 4: the helper | Uses the show code. |
| 7 | 5: rumors and trade bait | Uses the show code. |
| 8 | 9: payment methods into the ledger | Needed before the audit. |
| 9 | 9: the setting and the audit | Touches money. |
| 10 | 10: the research gate | No code. AJ sees the price list. |
| 11 | 10: error cards | Only the cards that pass the gate. |
| 12–17 | 1: uncertain prices, steps 1 to 6 | The largest change. It goes last, so the quote covers every new item. |

## 12. The challenge and the corrections (2026-12-03)

An independent review checked the first draft against the code. These are the changes.

| # | Feature | Finding | Change |
|---|---|---|---|
| 1 | 4 | `ShowAutoplay.swift` is a DEBUG benchmark with no sale code. | A new model function, `helperSells(until:)`. A rule for sellers, traders, and counter events. |
| 2 | 1 | The model sets prices from the true price (the table markup, consignment, shelf, buylist). The player can divide the asking price by the markup and find the true price. | The table of paths. A price the player sets starts from the quote. |
| 3 | 9 | The ledger keeps 182 days, so a 365-day total from ledger flags is not possible. | `unreportedByQuarter` in `TaxState`. |
| 4 | 10 | The PPT cache has no price for any card on the list. A print added to the set JSON is lost at the next refresh. | A research gate. The exporter adds the prints. |
| 5 | 1 | `market` and `gradedPrice` have no `day:`. The walk cache covers only today. | Add `day:` and a lag cache. |
| 6 | 1 | A seed with the grade can put a quoted 10 below a quoted 9. | One roll for each print, for every grade. |
| 7 | 1 | Model text prints the true price. | The text goes through the quote. |
| 8 | 7 | The legacy staff bug is real (exact lines in feature 7). | Its own commit and a regression check. |
| 9 | 7 | The code cannot hide a loss. Cameras catch cash theft at once but stock theft only at the count. A daily count makes the loss useless. | `missingDay`, the same camera rule, one count every 7 days. |
| 10 | 6 | The rent charge comes before the renewal. A rise of 3–6% on a 168-day term is about 9% a year. A 21-day notice is too short. | The renewal moves first. About 3% a year. A 60-day notice. A negotiate answer. |
| 11 | 8 | The rating is 1 to 5 stars. The "only once" guard blocks a new rival forever. | Stars. The guard checks for an open rival. |
| 12 | 9 | Evasion always paid. A loss carry from unreported sales hid the platform income. | The back tax on the gross, the 75% fraud penalty, a 3-year look-back. |
| 13 | 9 | Most sales record no payment method. | A method rule for each channel, and its own phase. |
| 14 | 2 | Rush supplies already fill a shortage. A sleeve stays on the card. A 1-point hit is too large. A roll on a sale does nothing. | A `sleeved` flag, a 0.5 hit, a roll only on a declined look. |
| 15 | 10 | A visible variant name makes the deal obvious. Real dealers know the errors. Two names in the list were wrong, and the Dialga misprint is not confirmed in packs. | A hidden error, the guide upgrade, naive sellers only, names from the set docs, Dialga out. |
| 16 | 1 | NPCs with the true price know more than any real dealer. | Vendors and rivals price from the quote. Buyers still pay the true price. |
| 17 | 1 | The size is about 696 lines in 100 files, not 192 in 46. "Price check" already names a counter event. $15 on day 1 is a tax. | The grep, a flag, 6 steps, the name "Look up comps", the unlock at seller level 2. |
| 18 | 4 | The friend on a 2-day show, and theft only at `.show`, were missing. | Both rules stated. |
| 19 | 5 | New message fields, a message with no answer, the saved crowd, and the shared `pick()` were missing. | All four stated. |
| 20 | All | Phase 1 held a bug fix and three features. No phase named its tests. | 17 phases. Each feature names its tests. |

## 13. Answers (AJ, 2026-12-03)

1. **Feature 1, who uses the quote:** vendors and rival tables price from the quote. Buyers pay the true price. As
   planned.
2. **Feature 1, the strength of the quote:** ±4% to ±30%, with a 2-day lag. As planned.
3. **Feature 9:** the "Report cash sales" setting, on by default. As planned.
4. **Feature 10:** "Allow estimates". A card on the list with no real price gets an estimated price, marked "est.",
   as `marketEstimated` marks a print now. The research gate still runs first: it finds the real prices, and AJ sees
   the list of estimates before the code. An estimate comes from the normal print's price × a premium. The premium
   comes from real sales of errors of the same kind (for example, the Jungle no-symbol holos that do have sales). The
   research step writes the source of each premium in `tools/export/errors.json`.

## 14. Changes from the plan

Feature 1, steps 1 and 2 (built 2026-12-04):

- **`market` stays a property.** The plan says to add `day:` to `CardPrint.market`. A property takes no argument, so
  `market` stays and a new `market(day:)` reads a day. `gradedPrice(_:day:)` has a default day. No call site changed.
- **The lag cache key holds the base price.** The key is the print key, the base price, and the day. An error print has
  the key of its normal print, with another base price, so the key alone would give a wrong factor. The cache clears when
  `PriceCycle.version` changes.
- **The roll uses `PriceCycle.hash` and `PriceCycle.unit`.** The hash is FNV-1a, stable between launches. The run's seed
  mixes in, so two runs have different rolls.
- **The ladder clamp runs up the company ladder.** A quoted grade is never under the quoted grade below it, for the same
  company. The graded keys have up to 20 rungs for BGS, so one read does up to 20 cheap steps.
- **An error card has 30% on every grade and wear.** A normal print with an `errorName` (Blaine's Charizard) counts as an error card.
- **The comps subscription bills in the ledger as "Upgrades".** It bills at End Day (`quotesEndDay`), after the losses.
  The first $15 is paid when the player buys it. The Wallet lists it as a bill.
- **A lookup covers every wear and grade of one print.** The key is the print key or the product ID.
- **The vendor noise is a random roll, stored with the item.** The plan says a stable roll of the vendor ID and the item. A
  vendor item does not know its vendor when the game makes it, and it holds its price, so one random roll is stable. An online
  store offer and a rival table are rebuilt from a seed, so they use a stable hash roll.
- **The table asking price uses a ratio, not a new market.** `ShowItem.quoteRatio` holds quote over market. `market` stays
  true for every buyer rule, and handling wear moves both.
- **The TCGplayer repricer stays on the true price.** The plan does not name it. It follows the live lowest listing, as the
  platform does, and `rollSale` compares with the same listing. The listing sheet default uses the quote of the lowest
  listing (`tcgLowest(seen:)`), so the repricer can correct a bad quote.
- **More paths use the quote.** The showcase default price, the rental start price, the pull box price, the stash items of a
  seller, and the saved items of a contact start from the quote. The plan does not name them. They are prices that the game
  sets for the player, or vendor asking prices.
- **Not changed, and open.** The stream auction start price (`LiveStream`, a share of the true market that the player picks),
  the NPC asks of hunting (thrift, antique, pawn, shop case), local store shelf prices (`LocalStores`), `Plug`, `ShopEncounters`,
  messages, and the liquidation in `Opportunities`. They are not in the plan. AJ decides if the vendor rule covers them.
- **The PSA upcharge reads the true value.** The text prints the quote.
- **Tests with the flag on.** Four checks in the existing tests read the true price and fail when the flag is on: the shop sale in
  the challenge, the clearance price, the pull price, and the showcase default. Step 6 changes them when it turns the flag on.

Feature 1, steps 3 and 4 (built 2026-12-04):

- **One helper file.** `Support/QuotedPrice.swift` holds `quoteText(_:spread:)`, `spreadText(_:)`, the spread of each item
  type, and `CompsLookupRow`. Steps 5 and 6 reuse them.
- **The "~" uses a shown spread.** The shown spread is 0 with the flag off and after a lookup, and half with the
  subscription. The plan says "more than 5%" and does not say this. With the subscription, a Near Mint card loses its "~".
- **A lookup button on two screens.** The plan names the card detail screen. The sealed detail screen has the same row, as
  the lookup works for a product too.
- **The detail screen still shows true prices in `GradedPricesGrid`.** The grid is in `Rip/Panels.swift`, and the rip,
  the show goods sheet, and the detail screen share it. It is not in the files of steps 3 and 4. Step 6 must change it.
- **A price that the model decides stays true on the screen.** The pawn loan button shows the true loan, as the model pays
  it. The kid's fair offer at a game shop and the lowball offer show the true share, as the model charges it. The Open EV
  of a sealed item comes from `expectedValue`, which reads true prices. The auction reserve text uses the quote, but the
  model sets the reserve from the true market, so the shown reserve can differ from the real one. The player sees the
  quote and the model uses the truth, as for any quote.
- **The consigned card of a customer stays true.** `ConsignedCard` holds no print, so the store growth screen cannot make
  a quote. It shows the true market and the shelf price from it.
- **The pawn list and the dead stock list keep the model order.** `pawnable` sorts by the true market. The screen keeps
  that order. The rental lists and the store stock list sort by the quote again in the view.
- **The showcase list filters on the quote.** The showcase takes a card at $1,000 or more. The screen shows a card
  whose quote is $1,000 or more, but the model checks the true market. A card with a quote above and a true price below is
  refused with the model's line.
- **The bulk group value sums the quotes of its prints.** The bulk detail screen groups a bulk box by rarity and sums each group.

Feature 1, steps 5 and 6 (built 2026-12-04):

- **A table item and a stream item hold the quote.** `ShowItem` and `StreamItem` have `quoteRatio` and `shownSpread`, set when the
  item is made. A lookup of the same day after that does not change an item that is on the table already.
- **The offer sliders start from the quote.** The slider sends a price in dollars. The seller or buyer judges that price
  against the true value. The collection panel does the same with `collectionSeen`.
- **Left on the true price.** The trade value of the player's items to a seller, and the trade-in credit (the model pays them).
  The Rip & Ship buyer meter. The Cool Stuff verdict line (the post prints the true numbers). Hit tiers and hit effects.
  The goals and the made-it screen (the model checks the true collection value). A lot, a bulk box, and a pawned item in the seen total.
- **Open EV is compared with the quote.** The line shows the true EV (a model number). The green and orange color compares it
  with the quote, as the Inventory detail screen does.
- **The pawn shop, the antique mall, the game shop shelves, the buy-ins, the display case, and the plug price from the quote.**
  The First Officer decided this under the rule "dealers price from the quote, naive sellers do not". A hunting stock is saved,
  so its noise is a random roll. A shelf is rebuilt from a seed, so its noise is a stable hash roll of the shop and the item.
  The plug uses the quote only for the market floor of its price. The `isHot` check stays true.
- **The stream start price is the quote.** The auction `startShare` is the price over the true market, so the start price is
  the price on the screen.
- **The mismatches of steps 3 and 4 are fixed.** The auction reserve, its seller fee, and its estimate start from the quote, as the
  screen shows. The showcase minimum of $1,000 reads the quote, as the list shows.
- **The gouge line reads the quote.** A shelf price of 120% of the quote must not be a gouge. With the true price, a quote 5% high
  made it 126% of market. The player cannot see the true price, so the line uses the number that the player uses.
- **Checks changed when the flag went on.** The shop sale in the challenge, the pull price, the clearance price, the loose pack and
  box price, the showcase default price, and the gouge setup now compare with the quote. The pawn shop slab check compares with the
  quote of the normal print and the dealer noise. The lookup check tests `compsRevealed`, not a price that can equal the quote by chance.
- **The totals are quotes.** A total is the sum of `seen`. The saved morning worth uses `seenNetWorth`. The first report after an
  old save changes its day change, because the old value was true.
- **The quote cache.** The first measure with the flag on showed the seen totals 9 times slower than the true totals (30 ms for 3,500
  items). `Quotes.cached` brought it to 5.6 ms (the true totals take 3.3 ms). The hub, the show, and the Inventory churn stay
  within 6% of the flag off.

Phase 2 (feature 7, built 2026-12-03):

- **The shrink is a ledger entry with $0.** The plan says the count "books it in the Wallet". The player paid for the
  stock when they bought it, so a cash charge would count the loss twice. The "Stock shrink" entry holds the value in
  its label and moves no cash.
- **Stock theft is its own roll.** It uses the cash-theft chance, with the same clerk, but it rolls a second time. The
  cash-theft rate stays as it was.
- **One central filter.** `storeStock` skips a missing item. The other paths (`storeLoanable`, online listings, holds,
  special orders, pull boxes, the break check, dead stock) have their own `isMissing` check.
- **Closing the store.** A missing item never comes home. The close report says how many the clerk took.

Phase 3 (feature 6, built 2026-12-03):

- **Leave is the existing close.** The plan says Leave closes in the 7-day notice window, as now. The "Leave" button
  opens the same close dialog, and it is active only in the notice window. The game does not close the store by itself.
- **Accept changes nothing but the screen.** With no answer, the offer stands and the lease renews at that rent.
  Accept only hides the buttons.
- **The rise per period.** 0.25% for each period of the term, so 6 periods give 1.5% and 12 periods give 3%.
- **The offer box shows on every tab.** It sits under the rent banner, and the Setup tab keeps the lease text.
- **The rent warning and banner** show the offered rent when the renewal comes first.

Phase 4 (feature 8, built 2026-12-03):

- **The notice is an End Day line, not a news event.** News events (`MarketEvent`) move prices, so they do not fit.
  The report line starts with "Market news:". The rival is created at the month-end review, with an open day 14 days
  later. The line comes at that review, so it is 14 days before the opening. A second line comes the day before.
- **The old rule stays for old data.** A new shop with no `openDay` (an older save, or a legacy store) keeps ×0.95 for
  good, and it still blocks a second shop.
- **The close chance** counts full 0.25-star steps, with a cap of 50%.
- **A closed rival leaves the list** at the next rival move, so the list does not grow.

Phase 5 (feature 2, built 2026-12-03):

- **Not at the player's own store.** The roll runs only at a show, a meet, or another venue with a table. The store
  counter shows stock behind the counter, and the player controls it.
- **A trader's look counts.** A decline, a polite pass, or a walk-away by a buyer or a trader rolls once, on one item of
  the deal. A seller never rolls.
- **The hit also lowers the table price.** The table copy gets the new market with the new condition, so the asking
  price follows the wear.
- **The summary text hides the subgrades.** A line says the card lost condition and the wear level, as the player
  cannot see a subgrade.

Phase 6 (feature 4, built 2026-12-03):

- **The theft chance is not 0.** The away time is 0 with a helper, as the plan says for the roll. The base chance of
  `rollShowTheft` stays, because it covers the time that the player is at the table too.
- **The helper also serves a buyer who would wait too long.** While the player deals at the table, a buyer who has
  waited 30 minutes goes to the helper, so no buyer is missed. The plan names only the time on the floor.
- **A seller or a trader who waits still counts as missed after 30 minutes.** The plan says "as a buyer waits now". The
  helper decides at the time of the arrival whether it is a buyer (with the seller and trade shares of the crowd). A
  waiting person is a seller or a trader when the player comes back.
- **The helper does not haggle and does not score the deal.** No reputation, contact standing, or deal record comes from
  a helper sale. The buyer must have a limit at or above the asking price. A buyer who sees a fake ends the deal.
- **The picker.** The friend choice is not in the list when the friend is not free.

Phase 7 (feature 5, built 2026-12-03):

- **The saved crowd is the venue.** The plan says the snapshot saves the changed crowd weights. `Venue.rumorType` holds
  the visitor type, and the snapshot already saves the venue. `Venue.weights` applies the ×1.6.
- **A rumor is about a show's first day.** A 2-day show gets one rumor, and a true rumor applies to both days.
- **Only meets the player can go to.** A meet that the reputation tier locks gets no rumor.
- **The notoriety step is 3%** for each point, with a cap of 50%. The plan says only "raised by notoriety".
- **The want shows in two places:** the show detail on the calendar (for the first day) and the setup screen. The hub
  row of a meet does not show it. The want comes from the venue name and the day, so a day 2 of a show can have a new want.
- **The player's own store has no want.** Its trade rules differ.
- **The test for `makeTrader`** checks `pick(_:want:)` and `giveValue`, which `makeTrader` calls, because `makeTrader` is
  private and its picks use random rolls.

Phase 8 (feature 9, payment methods into the ledger, built 2026-12-04):

- **The ledger entry holds the flag.** `LedgerEntry.cash` (optional) is true for a cash sale. It is not a per-quarter
  total: phase 9 needs a flag on the entry, so the audit can skip the entry in `taxableProfit`.
- **A deal with no roll gets a roll.** Counter events, special orders, holds, and clerk and register sales have no
  payment roll. `rollCounterMethod()` rolls from the `payMix` shares, with no policy and no fee. It changes no money.
- **A sealed collector counts as a private buyer** and is cash. The bulk buyer (a card club), the bulk broker, and
  trade cash are not marked. The plan does not name them.
- **Accessories at the counter** (`Supplies.swift`) are not marked. The plan names only item sales.

Phase 9 (feature 9, the setting and the audit, built 2026-12-04):

- **A flag on the entry, plus the quarter total.** `LedgerEntry.unreported` makes `taxableProfit` skip the sale. The
  plan says only the quarter total. The ledger cannot say which entry to skip from a total, and the setting can change
  between sales. The total stays for the audit, because the ledger keeps 182 days.
- **Interest is simple interest** on the back tax and the penalty, from the end of each quarter. The plan says only
  "8% a year".
- **The bill is paid from cash only.** `canAffordCash`, with no card advance. A player who cannot pay goes to
  collections, as the plan says. The balance is the back tax and penalty, and the interest is the accrued fee.
- **The personal account pays the audit.** `settleIncomeTax` runs at End Day outside the business account, so the
  audit follows it. A store sale is in the same total.
- **The 4 hours come off the next morning.** An End Day line says so. The audit adds 4 hours to `data.hour`, up to the
  end of the day.
- **The bookkeeper is the existing charge.** The game has no bookkeeper upgrade. `hasBookkeeper` is true when the sales
  of the last 4 weeks pass the free amount of $25,000, the same rule as the monthly charge.
- **The audit roll runs for every player,** even with the setting on (1%). The plan says an audit with no unreported
  income costs 4 hours.
- **A reversal of an unreported sale is not undone.** The chargeback still counts as a refund in the profit.

- Feature 9 (review fix): a Friends and Family reversal of a hidden sale is hidden too. It lowers the hidden total,
  not the reported profit. Before the fix, a reversal lowered the tax on sales that the player never reported.

Phase 11 (feature 10, error cards, built 2026-12-04):

- **The error prints are in their own list.** The plan says the exporter adds each error print to the set file. The file
  has a new `errors` list, not new entries in `prints`. The slot map indexes, the vendor pools, and the master set count
  never see an error print, and no existing index moves. A saved card keeps the ref (set, number, name, variant), so an
  old save loads the same print. `SetLibrary.print` and the price refresh at load read `errors` too.
- **The script runs after `fill_graded.py`,** not right after the set export. The ladder of an error print comes from the
  filled ladder of its normal print. The script is idempotent: it rebuilds `errors` in full on each run.
- **Blaine's Charizard and Fossil Zapdos.** The normal print and its key stay. The set file gives the normal print an
  `errorName` ("Energy symbol error"), and the corrected print is a new error print (10% and 30% of the pulls).
- **Premiums per grade.** A grade with a premium in `errors.json` uses it. Every other grade (including CGC and BGS) uses the
  raw premium. A grade that falls under the grade below it takes the lower grade's price, and a 10 that is not above its 9
  takes the 9 × the ratio of the normal 10 to the normal 9. The grades that come from a PriceCharting premium and kept their
  value stay real. The other grades are estimates. An estimated entry has no real grade.
- **The price key follows the normal print.** An error print uses the key of its normal print, so the two prices move together.
  The factor still reads the print's own base price, so the two can differ a little. An error price is not always above
  the normal price on every day.
- **The master set key is the normal print's key.** An error card fills the slot of its normal print. It adds no slot.
- **Naive sellers.** The collector, the garage sale, the estate sale, the thrift store, the antique mall, the pawn shop, a
  lot from a seller, and a private seller online (messages) price the normal print. The dealers and the online store
  (eBay singles) price the error print. A counter event, a show visitor, a shop encounter, and a work deal never hold
  an error print.
- **The error line.** The Error card guide shows "Error card" with the error name through `GoodsDetail`, the table rows,
  and the card sheet. A normal print that is itself the error (Blaine's Charizard, Zapdos) shows it too.
- **A large price.** The corrected Blaine's Charizard PSA 10 is ×33.85 of the normal PSA 10 (about $230,000). The number comes
  from `errors.json`. AJ must confirm it.

Review fixes, 2026-12-04 (features 2 to 10):

- **A. The helper and the player sell one item once.** `helperServe` skips a buyer whose items are in the deal of the
  visitor at the table (`buyItems` and `giveItems`). `accept` stops a buy or a trade with a note when an item is not on
  the table. `sellAtShow` returns when the item is in no stock list. Test: "tableHelper".
- **B. A legacy store gets no rent rise.** `leaseOfferDue` needs a business state that is not legacy. No business state
  means a legacy store. Test: "leaseRenewal".
- **C. A missing item is not store stock.** `storeBreakInEndDay` and `storeStockValue` skip it, so a break-in and the
  rider claim do not count it. Test: "break-in".
- **D. A reversal lowers the quarter of the sale.** `PaymentReversal.saleDay` (optional) holds the day of the sale.
  `noteUnreported` subtracts from that quarter and stops at 0. A reversal from an old save has no day and uses the
  current quarter. Test: "taxAudit".
- **E. The calendar shows the want of each show day.** A two-day show with two different wants shows both, by weekday.
  The session reads the want of the current day, so the two agree.

Review fixes, 2026-12-04 (feature 1, quotes):

- **F. The grader strip shows the quote.** "Back from the grader" uses `quoteText(card.seen, ...)`.
- **G. A trader's binder shows the quote.** Each row shows the quote × the PC premium (`FloorListing.seenDeal`). The total
  of the offer is the sum of the shown rows plus the cash.
- **H. The collection trade value is a quote.** `tradeValue` sums `tradeInsteadValue`, and the screen prints it.
  docs/55-quotes.md no longer lists the trade value as true.
- **I. Lists sort by the quote.** Vendor stock, lot pieces (and the "Best:" line), show items, hunt stock, and house
  lots use `sorted(byKey:by:)` on the quote. The key runs once for each element.
- **J. A quoted 10 is above its quoted 9.** When a grade is truly above the grade below, `gradedQuote` quotes it at least
  $0.01 above, and at least the quote below × the true ratio. Test: "quotes" scans Roaring Skies and then other sets
  (0.8 s) at roll -1 and +1. `Quotes.testRoll` (DEBUG) forces the roll.
- **K. Goal progress shows the quote.** `seenGoalProgress` reads `seenCollectionValue`. The goal check keeps the true value.
- **L. Log lines show the quote.** The stream "Pulled" line and the short giveaway line use the quote.

Second review fixes, 2026-12-04 (items 1 to 5):

- **M1. A shared price key keeps one walk for each tier.** An error print and its normal print share a price key, but
  their base prices can fall in different step tiers. `PriceCycle.walk` keyed its cache and checkpoints by the key only,
  so the first read set the walk for both. The cache and the checkpoints now hold the tier in the key. The two prints
  still drift together where the tiers match. The lag cache already holds the base price. Test: "market".
- **M2. A dealer ignores the comps of the player.** `Quotes.dealerQuote(of:)`, `dealerRatio(of:)`, and `Quotes.asDealer`
  give the 2-day lag, the full spread, and no lookup. Every dealer path uses them: `Market.offers`, `shelf`, `buyIns`,
  `displayCase`, `plugOffers`, the rival table, the vendor floor, the stashes, the saved items, and the hunting stock. The
  player's own view keeps the player's quote. The cache has its own key for the dealer view. Test: "quotes".
- **M3. The auction gate reads the quote.** `auctionBlock` for a slab and for sealed product reads `seenRealPrice`, like
  the Auction tile. The consignment is the decision of the player. Test: "sealedAtHouse".
- **M4. An error card shows the normal print until the player can see the error.** The quote, the spread, the "est."
  mark, and the graded grid of an error print are those of its normal print, until the Error card guide, or one day of
  ownership for a card of the player (`Quotes.seenPrint`, `Quotes.withErrors`, `OwnedCard.errorKnown`). A dealer and a
  buyer use the true price. Goods that the player does not own use `Quotes.asListing`. Test: "errorCards".
- **M5. The tax box shows the next roll.** `auditChanceAtNextDate` counts the current quarter, because the roll at the
  end of the quarter uses it. `auditChance` stays the chance of a roll on the day. Test: "taxAudit".
- **M6. A trade want matches a whole word.** `TradeWant.matches` finds the name as a word, so "Mew" does not match
  "Mewtwo". Test: "rumorsAndBait".
- **M7. The PSA upcharge preview is marked "est.".** The grader decides the upcharge from the true value. The preview
  uses the quote, so it says "est." and "The bill can differ." The model keeps the true value. Test: none (text only).
- **M8. The lease offer shows the rent with the space factor.** The offer line, the accept line, the negotiate line, and
  the store screen show `CardStoreState.paidRent`, the rent that the store pays. Test: "leaseRenewal".
- **M9. A showcase price is not scaled by the quote ratio.** `ShowItem.dealQuoted` for a showcase item is the higher of
  its quote and its showcase price. Test: "quoteViews".
- **M10. Pack-up with a helper counts every arrival that is left as missed.** A waiting buyer and a later arrival count,
  the same as without a helper. Test: "tableHelper".

## 15. Answers on the error cards (AJ, 2026-12-03)

The research gate wrote `tools/export/errors.json`. AJ answered three questions:

1. **Blaine's Charizard and Fossil Zapdos:** "Corrected is the rare". The error is the common print of these two cards.
   The game's normal print becomes the error print. The corrected print is the rare variant, with its real price.
2. **The price of an error print:** "Normal × premium". The price is the game's normal price × the premium seen on
   PriceCharting (the error price / the normal price, both from PriceCharting). An error print is never below its
   normal print.
3. **The three estimates:** approved. Magikarp reverse holo (FireRed & LeafGreen) ×1.0, Phanpy "Phanphy" normal ×5,
   and Phanpy "Phanphy" reverse holo ×2. Each one is marked "est.".

Left out: Dark Exeggutor, Psyduck 74, and Weepinbell 53. The error is on every copy, so the normal price covers them.
