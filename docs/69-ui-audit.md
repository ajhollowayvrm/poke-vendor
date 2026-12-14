# 69. UI audit: reading the screens and acting on them

**Status: audit (2026-12-12). Phases 1 to 6 are built (see "As built" at the end).** AJ said on 2026-12-12: "I need you to audit every screen over ease of
discerning information and acting on it. We have a LOT of stuff you can do and so much of it is buried." AJ also asked
to compare the game with mobile game design principles.

## How the audit ran

- The UI walker took 228 of 242 screens (`tools/ui-walk/out/2026-12-12_171452/screens/`).
- A code read mapped every action, its tap path from the hub, and its deadlines.
- A web search gave 18 sourced principles: Apple HIG (layout, games, tab bars, notifications, feedback, alerts,
  onboarding), Celia Hodent, NN/g progressive disclosure, thumb-reach studies, and the Football Manager 26 and 27 UI notes.
  The audit questions are in the section "The principles".
- Three screen reviews scored the screens against the principles. Each reviewer read 24 to 36 screens in full and skimmed
  the rest. The main claims below were checked in the code.

## The score

| Principle | Score | The short reason |
|---|---|---|
| 1. Most important first | Partial | Alerts push the money tiles down. Show setup hides its open time. |
| 2. Low memory load | Partial | Sell sheet has no net price. Rows show prices with no label. |
| 3. Legible, not color alone | Partial | Unlabeled patience dots and price pills. Many dim grey lines. |
| 4. Summary tiles | Partial | The money tiles are good. Store, upgrades, and jobs have no tile. |
| 5. Few visible top sections | **Fail** | The quick-tile row scrolls sideways and shows about 4.5 of up to 12 tiles. |
| 6. Thumb reach | Partial | End Day and the counter buttons are low. "List 3" and "Go live" are top-right. |
| 7. Few steps | Partial | Restock alerts and the first vending machine take 3 taps through Settings. |
| 8. No hidden areas | Partial | Good empty states in Inventory. Grey buttons with no reason (distributor Apply). |
| 9. One inbox | **Fail** | Offers, messages, favors, callouts, store asks, orders, holds, pulls, and deadlines live in 6+ places. |
| 10. Block only for must-answer | Partial | End Day does not say how many items wait. |
| 11. Badges mean action | **Fail** | The Store tile and its tabs have no badge. Listing ends, pull pickups, and show bookings give no signal. |
| 12. Passive status | Partial | Supply counts and weather share the alert block with must-answer items. |
| 13. Two levels at most | Partial | The poll, consignment, master sets, and showcase rent are 3 or more levels deep. |
| 14. Teach at unlock | Partial | Good help text, but the player cannot find it again. |
| 15. Only the data for this task | **Fail** | Inventory rows carry six lines. The Staff tab opens with a paragraph. |
| 16. Act where the need is | **Fail** | Many screens say "go to X" or "use the button below" in text, with no button. |
| 17. Say why | Partial | Most buttons say why. Apply, "NO TABLE", and Quick shift do not. |
| 18. Confirm only what cannot be undone | Pass | Confirmations are rare and use verbs. |

## The problems, ranked

The rank is how often the player meets the problem, times what it costs them.

1. **No single list of what needs you.** The game knows each deadline, but it shows them in many places, and some in no
   place:
   - eBay and Facebook offers sit at the bottom of the hub with no alert (`HubView.swift:77`, `:891`).
   - Messages, favors, callouts, and offers are four inboxes.
   - Store orders, holds, product asks, pull pickups, and the poll end give no signal on the Store tile.
   - Listing ends, the card show booking, and an item to ship from the unit give no signal.

   Fix: an **Inbox** in place of the Messages tile. It has one section for each kind of item, each with its deadline and
   an act-in-place button. The tile badge counts the items. End Day shows "N waiting".
