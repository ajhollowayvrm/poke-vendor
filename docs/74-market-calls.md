# 74. Market calls

**Status: built (2026-12-21).** AJ asked for "a way for you to make calls on the market like the pokeinvestor bros do", and
for something to do every day. Code: `Model/MarketCalls.swift`, `Social/MarketCallsView.swift`. The page is `.marketCalls`,
from the hub, Social, and Market.

## The morning talk

Each day has one topic: a card of $15 or more, a sealed product of $20 or more, or the 10 dearest cards of a set. The hub
shows it in "New today". The page shows the last 28 days and one opinion for each side. The player calls it, or ignores it
at no cost. The seed of the run and the day pick the topic, so the save does not keep it.

## A call

| Choice | Values |
|---|---|
| Target | The topic of the day, a call of another channel, any sealed product, any set, or any card of $5 or more |
| Direction | Up or down |
| Length | 14, 28, or 56 days |
| Conviction | Watching (half), Confident (normal), All in (double) |
| Format | A quick post (free), or a video: the edit time of a short, and 60% more reach |

- A call needs a social account. The limits are 3 calls a day, 10 open calls, and one open call on each target.
- The post adds burnout, as every post does. A better record gives the post more quality.

## The result

The game compares the true price on the last day with the true price on the first day. A move of 5% or more in the called
direction is right. The same move the other way is wrong. A smaller move is even.

- **Right:** followers (0.4% of the audience, at least 8) and authenticity.
- **Wrong:** the player loses 0.3% of the followers, and authenticity.
- The conviction, the length, and the size of the move change both.
- For 3 days, the player can post a victory lap after a right call, or own a miss. Owning a miss gives back half of the
  authenticity.

The page keeps the record: right, wrong, even, the best call, the worst call, and a rank. The ranks are Random guy, Small
investor, Known investor, Respected voice, and Market oracle. A bad record has the rank "Do the opposite".

`-callsim` measures random calls. On 2026-12-21, a card moved up in 36%, down in 33%, and stayed even in 31% of 28-day
windows. Sealed product goes up more often than down in 56 days (39% to 19%), as out-of-print sealed does.

## The pull

With an audience, a call moves its own price: up to 1%, 3%, 7%, and 12% at follower tiers 1 to 4. Conviction and a video
change it. The move takes about 3 days, then fades until day 14. It is a `MarketEvent` of the kind `playerCall`, and it
matches only the one card, product, or set. The result leaves this move out, so a call cannot make itself right.

## The dark side

When the player owns the target, the sheet asks "Say that you own it". A post with no disclosure reaches 25% more people.
If the call is up and the player sells one of those items in the next 7 days, the game records one hidden act:
`pumpAndDump`. It can come out as a callout for greed (docs/35).

## Other channels

BoxHoldBrad, Slab Street, and The PokéInvestor each post a call about every 5 days. Each one has a hidden accuracy: 75%,
50%, or 30%. The seed of the run deals them out. The page shows their records, so the player learns whom to follow and
whom to bet against. A tap on their call opens the same target.
