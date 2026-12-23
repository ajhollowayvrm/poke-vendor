# Influencer and mystery pack system: implementation notes

The plan is `docs/INFLUENCER_MYSTERY_PACK_PLAN.md`. This file records what each phase built, the files that changed,
the APIs that later phases use, the results of the checks, each ambiguity with the choice, and each deferred item.

## Rule that supersedes the plan: no tests

The owner superseded plan section 14 on 2026-12-23. The repo has no test target, no XCTest file, and no standalone
test script. `tools/dev/oddstest.sh` and `tools/dev/oddstest/` do not exist and must not exist. A DEBUG launch
argument verifies each system. `-oddssim` verifies the Odds Engine. Where the plan names `oddstest` as a phase check,
the check is `-oddssim`. `Model/OddsEngine.swift` stays pure (Foundation only) anyway.

## Phase 0: save schema, state root, seeded generator

### What phase 0 built

- **Save schema version.** `GameData.currentSchema = 2` and `GameData.schemaVersion`. `GameStore.init` reads only the
  header of the save first (`SaveHeader`). If the version is missing or different, or if the save does not decode, the
  game deletes `game.json` (no backup), starts a new run, writes the new save at once, and sets
  `GameStore.saveDiscardedNotice`.
- **The notice.** `HubView` shows one alert with the title "New game" and the text of the plan: "Your saved game is
  from an older version. It cannot load. A new game started."
- **`CreatorEconomy`** (`Model/CreatorEconomy.swift`), saved as `GameData.creator`. It has all the fields of plan
  section 2 and the saved shape of each type: `InfluencerState`, `CareerPhase`, `CollabDeal`, `UnlockPath`,
  `CollabFormat`, `DealState`, `FavorEntry`, `InfluencerFavorKind`, `ActiveAura`, `AuraAxis`, `AuraSource`,
  `PlayerPack`, `UnitContents`, `PackReview`, `PackPromo`, `AudienceSentiment`, `AmbientState`, `WorldNews`, `Opening`,
  `OpeningKind`, `Feud`, `Appearance`. `PackRun` and `PackOrder` are empty stubs until phase 1.
- **`SplitMix64: RandomNumberGenerator`** (`Model/OddsEngine.swift`), with `below(_:)`, `unit()`, `double(in:)`,
  `chance(_:)`, `SplitMix64.mix(...)` (a seed from parts), and `SplitMix64.hash(_:)` (a stable seed part from text).
- **Migration code deleted.** `adoptSave` is gone. `refreshPrices` stays and runs on each load
  (`refreshOwnedPrices`). Deleted: `Model/FundingMigration.swift`, `Destamp.migrate`, `fillSetSlug`,
  `repairWhatnotUse`, `grandfatherDistributor`, `openLegacyBusinessAccount`, `retireLine`, `migrateSeries`,
  `migratePokemonBinders`, `migrateItemsOnLoad`, `migrateHolds`, `decodeSave`, `Balance.accountLegacyWageDays`.

### Files changed

- New: `app/PokeVendor/Model/CreatorEconomy.swift`, `app/PokeVendor/Model/OddsEngine.swift`.
- Deleted: `app/PokeVendor/Model/FundingMigration.swift`.
- Changed: `Model/GameStore.swift`, `Hub/HubView.swift`, `Model/BusinessAccount.swift`, `Model/CreditCard.swift`,
  `Model/Distributor.swift`, `Model/Hold.swift`, `Model/PokemonBinders.swift`, `Model/Shorts.swift`,
  `Model/Debt.swift`, `Model/SetData.swift`, `Support/Support.swift`.

### Rules for later phases

- `CreatorEconomy` decodes each field alone. A field that does not decode takes its default.
- A phase that adds a saved field to a type makes the field Optional, or gives the type a lenient decoder. A phase
  that changes a field so that a save of an earlier phase cannot decode raises `GameData.currentSchema`.
- Use `SplitMix64` for each seeded draw. Use `below`, `unit`, `double(in:)` and `chance`. Do not use
  `Int.random(in:using:)` or `shuffle(using:)` on saved sequences: the standard library can change their method.
- Use `SplitMix64.hash(text)` for a seed part from an ID. `String.hashValue` changes on each launch.

### Check result

- Build: 0 warnings, `rc=0`.
- A save file with no `schemaVersion` (`{"day":42,"cash":5000,"mysteryOrders":[]}`) was put in the app container of the
  simulator. The launch showed the alert with the exact text. The new `game.json` has `schemaVersion` 2, day 0, and
  the 11 keys of `creator`. The second launch showed no alert.

### Ambiguities and choices

- **`FavorKind` exists already** (`Model/ContactFavors.swift`, the favor of a contact). The favor of an influencer is
  `InfluencerFavorKind`. Phase 4 must decide if the two systems share code.
- **A save that has the right version but does not decode** gets the same treatment as an old save (deleted, notice).
  The plan does not name this case. A second path would be dead code.
- **`ActiveAura.effects`** is `[AuraAxis: Double]`. `AuraAxis` is `CodingKeyRepresentable`, so the JSON is an object.
- **`AudienceSentiment`** holds `[String: Double]` by segment ID. Phase 10 owns the segment type.

### Deferred

- The lenient decoders keep their fallbacks for missing fields (for example `GameStore.legacyLife`,
  `CreditLine`, `ItemStatus.onHold`). They are decode defaults, not load repairs, and other code reads some of these
  types. To remove them is a separate cleanup with no effect on this feature.
- `docs/82-feature-dependency-graph.*` still lists `FundingMigration.swift`. `tools/depgraph/build.py` writes these
  files. Run it one time at the end of the feature, after all new files exist.
