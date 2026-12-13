# 69b. UI audit: the build plan and handoff

AJ said on 2026-12-12: "Implement ALL of them." This file tells the next session how to build the six phases of
docs/69-ui-audit.md. Read docs/69-ui-audit.md first: it is the spec.

## The state when this file was written (2026-12-12)

- Run A (phases 1 and 2) was running in a background agent when the session ended. Before you start, check what it
  finished:
  - Run `git log --oneline -15` and look for commits about the Inbox, badges, and the hub layout.
  - Run `git status` to find any work that was not committed.
  - Run `grep -n "inboxItems\|case inbox" -r app/PokeVendor` to see how far the Inbox got.
- Uncommitted work from that agent can be half done. Build it and test it before you keep it. If it does not build,
  ask AJ before you delete it.

## Tools

These scripts are in `tools/dev/`. They use the iPhone 18 Pro simulator `71A78071-D59E-49CF-A140-8E99A26A87C6`.

- `tools/dev/build.sh` builds Debug. Add `gen` after you add a new .swift file, so that it runs xcodegen first. It
  prints the errors and the warning count. The build must have 0 warnings.
- `tools/dev/test.sh` runs the game tests (`-test`). It prints `TEST OK: N checks` or the `TEST FAIL:` lines, and it
  exits non-zero on a fail. "APP EXITED" means a crash. Read the faulting thread of the newest
  `~/Library/Logs/DiagnosticReports/PokeVendor-*.ips`.
- Some old checks fail at random, about once in 5 runs: the weather odds, the e-scooter drops, and the booked show. Run
  the tests again before you blame your change. A fail that repeats is real.
- `tools/dev/shot.sh <name> <launch args>` writes `/tmp/pokevendor-shots/<name>.png`.
  - Useful arguments: `-uifx rich`, `-uifx store`, `-uiroute <name>` (see `Hub/UIFixtures.swift`, `route`),
    `-inventoryPlace Store`, `-walletStore`, and `-uifx store -uishow counter -scene twoItems`.
  - Before a hub shot, delete the save: `rm -f "$(xcrun simctl get_app_container
    71A78071-D59E-49CF-A140-8E99A26A87C6 com.ajholloway.pokevendor data)/Library/Application Support/game.json"`.
- The UI walker: `tools/ui-walk/run.sh -o <id-prefix>` walks some rows. The full walk takes about an hour.
  - A new sheet, route, or dialog needs a recipe in `tools/ui-walk/build_checklist.py`. Then run that script.
  - Only one process can use the simulator at a time.

## Rules (AJ's, all hard)

- Write every comment, doc, and commit message in Simplified Technical English. Identifiers stay as they are.
- Commit straight to main and push. Never commit unless the build has 0 warnings and `test.sh` says TEST OK.
- The exclusivity trap: never read `store.x` (or a computed GameStore property that reads `data`) inside an expression
  that writes `store.data.y`. Read the value into a local first.
- View performance:
  - Never build a model object in a view init.
  - Never scan the whole collection for each row or each day.
  - Make every long list lazy.
- A new button that opens a page or a cover must be a `ZoomButton` or a `ZoomLink`.
- No sounds. Use haptics only. Never flash the full screen white. Make every tap target 44 pt or more (`.tapTarget()`).
- A new Codable field on a saved type must be Optional.
- Add a game test for each rule that moves money or items, or that decides what the Inbox lists.
- Before AJ sees a change, verify it with the simulator and screenshots. Do not ask AJ to check on the phone.
- When a phase is done, add an "As built" note for it to docs/69-ui-audit.md.

## The phases

### Run A: phases 1 and 2 (check first: it can be done or half done)

**Phase 1. One Inbox, and badges that mean action.**

- Add an Inbox screen (a new `AppRoute`). It replaces the Messages quick tile as "Inbox".
- One model function, `GameStore.inboxItems`, builds the list with one scan. The Inbox, the badges, and End Day all use
  it.
- Show each item with its deadline and a button that acts on it. When the action needs a screen, use a `ZoomLink` to
  the exact place.
- The sections, with the code that already knows each one:
  - eBay Best Offers (`pendingBestOffers`, `Model/Offers.swift`) and Facebook offers (`pendingFBOffers`). Move the
    two boxes from the bottom of the hub (`HubView.swift`, about lines 70-77 and 891) into the Inbox.
  - Messages.
  - Favors and callouts.
  - Store work: special orders, holds, product asks (`ProductAsk`, `Model/SetPoll.swift`), pull box pickups that are
    due (`Pull.nextDay`, `Model/PullBoxes.swift`), and the end of the set poll.
  - Listings that end within 2 days: fixed listings, the player's own eBay auctions (`listingExpired`,
    `GameStore.swift`), and lot listings (`Model/Lots.swift`).
  - The next card show while its booking is open (`CardShow.lastBookingDay`, `CalendarView.swift`). Add a Book
    button.
  - Items sold from the storage unit that must ship (`.shipFromStorage(due:)`).
  - Grading bills that PSA holds.
- Badges:
  - The Inbox tile shows the count of items.
  - The Store tile shows the count of store work items.
  - Each tab of the store screen (`Hub/CardStoreView.swift`) gets a count where it has work: Today shows orders, holds,
    and pulls. Buying shows asks. Staff shows candidates.
  - A badge clears when the player handles the item.
