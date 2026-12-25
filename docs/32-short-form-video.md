# Short-form video

> **Changed on 2026-12-02:** schedules, creator fatigue, the P&L from $0, the Pokédex challenge, Opening Cool Stuff,
> and the master set chase changes are in [52-series-update.md](52-series-update.md). Where they disagree, that file is
> correct.

**Status: built** (`Model/Shorts.swift`, `Social/ShortsViews.swift`). The numbers are first guesses. See
[Open topics](#open-topics).

Short-form video is a new content type in the one social media presence
(see [06-social-media.md](06-social-media.md)). The player makes a
short from something that happened in the game: a rip, a day of the
business, a show visit, or a grading return. Most shorts belong to a
**series**. A series builds momentum with each episode and ends with a
finale.

The game keeps one social presence. It does not split into TikTok and
YouTube. The rules below take the parts that both platforms share.

## Research (2026)

Creators post these card formats as short-form video:

| Format | What happens | Why it works |
| --- | --- | --- |
| Rip until I hit | The creator rips until a pull reaches a target value or a chase card. | The open end and the near misses keep viewers watching. |
| Rip and give away | The same, but the hit goes to a viewer or a kid. | Good will and new followers. |
| P&L challenge | "Day 14: I started with $100." Each short shows the running profit or loss. | Viewers come back each day for the result. |
| Daily series | "One pack a day for 365 days." | A fixed schedule brings viewers back. |
| Show vlog | Buys, haggles, and trades at a card show. | The deal is the story. |
| Grading reveal | "PSA 10 or not?" for a batch of slabs. | Suspense in a few seconds. One reveal of 16 cards had about 34,000 likes. |

- Plain pack openings are now too common. Openings with a hook or a
  challenge do better.
- Some viewers see rip content as gambling. One large streamer destroyed
  cards on stream to mock the trend.

What short-form video pays:

| Source | Real numbers |
| --- | --- |
| YouTube Shorts ad share | About $0.03 to $0.10 for each 1,000 views. |
| TikTok Creator Rewards | About $0.40 to $1.00 for each 1,000 qualified views. Only videos of more than 1 minute qualify. The program needs 10,000 followers. |
| Brand deals | The largest source. About $500 to $2,000 for each post at 100,000 followers. |
| Shop affiliate links | About 13% commission. |

**The lesson for the game:** views pay very little. The money comes from
what the followers bring: sponsor deals, stream viewers, and sales.

Sources: Primagames (a rip that ran long), Lemon8 ("can't eat until I
make money opening packs"), chaindesk ("Complete set in 151 minutes"),
Pokemon Pricing (openings are too common), the TikTok Pokémon TCG
discover page (grading reveals), Ginx (the gambling backlash),
InfluencerMarketingHub and AIR Media-Tech (Shorts RPM),
InfluencerMarketingHub and ttcalculator (TikTok Creator Rewards), Stack
Influence (brand deals), Branvas (affiliate commission).

## What a short is

- **A short needs a social account**, as every post does.
- **A short takes editing time:** 20 minutes for a normal episode, and
  45 minutes for a long video (a finale or a show vlog). The time comes
  out of the day. The hour never blocks a post. After 11 PM, the edit runs
  late, and the hours past 11 PM come out of sleep (see
  [16-time-and-day.md](16-time-and-day.md#late-nights)). With no free
  slot (a visit, a stream, a shift at the store, or past 2 AM), the video
  posts now. The clock stays, and the edit hours count as lost sleep
  tonight. End Day adds them to the late hours, up to 3 hours.
- **A short reaches people through the algorithm, not only through
  followers.** A small account can get many views, and a short goes
  viral more often than a quick post. See [Reach](#reach).
- **A short is a post** for the other social rules. It counts toward the
  3 posts of a day that gain followers.
- **A short adds 0.05 burnout**, less than a quick post (0.12 to 0.2). A
  series is planned content, not spam. Two daily series add 0.1 a day,
  the same as the daily recovery. Quick posts on top still raise it.
- **A short shows true numbers.** The game makes the short from what
  happened. The player cannot change the value of a pull or the P&L.

## Series

A series is a run of episodes in one format.

- **Start.** The social hub has "Start a series". The player picks a
  format and its settings. The game names the series, for example
  "Rip until I hit $500".
- **Limits.** The player can run 2 series at a time, and one series of
  each format.
- **One episode a day** for each series.
- **Momentum** starts at 1.0. Each episode adds 0.1, up to 2.0. Momentum
  multiplies the reach of the episodes.
- **Missed days.** The daily formats (Rip until I hit, and the P&L
  challenge) expect an episode each day. Each day with no episode takes
  0.15 off the momentum, down to 1.0. After 3 days in a row with no
  episode, the series dies: followers −1% and authenticity −0.05. The
  event formats (show vlogs and grading reveals) lose 0.1 of momentum
  each week with no episode, and they do not die.
- **The finale** is a long video. It has 2 times the reach, and it can
  gain 2 times the normal follower limit.
- **Ending early.** "End series" stops a series. A daily series that
  ends before its finale costs authenticity −0.05 ("the creator quit").

## Formats

**Chase a card** (a hunt for one printing of one card) has its own file: [84-chase-a-card.md](84-chase-a-card.md).

### Rip until I hit

The player rips, on film, until a card reaches the target.

- **Settings:** a target value: $100, $250, $500, $1,000, or $5,000.
- **Filming.** While the series runs, a rip in Normal or Fast mode can be
  an episode. Sift and Hits only cannot, because the viewers want to see
  each reveal (as on a live stream). A P&L recording and a wheel rip can be
  Hits only (see Record & Rip). The summary of the last pack has
  "Post episode", or "Post the finale".
- **An episode** is one rip, the whole queue. The series counts the packs, the
  money spent (the amount paid for the opened product), and the best
  card so far.
- **Episode quality** comes from the best card of the rip, as a pull
  reveal does. A **near miss** (a card of 70% of the target or more)
  adds 0.3. Each 25 packs in the series adds 0.1, up to 0.5, because the
  suspense grows.
- **The finale** is the rip that pulls a card at or above the target. The
  rip summary shows "Post the finale". The finale quality adds 0.5, and
  more for a hit after a long series.
- **Give it away.** The finale can give the hit away to a viewer. The
  card leaves Inventory. Followers gain 3 times the finale limit,
  authenticity +0.10, and reputation +2. A giveaway always costs the full
  value of the card.
- **The gambling backlash.** After $1,000 spent in a series with no hit,
  each episode has a 20% chance of a backlash: comments say "this is
  just gambling". It costs authenticity −0.03. It also adds drama bait
  of 0.15 (at most 0.5), which raises the chance that a rival creator
  posts a callout about the player (see [35-callouts.md](35-callouts.md)).
  The bait halves each week.

### Record today's episode

The main way to make a daily episode.

1. Each daily series card in the social hub has "Record today's
   episode" until today's episode is up.
2. The button opens a picker of the sealed product in Inventory: no
   status, not in the PC. For the P&L challenge, the picker shows only
   items that can join, with what each one takes from the challenge
   cash.
3. "Record & Rip" starts the normal rip, recorded for that series only.
   P&L items join the challenge first. The P&L picker has a "Hits only"
   toggle. With it on, the rip is a Hits only rip, and the episode keeps
   full quality.
4. The summary of the last pack has the post button (see Record & Rip
   below).

The P&L card also has "Post today's episode without a rip", for a day
with sales and no rip.

**Give away everything.** For "Rip until I hit" and Opening Cool Stuff, the record step has a switch that promises
every card of the rip to viewers. The episode then reaches 1.5 times as far. The rip summary also offers the choice after
the episode is up ([58-social-giveaway.md](58-social-giveaway.md), The episode giveaway).

### Record & Rip

The player films a rip on purpose for the running series.

- **The button.** A sealed item has "Record & Rip" when a running series
  can take a rip of it. The button is in Inventory select mode and on
  the item's detail screen. It is not there when no series can take the
  rip.
- **Which series.** "Rip until I hit" takes any rip. The P&L challenge
  takes a rip of items that are in the challenge, or that can all join
  it (the same rules as "Challenge", and the challenge cash must cover
  all of them). A series with an episode today takes no more.
- **The rip records for every series that can take it.** Items that can
  join the P&L challenge join it before the rip, so the pulls and the
  bulk join too.
- **A recorded rip** shows "REC" next to the mode control. It allows
  Normal and Fast only. Sift is off, because the viewers want to see each
  reveal. Hits only is on only for a P&L recording that the player picks
  it for in the Record sheet, and for a wheel rip (always Hits only,
  [59-wheel-challenges.md](59-wheel-challenges.md)). A rip for Rip until I hit
  has no Hits only.
- **A Hits only P&L rip** counts as any rip: the cards, the bulk, and the
  loose packs join the challenge at market, and the costs are the same.
- **The summary of the last pack** says which series the rip was
  recorded for. It has a post button for each one: "Post episode" (or
  the finale) for Rip until I hit, and "Post to the challenge" (or the
  P&L finale) for the P&L challenge. Each post takes its own editing
  time.
- **A P&L episode from a rip** shows the day, the value, the P&L, and the
  best pull. Its quality is the better of the P&L quality and the
  quality of the best pull.

### P&L challenge

The player runs a small business inside the business, and posts the
result each day.

- **Settings:** a start amount ($50, $100, $500, or $1,000), a goal (2,
  5, or 10 times the start), and a day limit (14, 30, or 60 days).
- **The challenge cash.** The start amount is a book number, not a
  second wallet. The cash stays in the one wallet.
- **Challenge items.** The player adds items to the challenge from
  "Record today's episode", or from Inventory select mode ("Challenge").
  The item must have no status. What it takes out of the challenge cash:
  - An item bought on or after the day the challenge started: its amount
    paid.
  - An older item: today's market. An old cheap buy cannot pad the P&L.
  - A card pulled during the challenge cannot join on its own. It joins
    with its rip.
  - The cards from a rip of a challenge product join the challenge. So
    does the bulk group of that rip.
  - A sale of a challenge item, on any channel, puts the money after
    fees and shipping into the challenge cash. A lot puts in the share
    of the challenge items, by market.
  - A challenge item does not trade: not to a vendor, a trader, or a
    seller. The challenge counts cash.
  - An item in a lot or in a vending machine is out of the value until
    it sells.
  - A challenge item has a "CHALLENGE" tag.
- **The challenge value** is the challenge cash plus the market value of
  the challenge items. The P&L is the value minus the start amount.
- **An episode** shows the day, the value, and the P&L, for example
  "Day 9: $100 → $164 (+64%)". Episode quality comes from the change
  since the last episode, up or down. A big swing gets more views than a
  quiet day, so a loss is content too.
- **The finale** comes when the value reaches the goal (a win), or on the
  last day (the result). A win adds 1.0 to the quality. A loss at the end
  has normal quality, and no penalty. Ending early costs authenticity.
- When the challenge ends, its items go back to normal Inventory.

### Master set chase

A daily format (AJ, 2026-11-27). The player starts it on a master set
that is started and not complete (Inventory, Master sets).

- One episode a day on the binder: "day 4: 37 of 102, +5 cards". A day
  with no new card can still post, at a lower quality.
- Quality: 0.5, plus 0.15 for each new card since the last episode (at
  most 1.0), plus up to 0.6 for the value those cards added, plus up to
  0.4 as the set nears complete.
- The finale is the episode after the set is complete: a long video
  that reaches 2 times as far, with a 1.0 quality bonus. The series then
  ends. The completion reward of the set itself does not change.
- It counts as one of the 2 daily series, and the missed-day rule
  applies.

### Show vlogs

- **After a show or a meet,** the summary has "Post a show vlog". A vlog
  is a long video, and it is an episode of the "Card show vlogs" series.
  The game starts that series the first time.
- **Vlog quality** comes from the visit: the number of deals, the best
  deal (the most market value over the price), the counters that the
  player won, the trades, the stash buys, a showcase sale, and the
  showcase on the table. A visit with no deal makes a weak vlog.
- **A vlog keeps through the next day.** A vlog needs 45 minutes of
  editing at home. The player can post it the same day or the day after,
  from Social (Shorts). A day-old vlog has 85% of its quality. The hour
  does not block the post. The hub reminder shows while the vlog can post.

### Grading reveals

- **When a grading submission comes back,** the social hub's "New short"
  lists it for 7 days. "Post the reveal" makes a short of the
  submission. It is an episode of the "Grading reveals" series.
- **Reveal quality** comes from the number of cards, the 10s, a Black
  Label or a Pristine 10, and the value change from raw to slab. A
  submission of 10 or more cards adds 0.2.

## Reach

```
views = (200 + followers × 0.25) × quality × momentum × timing × luck
        × (1 − burnout × 0.7) × (0.4 + authenticity) × production
```

- The base is higher than a quick post (40 + followers × 0.35) for a
  small account, and lower for a large one. Short-form reach comes from
  the algorithm more than from the follower count.
- **Luck** is the same roll as a post, but a short goes viral 4% of the
  time (a post: 2%), at 8 to 30 times the reach.
- **A finale** has 2 times the reach.
- **Followers gained** follow the post rule: views × the gain rate, up to
  the daily limit. A finale has 2 times the limit.

## Pay

| Source | Rule |
| --- | --- |
| View pay | From 10,000 followers (tier 2). A normal episode (under 1 minute) pays $0.06 for each 1,000 views. A long video (a finale or a vlog) pays $0.60 for each 1,000 views. The pay collects, and it arrives every 7 days as "Creator payouts" in the ledger. |
| Sponsors | While a series runs, a sponsor offer comes 1.5 times as often. A paid post can be a series episode. A sponsored episode costs authenticity −0.02 to −0.06, by the character of the company ([79-sponsors.md](79-sponsors.md)). |
| Stream traffic | A short with 5,000 views or more adds 10% to the viewers of the player's next stream in 3 days. |

The view pay is small on purpose. A viral finale of 2,000,000 views pays
about $1,200. A normal episode of 20,000 views pays about $1.20.

## Screens

- **The social hub** gets a Series section. Each running series shows
  its format, its episode count, a momentum meter, and its progress: the
  packs and the best card against the target, or the P&L against the
  goal. It has "Post today's episode" when an episode is ready, and "End
  series".
- **"Start a series"** opens a sheet with the formats and their settings.
- **The Shorts box** of the social hub lists the running series, the
  vlog of today's visit, and the grading reveals of the last 7 days, each
  with "Post". With an accepted sponsor deal, "Sponsored episode" makes
  the next short a paid post.
- **The rip summary** of the last pack has "Post episode" or "Post the
  finale", and on a finale "Post the finale and give the card away".
  With an accepted sponsor deal, it also has the switch "Sponsored by",
  or the button "Post a sponsored video" ([79-sponsors.md](79-sponsors.md)).
- **The show summary** has "Post a show vlog".
- **Each daily series card** has "Record today's episode".
- **Inventory select mode** has "Challenge" while a P&L challenge runs.
- **Inventory select mode and the sealed detail screen** have "Record &
  Rip" when a running series can take the rip.
- **The analytics upgrade** shows the reach factors of each short,
  momentum included.

## Values

| Value | Number |
| --- | --- |
| Editing time | 20 minutes. A long video: 45 minutes. Never blocked by the hour; late edits cost sleep |
| Burnout | 0.05 a short |
| Series | 2 at a time, one of each format. One episode a day |
| Momentum | Starts 1.0, +0.1 an episode, at most 2.0. Daily formats: −0.15 a missed day, dead after 3. Event formats: −0.1 a week |
| A dead series | Followers −1%, authenticity −0.05 |
| Ending early | Authenticity −0.05 |
| Rip until I hit | Targets $100, $250, $500, $1,000, $5,000. Near miss (70%) +0.3. +0.1 each 25 packs, at most +0.5. Finale +0.5 |
| Give it away | Followers 3 × the finale limit, authenticity +0.10, reputation +2 |
| Gambling backlash | After $1,000 with no hit: 20% an episode, authenticity −0.03 |
| P&L challenge | Start $50, $100, $500, $1,000. Goal 2×, 5×, 10×. 14, 30, or 60 days. A win +1.0 |
| Grading reveal | Listed 7 days. 10 cards or more +0.2 |
| Reach | (200 + followers × 0.25) × the factors. Viral 4%, 8 to 30 times. Finale ×2 |
| View pay | From 10,000 followers. $0.06 per 1,000 (normal), $0.60 per 1,000 (long). Paid every 7 days |
| Sponsors | 1.5 × as often during a series. A sponsored episode: authenticity −0.02 to −0.06 |
| Stream traffic | 5,000 views or more: the next stream in 3 days +10% viewers |

## Out of scope

- **Separate platforms.** One social presence stays (see
  [06-social-media.md](06-social-media.md)).
- **Trade-up challenges.** The stashes and trades can carry this format
  later.
- **Pack battles** against another creator. A rival creator uses drama
  bait only for callouts.
- **Group breaks** as a short-form format. Breaks are a stream system
  ([85-breaks.md](85-breaks.md)).

## Open topics

- The quality numbers are first guesses. A playtest must check that a
  normal player gains followers from shorts at a rate close to quick
  posts, and that a viral finale is a rare event.
- The P&L challenge needs a check of each sale path, so that every sale
  of a challenge item reaches the challenge cash.
