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

The score uses the same formula as `gradeResult`, without the noise: 0.7 x the worst subgrade + 0.3 x the average + the PSA bias.

| Step | Score | Example |
|---|---|---|
| Likely 10 | 9.95 or more | Every seen value is a 10 |
| Borderline 10 | 9.5 to 9.95 | One seen value is a 9.5, for example a 56/44 front |
| Not shown | under 9.5 | A 60/40 front, or a 9 corner |

With the centering ruler, a reading has a spread of ±2, so a 55/45 reading can be a true 57/43. The scanner reads the exact values.

## Tap and select

A tap on a row opens the card page, the same page as a tap in Inventory (AJ, 2026-12-14).

"Select" in the top bar turns on select mode, as in Inventory. In select mode a tap picks the row, and the bar at the bottom has "Select all" and "Add N to the grading box". A card that is not home comes home first, with the trip that the move needs (`moveItems` to home). The bar shows that trip above the button.

## Code

- `Model/GradeFinder.swift`: `gradeOdds`, `gradeCandidates`, `gradeCandidateCounts` (memoized for the Inventory row), `addCandidatesToBox`.
- `Inventory/GradeFinderView.swift`: `GradeFinderView` and `GradeFinderRow`.
- Test: `gradeFinder` in `Hub/GameTests.swift`.
- UI walker: route `gradeFinder` (fixture `-uifx rich -uiroute gradeFinder`).
