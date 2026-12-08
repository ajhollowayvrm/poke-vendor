# Time and the Day

**Status: built.** The clock, End Day, the job ladder with the job board, time off, sick days, unexcused skips, quitting, rent, and late nights with the morning choice (`Model/Job.swift`). Time-cost actions can run to 2 AM.

How the game measures time: the clock, the day's hours, game days, the
day job, rent, and late nights. This doc gives numbers to the day
structure in [01-premise-and-loop.md](01-premise-and-loop.md#day-structure).

For when events happen during the week, see
[17-calendar-and-events.md](17-calendar-and-events.md).

## The clock

Time is in hours, on a clock.

- A day has **16 waking hours**, from **7 AM to 11 PM**. The other 8
  hours are sleep.
- Every time-cost action takes a block of clock time. Two actions
  cannot use the same hours.
- Free actions take no time. The player can do them at any hour,
  including after 11 PM.

The clock makes the time of day matter. Events can happen at set
times, for example a morning garage sale or an evening league night.
The timing multiplier on social media reach also connects to the clock
(see [06-social-media.md](06-social-media.md#virality-and-reach)).

## Ending a day

The player ends the day with an **End Day** button. The day does not
end by itself when the hours run out. With no hours left, the player
can still do free actions until they tap End Day.

## Game days

The game counts time in game days, not real calendar days. Each tap on
End Day moves the game forward by 1 day.

### The calendar

**Status: built** (`Model/GameCalendar.swift`).

A new run starts on **Monday, January 1, 2029**. The game uses the real
calendar of 2029 and the years after it, with leap years. Day 1 is a
Monday, so the work week starts on Day 1. The hub and the Calendar show
the date, for example "Monday, January 1". The day number stays under the
date.

The date sets these things:

- **Seasons** and the month on the Calendar (see
  [05-pricing-and-market.md](05-pricing-and-market.md#seasons)).
- **Rent** and the monthly business costs, on the 1st of each month (see
  [Rent](#rent)).
- **The new year**: on January 1, rent rises and the sick days come back.

Store lease rent, store overhead, sales tax, loans, and the other costs
stay on cycles of 28 days.

A save from before the calendar has no start date. Its Day 1 is the Monday
of its old random start week in 2029, so its weekdays and seasons stay
the same.

Every wait that is measured in days moves forward by 1 day on End Day:

- Grading turnaround (see [10-grading.md](10-grading.md#turnaround)).
- Shipping delivery time, for a sale (see
  [15-selling.md](15-selling.md#shipping)) and for an online purchase
  (see [12-acquiring-product.md](12-acquiring-product.md#where-bought-product-goes)).
- Holds at the local game shop.
- A Facebook Marketplace pickup or meetup set for a later day.

## Travel

The player is always at one place, and travels between places (see
[proposals/travel.md](proposals/travel.md)). A new run has no car: the
player takes the bus or a rideshare until they buy one (see
[53-cost-of-living.md](53-cost-of-living.md)). Each drive takes the
distance on the town map at the car's minutes a mile (2.4, 2.2, or 1.8),
times the traffic, plus parking. The traffic has rush
hours on weekdays, a daily mood, and on some days an accident or
roadwork. Each drive costs gas at the day's price.

A visit includes its drive: the Today rows and the store list show the
drive time. A stream, a video edit, and Rip & Ship shipping happen at
home, so the drive home comes first. End Day away from home adds the
drive home, and those minutes count toward a late night.

## Starting hour values

These values are a starting point for balancing, not final numbers. The
drive is on top of each value.

| Action | Hours |
| --- | --- |
| Free actions (online buys, listings, quick posts, grading submissions) | 0 |
| Garage sale (near or far) | 2.5 |
| Estate sale | 3.5 |
| Camping a store drop | 6 |
| Local meet | 3 |
| Live stream (including Whatnot) | 2 or 3, which the player picks. End stops it early, and the unused hours go back to the day. |
| Store run stop | 5 minutes to look (8 at a game shop), 1.5 minutes an item, and a checkout line |
| Facebook Marketplace pickup or meetup | 15 minutes |
| Storage unit | 15 minutes |
| Vending machine | 20 to 25 minutes |
| Day job | 8, from 9 AM at the job |
| Card show | All 16, for each day of the show, with the drive home inside |

## The day job

The player starts with a day job. The job pays cash, and it takes 8
hours of the day. It is what funds the first inventory, before the
trading business can pay for itself.

### Schedule

- The job is a fixed weekday shift: **Monday to Friday, 9 AM to 5 PM**.
- The game therefore has a weekly calendar, with weekdays and
  weekends.
- On a work day, the player has the morning before 9 AM and the
  evening after 5 PM for other actions.
- The job is a place. The player drives there by 9 AM, and is at the
  job at 5 PM. A late arrival is unpaid, and 3 late days in one week
  count as one skipped day. The paycheck shows the late minutes, and a
  final paycheck takes them off too. A hire after 9 AM has no shift
  that day. After a late night, the morning choice says how late
  sleeping in makes the player.

### Pay

The job pays a **weekly paycheck**, every Friday. Each paycheck is a
cash-in entry in the Wallet ledger (see
[08-ui-direction.md](08-ui-direction.md)).

The paycheck is the take-home amount, after tax. The paycheck has no
other tax. The game taxes only the card business (see
[26-taxes.md](26-taxes.md)).

### The job ladder

The player starts at the first job. Over time, the player can change
to a better job. A better job pays more, gives more sick days, and
accrues time off faster.

| Job | Hourly pay | Weekly paycheck | Sick days | Time off accrues |
| --- | --- | --- | --- | --- |
| Retail associate (start) | $16 | $640 | 5 | 1 day every 5 weeks |
| Warehouse lead | $21 | $840 | 6 | 1 day every 4 weeks |
| Office coordinator | $27 | $1,080 | 8 | 1 day every 3 weeks |
| Project manager | $38 | $1,520 | 10 | 1 day every 2 weeks |

The pay values are set. The other values in this section are a
starting point for balancing.

### Finding a better job

- A **job board** lists open jobs. Applying is a free action.
- A job on the ladder opens to the player after **26, 39, or 52 weeks** of
  work at the job below it (130, 195, or 260 workdays). Time at a higher job
  also counts. The office jobs also need a course (see
  [53-cost-of-living.md](53-cost-of-living.md#the-job-ladder)).
- A player without a job can apply to any job that their past work
  history has opened.

### Getting a job

Getting a job is always a dice roll.

- The player applies to a job, and the game rolls for the result.
- The player can apply to the same job **only once per day**.
- A player can apply to several different jobs on the same day.

| Job | Chance of getting hired |
| --- | --- |
| Retail associate | 90% |
| Warehouse lead | 60% |
| Office coordinator | 45% |
| Project manager | 30% |

### Sick days and time off

The player can skip a work day, for example to camp a store drop.
There are two ways to skip a day with pay:

- **A sick day** works on the same day. The player decides that
  morning.
- **Time off** must be booked in advance. The player cannot use it on
  the same day.

Rules:

- Sick days reset every **52 weeks**.
- Time off accrues slowly (see the job ladder above), and unused time
  off carries over.
- When the player quits or gets fired, unused sick days and time off
  are lost.

### Skipping without a sick day or time off

A skipped day with no sick day and no time off is an **unexcused
skip**.

- The day is unpaid: that day's pay comes out of the weekly paycheck.
- The day has a chance to get the player fired. The chance grows with
  each unexcused skip:

| Unexcused skip | Chance of getting fired |
| --- | --- |
| First | 25% |
| Second | 50% |
| Third | 100% |

The count goes back to zero after 4 weeks with no unexcused skip.

### Quitting

- The player can quit at any time. Quitting trades a safe paycheck for
  full-time trading, and it is a big moment in a run.
- If the business fails, the player can try to get a job again. The
  dice roll means that this can take several days.

## Rent

The player must pay rent. Rent is a fixed cost that does not stop when
the player quits the job or when sales are slow. Rent is a cash-out
entry in the Wallet ledger.

- **Amount**: $1,400 (it was $1,200 before [53-cost-of-living.md](53-cost-of-living.md)).
- **Due**: on the 1st of each month. The first rent is due on
  February 1. The storage unit, the bookkeeper, and the home upkeep are
  due on the same day.
- **Rise**: +5% on each January 1.
- **Warning**: the game warns the player 3 days before rent is due.

With the starting job, a month of pay is about $2,770. After rent, the
living costs, and the car, about $700 is left for trading (see
[53-cost-of-living.md](53-cost-of-living.md)).

**If the player cannot pay rent, the game is over.** The run ends. A line of
credit with overdraft protection pays the gap when it has the credit
(see [27-debt-and-loans.md](27-debt-and-loans.md#overdraft-protection)).

Rent is what gives quitting and unemployment a real risk: with no
paycheck, the business must cover the rent. The local game shop's
buylist is the last-resort way to raise cash before rent is due (see
[15-selling.md](15-selling.md#the-local-game-shop)).

## Costs that grow

**Status: built** (`Model/LateGame.swift`). Rent rises by 5% each year. A large
stock needs a storage unit (see [37-storage.md](37-storage.md)), and large sales need
a bookkeeper. Two large purchases are in Upgrades: a warehouse removes the home space
limit, and a home ends rent, adds upkeep, and holds more stock.

A job that ends before Friday pays the days worked since the last payday. A
weekend hire is paid for the whole next week.

## Late nights

The player can stay up past 11 PM. The hours after 11 PM come out of
sleep. A video edit that has no free slot also adds its hours to the late
hours at End Day (`editLostHours`). The lost hours have no cap: `lateHours` is the hours past 11 PM plus `editLostHours`.

The next morning, the player chooses one of two options:

- **Start on time, but tired.** The day starts at 7 AM. For that day,
  the player's haggling and eyeball estimates are worse (see
  [10-grading.md](10-grading.md#eyeball-vs-paid-reveal-vs-permanent-upgrade-for-every-subgrade)
  and [14-counterfeit-risk.md](14-counterfeit-risk.md#detection-the-same-reveal-pattern-as-grading)).
- **Sleep in, and be fine.** The day starts later, by the hours of
  sleep that the player lost. There is no penalty other than the lost
  time.

### How tired

The tired penalty grows smoothly with the hours of lost sleep. It has no step and no cap on the hours. It has a ceiling on
the penalty itself:

penalty = 0.6 x (1 - e^(-hours / 4))

`GameStore.tiredPenalty(lateHours:)` computes it. `tiredFactor` is 1 less the penalty. Haggling and the eye for fakes
multiply by the factor.

| Hours lost | Penalty (haggling and eyeball estimates) | Label |
| --- | --- | --- |
| 0.5 | 7% | none |
| 1 | 13% | Tired |
| 2 | 24% | Tired |
| 3 | 32% | Exhausted |
| 6 | 47% | Exhausted |
| 12 | 57% | Exhausted |

The label is Tired from a 10% penalty and Exhausted from 25%. The ceiling is 60%.

**Sleep in** costs time in a straight line: the day starts `lateHours` after 7 AM, and never after 11 PM. Six lost hours
start the day at 1 PM. Sleeping in has no other penalty.

These values are a starting point for balancing. They are in `Balance` (`Model/Job.swift`): `tiredMaxPenalty`,
`tiredScaleHours`, `tiredLabelFrom`, `exhaustedLabelFrom`.
