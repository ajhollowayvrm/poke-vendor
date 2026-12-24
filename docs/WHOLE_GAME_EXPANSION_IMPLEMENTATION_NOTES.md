# Whole-game expansion: implementation notes

This file lists each place where the code made the build differ from `docs/WHOLE_GAME_EXPANSION_PLAN.md`. No entry
changes a number, a formula, a limit, or a decided item. The commit of a phase adds its entries.

## Phase 0 (section L, Economy)

- **Store rent and staff wages are saved amounts.** The plan says that a rule replaces a `static let` with a computed
  value, and that a change applies mid-run. The lease and each employee save their own rent and wage, so a computed
  constant does not reach them. `applyHouseRules` scales the saved amounts by the change of the rule at End Day.
- **The wage rule does not move morale.** `weekEndMorale` compares the wage with the fair wage in dollars. The code
  divides the gap by the wage rule, so the morale formula gives the same result as at the default.
- **A rule has a picked value and an active value.** The plan gives one list of changed values. A change must wait for
  the next End Day, also after the app restarts, so `GameData.houseRules` holds both lists.
- **The House Rules stay after "Reset save".** "Starting cash" applies to new runs only, so it must reach the new run.