2. **The hub hides its own actions.** The quick-tile row scrolls sideways (`HubOverview.swift:82`), so Auctions,
   Vending, Rented, Goals, and Activity are off-screen. The tiles and the Followers and Reputation tiles are below the
   fold. Fix: a 4-column tile grid that wraps, with the daily tiles first. Alerts get a cap of 3 rows and a "+N more"
   row.
3. **The Store has no "needs you" signal.** The Store tile and its tabs (Today, Shelves, Buying, Staff, Setup) have no
   badge. Fix: a badge on each tab (Buying: asks, holds, orders; Shelves: empty shelves; Staff: candidates), and their
   total on the Store tile.
4. **Features live in the wrong home.**
   - Upgrades and restock alerts are behind the Settings gear. The first vending machine and the first rented space are
     there too.
   - Getting around (the car, the bus) is in Finances, not in Go.
   - The set poll and asks are only in Inventory, not on the Store.
   - Store events are on the Staff tab, and their tables are on Setup. Marketing is only on Store numbers.
   - A store owner with no day job cannot reach the job board or the delivery side job (`HubView.swift:856`).

   Fix: an Upgrades tile with an "N affordable" badge. Getting around at the top of Go. Poll, events, and marketing as
   rows on the Store tabs. A "Job" row for a store owner with no job.
5. **Text tells the player to go somewhere, with no button.**
   - "Open the item and tap Auction" (Auctions).
   - "Go to Cardboard Castle to sign up" (Rented space).
   - "The store showcase is on the store's Setup tab" (Collection).
   - "Use the Add button below" with no Add button (the pack summary).
   - "End the day from the hub" (the show summary).

   The wages alert also opens the Personal side of Finances, but the fix is on the Store side. Fix: a button in each place
   that does the action or opens the exact place.
6. **Item detail and Inventory rows show too much, and act too little.**
   - A raw row has six lines and an unlabeled price.
   - The item detail shows only Move above the fold. Sell, Grade, Open, and Auction are lower down.

   Fix: two-line rows with "Ask" or "Mkt" on the price. Move the PSA 9 and 10 ladder to the detail and a "Grade
   candidates" filter. A fixed action row under the detail title.
7. **Show setup and the trade panel hide key controls.**
   - The open time and the storage stop sit under the pinned buttons.
   - "Your side" of a trade is collapsed, and the bottom bar clips the last control.

   Fix: a summary line above the buttons, "Your side" open by default, and bottom padding on every pinned-footer screen.
8. **Deadlines with no reason and no action.**
   - "NO TABLE" on the next card show gives no booking date and no Book button.
   - The distributor Apply button is grey with no reason.
   - "TO SHIP" is the 4th card on Storage, although it costs a refund and rating when late.

   Fix: put the reason and the action on the card, and put a penalty item first.
9. **Consignment and cases are one item at a time, through hidden paths.**
   - Auction-house consignment works only from one item's detail.
   - To open one case, the player must long-press its row.

   Fix: a Consign button on the Auctions screen with a multi-select of the items that qualify, and an Open button on each
   case row.
10. **Names and duplicates confuse.**
    - "Showcase" names three things.
    - Pay-from controls use five names.
    - Buy → Local and Go list the same stores with different trip times and traffic.
    - Today and Go word the same events in two ways.

    Fix: one name for each thing ("Display case", "Rented case", "Store case"), one "Pay from" control, and one shared
    store list.

## What already works

- Buttons that cannot act say why, in most places ("Empty the unit first", "Pick at least one item").
- Confirmations are rare and name the action ("Open all cases", "Move to bulk", the reset).
- Empty states in Inventory, Collection, and the poll say why they are empty and what to do.
- The new counter scenes and the Move sheet keep the decision and the action on one screen.

## Recommended build order

1. **The Inbox and the badges:** problems 1 and 3, the End Day count, and the listing, pull, and show deadlines. This
   is the largest gain. The game already knows every deadline.
