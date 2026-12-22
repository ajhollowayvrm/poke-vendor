# 75. Daily scenes

**Status: built (2026-12-21).** AJ said: "the daily stuff sometimes is boring, what could we add so that you've got
something to do every day?" and chose a daily scene. Code: `Model/DailyScenes.swift`, `Hub/DailySceneSheet.swift`.

## The rules

- Each day has one scene. The hub shows it in "New today", above the quick tiles.
- A scene has the four parts of the teenager by the case (docs/67): a hidden fact, a tell in the words, choices, and a
  result that lasts.
- No choice looks better than another on the screen. The player reads the scene.
- An unanswered scene ends at End Day at no cost.
- A choice takes 0 to 45 minutes. A choice with no free time, no money, or no card is off, and it says why.
- A scene does not come back in 21 days. `rollDailyScene` takes one that fits the player: the job, an account, cards, slabs,
  or bulk. 22 scenes fit every player.
- Some answers bring a second part 3 to 8 days later. It comes before a new scene.

## The scenes

| Group | Scenes |
|---|---|
| Honest or not | Not your package, A binder on a bench, A kid's card stand, The wrong price tag, One card too many, A bad trade |
| Read the person | The neighbor's attic, Everything must go, The heavy pack, The last one in line, Mystery boxes, A stranger sees your slab, An old friend, Paid by check, A creator writes to you |
| Know the hobby | Settle a bet, Guess the grade, One of these is fake, Name the set, Which came first?, Split a lot, A gift for a kid, Is this real? |
| Small moments | Your old closet, A charity raffle, The library card club, Boxes at the curb, A typo in a listing, The delivery driver, A comment on your page, A leak in the ceiling, The local news, Cards for a class |
| Second parts | Your neighbor is back, The other half, Your coworker trusts you, The owner of the binder, The troll writes again, Someone read the story |

## The value

The cards get dearer by 50% of the base for each reputation tier. `-scenesim` measures cash plus market value for each
answer. On 2026-12-21, the best answer gave about $8 a day at reputation 0, and about $14 at 1,200. A random answer gave $3
and $5. Many answers pay in reputation, followers, or trust instead.

A shady answer uses the systems that exist: reputation loss, or a hidden act that can become a callout (docs/35).

`-dailyscene <kind> [answer]` (DEBUG) opens one scene on a full save.
