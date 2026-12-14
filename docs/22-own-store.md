# Your Own Store

**Status: built.** The lease, three locations, the build-out, the
shelves, the prices, the clerk, the open days, working the counter,
the fixtures, the events, the buylist, store credit that expires, the sealed
buylist, consignment in the player's cases, a bigger space, the bulk box, split
prices, online listings, the lease term and the buyout, store rent,
overhead, eviction, closing the store, and the reaction of the game shops
(`Model/CardStore.swift`, `Model/StoreEvents.swift`, `Model/StoreBuying.swift`,
`Model/StorePricing.swift`, `Model/StoreLease.swift`, `Model/StoreExtras.swift`,
`Model/StoreConsignment.swift`, `Model/StoreCredit.swift`,
`Model/StoreSealedBuylist.swift`, `Model/StoreExpansion.swift`,
`Hub/CardStoreView.swift`, `Hub/StoreGrowthViews.swift`).
The numbers are
in [19-prototype-values.md](19-prototype-values.md#your-own-store).

The business side of the store (store numbers, customer types, reviews, marketing, the distribution
ladder, the opening tasks, staff, the floor, rivals, and store levels) is in
[proposals/store-business.md](proposals/store-business.md). It starts with the lease. The game before
the store does not change.

The player starts with no storefront (see
[01-premise-and-loop.md](01-premise-and-loop.md#starting-point)). A
store of their own is a late goal. The game shows the goal from day 1,
but the player decides when to sign. The store does not open by itself
at a number.

## Before the lease

The hub's Today card has a row for the store. Before the lease, the
row opens a screen that shows what a landlord wants:

| Requirement | Value | Why |
| --- | --- | --- |
| Reputation | Trusted (tier 2) | People must trust the player before they shop with them. |
| Sales over the whole run | $2,500 | The player must show that they can move product. |
| A seller's permit | $50, one time, from the Wallet | The store collects sales tax (see [26-taxes.md](26-taxes.md#the-sellers-permit)). |
| Cash | The first rent, a deposit of one rent, and the build-out | The landlord and the builder want their money first. |

The player names the store, picks one location, and picks the lease
term.

## Locations

Each location trades rent for foot traffic. Rent is due every 28 days,
the same cycle as the home rent (see
[16-time-and-day.md](16-time-and-day.md#rent)).

| Location | Rent | Build-out | Customers on a weekday | Small-budget customers |
| --- | --- | --- | --- | --- |
| Oak Plaza strip mall | $1,400 | $3,500 | 12 | 30% |
| Main Street storefront | $2,400 | $5,000 | 20 | 25% |
| Northgate Mall | $3,800 | $7,000 | 32 | 50% |

The rent in the table is for the short term (see
[The lease term](#the-lease-term)).

The build-out takes 7 days. The player can stock the shelves during
the build-out. The first 7 open days are the grand opening, with 50%
more customers.

## The lease term

The player picks a term when they sign. A term is a number of rent
periods of 28 days.

| Term | Length | Rent |
| --- | --- | --- |
| 6 periods | 168 days | The rent in the Locations table |
| 12 periods | 336 days | 10% lower |

The deposit is one rent of the term the player picked. The Lease box
and the sign dialog show the term and the end day.

- **Closing before the term ends**: the player pays a buyout of 3
  rents, or the rent for the rest of the term if that is less. The
  landlord keeps the deposit. The player needs the cash for the
  buyout.
- **Notice window**: in the last 7 days of a term, the player can
  close with no buyout. The landlord gives back the deposit.
- **The offer**: 60 days before the end day, the landlord sends an offer for the next term. The End Day report has a
  line, and the store screen has a "Lease offer" box. The rise is about 3% for each year of the term: 1.5% for a
  6-period lease and 3% for a 12-period lease, plus or minus 1%. With a 10% chance, the landlord asks for a high rise of
  10% to 15%.
- **The answers**: Accept, Negotiate, or Leave. Negotiate has one try. The chance is 50%, plus 10% for each full year
  in the space. A win cuts the rise by half. A loss leaves the offer as it is. Leave is the close in the notice window.
- **Renewal**: on the end day, the lease renews for the same term at the offered rent. The renewal comes before the
  rent charge, so the first rent of the new term is the new rent. A reply is not needed: with no answer, the offer
  stands. The player must close in the notice window to leave.
- **Old saves**: a store from an older save has no term. Its lease
  runs month to month. The player can close at any time, and the
  landlord gives back the deposit.

## Overhead

Every 28 days, with the store rent, the store pays overhead. The
ledger category is "Store overhead".

| Cost | Strip mall | Main Street | Mall |
| --- | --- | --- | --- |
| Insurance | $90 | $130 | $200 |
| Utilities | $140 | $220 | $380 |
| POS software | $60 | $80 | $100 |
| Card fees | 3% of the store's sales in the period | the same | the same |

The card fees cover every card sale at the store. A card sale at the counter has no second fee. The clerk sells more with the card reader (see [25-payment-methods.md](25-payment-methods.md)).

The overhead and the rent count in the costs of the "Last 7 days" box
on the day before the payment. If the player cannot pay the rent and
the overhead, the landlord locks the store (see
[Store rent and eviction](#store-rent-and-eviction)).

## Rival game shops

Cardboard Castle and Top Deck Games see a new store as a competitor.
When the player signs a lease:

- Each shop takes 15 standing points from the player. Standing does
  not go below 0.
- While the store stands, a shop consigns for the player and rents its
  case only at Trusted (AJ, 2026-12-11). Below Trusted, cards on
  consignment come home the next day, and the case rental ends. At
  Trusted and Friend, the shop also works with the store: referrals, a
  stock swap, co-hosted events, and an emergency case. See
  [63-store-ties.md](63-store-ties.md), part 5.

When the store closes, consignment opens again at Regular. The standing
does not come back. The sign dialog tells the player all of this.

### A rival shop that opens and closes

Added on 2026-12-03 (docs/proposals/realism.md, feature 8; `Model/StoreFloor.swift`). At each month-end review, a rival
move can start (25%). One kind of move is a new shop, "Pallet Town Cards".

- **The notice.** The End Day report has a "Market news" line 14 days before the shop opens: "A new card shop is coming
  to" a place. A line the day before says the shop opens tomorrow.
- **The place.** One of the three store locations, at random. At the player's location, the traffic factor is ×0.85. At
  another location, it is ×0.93.
- **The grand opening.** In the first 4 weeks after it opens, the factor is ×0.8 (same location) or ×0.9 (another
  location). A shop that has not opened has no effect.
- **The end.** At each month-end review, an open shop closes with a 4% chance, plus 4% for each full 0.25 stars of the
  player's rating above 4.0 (1 to 5 stars). A closed shop has no effect. After a close, a new shop can come again. Only
  one new shop is alive at a time, from the notice to the close.
- **Older stores.** A store from an older save keeps the old rule: a new shop opens at once, takes ×0.95 of the
  traffic for good, and a second one never comes. A new shop in an older save keeps that rule too.

## Stock

The player moves items from Inventory into the store. An item in the
store has the tag "IN YOUR STORE". It cannot be listed, graded, or
brought to a show until the player takes it back. The player can take
an item back at any time, from the store screen or from the item's
Status box.

- The store holds 40 cards and slabs, and 40 sealed items. Fixtures
  and a bigger space add room. Consigned cards use card slots.
- PC items, master set cards, listed items, and known fakes cannot go
  into the store.
- A sealed case never goes on the customer shelf. With the back room
  fixture, a case can go into the back room (see [Fixtures](#fixtures)).
  Without it, the player opens the case first (see
  [12-acquiring-product.md](12-acquiring-product.md#cases)).
- A case in the back room counts as stock for a store break-in and for
  the store stock rider (see
  [24-theft-and-insurance.md](24-theft-and-insurance.md)).
- An unknown fake can go into the store. If it sells, it is a bad sale
  with no platform refund (see
  [14-counterfeit-risk.md](14-counterfeit-risk.md#consequences)).

## Prices

The store has two shelf prices, and a slab can have its own price.

| Price | Choices (share of market) | Default |
| --- | --- | --- |
| Singles and slabs | 95%, market, 110%, 120%, 130% | 110% |
| Sealed | 90%, market, 110%, 120%, 135%, 150% | Market |
| One slab | 90%, 95%, market, 110%, 120%, 130%, 150%, 200% | The singles price |

Sealed product sells near MSRP. Hot product goes above market. A slab
with no own price uses the singles price. The player sets the own price
of a slab from the menu on its row on the store screen, or from its
Status box. The clerk and the counter both use the price of each item.

A customer pays from 92% to 128% of market. A lower price sells more
items. A higher price makes more on each item.

An old save has one store-wide price. It becomes the singles price and
the sealed price, until the player sets a price.

## Online listings

Most shops sell the same stock in the case and online. An item in the
store can also have a listing on TCGplayer (raw singles) or eBay. The
item stays in the store while it is listed. The player lists it with
"List online too", from the menu on its row or from its Status box. The
sell sheet is the same as for any listing (see
[15-selling.md](15-selling.md)). Facebook Marketplace is not available.

- **List all online**: a button on the Shelves tab. It lists every
  single and slab on the shelves that has no online listing, in the
  kind filter, with each stack at its full count. When the list has
  both raw singles and slabs, the game asks: raw singles on TCGplayer
  and slabs on eBay Buy It Now, or everything on eBay. TCGplayer takes
  raw singles only.
- **Select**: "List online" lists the picked items that have no online
  listing. A picked item that is already listed stays as it is.

- **Sells online**: the listing rolls at End Day like a normal listing.
  If it sells, the item leaves the store.
- **Sells in the store**: the listing goes away with the item.
- **Both on one day**: when the online listing would sell on the same
  day as a store sale, there is a 2% chance of a double sale. The
  player cancels the online order, and reputation goes down by 2. In the
  other 98%, the player pulls the listing in time.
- **Listing ends with no sale**: the item stays in the store.
- **Take it back**: the item leaves the store and stays listed.
- **Close or eviction**: the online listings end.

### The store showcase

The store showcase is a store fixture ($1,000, from the business
account). It is a lit case for 6 store cards of $1,000 or more. The
table showcase (the showcase case upgrade) stays the case for personal
cards. A card is in one case at most.

- **Put a card in**: from the card's detail screen ("Store case"), the
  Showcase section, or the menu on a shelf row. A card on the shelf goes
  in where it is. A personal card moves to the store first, so it needs
  room in the cases. A card with an online listing, a PC card, or a
  master set card cannot go in.
- **The price**: each card has a showcase price (see
  [08-ui-direction.md](08-ui-direction.md#the-showcase)). It is the
  card's shelf price.
- **Buyers**: a store customer looks at a showcase card 2 times as
  often as at a shelf card of the same value. A buyer pays at most 20%
  over market. At the counter, regular buyers do not pick showcase
  cards. A showcase buyer comes instead: the table whale rule, by the
  store showcase value (3% plus 1.5% times the square root of the value
  in thousands, at most 12% of visitors).
- **More customers**: 5% times the square root of the store showcase
  value in thousands, at most 15%.
- **Stays in the case**: a showcase card is not in "List all online",
  and is not on the store website. The whole case can go to a card show
  (AJ, 2026-12-11): its cards sell only where the case is. See
  [63-store-ties.md](63-store-ties.md), part 4. When it leaves
  the store (Take back, To personal, or the store closes), it leaves the
  showcase too.
- **BY THE CASE**: when the store showcase holds a card, half of these
  counter events are a kid who stares at a showcase card. The case is
  locked, so the kid is honest. The player can:
  - **Tell them about it**: 5 minutes, loyalty +1, reputation +1, and a
    30% chance of a 5-star review.
  - **Give it to them**: the card leaves the store. Reputation goes up
    by 5, plus 1 for each $500 of market, at most 25. Loyalty +5, a
    5-star review, followers (8 times the square root of the market,
    with a social account), and a good story.
  - **Let them look**: nothing happens.

### The store website

The store website is an upgrade (see
[09-upgrades.md](09-upgrades.md#selling-online)). It needs the store,
and the business account pays $1,500 for it.

- **Auto-sync**: every single and slab on the shelves is for sale on
  the website at its shelf price. There is no listing step, and the
  website listing never ends. Sealed product is not on the website.
- **Other listings win**: an item on TCGplayer or eBay is not on the
  website. When that listing ends, the item is on the website again.
- **Fees**: card processing takes 2.9% + $0.30 on each sale. The item
  ships, so shipping and supplies apply.
- **Hosting**: $40 every 28 days, in the store overhead. With no store,
  there is no hosting bill and nothing on the website.
- **Buyers**: the eBay sale curve, times the website's share of eBay's
  buyers. The share starts at 50%. Each follower tier (with a social
  account) adds 7.5%, and each reputation tier adds 5%. It stops at
  100%.
- **Sells in the store, or both on one day**: the same rules as any
  online listing above, with the double sale chance.
- **A fake**: the card processor takes the money back from the player
  (a chargeback). It sides with the buyer on most scam returns: the
  player wins 25% of them.

## Customers

The number of customers on a day starts from the location's traffic.
These change it:

- **Weekday**: Monday to Thursday ×0.8, Friday ×1.1, Saturday ×1.5,
  Sunday ×1.2.
- **Reputation**: +6% for each tier.
- **Followers**: +8% for each follower tier, with a social media
  account.
- **Events**: see [Events](#events).
- **Stock**: empty shelves turn people away. The factor goes from
  ×0.4 with no stock to ×1.2 with 40 or more items.
- **Fixtures and the grand opening**: see below.
- **Consigned cards**: they count as stock for the stock factor.

A customer looks first at the better items, the same as a buyer at a
show. 35% of customers only look. A small-budget customer looks only
at items of $30 or less, and often buys 2 or 3 of the same loose
pack.

## Staff and hours

With no staff, the counter is the owner's job on each open day: see [39-store-shift.md](39-store-shift.md).

The store is open from 11 AM to 7 PM on the days that the player
picks. On an open day, two people can staff it:

- **The clerk**: $120 a day, paid only on open days. The clerk sells at
  the shelf price. The clerk does not haggle, trade, or buy from
  customers. The clerk sells a bit worse than the player: a customer
  buys 85% as often, and the clerk never sells a second item to the
  same customer.
- **The player**: "Work the counter" is a time-cost action, once a
  day. It uses the show table: buyers haggle, traders offer cards, and
  people bring collections to sell. A store gets more sellers than a
  show table. On a work day, the player can start only after the shift
  ends at 5 PM.

The clerk covers the open hours that the player does not work. With no
clerk, the store is open only while the player works the counter.

## Fixtures

A fixture is a one-time buy for the store. It stays with the building
when the store closes.

| Fixture | Cost | What it does |
| --- | --- | --- |
| Second display case | $500 | Room for 60 more cards and slabs |
| Sealed wall | $400 | Room for 60 more sealed items |
| Play tables | $700 | Two events: a Friday tournament and a weekend Pokemon League (see [Events](#events)). Someone must staff the store |
| Security cameras | $350 | Stops shoplifting, and cuts the chance of a night break-in by 60% |
| Lighted sign | $300 | ×1.15 customers every day |
| Point-of-sale system | $900 | The clerk sells as well as the player: customers buy as often as with the player, not 85% as often |
| Back room | $600 | A stockroom of 120 spaces for cases, back stock, and the player's own items (docs/64). Larger tiers: shelving 300, racking 600, annex 1,200. Each night, a product with 1 unit or fewer on the shelf is restocked: first from loose back-room units, then by opening a case of it. The store opens a case when the free shelf room is at least the smaller of the case size and a quarter of the sealed slots. The units that fit go on the shelf. The rest wait in the back room as loose stock. |
| Back room shelving | $400 | The back room holds 300 spaces, not 120. Needs the back room. See [64-store-back-room-and-upgrades.md](64-store-back-room-and-upgrades.md) for the racking, the annex, and 8 more store upgrades. |
| Acrylic sealed cases | $150 | A customer judges the price of a sealed item on the shelf as 5% lower: the buyer check uses the price × 0.95. The store still gets the full price. Cards are not affected. |
| Loose-pack display | $1,200 | Holds 150 loose packs off the sealed shelf. Many customers buy 1 to 5 packs from it, browsers too. See [38-loose-packs-and-straight-buys.md](38-loose-packs-and-straight-buys.md). |

## Events

Events bring people into the store. Both events need the play tables
and someone in the store: the clerk, or the player at the counter. The
event day must be an open day. The player turns each event on or off,
and picks the entry fee from a short list, in the Events box on the
store screen. The Friday tournament starts on. The league starts off.

| Event | When | Fee options | Players | Prize |
| --- | --- | --- | --- | --- |
| Friday tournament | Friday evening | $5, $10 (default), $15, $20 | 8 to 16 | Loose packs from the store's own stock |
| Pokemon League | Saturday or Sunday morning. The player picks the day | Free (default), $2, $5 | 6 to 14 | One promo card for each player, $0.75 each |

- **Fee**: a higher fee brings fewer players. Tournament attendance is
  150% less 5% for each dollar of the fee. League attendance is 100%
  less 6% for each dollar. Attendance never goes under 30%.
- **Reputation**: +10% players for each reputation tier at the
  tournament, +5% at the league.
- **The player hosts**: if the player works the counter that day, +15%
  players.
- **Tournament prizes**: the store owes 0.7 packs for each player. The
  game takes the cheapest loose packs in the store. If the store has
  fewer packs, the event runs with fewer prizes.
- **Prize standing**: a value from 0.5 to 1.5, from 1.0 at the start. It
  multiplies the tournament players. It goes up when the store gives
  more than 60% of the packs it owes. It goes down when it gives less.
  A full set of prizes adds 0.1. No prizes take off 0.15.
- **More customers**: each tournament player adds 0.5 customers that
  day. Each league player adds 0.8 customers. Most of them are
  small-budget customers.
- **Afterglow**: after an event, the players come back. For 3 days,
  the store gets 30% of the players as extra customers, less each
  day.
- **What they buy**: tournament players and afterglow customers buy
  singles more than packs. A pack is 0.4 times as likely to be picked.
  League kids are small-budget customers and look at cheap items,
  often packs.
- **Morning report**: a line for each event, for example "14 players
  came to the Friday tournament at Card Corner. You gave 10 packs as
  prizes."

## Counter walk-ins

At the counter, about 3 visitors in 10 come with a job for the player
(`Model/CounterEvents.swift`). Only the store counter has them.

| Walk-in | What happens | The choices |
|---|---|---|
| Gift shopper | A parent with a budget asks for a gift for a young kid, a teen player, or a collector. | Pick an item under the budget. A fit that uses most of the budget earns a 10% tip, a 5-star review, and loyalty. A poor fit can lose the sale. |
| Pack ripper | They buy a loose pack from the table and open it at the counter. | Sell the pack. About 1 pack in 4 gives a hit, and 1 in 20 a chase card. Then they offer to sell the hit to you. |
| Return | They bring back a card: damaged, the wrong version, buyer's remorse, or "my friend says it's fake". 3 in 10 are a trick: a worse copy or a fake. | Refund cash, refund in store credit, or "No returns". Refusing an honest return gives a bad review and costs loyalty. |
| Special order | A player asks for a card the store does not have, at 115% of market. | Take a 20% deposit. Find the card in 7 days. At the end of a day, the store sells it from Inventory or the shelves. A missed order refunds the deposit and gives a bad review. |
| Hold | They want an item of $40 or more, and pay 25% down. | Hold it for up to 14 days. It leaves the table and the shelf. 8 in 10 come back and pay the rest. If not, the store keeps the deposit. Taking the item back refunds the deposit. |
| Shoplifter | A teen hangs around the case. 6 in 10 steal. A glance is a tell, but honest kids glance too. | Watch them (10 minutes), offer help, call them out, or let it go. Calling out an honest kid gives a 1-star review. Letting a thief go loses an item of $60 or less. |
| Price check | Someone asks what their card is worth. | Tell the truth: reputation, and half the time they sell it at 75%. Lowball: buy it at 35%. It is a lie, and they can find out. |
| Trade-up | They offer a PSA slab for two or three of your items of about the same value. | Trade, ask them to add 10% cash (once), or pass. The slab can be a fake. |
| Trade-in | They bring 3 to 8 cards for credit toward one item. | Offer 60%, 70%, or 80% of market. They pay the rest in cash, or keep the extra as credit. Under their lowest rate, they ask once for more. |

**Sealed hoards**: about 1 collection seller in 3 at the store brings
sealed product only: a case of one product (up to 24 units), a pile of
8 to 24 Elite Trainer Boxes, or 4 to 14 booster boxes and bundles. Each
unit is one piece, so the player can cherry-pick. A unit can be resealed
or fake. Shows and eBay never get these lots.

The store screen lists open special orders and holds on the Today tab.

## Shoplifting

On a day when the clerk is alone, there is a chance that someone steals
from the store. Security cameras stop it. The chance is 5% at a
location with 20 customers, and it scales with the traffic of the
location: the mall has more theft than the strip mall.

What the thief takes:

- 70%: one to three loose packs from the rack.
- 20%: one cheap sealed item, $30 or less.
- 10%: one cheap card, $40 or less.

If the store has no item of the chosen kind, the thief takes another
kind.

## Staff theft, the stock count, and notice

Added on 2026-12-03 (docs/proposals/realism.md, feature 7; `Model/StoreStaff.swift`). A store from an older save with
its standard clerk (no staff list) gets none of this.

- **Stock theft.** A dishonest clerk can take one item from the shelf: a single, a slab, or a loose pack, up to $200 of
  market value. The chance is the cash-theft chance of the clerk, and it rolls once more each open day. The clerk never
  takes an item that is on hold, in the store showcase, or listed online.
- **The hidden day.** The item gets a `missingDay`. It still shows in the Inventory as "In your store". No sale, online
  listing, show load, shelf, hold, special order, or pull box uses it. A player who tries to take it back hears "We
  cannot find" it. The value totals keep it until the count.
- **Cameras.** Cameras catch a stock thief at once, the same as a cash thief. The player lets the clerk go, and the item
  stays on the shelf.
- **The stock count.** It takes 2 hours at the store, once every 7 days. It removes the missing items and shows the
  loss since the last count. The Wallet gets a "Stock shrink" entry with the value. No cash moves, because the player
  paid for the stock when they bought it. A store that closes loses the missing items the same way.
- **Notice.** A clerk who quits gives 14 days' notice with a 70% chance, and works until the last day. Otherwise the
  clerk stops coming at once. A clerk with notice does not roll a quit again. The standard clerk never quits.

## Buylist

A real shop makes its best margin when it buys collections for less
than market. The store has a buylist. The player sets two values on
the store screen:

- The cash offer: off, or 40%, 50%, or 60% of market.
- The daily cash budget: $100, $250, $500, or $1,000.

The buylist runs on each open day, in the hours that the clerk covers.
Walk-in sellers come in. Each seller brings one item: a single, a slab,
or sealed product. The item has a hidden floor of 40% to 75% of market.
The clerk buys when the offer meets the floor and the budget has room.
A higher offer brings more sellers and more sales to the store.

- The items go to Inventory in hand, not onto the shelves. The player
  decides what to stock.
- `paid` is the cash offer.
- The clerk does not check for fakes. The roll uses the stranger
  source, the same as a stranger at the counter. The player can still
  look by eye when they work the counter.
- The morning report says what the clerk bought and what it cost.
- When the daily budget is gone, the clerk turns sellers away. The
  report says so.

## Store credit

A seller can take store credit in place of cash. Credit is worth 130%
of the cash offer.

- At the counter, the player sees a "Pay in store credit" button next
  to "Buy" on each seller. No cash leaves the till. The item cost is
  still the cash offer.
- On clerk days, the player can set the clerk to offer credit. 60% of
  sellers whose floor the credit meets take it. The credit does not
  use cash, but it counts against the daily budget at the cash offer.
- The store owes the credit. The store screen shows the amount.
- On each open day, customers pay up to 25% of the day's sales with
  credit. No cash comes in for that part. A negative Sale line in the
  ledger shows it. This holds for the clerk's sales and for the sales
  at the counter.
- Credit that customers hold is lost when the store closes.
- **Expiry**: credit expires 56 days (8 weeks) after the store gives
  it. Each gift of credit has its own day. Customers use the oldest
  credit first. When credit expires, the store does not owe it any
  more. This is a small gain for the store. No cash moves.
- **The warning**: the morning report says so 7 days before credit
  expires.
- **The Credit box**: the store screen shows the credit that the store
  owes, the credit that expires in 7 days, the credit that has expired
  so far, and the day that the oldest credit expires.
- **Old saves**: credit from an old save gets the day of the first End
  Day after the update. It expires 56 days after that day.

### Store credit for a binder or a stash

At the counter, store credit also works on what people show:

- **A seller's stash**: a "Pay in store credit" switch on the stash
  panel. The seller judges the cash price and takes credit worth more
  (the credit bonus), the same as a single item.
- **A trader's binder**: when the player adds money to a trade, the
  player can add store credit instead. The credit is the cash part
  with the bonus.

## Sealed buylist

The store also has a buylist for sealed product only. It is separate
from the main buylist. The player sets two values in the Sealed
buylist box:

- The cash offer: off, or 60%, 70%, or 80% of market.
- The daily cash budget: $100, $250 (default), $500, or $1,000.

It runs on each open day, in the hours that the clerk covers. Walk-in
sellers each bring one sealed product with a market value of $15 or
more. The seller has a hidden floor of 55% to 85% of market. The clerk
buys when the offer meets the floor and the budget has room. A higher
offer brings more sellers.

- The items go to Inventory in hand, not onto the shelves.
- `paid` is the cash offer. The offer is cash only. No store credit.
- The clerk does not check for resealed or fake product. The roll uses
  the stranger source and the existing counterfeit system (see
  [14-counterfeit-risk.md](14-counterfeit-risk.md)). The player can look
  at the item in Inventory.
- The morning report says what the clerk bought and what it cost.

## Consignment in your cases

Customers bring cards to leave in the player's display case. The player
turns this on in the Consignment box, and picks the store cut: 15%, 20%
(default), or 25%.

- **Intake**: on each open day, in the clerk hours, up to 3 customers
  leave one card or slab each. The card has a market value of $8 or
  more. A lower cut brings more customers. A higher cut brings fewer.
- **Slots**: each consigned card uses one card slot in the cases. The
  clerk turns consigners away when the cases are full. The player
  cannot stock a card in a slot that a consigned card uses.
- **Sale**: customers see the consigned card with the player's own
  stock. It sells at the singles price. The store keeps its cut of the
  price, and the owner gets the rest. The ledger shows only the cut,
  as a Sale line. The "Last 7 days" box counts the cut as sales.
- **Unsold**: a card that does not sell in 28 days goes back to its
  owner. The morning report says so.
- **Not your stock**: a consigned card is not in Inventory. It does not
  count in the value of the player's stock. The player cannot list it,
  price it, or take it off the shelf. It sells only through the shelf,
  and not at the counter.
- **Shoplifting**: a thief can take a consigned card. The player pays
  the owner the payout: the singles price less the store cut. The
  ledger shows a negative Sale line.
- **Real cards**: consigned cards are never fake.
- **Closing**: when the store closes, consigned cards go back to their
  owners. The same happens at an eviction.
- **The game shops**: this does not change the rule that the two game
  shops do not consign for the player (see
  [Rival game shops](#rival-game-shops)).

## Bulk box

The player can move bulk groups from Inventory to the bulk box. The
store sells every card in the box at $0.10. Small-budget customers
look in the box. Half of them buy a handful of 5 to 20 cards. The
store screen shows the count of cards in the box. The player can take
the groups that are still in the box back to Inventory. When the store
closes, the box comes home with the other stock.

## Wholesale

When the build-out is done, the secondary wholesaler opens even below
reputation Respected (see
[12-acquiring-product.md](12-acquiring-product.md#distributor--wholesale-two-tiers)).
Case splits still need Respected. The secondary wholesaler sells at 72% of
the retail MSRP, with a $250 minimum, 1 case of each product, and 2
cases a week.

A store can also apply for a hobby distributor account. The application
needs the lease, the finished build-out, and the seller's permit. The
decision comes 14 days later. A store account buys sealed product at 58%
of the retail MSRP. The distributor allocates hot product to the account:

- Each week, the account can buy a limited number of cases of each
  product. A hot product has 1 case. Any other product has 1 case, plus 1
  case for each $6,000 that the player spent with the distributor over
  the whole run, up to 5, plus 1 more case.
- A product is hot when its market price is 1.2 times its MSRP or
  more. A request for a hot case fills only in part. The fill chance
  depends on the flipper pressure and on the rep.
- Elite gets one hot case a week that skips the fill roll.
- A store account has no minimum order. The allocation replaces it.
- The account has a rep, a supplier contact. The rep rises with spend and
  store events. The player can push the rep for more allocation.
- **The back-door rule.** The distributor wants hot product to reach
  customers, not resellers. The rep checks each week. A store that sends
  hot product to resellers gets warnings, then a 4-week freeze on hot
  product, then a 12-week closure.
- The wholesale screen shows the allocation for each product, the
  cases left this week, the total spent, and the rep. The store screen
  shows the shelf share: the share of hot units that reached customers.

The order history is in the save data. It counts from the first order,
also before the store. A save from before the application keeps its
account for a store that is already open. Orders arrive as sealed
cases.

## Accessories

The store sells accessories with a margin: deck sleeves, binders, deck
boxes, and playmats. The player stocks them from the distributor, on the
Supplies screen. A store account pays 55% of the shelf price. The shelf
prices are $9, $24, $12, and $25.

Each open day, the clerk or the player at the counter sells a few
accessories. The sales are small and steady. They do not use the card
shelf. See [23-supplies.md](23-supplies.md#the-accessory-shelf-of-the-store).

## A bigger space

The player can move the store into a bigger unit, one step at a time.
The store must be past its build-out. The bigger unit stays with the store,
not with the lease. When the player moves the store, the bigger unit
moves with it (`moveStore` keeps `growth.space`). The player does not need
a new lease.

| Step | Cost | Room | Rent | Insurance and utilities |
| --- | --- | --- | --- | --- |
| Bigger unit | $2,500 | +40 cards, +40 sealed | +25% of the lease rent | +25% |
| Large unit | $4,500 | +40 more of each | +50% of the lease rent | +50% |

- The room is there at once. The new rent starts at the next rent day.
- The Space box shows the rent before and after the step.
- The buyout of a lease uses the rent with the space.
- A store cannot go back to a smaller unit. A move keeps the bigger unit,
  and the rent follows the space (AJ approved this). When the store closes,
  the space goes away. A new lease for a new store starts with the standard
  unit.
- **A second store**: not built. The code has one store, held in
  `GameData.cardStore`. A second store needs its own clerk, lease,
  stock, and events. The hub, the End Day hooks, and the shelf code
  all read the one store. This is still an open topic.

## The business account

The store has its own bank account, apart from the player's own cash
(`Model/BusinessAccount.swift`). It opens with the lease and closes
with the store. Before the lease, nothing changes.

- **At the lease**: the player pays the cost to sign (the first rent,
  the deposit, and the build-out) into the account from their own
  cash. The player also picks the money to run on: $0, $1,000,
  $2,500, or $5,000. An investor's money goes into the account.
- **The business account** takes the store's sales, the counter, the
  clerk buylist, the sealed buylist, consignment cuts, events, and the
  accessories. It pays rent, overhead, wages, marketing, fixtures,
  floor changes, the space, the opening tasks, the investor, the hobby
  distributor (orders and net-30 bills), and the sales tax that the
  store collected.
- **The player's own cash** takes everything else: shows, eBay,
  TCGplayer, rips, the job, home rent, loans, and insurance. An online
  listing of a store item is a sale of the player's own.
- **Transfers**: "Move in" puts the player's cash into the business.
  "Pay yourself" is an owner's draw. A transfer is not income and not
  a cost, so the taxes and the Wallet totals leave it out.
- **Bills fail**: a bill that the business account cannot pay fails.
  The player's own cash and line of credit never cover it. With no
  money for the wages, the staff stays home that day. With no money
  for the rent, the landlord locks the store.
- **The close**: the buyout comes out of the account, or the deposit
  comes back into it. Then the money left goes to the player.
- **An older save**: a store from before the account gets it at load.
  The game moves the next rent, the overhead, and 14 days of wages
  from the player's cash, or all of the cash when that is less.

## Store rent and eviction

- Store rent and overhead are due every 28 days after the lease day.
  The game warns the player 3 days before.
- The business account pays them. If it cannot pay the store rent and
  the overhead, the landlord locks the store.
- **Eviction**: the landlord keeps the deposit, and reputation goes
  down by 15. The stock comes home the next day. The run does not end.

## Closing the store

The player can close the store at any time. Before the term ends, the
player pays the buyout and the landlord keeps the deposit. In the
notice window at the end of the term, there is no buyout and the
landlord gives back the deposit (see
[The lease term](#the-lease-term)). The stock comes home the next day.
The fixtures stay with the building. Consignment at the game shops
opens again. The player can sign a new lease later.

## The store screen

Five tabs sit above the boxes, under the store name and the banners.
A morning decision shows above the tabs.

- **Today**: the opening tasks, work the counter, the business
  account, the last 7 days, and the link to the Business screen.
- **Shelves**: the stock, the back room, the prices, and the bulk box.
  "Select" picks shelf items. The picked items can come back home, go
  online, go on clearance, or take a slab price. A kind filter shows
  all stock, singles, slabs, or sealed.
- **Buying**: the buylist and store credit, the credit that expires,
  the sealed buylist, and consignment.
- **Staff**: the staff, the open days, and the events.
- **Setup**: the fixtures, the space, and the lease.

In Inventory select mode, the "Store" tile puts the picked items on
the shelves, up to the room.

The calendar shows the grand opening, each open day, each event, and
each store rent.

## Open topics

- Balancing. The clerk wage against the sales on a quiet weekday.
- A second store. It needs its own clerk, and the code has one store (see [A bigger space](#a-bigger-space)).
