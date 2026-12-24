# Series Update: Schedules, Fatigue, and New Formats

**Status: built** (`Model/Shorts.swift`, `Model/SeriesSchedule.swift`, `Model/Pokedex.swift`,
`Model/CoolStuff.swift`, `Social/ShortsViews.swift`, `tools/pokedex/`). AJ asked for this on 2026-12-02:

- "Some small changes to the social media series posts: 1. P&L -- This isn't start at a number. It's start at 0 and show
  the true gains or losses of ripping packs. [...] 2. Pokédex Challenge -- Get a card or IR+ for every Pokemon or for a
  specific region etc. [...] 3. Opening Cool Stuff -- similar to should I open it or should I keep it sealed with deep
  pocket monster. 4. Masterset Challenge -- open packs towards a Masterset. These can run at the same time and you just
  switch up the schedule or do alternating days and such."

This file changes [32-short-form-video.md](32-short-form-video.md). Where they disagree, this file is correct.

## AJ's choices

| Topic | Choice |
| --- | --- |
| P&L pulls | Market value now. A graded card counts at its slab value only after a grade reveal of the series. Only cards pulled during the series can be in that reveal. |
| P&L rip cost | What the player paid |
| Pokédex rules | Every option, picked at the start: any card or IR or better; one region or the National Dex. A bigger, longer challenge gets more viewers but is harder and adds more fatigue. |
| Pokédex cards | Pulled and bought cards both count. A bought card makes a weaker episode. |
| Opening Cool Stuff | Each episode is one item. The player opens it or makes a "keep it sealed" video. Both post. |
| Master set chase | Pulled and bought cards both count. A pulled card makes a stronger episode. |
| Schedules | Up to 4 series at a time, each with its own schedule |
| Burnout | The audience burnout meter, and a new creator fatigue meter |

## Schedules

- The player can run **4 scheduled series** at a time, one of each format. Show vlogs and grading reveals post when
  something happens, so they do not count.
- Each daily format has a **schedule**, picked at the start:

| Schedule | Days |
| --- | --- |
| Every day | Every day |
| Every other day | The start day, then every second day |
| Weekdays | Monday to Friday |
| Weekends | Saturday and Sunday |
| 3 times a week | Monday, Wednesday, Friday |
| Once a week | The weekday of the start day |
| Chosen days | The weekdays the player picks |

- A **missed day** counts only on a scheduled day with no episode. Three missed scheduled days in a row kill the series.
- The player can post on a day that is not scheduled. It is a bonus episode. It does not count as a missed day later.
- One episode a day for each series stays.
- The series card shows the schedule and the next scheduled day. The calendar shows the scheduled days.

## Creator fatigue

A new meter, 0 to 100, on the social hub. It is the creator's own energy. The audience **burnout** meter stays as it is.

| Event | Fatigue |
| --- | --- |
| A short | +4 |
| A long video (a finale or a vlog) | +8 |
| A big challenge episode (see the size factor) | × the size factor |
| Each End Day | −5 |

- At **70 or more**, the creator is tired: episode quality is × 0.85.
- At **100**, the creator **burns out**: no episodes on the next 2 days. The rest of the day of that episode stays open,
  so the other series can still post that day. Scheduled days in those 2 days are missed
  days. A series dies after 3 missed scheduled days in a row, so a series dies only when it also missed a scheduled day
  before the burnout. After the burnout, fatigue is 50. (The review on 2026-12-02 found that 3 days killed every daily
  series at every burnout, which did not match "the series can die".)
- No Record & Rip and no episode can start during a burnout.
- The hub shows the meter and a warning at 70.

Example: one daily series adds 4 and End Day takes 5, so fatigue stays near 0. Three daily series add 12 a day, a net
+7, and reach 100 in about 2 weeks. Four daily series reach 100 in about 9 days.

## P&L challenge (changed)

- **Settings:** a day limit (14, 30, 60, or 90 days) and a schedule. No start amount and no goal.
- **It starts at $0.** The P&L shows the true gain or loss of ripping:

  P&L = sales of challenge items + the market of challenge items in hand − the costs

- **The costs:**
  - A rip for the challenge (Record & Rip): **what the player paid** for the ripped items.
  - A grading fee of a challenge card, on the day it goes in.
- **Challenge items:** the cards and the bulk of each challenge rip. Only sealed product can join, and it joins with its
  rip, through Record & Rip. Inventory has no "Challenge" tile: an item that joined with no rip would add its market
  gain to the P&L with no rip. A card that the player bought cannot join.
- **Graded cards:** a challenge card at a grader, or back as a slab, counts at its **raw market on the day it went in**.
  It counts at its slab market only after the player posts the **grade reveal** of that submission. A reveal that the
  player does not post in 7 days never adds the grade.
- **A sale** of a challenge item adds its money after fees, the same as before.
- **An episode** shows the day, the costs, the value, and the P&L, for example
  "Day 9: ripped $210, worth $274 (+$64)". Quality comes from the change since the last episode, the same as before.
- **The finale** comes on the last day, with the result. A P&L above $0 adds 1.0 to its quality.
- An old P&L challenge from a save keeps its numbers: its start amount becomes a cost.

## Pokédex challenge (new)

The player collects one card of each Pokémon in a goal, and posts the progress.

