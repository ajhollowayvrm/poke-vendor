# Cost of living

**Status: built (2026-12-02).** Rent, monthly living costs, cars, the bus and rideshares, car breakdowns, life bills,
and a slower job ladder with courses (`Model/LivingCosts.swift`, `Model/Cars.swift`, `Model/JobCourses.swift`,
`Hub/CarView.swift`, now `Hub/GettingAroundView.swift`).

**Update (2026-12-08):** more ways to travel replace parts of this doc. See
[61-getting-around.md](61-getting-around.md). The car, the bus, and the rideshare rules below stay.

AJ asked for this on 2026-12-02, after an audit of the money. The audit found that the starting job left about
$1,530 each month for cards. A real retail worker with the same costs keeps about $250 to $700. This changes the game
before the store lease. AJ chose that. It is an exception to the rule in the store business plan.

## The goal

On the starting job, with a cheap car, the player keeps about $700 each month for cards. Without a car, the player
keeps about the same, but each trip takes longer. A surprise bill can take a month of savings.

| Each month, starting job | Amount |
| --- | --- |
| Take-home pay ($640 a week) | about $2,773 |
| Rent | −$1,400 |
| Living costs: food $350, utilities and internet $160, phone $60 | −$570 |
| Car insurance (beater) | −$65 |
| Gas for the commute | about −$40 |
| **Left** | **about $700** |

## Rent

- Rent is $1,400 each month. It was $1,200. The median one-bedroom rent in 2026 is $1,388 to $1,519.
- Rent still rises 5% on each January 1.
- On December 1, the landlord sends a notice with the new rent.

## Living costs

On the 1st of each month, with the rent, the game charges the living costs: food $350, utilities and internet $160,
and the phone $60. Car insurance comes on the same day when the player has a car.

- The card can pay them, as it pays rent (`coverBill`).
- When the cash and the card cannot pay them, the game does not end the run. The unpaid amount goes to collections
  (the utility company), and the collector takes a share of each paycheck.
- Living costs are not business costs. Income tax does not count them.
- The ledger categories are **Living costs**, **Car**, **Transit**, and **Medical**.

## Getting around

A new run starts **without a car**. A save from before this change keeps its car (see Old saves).

### Without a car

The player picks the way to travel in the Getting around screen (it was the Car screen). The bus and a rideshare
are below. A walk, a bike, an e-scooter, an e-bike, a moped, and a motorcycle are in
[61-getting-around.md](61-getting-around.md).

| | Bus | Rideshare |
| --- | --- | --- |
| Cost | $1.75 a trip | $3.00, plus $1.40 a mile, plus $0.35 a minute |
| Time | 10 min wait + 5 min walk + 4 min a mile, in traffic | 6 min wait + the car's drive time |
| Hours | 6 AM to midnight | any hour |

- After midnight, the bus does not run. The trip is a rideshare.
- The tote holds the carry of the mode of the trip (docs/61). The car and a rideshare carry 30 spaces, the bus 8.
- The delivery side job needs a car or a vehicle. A walk, the bus, and a rideshare cannot deliver (docs/61).
- A car break-in needs a car. A parked two-wheeler has its own theft risk (docs/61).

### Cars

The Car screen has three used cars for sale. The prices come from the real used car market.

| Car | Price | MPG | Minutes a mile | Insurance a month | Breakdown chance a driving day |
| --- | --- | --- | --- | --- | --- |
| Beater (17 years old) | $4,500 | 21 | 2.4 | $65 | 0.9% |
| Used car (8 years old) | $9,000 | 24 | 2.2 | $140 | 0.35% |
| Newer car (3 years old) | $19,000 | 32 | 1.8 | $190 | 0.1% |

- The player pays in cash or on the card, or takes a **car loan**.
- A car loan needs a 10% down payment. The term is 36 or 48 months, paid every 4 weeks. The rate comes from the credit
  score: 720 and up 7%, 660 and up 11%, 600 and up 15%, below 600 21%. These are close to real used-car loan rates.
- A car loan that goes to collections ends with **repossession**. The lender takes the car and sells it for half of its
  price. The sale pays part of the debt. The rest goes to collections.
- The player can sell the car. A car sells for 60% of its price, less any repair it needs.
- The Better car upgrade is gone. The newer car replaces it. The Cargo van upgrade needs a car.

## Breakdowns

On each End Day after a day that the player drove, the car can break down. The chance is in the table above. The
player sees it in the morning report: the car will not start.

| Problem | Share | Repair | Days in the shop |
| --- | --- | --- | --- |
| Minor (battery, brakes, a belt) | 65% | $150 to $450 | 1 |
| Medium (alternator, starter, a radiator) | 28% | $600 to $1,500 | 2 to 4 |
| Major (transmission, engine) | 7% | $3,500 to $6,000 | 5 to 7 |

- The player chooses on the Car screen: **Repair** or **Scrap**. Scrap pays $400 to $800 and ends the car.
- When a major repair costs more than the car is worth, the screen says so.
- While the car is broken or in the shop, the player travels by bus or rideshare.
- A broken car still costs insurance.

## Life bills

Rare bills come at End Day. Each bill is due in some days. The Wallet lists it, and the player can pay it early.

| Bill | Chance each day | Amount | Due in |
| --- | --- | --- | --- |
| Medical bill (urgent care, a clinic, an ER visit) | 0.12% (about 1 each 2 years) | $150 to $1,200 | 30 days |
| Broken phone | 0.08% (about 1 each 3 years) | $180 to $450 | 7 days |

- On the due day, the game pays the bill from the cash or the card (`coverBill`).
- When it cannot pay, the bill goes to collections.

## The job ladder

The next job opens after a longer time, and the office jobs need a course.

| Job | Opens after | Course |
| --- | --- | --- |
| Warehouse lead | 26 weeks of work (130 workdays) | none |
| Office coordinator | 39 weeks of work (195 workdays) | Office skills certificate · $350 · 6 weeks |
| Project manager | 52 weeks of work (260 workdays) | Project management certificate · $650 · 10 weeks |

- The workdays count the same way as before: days at the job below the next job, or higher.
- The player enrolls on the job board. The course runs in the evenings and takes no hours of the day. It is done after
  its weeks.
- The job board shows what each job still needs.

## Old saves

- A save from before this change keeps a car: the newer car when it had the Better car upgrade, else the used car. The
  game owns it outright. It has no loan.
- An old save gets the new rent, the living costs, the breakdowns, the life bills, and the slower ladder from its next
  day. A job that the player already has stays.
- An old save's open job board keeps its open jobs: a job that was open stays open.
