# PokeVendor: whole-game expansion plan

Date: 2026-12-23. Base commit: `c4f42201` on `main`. This document is a plan. It changes no game code.

How to read it:

- Section 0 gives the discovery results. Sections A to L give the designs.
- Section 1 gives the build order. Section 2 gives the decisions for AJ.
- Appendix 1 gives the constants in `Balance.swift`. Appendix 2 gives the creator-economy constants.
- A "new" constant or file in this plan does not exist yet. All other names are in the code.

## Where the code contradicts the brief

The plan follows the code. These premises in the brief are not correct.

| Brief says | Code shows |
|---|---|
| Pricing singles by hand is the grind | The store has one price factor for all singles (`setSinglesPrice`). The listing sheet has a bulk slider. Per-item typing is optional. The real gap is one factor for all values, and listings that do not follow the market |
| `StoreStaff.swift` may be thin | It has hiring, traits, wages, morale, raises, quits, theft, sick days, schedules, and a manager. Staff sell while the player is away |
| `Flippers.swift` holds the flipper rivals | `Flippers.swift` is market pressure (dumps, heat, MSRP step). The three rival people are in `Rivals.swift` |
| The week has one landmark | Each weekday has a meet (`MeetKind.weekday`). The weekend has the flea market and shows. The store has a Friday tournament and a weekend league |
| Grading is only submit, wait, reveal | It also has tiers for each order, a bulk box, PSA bills, upcharges, resubmits, and a grade finder. The wait has no action |
| Customers have no memory | Contacts have points, opinion, deal memory, standing bonuses, keep tags, pull boxes, and friends |
| Influencer visits to the store are new | `CollabFormat.storeVisit` exists |
| `Balance.swift` holds the balance constants | It holds 79. `extension Balance` blocks in the Model files hold about 2,100 more |
| The repo is about 92k lines | It is 105k lines of Swift |

---

# 0. Discovery

## 0.1 Branch state

`pack-editions` is merged. It went into `main` as a fast-forward at `e151fc30`. `main` has 28 commits after that point. No `pack-editions` branch exists now, local or remote. A merge needs no work.

## 0.2 Classification of each system

FULL: the system does its job. THIN: the system works, and a named part is absent. STUB: a shell only. ABSENT: no code.

No system in the list is a STUB.

| System | Files and main functions | What it does today | Class | What is missing |
|---|---|---|---|---|
| Store and listing prices | `StorePricing.swift` (`shelfPrice`, `listOnline`), `SellGradeSheets.swift` (`SellSheet`), `Upgrades.swift` (`reprice`) | One factor each for singles, sealed, packs. Factor per slab. Showcase price. Clearance at 80%. Bulk slider (70% to 140%) with typed price per stack. TCGplayer repricer goes down only, to 85% | THIN | Price bands. Per-card lock for raw cards. Reprice of eBay listings. Reprice upward |
| Staff | `StoreStaff.swift`, `StoreHours.swift`, `StoreShift.swift`, `QuickShift.swift`, `FloorRunner.swift` | Roles clerk and manager. 4 traits (1 to 5). Wage $13 to $22 an hour (+$4 manager). Morale, raise, quit with notice. Theft, stock count. Schedules by day and half. Maximum 4 | FULL for counter staff | Skill growth. Errand role. Personality. Tenure |
| Store space | `StoreExpansion.swift`, `StoreExtras.swift` | 2 space steps ($2,500, $4,500). Each adds 40 card and 40 sealed slots, and 25% rent. Consignment, expiring credit, sealed buylist | THIN | A third step. `StoreExtras.swift` is not decor |
| Store fixtures | `StoreFixture` in `CardStore.swift`, `StoreUpgrades.swift`, `StoreFloor.swift` | 22 fixtures, $150 to $4,000, about $23,200 in total. 3 floor setups, 2 at a time. Dead stock, morning decisions, rival shops | THIN as a money sink | All purchases end near $30,000. Costs do not grow with income |
| Marketing | `StoreMarketing.swift` | 8 channels, decaying effect, customer-type boosts, weekly report | FULL | Nothing for this plan |
| Store events | `StoreEvents.swift` | Friday tournament, weekend league, prizes, standing | FULL | Nothing for this plan |
| Seasons | `Seasons.swift` | 3 named seasons from raised-cosine bumps. They move sealed demand, singles demand, sealed price, traffic, and flipper pressure | THIN | Calendar rows. Scene pools. A spotlight week. A strong holiday rush (traffic now moves about 5%) |
| Calendar | `GameCalendar.swift`, `Shows.swift` (`calendarEntries`), `CalendarView.swift` | `GameCalendar.swift` is date math only. The rows come from `calendarEntries` | FULL | No weekday summary |
| Weekly events | `Meets.swift`, `FleaMarket.swift`, `LiveAuction.swift` | Mon trade-in night, Tue card auction, Wed trade night, Thu league night, Fri pack night, Sat park swap, Sun trading circle | FULL | Little difference in how days feel at home |
| Goals | `Milestones.swift` | 16 goals on 4 routes. Tier milestones. A full-screen "made it" for a top goal | THIN | Nothing after a goal, and no chapter structure |
| Haggling | `Haggling.swift`, `Shows.swift` (`counter`) | Round numbers, fair band, tells, patience, final offer, deal reputation, stories | FULL | Haggle style is equal for almost all types (patience 1 for flippers, 2 for others) |
| Shop encounters | `ShopEncounters.swift` | 6 encounter kinds at game shop stops, random names | THIN | No memory and no tie to contacts |
| Counter scenes and events | `CounterScenes.swift`, `CounterEvents.swift` | 13 scenes (20% of counter buyers), 10 event kinds (30% of visitors) | FULL | No variants by day, staff, or season |
| Regulars and contacts | `Relationships.swift`, `ContactVisits.swift`, `KeepTags.swift`, `PullBoxes.swift` | Persistent contacts with standing levels | FULL | No visible "how you treated them" effect beyond points |
| Daily scenes | `DailyScenes.swift` | 39 kinds (33 openers, 6 second parts). One each day. 21-day repeat gap | THIN | Only job, account, card, and reputation gates. No use of influencers, staff, or regulars |
| Market pressure | `Flippers.swift` | Flipper pressure, dumps, scalper heat, bans, MSRP step | FULL | Not a rival system |
| Rivals | `Rivals.swift`, `Retail.swift` | 3 flippers. Hostility, credibility, 3 memories. Shelf lines, camp lines, show tables with 5% undercut, resealed stock, callouts | THIN | No competition for collections. No races. No rise or fall |
| Binders | `ThemeBinders.swift`, `PokemonBinders.swift`, `MasterSets.swift` | Set, Pokémon, and 2 theme binders. First completion pays reputation and followers | THIN for themes | More themes. A yield that is not only a number |
| Grading | `GameStore.submit`, `GradingBills.swift`, `PsaBox.swift`, `Resubmit.swift`, `GradeFinder.swift` | 16 tiers at 3 companies. Fee, days, value cap. PSA bills at return. Grade rolls at return | THIN in the wait | No rush after submit. No information before return |
| Costs that grow | `LateGame.swift` | Rent +5% each year. Bookkeeper 1.5% above $25,000 of sales in 4 weeks. Home upkeep | THIN | The store has no cost that grows with its success |
| Sponsors | `Sponsors.swift` | Companies with hidden character, pitches, product deals | FULL | Out of scope |
| Player packs | `PlayerPacks.swift`, `PackRun.swift`, `PackTrust.swift` | Escrow, channels, odds, trust, reviews, refunds, bans | FULL | Co-brand and buyback (plan section 10 Stretch rows) |
| Influencers | `Influencers.swift`, `InfluencerAmbient.swift`, `Collabs.swift`, `FavorLedger.swift`, `Auras.swift` | Roster, ambient loop, collabs, favors, auras, appearances | FULL | A lent card always returns unharmed |

## 0.3 House Rules inventory

The brief asks for the constants in `Balance.swift`. Appendix 1 lists all 79.

That list is not the full tuning surface. About 2,100 more constants are in `extension Balance` blocks, next to their systems. The largest groups are `Callouts.swift` (88), `InfluencerAmbient.swift` (69), `InfluencerCallouts.swift` (59), and `Haggling.swift` (50). Section L selects from all of them.

## 0.4 Record of values

`docs/19-prototype-values.md` is stale. Examples: it gives rent as $1,200, but `Balance.rent` is $1,400. Its meet table does not have the Monday, Tuesday, and Friday meets. It has no creator-economy values. Appendix 2 gives the text to add.

---

# Rules for every phase

- Each new system reads its numbers through `Balance`, so section L can expose them.
- Each phase adds its checks to `VerifyRunner.checks` in `Verify.swift`. A check reads the data that exists, and calls production code.
- **Verify scope (decided 2026-12-23).** The per-phase checks in this plan are a deliberate, scoped exception to the odds-engine-only testing stance from the creator-economy build. They exist because pricing, grading, staff wages, rival invariants, and the economy are where a silent bug moves money or breaks state without crashing. The scope is closed: each phase builds exactly the checks its section names, no more. No phase adds general gameplay, UI, or scene-content tests, and no phase expands a check beyond its section's text. The cost is accepted: these checks will slow each phase relative to the creator-economy build.
- AJ's saves are disposable. Add fields with simple defaults. Write no migration code.
- Never read `data.y` inside a closure that changes `data.x`. Compute first, then write (the exclusivity rule).
- A new navigation button is a `ZoomButton` or a `ZoomLink`. A new long list uses set sections.
- Every surface that sells or trades shows the cost with `CostLine`.

---

# A. Pricing relief

**Goal:** the player sets a pricing rule one time, and prices stay correct.

## Design

A new `PricingDoctrine` value in `GameData` holds one factor for each pair of category and price band.

- Categories: raw singles, slabs, sealed, loose packs.
- Bands by market value: under $5, $5 to $25, $25 to $100, $100 to $500, $500 and up.
- Each channel group has its own factors: in person (store shelf and show table) and online.
- Defaults are equal to today: singles 1.10, sealed 1.00, packs equal to sealed.

**Editor shape.** The full doctrine is 40 factors (4 categories × 5 bands × 2 channel groups). The editor does not show all 40 at once. It opens collapsed on raw singles, in-person. Each other category, and the online channel group, is behind a disclosure group. The acceptance share from the Numbers table shows next to a factor only while its group is open.

The price of an item follows this order. The first rule that applies wins.

1. The showcase price.
2. A locked price on the item.
3. The band factor of the doctrine.
4. Clearance then lowers the result to at most 80% of market. It never raises a price. This is the current rule.

