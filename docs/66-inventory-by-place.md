# 66. Inventory by place

**Status: built (2026-12-12).** Code: `Model/Placement.swift`, `Model/MoveItems.swift`, `Model/Hold.swift` (the price
change), `Model/CaseSplit.swift`, `Model/SetPoll.swift`, `Inventory/InventoryView.swift`, `Inventory/MoveViews.swift`,
`Inventory/StoreShelfViews.swift`, `Inventory/SetPollViews.swift`. Tests: `placement`, `move`, `caseSplit`, `setPoll`,
and `hold` in `Hub/GameTests.swift`. The section "As built" at the end lists where the build differs from this design. AJ said on 2026-12-11: "The inventory management really confuses me
sometimes and it gets really rough when you have a store. We need to rethink the whole thing."

AJ chose these problems to fix: finding an item, moving items, and personal stock against store stock. AJ approved the
mockup on 2026-12-12: https://claude.ai/artifact/3qgfy86VZYD59SifQM997h (sample data only).

## The problem

1. **One status holds two facts.** `ItemStatus` has 21 cases. Some cases are a place (`inStorage`, `stockroom`,
   `inStore`). Other cases are an activity (`listed`, `atGrader`, `inGiveaway`). Side fields fill the gaps:
   `onlineListing`, `fromStore`, `fromBackRoom`, `backRoom`, and `stored` on `onHold`.
2. **Four controls are stacked.** To find one item, the player picks a section (5), Personal or Store, a tab (3 or 5),
   and a filter (up to 21).
3. **The owner and the place are tangled.** "Store" means store stock. The player's own items in the back room are
   "Personal", but the Personal tabs hide them.
4. **Many items hide.** The PC, the hold, the sets, the showcase, the unit, and the back room leave the tabs. A note or
   another section shows each one.
5. **Moves happen on many screens.** Inventory, the Storage screen, the Back room screen, the store Shelves tab, and the
   show packing list each move items with their own words and rules.

## AJ's decisions

| Date | Decision |
| --- | --- |
| 2026-12-11 | Inventory is organized by place first. The owner is a tag, not a switch. |
| 2026-12-11 | A move to the store floor makes the item store stock. A move out of the store makes it the player's again. |
| 2026-12-11 | Hold is gone. The player holds an item by keeping it at home, in the unit, or in the store. Every item shows its price change, the way the Hold section does now. |
| 2026-12-12 | No place labels on rows. The place switch and the groups show where an item is. |
| 2026-12-12 | Unit shows only when the player rents a unit. |
| 2026-12-12 | Away holds the items out of the player's hands. The groups are GRADING, AUTH, CONSIGNED, and AUCTION. AJ does not use the booth. |
| 2026-12-12 | A search result shows one small grey word for its place. |
| 2026-12-12 | An old hold keeps its start price as the start of the price change. AJ did not mind either way. |
| 2026-12-12 | The flow: move a case to the back room, open it there, and put the units on the sealed shelf, on the pack display, or keep them in the back room. |
| 2026-12-12 | The nightly shelf restock stays automatic. The nightly pack refill is a setting of the pack display. |
| 2026-12-12 | The pack display shows its pack count. A simple picture shows the shelves and the packs. |
| 2026-12-12 | Customer requests are a set poll that the player puts out, not one customer at a time. The poll is set-wide, not one product. A rare smart customer asks for one product. An unfilled ask costs a little loyalty. Nothing else. |

## Part 1. Place, owner, and activity

Each item has three facts. The game computes them from the data that it has now. Phase 1 adds no saved field.

### Place

| Place | Meaning | Shows when |
| --- | --- | --- |
| **Home** | At the player's home | Always |
| **Store** | On the floor or in the back room of the player's store | The player has a store |
| **Unit** | In the player's storage unit | `storageSize != nil` |
| **Away** | Out of the player's hands for a time | At least one item is away |

The Store place has three areas: the **floor** (the sealed shelf and the card cases), the **pack display**, and the
**back room**.

### Owner

- **Yours**: the player's own item. A sale pays the player.
- **Store stock**: the business owns it. A sale pays the business account.
- Only the Store place mixes the two owners. Rows show the owner tag only there.

### Activity

An activity is what happens to the item now. It never changes the place. Examples: listed, arriving, at a show, sold
and waiting to ship, in a giveaway. Each activity shows as a tag on the row.

