# Selling

**Status: built.** TCGplayer, eBay, eBay auctions, eBay Best Offer, lots, Facebook Marketplace with meetups and no-shows, Whatnot on a stream, social posts, the game shop buylist, bulk for credit, consignment, local meets, shipping, insurance, bad sales, and buyer problems. The numbers are in [19-prototype-values.md](19-prototype-values.md).

How the player turns inventory into cash. This is the sell side of the
loop, opposite of [12-acquiring-product.md](12-acquiring-product.md).

## Scope

- **In scope**: the selling channels below, shipping, and bad sales.
- **Card shows**: see [20-card-shows.md](20-card-shows.md).
- **Your own store**: see [22-own-store.md](22-own-store.md).

## Channels at a glance

Each channel has a different tradeoff. No channel is the best for
every card.

| Channel | Best for | How the price is set | Speed | Cost | Day budget |
| --- | --- | --- | --- | --- | --- |
| TCGPlayer | Raw singles | A price ladder: the lowest listing sells first | Fast at the lowest price, almost never above it | Platform fees, shipping | Free action |
| eBay | Graded slabs, sealed, high-value singles | Auction, or a fixed Buy It Now price | Medium | The highest fees, shipping | Free action |
| Facebook Marketplace | Sealed, lots, local buyers | An asking price; buyers make low offers | Varies | No fees | The meetup costs time |
| Whatnot | Slabs, sealed, big hits | Live auction bids | Sells during the stream | Platform fees, shipping | Time-cost (live stream) |
| Social media | Anything your followers want | A fixed price that you set | Depends on followers | No fees, shipping | Free action |
| Local game shop | Fast cash, bulk, or a consigned single | The shop's offer, or a consignment price | Instant (buylist) or slow (consignment) | A low price, or the shop's cut | A stop on a store run |
| Local meets | Raw singles, trades | Face-to-face haggling | During the meet | No fees | Time-cost |
| Auction houses | Slabs of $1,000 or more | A catalog auction; the buyer's premium comes out of the bids | Weeks: the next catalog, then a payout 14 days later | A seller fee, insured shipping | Free action |

