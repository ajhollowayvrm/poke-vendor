# 78. Sell sealed product at local places

The player sells sealed product at each local place that is not a chain. The player must be at the place.

| Place | What it buys | Pay (share of dealer value) | Seal check |
|---|---|---|---|
| Game shop | All sealed product | Buylist rate (50% to 75%), plus the want bonus, 85% maximum | Yes, by fake tier |
| Thrift store | All sealed product | 30%, $75 maximum for each item | No |
| Antique mall | Older and vintage sets | 60% | No |
| Pawn shop | $20 or more | 50% | Yes, finds each fake |

- Each game shop wants one age of sets and one set. The want changes each week.
- The wanted set adds 20 points. The wanted age adds 10 points. The bonuses do not stack.
- Each shop pays the bonus for 4 units each week. After that, it pays the buylist rate.
- A shop does not buy back an item in the week that it sold the item.
- Big stores and the warehouse club do not buy.
- A sale price rounds as a face-to-face deal (`Money.dealRound`).

Code: `Model/SealedSales.swift`, `Buy/SellSealedBox.swift`.