**Locks.** `shelfFactor` exists on `OwnedCard`, and only slabs can set it today. Allow it on raw cards. Add the same field to `SealedItem`. A typed price in `SellSheet` sets a lock on that listing.

**Store shelf.** `shelfPrice` computes the price on each read. Thus the shelf follows the market with no sweep.

**Show table.** The markup picker gets one more choice, "My doctrine". `ShowSession.asking` then uses the band factor.

**Listing sheet.** The default price of each stack comes from the online factors. The slider then scales all unlocked stacks.

**Reprice sweep.** A button on the listings view shows each standing listing where the new price differs by 3% or more. The player sees the count and the total change, then confirms. A sweep keeps `dayListed`. Thus a sweep is not a free relist.

**Weekly sweep.** With a point-of-sale system and a clerk, the player can switch on a Monday sweep. Decided (decision 3): the sweep is off by default. It is the only reprice with no confirm.

## What a sweep must never change

- An item in the PC, a master set, or a showcase.
- A kept item (`isKept`).
- An item with `inMysteryPool`, `inGiveaway`, `inGiveawayPile`, `onHold`, or a grading status.
- A locked price.
- A pre-listed card (section G).
- An eBay auction, and a listing with an open Best Offer.
- An item in a counter hold (`heldItemIDs`).

## Numbers

A store customer pays at most `market × U`, where `U` is uniform on 0.92 to 1.28 (`storeBuyerLimit`). Thus the share that accepts a factor `f` is:

`P(f) = clamp((1.28 − f) / 0.36, 0, 1)`

| Factor | 0.95 | 1.00 | 1.10 | 1.20 | 1.28 |
|---|---|---|---|---|---|
| Customers who accept | 92% | 78% | 50% | 22% | 0% |

The doctrine editor shows this share next to each factor. It uses `packBuyerLimit` for packs, `investorBuyerLimit` for investors, and the sale curves in `rollSale` for online channels.

The brief suggests the pack price curve (`packAppeal`). The plan does not use it. That curve measures expected value against a pack price, and it does not describe a single card.

## Impact

- **Save:** `GameData.pricing`, `SealedItem.shelfFactor`. No break.
- **Reuses:** `shelfPrice`, `rollSale`, `saleCosts`, `tcgLowest`, set sections.
- **Files:** new `Model/PricingDoctrine.swift`, `Hub/PricingViews.swift`, `Verify/PricingChecks.swift`. Changes to `StorePricing.swift`, `Shows.swift`, `SellGradeSheets.swift`, `ShowSetupStage.swift`, `CardStoreView.swift`, `Inventory.swift`, `GameStore.swift`.

## Verify check `pricing`

- Put one item in each case of `ItemStatus`, and one in each protected state. Run a sweep. Assert that no protected item changed.
- For each category and band, assert that the price is the factor times the quoted market.
- Assert that a lock wins, and that clearance never raises a price.
- Run `rollStoreSales` 1,000 times at each factor in `storePrices`. Assert that sales fall when the factor rises.

---

# B. Staff, for real

**Goal:** staff save the player time, and cost real money, but do not make decisions.

The current system is strong. Extend it. Do not replace it.

## Design

**Skill growth.** Each employee gets `daysWorked`. Each 28 worked days, one of `sales` or `knowledge` gains 1, to a maximum of 5. `weekEndMorale` computes the fair wage from the traits. Thus growth raises the fair wage with no new rule. The player must then give a raise or lose morale.

**Loyalty.** An employee with 84 worked days and morale of 80 or more is "loyal". A loyal employee does not steal, and has half the chance of a sick day.

**Runner (new role).** A runner does one errand each day. The player sets the errand list in order.

1. Visit the storage unit and the back room, so their items can move today.
2. Take the grading box to the grader.
3. Do one pickup of an item that the player already paid for.

Wage base: $13 an hour, 4-hour shift. A runner never buys, sells, or prices.

**Personality.** Each employee gets one of 4 tags: talker, expert, hustler, steady. A tag changes staff lines, and adds scene variants (section I). It gives no hidden numbers beyond these:

| Tag | Effect |
|---|---|
| Talker | +1 loyalty each week. 2% fewer sales |
| Expert | Knowledge counts as +1 for reviews |
| Hustler | 3% more sales. A 1-star review is a little more likely |
| Steady | No sick days from low morale |

**Scene presence.** A staff member on duty gets a line in the End Day report about one real event of that day.

**Social or hype role.** Deferred (decision 5). No phase builds it.

## Hard limits

Staff never: haggle for the player, answer a counter scene or an event, accept an offer, set a price or a doctrine, buy a collection, send a grading order that the player did not pack, rip a pack, post on the player's account, or do a collab. The existing buylist (`storeSourcingDay`) stays as it is.

## Numbers

One clerk at $15 for 8 hours costs $120 a day, which is about $3,400 for 28 days. A full team of 4 costs about $13,000 for 28 days.

## Impact

- **Save:** new fields on `Employee`, a new `StaffRole.runner`. No break.
- **Reuses:** `staffDay`, `staffMorning`, `weekEndMorale`, `visitStorage`, `visitBackRoom`, the PSA box.
- **Files:** `StoreStaff.swift`, `StoreHours.swift`, `CardStoreView.swift`, `GameStore.swift`, new `Model/StaffRunner.swift`, new `Verify/StaffChecks.swift`.

## Verify check `staff`

- Run 200 days with each role. Assert that the wage ledger equals the sum of paid hours.
- Assert that no trait goes above 5.
- Assert that no staff action removes or prices a protected item.
- Assert that the runner never adds a ledger entry with negative money, other than wages.

---

# C. Store growth as a money sink

**Goal:** money buys capability and identity for the whole game, and expenses grow with income.

## Design

**Third space step.** "Flagship floor": $12,000, +60 card slots, +60 sealed slots, +35% of base rent.

**Decor theme (one at a time).** A theme costs $3,000. A change costs $3,000 again.

| Theme | More | Fewer |
|---|---|---|
| Vintage parlor | Collectors +8%, slab buyers pay up to 3% more | Kids −8% |
| Play café | Players +8%, event players +15% | Investors −5%, sealed slots −20 |
| Family corner | Kids +10%, loyalty +0.1 each open day | Collectors −8% |

**Capability upgrades.**

| Upgrade | Cost | Capability |
|---|---|---|
| Appointment room | $6,000 | One collection seller by appointment each week, on a day that the player picks |
| Buy counter | $4,000 | A third floor setup slot |
| Event hall (needs play tables) | $15,000 | One large store event each month, with table fees from other vendors |
| Window gallery | $5,000 | Shows one completed theme binder (section I) |

**Operating costs that grow.** `storeOverhead` already charges insurance, utilities, software, and website fees. Add:

- Stock insurance: 0.5% of the market value of stock on the premises, each 28 days.
- Fixture upkeep: 2% of the total fixture cost, each 28 days.

Example with $60,000 of stock and all current fixtures: $300 + $460 = about $760 for 28 days. With all new upgrades also, it is about $1,360.

**Second location.** Out of scope. `CardStoreState` is one optional value. `data.cardStore` appears 276 times in the Model folder. A second store needs each of them to know which store it means. Decided (decision 1).

## Impact

- **Save:** `StoreExtras.theme`, new `StoreFixture` cases, a third value in `spaceCosts`. No break.
- **Reuses:** `buyFixture`, `floorTypeBoost`, `customerMix`, `makeCollectionSeller`, `runStoreEvents`, `storeOverhead`, the lease forecast.
- **Files:** `CardStore.swift`, `StoreExtras.swift`, `StoreExpansion.swift`, `StoreFloor.swift`, `StoreLease.swift` or the file that holds `storeOverhead`, `StoreGrowthViews.swift`, new `Verify/StoreChecks.swift`.

## Verify check `store-growth`

- For each fixture, theme, and space step: buy it in a test world, run 56 days, and assert no crash.
- For each theme, assert that the customer mix adds to 1 and that no share is negative.
- Assert that each added overhead line equals its formula, and that the forecast includes it.

---

# D. Customers as people

**Goal:** a customer behaves in a way that the player can learn and remember.

This is a texture layer. It adds no roster, no screens for strangers, and no relationship meter for them.

## Design

**Haggle style by type.** A new table `VisitorStyle`, one row for each `VisitorType`.

| Type | Patience | Opening offer, share of top | Concession each counter | Trait |
|---|---|---|---|---|
| Flipper | 1 | 0.65 to 0.75 | 0.3 to 0.5 | Never pays over 82% of market (current rule) |
| Kid with parent | 2 | 0.85 to 0.95 | 0.7 to 0.9 | A small budget |
| Grade hunter | 2 | 0.72 to 0.85 | 0.5 to 0.7 | Cares about cut (current rule) |
| Vintage fan | 3 | 0.80 to 0.90 | 0.5 to 0.8 | Walks if rushed |
| Sealed collector | 2 | 0.75 to 0.88 | 0.5 to 0.8 | Buys 2 of a product |
| Player | 2 | 0.80 to 0.92 | 0.6 to 0.9 | Buys for a deck |
| Other types | 2 | 0.72 to 0.90 | 0.5 to 0.9 | Current values |

Today the opening offer is 0.72 to 0.9 and the concession is 0.5 to 0.9 for all. The table keeps the mean near these values.

**Treatment memory for regulars.** A contact keeps the last 3 treatment events: lowball, generous deal, kept item delivered, nothing for them, locked door. On the next visit, the newest event sets the first line, and moves patience by +1 or −1.

**Strangers who return.** A stranger from a generous deal or a good scene has a 20% chance to return as the same name in 7 to 21 days. A second good deal uses the current `promote` function, so they become a contact.

**Ties to other systems.** Marketing, theme, and aura already move the type mix. A talker or expert on duty raises the chance of a good treatment event from a staff sale.

## Impact

- **Save:** `Contact.treatment`, `GameData.returning` (a short list). No break.
- **Reuses:** `VisitorType`, `personalize`, `counter`, `promote`, `Contact.memory`.
- **Files:** `Shows.swift`, `Relationships.swift`, `ShopEncounters.swift`, new `Model/VisitorStyle.swift`, new `Verify/CustomerChecks.swift`.

## Verify check `customers`

- Assert that each `VisitorType` has a style row, with ranges inside 0 to 1.
- Simulate 2,000 haggles for each type through `ShowSession.counter`. Assert that no deal goes over the hidden limit, and that each haggle ends.
- Assert that treatment events stay at 3 or fewer.