2. **The hub layout:** problem 2, with the tile grid and the alert rules.
3. **Features in their homes:** problem 4.
4. **Act where the need is:** problems 5 and 8, about a dozen small changes.
5. **Density:** problems 6 and 7.
6. **Names and duplicates:** problems 9 and 10.

## Quick wins (each a small change)

- Shorten the shipping alert to one line with an "Order supplies" button.
- Add "Add N to master set" as the main button of the pack summary.
- Show "Book by <day>" and a Book button on the next card show card.
- Add a reason line under the distributor Apply button.
- Add "2d left" to every listing badge, and "Ending soon" under one day.
- Label the counter patience dots ("Patience 3 of 3").
- Move "List 3" to a bottom button with the net total ("List 3 items · net $X").
- Give every store row in Go the same trailing button ("Go" or "Shop").

## The principles

The 18 audit questions and their sources are in the audit notes. In short:

- **A. Information hierarchy:** most important first, low memory load, legible and not color alone, summary tiles.
- **B. Navigation and reach:** few visible top sections, thumb reach, few steps, no hidden areas.
- **C. Time-sensitive work:** one inbox, block only for must-answer items, badges mean action, passive status.
- **D. Disclosure and discovery:** two levels at most, teach at unlock.
- **E. Acting in context:** only the data for this task, act where the need is.
- **F. Feedback:** say why, confirm only what cannot be undone.

Key sources:

- https://developer.apple.com/design/human-interface-guidelines/layout
- https://developer.apple.com/design/human-interface-guidelines/tab-bars
- https://developer.apple.com/design/human-interface-guidelines/notifications
- https://developer.apple.com/design/human-interface-guidelines/feedback
- https://developer.apple.com/app-store/onboarding-for-games/
- https://www.nngroup.com/articles/progressive-disclosure/
- https://www.footballmanager.com/features/total-football-total-control-fm26s-reimagined-user-interface
- https://www.gamedeveloper.com/design/understanding-smart-ui-design

## As built: phases 1 and 2 (2026-12-12)

### Phase 1: the Inbox and the badges

- `GameStore.inboxItems()` (Model/Inbox.swift) is the one list. It makes one pass for each source. `inboxSummary` counts
  the items for the badges. The hub tile, the Inbox screen, the store tabs, and the End Day count all read it.
- The Inbox screen (`AppRoute.inbox`, Hub/InboxView.swift) has these sections: Offers, Messages, Favors and callouts,
  To ship, Bills, Your store, Listings that end soon, and Card shows. Each item has its deadline ("today", "tomorrow",
  "by day 5") and a button. Offers, messages, favors, held PSA bills, show booking, and lot take-down work in place.
  The other items open the exact screen with a `ZoomLink`.
- The hub no longer has its own offer boxes. The Inbox tile replaced the Messages tile. The Messages screen stays: the
  Inbox links to it for the reputation box and the earlier messages.
- The alerts keep their rows. A new alert "N offers wait" opens the Inbox. The messages alert opens the Inbox too.
- The Inbox tile badge is the count of all items. The Store tile badge is the count of store work. The Today and
  Buying tabs of the store screen show a count. End Day shows "N waiting" for the items that need an answer. It opens
  the Inbox and never blocks End Day.

Where it differs from the spec, and why:

- A special order that the player can already fill is not in the list, because End Day fills it.
- A hold or a pull pickup shows only when it is due within 1 day. A poll shows only for its last 2 days.
- A listing shows only when it ends within 2 days. The list has one row for each end day, so one multi-listing does
  not fill the Inbox. An auction ends after its last night, so its last day is `auctionEndDay - 1`.
- The next card show shows only when its booking closes within 7 days. A show that is far away would keep a badge on
  for weeks, and a badge must mean action.
- The Staff tab badge counts the week's candidates, and only when the store has no staff. A store always has
  candidates, so a badge on every store would mean nothing.
- The Buying tab has a new row "N counter asks" that opens the set poll. The asks are not on the Buying tab yet
  (phase 3 moves them).