- **Settings:**
  - **The goal:** one region (Kanto 151, Johto 100, Hoenn 135, Sinnoh 107, Unova 156, Kalos 72, Alola 88, Galar 96,
    Paldea 120) or the National Dex (1,025).
  - **The rule:** any card of the Pokémon, or IR or better (Illustration rare, Special illustration rare, Hyper rare,
    Mega Hyper Rare, Secret Rare, Shiny Ultra Rare).
  - **The schedule.**
- **The goal count** is the Pokémon in the goal that have a card of the rule in the game. All 1,025 have a card. With
  IR or better, some have none, so the goal is smaller (for example, 81 of the 151 in Kanto).
- **What counts:** a card that the player gets on or after the start day, pulled or bought, that shows the Pokémon. A
  common or uncommon pull that goes to bulk counts as a pull. A card that shows two or three Pokémon (a TAG TEAM GX, a
  LEGEND) counts for each one. Trainer and tool cards with a Pokémon name (a Spirit Link, a Rotom Phone) do not count.
- **When it records:** after each pack (once for a Hits only rip), before each sale, at each episode, and at End Day. A
  card that the player sells later still counts. Bought bulk (the filler of a mystery pack, the bulk of a collection)
  counts as bought.
- **The Pokédex screen** lists the goal with each Pokémon: got (pulled or bought), or missing, with the number of sets
  in the game that have a card of the rule. This is the hard part: an old Pokémon needs old product or singles.
- **An episode:** "Kanto Pokédex, day 12: 48 of 151, +3 (Pidgey pulled)". Quality: 0.5, plus 0.2 for each new pulled
  Pokémon and 0.1 for each new bought one (at most 1.0), plus up to 0.4 as the goal nears complete.
- **The size factor** multiplies the reach and the fatigue of each episode. It comes from the region size, not from
  the Pokémon that the rule leaves in it:

| Goal | Factor |
| --- | --- |
| A region with under 100 | 1.0 |
| A region with 100 to 156 | 1.1 |
| The National Dex | 1.5 |
| Floor Illustration rare or Shiny Ultra Rare | × 1.2 more |
| Floor Special illustration rare or rarer | × 1.35 more |
| Pulls only | × 1.1 more |

  The rule factors also apply to the master set chase and the Pokémon master set. See
  [59-wheel-challenges.md](59-wheel-challenges.md).

- **The finale** is the episode after the goal is complete: a long video, a 1.0 quality bonus, and the series ends.
- There is no day limit.

## Opening Cool Stuff (new)

Like "should I open it or keep it sealed". Each episode features one sealed item.

- **Open it:** Record & Rip offers "Opening Cool Stuff" for one sealed item. The rip is the episode. The video ends with
  the verdict: the pulls against the sealed market. "Worth it" when the pulls are worth more, "should have kept it
  sealed" when less. "About even" within ±5% of the sealed market. This
  is the shared opening verdict that every rip summary uses
  ([18-ripping.md](18-ripping.md#the-opening-verdict)).
- **Keep it sealed:** the series card has "Keep it sealed". The player picks a sealed item and posts a video on why it
  stays sealed. An item can have one "keep" video. Its reach is × 0.6 of an opening. The 0.6 changes the reach only,
  not the quality, so a keep video can still gain followers.
- **Quality:** 0.4, plus up to 0.8 for the sealed market, plus up to 0.5 for the age of the set, plus 0.3 for an
  opening, plus up to 0.4 for a big swing in the verdict (up or down).
- There is no finale. The player ends the series when they want, with no penalty after 10 episodes.

## Master set chase (changed)

- Pulled and bought cards both fill the binder, as before. With the pulls only rule, only pulled cards count.
- A new pulled card adds 0.15 to the episode quality, as before. A new bought card adds 0.07.
- The rules, the Pokémon master set goal, the wheels, and the giveaway pile are in
  [59-wheel-challenges.md](59-wheel-challenges.md). The size factor of the rules applies to the chase.
- The episode shows the packs of the set that the player opened since the last episode, for example
  "day 4: 37 of 102, +5 cards (4 pulled), 12 packs".

## Values

| Value | Number |
| --- | --- |
| Scheduled series at a time | 4 |
| Fatigue per short / long video | +4 / +8 |
| Fatigue recovery | −5 each End Day |
| Tired | 70 or more: quality × 0.85 |
| Burned out | 100: 2 days with no episodes, then 50 |
| P&L day limits | 14, 30, 60, 90 |
| Pokédex quality | 0.5 + 0.2 a pulled, 0.1 a bought (≤ 1.0) + ≤ 0.4 near complete |
| Size factor of the rules (all goals) | Floor IR or SUR × 1.2, floor SIR or rarer × 1.35, pulls only × 1.1 |
| Cool Stuff keep reach | × 0.6 |
| Master set bought card | +0.07 |

The rarity floor, the promos rule, and the pulls only rule replace the IR or better switch. See [59-wheel-challenges.md](59-wheel-challenges.md).

## Editing at any hour

No hour blocks an episode, a finale, a vlog, a reveal, or a giveaway video. Each still follows its own limits: one episode a day per series, burnout, and fatigue. The edit hours follow the rule in [32-short-form-video.md](32-short-form-video.md#what-a-short-is). A late edit costs sleep. An edit with no free slot posts now and counts as lost sleep tonight (`GameData.editLostHours`, added to the late hours at End Day).
