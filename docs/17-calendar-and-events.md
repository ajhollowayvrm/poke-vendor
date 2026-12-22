# Calendar and Events

**Status: built.** Recurring entries (work, payday, the four weekly meets), posted entries (garage and estate sales, restock days), scheduled entries (shows, rent, streams, time off, meetups), and surprise entries (Pokemon Center drops and the alert banner for opportunities). Hidden garage sales come from follower tips. The numbers are in [19-prototype-values.md](19-prototype-values.md).

When things happen: the weekly calendar, how far ahead the player sees
each event, and how arrival time changes a result. This doc builds on
the clock and game days in [16-time-and-day.md](16-time-and-day.md).

The goal comes from
[01-premise-and-loop.md](01-premise-and-loop.md#multi-day-commitments):
most events are visible in advance, so planning pays off, and rare
surprises arrive with little or no notice.

All days, times, counts, and chances in this doc are starting values
for balancing.

## The calendar screen

The hub's Calendar row opens the next 6 weeks, one row for each day.
The game has these entries now: the work shift, payday, rent, card
shows, deliveries, grades that come back, and auctions that end. A card
show opens its detail screen. The other entries in this doc wait for
their systems.

## Four kinds of calendar entries

| Kind | Notice | Examples |
| --- | --- | --- |
| **Recurring** | The same day and time every week | The work shift, the Friday paycheck, league night at the local game shop, fixed weekly meets |
| **Posted** | 2 to 3 days ahead | Garage sales, estate sales, store restock days (the targets for camping) |
| **Scheduled** | Weeks ahead | Card shows, rent due |
| **Surprise** | No notice | Pokemon Center drops, stock found on a store run, the hub's alert-banner opportunities |

## Recurring entries

These happen at the same day and time every week, so the player can
build a routine around them.

| Entry | When | Where | Opens |
| --- | --- | --- | --- |
| Work shift | Monday to Friday, 9 AM – 5 PM | The job | From the start |
| Paycheck | Every Friday | — | From the start |
| Trade-in night | Monday, 6 – 8 PM | The game shop without league night that week | From the start |
| Card auction | Tuesday, 6:30 – 9 PM | The community center | From the start |
| Trade night (meet) | Wednesday, 6:30 – 9 PM | A community center | From the start |
| League night | Thursday, 6 – 9 PM | The local game shop | From the start |
| Pack night | Friday, 7 – 10 PM | The game shop without league night that week | From the start |
| Park swap (meet) | Saturday, 1 – 4 PM | A park pavilion | From the start |
| Trading circle (meet) | Sunday, 2 – 5 PM | A member's home | Reputation tier 1 (see [04-reputation-and-followers-unlocks.md](04-reputation-and-followers-unlocks.md#reputation-tiers)) |

### What league night gives

League night gives two things:

- **Trades** with the shop's regulars. It works as a small meet.
- **Shop standing.** Each league night the player attends adds a small
  amount of standing with that shop (see
  [12-acquiring-product.md](12-acquiring-product.md#the-local-game-shop)).

### Monday, Tuesday, and Friday

AJ asked on 2026-12-21 for something to do every day. Before that, these
days had no fixed event.

- **Trade-in night (Monday).** The shop puts out the weekend's trade-ins,
  and 2 or 3 people have binders out. Every price is 15% lower than
  normal. The player only browses, with a bag. +1 standing with the shop.
- **Card auction (Tuesday).** Live lots, and the player can sell 3 items.
  See [76-card-auction.md](76-card-auction.md).
- **Pack night (Friday).** The crowd wants packs to open right now, and
  38% of the visitors sell a card that they just pulled. The player can set
  up a spot or browse. +1 standing with the shop.

The two shops take turns. The shop with league night on Thursday has no
Monday or Friday event in that week.

### Browse a meet

The player can go to any meet or to league night without a spot. The
hub's meet row asks: "Set up a spot and deal" or "Just browse".

- **No spot.** Nothing of the player's is for sale, so no buyers come.
- **A bag.** The player packs a bag first, the same as a walk-in at a
  card show (see
  [29-packing-and-crowds.md](29-packing-and-crowds.md#a-bag-for-walk-ins)).
  The bag holds the items to trade.
- **Binders.** Other people have binders out: 3 to 5 at trade night,
  2 to 4 at the park swap, 3 to 4 at the trading circle, and 1 to 3 at
  league night. A binder is a collector clearing out. The player can buy
  and trade. League night also has the shop's case.
- **People come up.** Each first look through a binder has a 40% chance
  that someone comes up with a card to sell.
- **The same visit.** Browsing counts as the visit for the day. League
  night still gives shop standing.

## Posted entries

These appear on the calendar **2 to 3 days before** they happen. This
is the same as real listings, which go up midweek for the weekend.

| Entry | Days | Window | How many |
| --- | --- | --- | --- |
| Garage sale | Friday to Sunday | 7 AM – 1 PM | 3 to 6 each week |
| Estate sale | Thursday to Saturday, one sale runs all 3 days | 8 AM – 3 PM each day | 0 to 2 each week |
| Store restock day | Usually a weekday | Starts at 8 AM | Each big retail store posts one about every 2 weeks |
| Card machine restock | Any day, 2 days ahead (4 with the machine map app) | An hour from 10 AM to 4 PM | A grocery machine and a pharmacy machine, each about every 10 days |
| Vendor stock (alert) | The vendor day of an alerted chain | The vendor hour | Only for a player with a restock alert (see [34-flippers-and-retail-limits.md](34-flippers-and-retail-limits.md#restock-alerts)) |

Camping targets a posted restock day (see
[12-acquiring-product.md](12-acquiring-product.md#camp-a-store-drop-event-time-cost)).
A restock day usually falls on a weekday morning, so camping usually
needs a day off work.

Two or three days of notice leaves time to book time off for a weekday
event, because time off must be booked in advance (see
[16-time-and-day.md](16-time-and-day.md#sick-days-and-time-off)). A
player who sees an event too late can still use a sick day.

### Hidden garage sales from follower tips

Some garage sales never appear as posted entries. Only a follower tip
reveals one (see
[06-social-media.md](06-social-media.md#growth-and-monetization)).
Tips start at follower tier 1. The tip card shows the place, the day,
and a one-line hint. "Add to calendar" puts the sale on the calendar.
A player with no social media account never sees these sales.

### Arrival time: early gets the best

A garage sale or an estate sale runs for a window of hours. Other
buyers arrive too, and they take the good cards first.

- The player who arrives at the start has the full chance of good
  cards.
- Each hour after the start keeps **75%** of the chance from the hour
  before. For example: 100% at the start, 75% after 1 hour, 56% after
  2 hours, and 32% after 4 hours.
- The player can arrive until 15 minutes before the sale closes. A
  later arrival shows "Closes at ... before you get there". The flea
  market has the same rule for a walk-in. A flea market table still
  needs an arrival 1 hour before close for its setup.

- **Sealed product:** a garage sale has 1 to 3 chances at an old
  sealed item, and an estate sale has 1 to 4. Each chance hits 75% of
  the time. Half of the items are vintage, and half are older. A garage
  sale item is worth $1,500 at most, and an estate sale item $6,000 at
  most.

This makes the clock matter. A morning sale competes with sleep after
a late night (see [16-time-and-day.md](16-time-and-day.md#late-nights)),
and a weekday sale competes with the work shift.

### Estate sales: three days

An estate sale runs Thursday to Saturday. Each day, other buyers have
taken more, and the prices drop:

| Day | Good cards left | Prices |
| --- | --- | --- |
| Thursday | The most | Full price |
| Friday | Fewer | 25% off |
| Saturday | The fewest | 50% off |

A weekday job makes this a real choice: book time off for the best
pick on Thursday, or wait for Saturday's low prices and take what is
left.

## Scheduled entries

Card shows and rent appear weeks ahead, because they need real
planning. A scheduled live stream appears when the player schedules it.

- **Card shows**: 1-day local shows and 2-day regional shows, up to 6
  weeks ahead (see [20-card-shows.md](20-card-shows.md)).
- **A scheduled live stream**: the player puts a stream on a later
  day, any number of days ahead. Followers see it, so it brings more
  viewers. A missed scheduled stream costs followers and authenticity
  (see
  [06-social-media.md](06-social-media.md#live-streams-time-cost-action)).
- **The distributor decision day**: 14 days after the player applies for a
  hobby distributor account (see [12-acquiring-product.md](12-acquiring-product.md)).
- **The Rip & Ship ship deadline**: 2 days after the rip, for each open
  order (see [06-social-media.md](06-social-media.md#rip--ship)).
- **Rent due**: every 4 weeks, with a warning 3 days before (see
  [16-time-and-day.md](16-time-and-day.md#rent)).
- **Tax due**: sales tax every 4 weeks, and estimated income tax every
  13 weeks, each with a warning 3 days before (see
  [26-taxes.md](26-taxes.md)).

## Surprise entries

These have no notice.

| Entry | How often | Details |
| --- | --- | --- |
| Pokemon Center drop | About 3 every 4 weeks | A random day. The drop stays open for that day (see [12-acquiring-product.md](12-acquiring-product.md#pokemon-center-drops)). |
| Stock on a store run | On arrival only | The player learns what a store has only when they arrive, unless a restock alert covers the chain (see [12-acquiring-product.md](12-acquiring-product.md#local-stores-store-run-time-cost)). |
| Target.com drop | Usually Friday | One hot product at MSRP. The player gets 1 attempt a day, or 2 with the checkout bot (see [12-acquiring-product.md](12-acquiring-product.md#big-store-sites)). |
| Drawing result | The morning after the draw | The Walmart drawing is on Wednesday. A chain at strictness level 3 draws on its vendor day. |
| Surprise opportunity | 1 to 2 every 4 weeks | An alert banner on the home hub, with 0 to 1 day of notice (see [08-ui-direction.md](08-ui-direction.md)). |

## Store events

A store with the play tables shows its events on the calendar, on the
open days only (see [22-own-store.md](22-own-store.md#events)).

| Entry | Days | Window | Details |
| --- | --- | --- | --- |
| Friday tournament | Friday | Evening | Entry fee shown. Prizes are loose packs from the store |
| Pokemon League | Saturday or Sunday, the player picks | Morning | Entry fee shown, or "Free entry". A promo card for each player |

## A typical week with the day job

- **Weekday mornings (7 to 9 AM)**: a short window. Free actions, or a
  quick store stop before work. Vendor days fall from Tuesday to
  Saturday, at 8, 10, 13, or 16. The work shift runs from 9 AM to 5 PM,
  so only a vendor at 8 AM fits a work day. A vendor at another hour
  needs a day off, or a Saturday.
- **Weekday evenings (5 to 11 PM)**: Monday trade-in night, the Tuesday card
  auction, Wednesday trade night, Thursday league night, Friday pack night, store runs, live streams, and Facebook Marketplace
  meetups.
- **Weekends**: garage sales, Saturday estate sale discounts, the
  Saturday park swap, the Sunday trading circle, and card shows.
- **Days off work**: Thursday estate sales and camping a weekday
  restock day.
- **Any time**: free actions, such as online buys, listings, quick
  posts, and grading submissions.

## No new set releases

The set list is fixed. No new sets release during a run. Every drop,
restock, and store shelf uses sets that already exist (see
[13-sets.md](13-sets.md)).

Because of this, the game has no prereleases and no preorders. The
local game shop's weekly event is league night, and it offers holds on
hot product, not preorders.
