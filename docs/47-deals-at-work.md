# Deals at Work

**Status: built** (`Model/WorkDeals.swift`, `Hub/MessagesView.swift`). From the early-game plan, section 5.

On some work days, a coworker comes to the player at lunch. The deal comes as a message at End Day of the work day.

| Kind | What happens |
|---|---|
| Sell | A coworker wants one of the player's cards from $5 to $100, at 85% to 105% of market. Or their kid wants a modern card of $8 to $40 that the player may find |
| Buy | A coworker sells an old binder from 1999 at 30% to 70% of its dealer value |
| Trade | A coworker offers a card of 80% to 120% of the value of one of the player's cards |

- **The chance:** 12% of work days, plus 1.5 points for each reputation tier, up to 25%. No job, no deals at work.
- **In person:** a deal at work has no fees and no shipping. A message from work shows an AT WORK tag.
- **The boss:** more than 2 deals at work in one week brings a warning. The third warning in 8 weeks is an unexcused
  skip: the day is unpaid, and the skip counts toward the firing rule of `Model/Job.swift`.