- Counters that wait for a buyer show in the Inbox under "Waiting on buyers". They are not in the count.
- Opportunities and the Callouts "tonight" rows stay as alerts only.

### Phase 2: the hub layout

- The quick tiles are a grid of 4 columns that wraps (2 columns at accessibility text). The daily tiles come first:
  Inbox, Go, Store (when the player has one), Buy, and Bills. A player with no store sees the Store tile after them.
- The tile grid sits under the alerts and above the money tiles. The money tiles from docs/68 did not change.
- The alert block shows 3 rows. "+N more" opens the rest, and "Show fewer" closes them. Orange alerts (a consequence
  today) come first.
- The shipping-supplies alert is now one status line with an "Order supplies" button, below the alerts. It is not in
  the alert count. Weather and traffic were already in the header line, so they did not move.
- The button opens the Supplies screen. It does not order in place, because the order needs a choice of items.

## As built: phase 3, features in their homes (2026-12-12)

- The hub grid has an Upgrades tile. Its badge counts the upgrades that the player can buy with cash
  (`GameStore.upgradesAffordable`). It does not count a buy that the credit card would pay, because then every upgrade
  would count and the badge would mean nothing. The Settings link to Upgrades stays.
- The Upgrades screen shows "N you can buy now" and the Restock alerts box at the top. The box was in the Buying
  section, far down the page.
- The Vending and Rented tiles show before the first machine and before the first rental, with a line under the title
  ("Vend packs", "Rent a table"). When one of them has a line, every tile in the grid is 78 pt high, so the rows stay
  even. The Settings links stay too.
- Go shows a "Getting around" row under its header. It reads `GameStore.gettingAroundLine`, for example "Used car ·
  insurance due day 32". The row opens the Getting around screen. The Finances link stays.
- The Buying tab of the store has the set poll row (`SetPollRow`). It shows "Poll open · ends day 7 · Delta Reign
  leads" and one line for each ask with its days left. It replaces the "N counter asks" row of phase 1. The Inventory
  Store place uses the same row, so it shows the same text.
- The Events box moved from the Staff tab to the Setup tab, under the fixtures (the play tables are fixtures).
- The Today tab has a Marketing row. It opens a new route, `AppRoute.marketing` (`MarketingView`), which shows the
  Marketing box alone. Before, the box was in the middle of the Store numbers screen.
- A store owner with no day job sees a row "No day job · Apply" in the Today box of the hub. It opens the job board.
- The wages alert opens `AppRoute.walletStore`, which is Finances on the Store side. A box at the top says what is
  missing and has a "Move money in · $X" button. It moves only the missing wages (`moveWagesToBusiness`). If the
  player's own cash is less, it moves what the player has. `GameStore.wagesShortfall` is the one rule for the alert and
  the box.
- New walker rows: `route-marketing` and `route-walletStore`. New fixture state: `-uistate nowages`. New fixture
  route: `setPoll:store`. The walker files `docs/ui-screens.md`, `checklist.json`, and `counts.json` are regenerated.

Where it differs from the spec, and why:

- The first Vending and Rented tiles show for every player, from the start. The spec says "before the player has one".
  No unlock rule hides them in the game, so the tile has no reason to wait.
- The Marketing row opens a new screen. The spec says "a Marketing row". A screen with only the Marketing box is the
  exact place.

## As built: phase 4, act where the need is (2026-12-12)

- Auctions, Selling: a "Consign items" button opens `AuctionConsignManySheet`. The sheet has one house, one reserve, and a
  multi-select of the slabs and sealed items that the house takes (`auctionCandidates`). The bottom button says "Send N to
  <house> · shipping $X". `consignManyToAuction` sends them and stops when the player cannot pay a shipping fee.
- Rented space: a "Go to <host> · N min" button starts the store trip and opens the store run, where the sign-up box is
  (`rentNeedsTrip` is the one rule). The old "Go to X to sign up" text hides while the button shows.