---

# E. Flipper rival arcs

**Goal:** the 3 rival flippers compete with the player, and rise or fall because of it.

## Design

**Stature.** Each `Rival` gets `stature` (0 to 1, start 0.5) and a `CareerPhase`. A weekly step moves stature: +0.05 for a win against the player, −0.05 for a loss, and a small seeded drift.

| Stature | Show table | Undercut | Extra action |
|---|---|---|---|
| Under 0.3 | 2 to 3 items | 3% | None |
| 0.3 to 0.7 | 3 to 5 items (current) | 5% (current) | Buyout races |
| Over 0.7 | 5 to 7 items | 8% | Buyout races and card races |

**Buyout race.** A posted garage or estate sale can get a rival mark, shown on the calendar with the rival's name. If the player arrives after the rival's hour, the best 30% of the lot is gone. If the player arrives before it, the rival loses stature.

**Card race.** When a hype market event starts, a rival goes after the card. At the next show, vendor copies of that card sell out 1 hour after the doors.

**Rise and fall.** At stature 0.1, a rival retires, and a new name takes the slot after 28 days. A lost callout already lowers credibility. It also lowers stature by 0.2.

## Shared code and rival code

| Shared with the influencer loop | Rival only |
|---|---|
| `CareerPhase`, seeded `SplitMix64` draws, `WorldNews`, the daily caps of `publishAmbient`, the calendar rows | Stature rules, buyout race, card race, show table, shelf and camp lines |

`publishAmbient` filters events with `inNews`, which takes influencer IDs. Change it to accept a flag "always show", for rival events. Do not add a second news system.

## Meanness limits

- A rival never removes the player's items or money.
- At most 1 rival action against the player in 7 days.
- A rival never acts in the first 28 days.
- Every action has a counter: arrive early, undercut back, or call them out.

## Impact

- **Save:** new fields on `Rival`, `PostedSale.rivalID`. No break.
- **Reuses:** `pickShowRival`, `rememberRival`, receipts, callouts.
- **Files:** `Rivals.swift`, `InfluencerAmbient.swift`, `GarageSales.swift`, `Shows.swift`, `Retail.swift`, new `Verify/RivalChecks.swift`.

## Verify check `rivals`

- Run 400 days with 5 seeds. Assert that stature stays in 0 to 1.
- Assert at most 1 action in any 7 days, and none before day 28.
- Assert that the player's item count and cash do not change from a rival action.
- Assert that 3 rivals exist after each retirement cycle.

---

# F. Weekly rhythm

**Goal:** the player sees at a glance what today is for, with no new chores.

The week is already full. The plan adds no new weekly event.

## Design

**Day header.** The hub shows one line with the landmarks of today and tomorrow, from `calendarEntries`.

| Day | Identity | Already in code |
|---|---|---|
| Monday | Stock day | Distributor, wholesale splits, trade-in night |
| Tuesday | Auction night | Card auction |
| Wednesday | Trade night | Trade night |
| Thursday | Locals night | League night |
| Friday | Tournament and payday | Pack night, store tournament, paycheck |
| Saturday | Market day | Flea market, shows, park swap |
| Sunday | Slow day | Trading circle, flea market, store league |

**Scenes.** Daily scenes and counter scenes get a weekday weight. A kid scene is more likely on Saturday. A tournament rush happens only on Friday. A locals scene is more likely on Thursday.

## Impact

- **Save:** none.
- **Reuses:** `calendarEntries`, the meet table, `DailySceneKind`, `makeScene`.
- **Files:** `HubView.swift`, `DailyScenes.swift`, `CounterScenes.swift`.

## Verify check `rhythm`

- For each weekday and each scene kind, assert that each day has at least 10 possible daily scenes.
- Run 70 days, and assert that each day has a scene.

---

# G. Grading decisions

**Goal:** the wait gives the player decisions. The grade odds do not change.

## Design

**Tier for each card.** The submit sheet lets the player give each card its own tier. The game makes one order for each tier. `submit` already handles one tier for each call, so this is a screen change. Value Bulk still needs 20 cards in its own order.

**Grades post before the cards ship.** Each order gets a "grades ready" day. It is at 70% of the tier days. On that day the game calls `gradeResult` one time and keeps the result. The slab comes home on the return day.

After grades post, the player can:

- See each grade, and the PSA bill with upcharges.
- List the card as "ships on day N" on eBay. See "Pre-listing a graded card" below.
- Plan which show gets the slab.

**Rush after submit.** Before grades post, the player can move an order to a faster tier of the same company. The cost is the fee difference plus 25% of the new fee. The new time left is the new tier days times the share of time left. A faster tier must have a value cap that covers each card. The rush window closes when grades post. After grades post, no order can be rushed, whether or not it has a pre-listing. A rush is a decision the player makes before they know the grades.

**Deadline help.** Each order shows the next show and the next open Market Call that it can reach. Example: "Back day 41. The regional show is day 40."

`gemScale`, batch quality, spread, and bias stay as they are.

### Pre-listing a graded card

