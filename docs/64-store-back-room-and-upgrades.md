# 64. The back room and the store upgrades

**Status: built (2026-12-11).** AJ asked for a back room that can be upgraded: "My intention is to move all my stuff
to the store and not need a storage unit (unless I just get a ton) and free up the rest." AJ also asked for at least 5
more upgrades for the store itself. AJ chose the space ladder and the first 8 upgrades below. The floor runner came on 2026-12-13. The numbers are starting
values for balancing.

Code: `Model/StoreBackRoom.swift`, `Hub/BackRoomView.swift`, `Model/StoreUpgrades.swift`, and the fixtures in
`Model/CardStore.swift`. Tests: `backRoom` and `storeUpgrades` in `Hub/GameTests.swift`.

## Part 1. The back room as a stockroom

| Tier | Spaces | Cost |
| --- | --- | --- |
| Back room | 120 | $600 |
| Back room shelving | 300 | $400 |
| Back room racking | 600 | $1,500 |
| Back room annex | 1,200 | $4,000, and the rent goes up 10% |

- The spaces are the storage unit's spaces: sealed product by its real size, a slab 0.1, a raw card 0.01. A 10×20 unit
  is 600 spaces, the same as the racking.
- The back room holds the store's cases and loose back stock, and the player's own items. Cases now count by space,
  not by number. An older save with more cases than the space keeps them all. Only new moves stop.
- The player's own items have the status **In the back room** (`stockroom`). They take no home space and pay no unit
  rent. The regular Inventory tabs leave them out. A note on top of each tab shows the count, and the filter "In the
  back room" shows them.
- **A day at the store** moves items in and out: the player is at the store, worked the counter today, or made a stop
  (15 minutes and the drive, "Stop at the store"). On a day with a unit visit too, items move from the unit straight to
  the back room.
- **On the shelf**: the stock pick, the Inventory "To store" tile, and the Back room screen put back room items in the
  store. Without a day at the store, the pick makes the stop first.
- **To a show**: the setup offers back room items, tagged IN THE BACK ROOM. Packing one adds a stop at the store on the
  way. With unit items too, the route goes to the unit first, then the store.
- **Online listings** (AJ, 2026-12-11): a back room item can list online and stays in the back room. When it sells,
  the store ships it at once, with the shipping desk rules when the store has it. A listed item does not go on the
  shelf or to a show. Taken home, it comes home listed.
- **When the store closes**, the player's items in the back room come home the next day.
- **The Back room screen** (store screen, "Open the back room"): the space, the next tier, the stop, and the items in
  the back room, at home, and in the unit on a unit visit day.
  **Changed 2026-12-15 (AJ):** the screen is a full Inventory screen locked to the back room. It has the search,
  the kind chips, the owner filter, the filters, the sort, Select with every item action, and a detail page for each
  item. The space box and the stop stay at the top. The items at home and in the unit that can move in stay at the
  bottom on a day at the store.

**Changed by docs/66-inventory-by-place.md (2026-12-12).** Every move in and out of the back room goes through one move
engine (`Model/MoveItems.swift`): the Move sheet in Inventory, and the row buttons of the Back room and Storage screens.
A case in the back room opens into the shelf, the pack display, and the back room. The pack refill setting moved from the
store Setup tab to the shelf picture in Inventory, Store.

## Part 2. Upgrades for the store

| Upgrade | Cost | Needs | What it does |
| --- | --- | --- | --- |
| **Vault safe** | $2,500 | Back room | A break-in never takes an item of $500 or more from the store or the back room. The store stock rider costs 20% less |
| **Climate control** | $900 | Back room | No water damage in the back room |
| **Shipping desk** | $800 | — | Online sales of store stock use no shipping supplies, never ship late, and cost 20% less to ship |
| **Grading drop-off desk** | $1,000 | — | About 4% of customers leave 1 to 5 cards, at $6 a card to the business. The player's own grading fees are 10% lower |
| **Stream corner** | $1,200 | — | Streams happen at the store. Store stock can go on the stream (tagged STORE), and its sale pays the business. A stream on an open day brings up to 10 more customers (2 for each 100 peak viewers) |
| **Snack bar and lounge** | $1,500 | — | Loyalty +0.1 each open day, 10% more event players, and $2 from 15% of customers |
| **Trade-in kiosk** | $1,200 | — | More sellers at the counter (+8%). On a clerk day, it buys 0 to 4 small singles ($1 to $8) at half of market in store credit. They go on the shelf |
| **Prize wall** | $600 | Play tables | Tournament prizes are store credit ($4 for each prize pack), not packs. The event standing moves 50% faster |
| **Floor runner** | $1,500 | Back room | While the store sells, a sale that frees a shelf space brings the dearest raw card or sealed item from the back room to the shelf. Needs a clerk or the player at the counter (docs/72-floor-runner.md) |

## The new risks

The vault and climate control protect against two risks that the back room brings.

- **A break-in at the back room.** The player's own sealed product and slabs in the back room can be stolen at night,
  by the store break-in chance for their value. Cameras cut the chance. The player's own policy pays the claim.
- **Water in the back room.** Raw cards there have the home water risk (0.8% a night). Climate control stops it.

## Not built

- A stream from the store corner cannot give away a store item as a store cost. A giveaway is the player's own cost.
- The staff do not steal from the back room.