- Collection, Showcase: with a store, an "Open the store's Setup tab" button sets the store tab and opens the store.
- Pack summary: "Add N to master set" is the primary button. It sits under the new cards, not under the hits. The new-card
  list shows the dearest 4 and "+ N more", or the button would fall below the card.
- Show summary: the text says what happens, and the button says "Head home for the night" on day 1 of a two-day show.
  It does not end the day, because End Day has the night curtain and belongs to the hub.
- Calendar: the next show tag says "Book by Jan 2" or "Booking closed". A Book button sits under the box. With no vendor
  kit, it says so and opens the show, where the kit is for sale.
- Distributor: the Apply button has a reason line (`distributorApplyBlock`). The Buy row shows the application state
  (`distributorApplicationLine`).
- Storage: "To ship" is the first box. It shows "ship by day N" and a "Drive and ship now" button (`driveAndShip`).
- Listing badges show "3D LEFT", and "ENDING SOON" on the last day (`ItemStatus.tag(today:)`, and the placement tag).
  The plain `tag` did not change, because the stack key reads it.
- Counter: the patience dots have the text "Patience 3 of 3". Quick shift has a plain reason (`quickShiftBlock`).
- Sell sheet: the list button moved to a bottom bar: "List 3 items · net $X". The net is before what the player paid.
- Go: every store row ends with a button: Shop for a game shop, Go for any other store. A club row also has Join.
- Game tests: `uiActions`. Walker rows: `route-collection-showcase-store`, `route-storage-shiporder`, `sheet-AuctionsView`.

Where it differs from the spec: the show summary has no End Day button (see above). The Book button on the calendar
needs the vendor kit, so without it the button opens the show screen.

## As built: Inbox counts and alerts (2026-12-12, AJ)