A card at a grader keeps its existing grading status for the whole wait. Grades posting does **not** move the card into inventory. It sets two new fields on the card: the stored grade (already in this section's Save line) and `gradesReady = true`.

A **pre-listing** is a separate record, not a normal listing. New type `PreListing`, held in `GameData.preListings`, one per card, with: `cardID`, channel (eBay only), price (from the online doctrine band factor, or the card's lock if one is set), `shipsOnDay` (= the order's return day at the moment the pre-listing is created), and `dayListed` (= the grades-post day).

Rules:

1. A pre-listing can be created only after grades post (`gradesReady = true`), only for eBay, and only one per card.
2. The PSA bill and upcharges are already known at grades-post (section G shows them then), so the price is set with the full cost known. No pre-listing hides a bill.
3. A pre-listing can be cancelled at any time before the return day, at no cost. Cancelling deletes the record and changes nothing on the card.
4. A pre-listed card is a protected item for every other system: it is excluded from reprice sweeps (section A), resubmits, mystery pools, giveaways, holds, and show stock — the same protected list as section A, with pre-listed added to it.
5. **Rush interaction.** There is none, by design. A pre-listing can only be created after grades post, and the rush window (this section) closes when grades post — so a pre-listed card's order can never be rushed, and its `shipsOnDay` never changes after the pre-listing is created. A player who may want a card back fast must rush before grades post, before any pre-listing exists. Creating or cancelling a pre-listing does not open, extend, or reopen the rush window.
6. **Sale before return.** If a pre-listing sells before the return day, the sale is pending: it completes on the return day, the card ships then, and no step may ship it early. Sale proceeds settle under the existing sale code at completion, not at the pre-list sale.
7. **Return day.** On the return day the existing return path runs first (slab arrives, bill settles). A pending sale then completes; an unsold pre-listing converts to a normal eBay listing with its `dayListed` preserved.
8. **Show planning is reservation only.** "Plan which show gets the slab" (this section) marks the card for a show. It creates no listing and does not interact with a pre-listing; a card with a pre-listing cannot also be show-planned, and the reverse.

Files added to this section's Impact: new `Model/PreListing.swift`. `Verify/GradingChecks.swift` gains the pre-listing cases in the verify check below.

## Impact

- **Save:** `GradingBill.gradesDay`, a stored grade and `gradesReady` on the card, `GameData.preListings`. No break.
- **Reuses:** `gradeResult`, `psaUpcharge`, `gradingDays`, `useFastSlot`, `advanceCards`, the listing code.
- **Files:** `GameStore.swift`, `Inventory.swift`, `GradingBills.swift`, `Resubmit.swift`, `SellGradeSheets.swift`, `GradeRevealStage.swift`, new `Model/PreListing.swift`, new `Verify/GradingChecks.swift`.

## Verify check `grading-agency`

- For each company and tier, submit cards and advance to return. Assert that each card rolls one grade only, and that the grade at return equals the grade at post.
- Grade 10,000 test cards. Assert that the share of each grade matches a direct call of `gradeResult`, within 1 point.
- Assert that a rush never gives fewer than 1 day, never costs less than zero, and never breaks a value cap.
- **Pre-listing:** submit a card, advance to grades-post. After grades post, attempt to rush the order; assert the rush is refused and the return day is unchanged. Create a pre-listing; assert its `shipsOnDay` equals the return day, then attempt to rush again; assert the rush is still refused, `shipsOnDay` is unchanged, and `dayListed` is unchanged. Cancel the pre-listing and attempt to rush a third time; assert the rush is still refused. (The rush window is closed by grades posting, and nothing about pre-listing reopens it.) Assert exactly one pre-listing exists for the card, and the card's status is still at-grader. Sell the pre-listing before return; assert the sale does not complete and no money moves before the return day, and that it completes on the return day. Cancel a second pre-listing; assert the record is gone and the card is unchanged. Assert a pre-listed card is untouched by a reprice sweep and cannot be resubmitted or show-planned.

---

# H. Milestone chapters

**Goal:** the game after a goal has shape.

## Design

A chapter is data: a title, 3 steps, and one reward. Each step is a test against existing game data. 2 chapters are open at one time. The hub shows them next to the closest goal.

Chapters open when the player signs a lease or reaches a first goal. The "made it" screen stays. It gets one more button, "Next chapter". A chapter never ends the run.

| Chapter | Steps | Reward |
|---|---|---|
| First hire | Hire 1 employee. Keep them 28 days. Give 1 raise | A 4th staff candidate each week |
| Ten thousand week | $2,000, then $5,000, then $10,000 of store sales in 7 days | A 5th staff slot (`staffMax`) |
| The grail | Own a card of $1,000 or more. Put it in the PC. Show it in the showcase | A title, and a showcase slot |
| Full binder | Start a theme binder. Reach half. Complete it | Window gallery free |
| Friends of the shop | 5 contacts at Friend. 1 pull box. 10 return visits | Regulars come 10% more often |
| The rivalry | Beat a rival 3 times. Win 1 callout. See a rival retire | A rival-free table spot at regional shows |
| Partners | 3 collabs. 1 co-branded pack. A favor for 3 creators | The collab wait drops from 21 days to 14 (`collabCooldownDays`) |
| One year | 365 days. A holiday season with profit. No missed rent | A yearly summary screen, and a title |
| The Collection (capstone) | Complete 3 theme binders. Display a completed binder in the Window Gallery for 28 days. Own PC cards with $10,000 or more of total market value | Hall of Fame: a Collection summary screen, the "Collector" title on the business card and the hub |

A reward is capability or status. No chapter pays only cash.

**Caps are pre-chapter caps.** Two rewards in this table override limits stated elsewhere, and that is intentional progression, not a contradiction: "Ten thousand week" raises the staff maximum from 4 (section B) to 5, and "Full binder" makes the Window Gallery (section C, $5,000) free. Everywhere a cap or a price is stated in sections B and C, it is the pre-chapter value. A later audit must not flag these two rewards as bugs.

**The Collection** opens only after "Full binder" and "The grail" are both complete. It is the capstone of the chapter system and the game's collection endgame. Completing it does not end the run — no chapter ends the run — it marks the collection as a Hall of Fame collection, and play continues. The Window Gallery step requires section C's Window Gallery and section I's gallery display; if the gallery was earned free through "Full binder", that satisfies the purchase, and the 28 days count from the first day a completed binder is displayed.

## Impact

- **Save:** `GameData.chapters` (done steps, paid rewards). No break.
- **Reuses:** `Milestone`, the report confetti, `StoreDay` history, binder progress, contact levels.
- **Files:** new `Model/Chapters.swift`, `Hub/ChapterViews.swift`, `Verify/ChapterChecks.swift`. Changes to `GoalsMarketViews.swift`, `GameStore.swift`.

## Verify check `chapters`

- In a new world, assert that no step is done.
- For each step, make the state with test tools, run End Day, and assert that the step completes.
- Run End Day 3 more times, and assert that each reward pays one time only.
- Test each of the three capstone steps. Assert that the capstone does not open before "Full binder" and "The grail" are complete. The reward-once assertion covers its reward.

---

# I. Collector texture

**Goal:** collections have a wider choice, and the daily world reacts to the player.

## I.1 Themes

A theme is one rule over set data. Add these. The counts are unique number-and-variant prints in the set files, without product promos.

| Theme | Rule | Slots, about | Tier |
|---|---|---|---|
| Amazing Rares | Rarity "Amazing Rare" | 9 | Standard |
| Radiant | Rarity "Radiant Rare" | 15 | Standard |
| LEGEND | Rarity "LEGEND" (two halves each) | 18 | Standard |
| Prime | Rarity "Rare PRIME" | 26 | Standard |
| LV.X | Rarity "Holo Rare LV.X" | 59 | Standard |
| Eeveelutions | Eevee and its 8 evolutions, above Holo Rare | 110 | Long |

Tier is a balancing label, not a different system. A Standard theme is a binder project; the Long theme is a run-long project. Do not balance Eeveelutions against the 9-to-26-slot themes: its completion reward already scales because the existing binder reward is computed from binder value (this section, Yields), and its completion counts the same as any other theme for both "Full binder" and "The Collection". The tier exists so that pricing, gallery, and chapter work treats a 110-slot binder as long-horizon stock, and so no later pass "fixes" its size down to match the others.

**Yields.** The current reward stays (reputation and followers by value). Add one of these:

- A window gallery display (section C). It adds 5% of one customer type: collectors, kids, or players.
- A title on the business card and the hub.
- One collector contact who wants that theme and pays well for spares.

## I.2 Reactive daily scenes

A scene gets an optional `context` rule, and `makeDailyScene` reads live state.

| Context | Example scene |
|---|---|
| Influencer in scandal | A fan asks what you think, at your counter |
| Trust under 40 | A buyer asks to open the pack in front of you |
| Recent callout | A stranger quotes the thread |
| Staff on duty | Your clerk asks about a strange offer |
| Regular not seen for 28 days | They write to you |

**Authoring cost.** A new scene kind needs a title, a line, choices, and result code: about 25 to 35 lines of Swift with hand-written text. The file has 918 lines for 39 kinds. 15 new kinds (3 for each context) add about 450 lines. A variant of an existing kind (new speaker and line) needs about 3 lines. Build 40 variants first, then 10 new kinds.

## Impact

- **Save:** `ThemeBinder` data exists. Add `GameData.gallery`. No break.
- **Reuses:** `BinderTheme`, `binderProgress`, `completeBinderIfDone`, `DailyScene`, `comeBack`.
- **Files:** `ThemeBinders.swift`, `PokemonBinders.swift`, `PokemonBinderViews.swift`, `DailyScenes.swift`, `CatalogLintCheck.swift`.

## Verify checks

- `catalog-lint` (extend): each theme has at least 1 slot, each slot has a unique key, and each slot comes from a set or a product.
- `scenes` (new): for each kind and variant, make a world that fits its context, make the scene, and answer each choice. Assert no crash and no empty result text.

---

# J. Seasonal calendar

**Goal:** the year has parts that change prices, traffic, and the people who come.

## Design

Turn the named bumps into a list of `SeasonDef` rows: name, center week, half width, and size for sealed demand, singles demand, sealed price, traffic, and scene weights.

| Season | Weeks, about | Sealed demand | Singles demand | Sealed price | Store traffic | Scenes |
|---|---|---|---|---|---|---|
| After the holidays | 1 to 10 | 0 | 0 | −10% (current) | −8% (new) | Returns, closet clear-outs |
| Spring shows | 11 to 22 | 0 | +5% (new) | 0 | 0 | Grading, vintage |
| Summer slump | 24 to 36 | −5% | −5% (current) | 0 | −10% (new) | Kids, park, lemonade |
| Fall build-up | 37 to 42 | +5% (new) | 0 | 0 | 0 | League sign-ups |
| Holiday rush | 43 to 52 | +15% | −5% (current) | +5% (current) | +20% (new) | Gifts, lines, scalpers |

**Capacity note.** Holiday rush traffic is +20%, against about +5% in the current code. That is a capacity change, not only a demand change: it multiplies the number of store sale rolls per day in weeks 43 to 52. Phase 6 is not done on verify alone — it requires one manual playtest pass through a holiday season (weeks 43 to 52) checking that daily sales volume, staff wages against revenue, and End Day time stay sane at +20% traffic with a full store. Record the result in the Phase 6 commit message.

**Spotlight week.** Two times each year, one set gets a "set anniversary". The news comes 7 days before. It makes a `sealedHype` market event for that set, and a reprint wave of some of its products. It uses `announcePrintChange` and the current event code. The game has a fixed real catalog, so it cannot release a new set.

**Calendar.** A season start and a spotlight week get calendar rows. Market Calls read true prices, so they react with no change.

## Impact

- **Save:** `GameData.spotlights`. No break.
- **Reuses:** `SeasonBump`, `seasonDemand`, `seasonSealedPrice`, `seasonTraffic`, `MarketEvent`, `PrintChange`, `GiftFor`.
- **Files:** `Seasons.swift`, `PriceCycle.swift`, `PrintRuns.swift`, `Shows.swift`, `DailyScenes.swift`, `CounterScenes.swift`, new `Verify/SeasonChecks.swift`.

## Verify check `seasons`

- For each day of 2 years: each factor stays in 0.75 to 1.35, and changes by less than 3 points from the day before.
- Assert that each `SeasonDef` changes at least one of price, traffic, or scene weights.
- Assert that 2 spotlights occur each year, each with 7 days of notice.

---

# K. Creator-economy leftovers

## K.1 Lent cards can come back damaged

- **When:** at the return of an influencer loan (`.arriving` in `advanceCards`).
- **Chance:** 1% + 3% × the volatility of the influencer. Volatility is 0.15 to 0.8, so the chance is **1.45% to 3.4%**. Trust under 40 doubles it (2.9% to 6.8%).
  - Note: the earlier 2% + 6% rate (3% to 7%, doubled to 14%) makes damage routine at a weekly lending cadence. The game launches at half. A later increase is a balance change. A decrease after players have taken losses is not.
- **Damage:** a raw card loses 1 point on corners and edges. A slab cracks its case only, with no value loss.
- **Make-good:** the influencer writes to apologize. The player picks one: take cash (the value lost × 1.2), take a debt (a favor that they owe, value 2), or forgive (relationship +8).
- **Save:** `FavorEntry` gets a direction. No break.
- **Verify `loans`:** lend and return 2,000 times at volatility 0.15 and at 0.8. Assert that the damage rate is within tolerance of 1.45% and 3.4%, and that trust under 40 roughly doubles it. Assert that condition never goes under 1, and each damage gives exactly one make-good.

## K.2 Co-branded packs

- **Gate:** relationship 40 or more, a collab cooldown that is free, and a player trust of 60 or more.
- **How:** `PlayerPack` gets `partner`. The run uses the current escrow, odds, and channels. The partner promotes it on day 1.
- **Split:** the partner takes 30% of net sales.
- **Blame:** a bad review or a whole-run refund also lowers the partner's trust, and costs 20 relationship.
- **Verify (extend `escrow` and `economy`):** the item balance holds, the split adds to the net, and a junk co-branded run loses money.

## K.3 Buyback offer

Deferred (decision 8). No phase builds it. If AJ asks for it later: the player offers to buy back a pulled unit at 60% to 80% of its item value. It raises `packSeen` only, with a cap, and never raises `real` in `packAppeal`. The verify check must show that a junk run with buyback still loses money.

## K.4 Appearances and friendship status

- **Drop-in:** an influencer with relationship 60 or more visits the store at most one time in 28 days, with no fee. It uses the `storeVisitWalkIns` numbers at half size.
- **Wall of friends:** the store screen lists influencers at relationship 60 or more. Each gives the status only. The current aura system stays the single source of effects.
- **Verify (extend `ambient`):** at most one drop-in for each influencer in 28 days.

**Files for K:** `FavorLedger.swift`, `CreatorEconomy.swift`, `GameStore.swift`, `PlayerPacks.swift`, `PackStudioViews.swift`, `Collabs.swift`, `InfluencerAmbient.swift`.

---

# L. House Rules

**Goal:** AJ tunes the game on a screen, with no build.

## Design

Phase 0 builds the `HouseRule` mechanism, the Settings screen, and **the Economy group only, except "Store operating costs"**, which is built in Phase 5 with section C (11 of the 12 Economy rules in the table below). The Grading, Packs, and World groups are not built in Phase 0. Each later group is built in the phase that owns its system:

- **Grading group:** built in Phase 2, with section G.
- **World group:** built in Phase 6 (seasons and scenes), except "Rival arcs" and "Rival at your show", which are built in Phase 7 with section E.
- **Packs group:** built in Phase 8, with section K.

Reason: the mechanism converts `static let` constants to computed values backed by a synced snapshot, including derived constants. Building all four groups in Phase 0 puts that conversion under every later phase at once. Economy-only keeps the Phase 0 blast radius to the constants the Economy rules actually name. The end state after Phase 8 is identical: all four groups on one screen, in one `GameData.houseRules`.

A new `HouseRule` enum lists each rule: key, group, label, default, range, and step. `GameData.houseRules` holds only the changed values.

A rule replaces a `static let` with a computed value of the same name:

```swift
static var rent: Double { HouseRules.value(.rent) }
```

Call sites do not change. The store syncs the values to a static snapshot, in the same way that `PriceCycle` syncs market data. A derived constant (for example `clerkWage`) must also become computed.

The screen is in Settings. After Phase 8 it has 4 groups. Each row shows the label, the value, a "default" mark, and a reset button. A "Reset all" button is at the bottom. A change applies from the next End Day.

## Rules and ranges

### Economy

| Label | Constant | Default | Range | Why the bounds |
|---|---|---|---|---|
| Starting cash | `startingCash` | $500 | $100 to $10,000 | Under $100 the player cannot buy a first item. Over $10,000 the early game is gone. New runs only |
| Home rent | `rent` | $1,400 | $600 to $3,000 | At $3,000, only a higher job or a business can pay. The first job pays about $2,770 a month |
| Yearly rent rise | `rentYearlyRise` | 5% | 0% to 10% | Over 10%, rent doubles in about 7 years |
| Job pay | new multiplier on `Job.ladder` | 100% | 50% to 200% | Under 50% the first job cannot pay rent |
| Living costs | new multiplier | 100% | 0% to 200% | Zero is safe |
| Customer price tolerance | new multiplier on `storeBuyerLimit` | 100% | 92% to 108% | At 108% the top limit is 1.38. Above it, high prices always sell, and the store prints money |
| Store rent | new multiplier on `storeRent` | 100% | 50% to 200% | Lower removes the reason to manage the store |
| Staff wages | new multiplier on wages | 100% | 50% to 200% | Same reason |
| Store operating costs | new multiplier on section C costs | 100% | 0% to 200% | Zero turns the new sink off |
| Income tax | `incomeTaxRate` | 20% | 0% to 35% | Real range |
| Sales tax | `salesTaxRate` | 7% | 0% to 12% | Real range |
| Lost packages | `lossChance` | 1% | 0% to 5% | Over 5%, online selling loses its margin |

"Store operating costs" is built in Phase 5, with section C. Phase 0 builds the other 11 rules.

### Grading

Built in Phase 2.

| Label | Constant | Default | Range | Why the bounds |
|---|---|---|---|---|
| Grading fees | new multiplier | 100% | 75% to 150% | Under 75%, grading bulk can pay more often than it must |
| Grading time | new multiplier | 100% | 25% to 150% | 25% keeps each tier at 1 day or more |
| Black Label chance | `blackLabelChance` | 4.3% | 0% to 10% | A Black Label is 8 times a BGS 10 |
| Rush premium | new (section G) | 25% | 10% to 100% | Under 10%, the slow tier plus rush is cheaper than a fast tier |

The real gem rates are not a rule.

### Packs

Built in Phase 8.

| Label | Constant | Default | Range | Why the bounds |
|---|---|---|---|---|
| Mystery shop buyback | `mysteryBuyback` | 85% | 50% to 90% | Near 100%, a pack costs almost nothing to open again |
| Shoppers on a pack listing | `packShopperBase` | 20 | 5 to 60 | Under 5, no run ends. Over 60, each run sells out in a day |
| Return chance | `packReturnBase` | 1% | 0% to 5% | Over 5%, honest runs lose money |
| Platform ban length | `packBanDays` | 28 | 0 to 56 | Zero turns bans off |
| Lie exposure base | `packLieBase` | 2% | 1% to 10% | Zero makes a lie free |

### World

Built in Phase 6, except "Rival arcs" and "Rival at your show", which are built in Phase 7.

| Label | Constant | Default | Range | Why the bounds |
|---|---|---|---|---|
| Market news frequency | `marketEventChance` | 6% a day | 0% to 15% | `marketEventsMax` still limits them |
| Fake cards | new multiplier on fake rates | 100% | 0% to 200% | 200% of the plug rate is 11% |
| Show theft | `showTheftChance` | 5% | 0% to 15% | |
| Car break-ins | `carBreakInChance` | 1.5% | 0% to 5% | |
| Home damage | `homeDamageChance` | 0.8% | 0% to 3% | |
| Influencer drama | `ambientEventChance` | 0.4% | 0% to 1.2% | Higher makes scandals constant. `ambientMaxScandals` still applies |
| Rival at your show | `rivalShowBase` | 25% | 0% to 60% | Over 60%, almost every show has a rival |
| Rival arcs | new switch (section E) | On | On or off | |
| Audits | `auditBaseChance` | 1% | 0% to 10% | |

## Constants that stay compiled in

| Group | Reason |
|---|---|
| Real-world data: fees, postage, insurance tiers, grading tier names and value caps, print data, catalog | The game's value is that these are real |
| Gem rates, spread, bias, batch quality | AJ ruled that real gem rates stay |
| Clock: `dayStart`, `dayEnd`, `workStart`, `workEnd`, meet hours | Travel, shifts, and meets assume them |
| Save and memory limits: `saveDelay`, `ledgerKeepDays`, `postsKept` | Not game balance. A low value breaks taxes and loans |
| Era lists, set lists, weekday numbers | Code structure, not balance |
| Arrays and ladders with shape rules | A free edit can break the order of tiers. Use a multiplier |

## Impact

- **Save:** `GameData.houseRules`. No break.
- **Files:** new `Model/HouseRules.swift`, `Hub/HouseRulesView.swift`, `Verify/RuleChecks.swift`. Changes at each rule's declaration, `SettingsView.swift`, `GameStore.swift`.

## Verify check `house-rules`

The check is built in Phase 0 over the Economy cases. Each later phase that adds a rule group extends the same check with that group's cases in the same commit. At every phase, the check covers exactly the groups built so far — no group is checked before it is built, and no built group is left unchecked.

Phase 0 covers 11 Economy cases. Phase 5 adds "Store operating costs": assert that the default is inside its range, and that the computed value with no override equals the default. At the minimum and the maximum, assert that the section C overhead lines scale by the multiplier, and that the lease forecast includes the scaled values.

- For each case of `HouseRule`: the default is inside its range, and the computed value with no override equals the default.
- For each rule, set the minimum, then the maximum, and run 60 days of a busy world. Assert no crash, and finite cash.
- Run `economy` at the worst values for the seller and for the buyer. Assert that a junk run still loses.
- The other checks always run with default rules.

---

# 1. Build order and phases

## 1.1 Contention points

| File or chain | Why it conflicts | Rule |
|---|---|---|
| `GameStore.swift` (`GameData`, decoder, `endDay`, `advanceCards`) | Almost every phase adds a field or an End Day step | One phase in flight at a time. Add each step as a new function in its own file, and add one line to `endDay` |
| `endDay` order | Money steps depend on order (rent, bank, grading bills) | Put new steps after `editionsEndDay`, unless the design names a place |
| `Balance.swift` and `extension Balance` | House Rules change declarations | Phase 0 goes first. Phase 0 converts only the Economy declarations, except "Store operating costs" (Phase 5); later groups convert their own declarations in their owning phases (see section L) |
| `Shows.swift` (3,813 lines) | A, D, E, J touch it | Do A, then D, then E in order |
| `DailyScenes.swift`, `CounterScenes.swift` | F, I, J add scenes | One phase (phase 6) owns scene weights and contexts |
| `InfluencerAmbient.swift` | E and K touch it | E before K |
| `Verify.swift` registry | Each phase adds a line | Add at the end of the list |

## 1.2 Phases

Each phase builds with 0 warnings and passes `tools/dev/verify.sh` before its commit. A phase is done only when its new checks pass.

| Phase | Content | Depends on | Changed files, about | New files | New or extended checks |
|---|---|---|---|---|---|
| 0 | L: rule mechanism, Settings screen, and the Economy group only, except "Store operating costs". Update `docs/19-prototype-values.md` | None | Fewer than 25 (Economy declarations only) | 3 | `house-rules` (the 11 Economy cases of this phase) |
| 1 | A: pricing doctrine | 0 | 8 | 3 | `pricing` |
| 2 | G: grading decisions, the grading pre-listing design, and the L Grading group | 0 | 7 | 2 | `grading-agency` |
| 3 | D: customer styles and memory | 1 | 4 | 2 | `customers` |
| 4 | B: staff growth and runner | 3 | 5 | 2 | `staff` |
| 5 | C: space, themes, upgrades, costs, and the L "Store operating costs" rule | 0, 4 | 7 | 1 | `store-growth`, `house-rules` |
| 6 | J, F, and I.2: seasons, day header, scene contexts, and the L World group except the two rival rules. Plus one manual holiday-season playtest (section J) | 3, 4 | 9 | 1 | `seasons`, `rhythm`, `scenes` |
| 7 | E: rival arcs, and the L World rules "Rival arcs" and "Rival at your show" | 3 | 5 | 1 | `rivals` |
| 8 | K.1, K.2, K.4, and the L Packs group | 7 | 7 | 1 | `loans`, `escrow`, `economy`, `ambient` |
| 9 | I.1: themes and yields | 5 | 4 | 0 | `catalog-lint` |
| 10 | H: chapters | 4, 5, 7, 8, 9 | 3 | 3 | `chapters` |

Phases 1 and 2 give the largest daily value. A release can stop after any phase.

Phases 1 and 2 touch different parts of `GameStore.swift`. Still build them in sequence.

## 1.3 Cut or defer

A list that says yes to all is not a plan. The plan recommends these.

| Item | Action | Reason |
|---|---|---|
| Second store location | Cut | 276 uses of the single store value. It doubles work, and does not add a new decision |
| New weekly events | Cut | Each day already has one |
| Social or hype staff role | Defer | It overlaps marketing, and it risks posting for the player |
| Buyback offer (K.3) | Defer | An exploit surface with small play value |
| A new public friendship aura | Cut | Auras and store visits already give this. K.4 adds status only |
| 15 new daily scene kinds | Reduce to 10, after 40 variants | Text cost is high for each new kind |
| Personas as a roster | Cut | Influencers are the named roster. Customers stay texture |

---

# 2. Decisions for AJ

All decisions were decided by AJ on 2026-12-23. No decision in this section is open.

1. **Second location: OUT.**
   - Cost accepted: growth ends at one flagship store.
   - The cost of "in" (a store list in `GameData`, a change at about 276 lines, two sets of staff and stock screens) is not paid.

2. **Price bands: 5 bands for each category.**
   - Bands: under $5, $5 to $25, $25 to $100, $100 to $500, $500 and up.
   - Cost accepted: a larger editor (20 factors for each channel group).
   - Editor mitigation (adopted with this decision, see Part 2, Amendment A1): the doctrine editor is collapsed by default. It opens on raw singles, in-person. Every other category and channel group is behind a disclosure group.

3. **Listings may reprice without a confirm only in one case: the weekly sweep.**
   - The weekly sweep is the only no-confirm reprice. It requires the point-of-sale system and a clerk on duty, it runs on Monday, and it is **off by default**.
   - Every other reprice goes through the manual sweep in section A: the player sees the count and the total change, then confirms.
   - Cost accepted: a weekly sweep can sell a card before the player sees a price spike. The protected-items list in section A still applies in full to the weekly sweep — it never touches a protected or locked item.

4. **Staff go as far as the hard limits in section B, and no further.**
   - Staff never haggle for the player, answer a counter scene or an event, accept an offer, set a price or a doctrine, buy a collection, send a grading order the player did not pack, rip a pack, post on the player's account, or do a collab.
   - Cost accepted: scenes and offers still wait for the player.

5. **Social or hype staff role: DEFERRED.**
   - It stays in the cut/defer table in section 1.3. It is not built in any phase in section 1.2.
   - Cost accepted: fewer staff types. The runner is the only new role.

6. **No "mail day." Grades do not post on Wednesday only.**
   - Grades post at 70% of the tier days, on any day, as designed in section G.
   - Cost accepted: Wednesday gets no new pull.

7. **Rivals use the meanness limits in section E.**
   - A rival never removes the player's items or money. At most 1 rival action against the player in 7 days. No rival action in the first 28 days. Every action has a counter.
   - Harsher options (rivals taking consigned stock, spreading false reviews) are rejected.

8. **Buyback offer (K.3): DEFERRED.**
   - It stays in the cut/defer table in section 1.3. It is not built in Phase 8 or any other phase.
   - Cost accepted: the pack system has no "sell it back" feature for the player's own buyers.

9. **A lent slab cannot lose value.**
   - Slab damage in section K.1 is case-only, with no value loss, as designed. Raw-card damage is unchanged.
   - Cost accepted: lending slabs carries no value risk.

10. **House Rules ranges are hard limits.**
    - A rule's value cannot be set outside its range in section L. There is no free-value or developer override in the shipped screen.
    - Cost accepted: an extreme value cannot be tested from the screen.

11. **House Rules apply mid-run, from the next End Day.**
    - "Starting cash" is the one exception: it applies to new runs only.
    - Cost accepted: goals can be easier in a tuned run, and no screen marks this.

12. **New operating costs (section C) are on by default.**
    - Stock insurance and fixture upkeep are on in a new run with no opt-out step.
    - Cost accepted: a large store earns about $760 to $1,360 less per 28 days.

13. **A completed theme binder's cards stay locked.**
    - As today. A completed theme holds its cards out of play.
    - Cost accepted: completed binders hold cash value out of play.

14. **Phase order: Pricing (Phase 1) before Grading (Phase 2).**
    - As ordered in section 1.2. Grading decisions wait one phase.

---

# Appendix 1. Constants in `Balance.swift`

The values are copied from the code by script on 2026-12-23. All are compiled in. The player sees some of their effects (for example a fee), but cannot change them.

`Balance.swift` also holds `Job.ladder` ($640, $840, $1,080, $1,520 a week) and the `GradingCompany` spread and bias, which are not `Balance` constants.

| Constant | Value |
|---|---|
| `startingCash` | `500.0` |
| `rent` | `1400.0` |
| `rentCycleDays` | `28` |
| `rentWarningDays` | `3` |
| `dayStart` | `7.0` |
| `dayEnd` | `23.0` |
| `workStart` | `9.0` |
| `workEnd` | `17.0` |
| `sickDaysPerYear` | `5` |
| `saveDelay` | `2.0` |
| `bulkFakeFindChance` | `0.5` |
| `bulkFakeReputation` | `3` |
| `fairDealMinPrice` | `20.0` |
| `ledgerKeepDays` | `182` |
| `activityKeepDays` | `91` |
| `postsKept` | `60` |
| `centeringTools` | `[ ("Centering ruler", 40, "Gives numbers for the front, to about ±2, and words for the back."), ("Centering scanner", 200, "Gives exact numbers for the front and the back."), ]` |
| `vendorKitCost` | `200.0` |
| `vendorKitDetail` | `"A table cover, display cases, and card stands. You need it to book a table at a card show."` |
| `localTableFee` | `40.0` |
| `regionalTableFee` | `150.0` |
| `showHorizonDays` | `42` |
| `showOpen` | `9.0` |
| `showClose` | `17.0` |
| `vintageEras` | `["wizards-of-the-coast", "e-card"]` |
| `olderEras` | `["ex", "diamond-pearl-platinum", "heartgold-soulsilver", "black-white", "xy", "sun-moon", "sword-shield"]` |
| `modernEras` | `["scarlet-violet", "mega-evolution"]` |
| `firstEditionShare` | `0.15` |
| `vintageSets` | `SetLibrary.slugs(eras: vintageEras)` |
| `olderSets` | `SetLibrary.slugs(eras: olderEras)` |
| `modernSets` | `SetLibrary.slugs(eras: modernEras)` |
| `vendorVisitMinutes` | `15.0` |
| `goodSpotBonus` | `1.15` |
| `firstLookItems` | `2` |
| `onSiteGradingFee` | `40.0` |
| `vendorTradeCashFactor` | `0.85` |
| `tradeMinItem` | `5.0` |
| `tradeRateAskBonus` | `0.05` |
| `sellRateGap` | `0.10` |
| `sellTopMax` | `0.90` |
| `sellRollPoints` | `5` |
| `sellMinPercent` | `50` |
| `sellMaxPercent` | `100` |
| `sellStepPercent` | `5` |
| `sellOffersPerDay` | `2` |
| `sellMinutes` | `10.0` |
| `listingDays` | `28` |
| `tcgFeeRate` | `0.1075` |
| `tcgCommissionCap` | `75.0` |
| `tcgProcessingRate` | `0.025` |
| `tcgFeeFlat` | `0.30` |
| `ebayFeeRate` | `0.1325` |
| `ebayFeeHighRate` | `0.0235` |
| `ebayFeeHighFrom` | `7_500.0` |
| `ebayFeeFlatSmall` | `0.30` |
| `ebayFeeFlat` | `0.40` |
| `ebayFeeSmallOrder` | `10.0` |
| `socialFeeRate` | `0.0299` |
| `lossChance` | `0.01` |
| `insuranceRate` | `0.02` |
| `auctionLengths` | `[1, 3, 5, 7, 10]` |
| `envelopePostage` | `1.31` |
| `ebayEnvelopePostage` | `0.82` |
| `ebayEnvelopeMax` | `20.0` |
| `trackedFrom` | `50.0` |
| `groundAdvantage` | `5.50` |
| `sealedSmallPostage` | `5.50` |
| `sealedBoxPostage` | `8.50` |
| `pokemonCenterDropChance` | `0.15` |
| `pokemonCenterOdds` | `[(1.0, 0.60), (1.2, 0.25), (2.0, 0.08)]` |
| `pokemonCenterVeryHotChance` | `0.03` |
| `pokemonCenterSuccessChance` | `0.25` |
| `amazonStockChance` | `0.45` |
| `storeListingCap` | `40` |
| `amazonSpikeChance` | `0.3` |
| `deliveryDays` | `[ .pokemonCenter: 5, .amazon: 2, .reseller: 3, .ebay: 4, .facebook: 4, ]` |
| `facebookPickupHours` | `0.25` |
| `fbLaterPickupChance` | `0.5` |
| `gradingTiers` | PSA (fee / days): Value Bulk $24.99/45, Regular $79.99/21, Express $199/10, Super Express $349/5, Walk-Through $599/3, Premium 1 $999/2, Premium 2 $1,999/2, Premium 3 $2,999/2, Premium 5 $4,999/2, Premium 10 $9,999/2. CGC: Economy $18/30, Standard $30/12, Express $65/5. BGS: Base $20/40, Standard $50/15, Express $100/7 |

---

# Appendix 2. Text to add to `docs/19-prototype-values.md`: creator economy

The creator-economy build never recorded these values. The script copied them from the code on 2026-12-23. Each table is one file in `app/PokeVendor/Model/`.

The build also added data that is not a `Balance` constant: the influencer catalog (`InfluencerCatalog.swift`) and the pack ladders of the mystery shop (`MysteryShop.swift`). The last table gives the constants that the build added to older files, which include the two shop ladders. Record the influencer catalog from its file.

Phase 0 must also correct these stale lines in `docs/19-prototype-values.md`: rent is $1,400, not $1,200. Add the Monday, Tuesday, and Friday meets.

**`Influencers.swift`** (10)

| Constant | Value |
|---|---|
| `relationshipIdleDays` | `14` |
| `relationshipDecayEvery` | `7` |
| `relationshipRange` | `-100...100` |
| `influencerMemory` | `12` |
| `audienceDays` | `60` |
| `audiencePrior` | `1.0` |
| `influencerFollowerCeiling` | `5` |
| `audienceBargainPrice` | `5.0` |
| `audienceOfPost` | `[ .pullReveal: [.hype: 1], .collectionFlex: [.vintage: 0.5, .slab: 0.5], .hotTake: [.hype: 0.5, .bargain: 0.5], .forSale: [.bargain: 1], .sponsored: [.sealed: 0.5, .hype: 0.5], .showPromo: [.family: 0.5, .bargain: 0.5], .stream: [.hype: 0.6, .sealed: 0.4], .storeEvent: [.family: 1], .giveaway: [.family: 0.6, .bargain: 0.4], .marketCall: [.sealed: 0.5, .slab: 0.5], ]` |
| `audienceOfSeries` | `[ .ripUntil: [.hype: 0.6, .sealed: 0.4], .pnl: [.bargain: 1], .vlog: [.bargain: 0.5, .vintage: 0.5], .reveal: [.slab: 1], .masterSet: [.hype: 0.5, .family: 0.5], .pokedex: [.family: 1], .coolStuff: [.sealed: 1], ]` |

**`InfluencerAmbient.swift`** (69)

| Constant | Value |
|---|---|
| `ambientHitChance` | `0.10` |
| `ambientMissChance` | `0.10` |
| `ambientMomentumKeep` | `0.8` |
| `ambientMomentumStep` | `0.3` |
| `ambientMomentumWeight` | `0.5` |
| `ambientHitFactor` | `3.0` |
| `ambientTierGrowth` | `[.micro: 1.5, .mid: 1.0, .macro: 0.7, .mega: 0.4]` |
| `ambientWeeklyGrowth` | `[.rising: 0.03, .peak: 0.005, .fading: -0.015, .scandal: -0.04, .comeback: 0.02, .retired: 0]` |
| `ambientFollowerFloor` | `100` |
| `ambientPostGainCap` | `0.10` |
| `ambientHeatDecay` | `0.15` |
| `ambientTrustRecovery` | `0.10` |
| `ambientSellOutTrust` | `1.0` |
| `ambientFlopTrust` | `3.0` |
| `ambientScandalTrust` | `20.0` |
| `ambientEventChance` | `0.004` |
| `ambientScandalShare` | `0.25` |
| `ambientMaxScandals` | `2` |
| `ambientMaxRetired` | `2` |
| `ambientCollabChance` | `0.06` |
| `ambientCollabShare` | `0.01` |
| `ambientCollabCap` | `0.05` |
| `ambientCalloutChance` | `0.04` |
| `ambientFeudDays` | `14` |
| `ambientFavorChance` | `0.05` |
| `ambientFavorMomentum` | `0.2` |
| `ambientPeakChance` | `0.05` |
| `ambientFadeChance` | `0.02` |
| `ambientRecoverChance` | `0.03` |
| `ambientRetireChance` | `0.01` |
| `ambientRetireWeeks` | `12` |
| `ambientScandalWeeks` | `3...8` |
| `ambientComebackChance` | `0.7` |
| `ambientComebackWeeks` | `8` |
| `ambientReturnChance` | `0.005` |
| `ambientPhaseUp` | `0.3` |
| `ambientPhaseDown` | `-0.2` |
| `ambientMaxOpenings` | `3` |
| `openingRivalFlopDays` | `7` |
| `openingRivalFlopBenefit` | `0.3` |
| `openingScandalDays` | `14` |
| `openingScandalConvert` | `0.5` |
| `openingCardDays` | `7` |
| `openingCardChance` | `0.05` |
| `ambientNewsADay` | `3` |
| `ambientNewsKept` | `40` |
| `ambientInboxADay` | `1` |
| `ambientInboxAWeek` | `3` |
| `ambientNoteDays` | `7` |
| `ambientSupportRelationship` | `40` |
| `appearanceChance` | `[.micro: 0.35, .mid: 0.25, .macro: 0.15, .mega: 0.07]` |
| `appearanceMaxADay` | `2` |
| `helloHours` | `0.25` |
| `talkHours` | `1.0` |
| `helloRelationship` | `2` |
| `helloOverlapRelationship` | `4` |
| `helloOverlap` | `0.5` |
| `talkRelationship` | `4` |
| `meetGapDays` | `14` |
| `meetRefuseBelow` | `-20` |
| `meetRefuseCost` | `-2` |
| `feudAccuserGain` | `6` |
| `feudOtherSideCost` | `-10` |
| `feudDefendAccuserCost` | `-5` |
| `feudHeatStep` | `10.0` |
| `perkBuyerDays` | `28` |
| `perkBuyerFactor` | `1.1` |
| `perkBuyerMinCard` | `200.0` |
| `perkBuyerOfferDays` | `3` |

**`InfluencerCallouts.swift`** (59)

| Constant | Value |
|---|---|
| `legitBadPacks` | `1.0` |
| `legitMisleadingOdds` | `1.0` |
| `legitPriceGouging` | `0.7` |
| `legitSnub` | `0.5` |
| `legitSidedWithRival` | `0.3` |
| `legitRandomBeef` | `0.1` |
| `legitComplaint` | `0.3` |
| `calloutTrueLegit` | `0.5` |
| `influencerHeatRange` | `10.0...100.0` |
| `scamPriceRatio` | `0.4` |
| `scamPriceMin` | `20.0` |
| `scamPriceSales` | `5` |
| `badPacksStars` | `2.5` |
| `randomBeefDaily` | `0.004` |
| `randomBeefRelationship` | `20` |
| `randomBeefBait` | `2.0` |
| `calloutFriendRelationship` | `40` |
| `calloutNoticeFactor` | `100` |
| `rumorDays` | `2` |
| `rumorDaysWarned` | `4` |
| `rumorCooldownDays` | `30` |
| `rumorTalkHours` | `1.0` |
| `rumorTalkGiftShare` | `0.1` |
| `rumorTalkGift` | `20.0...400.0` |
| `rumorFixRelationship` | `2` |
| `buryRumorFeeShare` | `0.5` |
| `buryRumorDays` | `30` |
| `pileOnDays` | `3` |
| `pileOnHeat` | `8.0` |
| `defenseHeat` | `10.0` |
| `pileOnChanceCap` | `0.9` |
| `defenseRelationship` | `40` |
| `defenseTrust` | `50.0` |
| `kidDefenseHeat` | `20.0` |
| `calloutLossBase` | `0.01` |
| `calloutLossCap` | `0.30` |
| `calloutPackPenalty` | `0.20` |
| `calloutPackPenaltyCap` | `0.60` |
| `calloutStoreShare` | `0.5` |
| `calloutStorePenaltyCap` | `0.30` |
| `punchRange` | `0.5...3.5` |
| `vulnRange` | `0.5...1.5` |
| `calloutFollowerFloor` | `500.0` |
| `apologyTrueFactor` | `0.6` |
| `apologyFollowerShare` | `0.002` |
| `apologyFalseFactor` | `0.9` |
| `apologyFalseAuthenticity` | `0.05` |
| `ignoreHeat` | `10.0` |
| `clapBackTrueFactor` | `1.3` |
| `clapBackAuthenticity` | `0.1` |
| `clapBackFalseFactor` | `0.6` |
| `clapBackRelationship` | `-5` |
| `makeRightFactor` | `0.4` |
| `makeRightRelationship` | `5` |
| `makeRightPartFactor` | `0.7` |
| `makeRightPartRelationship` | `2` |
| `makeRightFalseFactor` | `0.9` |
| `sponsorResumeHeat` | `35.0` |
| `calloutRetiredDecay` | `0.5` |

**`InfluencerPacks.swift`** (20)

| Constant | Value |
|---|---|
| `dropDeliveryDays` | `3` |
| `dropDailyLimit` | `5` |
| `dropBuyback` | `Balance.mysteryBuyback` |
| `dropSellRate` | `0.02...0.10` |
| `dropHype` | `0.2...2.5` |
| `dropRestockDays` | `7...21` |
| `dropFlopDays` | `21` |
| `dropFlopShare` | `0.4` |
| `dropRetryDays` | `7` |
| `dropAnnounceDays` | `14` |
| `packVideoEvery` | `3` |
| `packVideoReachCap` | `3.0` |
| `packTierViews` | `[0.8, 1.0, 1.4, 2.5, 6.0]` |
| `packBigTier` | `2` |
| `packBigTierGain` | `1.3` |
| `packVideoQuality` | `1.0` |
| `badPackShare` | `0.5` |
| `complainRelationship` | `-6` |
| `complainViews` | `1.2` |
| `laughRelationship` | `2` |

**`Collabs.swift`** (47)

| Constant | Value |
|---|---|
| `collabRequestHours` | `1.0` |
| `collabCooldownDays` | `21` |
| `megaCooldownDays` | `14` |
| `collabPlanDays` | `7` |
| `collabGainRate` | `0.012` |
| `collabGainFloor` | `500.0` |
| `collabGainCapShare` | `0.6` |
| `collabRiskFactor` | `0.15` |
| `collabLateReach` | `0.6` |
| `collabScandalDays` | `7` |
| `collabRelGood` | `6` |
| `collabRelWeak` | `2` |
| `collabRelFault` | `-8` |
| `collabRelMissed` | `-15` |
| `collabRelCancel` | `-5` |
| `collabRelBreak` | `-30` |
| `collabGoodQuality` | `0.9` |
| `collabExclusiveBonus` | `1.2` |
| `collabExclusiveDays` | `[14, 30]` |
| `collabCalloutHeat` | `60.0` |
| `collabTierFee` | `[.micro: 1, .mid: 2, .macro: 4, .mega: 8]` |
| `collabFeeRelationship` | `300.0` |
| `collabSplitFee` | `0.3...0.7` |
| `collabSplitShare` | `0.10...0.18` |
| `collabFavorNeed` | `[.micro: 1, .mid: 2, .macro: 3, .mega: 5]` |
| `collabTierWeight` | `[.micro: 2, .mid: 4, .macro: 7, .mega: 12]` |
| `collabMutualRelationship` | `0` |
| `collabPaymentRelationship` | `-20` |
| `collabMutualBenefit` | `1.0` |
| `collabMinAuthenticity` | `0.25` |
| `collabMinOverlap` | `0.35` |
| `collabRivalDays` | `30` |
| `collabBusyChance` | `0.15` |
| `collabContractChance` | `0.12` |
| `collabContractDays` | `30` |
| `collabReachStep` | `0.25` |
| `collabReachMax` | `2.0` |
| `coStreamViewersMax` | `1.5` |
| `collabSalePerView` | `0.004` |
| `collabVideoQuality` | `1.0` |
| `storeVisitHours` | `2.0` |
| `storeVisitWalkIns` | `[.micro: 4, .mid: 8, .macro: 14, .mega: 20]` |
| `collabInviteRelationship` | `25` |
| `collabInviteChance` | `0.5` |
| `perkCheapFollowers` | `50_000` |
| `perkCollabGain` | `1.2` |
| `collabKeepDays` | `120` |

**`FavorLedger.swift`** (19)

| Constant | Value |
|---|---|
| `influencerFavorDays` | `90` |
| `influencerFavorGap` | `7` |
| `influencerFavorRivalCost` | `-5` |
| `influencerFavorRelationship` | `2` |
| `influencerFavorValue` | `[.lendCard: 1, .findCard: 2, .appearAtEvent: 2, .defend: 3, .sellTheirPack: 2]` |
| `influencerFavorMax` | `3` |
| `favorCardMin` | `20.0` |
| `favorLendBig` | `200.0` |
| `influencerLendDays` | `7` |
| `favorEventHours` | `3.0` |
| `favorDefendHours` | `0.5` |
| `favorPackHours` | `1.0` |
| `favorDefendHeat` | `40.0` |
| `favorDefendCools` | `10.0` |
| `favorDefendTrust` | `40.0` |
| `favorDefendAuthenticity` | `0.03` |
| `influencerAskChance` | `0.25` |
| `influencerAskRelationship` | `-10` |
| `favorNicheShare` | `0.15` |

**`Auras.swift`** (9)

| Constant | Value |
|---|---|
| `auraTierScale` | `[.micro: 0.5, .mid: 0.75, .macro: 1.0, .mega: 1.5]` |
| `auraDays` | `14` |
| `auraExclusiveDays` | `30` |
| `auraStack` | `[1.0, 0.5, 0.25]` |
| `auraClamp` | `0.25` |
| `auraFlipShare` | `0.5` |
| `auraOffScriptDrama` | `0.08` |
| `auraRelationship` | `200.0` |
| `auraPremiumPrice` | `200.0` |

**`Sentiment.swift`** (11)

| Constant | Value |
|---|---|
| `sentimentRange` | `-100.0...100.0` |
| `sentimentReview` | `[1: -2, 2: -1, 3: 0, 4: 0.5, 5: 1]` |
| `sentimentCalloutStart` | `-6.0` |
| `sentimentLegitBase` | `0.5` |
| `sentimentCalloutWon` | `6.0` |
| `sentimentCalloutLost` | `-8.0` |
| `sentimentSideFor` | `3.0` |
| `sentimentSideAgainst` | `-2.0` |
| `sentimentDecay` | `0.04` |
| `sentimentFloor` | `0.5` |
| `sentimentDemand` | `0.2` |

**`Perks.swift`** (12)

| Constant | Value |
|---|---|
| `perkRelationship` | `40` |
| `perkCollabDays` | `14` |
| `perkViralFactor` | `2.0` |
| `perkPackViews` | `1.25` |
| `perkVintageBuyers` | `1.08` |
| `perkFamilyTraffic` | `1.15` |
| `perkStoreLoyalty` | `1.0` |
| `perkGradingFee` | `0.9` |
| `perkExtraCalls` | `1` |
| `perkThriftShare` | `0.5...0.7` |
| `perkFleaHaggle` | `0.95` |
| `perkResealDays` | `7` |

**`PlayerPacks.swift`** (46)

| Constant | Value |
|---|---|
| `packMinSize` | `10` |
| `packOnlineFeeRate` | `0.05` |
| `packMaxSize` | `500` |
| `packMaxOpenRuns` | `3` |
| `packChannelsOpen` | `[.online, .social, .booth, .store]` |
| `packTierShares` | `[ ("hit", "Hit", 0.20), ("big", "Big hit", 0.08), ("chase", "Chase", 0.02), ]` |
| `packBaseTier` | `(id: "base", name: "Base")` |
| `packMaxTiers` | `6` |
| `packShopperBase` | `20.0` |
| `packShopperPerStar` | `10.0` |
| `packOnlineTrustGate` | `30.0` |
| `packOnlineLowTrustUnits` | `10` |
| `packDailyCapShare` | `0.15` |
| `packTrialPool` | `30.0` |
| `packSeenHiddenBase` | `0.55` |
| `packSeenHiddenTrust` | `0.35` |
| `packAppealSlope` | `3.0` |
| `packAppealCenter` | `0.75` |
| `packAppealRange` | `0.02...2.0` |
| `packDeadRatio` | `0.1` |
| `packFairRatio` | `0.5` |
| `packConvertTrustBase` | `0.3` |
| `packStarLimits` | `[(0.35, 1), (0.45, 2), (0.8, 3), (1.3, 4)]` |
| `packReturnLimits` | `[(0.25, 0.30), (0.45, 0.10)]` |
| `packReturnBase` | `0.01` |
| `packHonestRunValue` | `0.8` |
| `packReturnDays` | `2...4` |
| `packBadRunShare` | `0.4` |
| `packBadRunValue` | `0.5` |
| `packBadRunMinReviews` | `10` |
| `packBanDays` | `28` |
| `packBanMinSales` | `5` |
| `packLieBase` | `0.02` |
| `packLiePerUnit` | `0.004` |
| `packLieMax` | `0.5` |
| `packLieRetireDays` | `30` |
| `packChaseClaimSlack` | `1.1` |
| `packAuthOneStar` | `0.002` |
| `packAuthRefund` | `0.05` |
| `packAuthLie` | `0.05` |
| `packReviewKeep` | `600` |
| `packKeepDays` | `120` |
| `packDemandPerUnit` | `0.1` |
| `perkWealthyPrice` | `100.0` |
| `perkWealthyFactor` | `1.5` |
| `packReviewTexts` | `[ 1: ["Nothing in it was worth the price.", "I feel cheated.", "Do not buy this pack."], 2: ["Not much for the money.", "The pack was a let-down.", "I will not buy again."], 3: ["About what I expected.", "A fair pack. Nothing special.", "It was fine."], 4: ["A good pack for the price.", "I got my money's worth.", "Nice cards, fast and fair."], 5: ["I pulled far more than I paid.", "The best pac...` |

**`PackTrust.swift`** (22)

| Constant | Value |
|---|---|
| `trustWeightValue` | `0.30` |
| `trustWeightReviews` | `0.25` |
| `trustWeightHonesty` | `0.25` |
| `trustWeightOpen` | `0.10` |
| `trustWeightHistory` | `0.10` |
| `trustValueCap` | `1.5` |
| `trustValuePriorCount` | `10.0` |
| `trustValuePrior` | `0.5` |
| `trustValueFull` | `0.9` |
| `trustReviewPriorCount` | `5.0` |
| `trustReviewPrior` | `3.0` |
| `trustLieDays` | `90` |
| `trustLieCost` | `0.35` |
| `trustOpenRuns` | `5` |
| `trustHistoryUnits` | `300.0` |
| `oddsSealRequestDays` | `60` |
| `oddsSealUnits` | `3` |
| `oddsSealLieDays` | `90` |
| `oddsSealRatio` | `0.7` |
| `oddsSealTrust` | `10.0` |
| `oddsSealDays` | `60` |
| `packRunLimits` | `[(40, 20), (60, 50), (75, 150)]` |

**`PackRun.swift`** (3)

| Constant | Value |
|---|---|
| `packSlabMinRaw` | `5.0` |
| `packPoolMinValue` | `0.25` |
| `packRunKeepDays` | `90` |

**`PackChannels.swift`** (35)

| Constant | Value |
|---|---|
| `packSocialMinFollowers` | `1_000` |
| `packSocialReach` | `0.02` |
| `packSocialDays` | `5` |
| `packSocialBadLoss` | `[1: 0.002, 2: 0.001]` |
| `packSocialBadLossMin` | `3` |
| `packBoothMax` | `40` |
| `packBoothAngryStop` | `2` |
| `packBoothPassers` | `8.0` |
| `packBoothChanceMax` | `0.9` |
| `packStoreLook` | `0.5` |
| `packStoreLoyaltyLook` | `0.5` |
| `packStoreLoyalty` | `[1: -0.5, 2: -0.25, 4: 0.1, 5: 0.2]` |
| `packStoreReviewsPerDay` | `3` |
| `packPostHours` | `1.0` |
| `packPostHype` | `1.3` |
| `packPostHypeDays` | `3` |
| `packPromoFeeShare` | `0.6` |
| `packPromoReach` | `0.01` |
| `packPromoDays` | `7` |
| `packPromoTrust` | `70.0` |
| `packPromoMinRatio` | `0.5` |
| `packGiftRelationship` | `0` |
| `packGiftTrust` | `70.0` |
| `packGiftDays` | `5` |
| `packGiftGood` | `0.8` |
| `packGiftBad` | `0.45` |
| `packGiftReachShare` | `0.5` |
| `packGiftGoodHype` | `1.1` |
| `packGiftBadHypeStep` | `0.1` |
| `packGiftBadHypeFloor` | `0.5` |
| `packGiftBadFollowers` | `0.02` |
| `packGiftBadAuth` | `0.02` |
| `packGiftRelGood` | `4` |
| `packGiftRelBad` | `-6` |
| `perkSoftBadPacks` | `0.7` |

**`PackEditions.swift`** (14)

| Constant | Value |
|---|---|
| `editionDays` | `364` |
| `editionChaseItems` | `6` |
| `editionHitItems` | `40` |
| `editionRetireShare` | `0.10...0.25` |
| `editionPriceFast` | `1.05...1.10` |
| `editionPriceNormal` | `0.95...1.05` |
| `editionPriceFlop` | `0.85...0.90` |
| `editionFloorStep` | `0.25` |
| `editionGrailStep` | `0.10` |
| `editionMaxSteps` | `3` |
| `editionMaxEV` | `0.97` |
| `editionTrustHigh` | `80.0` |
| `editionTrustLow` | `40.0` |
| `editionInboxEvery` | `7` |

**Constants added to older files** (13)

| File | Constant | Value |
|---|---|---|
| `Callouts.swift` | `calloutHeatBadPacks` | `50.0` |
| `Callouts.swift` | `calloutHeatMisleadingOdds` | `60.0` |
| `Callouts.swift` | `calloutHeatPriceGouging` | `40.0` |
| `Callouts.swift` | `calloutHeatRandomBeef` | `30.0` |
| `Callouts.swift` | `calloutHeatSidedWithRival` | `35.0` |
| `Callouts.swift` | `calloutHeatSnub` | `35.0` |
| `MysteryShop.swift` | `anythingLadder` | `PackLadder(id: "anything", name: "Anything", multiple: 1000, rows: [ .init(id: "dud", name: "Dud", per: 380, low: 0.05, high: 0.3), .init(id: "fair", name: "Fair", per: 463, low: 0.4, high: 1.1), .init(id: "good", name: "Good", per: 130, low: 1.2, high: 3), .init(id: "wild", name: "Wild", per: 25...` |
| `MysteryShop.swift` | `mysteryLadder` | `PackLadder(id: "shop", name: "Shop", multiple: 50, rows: [ .init(id: "floor", name: "Floor", per: 30, low: 0.25, high: 0.7), .init(id: "solid", name: "Solid", per: 14, low: 0.7, high: 1.2), .init(id: "big", name: "Big hit", per: 5, low: 1.2, high: 3), .init(id: "grail", name: "Grail", per: 1, low...` |
| `RipShip.swift` | `ripShipCompetitors` | `2` |
| `Vendors.swift` | `repackFiller` | `4` |
| `Vendors.swift` | `repackLadders` | `["steady", "standard"]` |
| `Vendors.swift` | `repackRunSize` | `500` |
| `Vendors.swift` | `repackSellRate` | `0.0007...0.0065` |
