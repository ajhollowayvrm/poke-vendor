# Proposal: travel, traffic, and the day plan

**Status: built** (2026-11-30). Code: `Model/Travel.swift`, `Model/StoreTrips.swift`, `Model/DayPlan.swift`,
`Buy/StoreRunViews.swift`, `Hub/DayPlanView.swift`. Tests: `travel` in `Hub/GameTests.swift`. The values are in
`docs/19-prototype-values.md` (Travel). Phase 6 balance by play is still open. AJ chose the scope, the map, the traffic model, and the answers in
section 10.

## The problem

- A store run is one block of fixed time. The route planner puts the stops in one fixed order, and each stop costs the
  same time (40 minutes, or 30 with the Better car).
- The fixed order cannot handle a mix of vendor hours. Example (2026-11-29): the Barnes & Noble vendor came at 8 AM.
  The route put 4 chains with no vendor today first, so the player arrived at 11:24 AM, after flippers had the stock.
- Every other trip (a card show, a sale, a meet, a camp, a vending visit) also costs fixed hours, with no travel time
  and no traffic.

## The decisions (AJ, 2026-11-29)

| Choice | Decision |
|---|---|
| Scope | **All trips**: store runs, card shows, garage and estate sales, meets and league nights, Marketplace meetups, camps, card machines, vending visits, the storage unit, the player's own store, the job, and opportunities with a place. |
| Map | **Fixed positions.** Each place has a position on a town map. The drive time comes from the distance. |
| Traffic | **An hour curve, a daily mood, and rare events.** |
| Route order | **Replaced.** The route planner becomes a **day plan**: the player plans the day, sees the predicted times, and then adapts while the real day happens. |

## The rule for the whole proposal

- **The player is always at one place.** At the start of each day, the player is at home.
- **Time passes one leg at a time.** A leg is a drive from one place to another. The player chooses each leg when they
  leave. Nothing books the whole trip at the start.
- **The plan predicts. The day decides.** The day plan uses the expected traffic. The real drive uses the real traffic,
  so the real times can differ from the plan.
- **An existing save keeps its numbers.** The day of an older save starts at home. No price, limit, or reward changes.
- Rejected features stay out: preorders, new set releases, Japanese product, and group breaks.

## 1. The map

- The town is a square of about 12 × 12 miles. Each place has a fixed position in miles.
- The **drive time** is: distance × minutes per mile × traffic factor, plus parking.
  - Minutes per mile: 2.2 (about 27 mph in town). With the Better car: 1.8.
  - Parking: 4 minutes at a big store, a game shop, or the player's store. 8 at a mall, a card show, or the park.
  - A drive is at least 5 minutes.
- Places near each other are fast to combine. The two game shops are 1 mile apart, for example.

**Gas (AJ: "use the current price of gas").** Each drive costs gas: miles ÷ miles per gallon × the price of a gallon.
- The price starts at the real US average for regular gas: **$3.642 a gallon** (EIA weekly update, week of
  November 23, 2026). Each day it moves a little (a seeded walk of at most 2 cents a day, kept between $2.80 and
  $4.60), with a small rise from May to August. The price refresh can set a new real start price later.
- The car gets 24 miles per gallon. With the Better car, 32. A 6-mile drive costs about $0.91.
- The ledger books gas as "Gas", from the account that pays for the trip (personal, or business for a store errand).
- The Go screen and the day plan show the gas cost of each drive and of the whole plan.