### The map from the current data

| Data now | Place | Owner | Activity tag | Can it move? |
| --- | --- | --- | --- | --- |
| `nil` | Home | Yours | none | Yes |
| `.listed` | Home | Yours | LISTED · CHANNEL | Yes. The listing stays up. |
| `.inStore`, `backRoom == nil` | Store floor (shelf, cases, or pack display) | Store stock | none, or LISTED with `onlineListing` | Yes |
| `.inStore`, `backRoom == true` | Store back room | Store stock | none | Yes |
| `.stockroom` | Store back room | Yours | LISTED with `onlineListing` | Yes |
| `.inStorage` | Unit | Yours | LISTED with `onlineListing` | Yes |
| `.onHold` | Home, or Unit when `stored == true` | Yours | none (Part 5 removes it) | Yes |
| `.atGrader`, `.heldAtGrader` | Away · GRADING | Yours | REGULAR · 9D LEFT, or GRADED · PAY THE BILL | No |
| `.atAuthenticator` | Away · AUTH | Yours | AUTHENTICATING · 4D | No |
| `.consigned` | Away · CONSIGNED | Yours | YOUR PRICE $X | No. Take it back at the shop. |
| `.atAuctionHouse` | Away · AUCTION | Yours | IN THE CATALOG · DAY N | No |
| `.rented` | Away · RENTED | Yours | YOUR PRICE $X | No. Items come out only at the place. |
| `.onTheWay`, `.arriving` | The place it goes to | Yours | ARRIVING · 2D | No |
| `fromStore == true` | Store floor | Store stock | AT THE SHOW | No, until the visit ends |
| `.shipFromStorage` | Unit | Yours | SOLD · SHIP BY DAY N | No |
| `.soldToViewer` | Where it is | Yours | SOLD · RIP ON STREAM | No |
| `.openedAtShop` | Home | Yours | OPENED · RIP IT | No |
| `.inPsaBox` | Home | Yours | IN YOUR GRADING BOX | No |
| `.inGiveaway`, `.inGiveawayPile` | Home | Yours | GIVEAWAY · DRAW DAY N, or IN THE GIVEAWAY PILE | No |

The RENTED group shows only when an item is in a booth or a showcase.

### The code

- Add `struct Placement { place, area, owner, activity, lock }` and `GameStore.placement(of:)` in a new file,
  `Model/Placement.swift`. Every new screen reads this one function. No screen reads `status`, `fromStore`,
  `backRoom`, or `onlineListing` to find a place.
- A unit test checks each row of the map above.

## Part 2. The Inventory screen

### The top

- The portfolio header stays: market value, paid, unrealized, and the collection value.
- A search box: "Find an item anywhere". It searches every place. Each result shows one small grey word for its place,
  such as "Back room".
- The place switch: Home · Store · Unit · Away, each with its item count. A place shows only by the rules in Part 1.
  With Home alone, the switch hides.
- Type chips: All · Sealed · Raw · Slabs.
- The owner filter (All · Yours · Store stock) shows only in the Store place.
- A line under the chips shows the space ("93 of 150 spaces") and the value of the place.

### The rows

- No place label on a row. The switch and the groups show the place.
- The owner tag (YOURS or STORE STOCK) shows only in the Store place.
- An activity tag shows when the item has an activity.
- Under the price, the price change: "+$5.98 · 27%". Green is a gain, red is a loss, and grey is no change.
- The same sealed products in the same place stack in one row with a count: "Paldean Fates Tin ×8".

### The groups

| Place | Groups |
| --- | --- |
| Home | One list, no header |
| Unit | One list, no header |
| Store | The shelf picture (Part 6), the set poll row (Part 7), then FLOOR, PACK DISPLAY, and BACK ROOM |
| Away | GRADING, AUTH, CONSIGNED, AUCTION, and RENTED. Each header has a note, such as "PSA · 2 cards · back on day 52". |

### What goes away

- The section picker (Inventory, PC, Hold, Sets, Showcase). The PC, the master sets, and the showcase move behind one
  **Collection** row at the bottom of the list: "PC 4 · Sets 2 · Showcase 1 · not for sale". The Hold section goes
  away (Part 5).
- The Personal / Store switch (`InventoryOwner`).
- The Bulk and At Grading tabs. Bulk moves to a row under Collection. Grading moves to Away.
- The long filter menu. A short filter stays for the facts that are not a place: Listed, Fake, Looks off, and Verified.
- The "N items are in the back room · show" and "N items are in your storage unit · show" notes.

