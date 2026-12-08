# Proposal: more ways to travel

**Status: built (2026-12-08)** (docs/61-getting-around.md). **Was: proposal, approved** (2026-12-08; AJ approved the prices and the speeds). AJ: "I think there should be more transportation options than
just a car." AJ picked the modes and the rules below. The numbers are starting values.

## AJ's choices (2026-12-08)

| Topic | Choice |
| --- | --- |
| New modes | Walk, bike, e-bike or e-scooter, moped or motorcycle |
| Deliveries | Every mode except walking can do the delivery side job |
| Limits | A carry limit for each mode, weather, and theft |

## What exists now

- `Model/Travel.swift` `drive(from:to:hour:)` picks a `TripMode` (`car(tier)`, `bus`, `rideshare`) from
  `tripMode(hour:)`. The Car screen (`Hub/CarView.swift`, `Model/Cars.swift`) sets the mode with no car.
- The tote holds 8 spaces without a car and 30 with one (`Balance.toteSpace`, `Model/Packing.swift`).
- The delivery job needs `carUsable` (`Model/DeliveryJob.swift`).
- A car break-in needs a car (`rollCarBreakIn`, `Model/Losses.swift`).
- The game has no weather.

## 1. The modes

| Mode | Price | Minutes a mile | Running cost | Carry (spaces) | Hours | Other |
| --- | --- | --- | --- | --- | --- | --- |
| Walk | free | 20 | none | 6 | any | Only for a trip of 2 miles or less |
| Bike (used) | $180 | 6 | none | 10 | any | Theft risk when parked |
| Bike (commuter) | $450 | 5.5 | none | 12 | any | Rack and bags; theft risk |
| E-scooter | $700 | 4.5 | $4 a month in power | 10 | any | Range 15 miles a day |
| E-bike | $1,400 | 4 | $5 a month in power | 14 | any | Range 30 miles a day |
| Moped (50 cc) | $2,200 | 3 | 90 mpg, $20 a month insurance | 14 | any | Breakdowns as a car, at half the chance; no license step |
| Motorcycle | $5,500 | 2.2 | 50 mpg, $45 a month insurance | 16 | any | Needs the license step; breakdowns as a car |
| Bus (now) | — | 4 + wait and walk | $1.75 a trip | 8 | 6 AM to midnight | as now |
| Rideshare (now) | — | car time + wait | fare | 30 | any | as now |
| Car (now) | $4,500 to $19,000 | 1.8 to 2.4 | gas, insurance | 30 | any | as now |

- **Buying:** the Car screen becomes "Getting around". It lists the vehicles for sale and the ones the player owns. The
  player can own more than one. A purchase pays in cash, on the card, or with a loan (the car loan rules; a loan only
  for $1,000 or more).
- **The mode for a trip:** the player picks a default mode on the Getting around screen. Each trip uses the default.
  When the default cannot make the trip (too far to walk, out of range, the bus after midnight, a broken vehicle, too
  much to carry, a storm for a two-wheeler), the trip falls back to the next mode in this order: car, motorcycle,
  moped, e-bike, e-scooter, bike, bus, rideshare. The Go screen shows the mode of each trip.
- **The license step (motorcycle):** a one-time $120 fee and a half-day test at the DMV place on the map (a timed
  action through `goTo`/`spendHours`, memory project_travel_system.md). Until then, the motorcycle cannot be ridden.
- **Range:** an e-bike or e-scooter has a daily range. A trip past the range left today falls back.
- **Selling:** a vehicle sells for 60% of its price, as a car does.

## 2. The carry limit

- The tote space is the carry of the trip's mode (table above). It replaces the two fixed values in
  `Balance.toteSpace`.
- A store run, a show visit, or a meet uses the carry of the mode the player arrives with.
- A large box (a booster box case, a large shop haul) that does not fit forces a rideshare home, or the item ships
  ("we hold it for pickup" is out of scope).
- A show table setup needs a car or a rideshare (the table gear and the stock).

## 3. Weather

