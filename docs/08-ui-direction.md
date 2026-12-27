# UI Direction

## Status

Two screens designed and approved: the home hub, and its Wallet / cash
ledger destination (see below). The buy screen has a reviewed lo-fi
mockup. Inventory has a reviewed lo-fi mockup. The social media hub has
a reviewed lo-fi mockup. The live stream has a reviewed lo-fi mockup.
Mockups live
outside this repo for now, in
Claude Design canvases — this doc records the decisions so they survive
independent of any single mockup file.

## Aesthetic

Modern fintech/dashboard direction, chosen over a retro trading-card look and
a playful mobile-game look. Dark background, monospace numerals, sharp
rectangular cards, cyan/green accent lines. Treats the game like a real
portfolio app — numbers up front, minimal chrome.

## The home hub is the density ceiling

The home hub is the single most information-dense screen in the game, by
design. Every other screen should read as calmer than it by comparison — if
another screen feels as dense as the hub, that is a signal to simplify it.

## The home hub is an info + launch screen, not read-only

Nearly every element on the hub is a tap target into a deeper screen, not
just a display of a number. The hub's job is to summarize the whole game
state and be the fastest way to get anywhere in the app.

### The hub layout (AJ, 2026-11-29)

From the top:

1. **The date and the clock.** The day and week count is in Settings
   (Your game), not on the hub. Under the date, the **Yesterday** line
   gives the money from sales between the last two End Days and the
   change in net worth. A tap opens the last morning report again. The
   save keeps the report, so it opens after a relaunch too.
2. **Alerts.** Everything the player must do today, or a consequence
   follows at End Day: the store shift, staff wages the business account
   cannot pay, the business license and the fire inspection before the
   opening, staff with low morale, a store decision, a daily series
   episode, a vlog, a scheduled stream, a callout, Rip & Ship orders,
   new messages and messages that end today, opportunities, special
   orders, cards a vendor holds, sponsor posts, grading reveals, bids
   that are outbid on auctions that end today, a vending machine that
   sits empty or jammed at a host, supplies short for a booked show
   table or for the listings that ship, a second distributor warning,
   a home over its space limit (the clutter fee), rent, taxes, debt, bills that are due, and a Pokemon
   Center drop. Each alert opens its
   screen. With nothing to do, the box says so.
3. **The tiles.** Cash, PC (the items set aside, with the whole
   inventory under it), Followers, and Reputation. With a
   store, two more make three in a row: **Business** (the business
   account and the store's stock at market, less what the business
   owes) and **Net worth**.
4. **The quick tiles.** One row that scrolls: Messages, Store, Buy,
   Bills, Auctions, and Activity. Ship queue shows when the player has
   Rip & Ship orders, and Vending shows after the first machine. A
   screen that another link on the hub opens has no tile: the
   PC tile opens Inventory, and the week strip opens the
   calendar. Market and Goals get a tile only when the Progress box has
   no row for them. Bills opens a popup with the bills
   list. The popup closes with Done or a swipe. Settings keeps only
   the vending machines link, for the first machine.
   Under the tiles, the **week strip** shows the next 7 days, with one
   icon for each kind of entry. The job and the store's open hours
   repeat every week, so they do not show. A tap opens the calendar.
5. **Today.** One section for today. At the top, the next stop of the
   day plan, with its leave and arrival times (see
   [proposals/travel.md](proposals/travel.md), section 5). A "Plan"
   quick tile opens the day plan. Then the things the player can
   do with time: the job, a visit that waits (for example a store run in
   progress), a card show, the counter, meets, garage and estate sales, restocks to camp, card
   machines, vendor stock days from a restock alert (a tap opens the
   store run), and drawing wins. Then what happens at tonight's End
   Day: a plug delivery, a chain whose staff are close to a ban, a
   store or Whatnot ban that ends, and a rival who can answer the
   player's reply to a callout. Then the rest of today's calendar, for example store
   events, payday, rent, auctions, and the opening tasks (the license,
   the inspection, and the soft opening). With none of these, one line
   says so and names the next sale. A tap on one
   of those opens the calendar, and a link at the end opens the whole
   calendar. Messages, Go Live, and a plain store run are not here:
   messages has a tile, Go Live is on the Social screen, and a store
   run starts from Buy, Local.
   The box holds only what is left to do (`Model/TodayList.swift`).
   A row leaves when its event is done or its time has passed: the
   work row leaves at 5 PM, and then a Job tile opens the job screen.
   The counter stays while the owner's shift waits. Activity gets a
   "Missed:" line for an event that passed. **New today** drops an
   answered scene and a made call, and does not show when it is empty.