| Place | Kind | Position (miles) | Notes |
|---|---|---|---|
| Home | home | (6, 6) | Moves with the Own home upgrade, to (4, 7). |
| Target | big store | (8, 4) | Oak Plaza area. |
| Walmart | big store | (10, 7) | Edge of town, by the highway. |
| Best Buy | big store | (8.5, 3.5) | Next to Target. |
| GameStop | big store | (7, 9) | In the mall. |
| Barnes & Noble | big store | (7.3, 9.2) | In the mall. |
| Warehouse club | big store | (11, 2) | Far edge of town. |
| Cardboard Castle | game shop | (4, 5) | Main Street. |
| Top Deck Games | game shop | (5, 4.5) | 1 mile from Cardboard Castle. |
| Card show (big) | event | (2, 10) | Convention center. |
| Card show (small) | event | (5, 8) | Hotel hall. |
| Garage and estate sales | event | per sale | Near: 1 to 4 miles from home. Far: 6 to 10 miles. The seed of the sale sets the spot. |
| Trade night | meet | (5.5, 6.5) | Community center. |
| Park swap | meet | (3, 3) | Park pavilion. |
| Trading circle | meet | (6.5, 8) | Library. |
| League night | meet | the league shop | One of the two game shops. |
| Marketplace meetup | meetup | per meetup | A public spot 1 to 3 miles from home. |
| Grocery store card machine | machine | (6.8, 5) | |
| Pharmacy card machine | machine | (5, 7) | |
| Gas station vending host | vending | (9, 6) | |
| Laundromat vending host | vending | (4.5, 6.5) | |
| Mall vending host | vending | (7.2, 9.1) | In the mall. |
| Storage unit | storage | (9.5, 8) | |
| The player's store | own store | by location | Strip mall (8, 4.2), Main Street (4.2, 5), mall (7.1, 9). |
| The job | work | (3, 8) | |
| Opportunity | per opportunity | per opportunity | The opportunity names its place. Without a place, it stays as fixed hours. |

The table is a first pass. The prototype values go into `docs/19-prototype-values.md` when they are built.

## 2. Traffic

The traffic factor of a drive = the hour curve × the weekday factor × the daily mood, plus the delay of any event on the
way. The game takes the factor at the hour the drive starts.

**The hour curve:**

| Hours | Factor | Why |
|---|---|---|
| 7 to 9 AM | 1.5 | Morning rush. |
| 9 AM to 12 PM | 1.0 | |
| 12 to 1 PM | 1.15 | Lunch. |
| 1 to 4 PM | 1.0 | |
| 4 to 6:30 PM | 1.6 | Evening rush. |
| 6:30 to 9 PM | 1.1 | |
| 9 PM to 2 AM | 0.85 | Empty roads. |

- **Weekdays and weekends:** a Saturday or a Sunday has no rush hours (factor 1.0 in the rush). Saturday from 11 AM to
  4 PM is 1.2 near the mall, because of the shoppers.
- **The daily mood:** each day has one factor from 0.9 to 1.15. The day's seed sets it, so a reload does not change it.
  The hub shows it as a word: "Traffic today: light", "normal", or "heavy".
- **Events:** each day, an 8% chance of one event: an accident, roadwork, or a closed lane. It has a place on the map,
  a start hour, and an end hour. A drive that passes within 1.5 miles of it gets a delay of 10 to 25 minutes. The day's
  seed sets the event, so a reload does not change it.
  - Without the Traffic app (section 7), the player learns about an event only on a drive that hits it: "Accident on
    Route 9: +18m."
  - The local news can post it in the morning report with a 50% chance.

## 3. Where the player is

- A new save field: `location`, the place the player is at now. Nil means home. An older save decodes it as home.
- A new save field: `activeTrip` replaces `activeStoreRun`. It holds the place, the arrival hour, and the visit state
  at that place, so a quit can resume it (docs/40-resume-events.md). An older save with a store run in progress turns it
  into a trip at the run's current stop.

**What needs which place:**

| Action | Where |
|---|---|
| Messages, online buying, listings, offers, the wallet, bills | Anywhere (the phone). |
| Ripping, sorting, the PC, grading submissions by mail | Anywhere. The items come along. |
| A live stream, editing a video, shipping Rip & Ship orders, Marketplace pickups at home | Home only. The screen offers "Go home · 18m". |
| A store visit, a show, a sale, a meet, a camp, a vending visit | At that place. |
| End Day | Anywhere. Away from home, the game adds the drive home first, and those minutes count toward a late night (AJ). |

