# Supplies and Accessories

**Status: built.** The Supplies storefront, the supply stock, use of
supplies by shipped sales, grading submissions, and show tables, the
rush price, and the accessory shelf of the player's own store
(`Model/Supplies.swift`, `Buy/SuppliesViews.swift`). The numbers are
starting values. They are in
[19-prototype-values.md](19-prototype-values.md#supplies-and-accessories).

## The supplies

The player packs and protects cards with six supplies. Each comes in a
pack. The prices are close to real shop prices.

| Supply | Pack | Price | One piece |
| --- | --- | --- | --- |
| Penny sleeves | 100 | $3.50 | $0.035 |
| Top loaders | 25 | $6.00 | $0.24 |
| Team bags | 100 | $5.00 | $0.05 |
| Card savers | 50 | $14.00 | $0.28 |
| Bubble mailers | 25 | $13.00 | $0.52 |
| Magnetic one-touch cases | 10 | $18.00 | $1.80 |

## Buying

The Buy screen has a Supplies storefront in the online list. The player
buys packs there. A purchase is a free action, and the packs arrive at
once. Each purchase is a Wallet entry in the category "Supplies".

The Supplies screen shows the stock in hand, the price of a pack, the
price of one piece, and what the actions cost in supplies. It also shows
the total spent, and the part of it that the player paid at a rush price.

The screen opens with two tiers. The game computes both each time the
screen opens, and stores nothing.

**What you're missing · needed now** shows each supply that is short for
what is queued, with the need, the stock, and the sources of the need. When
nothing is short, it reads "Covered — nothing missing for what's queued."
A need is one of these:

- A sold break slot that has not shipped. Before the rip, it counts a mailer and a team bag. After the rip, it counts
  by the slot order rule below.
- A sold eBay pre-listing that waits for its card. Each other sale takes
  its supplies at the moment it sells, so it does not wait.
- A card in the grading box that is not in a packed box. A packed box has
  its card savers already.
- The next booked show table that is not set up. One table only.

**Buy what's missing** buys the shortfall of this tier only, in whole
packs, at the normal price (20% less with the supply wholesale account), as
one Wallet entry. The rush price is not involved, and the game never buys
by itself.

**Listed, if it sells** shows what all listed stock that ships would use if
all of it sold, and the stock of each of those supplies. Listed singles,
slabs, sealed product, lots, and pre-listings with no buyer count. This tier
is display only: it has no button, and it does not change the Covered line.
It does not show when nothing listed ships.

The Home supply alert follows the first tier only.

## Use

| Action | Uses |
| --- | --- |
| A shipped sale of a single | 1 bubble mailer, 1 penny sleeve, and 1 top loader |
| A shipped sale of a single at $100 or more | 1 bubble mailer, 1 penny sleeve, and 1 magnetic case (no top loader) |
| A shipped sale of a slab or sealed product | 1 bubble mailer |
| A break slot order, when it ships ([85-breaks.md](85-breaks.md)) | 1 bubble mailer, 1 team bag, and 1 penny sleeve and 1 top loader for each hit (a magnetic case in place of the top loader for a hit at $100 or more) |
| A grading submission | 1 card saver for each card |
| A booked show table, at the set-up | 30 penny sleeves, 15 top loaders, and 6 team bags |

## Sleeves and handling wear

A penny sleeve stays on a card. The Inventory action "Protect" puts one penny sleeve on each selected raw card that has
none. It can also put a top loader or a magnetic case on a raw card, or a slab sleeve or a slab guard on a slab
([56-card-protection.md](56-card-protection.md)). If the stock is short, the rush price buys the rest. A card from a pack or a vendor has no sleeve.

The setup screen of a table has a step, "Sleeve the load". It sleeves each raw card in the load that has none. The
player can skip it and pay nothing. The table set-up above still uses its 30 penny sleeves.

A buyer or a trader can handle an unsleeved raw card and give it back. The roll happens only when the person looked at
the card and did not buy it: the player taps Pass or Decline, or the person leaves after a counter. A sale moves the
card out of the stock, so it never rolls. Each declined look has a 3% chance. A hit takes 0.5 off the corners or the
edges. No subgrade goes under 3. A hit can drop the wear level, for example from NM to LP, and it lowers the chance of
a high grade. The table copy and the card in Raw both change, and the summary lists each card that lost condition.
Slabs, sealed product, and the player's own store counter do not wear.

A sale in person (Facebook Marketplace) ships nothing, so it uses
nothing. A sale at the counter of the player's own store, and the table
at the store, use nothing.

## No supplies: the rush price

The player is never blocked. When a supply is not in hand, the player
buys the missing pieces on the spot at 3 times the piece price:

- The cost is a Wallet entry in the category "Supplies", with the reason
  in the label.
- The Activity log has a line that names the missing pieces.
- When the player has less cash than the cost, the player pays the cash
  that they have, and the action goes on.

A rush purchase never adds to the stock.

## The accessory shelf of the store

The player's own store sells accessories: deck sleeves, binders, deck
boxes, and playmats (see [22-own-store.md](22-own-store.md#accessories)).
Accessories are not cards, so they have their own shelf. The shelf holds
no limit of stock.

- A store account orders accessories by the case on the Supplies screen.
  The distributor charges 55% of the shelf price. The cases arrive at
  once, and the pieces go on the shelf.
- The order is a Wallet entry in the category "Wholesale".
- On each open day, the store sells accessories when the clerk covers the
  day, or when the player works the counter. The cover is the share of the
  open hours.
- Customers buy an accessory at 10%, plus 15% times the small-budget
  share of the location. A sale pays the shelf price. The sales of one day
  are one Wallet entry in the category "Sale".
- The sale counts in the revenue and the sales of the day on the store
  screen.
- When the shelf is empty, customers who ask for an accessory leave. The
  report has a line for it, after the player ordered accessories once.

## Open topics

- Delivery time. Supplies and accessories arrive at once. A delay of one
  or two days is possible.
- A sleeve stops handling wear on a raw card (see above). It does not change the price a buyer pays. A sleeve or a top
  loader has no effect on grading.
- Team bags have one use. Magnetic cases and top loaders can also go on a card in Inventory or in the rip summary
  ([56-card-protection.md](56-card-protection.md)).
