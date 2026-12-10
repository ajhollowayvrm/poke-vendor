# 61. Getting around

**Status: built (2026-12-08).** AJ: "I think there should be more transportation options than just a car." The
proposal is [proposals/transport.md](proposals/transport.md). AJ approved the prices and the speeds. Code:
`Model/Vehicles.swift`, `Model/Weather.swift`, `Model/Travel.swift`, `Model/Packing.swift`, `Model/DeliveryJob.swift`,
`Hub/GettingAroundView.swift`. Tests: `gettingAround`, `carry`, `weather`, `theft`, and `deliveryModes` in
`Hub/GameTests.swift`.

This doc changes parts of [53-cost-of-living.md](53-cost-of-living.md). The car, the bus, and the rideshare rules in
that doc stay.

## The modes

| Mode | Price | Minutes a mile | Running cost | Carry (spaces) | Other |
| --- | --- | --- | --- | --- | --- |
| Walk | free | 20 | none | 6 | Only for a trip of 2 miles or less |
| Bike (used) | $180 | 6 | none | 10 | Theft risk when parked |
| Bike (commuter) | $450 | 5.5 | none | 12 | Theft risk when parked |
| E-scooter | $700 | 4.5 | $4 a month in power | 10 | Range 15 miles a day |
| E-bike | $1,400 | 4 | $5 a month in power | 14 | Range 30 miles a day |
| Moped (50 cc) | $2,200 | 3 | 90 mpg, $20 a month insurance | 14 | Breakdowns at half the car chance |
| Motorcycle | $5,500 | 2.2 | 50 mpg, $45 a month insurance | 16 | Needs the license; breakdowns as a car |
| Bus | — | 4, plus a wait and a walk | $1.75 a trip | 8 | 6 AM to midnight |
| Rideshare | — | car time, plus a wait | fare | 30 | Any hour |
| Car | $4,500 to $19,000 | 1.8 to 2.4 | gas, insurance | 30 | As in docs/53 |

- **Getting around screen** (route `.car`): it lists the modes, the vehicles for sale, and the vehicles that the player
  owns. The player can own more than one vehicle. A purchase pays in cash, on the card, or with a loan. A loan needs
  a price of $1,000 or more and uses the car loan rules. A vehicle sells for 60% of its price.
- **The default mode and the fallback order.** The player picks a default mode. Each trip uses it. When the default
  cannot make the trip, the trip tries the next mode in this order: car, motorcycle, moped, e-bike, e-scooter, bike,
  bus, rideshare. The reasons: too far to walk, no range left, no bus after midnight, a broken vehicle, too much to
  carry, or the weather. The Go screen shows the mode of each trip and each reason.
- **Range:** the e-bike and the e-scooter have a daily range. A trip past the range left today falls back.
- **The motorcycle license:** a $120 fee and a 4-hour test at the DMV place on the map (8 AM to 5 PM). Until the
  player passes, the motorcycle cannot be ridden.
- **Old saves:** a save with a car keeps the car as the default mode.

## The carry limit

- The tote space is the carry of the mode of the trip that brought the player to the place.
- A **folding cart** upgrade adds 8 spaces to a slow mode (a walk, a bike, a moped, the bus).
- Sealed product that the player buys at a store counts as a load. The load goes with the player from place to place
  (`GameData.carry`) until they get home, and End Day empties it. When the mode cannot carry the load, the trip is a
  rideshare. The rain roll on an open trip covers every carried item.
- Table gear at a show, a meet, or the flea market needs a car or a rideshare.

## Weather

- Each day has a seeded forecast. The odds: clear 70%, rain 22%, storm 8%. In December, January, and February: clear
  60%, rain 12%, snow 20%, storm 8%. The hub and the Go screen show today and tomorrow.

| Weather | A walk or an open vehicle | The bus or a car | Blocks |
| --- | --- | --- | --- |
| Clear | × 1.0 | × 1.0 | none |
| Rain | × 1.25 | × 1.0 | none |
| Snow | × 1.6 | × 1.2 | bikes and e-scooters |
| Storm | × 1.5 | × 1.2 | every two-wheeler |

- **Water damage:** on a rainy trip by an open mode, each sealed item that the player carries has a 3% chance of shelf
  wear. A **dry bag** upgrade ($25) stops it.
- **Turnout by venue:**

| Venue | Rain | Storm | Snow |
| --- | --- | --- | --- |
| Indoor walk-in place (the store, a game shop, a mall show) | × 0.9 to × 1.2 (× 0.95 to × 1.25 on a busy street) | × 0.8 | × 0.85 |
| Indoor planned event (a regional show, league night) | × 0.95 | × 0.8 | × 0.85 |
| Outdoor place (the flea market, a garage or estate sale, an outdoor meet) | × 0.6 | closed | × 0.5 |

- The day's report says why the turnout changed.

## Theft

- When the player leaves a stop, a thief can take the vehicle that the last leg used. The chance at each stop:
  0.8% for a bike, an e-bike, or an e-scooter; 0.15% with a **U-lock** ($45 upgrade); 0.3% for a moped or a
  motorcycle.
- After a theft, the trip goes on by the next mode in the order. Insurance does not pay for it, and a loan stays.
- The car break-in in docs/53 does not change.

## Deliveries

Every mode except a walk, the bus, and a rideshare can do the delivery side job ([49-delivery-side-job.md](49-delivery-side-job.md)).
The shift starts at the default mode and goes down the fallback order.

| Mode | Drops an hour | Reach from the start | Cost |
| --- | --- | --- | --- |
| Car | × 1.0 | any | gas at the car's mpg |
| Motorcycle, moped | × 1.0 | any | gas at the vehicle's mpg |
| E-bike | × 0.8 | 4 miles | the monthly power only |
| E-scooter | × 0.75 | 3 miles | the monthly power only |
| Bike | × 0.6 | 3 miles | none |

- A shift on an e-bike or an e-scooter stops when its range ends. The shift uses that range.
- Rain cuts the drops of a rider in the open to × 0.85 and adds 10% to the tips. A car feels neither.
- Snow and storms block the two-wheelers. A car can deliver in any weather.
- The Job screen shows the mode of the shift, its drop share, its reach, the range left, and the reason each faster
  mode did not go. The Start button and the shift use the same check (`deliveryBlock`).

## UI walker

`tools/ui-walk/build_checklist.py` has entries for the buy sheets, the sell and scrap dialogs of a car and of a
vehicle, the Getting around screen with three vehicles (`-uistate vehicles`), and the Job screen with an e-bike
delivery shift (`-uistate deliveryebike`). A moped fixture is `-uistate moped`, and a broken one is
`-uistate brokenmoped`.