6. **In progress.** Chips for the items that are not in hand and not
   sold: listed, at grading, on the way, consigned, and in vending,
   each with a count and the market value. A chip opens Inventory with
   the filter for its items, or the vending machines.
7. **Progress.** The goal closest to done, with a bar, and the card in
   the player's stock that moved the most in money over 4 weeks. A tap
   opens Goals or Market.
8. The Facebook offers, the best offers, and the eBay lots, when there
   are any.

Market, Goals, Vending machines, and Activity open from Settings.

## Destination screens

### 1. Finances (formerly Wallet / cash ledger)

The Cash tap target's destination. Answers one question: where did my
money go, and where did it come from. It is also the place for the
finance actions (AJ, 2026-11-27): with a store, the transfers between
the two accounts (Move in, Pay yourself) and a link to the store
numbers; for everyone, a **Bills** list of every payment to come (rent,
store rent and overhead, wages, taxes, PSA bills, distributor bills,
loan payments, the insurance premium) with the account that pays each.
A bill that waits for the player (a tax, a held PSA order, a
distributor bill) has a Pay button, and a "Pay from" switch picks the
account. These sit right under the balance, above the in/out summary.

**Finances (AJ, 2026-11-27: "everything should be visible there").** The
screen is named Finances. Top to bottom: the balances; the transfers and
the store numbers link; Bills; **Net worth**, with what the player owns
(cash, the business account, inventory, the collection, money owed to
them, store credit at game shops, pawned items) and owes (debt, taxes,
unpaid PSA orders, distributor bills, store credit that customers hold)
and the credit score; **Coming in** (auction payouts, refunds, vending
cash, game-shop credit, items listed, on consignment, or at an auction
house); the in/out summary with where the money came from and where it
went; taxes; debt and credit with the Loans link; insurance;
**Payments** (the payment policy, moved from Settings, and the payment
fees); and the ledger.

**Layout, top to bottom:**

1. Current cash balance, large, monospace — the same number shown on
   the home hub. There is no separate wallet-side balance calculation;
   the balance is the running sum of the ledger below, one source of
   truth.
2. **A rolling in/out summary** ("This week": money in, money out, net),
   so a player never has to reconstruct their own cash flow by
   scrolling and adding up the ledger by hand. Directly under it, a
   **"Where it went" breakdown** of money out by category (sealed
   product, upgrades, grading fees, authentication), each as a labeled
   bar sized by its share of total spend. This is what answers "why am
   I losing money" without the player having to work it out — a net
   loss reads very differently next to a breakdown that says it is
   mostly one-time buys (a box, an upgrade) versus one that shows
   steady bleed across categories that recur every week.
3. A ledger, most-recent-first, of every cash-affecting event: signed
   amount, a one-line category label, and the day-tick it happened on.
   Each entry is a tap target into its own detail screen (a sale, a
   grading submission, a sponsor deal), same tap-through philosophy as
   the hub itself.

**Ledger categories:**

