# 73. Grading finder

AJ asked on 2026-12-14 for help to find the cards to grade. The first idea was an automatic rule that puts cards in the grading box. AJ chose a view instead: the view shows the cards that could grade a PSA 10, and AJ adds them to the grading box from there. Nothing goes in the box by itself.

## What the finder shows

The finder is a page: Inventory, Home or Store, Raw tab, "Grading finder" row. The route is `.gradeFinder`.

- The finder looks at raw cards at home, in the unit, on the store floor, and in the back room.
- It skips a card in the grading box, at a grader, listed online, kept for a contact, in the collection, missing, or a known fake.
- The "PSA 10 at least" menu filters by the PSA 10 quote that the player sees. The choices are Any value, $25, $50, $100, $250, $500, and $1,000. The default is $100. The menu is a view setting in UserDefaults (`gradeFinder.minTen`), not save data.
- The list uses set sections. The dearest PSA 10 comes first.

## The two steps

The finder uses only what the player can see:

- The wear must be Near Mint.
- Centering comes from the centering tool reading. The words count as follows: "Looks centered" is 10, "Slightly off center" is 9.5, "Off center" is 9, and "Way off center" is 7. Numbers use the grading tables in `Cut`. Without a tool, the back cannot be read, and it counts as a 10.
- Corners, edges, and surface use the number from the loupe, the edge light, and the raking lamp. Without the tool, a Near Mint card counts as a 10 there.
- A value that the player cannot see is named on the row as "Not checked".

The finder turns the seen subgrades into a PSA 10 chance with the same formula and noise as `gradeResult` (`GradeForecast(subs:company:)`). A 9.5 subgrade does not stop a 10 (AJ, 2026-12-14). Each row shows its chance.

| Step | PSA 10 chance | Example |
|---|---|---|
| Likely 10 | 50% or more | All 10s: about 84%. One 9.5, for example a 56/44 front: about 59% |
| Possible 10 | 25% to 50% | One 9: about 33% |
| Not shown | under 25% | Two 9s, or an 8.5 |

With the centering ruler, a reading has a spread of ±2, so a 55/45 reading can be a true 57/43. The scanner reads the exact values.

## Tap and select

A tap on a row opens the card page, the same page as a tap in Inventory (AJ, 2026-12-14).

"Select" in the top bar turns on select mode, as in Inventory. In select mode a tap picks the row, and the bar at the bottom has "Select all" and "Add N to the grading box". A card that is not home comes home first. The finder moves the unit cards first, then the store cards (floor and back room), each with its own trip, so a failed store stop does not waste the unit visit. The bar shows the trips above the button. When store stock is in the selection, the bar says that it comes back to the player.

## Grade estimate at every grader

AJ asked on 2026-12-14 for the grade estimate service to predict at PSA, CGC, and BGS, and to show a real Black Label candidate.

- `GradeForecast` reads the true condition, as the service did before. It adds up the grade at 201 steps of the noise, each with its triangle weight, so the same card always gives the same numbers. The old estimate used 60 random rolls, so its numbers changed each time the screen drew.
- Each grader shows the likely range (the 15th to the 85th percent), the chance of a 10, and the chance of the top label: Pristine at CGC and Black Label at BGS. A top label with a 0% chance does not show.
- A card with four 10 subgrades gets the "BLACK LABEL CANDIDATE" tag. BGS gives it a Black Label 4.3% of the time (`Balance.blackLabelChance`).
- The lines show on the card page (the Condition box), on the finder rows, on the grade sheet (the chosen grader), and on the collection-buy rows.
- With the service, the finder has a third tab: Black Label. It lists the cards with four true 10 subgrades, also a card that the player's tools read as worse.
- `gradeResult` and the forecast share `gradeScore` and `grade(raw:company:black:)`, so they cannot drift apart. The test compares the forecast with 4,000 real rolls at each grader.

## Code

- `Model/GradeFinder.swift`: `gradeOdds`, `gradeCandidates`, `gradeCandidateCounts` (memoized for the Inventory row), `addCandidatesToBox`.
- `Inventory/GradeFinderView.swift`: `GradeFinderView` and `GradeFinderRow`.
- Test: `gradeFinder` in `Hub/GameTests.swift`.
- UI walker: route `gradeFinder` (fixture `-uifx rich -uiroute gradeFinder`).