## Part 3. The item detail

- A **Where it is** card with three lines:
  - **Owner**: "Yours" or "Store stock (business account)".
  - **Doing**: the activity, or "Nothing".
  - **Price**: "Since day 41 · $22.00 → $27.98 +27%".
- The **Move** button. When the item cannot move, a grey note says why and when it comes back, for example "PSA holds
  it until you pay the bill."
- A case in the back room has **Open the case** above Move. A case in another place has the note "Move the case to the
  back room to open it there."
- A **Trail**: each move with its day, for example "Day 44 · Moved to the back room". The game saves the last 10 moves
  of each item in a new optional field.

## Part 4. The Move sheet

One sheet for every move. Inventory, the item detail, select mode, the Storage screen, the Back room screen, and the
store Shelves tab all open it.

- The sheet lists each place that the item can go to. The current place is not on the list.
- Each choice shows two lines:
  - The owner result: "Becomes store stock. A sale pays the business account.", "Stays store stock, off the floor.",
    "Comes back to you. A sale pays you.", or "Stays yours."
  - The trip: "Stop at the store · 15 min and the drive", "Unit visit", or "You are at the store today, so no trip."
- A sealed unit in the store with packs has one more choice: **Pack display**. "Breaks into 36 loose packs. They
  become store stock."
- In select mode, the sheet moves all the selected items. A stack row asks how many to move.
- A move never moves money. A listing stays up when the item moves.
- The trips use the rules that exist now: the store stop (docs/64), the unit visit (docs/37), and the travel rules
  (docs/61).

## Part 5. The price change replaces the Hold

- Add two optional fields to `OwnedCard` and `SealedItem`: `startMarket: Double?` and `startDay: Int?`.
- At load and at each End Day, the game fills each empty `startMarket` with the market price of that day, and each empty
  `startDay` with the day. This catches every new item with no change to each buy path.
- Every row and the item detail show the change from `startMarket` to the market now.
- The migration at load (in `GameStore`, next to `migrateSeries()`): each item with `.onHold(since, market, stored)`
  gets `startMarket = market` and `startDay = since`. Its status becomes `nil`, or `.inStorage` when
  `stored == true`.
- Remove the Hold tile, the Hold section (`Inventory/HoldViews.swift`), and the hold functions in `Model/Hold.swift`.
  Before you delete `Inventory/HoldViews.swift`, move its price change text helper (`HoldChange`) to its own file and
  rename it `PriceChange`.
- Do not touch the counter event `.hold` in `Model/CounterEvents.swift`. That is a customer hold, not the player's.
- Mark docs/50-hold.md as replaced by this doc.

## Part 6. Cases, the shelf picture, and the pack display

### Open a case

- **Open the case** opens a sheet with three rows:
  - **Sealed shelf**, with − and + buttons and the free shelf space (`storeSealedSlots`).
  - **Pack display**, with − and + buttons. It shows the pack count and the free display space. The + button stops when
    the display is full.
  - **Back room**: the rest. These units stay sealed.
- The sheet shows the case premium: "A sealed case sells for $60.00 more than its units. Opening it gives that up."
- The work uses `openCase` and `breakIntoPacks`. Units on the shelf and packs on the display are store stock. Units
  that stay in the back room keep the case's owner.

### The automatic work

- `backRoomRestock` stays as it is. Each night, it refills the shelf from the back room.
- The pack refill setting (`packRefill`: Off, below 25%, 50%, or 75%) moves from the store Setup tab to the shelf card in
  the Store place. `refillPackDisplay` stays as it is.

### The shelf picture

A card at the top of the Store place. It shows three grids. Each square is one item, colored by its set. A dark square
is a free space.

| Grid | Squares | Source |
| --- | --- | --- |
| SEALED SHELF | `storeSealedSlots` | Sealed units on the floor |
| PACK DISPLAY | `packDisplaySlots` (150) | Loose packs on the display |
| CARD CASES | `storeCardSlots` | Raw cards and slabs on the floor |

- Each grid shows its count, for example "51 / 150".
- A legend under the grids gives the color of each set.
- Each set gets one fixed color from a table in the code. A set with no color in the table gets grey.
- With more squares than fit, a grid shows one square for each 5 items, and its count says so.