- `InboxSummary` makes the words for all counts: the Inbox header ("N must answer · M total"), the End Day chip ("N must
  answer"), the tile badge, and the hub alert. The tile badge is the must-answer count in orange. With none to answer, it
  shows the total in a muted color.
- The hub alerts for offers, messages, callouts, Rip & Ship orders, special orders, and holds are gone. The Inbox lists
  all of them. One alert replaces them: "N in your Inbox · K must answer". It is orange when an item ends today, and
  cyan if not. A tap opens the Inbox.
- The Staff tab badge rule stays (it shows only when the store has no staff), as AJ accepted.

## As built: badges that clear when handled (2026-12-12, Run C)

- The Upgrades tile badge counts only the upgrades that became affordable since the player last opened the Upgrades
  screen. `GameData.upgradesSeen` (Optional, `[String]`) holds the keys that cash could pay at the last visit.
  `upgradesAffordableKeys` makes the keys (an upgrade raw value, "vendorKit", and "centering<level>").
  `upgradesNew` is the badge. `markUpgradesSeen()` records the state. The Upgrades screen calls it on appear. A new run
  and a load of an old save (with no field) call it too, so a new player sees no badge. The Upgrades screen header
  still shows the total ("N you can buy now").
- The hub alert "N in your Inbox · K must answer" shows only when K is above 0. The Inbox tile badge still shows the
  total in a muted color. (`InboxSummary.alertText` is nil when `mustAnswer` is 0.)
- Game tests: `uiHomes` (new cash sets the badge, a visit clears it, a new run starts at 0) and `inbox` (no alert with
  nothing to answer).

## As built: phase 5, density (2026-12-12, Run C)

- Inventory rows: a card row has two lines. Line 1 is the name and the variant (for example "RH Master Ball"). Line 2 is
  the wear, then the set, with the status badge beside it, or under it when the line is too narrow. The PSA 9 and PSA 10
  line is gone from the row (it stays on the detail screen). The price has a label: "MKT" (the market price) or "ASK"
  (the fixed listing price, when the card or product is listed at a fixed price).
- New filter "Grade candidates" in the filter menu. A candidate is a raw card with no status that is not a known fake,
  and whose PSA 10 price is at least 3 times its price now and at least $50 above it (`OwnedCard.isGradeCandidate`).
- Item detail: an action row under the title. A card has Sell (or List in the unit), Move, Grade (raw), and Auction (a
  slab worth the auction minimum). A sealed item has Sell (or List), Move, Open (a case) or Rip, and Auction. The tiles
  at the bottom stay. The Prices box has "MARKET" and, for a listing at a fixed price, "YOUR ASK". The price line of the
  "Where it is" box hides when the change is zero.
- Case rows have an "Open · loses $597" button (`caseOpenLabel`). It says "adds" when opening gains value. It takes the
  same first step as the Open box of the case detail (`caseOpenStep`: the split sheet for a back-room case, a
  confirmation when the premium is large, or an open at once). A listed, sold, or away case has no button.
  `caseSeenPremium` is the one premium rule for the row, the button, and the detail box.
- Show setup: one line above the pinned buttons: "Opens 10:11 AM · setup 34 min · storage stop +37 min". The setup
  line of the load box now shows only the turnout. Payment and Helper moved into a "Table options" sheet. A row shows the
  current choices ("Payment: Cash and card · Helper: None") and opens the sheet.
- Trade panel: "Your side" starts collapsed. AJ changed this on 2026-12-13, after a play test on the phone. Every screen with
  a pinned footer (show table, show setup, goods detail, record episode, sell sheet) has a 24 pt scroll margin at the
  bottom (`contentMargins`), so the last control is not under the footer.
- Staff tab: one line at the top ("Staff work their days and sell at your price."). The full text is behind "How
  staff work". The day chips and the part menu ("All day") have separate lines, so the menu label never cuts off.
- At accessibility text sizes, the store tabs are a strip that scrolls, with the counts in the labels. The balance line
  ("Business $3,000.00 / You $58,580.00") stacks, so an amount does not break in the middle.
- Game test: `uiDensity` (the case button words and first step, a listed case and a unit have no button, the open keeps
  the money paid, and the Grade candidates rule). Walker rows: the Table options sheet, and the case row confirmation.

Where it differs from the spec, and why:

- "Fixed" action row: it sits under the title and scrolls with the page. A pinned row would take space from the
  detail on a small screen, and the title is at the top already.
- "Your ask" shows only for a listing at a fixed price. An item with no listing has no ask.
- The status badge sits beside line 2 only when it fits. A long badge ("LISTED · EBAY AUCTION · 3D LEFT") moves under
  line 2, so such a row has three lines.
- The rarity code is not on the row. It is on the detail screen.
- A slab has no Grade tile in the new row (a slab can only resubmit, and that tile is at the bottom).

## As built: phase 6, names and duplicates (2026-12-12, Run C)

- The three showcases have three names. "Display case" is the player's case (Collection, the Upgrades item, the card
  tile, the tag, and the show setup toggle). "Rented case" is a rental at a shop (the rental name, the tag, and the
  filter "In your rented case or booth"). "Store case" is the case of the store (the Setup tab fixture, the tag, and
  the Collection switch). Two other things had "display case" in the name, so they changed too: the store fixture
  "Second display case" is now "Second shelf case", and the game shop box "Display case · changes weekly" is now
  "Shop shelf · changes weekly".
- One "Pay from" control: `PayFromPicker(scope:)` (Buy/StoreRunViews.swift). The words of the choices are in
  `PayFromChoice` and are the same everywhere: "Cash", "Business", "Card", and "Card if short". The scope says which
  save field it sets, and the fields did not change:
  - `spend` (stores, shows, the vendor table, the credit card screen): `Settings.payWithCard` and `Settings.cashFirst`.
    Cash is the old Cash mode. Card is the old "Card first". "Card if short" is the old "Cash first" (cash pays what it
    can, and the card pays the rest).
  - `buy` (the Buy screen): `Settings.buyAccount`.
  - `graders` (the credit card screen and the Bills box): `Settings.gradingAccount`.
  It replaces "Pay with" (the show vendor control had no label), "Graders charge", and the "Graders charge the card"
  toggle. `GameStore.setPayFrom`, `payFrom`, and `payFromChoices` are the model side.