## 4. The trip

**The Go screen** opens from the hub (a new quick tile, "Go") and from the end of each visit. It lists every place the
player can go now, nearest first, in groups: plan stops first, then events today, stores, meets, and other places.

Each row shows:
- The drive time and the arrival hour, for example "18m · arrive 9:42 AM".
- What waits there now: "Vendor stock today ~1 PM", "Doors open 8 AM", "Sale ends 2 PM", "Closed", "Refused until …".
- A warning when the arrival is too late: "You arrive after the doors close" or "You miss the start of your shift".

**A tap starts the drive.** The clock moves by the drive time, the location changes, and the visit at that place opens:
- A big store or a game shop opens the shelf screen of today's store run, with the same buy rules.
- A card show, a sale, a meet, or the counter at the player's store opens its visit, as now. The visit keeps its own
  rules for time (for example, a show day takes the rest of the day).
- A camp starts its wait, as now.
- A vending host, the storage unit, or a card machine opens its screen there.

**The visit time depends on what the player buys (AJ).** The clock moves when the player leaves the store:
- Walk in and look: 5 minutes at a big store, 8 at a game shop (binders and the case).
- Each item the player takes: 1.5 minutes.
- The checkout line, when the player buys at least one item: 3 minutes, × 1.5 in the busy hours (11 AM to 2 PM and
  4 to 7 PM, and all day on Saturday), × 2 in the hour after a vendor restock.
- A trade-in or a buy-in at a game shop: 5 minutes each.
- The "Wait for the vendor" action stays, with the same 2-hour limit.

**After a visit,** a sheet asks: "Go somewhere else" (the Go screen, with drive times from here) or "Go home" (with its
drive time). "Stay here" closes the sheet.

**The work shift:** on a work day, the job is a place. The player must arrive by 9 AM, and the shift ends at 5 PM at
the job.
- The Go screen marks a drive that would arrive after 9 AM: "You arrive at the job at 9:20. You lose pay for the late
  time." The late minutes are unpaid. Three late days in one week count as one skipped day (AJ).
- A drive that starts during the shift is not possible.
- At 5 PM, the player is at the job. The evening trips start from there.

**The car break-in roll** happens once for each trip away from home, as now for a store run.

## 5. The day plan

**Replaced on 2026-12-02 by Go.** AJ asked for a live flow: "start it with just going somewhere then choose where to go
next with Work being one of those options." The day plan and its screen are gone (`Model/DayPlan.swift`,
`Hub/DayPlanView.swift`). The Go screen (`Hub/GoView.swift`) lists the places the player can go now, from where they
are. Each row shows the trip time, the cost, and the arrival. The places are:

- Work, on a workday before 5 PM.
- Home.
- Today's card show, sales, meets, the flea market, meetups, and restock camps.
- Every store.

A tap goes there at once. When a visit ends away from home, the hub opens Go again. The store run's Leave sheet also
has Go to work. It ends the run at the shift.

The text below is the old plan, for the record.

The day plan replaces the route order. It is a list that the player builds, and it changes nothing in the game.

- **Add a stop:** any place from the Go screen. The player can set the order by drag, and can set "wait for the
  vendor" for a stop.
- **The plan shows**, for each stop: the predicted drive, the arrival hour, the visit time, and the leave hour. It uses
  the hour curve, the weekday, and the daily mood. It does not know about events, except with the Traffic app.
- **Checks on the plan**, as lines under the stop:
  - "Vendor comes at about 1 PM. You arrive 6m before it. Wait: +6m."
  - "Doors open at 8 AM. You arrive at 7:50. You wait 10m in line."
  - "The sale ends at 2 PM. You arrive at 2:10." (orange)
  - "You miss the start of your shift by 20m." (orange)
  - "You get home at 11:40 PM: a late night." (orange)
