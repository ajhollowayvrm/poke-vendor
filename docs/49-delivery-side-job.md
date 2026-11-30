# The Delivery Side Job

**Status: built** (`Model/DeliveryJob.swift`, `Hub/JobView.swift`). From the early-game plan, section 6.

| Value | Prototype |
|---|---|
| Sign-up | Free, on the Job screen |
| Pay | $4 a drop, plus $1.10 for each mile of the trip, plus a tip of 0% to 30% of the pay |
| Shift | 1 to 4 hours, chosen at the start |
| Orders | 2.5 an hour, × 1.4 at dinner (5 PM to 8 PM). Heavy traffic makes the gaps longer |
| Trip | A restaurant 0.3 to 2.5 miles from the driver, then a customer 0.5 to 3 miles from it. 5 minutes at the restaurant and 2 at the door |
| Gas | From each drive, at the day's gas price |
| Bad rating day | 5% of shifts. The player keeps 70% of the pay |

- A shift is a time block, the same as a stream. The work shift blocks it: a shift asked for before 5 PM on a work day
  starts after work.
- The player ends the shift at the last customer's door, then drives home or goes on.
- The pay goes in the ledger as "Side job". It is take-home pay, the same as the paycheck, so the game's income tax does
  not count it (AJ, 2026-11-30).
- Measured with `-earlysim`: about $16 net an hour at lunch and $18 at dinner.
