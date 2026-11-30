# A Rented Showcase or Booth

**Status: built** (`Model/RentedSpace.swift`, `Hub/RentalViews.swift`). From the early-game plan, section 1.

Before the store, the player can rent selling space in someone else's shop.

| Value | Showcase | Booth |
|---|---|---|
| Where | Cardboard Castle or Top Deck Games | Old Mill Antique Mall |
| Rent | $60 for each 4 weeks | $120 for each 4 weeks |
| Host cut on each sale | 8% | 10% |
| Room | 30 cards or slabs | 60 items, sealed product too |
| Daily sale chance at market | 3.5% | 2.5%, × 1.8 on Saturday and Sunday, × 0.5 over $200 |
| Theft in each 4 weeks | 0.5% of the items, half with the Locked display case upgrade | 1% of the items |

## How it works

- The player signs up at the place. The first 4 weeks of rent are paid then.
- Items go in and come out only at the place. Each item goes in at its market price.
- The host changes a price tag by phone, so a price changes from any place: the item screen or the Rented space screen.
- The sale chance follows the consignment curve: `chance × e^(−4 × (price / market − 1))`, with the ratio from 0.5 to 3,
  times the season demand.
- A sale pays the price less the host cut, in the ledger as a sale. The morning report lists each sale and each theft.
- The rent comes at End Day on its day, from the personal account. An unpaid rent ends the rental, and the items come
  home.
- The hub warns 3 days before a rent that the account cannot pay.
- A store owner cannot rent a showcase, and a store owner's showcase ends at the next End Day. The booth stays open.

## Where it shows

- A box on the game shop screen and at the game shop and antique mall stops.
- The Rented space screen (Settings, and a hub tile while the player rents a space).
- Inventory: the status "In your showcase" or "In your booth", and a filter for it.
- Finances: a bill for each rent.