Specific fee values are not in this doc. Platform fees change, so the
game pulls current values when it needs them. Grading fees follow the
same rule (see [10-grading.md](10-grading.md#data-source)).

## The demand limit

**Status: built** (`Model/Demand.swift`). Each sale uses up some of the buyers.
Recent sales on a channel lower the sale chance on that channel, and the channel
recovers in days. Recent sales of one item lower its sale chance and its price,
and the item recovers in weeks. More followers give each channel more room. Buyer
problems also apply to Best Offer sales and to a shipped lot.

## Listing time

A listing stays up for **4 weeks** (28 game days). The game has weeks
but no months (see [16-time-and-day.md](16-time-and-day.md#rent)).
This rule covers TCGPlayer, eBay Buy It Now, Facebook Marketplace,
social media for-sale posts, and consignment at a game shop. An eBay
auction has its own end time (see [eBay](#ebay)).

- If the card sells, the sale happens on a random day inside the 4
  weeks. The channel's own rules set the chance of a sale.
- If the card does not sell, the listing ends after 4 weeks. The
  Listed or Consigned tag goes away, and the player can sell the card
  again. The Activity log gets an entry.
- The player can remove a listing before it ends (see
  [08-ui-direction.md](08-ui-direction.md#3-inventory--decisions-recorded-lo-fi-mockup-reviewed)).

## TCGPlayer

The main channel for raw singles.

Every raw listing has a condition (see
[10-grading.md](10-grading.md#condition-grades)). The player picks it
on the sell sheet, and the price follows it. This holds on eBay and
Facebook Marketplace too.

TCGPlayer is a fight for the lowest price. For each card, many sellers
list copies, and the buyer takes the lowest listing. A listing above
the lowest price almost never sells. The result is a real selling
price that is often well below the card's market value.

The game models this as a listing ladder for each card:

- Competing sellers fill the ladder with listings.
- The lowest listing has the highest chance of a sale.
- The chance of a sale falls steeply with each step above the lowest
  listing.

The player's choice is simple and hard: undercut the ladder and sell
fast for less, or list higher and wait, possibly forever.

**Prices on the sell sheet.** AJ asked for this on 2026-11-22.

- The slider sets a share of the lowest listing (TCGplayer) or of the
  market (eBay, Facebook Marketplace) for every item.
- Each item has its own price field. A typed price wins over the slider
  for that item. The line under the field shows the price as a share of
  the reference. Reset gives the item back to the slider.
- A change of channel clears the typed prices.
- "List N on TCGplayer" in Raw select mode opens the sell sheet on
  TCGplayer. The default is 100% of the lowest listing, as before.

## eBay

The strongest channel for graded slabs. It also sells sealed product
and high-value singles, and it reaches international buyers.

- **Auction**: the bids set the price. An auction can end high, or it
  can end well below value. This is real variance. The player picks a
  length of 1, 3, 5, 7, or 10 days, as on real eBay. The auction ends
  on its last day. The highest bid wins, or the auction ends with no
  bid. It does not follow the 4-week [Listing time](#listing-time).
- **Buy It Now**: a fixed price that the player sets. It is slower,
  but the price is known.
- eBay takes the highest fees of all the online channels.

### Best Offer

On a Buy It Now listing, the player can turn on **Accept offers** in the
sell sheet. Best Offer makes a sale more likely at a lower price.

- **Offers**: at End Day, each listing with Best Offer on can get an
  offer from a buyer. The chance is highest at market price. It falls
  fast when the price is above market. The offer is below the price.
- **The player answers**: the hub shows each offer in the box "Offers
  on eBay". The player accepts, declines, or counters. An offer waits
  **2 days**, then it runs out.
- **Counter**: the player picks a price above the offer and at or under
  the listing price. Each offer gets one counter. The buyer has a hidden
  most. At End Day, he says yes when the counter is at or under it, and
  no above it. After a no, the listing stays up.
- **Auto rules**: the player can set an **auto-accept** share of the
  price. An offer at or above it sells at once. The player can also set
  an **auto-decline** share. An offer below it goes away, and the
  End Day report counts it.
- **Same rules as a sale**: an offer sale uses the listing time (4
  weeks), the eBay fees, shipping, insurance, the chance of a lost
  package, and the bad-sale rules for a fake. An offer sale gives a
  normal receipt and ledger entry.
- The normal Buy It Now sale chance stays on. A card can still sell at
  the full price on a day with no offer.
- If the card sells another way, or the player removes the listing,
  the offers on it go away.

## Lots

The player selects two or more items in one Inventory tab, taps **Lot**,
and lists them as **one lot at one price**. A lot goes on eBay or on
Facebook Marketplace.

- A lot is one listing, one shipment, and one ledger entry. It has one
  receipt. The fees apply to the whole price, and the shipping cost is
  for one package.
- The items **leave Inventory together** and stay in the lot. The
  portfolio header still counts them. The hub shows the box "Lots on
  sale" with a button to take a lot down. A lot that ends with no sale
  after 4 weeks returns its items to Inventory.
- A lot buyer pays about **85%** of the sum of market values. This is a
  discount. The player sets the price from 50% to 110% of the sum.
- A lot sells **much faster** than the same items one by one when the
  items have a low or mid value. The daily chance falls as the average
  item value rises. A lot of expensive items sells at about the speed
  of one eBay listing.
- A lot on Facebook Marketplace is a cash sale at End Day. It has no
  fees and no shipping. It has no meetup in this version.
- A fake in a lot works as in any sale. The lot sells, and the fake can
  come back later (see [14-counterfeit-risk.md](14-counterfeit-risk.md#consequences)).
- Items with a status (listed, at a grader, in the store), PC items, and
  master set cards cannot join a lot.

### Lot limits

A large lot sells more slowly, because it needs a buyer with more money. On
Facebook, the buyer pays less, haggles, and does not always come.

## Facebook Marketplace

Local buyers, cash in hand, and no fees.

- Buyers offer low prices.
- Some buyers do not come to the meetup.
- The meetup costs time, the same as a Facebook Marketplace pickup on
  the buy side (see
  [12-acquiring-product.md](12-acquiring-product.md#online--five-storefronts-five-tradeoffs)).
  Sometimes the buyer sets the meetup for a later day.
- There is no shipping.

## Whatnot

Live auctions during a live stream. A Whatnot sale is part of the live
stream time-cost action in
[06-social-media.md](06-social-media.md#live-streams-time-cost-action).

- Whatnot opens at **follower tier 1 (1,000 followers)** (see
  [04-reputation-and-followers-unlocks.md](04-reputation-and-followers-unlocks.md#follower-tiers)).
- The player puts cards up for auction on the stream, and viewers bid.
- The player can also offer a card at a Buy Now price. A viewer can
  buy it at once.
- Auctions and Buy Now sales use only the cards that the player picked
  in the stream setup (see
  [06-social-media.md](06-social-media.md#live-streams-time-cost-action)).
- More followers bring more viewers, more bidders, and higher prices.
- A small audience means low bids. An auction can end below value.
- Whatnot takes platform fees. There are two fee models:
  - **A normal Whatnot sale:** 10.9% plus $0.30. The player pays the
    shipping.
  - **Rip & Ship** (see [06-social-media.md](06-social-media.md#rip--ship)):
    8% commission, which steps down to 6.5% with the Rip & Ship sales of
    the last 28 days. The player also pays 2.9% of the sale plus the buyer's
    shipping, $0.30, and $0.50 for supplies. The buyer pays the label.
- A product or a unit with the "case fresh" tag sells 5% more often (see
  [12-acquiring-product.md](12-acquiring-product.md#cases)).

## Social media

The player posts a card for sale to their followers, at a fixed price.
This channel needs a social media account (see
[06-social-media.md](06-social-media.md#social-media-is-optional)).

- Posting is a free action, the same as a quick post (see
  [06-social-media.md](06-social-media.md#quick-posts-free-action)).
- The chance of a sale depends on followers and reach. With a small
  audience, nothing sells.
- There are no platform fees, but the player pays for shipping.
- Until the card sells, the card has a "Listed · Social" tag in
  Inventory. After the sale, the post's row on the social media hub
  shows "Sold $X", and the sale is an entry in the Wallet ledger (see
  [08-ui-direction.md](08-ui-direction.md#4-social-media-hub--decisions-recorded-lo-fi-mockup-reviewed)).
  If the post ends after 4 weeks with no sale, the row shows "No sale"
  (see [Listing time](#listing-time)).

## The local game shop

The local game shop buys cards in three ways. A visit to the shop is a
stop on a store run (see
[12-acquiring-product.md](12-acquiring-product.md#local-stores-store-run-time-cost)).

- **Buylist**: the shop buys singles for instant cash, at a price well
  below market. This is the player's last-resort way to get cash. It
  prevents a stuck game, where the player has no cash and only unsold
  listings.
- **Bulk**: the shop buys bulk commons and uncommons for store credit
  only, never for cash. Opened packs always produce bulk, and this
  gives it a use.
- **Consignment**: the shop sells the player's card from its display
  case. The price is better than the buylist, but the player waits for
  a buyer, and the shop keeps a cut. Consignment opens at **Regular**
  standing with the shop.

Standing with the shop also changes the prices. A higher standing
gives a better buylist price and a smaller consignment cut. Standing
is per shop. The standing levels, their prices, and how standing
changes are in
[12-acquiring-product.md](12-acquiring-product.md#standing-levels).

### Store credit

Store credit is a balance with one shop. The player can spend it only
at that shop: on sealed product, holds, and singles from the display
case. Store credit is not cash, and it is not a fifth currency (see
[03-currencies.md](03-currencies.md)).

The Wallet screen does not show store credit. The player sees the
balance on that shop's own screen.

## Your own store

An item in the player's own store can also have a TCGplayer or eBay
listing. The item stays in the store. The listing rolls at End Day like
any other listing. A sale in the store ends the listing. The rules are in
[22-own-store.md](22-own-store.md#online-listings).

## Local meets

One-to-one sales and trades with other traders. This is the Flipper's
main channel (see [02-playstyles.md](02-playstyles.md#the-flipper-meets-and-shows)).

- The price comes from face-to-face haggling.
- A meet is a time-cost action (see
  [01-premise-and-loop.md](01-premise-and-loop.md)).
- The weekly meets and their times are in
  [17-calendar-and-events.md](17-calendar-and-events.md#recurring-entries).
- Reputation gates the better meets: invite-only trading circles open
  at reputation tier 1 (see
  [04-reputation-and-followers-unlocks.md](04-reputation-and-followers-unlocks.md#reputation-tiers)).
- Each meet has its own crowd: the park swap draws families with small
  budgets, league night draws players, trade night draws traders, and
  the trading circle draws serious collectors (see
  [29-packing-and-crowds.md](29-packing-and-crowds.md#crowds)).
- The player can also browse a meet with no spot: buy and trade only
  (see [17-calendar-and-events.md](17-calendar-and-events.md#browse-a-meet)).
- The meet encounter itself, and trading, get their own design later.

## Auction houses

**Status: built** (`Model/AuctionHouse.swift`, `Inventory/AuctionViews.swift`).

Goldin, Heritage, and Fanatics Collect sell high-end slabs to big
buyers. A slab sells for more than on eBay on average, but the player
waits weeks for the money, and the slab cannot come back before its
auction.

- **What a house takes**: a slab, or a sealed item, with a market of $1,000 or more. Sealed product uses the sealed
  season factor. The house checks the seals when the item arrives: a resealed item comes back as a known fake, the
  player loses 15 reputation, and the house refuses the player for 180 days, the same as a fake slab. The "Auction"
  button is on the sealed item's detail screen too. It must
  have no status, it must not be in the PC or a master set, and it must
  not be a known fake. The
  button "Consign to an auction house" is on the slab's detail screen.
- **The receipt**: a house sale shows "paid on day N". The cash comes on that day, and the receipt does not count it as cash in hand.
- **Reputation gate**: Fanatics Collect takes Known sellers (tier 1).
  Goldin and Heritage take Trusted sellers (tier 2).
- **The houses**:

  | House | Seller fee | Buyer's premium | Bidders | Catalog day in each 28 days |
  |---|---|---|---|---|
  | Goldin | 10% | 15% | Strong | 7th |
  | Heritage | 15% | 20% | The strongest | 14th |
  | Fanatics Collect | 12% | 15% | Fewer big bidders | 21st |

- **Seller fee discounts**: −2% for each reputation tier above the house's
  tier, −3% for a slab of $10,000 or more, and −5% for a slab of $50,000 or
  more. The fee never goes below 0%. The fee is fixed on the consign day.
- **Timeline**: the player pays $30 for insured shipping. The player must
  have the $30. The house checks the slab 5 days later. The auction is on the house's first catalog day that
  is at least 14 days after the consign day. The house pays 14 days after the
  auction.
- **The hammer**: the top bidder pays up to a total of the market × the
  house's bidder strength (Goldin 1.22, Heritage 1.27, Fanatics Collect 1.15),
  ±30% (the mean of two rolls), × the season factor for singles. The bidder
  pays the buyer's premium on top of the hammer, so the hammer is that total ÷
  (1 + the premium), rounded to $5.
- **Reserve**: none, or 80%, 90%, or 100% of the market. When the hammer is
  under the reserve, the slab comes back in 5 days, and the player pays 3% of
  the reserve.
- **A fake slab**: the house's check finds every fake. The house sends the
  slab back, the player learns that it is a fake, the player loses 15
  reputation, and the house refuses the player for 180 days.
- **A sale**: the sale receipt shows the hammer and the net. A clean sale
  gives reputation like an online sale. The sale uses up some buyers of that
  card, but it does not touch the demand of the player's own channels. Theft
  and damage at home do not touch a slab at a house.
- **Money on the way**: a payout that is not paid yet counts in net worth. The
  shipping and the reserve fee are business costs for income tax.
- **The sheet's estimate** uses today's season, so a reserve near the market
  is a real risk in the summer slump.
- **Where the player sees it**: the slab's status box (the house, the
  auction day, the estimate, the fee, and the reserve), the "At auction"
  filter in Inventory, and the Calendar (each auction and each payout).
- **The Auctions screen** on the hub lists every consigned slab, every
  eBay auction with its live bid, and the lots to buy. See
  [36-auctions.md](36-auctions.md).

Confidence: the fees come from a second-hand fee calculator, not from each
house's own terms. The bidder strengths are design values.

## Shipping

Every sale on TCGPlayer, eBay, Whatnot, and social media ships to the
buyer. Shipping has three parts, and the game models all of them:

- **Cost**: the player pays for shipping on every sale.
- **Delivery time**: the buyer receives the item some game days after
  the sale (see [16-time-and-day.md](16-time-and-day.md#game-days)).
- **Chance of loss**: a package can get lost in transit.

The exact cost, delivery time, and loss chance are balancing values.
The risk has the same shape as the declared-value risk on a grading
submission (see [10-grading.md](10-grading.md#data-source)).

### Shipping insurance and lost packages

The player can buy **shipping insurance** for a sale.

- **Insured package lost**: the insurance pays the player back the
  card's value.
- **Uninsured package lost**: the card is gone, and the buyer gets
  their money back. A lost package is not a bad sale, and it does not
  cause a scam accusation.

A lost package does not show on the day of the sale. It shows some days
later, at End Day, with a line in Activity.

## Buyer problems

A shipped sale on TCGplayer, eBay, Whatnot, or social media can bring a
problem some days after the sale. The problem arrives at End Day, with a
line in Activity. The game rolls at most one problem for each sale. A
fake has its own roll (see [14-counterfeit-risk.md](14-counterfeit-risk.md)),
so it gets none of these. Facebook Marketplace hands over in person, so it
gets none.

- **Item not received (INR)**: the buyer says the package did not arrive,
  but it did. A tracked package (from $20) or an insured package wins the
  claim, and the sale stands. A plain envelope loses. The player refunds the
  buyer, and the seller rating drops a little.
- **Not as described (INAD)**: the buyer returns the item. The player
  refunds the price. On eBay the player also pays the return shipping. The
  fees do not come back. The item goes back to Inventory. The base chance is
  small. It is much higher when the sale has the `overstatedCondition` flag
  (the listing gave a better condition than the true one). In that case the
  seller rating also drops a little.
- **Scam return**: the buyer makes a false INAD claim and returns a
  different, worse card from the same set. The platform decides, and the
  rules differ:
  - eBay favors the buyer. The player wins 30% of the time.
  - TCGplayer protects the seller better. The player wins 60% of the time
    for a tracked or insured order, and 20% for a plain one.
  - Whatnot: the player wins 30% of the time.
  - Social media has no platform, so the player never wins.

  When the player wins, the sale stands. When the player loses, the player
  refunds the buyer and gets the worse card, and the seller rating drops a
  little.

The seller rating is the player's reputation. The values are in
[19-prototype-values.md](19-prototype-values.md). The code is in
`Model/SaleProblems.swift`.

## The sale receipt

After every sale, a receipt screen shows. It lists each item that sold:
the price, what the player got after fees and shipping, what the player
paid, and the profit. At the bottom, it shows the total profit.

- A pulled card has no cost of its own. The receipt says "pulled from a
  pack" and counts the cost as $0.
- A sale at End Day (a listing or a consignment) shows its receipt after
  the player closes the End Day report.
- Sales on a live stream show one receipt after the stream ends.
- A trade is not a sale, so it shows no receipt. This holds for a trade with a vendor too (docs/20-card-shows.md, Trading with vendors).
- A lost package with no insurance changes the receipt to a loss.
- The receipt looks like paper, with a torn bottom edge. Each row prints
  in with a tick. On a gain, coins and bills fly up out of the profit. A
  sale with a profit of $100 or more, or at least its cost again, gets a
  PROFIT or BIG WIN stamp with a heavy haptic.

## Bad sales and scam accusations

**A fake sold without knowing.** The result depends on the channel:

- **TCGPlayer and eBay**: the platform refunds the buyer. The player
  loses the sale.
- **Facebook Marketplace, Whatnot, social media, local meets, and the
  local game shop**: no platform refund protects the sale. The buyer
  deals with the player directly. At the local game shop, a fake also
  costs standing with that shop.

**Any bad sale can go public.** On every channel, a bad sale can
become a public scam accusation (see
[06-social-media.md](06-social-media.md#consequences) and
[14-counterfeit-risk.md](14-counterfeit-risk.md#consequences)). A
platform refund does not prevent this. A bad sale includes a fake, a
late shipment, and a card in worse condition than the listing said.
A player with no social media account still gets the accusation. It
costs reputation, and it costs followers only if the player has an
account.

The chance that a bad sale goes public is a set number that rises with
the player's **notoriety**. A player whom few people know can make a
mistake quietly. A well-known player cannot.

## Open topics

- A Facebook lot meetup. A lot on Facebook sells at End Day with no meetup.
- Mixed lots. A lot holds items from one Inventory tab only.
- How notoriety is measured.
- The meet encounter and trading. A separate design.
- Card shows. A separate design.