- A daily forecast: clear, rain, or storm. In December, January, and February, snow takes the place of some rain.
  Starting odds: clear 70%, rain 22%, storm 8% (winter: clear 60%, rain 12%, snow 20%, storm 8%).
- The hub and the Go screen show the forecast for today and tomorrow.
- Effects on walk, bike, e-bike, e-scooter, and moped or motorcycle:

| Weather | Time | Other |
| --- | --- | --- |
| Clear | × 1.0 | none |
| Rain | × 1.25 | Sealed product carried in the open can get water damage (see below) |
| Snow | × 1.6 | Bikes and e-scooters cannot ride; the trip falls back |
| Storm | × 1.5 | Two-wheelers cannot ride; the trip falls back |

- The bus and a car are slower in snow and storms (× 1.2) and have no damage risk. The bus walk part is not changed.
- **Water damage:** on a rainy trip on an open mode, each sealed item carried has a 3% chance of shelf wear (the
  existing sealed condition or a market cut; use what the code has). A **dry bag** upgrade ($25) removes the risk.
- **Turnout by venue** (AJ: "sometimes it drives it up as people run from the rain"). Rain cuts the people who go out,
  but the people who are out go inside. The effect depends on the venue:

  | Venue | Rain | Storm | Snow |
  | --- | --- | --- | --- |
  | Indoor walk-in places (the player's store, a game shop, a mall show) | × 0.9 to × 1.2, random each day; a mall or a store on a busy street leans up | × 0.8 | × 0.85 |
  | Indoor events that people plan for (a regional show, league night) | × 0.95 | × 0.8 | × 0.85 |
  | Outdoor places (flea market, garage and estate sales, outdoor meets) | × 0.6 | the event closes or cancels | × 0.5 |

  The day's line says why: "Rain sent people inside: the shop was busy." Use the existing turnout code (Model/Shows.swift
  turnout, the store walk-ins, and the flea and sale visitors).

## 4. Theft

- A bike, an e-bike, or an e-scooter parked at a store, a show, or a meet can be stolen. Chance per stop: 0.8% without
  a lock, 0.15% with a **U-lock** ($45 upgrade). A moped or motorcycle: 0.3% per stop, with no upgrade.
- A theft ends the trip: the player gets home by bus or rideshare, and the vehicle is gone. Insurance does not cover it
  in this version.
- The existing car break-in stays as it is.

## 5. Deliveries

Every mode except walking can do the delivery side job (`Model/DeliveryJob.swift`).

| Mode | Drops an hour | Range from the start | Cost |
| --- | --- | --- | --- |
| Car | × 1.0 (now) | any | gas |
| Motorcycle, moped | × 1.0 | any | gas (cheaper) |
| E-bike | × 0.8 | 4 miles | power |
| E-scooter | × 0.75 | 3 miles | power |
| Bike | × 0.6 | 3 miles | none |

- Rain lowers drops on a two-wheeler to × 0.85 and adds a small tip bonus (+10%). Storms and snow block two-wheeler
  deliveries.
- The Job screen shows the mode the shift will use and why a shift cannot start.

## 6. Build plan

Each phase ends with `-test` at TEST OK, a commit to main, and a push. New save fields are optional.
1. **Done (2026-12-08).** **Modes and travel:** the vehicle model, the Getting around screen, the default mode and the fallback order,
   `drive(...)` speeds and costs, range, the license step, buying and selling, and migration (a save with a car keeps
   it as the default).
2. **Done (2026-12-08).** **Carry:** the carry by mode, the large-box rule, and the show table rule.
3. **Done (2026-12-08).** **Weather:** the forecast, the time factors, the blocks, water damage, the dry bag, and the hub and Go display.
4. **Done (2026-12-08).** **Theft:** the per-stop chance, the U-lock, and the way home after a theft.
5. **Done (2026-12-08).** **Deliveries:** the mode factors and ranges, and the Job screen text.
6. **Done (2026-12-08).** **Docs and walker:** docs/53-cost-of-living.md and a new doc, tests for each phase, and walker entries for the new
   screens.