- Cash in: a sale (singles or sealed, any channel), a sponsorship
  payout, live-stream tips, a consignment sale, a paycheck from the
  day job (see [16-time-and-day.md](16-time-and-day.md#the-day-job)).
- Cash out: a sealed-product purchase, a grading fee, an authentication
  fee (see [14-counterfeit-risk.md](14-counterfeit-risk.md)), an
  upgrade purchase (see [09-upgrades.md](09-upgrades.md)), rent (see
  [16-time-and-day.md](16-time-and-day.md#rent)).

**Pending entries update in place, they do not duplicate.** A grading
submission posts as an expense immediately (fee paid), tagged
"pending." When the card's result comes back after its turnaround in
game days (see
[10-grading.md](10-grading.md#turnaround)), that same ledger line
updates to show the outcome — it does not spawn a second entry. This is
what "shows up in the recent-activity feed once the card returns" means
in the grading doc.

**Relationship to the home hub's Recent Activity tap target:** the
Wallet ledger is a cash-only filtered view of the same underlying
activity log the hub's "Recent activity" target opens in full. Every
Wallet entry also appears there; the full Activity log additionally
carries non-cash events (a post going up, a stream starting or ending).
No separate data source to keep in sync — one log, two filtered views
of it.

**New player state:** the ledger opens with a single entry, starting
capital, so the balance is never a bare unexplained number.

**Store credit is not in the Wallet.** Store credit at a local game
shop is not cash. The player sees it on that shop's own screen (see
[15-selling.md](15-selling.md#store-credit)).

**The in/out summary's period is switchable**, a Week/Month segmented
toggle right on the card, not a fixed window. Switching it recomputes
the money in/out/net figures and the "Where it went" breakdown for
that period — the same underlying categories as the ledger, no new
category taxonomy needed. This is deliberately useful beyond a single
bad week: a week that dipped from one-time buys can sit inside a month
that is still trending up, and the toggle is what lets a player tell
the difference instead of panicking at a single red number.

### 2. Buy screen — decisions recorded, lo-fi mockup reviewed

The "buy" icon in the hub's free-action row opens this screen. The
player buys sealed product online here (see
[12-acquiring-product.md](12-acquiring-product.md#online--five-storefronts-five-tradeoffs)).

**Decided:**

- **Storefronts**: Pokemon Center, Amazon, Hyped Reseller, eBay, and
  Facebook Marketplace. Each storefront has different behavior, so
  each one needs its own layout.
- **Navigation: a store list, then a store screen.** The buy screen
  is a list of storefronts. Each row shows one live status line, for
  example a live Pokemon Center drop. A tap on a row opens that
  store's own screen. The screen does not use tabs, because the
  stores do not share one layout.
- **Prices by store.** Big box stores and Pokemon Center drops sell at
  MSRP. A game shop prices near market, with no scalper prices. Amazon
  is at or above market, and sometimes far above it. The Hyped
  Reseller is at 2 times market or more.
- **Locked channels do not show.** Distributor/wholesale and case
  splits appear only after the player unlocks them. The screen shows
  no locked rows.
- **No counterfeit-risk display.** No storefront shows risk (see
  [14-counterfeit-risk.md](14-counterfeit-risk.md#risk-is-hidden-at-purchase)).
- **An online purchase ships.** The player pays at purchase. The item
  shows in Inventory as "On the way", with the days left, and arrives
  after its delivery time (see
  [12-acquiring-product.md](12-acquiring-product.md#where-bought-product-goes)).
  Each store screen shows its delivery time. A store run purchase goes
  to Inventory at once. The screen offers no "open now" choice. The
  rip-or-hold decision happens in Inventory.
- **Camping is not on this screen.** Camping is an event, not a
  storefront.
- **Collector items** (for example, the Mega Charizard X UPC and the
  Prismatic Evolutions SPC) appear in the storefront catalogs, next to
  packs, boxes, and cases.
- **Online | Local toggle.** A segmented toggle at the top of Buy
  switches between the online store list and the local store list.
  Camping, garage sales, meets, and shows stay hub events, not rows on
  this screen.
- **The local list goes to a store.** The stores are listed nearest
  first, each with the drive time, the gas, and the arrival hour. A tap
  goes there. The store shows the shelf. "Leave" spends the visit time
  and opens Go from the store, with every place: home, work, the player's
  store, a show, a sale, a meet, and the other stores. There is no store
  run and no summary (AJ, 2026-12-10). The local game shop row also opens the
  shop's own screen (standing, holds, the singles display
  case, and events).
- **A Pokemon Center drop** gives one attempt per drop. A miss shows
  as the result of that attempt. The screen shows no upcoming drops,
  because drops come with no notice.
- **eBay shows the seller rating.** A player can use it as a warning.
- **A Facebook Marketplace listing is for pickup or for shipping.** A
  pickup listing shows the pickup day and the trip time. A pickup costs
  time, some pickups happen on a later day, and the player pays at the
  pickup. A shipped listing shows the shipping cost and the delivery
  time. The player pays at purchase, and the item arrives after the
  delivery time.
- **A later-day pickup goes on the calendar.** The item goes to
  Inventory after the pickup.
- **The Pokemon Center sells only in drops.** When no drop is live,
  the store screen has nothing to buy, and its store list row says
  "No drop live".
- **eBay and Facebook Marketplace sell singles too**, not only sealed
  product.
- **The local list shows both game shops.** Each shop row has its own
  "Shop" link.
- **The game shop screen** shows the standing level and points, the
  store credit, holds with the days left to pick them up, the singles
  display case, and league night. It shows no preorders and no
  prereleases (see
  [17-calendar-and-events.md](17-calendar-and-events.md#no-new-set-releases)).
- **A visit to a game shop** shows the holds, the shelf, and
  a "Sell to the shop" row. The player pays with cash or with that
  shop's store credit.

**Mockup:** the lo-fi mockup is the "PokeVendor Buy Screen" Claude
Design canvas. The review on 2026-09-13 removed preorders from the game
shop screen and added the screens for no drop, a later-day pickup, and
the game shop stop.

### 3. Inventory — decisions recorded, lo-fi mockup reviewed

The hub's PC tile opens this screen. Bought product arrives
here, and the rip-or-hold decision happens here.

**Decided:**

- **Four tabs: Sealed, Raw, Slabs, and Bulk.** Each tab holds one item
  type and uses one row layout.
  - **Sealed** holds packs, boxes, ETBs, collections, and collector
    items such as UPCs and SPCs. It also holds the loose packs that
    come back from a product with a broken seal (see
    [18-ripping.md](18-ripping.md#sealed-products-in-the-rip)).
  - **Raw** holds ungraded cards: hits from a rip, promo cards from a
    product, and bought singles.
  - **Slabs** holds graded cards.
  - **Bulk** holds the bulk groups. Each rip adds one bulk group (see
    [18-ripping.md](18-ripping.md#the-summary)).
- **A portfolio header** sits above the tabs. It shows the market
  value, the amount paid, and the unrealized gain or loss for all of
  Inventory. It has the same value / paid / net shape as the rip
  summary.
- **An away item stays in its tab with a status tag.** An away item is
  an item that the player owns but does not hold. The tags are:
  - "On the way", with the days left (see
    [12-acquiring-product.md](12-acquiring-product.md#where-bought-product-goes)).
  - "At PSA", "At BGS", or "At CGC", with the days left (see
    [10-grading.md](10-grading.md#turnaround)).
  - "Listed", with the channel, for example "Listed · TCGPlayer".
  - "Consigned", with the shop name (see
    [15-selling.md](15-selling.md#the-local-game-shop)).

  The player cannot rip, sell, or grade an item with a status tag.
- **The PC, the hold, the master sets, and the showcase are separate sections.** A
  picker at the top of Inventory has five sections: Inventory (the
  tabs), PC, Hold, Master sets, and Showcase. The Hold section is in
  [50-hold.md](50-hold.md). An item in one of the last four
  is not in the regular tabs. Sell flows, listings, grading, bulk, the store, vending
  machines, and the rip queue do not offer it. The portfolio header
  counts these items, because they are still assets. See
  [The PC](#the-pc) and [Master sets](#master-sets).
- **A case has its own row and its own stack.** A case is one sealed item
  with its own price (see
  [12-acquiring-product.md](12-acquiring-product.md#cases)). A tap on a
  case opens the case opening sheet: the carton opens, the units show on
  a grid, and a summary lists them. The sheet uses no flash: the grid
  rises, with rings near the tiles. A case that loses more than $50 of
  premium asks for confirmation.
- **A sealed row shows the sealed market price and the amount paid.**
  It does not show the expected value of opening the product. An
  upgrade adds the expected value to each sealed row (see
  [12-acquiring-product.md](12-acquiring-product.md#the-expected-value-upgrade)).
  Until then, the math is a player
  skill (see
  [05-pricing-and-market.md](05-pricing-and-market.md#sealed-product--separate-pricing-logic)).
- **Select mode works on every tab.** The actions for a selection
  depend on the tab:

  | Tab | Actions |
  | --- | --- |
  | Sealed | Rip, Hits only, Record & Rip, Sell, Lot, Challenge, PC |
  | Raw | Sell, Lot, Grade, Bulk, Master set, Challenge, PC |
  | Slabs | Sell, Lot, Master set, Challenge, PC |
  | Bulk | Add to store run |

  Challenge shows only while a P&L challenge runs. Record & Rip shows
  only when a running series can take the rip (see
  [32-short-form-video.md](32-short-form-video.md#record--rip)).
- **The actions are a grid of tiles.** Each tile has an icon and a
  one-line label. The tiles are in rows of four, and all tiles are the
  same size. A label never wraps. A disabled tile dims. The detail
  screen of an item shows the same grid as select mode, so an item has
  the same actions in both places. A detail screen adds its own tiles
  after the shared tiles: "Rip all N" and "Hits all N" for a sealed
  stack, and Showcase, Auction, and the posts for a card. On a detail
  screen, Sell and Lot act on the free items of the stack. An item in
  the PC shows "Leave PC". A card in its master set shows "Leave set".
  A card in the showcase shows "Leave showcase".

  "Move to bulk" moves raw cards into a bulk group. A pulled card goes
  back to the bulk group of its rip. A card with no rip goes to a group
  of the cards that the player moved that day. The detail screen for a
  raw card also has "Move to bulk".
  The Raw tab has a "Send N to bulk" button. It moves every raw card
  that makes no money on TCGplayer after the fees and the shipping.
  With the current fees, that is a card with a market of about $1.46
  or less. Listed cards and known fakes stay.
  "Rip" sends the selection to the rip queue (see
  [18-ripping.md](18-ripping.md#the-rip-queue)). "Grade" puts all the
  selected cards in one grading submission. "Add to store run" puts
  the selected bulk groups in the "Sell to the shop" row of the next
  game shop stop. The sale itself happens at that stop.
- **A tap on a row opens a full detail screen**, not a modal. The
  detail screen for a card shows the card image, the raw price, the
  graded prices, the four subgrades, the status, and the actions. The
  graded prices are PSA 10, PSA 9, CGC 10, and CGC 9, the same as on
  the rip screen (see
  [18-ripping.md](18-ripping.md#money-on-the-rip-screen)). The
  subgrades show what the player knows (see
  [10-grading.md](10-grading.md#eyeball-vs-paid-reveal-vs-permanent-upgrade-for-every-subgrade)).
- **A pulled card has no amount paid of its own.** The portfolio
  header counts the price of the opened product once, in the amount
  paid. A pulled card's row shows "pulled" in place of a gain. A
  bought card's row shows its gain.
- **The Filter menu** sits at the top of the list on the Sealed, Raw,
  and Slabs tabs. It shows one tag or one status at a time: No
  status, On the way, Arriving, At grader, Authenticating, Listed,
  Consigned, In your store, Fake, Looks off, or Verified. Each entry
  shows its count. The menu shows only the entries that match an item
  in the tab. On the Raw tab, "Select all" selects only the listable
  cards that the filter shows.
- **Bulk unlist.** On the Sealed, Raw, and Slabs tabs, select mode shows
  "Select listed" and "Unlist" when the tab has listed items. "Select
  listed" selects every item in the tab with a listing that can come down.
  "Unlist" takes down the listings of the selected items. A running eBay
  auction cannot come down, and an item with no listing keeps its status.
  Open Facebook Marketplace offers for those items end too. The single
  "Remove listing" button on an item's detail screen works the same way.
- **Collection value counts only the PC and the master sets** (see
  [03-currencies.md](03-currencies.md#collection-value)). Stock for
  sale is future cash, not collection. The hub's PC tile
  shows collection value. The portfolio header shows all of
  Inventory.
- **Identical items stack into one row** with a count, for example
  "×3". Sealed items stack when they are the same product with the same
  PC flag and status. Cards stack when they are the same print (and
  the same grade for a slab), with the same PC flag, master set flag,
  status, and source (pulled or bought). The row shows the price of each item and
  the total value. In select mode, a tap selects the whole stack. The
  Sell sheet has a quantity picker for each stack. From select mode,
  it starts at the whole stack. From a detail screen, it starts at 1. The
  detail screen shows the count, and a sealed stack has a "Rip all"
  button.
- **Each tab sorts newest first.** A sort control changes the order
  to highest value or to set order.
- **The detail screen for a sealed item** shows the product image,
  the contents (for example, 9 packs and 1 promo card), the sealed
  market price, the amount paid, and where the item came from. With
  the expected-value upgrade, it also shows the expected value. It has
  Rip and "Add to PC" buttons.
- **The detail screen for a card** has "Add to PC" and "Add to master
  set". A card in the PC or in a master set must go back to Inventory
  before the player can sell, grade, or list it.
- **The detail screen for a bulk group** shows the rip that made the
  group and the day of that rip. Then it shows the cards grouped by
  rarity, with the counts and the total value.
- **The player removes a listing from the item detail screen.** The
  status box of a listed item shows the listing and a "Remove
  listing" button. The item stays in its tab, and the Listed tag goes
  away.

**Open topics:** none.

**Mockup:** the lo-fi mockup is the "PokeVendor Inventory Screen"
Claude Design canvas. It shows the four tabs, select mode on Sealed
and Raw, the expected-value upgrade, the card detail screen, and the
detail screen for a card at a grader. The review on 2026-09-13
approved it. The decisions on collection value, sort order, the sealed
and bulk detail screens, bulk on a store run, removing a listing, the
PC, and master sets came after the review. The mockup does not show them yet.

### The PC

The PC is the player's personal collection. It replaces the old Keep
flag. A save from an older build moves every kept item into the PC.

- **Add to PC** moves an item with no status out of the regular tabs and
  into the PC section. "Back to Inventory" moves it back. Select mode on
  the PC section has "Back to Inventory".
- **A PC item can go to a show or a meet.** The player packs it by hand.
  The default load and Fill never pack a PC item. A PC item that stays
  home is safe from a car break-in.
- **Every deal on a PC item carries the PC premium.** The PC price is
  130% of market. It is fixed: the table markup does not change it, and
  the player cannot sell under it. See
  [20-card-shows.md](20-card-shows.md#pc-items).
- A PC card that goes into a master set leaves the PC.

### Master sets

A master set holds one copy of every print in a set: each card number in
each variant, with the reverse holos and the ball patterns.

- **The player starts a master set in the Master sets section.** "Start
  a master set" opens a set picker. Each set in the picker shows how
  many of its prints the player owns, for example "30 of 226". An owned
  print is a raw card or a slab in Inventory, the PC, the showcase, or a
  binder. A known fake does not count. The sets with owned prints come
  first, with the highest share first. The other sets follow, newest
  first. A search field finds a set by its name or its series. A tap on
  a set starts an empty binder and opens it.
- **The "Master set" action** puts a card into the empty slot of its
  print. The set must be started first. The card leaves the regular
  tabs, or the PC. A slot holds one card. A raw card and a slab can both
  fill a slot. A card with a status, or a known fake, cannot go in.
- **The Master sets section** lists each set that the player started,
  with the prints filled, the prints in the set, and the value of the
  cards in the binder. The most complete set comes first. A save from an
  older build counts each set with a card in a binder, or a completed
  set, as started.
- **The binder of a set** shows a slot for each print, in set order. A
  filled slot shows the card. An empty slot shows the print dimmed. An
  empty slot shows "Owned" when a free copy is in Inventory or the PC.
  "Missing prints only" hides the filled slots.
- **"Add all N cards you own"** in the binder puts one free copy into
  each empty slot. A confirmation shows the count, the market value, the
  slabs, and the cards that come from the PC. The binder takes a copy
  from the regular tabs before a copy from the PC. It takes a raw card
  before a slab, and then the cheapest copy. A card in the showcase
  stays there.
- **Bulk fills the binder too.** An empty slot that no copy in
  Inventory fills shows "In bulk" when the print is in a bulk group.
  "Add all" takes that card out of its bulk group and puts it in the
  binder as a raw card. A bulk group that holds a fake moved from Raw,
  or a Rip & Ship order, gives no cards: the game does not know which
  card in the group is the fake (AJ, 2026-11-30).
- **"Leave set"** on the card's detail screen moves it back to the
  regular tabs.
- **A completed set pays one time.** The reward is reputation and
  followers, and it grows with the square root of the set's value: one
  copy of each print at market. Reputation is half of the root, from 3
  to 40. Followers are 10 times the root, with a social account. A card
  that leaves and comes back does not pay again. The set keeps its
  "Completed once" tag.
- Master set cards stay home. They do not go to shows, meets, or
  streams.

### The showcase

The showcase is a lit case for the player's biggest cards. The showcase
case upgrade ($750) opens it (see
[09-upgrades.md](09-upgrades.md#the-showcase-case)). Before the
upgrade, the section explains the showcase and links to Upgrades.

- **The showcase holds 6 items of $1,000 or more** each, at market. A
  raw card, a slab, or a sealed product can go in. A sealed item takes one
  of the same 6 slots, and a sealed case takes one slot (AJ, 2026-12-16).
  An item with a status, or a known fake, cannot. An item that drops under
  $1,000 later stays in.
- **Sealed in the case** stays sealed: it cannot rip, break into packs,
  open (a case), move, list online, or go to a Rip & Ship order. It is not
  table stock. "Display case" and "Store case" are on the sealed detail
  screen. The section lists "Sealed that can go in" under the cards. A
  store case item takes no shelf room. When it leaves the case, a unit
  goes on the shelf (or to the back room when the shelf is full), and a
  case goes to the back room. With no room, it stays in the case. A
  showcase loose pack is never pack display stock or a prize pack.
- **"Add to showcase"** is on the detail screen of a card of $1,000 or
  more. The section also lists "Cards that can go in", each with an
  "Add" button. A card that goes in leaves the regular tabs, the PC, or
  its master set. "Take out of the showcase" moves it back to the
  regular tabs.
- **The section** shows the showcase value, the cards used of 6, and
  the cards in a two-column grid with the grade and the value. A tap
  opens the card.
- **At a table**, the player can bring the whole showcase. See
  [20-card-shows.md](20-card-shows.md#the-showcase). Showcase cards are
  never table stock, and they stay home from streams.
- **Two cases.** The showcase case upgrade is the **table showcase**: it
  holds personal cards. The **store showcase** is a store fixture (see
  [22-own-store.md](22-own-store.md#the-store-showcase)): it holds store
  cards. A card is in one case at most. With both, the section has a
  Table case / Store case switch.
- **The showcase price.** Each showcase card has a price. Before the
  player sets one, it is 110% of market. The card's detail screen has a
  price field, and a line that says how far the price is over or under
  market. A buyer pays at most 20% over market, so a higher price does
  not sell. The grid shows the price and the market.

### 4. Social media hub — decisions recorded, lo-fi mockup reviewed

The hub's Followers target opens this screen. Social media is
optional (see
[06-social-media.md](06-social-media.md#social-media-is-optional)).

**Decided:**

- **Before the player has an account**, the screen shows only account
  creation. The player types a handle. The account starts with 0
  followers.
- **One scroll with sections**, top to bottom:
  1. The follower count, the follower tier, and the next unlock (see
     [04-reputation-and-followers-unlocks.md](04-reputation-and-followers-unlocks.md#follower-tiers)).
  2. A "New post" button.
  3. An inbox with sponsor offers and follower tips.
  4. Recent posts, with their results.

  The screen is calmer than the home hub.
- **A post shows its views and the followers it gained or lost.** The
  reach formula stays hidden.
- **The analytics upgrade** adds the likes and the reach factors
  (content quality, timing, and luck) to each post. It also adds a
  burnout meter and an authenticity meter to this screen (see
  [06-social-media.md](06-social-media.md#the-analytics-upgrade)).
  Without the upgrade, the player sees only falling reach.
- **A quick post starts in three places:**
  - "New post" on this screen. The player picks a type (pull reveal,
    collection flex, hot take, show promo, or for sale), then an
    item. A hot take needs no item.
  - A "Post" action on the item detail screen in Inventory. The
    player picks the type (collection flex or for sale), then sees a
    confirm screen with a Post button.
  - "Post this pull" on the rip summary. The type and the item are
    known, so it opens the confirm screen at once.
- **A show promo attaches to a card show.** The player picks a card
  show from the calendar, not an Inventory item. What the promo does
  at the show is part of the card show design (see
  [17-calendar-and-events.md](17-calendar-and-events.md#scheduled-entries)).
- **A sponsor offer is an inbox card.** The card shows the brand, the
  pay, the number of paid posts, and the days to make them. The player
  accepts or declines. Accept adds the paid posts as tasks. A missed
  deadline cancels the deal and costs authenticity.
- **A follower tip is an inbox card that reveals a hidden garage
  sale.** The card shows the place, the day, and a one-line hint, for
  example "Old binders". "Add to calendar" puts the sale on the
  calendar (see
  [17-calendar-and-events.md](17-calendar-and-events.md#hidden-garage-sales-from-follower-tips)).
- **A for-sale post shows its result in three places:**
  - The post's row in recent posts shows "Sold $X" after the sale.
  - The card in Inventory has a "Listed · Social" tag until it sells.
  - The sale is an entry in the Wallet ledger.

  The post stays listed for 4 weeks, the same as every listing (see
  [15-selling.md](15-selling.md#listing-time)). If the card does not
  sell, the row shows "No sale" and the tag goes away.

**Open topics:** none. The live stream screens are section 5.

**Mockup:** the lo-fi mockup is the "PokeVendor Social Media Screen"
Claude Design canvas. It shows account creation, the hub, the hub with
the analytics upgrade, and the two New post steps (pick a type, then
pick an item). The review on 2026-09-13 approved it. The decisions on
follower tips, for-sale results, the confirm screen, and show promos
came after the review. The mockup does not show them yet. Its
follower tip card is a placeholder.

### 5. Live stream — decisions recorded, lo-fi mockup reviewed

The hub's Go Live row opens the setup screen. The row shows only if
the player has a social media account (see
[06-social-media.md](06-social-media.md#social-media-is-optional)).
The stream rules are in
[06-social-media.md](06-social-media.md#live-streams-time-cost-action).

**Decided:**

- **The setup screen** picks the length (2 or 3 hours), the products
  and cards for the stream, and the start: now, or a later day on the
  calendar.
- **The stream screen is live, and it has no skip.** At any time, the
  player rips a product, gives away an item, auctions a card, offers a
  Buy Now sale, shows a card, or talks to chat.
- **End** stops the stream early. The unused hours go back to the day.
- **The summary** shows the peak viewer count, the tips, the Whatnot
  results and fees, the pulls, and the followers gained or lost. It
  also shows the giveaways and the followers that each giveaway
  gained.
- **A scheduled stream has a day and a start time.** The day strip
  shows the free hours around the day job, and it blocks a day with a
  card show.
- **The stream screen shows** the time left, End, the viewer count,
  the tips, the followers gained, the card on camera, the chat, and
  the six actions. When chat slows down, a warning tells the player to
  talk to chat.
- **A rip on the stream** opens a panel that picks the product and the
  speed. Sift shows, but it is off, with the reason.
- **Rip & Ship** shows a panel for an order that waits for its rip: the
  buyer, the price, the fees, and the wait. The rip screen then shows the
  buyer meter, the unit tracker of a whole case, and the palm count. The
  ship queue lists the orders that the player must ship, with the deadline
  of each. The summary shows what the order paid and what the buyer got.
  A callout shows as a card on the hub, with a reply sheet (see
  [35-callouts.md](35-callouts.md)).
- **An auction** shows the timer, the top bid and the bidder, the bid
  count, the price against the market price, and the bids. The highest
  bid at the end of the timer wins. The other actions stay available.
- **A Buy Now sale** opens a panel that picks a stream card and sets
  the price, next to the market price. The first viewer who taps Buy
  gets the card.

**Open topics:**

- The auction setup: the start price and the timer length.

**Mockup:** the lo-fi mockup is the "PokeVendor Live Stream Screen"
Claude Design canvas
(https://claude.ai/artifact/374TcvMfSzmdL3cfB2yyG7). It shows setup
(now and scheduled), the stream screen, the rip panel, an auction, the
Buy Now panel, and the summary. The review on 2026-09-26 approved it.

## A card row opens the details (2026-12-04)

A card row in any store opens the details of the card. The details show both faces of the centering, the corners, the
edges, and the surface. The row shows a small arrow at its end. A row where the player cannot see the card, such as an
online single, does not open.

## Quoted prices (2026-12-04)

A price that the player sees as "market" or "worth" is a quote, not the true price (see [55-quotes.md](55-quotes.md)).

- **The "~" label.** A quote with a spread of more than 5% has "~" in front of the number, for example "~$12.00". A
  quote with a spread of 5% or less has no "~". `quoteText(_:spread:)` in `Support/QuotedPrice.swift` writes both.
- **Where it shows.** The label shows on the buy screens, on every Inventory row and sheet, and on the rows of storage,
  loans, rentals, and the store.
- **A total has no "~".** A sum of many items (the market value, the collection value, the net worth) is plain money. It
  is the sum of the quotes (`seenMarketValue`, `seenCollectionValue`, `seenNetWorth`). The goals read the true collection value.
- **Show, rip, stream, and social screens.** A table item, a stream item, a trader's card, a pulled card, and a graded
  price grid show the quote. An offer slider (`CounterSlider`, the collection panel) takes the quote as its "market" and
  sends a price in dollars. The stream start price and the Buy Now price are a share of the quote.
- **The card detail screen.** The "Prices" box shows the spread ("±8%") under the price, and a "Look up comps · 10 min"
  button. The sealed detail screen has the same row. After a lookup, the row says that the price is true until End Day.
  The row is hidden when the quotes are off.
- **Order.** A list sorts by the quote, so the order does not show the true price.

## What's next

The buy screen, Inventory, and the social media hub (above) have
reviewed lo-fi mockups. The live stream has a reviewed lo-fi mockup.
The remaining destination screens follow.