## Part 7. The set poll and the counter asks

### The set poll

- The Store place has a **SET POLL** row under the shelf picture. It shows the last result ("Last week: Surging Sparks
  won · 38 votes"), or the live count while a poll runs. A badge shows the open counter asks.
- The row opens the **Set poll** screen: a bar for each set with its votes, and a status line under each set:
  - "On the floor" (green): any product of the set is on the floor or on the pack display.
  - "Not out · you have some in the back room" (white), or at home, or in the unit.
  - "Not out · you have none" (orange).
- **Put out a new poll** opens the setup sheet:
  - The player picks up to 6 sets. The default is the 6 sets that sell best now.
  - A switch: "Customers can write in a set". A write-in picks a set from the library, weighted by its demand.
  - A preview of the paper card at the counter: "Which set should we stock next?"
- A poll runs 7 days. Each customer on an open day votes once. The vote follows the demand of each set in the season,
  with some noise.
- Starting values: when the player puts a set from the top 2 on the floor within 14 days after the poll ends, loyalty
  goes up by 0.05. The poll itself costs nothing.

### Counter asks

- A new counter event, `.productAsk`, with a chance of 0.03. A "smart" regular asks for one product, such as "a
  Surging Sparks Booster Box".
- The ask shows under the poll with what the player has and one button: **Open**, **Move**, or **Order**.
- When the product is on the floor within 7 days, the customer comes back and buys it at the shelf price.
- When the 7 days end with no product, loyalty goes down by 0.02. Nothing else happens.

## Build phases

Each phase ends with a clean build (0 warnings, Swift 6), the `-test` run with a TEST line for each check, a UI walk
(`tools/ui-walk/run.sh`), and a commit to main.

| Phase | Work | Tests |
| --- | --- | --- |
| 1 | `Model/Placement.swift`: place, area, owner, activity, and lock for each item. No screen change. | A check for each row of the map in Part 1 |
| 2 | The Inventory screen: search, the place switch, the type chips, the owner filter, the groups, the stacks, the Collection row. Remove the section picker, the owner switch, and the long filter. | UI walk fixtures for each place, with and without a store and a unit |
| 3 | The item detail card and the Move sheet. Send the old move paths (To store, To personal, the Storage screen, the Back room screen, the Shelves stock pick) through the sheet. The Trail field. | Each move pair: the owner result, the trip, and a listing that stays up |
| 4 | The price change and the Hold removal, with the save migration. | An old save with holds at home and in the unit loads with the right place and start price |
| 5 | Open the case, the pack display choice, the shelf picture, and the refill setting on the shelf card. | A case split conserves units and cost. The pack display never goes over 150. |
| 6 | The set poll and the counter asks. | Votes follow demand. The loyalty gain and loss. An ask that is filled sells. |
| 7 | Clean up: remove `InventorySection`, `InventoryOwner`, and `InventoryFilter`. Update docs/42, docs/50, and docs/64. Update the UI walker checklist. | A full `-test` run and a UI walk |

## Not in this design

- No change to how a store sale, a show, or a stream pays. The owner rules stay as docs/42 says.
- No change to the store Shelves tab prices. The tab keeps its price controls and opens the Move sheet for moves.
- No change to the booth and the showcase rules. They show in Away · RENTED.

## As built

The build follows this design, with these differences.

- **The item detail has no Place line.** The approved mockup had none. The search result shows the place word.
- **The Storage and Back room screens keep their quick row buttons.** The player is already there, so each row moves at
  one tap. The buttons call the same move engine (`moveItems`) as the Move sheet, so the rules and the trail are the same.
- **The set colors come from the floor.** The shelf picture gives the first color to the set with the most items on the
  floor, the second color to the next set, and so on, for 12 colors. A fixed table for every set would repeat colors.
- **The loyalty numbers use the store's 0 to 100 scale.** A top-2 set on the floor gives +2 loyalty once. An ask that
  nobody fills costs 1 loyalty.
- **A counter ask comes at End Day, not as a counter event.** On an open day with customers, the chance is 0.15. The
  store keeps at most 3 open asks. The product is a booster box, an ETB, or a booster bundle of one of the 10 newest sets.
- **The votes follow the newest sets.** The weight of a set is 0.82 to the power of its rank among the 24 newest sets
  with loose packs, times a random 0.7 to 1.3 for each day. A write-in set has 0.35 of that weight. 60% of a day's
  customers vote.
- **Room checks come first.** A move to the back room or the unit checks the space of the whole selection before
  anything moves. A move to the floor skips a case and a known fake. Items that do not fit come home, and the log says so.
- **The pack display without a back room.** Packs that do not fit on the display go on the shelf when it has room.
  The rest come back to the player, the same as a break on the shelf.
- **The Collection screen** holds the PC, the master sets, the showcase, and the bulk.
- **The review pass (2026-12-12)** added these changes:
  - The shelf picture folds to one line ("Shelf 1/40 · Packs 12/150 · Cases 6/40"), so the store list starts near the
    top. A tap opens the grids, and the game remembers the choice.
  - The Where it is box comes right under the title of a detail screen. Its lines are Owner, Activity, and Price.
  - The Move sheet marks each choice with a radio circle and says "From: Home". With one open choice, the sheet picks it.
  - A change of $0.00 shows nothing on a row. A stack row adds up the change of each item in it.
  - The space row names its place ("Home space", "Unit space", "Back room space") and shows the market value there.
  - One name for each place on every screen: Home, Store floor, Store back room, Unit, Pack display.
  - The poll marks the leader (LEADING, or WON when it ended) with its share of the votes. Orange marks only a top-2 set
    that is not out. While a poll runs, the screen says the day it ends, in place of a grey button.
  - The hub chips for Listed and On the way open Home, where those items are.
  - A known-fake case cannot split. A counter ask sells only on an open day, so the sale is in the day's record.

## As built: set sections everywhere (2026-12-13)

AJ said on 2026-12-13: "What shows here should be sortable and be in the collapsible set name sections." Then: "The
collapsible lists should apply literally everywhere."

- **Two helpers** in `Support/SetSections.swift`. `SetSections` is for a scroll view: sets with a header that folds, and
  "Collapse all". `SetListSections` is for a `List` or a `Form`: one `Section` for each set. Both group the items in one
  pass (`SetLibrary.grouped`, newest set first), and the rows stay lazy. The order of the caller holds inside each set. A
  list of fewer than 3 items has no set header.
- **Inventory.** Every place and every kind groups its stacks by set. In the Store place the sets go inside FLOOR, PACK
  DISPLAY, and BACK ROOM. In Away they go inside each away group. The fold state is kept for each place, kind, and group.
  The list has the id `place.kind`, so a switch of place or kind starts a new list. Without it, the old rows stayed on
  the screen. The search results group by set too.
- **The value sort.** A stack row shows the total of its items, so the "Highest value" sort orders the stacks by that
  total (a fixed listing uses its ask). The PSA 10 sort uses the PSA 10 price of the stack, and the row total breaks a
  tie. The Storage screen shows the value of one item, so it sorts by that number.
- **The search field.** The field stays pinned over the page. Before this change, the header numbers showed through it
  when the page scrolled, and half of a label stayed under the field. The navigation bar of Inventory is now solid.
- Screens with set sections, and screens that do not:

| Screen | Choice |
| --- | --- |
| Inventory (Home, Store, Unit, Away; Sealed, Raw, Slabs, All) and its search | sections |
| Store shelves (Hub/CardStoreView.swift), Stock the shelves sheet | sections (singles, slabs, and sealed in each set) |
| Back room screen, Storage screen | sections (raw cards are one row for each set) |
| Show packing, Your side (trade), Offer trade + cash sheet | sections |
| Trade panel their binder, seller stash, vendor table, vendor trade sheet, vendor sell sheet | sections |
| Collection lots (cherry-pick, trade, eBay lot sheet card list and full list) | sections |
| Sell sheet, Grade sheet, Consign sheet, Auction consign sheet | sections |
| Shop buy-ins, Saved for you, Sell to the shop, Shop swap, Camp haul, Vending restock, Keep it sealed | sections |
| Auctions (own auctions, at the houses, your bids, eBay lots, each house) | sections |
| Stream pick sheet and Go live bring list | sections |
| PC, display case (grid, and the cards that can go in), pawn shop | sections |
| Collector offer preview, counter trade-in cards | sections (header only from 3 items) |
| Move sheet, Lot sheet | no list of items (the Move sheet lists places) |
| Rip pack cards, grade reveal, eBay lot photo grid | no sections: one pack is one set, and the reveal and the photo grid are not lists |
| Master sets list | already one row for each set |