- **While the day goes on,** the hub's Today box shows "Next on your plan: Target · leave by 12:30 PM". The Go screen
  puts the next plan stop at the top. When a real drive takes longer than the plan, the later stops move, and the plan
  shows the new times.
- The plan stays until End Day. It does not carry into the next day.

## 6. The visits that change

| Visit | Now | With travel |
|---|---|---|
| Store run | One block, fixed time per stop. | Stop by stop. Drive, then the visit time from what the player buys. |
| Card show | Takes the rest of the day. | Drive there. The show takes the rest of the day from the arrival. The drive home counts at End Day. |
| Garage or estate sale | Fixed hours (near or far). | Drive there. The visit has its own time. A far sale is a far drive, not a whole day. |
| Meet or league night | Starts at the meet hour. | Drive there by the start. The visit runs as now. |
| Marketplace meetup | 1 hour. | Drive to the spot, 15m for the meetup, then go on. |
| Restock camp | 6 hours from 8 AM. | Drive there by 8 AM. The camp runs as now. |
| Card machine wait | 2 hours. | Drive there. The wait runs as now. |
| Vending visit | 1 to 1.5 hours. | Drive there. 20m at the machine. |
| Storage unit | 1 hour. | Drive there. 15m at the unit. |
| The player's store | The counter from its start hour. | Drive there. The counter runs as now. The owner's shift rules stay. |
| The job | 9 AM to 5 PM, no travel. | Drive there by 9 AM. The day ends there at 5 PM. |
| Opportunity | Fixed hours. | Drive there when the opportunity has a place. Else as now. |

## 7. The Route planner app becomes the Traffic app

- The upgrade keeps its price ($120) and its slot in the upgrade list. A save that owns it keeps it.
- **What it does:** the day plan and the Go screen show today's traffic event, with its place and its hours, and the
  plan includes its delay. The Go screen marks the fastest way to fit the plan stops: "Suggested order".
- Without the app, the day plan still works. It uses only the hour curve, the weekday, and the mood.

## 8. Speed

- The drive time is a small formula. The Go screen computes about 30 drives on each body. That costs well under 1 ms.
- The day plan computes its stops once for each body.
- `-bench` gets a line for the Go screen and one for the day plan.

## 9. The build phases

| Phase | Content | Tests |
|---|---|---|
| 1 | The map, the drive time, the traffic curve, the mood, and events (`Model/Travel.swift`). The `location` field. | The drive time for 3 known pairs. The mood and the event stay the same on a reload. |
| 2 | The Go screen and the trip state (`activeTrip`). Store runs go stop by stop. The old store run planner goes away. Resume after a quit. | A trip of 3 stops moves the clock by the drives and the browse time. A resume keeps the stop. |
| 3 | The other visits: shows, sales, meets, meetups, camps, card machines, vending, storage, the player's store, the job, and opportunities with a place. Home-only actions. End Day away from home. | A show day from a drive. A late arrival at the job. End Day away adds the drive home. |
| 4 | The day plan and the hub's "Next on your plan" row. | A plan of 4 stops predicts the times. A slow real drive moves the later stops. |
| 5 | The Traffic app, the news line, and the "Traffic today" word on the hub. | The app shows the event. Without the app, the event shows only on a hit. |
| 6 | Balance with `-retailsim` and play, then `docs/19-prototype-values.md` and the docs for each system. | The full `-test` run. |

Each phase ends with `-test` at `TEST OK`, a commit, and a push.

## 10. Answers (AJ, 2026-11-29)

1. **Gas:** the real current price, simulated (section 1).
2. **Home-only actions:** the list in section 3 stands as the default.
3. **A late arrival at the job:** the late minutes are unpaid, and 3 late days in a week count as one skipped day.
4. **End Day away from home:** the game adds the drive home automatically.
5. **Visit time:** it depends on what the player buys (section 4).
6. **The map:** the positions in section 1 stand as the first pass. Balance in phase 6 can move them.