- End Day shows "N waiting" for the must-answer items. A tap on the count opens the Inbox. Do not block End Day.
- Add an offer alert ("2 offers wait") that opens the Inbox.
- Tests: `inboxItems` lists an offer, a store ask, a listing that ends soon, and an item to ship from the unit.
  Handling one item removes it.

**Phase 2. The hub layout (`Hub/HubView.swift`, `Hub/HubOverview.swift`).**

- Replace the sideways quick-tile row with a 4-column grid that wraps and shows every unlocked tile. Put the daily tiles
  first: Inbox, Go, Store, Buy, and Bills.
- Show at most 3 alert rows, then a "+N more" row. Put must-answer alerts first. Move weather and traffic into the
  header line. Make the shipping-supplies alert one line with an "Order supplies" button.
- Keep the money tiles from docs/68 as they are. Put the tile grid near the top.

### Run B: phases 3 and 4

**Phase 3. Features in their homes (docs/69, problem 4).**

- Add an **Upgrades** tile to the hub grid, with an "N affordable" badge. Keep the Settings link.
- Show restock alerts with the Upgrades tile, not only in Settings.
- Show the first **Vending machine** and the first **Rented space** as hub tiles before the player has one, with a
  short "what it is" line. Take them out of Settings, or keep a link there too.
- Put **Getting around** at the top of the Go screen with its state, for example "Used car · insurance due day 31".
  Keep a short link in Finances.
- Add rows on the store tabs:
  - On Buying, a set poll row with its state ("Poll open · ends day 7 · Delta Reign leads") and the asks.
  - Store events on the Setup tab, beside the play tables.
  - A Marketing row on the Today tab.
  - Keep the Inventory shortcuts.
- A store owner with no day job gets a "Job" row ("No day job · Apply") so the job board and the delivery side job stay
  reachable (`HubView.swift`, about line 856).
- The wages alert opens Finances on the Store side (`WalletView` `business = true`). Add a "Move money in" button.

**Phase 4. Act where the need is (problems 5 and 8, and the quick wins).**

Replace each "go to X" text with a button that acts or opens the exact place:

- Auctions, Selling: "Open the item and tap Auction". Add a Consign button with a multi-select of the items that
  qualify.
- Rented space: "Go to Cardboard Castle to sign up". Add a "Go to Cardboard Castle · N min" button.
- Collection, Showcase: "the store showcase is on the store's Setup tab". Add a button that opens it.
- The pack summary: "Use the Add button below". Add a primary button, "Add N to master set".
- The show summary: "End the day from the hub". Name the button for what it does.
- Calendar, next card show: "NO TABLE". Show "Book by <day>" or "Booking closed", and add a Book button.
- Distributor: give the grey Apply button a reason line, and show the application state on the Buy row.
- Storage: move "TO SHIP" to the top, with "Ship by day N" and a "Drive and ship now" button.
- Listing badges show "2d left", and "Ending soon" under one day.
- The counter patience dots get a label ("Patience 3 of 3"). Quick shift gets a plain reason.
- In the Sell sheet, move "List 3" to a bottom button that shows the net total ("List 3 items · net $X").
- In Go, every store row gets the same trailing button ("Go" or "Shop").

### Run C: phases 5 and 6

**Phase 5. Density (problems 6 and 7).**

- Inventory rows:
  - Use two lines: the name, then the set and condition, with the status badge.
  - Label the price "Ask" or "Mkt".
  - Move the PSA 9 and PSA 10 prices to the detail screen and to a "Grade candidates" filter.
- Item detail:
  - Add a fixed action row under the title: Sell, Move, Grade or Open, and Auction.
  - Hide the price-change line when the change is zero.
  - Label the two prices "Your ask" and "Market".
- Case rows get an "Open" button that shows the lost premium ("Open · loses $597").
- Show setup:
  - Put one summary line above the pinned buttons ("Opens 10:03 AM · setup 63 min · storage stop +35 min").
  - Move Payment and Helper into a "Table options" sheet.
- Trade panel: open "Your side" by default when the trader wants cards. Add bottom padding on every screen with a
  pinned footer, so the last control is not clipped.
- Staff tab: cut the opening paragraph to one line, and put the rest behind "How staff work".
- At large text, the store tabs use a strip that scrolls, not a menu. Fix the "Al…" staff day chip.

**Phase 6. Names and duplicates (problems 9 and 10).**

- Rename the three showcases: "Display case" (Collection), "Rented case" (rentals), and "Store case" (the store
  Setup tab).
- Use one "Pay from" control everywhere: Cash, Card, and "Card first when cash is short". It replaces "Pay with card",
  "Graders charge", "Card covers bills", and the unlabeled show vendor control. Keep the save fields as they are.
- Make Buy → Local and Go use one shared store list, so the traffic and the trip times match. Use one wording for the
  same events in Today and Go.
- Set the payment policy in one place, and show it read-only in the other.

## When all the phases are done

- Run the full UI walker (`tools/ui-walk/run.sh`) and look at the hub, Inbox, Store, Inventory, Go, and show
  screenshots.
- Ask a reviewer for a code review of the whole change.
- Install on AJ's iPhone when AJ asks:
  1. Build: `xcodebuild -project app/PokeVendor.xcodeproj -scheme PokeVendor -configuration Debug -destination
     'generic/platform=iOS' -derivedDataPath app/build -allowProvisioningUpdates build`
  2. Install: `xcrun devicectl device install app --device 00008150-0001313421F0401C
     app/build/Build/Products/Debug-iphoneos/PokeVendor.app`
  3. Launch it with `xcrun devicectl device process launch`.
