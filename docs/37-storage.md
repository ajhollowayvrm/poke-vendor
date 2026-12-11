# Storage

**Status: built** (`Model/Storage.swift`, `Hub/StorageView.swift`). AJ asked for this on 2026-11-22. It replaced the
storage fee by item count (the old `Balance.storageTiers`).

The hub row **Storage** shows the home space and the unit.

## Home space

- The home holds **150 spaces** of stock. The Own Home upgrade holds **400**. The Warehouse upgrade has no limit.
- Sealed product takes its real size, the same space as in the show tote
  (see [29-packing-and-crowds.md](29-packing-and-crowds.md)). A slab takes 0.1 space and a raw card 0.01. Bulk counts
  as raw cards.
- Items away from home take no home space: in transit, at a grader, in the player's store, at an auction house, or in
  the unit. A listed item is still at home.
- **The clutter fee**: each night, each space over the limit costs **$1** (business costs).
- **A home break-in**: when the sealed value at home (not in the PC) is **$15,000** or more, a thief can break in. The
  chance each night is 0.2% at $15,000, and it rises with the value, up to 1%. The thief takes 1 to 3 of the 8 most
  valuable sealed items. The collection insurance pays the claim.

## The unit

| Size | Spaces | Rent a month |
|---|---|---|
| 5×5 | 60 | $70 |
| 10×10 | 240 | $160 |
| 10×20 | 600 | $300 |

- The first month is paid when the player rents the unit. A bigger unit pays the difference at once. After that, the
  rent is due on the 1st of each month, with the home rent. Unpaid rent costs reputation, as the other business
  costs do.
- The player can change the size at any time, if the items fit. The rental can end only when the unit is empty.
- **A visit** takes **1 hour** of the day: the drive and the loading. For the rest of that day, the player can move items
  in and out. Without a visit, nothing moves.
- Items in the unit have the status **In storage**. They cannot be sold in person, ripped, or taken to a show until they
  come home. The regular Inventory tabs leave them out. A note on top of each tab says how many items are in the unit,
  and its "show" link and the filter "In storage" show them (AJ, 2026-12-11).
- **An online listing from the unit.** A stored item can get an online listing (`onlineListing`, as store stock does):
  the item detail has "List online", and the Inventory selection has "List". The item stays in the unit. When it sells,
  the sale books at once, and the item gets the status **Sold · ship by day N** (`shipFromStorage`). The next visit
  ships every sold order, and the items leave the inventory. With no visit within `Balance.storageShipDays` (3) days,
  the buyer cancels: the player pays back the booked money, the seller rating takes a hit, and the item stays in the
  unit. A stored item that comes home with a listing comes home listed. A break-in never takes a sold order.
- **A stop on the way to a card show** (AJ, 2026-12-11). At the setup of a card show, the bring list also offers the
  items in the unit (no online listing, not on hold), tagged IN STORAGE. Fill and the default load never add them. When
  the load has one, the setup shows "Stop at your storage unit on the way: +N min": the drive from home to the unit and
  on to the show, less the direct drive, plus 15 minutes to load. When the load leaves the car, the clock moves by the
  stop, the items come out of the unit (`takeOutForShow`), the stop counts as the day's visit, and sold orders ship.
  Unsold items go home after the show.
- **Stock the store from the unit** (AJ, 2026-12-11). With a store, the Stock the shelves sheet also lists the items
  in the unit (no online listing, not on hold), tagged IN STORAGE. The Inventory "To store" tile takes them too, and on
  a visit day the unit list has a "To store" button. A pick from the unit needs a visit to the unit today: without one,
  "Put in the store" makes the visit first (the drive and 15 minutes, `visitStorage`). The visit counts as the day's
  visit, so sold orders ship. With no time left for a visit, the items stay in the unit and the sheet says why. The
  home items go in as before.
- **The store's back room** holds the player's items too, with no rent: see
  [64-store-back-room-and-upgrades.md](64-store-back-room-and-upgrades.md). On a day with a unit visit and a day at
  the store, items move from the unit straight to the back room.
- **A long-term hold in the unit.** An item can be on hold in the unit (`.onHold(stored: true)`). A stored item can go
  on hold, and an item on hold at home can move in. It stays on hold: no sale path offers it. Leaving the hold keeps it
  in the unit. The Storage screen lists the holds in the unit in **Long-term holds**, with the day, the price paid, the
  price at hold, the price now, and the change.
- Items with no status and items on hold can go in. Items in the PC, a master set, or the showcase stay home.
- **Safe from home losses**: water damage and the home break-in never touch the unit. The collection insurance covers
  the unit.
- **A break-in at the unit**: 0.15% each night. The thief takes 1 to 3 sealed items.
- **Deliveries**: with "Send sealed deliveries here" on, a sealed delivery goes to the unit when it has room. The
  morning report says so. The player still needs a visit to take it home.
