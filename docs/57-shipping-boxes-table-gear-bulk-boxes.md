# Shipping Boxes, Table Gear, and Bulk Boxes

**Status: built.** AJ chose these three groups on 2026-12-05. The code is in `Model/Supplies.swift`,
`Model/SaleProblems.swift`, `Model/Shows.swift`, and `Model/Upgrades.swift`. The numbers are starting values.

AJ asked for the shipping change, so it is a change to the game before the lease that AJ chose (see the store business
rule in [proposals/store-business.md](proposals/store-business.md)).

## Shipping boxes for sealed product

Before this change, every shipped sealed item used one bubble mailer, even a booster box or a sealed case.

| Supply | Pack | Price | One piece |
| --- | --- | --- | --- |
| Small shipping boxes | 25 | $20.00 | $0.80 |
| Large shipping boxes | 10 | $22.00 | $2.20 |

The box includes the bubble wrap. The carry space of the item picks the box
([29-packing-and-crowds.md](29-packing-and-crowds.md)):

| Item | Space | Ships in |
| --- | --- | --- |
| A pack, a blister, a booster bundle, a mini tin, a Build & Battle box | 1 to 2 | a bubble mailer, as before |
| A booster box, a tin | 3 to 4 | a small box |
| An Elite Trainer Box, a collection box, an Ultra-Premium Collection | 5 or more | a large box |
| A sealed case | any | a large box |

Rules:

- A boxed sale uses one box and no mailer.
- A box has no rush price. A shop does not sell one on the spot. With no box in hand, the item ships in a mailer.
- A sealed item that needs a box and ships in a mailer comes back as "not as described" at 12%. The usual chance is 2%.
  The return line says that the corners came crushed. The refund and the return work as for any return
  ([15-selling.md](15-selling.md)).
- The Hub shows an alert when the sealed listings need more boxes than the stock holds.
- A Whatnot sale from a stream uses a box when one is in hand. It has no return roll, as before.
- A lot still ships in one mailer.

## Table gear

Table gear works at a show table, a meet table, or a flea market table. It does not work at the player's own store.

| Gear | Kind | Price | Effect |
| --- | --- | --- | --- |
| Slab stands | upgrade | $45 | A buyer picks a slab 50% more often. |
| LED light bar | upgrade | $80 | 8% more people stop at the table. |
| Table cloth and banner | upgrade | $70 | Strangers pay 2% more and ask 2% less. It needs a business name. |
| Price stickers | supply, 500 for $6 | $0.012 each | A buyer's opening offer moves 35% of the way to the asking price. It never goes over the buyer's top. |

Rules for price stickers:

- The stickers go on when the table opens: one sticker for each item.
- The stickers go on only when the stock covers the whole table. A short stock puts no stickers on the table and uses
  none. Stickers have no rush price.
- The setup screen shows the stickers in hand and the number that the load needs.
- A visit that the player resumes after a quit keeps its stickers.

The upgrades are in the Upgrades screen, in "Selling and shows". The stickers are on the Supplies screen.

## Bulk boxes

| Supply | Pack | Price | One piece |
| --- | --- | --- | --- |
| 800-count boxes | 10 | $9.00 | $0.90 |

- The bulk group screen has a "Box it" button. It uses one box for each 800 cards, rounded up. A group with some boxes
  uses only the boxes that it still needs. A shortfall buys boxes at the rush price.
- A shop pays 15% more store credit for a boxed group. The bulk broker pays 15% more cash.
- A rip can add cards to a group. When the group has more cards than its boxes hold, it is not boxed until the player
  boxes it again.
- A boxed group shows the tag BOXED.
- The card club bulk buyer pays its fixed offer, boxed or not.

## Open topics

- An unboxed sealed return comes back to Inventory at full value. A "damaged box" state for sealed product is possible.
- A banner with no business name has no effect. The game does not block the purchase.