- The payment policy is set in Settings only. The table options sheet shows it read-only, with "Change the policy in
  Settings."
- Buy, Local and Go already used one store list (`StoreTripPicker`), so the trip times match. Now they also show one
  traffic line (`GameStore.trafficLine`).
- The Today box and Go use one wording for the same events: `GameStore.showTodayTitle`, `showTodayDetail`,
  `meetTodayTitle`, `meetTodayDetail`, `fleaTodayTitle`, `saleTodayDetail`, `restockTodayDetail`, and
  `machineRestockTodayDetail`. The Today box adds the drive note in the line, and Go shows the trip beside the line.
- Game test: `uiNames` (each choice keeps its old field and its old paying account, and a Business buy takes the money
  from the business account).

Where it differs from the spec, and why:

- The third choice is "Card if short", not "Card first when cash is short". The long words did not fit in a third of the
  screen, and a cut label is worse than a short one. The line under the control says what it does.
- "Card covers bills" was already named "Cash advance" on the credit card screen. It stays as its own toggle. It is not a
  way to pay: it is a fee-based loan for a bill that the cash cannot cover, and it has its own field
  (`CreditCard.coversBills`).
- The three scopes are three fields in one control type, not one field. Buying online can use a business account, and
  stores and shows cannot, and the saved fields stay as they are (AJ's rule).

## As built: review fixes (2026-12-12, Run C)

- A rumor is not an Inbox item. It has no answer and no button.
- The Go buttons that open the store run are `ZoomButton`s (the store trip row and the rental row).
- The Upgrades screen marks its state as seen when it closes. A buy (`buyUpgrade`, `buyCenteringTool`, `buyVendorKit`)
  also marks it, when the player had no new badge before the buy. A buy does not badge what it unlocks.
- The poll row shows on the last 2 days of the poll (`today < endDay` and `endDay - today <= 2`), not after it closes.
- A listing row is one row for each end day and tab. The grading bill text shows what the grading account can spend.
- The hub reads `inboxSummary` one time for each body, and passes it to the alerts, the tiles, and the End Day chip.

## As built: seam review fixes (2026-12-13)

- The Inbox "short" flags follow the End Day order. The rent comes before the loans and the advance, and after the bills, the
  payouts, and the tabs. Each flag reads the account less the rent that the End Day holds (`rentHeldAtEndDay`).
- A hot product on the delivery day asks in the Inbox and on the contracts list before the End Day (`contractHotQuestion`).
- Rows that the player answers on the Business screen have the area `.business`. The Business row of the Today tab shows
  their count, and the Today tab badge adds it.
- The Inbox lists the online listings of store, back room, and unit items that end soon (`online-` rows), and the keep tags
  that end soon (`keep-` rows). Both open the Inventory tab of the item.
- With no store, the NET WORTH card shows the distributor bills and the shop tabs in "You owe" (`WorthParts.ownPayables`,
  `ownTabs`). The cards still add up to the net worth.
- Details: docs/proposals/business-funding.md, "Seam review fixes". Test: `seamFixes`.

## As built: the UI walker config (2026-12-13)

- The full walk found 20 walker problems. Most were rows whose ID has a line number that moved. The expected element of a
  call site now comes from its file and its call text (`EXPECT_SITE` in `tools/ui-walk/build_checklist.py`), not from
  its ID. A key that matches no call site prints "STALE SITE" or "STALE KEY".
- The plug prepay row taps the button by its identifier (`plugPrepay`). The text "Prepay" is also a heading on the page,
  so the first match was not the button.
- The two Break rows expect the dialog title ("Break into"), not the tile named Break. No fixture holds a breakable
  product, so both rows stay as known not reached.
- Known old rows that stay as they are: End the rental, the Hits only rip, the stream picker, League night, Shorts,
  BuyViews, and the case-split rows.

