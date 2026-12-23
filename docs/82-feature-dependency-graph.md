# Feature dependency graph

`tools/depgraph/build.py` writes this file. Do not edit it by hand. Edit `tools/depgraph/features.json`,
then run `python3 -I tools/depgraph/build.py`.

Related files: `82-feature-dependency-graph.json` (all data) and `82-feature-dependency-graph.html` (a page to
search and to see the graph). The features come from `80-feature-list.md`.

## Numbers

- Features: 471.
- Code files: 345 (314 Swift, 1 Metal, 30 Python).
- Links from a feature to a direct file: 1204.
- Dependencies between files: 4508 (42 data, 20 import, 13 resource, 3 shader, 4430 symbol).

## How to read this document

- A **direct file** implements the feature. A person or an agent selected it. This is a judgment.
- A **dependency** is a file that a direct file uses. The script finds it in the code.
- This document lists one hop only. The full set (the transitive closure) is large. The median feature reaches
  335 of 345 files. 469 of 471 features reach more than
  80 percent of all code files. The reason is that `GameStore.swift` and other core files use
  most of the game, and most of the game uses them. To compute the closure, follow `edges` in the JSON.
- **Hub files** are files that more than a quarter of all files use. The diagrams do not draw dependencies to them:
  `GameStore`, `Balance`, `Inventory`, `Support`, `SetData`, `Shows`, `Components`.
- In a diagram, a solid arrow goes from a feature group to its direct files. A dotted arrow goes from a file to a
  file that it uses. A diagram shows at most 40 dotted arrows: the ones with the most symbols.

## Files that no feature claims

| File | Role | Purpose |
|---|---|---|
| `app/PokeVendor/Hub/CallSim.swift` | debug | Simulation tool for market calls. |
| `app/PokeVendor/Hub/EarlySim.swift` | debug | Simulation tool for the early game. |
| `app/PokeVendor/Hub/HubView+Debug.swift` | debug | Debug menu. |
| `app/PokeVendor/Hub/RetailSim.swift` | debug | Simulation tool for retail. |
| `app/PokeVendor/Hub/UIFixtures.swift` | debug | Fixed states for screen checks. |
| `app/PokeVendor/Hub/YearSim.swift` | debug | Simulation tool for a full year. |
| `app/PokeVendor/Rip/FoilGallery.swift` | debug | Gallery of foil effects. |
| `app/PokeVendor/Rip/MarkGallery.swift` | debug | Gallery of rarity marks. |
| `app/PokeVendor/Show/ShowAutoplay.swift` | debug | Automatic play of a show for tests. |
| `app/PokeVendor/Show/ShowItemViews.swift` | shared | Item rows and images that many screens use. |
| `app/PokeVendor/Support/HangReports.swift` | debug | Reports of app hangs. |
| `tools/icon/icon.py` | shared | Draws the app icon asset. |
| `tools/ppt/audit_guesses.py` | shared | Read-only audit of guessed catalog values. |
| `tools/slotmap/show.py` | shared | Read-only view of the slot maps. |

## Start, goals, and the end of a run

```mermaid
flowchart LR
  START0(["START-01"])
  START1(["START-02"])
  START2(["START-03"])
  START3(["START-04..05"])
  START4(["START-06"])
  START5(["START-07..08"])
  f_GoalsMarketViews["GoalsMarketViews"]
  f_HubOverview["HubOverview"]
  f_HubView["HubView"]
  f_SettingsView["SettingsView"]
  f_Balance["Balance"]
  f_GameStore["GameStore"]
  f_Job["Job"]
  f_Milestones["Milestones"]
  f_PokeVendorApp["PokeVendorApp"]
  START0 --> f_HubView
  START0 --> f_Balance
  START0 --> f_GameStore
  START0 --> f_Job
  START1 --> f_GameStore
  START1 --> f_PokeVendorApp
  START2 --> f_SettingsView
  START2 --> f_GameStore
  START3 --> f_HubView
  START3 --> f_GameStore
  START4 --> f_GoalsMarketViews
  START4 --> f_HubOverview
  START4 --> f_Milestones
  START5 --> f_GoalsMarketViews
  START5 --> f_HubView
  START5 --> f_Milestones
  f_GameStore -.-> f_Job
  f_GoalsMarketViews -.-> f_Milestones
  f_HubView -.-> f_HubOverview
  f_HubView -.-> f_Job
  f_HubView -.-> f_GoalsMarketViews
  f_GameStore -.-> f_Milestones
  f_HubOverview -.-> f_Milestones
  f_HubOverview -.-> f_HubView
  f_PokeVendorApp -.-> f_HubView
```

**START-01** You start a run with $500 and a job as a retail associate.
- Direct: `GameStore`, `Job`, `Balance`, `HubView`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `AuraViews`, `Bank`, `Bills`, `BoxContents`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Charts`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GoalsMarketViews`, `GoView`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `OfferLotViews`, `Offers`, `Opportunities`, `OpportunityView`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `SaleProblems`, `SaleReceiptView`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SeriesSchedule`, `SetPoll`, `ShopTies`, `Shorts`, `ShowDayView`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `StreamView`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `UIFixtures`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`, `WorkDeals`. Hubs: `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**START-02** The game saves automatically. It saves again when you leave the app.
- Direct: `GameStore`, `PokeVendorApp`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `FoilGallery`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `HangReports`, `Hold`, `HubSummary`, `HubView`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MarkGallery`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Inventory`, `SetData`, `Shows`, `Support`

**START-03** You can reset the save and start again on Day 1.
- Direct: `GameStore`, `SettingsView`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**START-04** The run ends when you cannot pay the rent.
- Direct: `GameStore`, `HubView`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `AuraViews`, `Bank`, `Bills`, `BoxContents`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Charts`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GoalsMarketViews`, `GoView`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `OfferLotViews`, `Offers`, `Opportunities`, `OpportunityView`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `SaleProblems`, `SaleReceiptView`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SeriesSchedule`, `SetPoll`, `ShopTies`, `Shorts`, `ShowDayView`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `StreamView`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `UIFixtures`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**START-05** The game over screen shows a summary of your run.
- Direct: `HubView`, `GameStore`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `AuraViews`, `Bank`, `Bills`, `BoxContents`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Charts`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GoalsMarketViews`, `GoView`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `OfferLotViews`, `Offers`, `Opportunities`, `OpportunityView`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `SaleProblems`, `SaleReceiptView`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SeriesSchedule`, `SetPoll`, `ShopTies`, `Shorts`, `ShowDayView`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `StreamView`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `UIFixtures`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**START-06** Goals have four routes: Cash, Followers, Reputation, and Collection.
- Direct: `Milestones`, `GoalsMarketViews`, `HubOverview`
- Uses: `AppNav`, `CardStore`, `Cars`, `DetailViews`, `FlipperViews`, `GameCalendar`, `GradeRevealStage`, `HubSummary`, `HubView`, `Inbox`, `Panels`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Relationships`, `RipShip`, `Seasons`, `SlabViews`, `Social`, `StoreBusiness`, `StoreTrips`, `Travel`, `Upgrades`, `Vending`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**START-07** A full-screen moment shows when you reach the top goal of a route. The run continues.
- Direct: `Milestones`, `GoalsMarketViews`, `HubView`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Charts`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `FlipperViews`, `GameCalendar`, `GarageSales`, `GoView`, `GradeRevealStage`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InventoryView`, `Job`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `MarketCalls`, `Meets`, `Meetups`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `Packing`, `Panels`, `Plug`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `QuotedPrice`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipShip`, `RipView`, `SaleReceiptView`, `Seasons`, `SeriesSchedule`, `Shorts`, `ShowDayView`, `SlabViews`, `Social`, `Storage`, `StoreBusiness`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vending`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**START-08** Milestone badges show in the morning report, with confetti.
- Direct: `Milestones`, `GoalsMarketViews`, `HubView`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Charts`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `FlipperViews`, `GameCalendar`, `GarageSales`, `GoView`, `GradeRevealStage`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InventoryView`, `Job`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `MarketCalls`, `Meets`, `Meetups`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `Packing`, `Panels`, `Plug`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `QuotedPrice`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipShip`, `RipView`, `SaleReceiptView`, `Seasons`, `SeriesSchedule`, `Shorts`, `ShowDayView`, `SlabViews`, `Social`, `Storage`, `StoreBusiness`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vending`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Time, days, and the calendar

```mermaid
flowchart LR
  TIME0(["TIME-01, 04"])
  TIME1(["TIME-02"])
  TIME2(["TIME-03"])
  TIME3(["TIME-05"])
  TIME4(["TIME-06"])
  TIME5(["TIME-07"])
  TIME6(["TIME-08"])
  TIME7(["TIME-09"])
  TIME8(["TIME-10"])
  TIME9(["TIME-11"])
  f_CalendarView["CalendarView"]
  f_HubOverview["HubOverview"]
  f_HubView["HubView"]
  f_Bills["Bills"]
  f_CardStore["CardStore"]
  f_Events["Events"]
  f_GameCalendar["GameCalendar"]
  f_GameStore["GameStore"]
  f_HubSummary["HubSummary"]
  f_Job["Job"]
  f_PriceCycle["PriceCycle"]
  f_Seasons["Seasons"]
  f_Shows["Shows"]
  f_Travel["Travel"]
  f_Vehicles["Vehicles"]
  f_Weather["Weather"]
  f_Components["Components"]
  TIME0 --> f_HubView
  TIME0 --> f_GameStore
  TIME1 --> f_HubView
  TIME1 --> f_GameCalendar
  TIME1 --> f_GameStore
  TIME2 --> f_HubView
  TIME3 --> f_HubOverview
  TIME3 --> f_HubView
  TIME3 --> f_HubSummary
  TIME4 --> f_HubView
  TIME4 --> f_Job
  TIME4 --> f_Components
  TIME5 --> f_CalendarView
  TIME5 --> f_GameCalendar
  TIME5 --> f_Shows
  TIME6 --> f_CalendarView
  TIME6 --> f_Bills
  TIME6 --> f_Events
  TIME6 --> f_GameCalendar
  TIME6 --> f_Shows
  TIME7 --> f_CardStore
  TIME7 --> f_PriceCycle
  TIME7 --> f_Seasons
  TIME8 --> f_Weather
  TIME9 --> f_Shows
  TIME9 --> f_Travel
  TIME9 --> f_Vehicles
  TIME9 --> f_Weather
  f_Shows -.-> f_CardStore
  f_HubOverview -.-> f_HubSummary
  f_GameStore -.-> f_Job
  f_HubView -.-> f_CardStore
  f_GameStore -.-> f_CardStore
  f_GameStore -.-> f_GameCalendar
  f_HubView -.-> f_HubOverview
  f_HubView -.-> f_Job
  f_HubView -.-> f_HubSummary
  f_GameStore -.-> f_HubSummary
  f_GameStore -.-> f_PriceCycle
  f_HubView -.-> f_GameCalendar
  f_Seasons -.-> f_GameCalendar
  f_Travel -.-> f_Vehicles
  f_CalendarView -.-> f_GameCalendar
  f_HubOverview -.-> f_GameCalendar
  f_HubOverview -.-> f_Weather
  f_HubView -.-> f_Bills
  f_HubSummary -.-> f_Bills
  f_PriceCycle -.-> f_GameCalendar
  f_Seasons -.-> f_PriceCycle
  f_Shows -.-> f_Travel
  f_Shows -.-> f_Weather
  f_Travel -.-> f_Weather
  f_Weather -.-> f_Vehicles
  f_HubOverview -.-> f_CardStore
  f_HubOverview -.-> f_Travel
  f_Events -.-> f_CardStore
  f_GameCalendar -.-> f_Seasons
  f_GameStore -.-> f_Travel
  f_PriceCycle -.-> f_Seasons
  f_Shows -.-> f_GameCalendar
  f_Shows -.-> f_Job
  f_Travel -.-> f_CardStore
  f_Travel -.-> f_GameCalendar
  f_Weather -.-> f_GameCalendar
  f_CalendarView -.-> f_PriceCycle
  f_CalendarView -.-> f_Seasons
  f_HubOverview -.-> f_HubView
  f_HubView -.-> f_Travel
```

The diagram omits 18 weaker dependencies.

**TIME-01** Each day has a clock. Actions use time.
- Direct: `GameStore`, `HubView`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `AuraViews`, `Bank`, `Bills`, `BoxContents`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Charts`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GoalsMarketViews`, `GoView`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `OfferLotViews`, `Offers`, `Opportunities`, `OpportunityView`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `SaleProblems`, `SaleReceiptView`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SeriesSchedule`, `SetPoll`, `ShopTies`, `Shorts`, `ShowDayView`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `StreamView`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `UIFixtures`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**TIME-02** "End Day" moves the game to the next day.
- Direct: `GameStore`, `GameCalendar`, `HubView`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `AuraViews`, `Bank`, `Bills`, `BoxContents`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Charts`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GarageSales`, `Giveaway`, `GoalsMarketViews`, `GoView`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `OfferLotViews`, `Offers`, `Opportunities`, `OpportunityView`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `SaleProblems`, `SaleReceiptView`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SeriesSchedule`, `SetPoll`, `ShopTies`, `Shorts`, `ShowDayView`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `StreamView`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `UIFixtures`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**TIME-03** A night transition shows the clock and the next day.
- Direct: `HubView`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Charts`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `GoalsMarketViews`, `GoView`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InventoryView`, `Job`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `MarketCalls`, `Meets`, `Meetups`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `Packing`, `Panels`, `Plug`, `ProtectAnimation`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipShip`, `RipView`, `SaleReceiptView`, `SeriesSchedule`, `Shorts`, `ShowDayView`, `Social`, `Storage`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vending`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**TIME-04** The morning report shows what occurred overnight.
- Direct: `GameStore`, `HubView`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `AuraViews`, `Bank`, `Bills`, `BoxContents`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Charts`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GoalsMarketViews`, `GoView`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `OfferLotViews`, `Offers`, `Opportunities`, `OpportunityView`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `SaleProblems`, `SaleReceiptView`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SeriesSchedule`, `SetPoll`, `ShopTies`, `Shorts`, `ShowDayView`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `StreamView`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `UIFixtures`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**TIME-05** You can open the last morning report again.
- Direct: `HubSummary`, `HubOverview`, `HubView`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Charts`, `Counterfeits`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `GoalsMarketViews`, `GoView`, `HubView+Debug`, `Hunting`, `Inbox`, `InventoryView`, `Job`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `MarketCalls`, `Meets`, `Meetups`, `Milestones`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `Packing`, `Panels`, `Plug`, `PriceCycle`, `ProtectAnimation`, `QuotedPrice`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipShip`, `RipView`, `SaleReceiptView`, `SeriesSchedule`, `Shorts`, `ShowDayView`, `Social`, `Storage`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vending`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**TIME-06** After a late night, you choose to start tired or to sleep in.
- Direct: `Job`, `HubView`, `Components`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Charts`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `GoalsMarketViews`, `GoView`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InventoryView`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `MarketCalls`, `Meets`, `Meetups`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `Packing`, `Panels`, `Plug`, `ProtectAnimation`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipShip`, `RipView`, `SaleReceiptView`, `SeriesSchedule`, `Shorts`, `ShowDayView`, `Social`, `Storage`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vending`, `WholesaleAccount`, `WorkDeals`. Hubs: `Balance`, `GameStore`, `Inventory`, `Shows`, `Support`

**TIME-07** The calendar shows the next six weeks.
- Direct: `CalendarView`, `Shows`, `GameCalendar`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FlipperViews`, `FloorRunner`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `Seasons`, `Shorts`, `Showcase`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**TIME-08** The calendar shows work, payday, rent, shows, deliveries, grades, and auctions.
- Direct: `CalendarView`, `Shows`, `Events`, `Bills`, `GameCalendar`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `CreditCard`, `Debt`, `DetailViews`, `DistributionLadder`, `Distributor`, `EventResume`, `FleaMarket`, `Flippers`, `FlipperViews`, `FloorRunner`, `GarageSales`, `GradingBills`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `Meetups`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `Seasons`, `Shorts`, `Showcase`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreEvents`, `StoreHours`, `StoreLease`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**TIME-09** Seasons change demand, store traffic, and sealed prices.
- Direct: `Seasons`, `PriceCycle`, `CardStore`
- Uses: `Auras`, `BusinessAccount`, `Cases`, `ContactVisits`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `EventResume`, `Flippers`, `FloorRunner`, `GameCalendar`, `GradingBills`, `HubView`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Payments`, `Perks`, `PrintRuns`, `PsaBox`, `Quotes`, `Relationships`, `Retail`, `Sales`, `SetPoll`, `ShopTies`, `Showcase`, `Social`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEvents`, `StoreExtras`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vending`, `Weather`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**TIME-10** The weather can be clear, rain, snow, or storm.
- Direct: `Weather`
- Uses: `Cars`, `GameCalendar`, `Vehicles`. Hubs: `Balance`, `GameStore`, `Support`

**TIME-11** Weather changes turnout and travel.
- Direct: `Weather`, `Shows`, `Travel`, `Vehicles`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Debt`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `Shorts`, `Showcase`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Upgrades`, `Vending`, `Vendors`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`


## Home hub

```mermaid
flowchart LR
  HUB0(["HUB-01"])
  HUB1(["HUB-02"])
  HUB2(["HUB-03"])
  HUB3(["HUB-04"])
  HUB4(["HUB-05"])
  HUB5(["HUB-06"])
  HUB6(["HUB-07"])
  HUB7(["HUB-08, 10"])
  HUB8(["HUB-09"])
  HUB9(["HUB-11"])
  HUB10(["HUB-12"])
  f_AppNav["AppNav"]
  f_HubOverview["HubOverview"]
  f_HubView["HubView"]
  f_InboxView["InboxView"]
  f_OpportunityView["OpportunityView"]
  f_HubSummary["HubSummary"]
  f_Inbox["Inbox"]
  f_Milestones["Milestones"]
  f_Opportunities["Opportunities"]
  f_Shows["Shows"]
  f_Travel["Travel"]
  f_Charts["Charts"]
  HUB0 --> f_AppNav
  HUB0 --> f_HubOverview
  HUB0 --> f_HubView
  HUB1 --> f_HubOverview
  HUB1 --> f_HubView
  HUB2 --> f_HubView
  HUB2 --> f_Inbox
  HUB3 --> f_HubView
  HUB4 --> f_AppNav
  HUB4 --> f_InboxView
  HUB4 --> f_Inbox
  HUB5 --> f_HubOverview
  HUB5 --> f_HubView
  HUB5 --> f_Shows
  HUB6 --> f_HubOverview
  HUB6 --> f_Travel
  HUB7 --> f_HubOverview
  HUB7 --> f_HubSummary
  HUB8 --> f_HubView
  HUB8 --> f_HubSummary
  HUB8 --> f_Charts
  HUB9 --> f_HubOverview
  HUB9 --> f_HubView
  HUB9 --> f_HubSummary
  HUB9 --> f_Milestones
  HUB10 --> f_AppNav
  HUB10 --> f_HubView
  HUB10 --> f_OpportunityView
  HUB10 --> f_Opportunities
  f_HubView -.-> f_AppNav
  f_InboxView -.-> f_Inbox
  f_HubOverview -.-> f_HubSummary
  f_HubOverview -.-> f_AppNav
  f_HubView -.-> f_HubOverview
  f_HubView -.-> f_Inbox
  f_HubView -.-> f_HubSummary
  f_OpportunityView -.-> f_AppNav
  f_OpportunityView -.-> f_Opportunities
  f_Inbox -.-> f_AppNav
  f_HubOverview -.-> f_Inbox
  f_Shows -.-> f_Travel
  f_HubOverview -.-> f_Milestones
  f_HubOverview -.-> f_Travel
  f_OpportunityView -.-> f_HubView
  f_AppNav -.-> f_InboxView
  f_AppNav -.-> f_OpportunityView
  f_HubOverview -.-> f_HubView
  f_HubView -.-> f_OpportunityView
  f_HubView -.-> f_Opportunities
  f_HubView -.-> f_Travel
  f_HubView -.-> f_Charts
  f_InboxView -.-> f_AppNav
  f_Opportunities -.-> f_HubView
  f_Shows -.-> f_HubView
```

**HUB-01** The hub summarizes the game and opens each screen.
- Direct: `HubView`, `HubOverview`, `AppNav`
- Uses: `AuctionBuying`, `AuctionsView`, `AuraViews`, `BackRoomView`, `Bank`, `BankView`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `BuyViews`, `CalendarView`, `Callouts`, `CalloutViews`, `Camping`, `CardStore`, `CardStoreView`, `Cars`, `ChainSitesView`, `Charts`, `ChaseBoardView`, `CollectionViews`, `ContactsView`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `GettingAroundView`, `GoalsMarketViews`, `GoView`, `GradeFinderView`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InboxView`, `InfluencerAmbientViews`, `InfluencerViews`, `InventoryView`, `Job`, `JobView`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LoansView`, `LocalStores`, `MarketCalls`, `MarketCallsView`, `Meets`, `Meetups`, `MessagesView`, `Milestones`, `MysteryShopViews`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `PackDropViews`, `Packing`, `PackStudioViews`, `Panels`, `Plug`, `PokemonBinderViews`, `ProtectAnimation`, `Relationships`, `RentalViews`, `RentedSpace`, `Retail`, `RetailOnline`, `RipModel`, `RipShip`, `RipView`, `SaleReceiptView`, `SeriesSchedule`, `SetPollViews`, `SettingsView`, `ShipQueueView`, `Shorts`, `ShowDayView`, `Social`, `SocialViews`, `SponsorDirectoryView`, `Storage`, `StorageView`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `SuppliesViews`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `UpgradesView`, `Vending`, `VendingViews`, `WalletView`, `Weather`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**HUB-02** Quick tiles open the main screens. Some tiles show badges.
- Direct: `HubOverview`, `HubView`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Charts`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `GoalsMarketViews`, `GoView`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InventoryView`, `Job`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `MarketCalls`, `Meets`, `Meetups`, `Milestones`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `Packing`, `Panels`, `Plug`, `ProtectAnimation`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipShip`, `RipView`, `SaleReceiptView`, `SeriesSchedule`, `Shorts`, `ShowDayView`, `Social`, `Storage`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vending`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**HUB-03** Alerts show what you must do before "End Day".
- Direct: `HubView`, `Inbox`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Charts`, `Collabs`, `ContactFavors`, `CounterEvents`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FavorLedger`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `GoalsMarketViews`, `GoView`, `GradingBills`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `InfluencerAmbient`, `InfluencerCallouts`, `Influencers`, `InventoryView`, `Job`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `MarketCalls`, `Meets`, `Meetups`, `Messages`, `OfferLotViews`, `Offers`, `Opportunities`, `OpportunityView`, `Packing`, `Panels`, `Plug`, `ProtectAnimation`, `PullBoxes`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipShip`, `RipView`, `SaleReceiptView`, `SeriesSchedule`, `SetPoll`, `Shorts`, `ShowDayView`, `Social`, `Storage`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vending`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**HUB-04** A "Tonight" section shows what occurs at "End Day".
- Direct: `HubView`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Charts`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `GoalsMarketViews`, `GoView`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InventoryView`, `Job`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `MarketCalls`, `Meets`, `Meetups`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `Packing`, `Panels`, `Plug`, `ProtectAnimation`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipShip`, `RipView`, `SaleReceiptView`, `SeriesSchedule`, `Shorts`, `ShowDayView`, `Social`, `Storage`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vending`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**HUB-05** The Inbox shows each item that waits for you, with its deadline and button.
- Direct: `Inbox`, `InboxView`, `AppNav`
- Uses: `AuctionsView`, `BackRoomView`, `BankView`, `BusinessAccount`, `BusinessView`, `BuyViews`, `CalendarView`, `Callouts`, `CalloutViews`, `CardStore`, `CardStoreView`, `ChainSitesView`, `ChaseBoardView`, `Collabs`, `CollectionViews`, `ContactFavors`, `ContactsView`, `CostViews`, `CounterEvents`, `CreatorEconomy`, `CreditCard`, `Debt`, `DetailViews`, `DistributionLadder`, `FavorLedger`, `FavorsBox`, `GettingAroundView`, `GoalsMarketViews`, `GoView`, `GradeFinderView`, `GradingBills`, `InfluencerAmbient`, `InfluencerAmbientViews`, `InfluencerCallouts`, `Influencers`, `InfluencerViews`, `InventoryView`, `JobView`, `LiveStream`, `LoansView`, `LocalStores`, `Lots`, `MarketCallsView`, `Meetups`, `Messages`, `MessagesView`, `MysteryShopViews`, `OfferLotViews`, `Offers`, `OpportunityView`, `PackDropViews`, `PackStudioViews`, `PokemonBinderViews`, `PullBoxes`, `Relationships`, `RentalViews`, `RipModel`, `RipShip`, `SetPoll`, `SetPollViews`, `SettingsView`, `ShipQueueView`, `Shorts`, `SocialViews`, `SponsorDirectoryView`, `StorageView`, `StoreLease`, `StoreRunViews`, `SuppliesViews`, `UIFixtures`, `UpgradesView`, `VendingViews`, `WalletView`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**HUB-06** A week strip shows the next 7 days.
- Direct: `HubOverview`, `HubView`, `Shows`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `AuraViews`, `Bank`, `Bills`, `BoxContents`, `BusinessAccount`, `BusinessAccountViews`, `BusinessName`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Charts`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `GoalsMarketViews`, `GoView`, `Haggling`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepTags`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Milestones`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `Rumors`, `SaleReceiptView`, `Sales`, `SeriesSchedule`, `Shorts`, `Showcase`, `ShowDayView`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vending`, `Vendors`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**HUB-07** The hub shows your location, the traffic, and the gas price.
- Direct: `HubOverview`, `Travel`
- Uses: `AppNav`, `Camping`, `CardStore`, `Cars`, `DetailViews`, `GameCalendar`, `HubSummary`, `HubView`, `Inbox`, `LocalStores`, `Meets`, `Milestones`, `RipShip`, `StoreTrips`, `Upgrades`, `Vehicles`, `Vending`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Shows`, `Support`

**HUB-08** The hub shows yesterday's money and the change in net worth.
- Direct: `HubOverview`, `HubSummary`
- Uses: `AppNav`, `Bills`, `BusinessAccount`, `CardStore`, `Cars`, `Counterfeits`, `Debt`, `DetailViews`, `GameCalendar`, `HubView`, `Inbox`, `InventoryView`, `Milestones`, `PriceCycle`, `QuotedPrice`, `RipShip`, `StoreTrips`, `Taxes`, `Travel`, `Upgrades`, `Vending`, `Weather`. Hubs: `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**HUB-09** A bar chart shows the net worth change for each of the last 7 days.
- Direct: `HubView`, `Charts`, `HubSummary`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Counterfeits`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `GoalsMarketViews`, `GoView`, `HubOverview`, `HubView+Debug`, `Hunting`, `Inbox`, `InventoryView`, `Job`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `MarketCalls`, `Meets`, `Meetups`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `Packing`, `Panels`, `Plug`, `PriceCycle`, `ProtectAnimation`, `QuotedPrice`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipShip`, `RipView`, `SaleReceiptView`, `SeriesSchedule`, `Shorts`, `ShowDayView`, `Social`, `Storage`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vending`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**HUB-10** Chips show items that are listed, at a grader, on the way, or consigned.
- Direct: `HubOverview`, `HubSummary`
- Uses: `AppNav`, `Bills`, `BusinessAccount`, `CardStore`, `Cars`, `Counterfeits`, `Debt`, `DetailViews`, `GameCalendar`, `HubView`, `Inbox`, `InventoryView`, `Milestones`, `PriceCycle`, `QuotedPrice`, `RipShip`, `StoreTrips`, `Taxes`, `Travel`, `Upgrades`, `Vending`, `Weather`. Hubs: `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**HUB-11** The hub shows your closest goal and your biggest price mover.
- Direct: `HubOverview`, `HubView`, `HubSummary`, `Milestones`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Charts`, `Counterfeits`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `GoalsMarketViews`, `GoView`, `HubView+Debug`, `Hunting`, `Inbox`, `InventoryView`, `Job`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `MarketCalls`, `Meets`, `Meetups`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `Packing`, `Panels`, `Plug`, `PriceCycle`, `ProtectAnimation`, `QuotedPrice`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipShip`, `RipView`, `SaleReceiptView`, `SeriesSchedule`, `Shorts`, `ShowDayView`, `Social`, `Storage`, `StoreBusiness`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vending`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**HUB-12** A surprise opportunity has its own screen with Accept or Ignore.
- Direct: `Opportunities`, `OpportunityView`, `HubView`, `AppNav`
- Uses: `AuctionBuying`, `AuctionsView`, `AuraViews`, `BackRoomView`, `Bank`, `BankView`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `BuyViews`, `CalendarView`, `Callouts`, `CalloutViews`, `Camping`, `CardStore`, `CardStoreView`, `Cars`, `ChainSitesView`, `Charts`, `ChaseBoardView`, `CollectionViews`, `ContactsView`, `CostViews`, `Counterfeits`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `FlipperViews`, `GameCalendar`, `GarageSales`, `GettingAroundView`, `GoalsMarketViews`, `GoView`, `GradeFinderView`, `Haggling`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InboxView`, `InfluencerAmbientViews`, `InfluencerViews`, `InventoryView`, `Job`, `JobView`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LoansView`, `LocalStores`, `MarketCalls`, `MarketCallsView`, `Meets`, `Meetups`, `MessagesView`, `MysteryShopViews`, `OfferLotViews`, `PackDropViews`, `Packing`, `PackStudioViews`, `Panels`, `Plug`, `Pokedex`, `PokemonBinderViews`, `ProtectAnimation`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `Retail`, `RetailOnline`, `RipModel`, `RipShip`, `RipView`, `SaleReceiptView`, `Sales`, `SeriesSchedule`, `SetPollViews`, `SetSections`, `SettingsView`, `ShipQueueView`, `Shorts`, `ShowDayView`, `Social`, `SocialViews`, `SponsorDirectoryView`, `Storage`, `StorageView`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `SuppliesViews`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `UpgradesView`, `Vending`, `VendingViews`, `Vendors`, `WalletView`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Day job and side job

```mermaid
flowchart LR
  JOB0(["JOB-01"])
  JOB1(["JOB-02"])
  JOB2(["JOB-03"])
  JOB3(["JOB-04..05, 07"])
  JOB4(["JOB-06"])
  JOB5(["JOB-08"])
  JOB6(["JOB-09"])
  JOB7(["JOB-10"])
  f_HubView["HubView"]
  f_JobView["JobView"]
  f_MessagesView["MessagesView"]
  f_Balance["Balance"]
  f_DeliveryJob["DeliveryJob"]
  f_GameStore["GameStore"]
  f_Job["Job"]
  f_JobCourses["JobCourses"]
  f_Messages["Messages"]
  f_Travel["Travel"]
  f_Vehicles["Vehicles"]
  f_WorkDeals["WorkDeals"]
  JOB0 --> f_JobView
  JOB0 --> f_GameStore
  JOB0 --> f_Job
  JOB1 --> f_JobView
  JOB1 --> f_Balance
  JOB1 --> f_Job
  JOB1 --> f_JobCourses
  JOB2 --> f_JobView
  JOB2 --> f_Job
  JOB2 --> f_JobCourses
  JOB3 --> f_JobView
  JOB3 --> f_Job
  JOB4 --> f_HubView
  JOB4 --> f_JobView
  JOB4 --> f_GameStore
  JOB4 --> f_Job
  JOB5 --> f_MessagesView
  JOB5 --> f_Messages
  JOB5 --> f_WorkDeals
  JOB6 --> f_JobView
  JOB6 --> f_DeliveryJob
  JOB7 --> f_DeliveryJob
  JOB7 --> f_Travel
  JOB7 --> f_Vehicles
  f_MessagesView -.-> f_Messages
  f_DeliveryJob -.-> f_Vehicles
  f_JobView -.-> f_Job
  f_WorkDeals -.-> f_Messages
  f_DeliveryJob -.-> f_Travel
  f_GameStore -.-> f_Job
  f_JobView -.-> f_DeliveryJob
  f_WorkDeals -.-> f_Job
  f_HubView -.-> f_Job
  f_JobView -.-> f_JobCourses
  f_Job -.-> f_JobCourses
  f_Travel -.-> f_Vehicles
  f_GameStore -.-> f_Messages
  f_GameStore -.-> f_Travel
  f_JobCourses -.-> f_Job
  f_HubView -.-> f_Travel
  f_JobView -.-> f_HubView
  f_GameStore -.-> f_JobCourses
  f_GameStore -.-> f_Vehicles
  f_Job -.-> f_WorkDeals
  f_Messages -.-> f_WorkDeals
  f_Vehicles -.-> f_Travel
```

**JOB-01** A job pays a weekly paycheck.
- Direct: `Job`, `GameStore`, `JobView`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `DeliveryJob`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `HubView`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`, `WorkDeals`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**JOB-02** The job ladder has four jobs: Retail associate, Warehouse lead, Office coordinator, and Project manager.
- Direct: `Balance`, `Job`, `JobCourses`, `JobView`
- Uses: `Debt`, `DeliveryJob`, `DetailViews`, `HubView`, `InventoryView`, `LivingCosts`, `Panels`, `WorkDeals`. Hubs: `Components`, `GameStore`, `Inventory`, `Support`

**JOB-03** A higher job needs workdays and a course.
- Direct: `JobCourses`, `Job`, `JobView`
- Uses: `Debt`, `DeliveryJob`, `DetailViews`, `HubView`, `InventoryView`, `LivingCosts`, `Panels`, `WorkDeals`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**JOB-04** You can apply for a job or quit a job.
- Direct: `Job`, `JobView`
- Uses: `Debt`, `DeliveryJob`, `DetailViews`, `HubView`, `InventoryView`, `JobCourses`, `LivingCosts`, `Panels`, `WorkDeals`. Hubs: `Balance`, `Components`, `GameStore`, `Support`

**JOB-05** You can book time off or cancel it.
- Direct: `Job`, `JobView`
- Uses: `Debt`, `DeliveryJob`, `DetailViews`, `HubView`, `InventoryView`, `JobCourses`, `LivingCosts`, `Panels`, `WorkDeals`. Hubs: `Balance`, `Components`, `GameStore`, `Support`

**JOB-06** You can skip work or call in sick.
- Direct: `Job`, `JobView`, `HubView`, `GameStore`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `AuraViews`, `Bank`, `Bills`, `BoxContents`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Charts`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DeliveryJob`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GoalsMarketViews`, `GoView`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `OfferLotViews`, `Offers`, `Opportunities`, `OpportunityView`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `SaleProblems`, `SaleReceiptView`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SeriesSchedule`, `SetPoll`, `ShopTies`, `Shorts`, `ShowDayView`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `StreamView`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `UIFixtures`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`, `WorkDeals`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**JOB-07** Too many unexcused skips have a penalty.
- Direct: `Job`, `JobView`
- Uses: `Debt`, `DeliveryJob`, `DetailViews`, `HubView`, `InventoryView`, `JobCourses`, `LivingCosts`, `Panels`, `WorkDeals`. Hubs: `Balance`, `Components`, `GameStore`, `Support`

**JOB-08** Coworkers offer card trades and deals at work.
- Direct: `WorkDeals`, `Messages`, `MessagesView`
- Uses: `AskContactSheet`, `CardViews`, `Collections`, `ContactAsks`, `CostViews`, `Counterfeits`, `DetailViews`, `ErrorPrints`, `FavorsBox`, `Job`, `LocalStores`, `Pokedex`, `QuotedPrice`, `Quotes`, `Relationships`, `Rumors`, `Sales`, `Social`, `StoreAttention`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**JOB-09** You can join a delivery app and work delivery shifts.
- Direct: `DeliveryJob`, `JobView`
- Uses: `Cars`, `DetailViews`, `HubView`, `InventoryView`, `Job`, `JobCourses`, `LivingCosts`, `Panels`, `StoreTrips`, `Travel`, `Vehicles`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**JOB-10** The way you travel changes the delivery pay.
- Direct: `DeliveryJob`, `Vehicles`, `Travel`
- Uses: `Camping`, `CardStore`, `Cars`, `Debt`, `GameCalendar`, `LivingCosts`, `LocalStores`, `Meets`, `StoreTrips`, `Upgrades`, `Vending`, `Weather`. Hubs: `Balance`, `GameStore`, `Inventory`, `Shows`, `Support`


## Living costs and life events

```mermaid
flowchart LR
  LIVING0(["LIVING-01"])
  LIVING1(["LIVING-02"])
  LIVING2(["LIVING-03"])
  f_UpgradesView["UpgradesView"]
  f_Bills["Bills"]
  f_GameStore["GameStore"]
  f_LateGame["LateGame"]
  f_LivingCosts["LivingCosts"]
  f_Upgrades["Upgrades"]
  LIVING0 --> f_Bills
  LIVING0 --> f_GameStore
  LIVING0 --> f_LateGame
  LIVING0 --> f_LivingCosts
  LIVING1 --> f_Bills
  LIVING1 --> f_LivingCosts
  LIVING2 --> f_UpgradesView
  LIVING2 --> f_LateGame
  LIVING2 --> f_LivingCosts
  LIVING2 --> f_Upgrades
  f_UpgradesView -.-> f_Upgrades
  f_GameStore -.-> f_Upgrades
  f_GameStore -.-> f_LivingCosts
  f_Bills -.-> f_LivingCosts
  f_Bills -.-> f_Upgrades
  f_GameStore -.-> f_LateGame
  f_LateGame -.-> f_Upgrades
  f_LivingCosts -.-> f_LateGame
  f_LivingCosts -.-> f_Upgrades
  f_Bills -.-> f_LateGame
  f_Upgrades -.-> f_LateGame
```

**LIVING-01** You pay rent and living costs each month.
- Direct: `LivingCosts`, `GameStore`, `Bills`, `LateGame`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LiveAuction`, `LiveStream`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLease`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Inventory`, `SetData`, `Shows`, `Support`

**LIVING-02** Rare life bills occur, for example a medical bill or a broken phone.
- Direct: `LivingCosts`, `Bills`
- Uses: `BusinessAccount`, `CardStore`, `Cars`, `Debt`, `DistributionLadder`, `GameCalendar`, `GradingBills`, `LateGame`, `Losses`, `PsaBox`, `Quotes`, `RentedSpace`, `StoreLease`, `StoreStaff`, `Taxes`, `Upgrades`, `Vehicles`. Hubs: `Balance`, `GameStore`, `Inventory`

**LIVING-03** You can buy a home. Then you pay upkeep and no rent.
- Direct: `LivingCosts`, `Upgrades`, `UpgradesView`, `LateGame`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `Debt`, `DetailViews`, `FlipperViews`, `GameCalendar`, `InventoryView`, `Losses`, `Packing`, `Payments`, `Perks`, `Quotes`, `Relationships`, `RipShip`, `SellerLevels`, `Shorts`, `Showcase`, `Social`, `Storage`, `StorePricing`, `StoreUpgrades`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Money and bank

```mermaid
flowchart LR
  MONEY0(["MONEY-01..03"])
  MONEY1(["MONEY-04"])
  MONEY2(["MONEY-05..07"])
  MONEY3(["MONEY-08"])
  MONEY4(["MONEY-09"])
  MONEY5(["MONEY-10"])
  f_BuyViews["BuyViews"]
  f_StoreRunViews["StoreRunViews"]
  f_BankView["BankView"]
  f_BusinessAccountViews["BusinessAccountViews"]
  f_CreditCardViews["CreditCardViews"]
  f_FinanceViews["FinanceViews"]
  f_WalletView["WalletView"]
  f_Bank["Bank"]
  f_Bills["Bills"]
  f_BusinessAccount["BusinessAccount"]
  f_CreditCard["CreditCard"]
  f_GameStore["GameStore"]
  MONEY0 --> f_FinanceViews
  MONEY0 --> f_WalletView
  MONEY1 --> f_WalletView
  MONEY1 --> f_GameStore
  MONEY2 --> f_BankView
  MONEY2 --> f_Bank
  MONEY3 --> f_Bank
  MONEY4 --> f_BusinessAccountViews
  MONEY4 --> f_WalletView
  MONEY4 --> f_Bills
  MONEY5 --> f_BuyViews
  MONEY5 --> f_StoreRunViews
  MONEY5 --> f_CreditCardViews
  MONEY5 --> f_BusinessAccount
  MONEY5 --> f_CreditCard
  f_CreditCardViews -.-> f_CreditCard
  f_BankView -.-> f_Bank
  f_BusinessAccountViews -.-> f_BusinessAccount
  f_BusinessAccountViews -.-> f_Bills
  f_CreditCard -.-> f_BusinessAccount
  f_StoreRunViews -.-> f_CreditCard
  f_GameStore -.-> f_BusinessAccount
  f_GameStore -.-> f_CreditCard
  f_WalletView -.-> f_FinanceViews
  f_Bills -.-> f_BusinessAccount
  f_BuyViews -.-> f_BusinessAccount
  f_StoreRunViews -.-> f_BusinessAccount
  f_BusinessAccountViews -.-> f_CreditCard
  f_FinanceViews -.-> f_BusinessAccount
  f_WalletView -.-> f_BusinessAccountViews
  f_WalletView -.-> f_Bank
  f_BusinessAccount -.-> f_CreditCard
  f_BuyViews -.-> f_StoreRunViews
  f_BankView -.-> f_BusinessAccount
  f_WalletView -.-> f_BusinessAccount
  f_GameStore -.-> f_Bank
  f_BuyViews -.-> f_CreditCard
  f_BusinessAccountViews -.-> f_StoreRunViews
  f_CreditCardViews -.-> f_StoreRunViews
  f_CreditCardViews -.-> f_BusinessAccount
  f_FinanceViews -.-> f_Bank
```

**MONEY-01** The Finances screen shows all your money and your net worth.
- Direct: `WalletView`, `FinanceViews`
- Uses: `AppNav`, `AuctionHouse`, `Bank`, `BusinessAccount`, `BusinessAccountViews`, `CardStore`, `Cars`, `Charts`, `CounterEvents`, `Debt`, `DetailViews`, `DistributionLadder`, `GameCalendar`, `GradingBills`, `HubSummary`, `InventoryView`, `Losses`, `Lots`, `Panels`, `Payments`, `Placement`, `Retail`, `RetailOnline`, `SellerLevels`, `SellerLevelViews`, `StoreBuying`, `TaxBox`, `Taxes`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**MONEY-02** Money cards show personal worth and store worth separately.
- Direct: `FinanceViews`, `WalletView`
- Uses: `AppNav`, `AuctionHouse`, `Bank`, `BusinessAccount`, `BusinessAccountViews`, `CardStore`, `Cars`, `Charts`, `CounterEvents`, `Debt`, `DetailViews`, `DistributionLadder`, `GameCalendar`, `GradingBills`, `HubSummary`, `InventoryView`, `Losses`, `Lots`, `Panels`, `Payments`, `Placement`, `Retail`, `RetailOnline`, `SellerLevels`, `SellerLevelViews`, `StoreBuying`, `TaxBox`, `Taxes`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**MONEY-03** The game shows money that is on its way to you.
- Direct: `FinanceViews`, `WalletView`
- Uses: `AppNav`, `AuctionHouse`, `Bank`, `BusinessAccount`, `BusinessAccountViews`, `CardStore`, `Cars`, `Charts`, `CounterEvents`, `Debt`, `DetailViews`, `DistributionLadder`, `GameCalendar`, `GradingBills`, `HubSummary`, `InventoryView`, `Losses`, `Lots`, `Panels`, `Payments`, `Placement`, `Retail`, `RetailOnline`, `SellerLevels`, `SellerLevelViews`, `StoreBuying`, `TaxBox`, `Taxes`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**MONEY-04** The Activity screen lists each event.
- Direct: `WalletView`, `GameStore`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Charts`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FinanceViews`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `SellerLevelViews`, `Sentiment`, `SetPoll`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `TaxBox`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**MONEY-05** You have checking, bank savings, and a high-yield savings account (HYSA).
- Direct: `Bank`, `BankView`
- Uses: `BusinessAccount`, `DetailViews`, `GameCalendar`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**MONEY-06** Savings earn interest. The rates change.
- Direct: `Bank`, `BankView`
- Uses: `BusinessAccount`, `DetailViews`, `GameCalendar`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**MONEY-07** Bank transfers can take time. Checking can have a fee.
- Direct: `Bank`, `BankView`
- Uses: `BusinessAccount`, `DetailViews`, `GameCalendar`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**MONEY-08** Savings can cover an overdraft.
- Direct: `Bank`
- Uses: `GameCalendar`. Hubs: `Balance`, `GameStore`, `Inventory`, `Support`

**MONEY-09** A Bills box shows each bill to come. You select the account that pays.
- Direct: `Bills`, `WalletView`, `BusinessAccountViews`
- Uses: `AppNav`, `Bank`, `BusinessAccount`, `CardStore`, `Cars`, `Charts`, `CreditCard`, `Debt`, `DetailViews`, `DistributionLadder`, `FinanceViews`, `GradingBills`, `InventoryView`, `LateGame`, `LivingCosts`, `Losses`, `Panels`, `PsaBox`, `Quotes`, `RentedSpace`, `SellerLevels`, `SellerLevelViews`, `StoreLease`, `StoreRunViews`, `StoreStaff`, `TaxBox`, `Taxes`, `Upgrades`, `Vehicles`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**MONEY-10** "Pay from" controls select cash, card, or business money.
- Direct: `CreditCard`, `BusinessAccount`, `CreditCardViews`, `BuyViews`, `StoreRunViews`
- Uses: `AppNav`, `AuctionBuying`, `BoxContents`, `CardStore`, `CardViews`, `CaseOpenSheet`, `CollectionBuyViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CostViews`, `Counterfeits`, `Debt`, `DetailViews`, `DistributionLadder`, `Distributor`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Hunting`, `InfluencerPacks`, `InventoryView`, `Job`, `LocalStores`, `LookInsideSheet`, `Market`, `Meets`, `MysteryShop`, `Panels`, `Plug`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `Retail`, `RetailOnline`, `RipSettings`, `RipView`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `StoreBuying`, `StoreHours`, `StoreLease`, `StoreStaff`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Wholesale`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`


## Credit, loans, and taxes

```mermaid
flowchart LR
  CREDIT0(["CREDIT-01, 05..08"])
  CREDIT1(["CREDIT-02..03"])
  CREDIT2(["CREDIT-04"])
  CREDIT3(["CREDIT-09, 12"])
  CREDIT4(["CREDIT-10..11"])
  CREDIT5(["CREDIT-13"])
  f_CreditCardViews["CreditCardViews"]
  f_HubView["HubView"]
  f_LoansView["LoansView"]
  f_TaxBox["TaxBox"]
  f_Bills["Bills"]
  f_CreditCard["CreditCard"]
  f_Debt["Debt"]
  f_Inbox["Inbox"]
  f_Taxes["Taxes"]
  CREDIT0 --> f_LoansView
  CREDIT0 --> f_Debt
  CREDIT1 --> f_CreditCardViews
  CREDIT1 --> f_CreditCard
  CREDIT2 --> f_CreditCardViews
  CREDIT2 --> f_Bills
  CREDIT2 --> f_CreditCard
  CREDIT3 --> f_TaxBox
  CREDIT3 --> f_Taxes
  CREDIT4 --> f_TaxBox
  CREDIT4 --> f_Bills
  CREDIT4 --> f_Taxes
  CREDIT5 --> f_HubView
  CREDIT5 --> f_Debt
  CREDIT5 --> f_Inbox
  CREDIT5 --> f_Taxes
  f_LoansView -.-> f_Debt
  f_CreditCardViews -.-> f_CreditCard
  f_TaxBox -.-> f_Taxes
  f_CreditCard -.-> f_Debt
  f_Debt -.-> f_CreditCard
  f_Bills -.-> f_Taxes
  f_HubView -.-> f_Inbox
  f_Bills -.-> f_Debt
  f_Inbox -.-> f_Debt
  f_HubView -.-> f_Bills
  f_Debt -.-> f_Taxes
  f_HubView -.-> f_CreditCard
  f_HubView -.-> f_Debt
  f_CreditCardViews -.-> f_Debt
  f_HubView -.-> f_Taxes
  f_LoansView -.-> f_CreditCardViews
  f_CreditCard -.-> f_Taxes
  f_Taxes -.-> f_CreditCard
  f_Taxes -.-> f_Debt
```

**CREDIT-01** You have a credit score.
- Direct: `Debt`, `LoansView`
- Uses: `Bank`, `BusinessAccount`, `Cars`, `CounterEvents`, `CreditCard`, `CreditCardViews`, `DetailViews`, `DistributionLadder`, `GradingBills`, `LivingCosts`, `Panels`, `QuotedPrice`, `Retail`, `SetSections`, `StoreBuying`, `Taxes`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**CREDIT-02** A credit card has a limit, a statement, autopay, rewards, and cash advances.
- Direct: `CreditCard`, `CreditCardViews`
- Uses: `BusinessAccount`, `Debt`, `DetailViews`, `Panels`, `RipSettings`, `StoreRunViews`, `Taxes`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**CREDIT-03** The card can upgrade: Starter card, Cash back card, and Business purchase card.
- Direct: `CreditCard`, `CreditCardViews`
- Uses: `BusinessAccount`, `Debt`, `DetailViews`, `Panels`, `RipSettings`, `StoreRunViews`, `Taxes`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**CREDIT-04** The card can cover bills.
- Direct: `CreditCard`, `Bills`, `CreditCardViews`
- Uses: `BusinessAccount`, `CardStore`, `Cars`, `Debt`, `DetailViews`, `DistributionLadder`, `GradingBills`, `LateGame`, `LivingCosts`, `Losses`, `Panels`, `PsaBox`, `Quotes`, `RentedSpace`, `RipSettings`, `StoreLease`, `StoreRunViews`, `StoreStaff`, `Taxes`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**CREDIT-05** You can take personal loans, business loans, and payday loans.
- Direct: `Debt`, `LoansView`
- Uses: `Bank`, `BusinessAccount`, `Cars`, `CounterEvents`, `CreditCard`, `CreditCardViews`, `DetailViews`, `DistributionLadder`, `GradingBills`, `LivingCosts`, `Panels`, `QuotedPrice`, `Retail`, `SetSections`, `StoreBuying`, `Taxes`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**CREDIT-06** You can pawn an item, redeem it, or extend the ticket.
- Direct: `Debt`, `LoansView`
- Uses: `Bank`, `BusinessAccount`, `Cars`, `CounterEvents`, `CreditCard`, `CreditCardViews`, `DetailViews`, `DistributionLadder`, `GradingBills`, `LivingCosts`, `Panels`, `QuotedPrice`, `Retail`, `SetSections`, `StoreBuying`, `Taxes`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**CREDIT-07** Late payments bring fees and a lower score.
- Direct: `Debt`, `LoansView`
- Uses: `Bank`, `BusinessAccount`, `Cars`, `CounterEvents`, `CreditCard`, `CreditCardViews`, `DetailViews`, `DistributionLadder`, `GradingBills`, `LivingCosts`, `Panels`, `QuotedPrice`, `Retail`, `SetSections`, `StoreBuying`, `Taxes`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**CREDIT-08** A lender can send a debt to collections. Collections can take part of your pay.
- Direct: `Debt`, `LoansView`
- Uses: `Bank`, `BusinessAccount`, `Cars`, `CounterEvents`, `CreditCard`, `CreditCardViews`, `DetailViews`, `DistributionLadder`, `GradingBills`, `LivingCosts`, `Panels`, `QuotedPrice`, `Retail`, `SetSections`, `StoreBuying`, `Taxes`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**CREDIT-09** You can get a seller's permit.
- Direct: `Taxes`, `TaxBox`
- Uses: `BusinessAccount`, `CreditCard`, `Debt`, `DetailViews`, `InventoryView`, `LateGame`, `Panels`, `RipSettings`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**CREDIT-10** You collect and pay sales tax.
- Direct: `Taxes`, `Bills`, `TaxBox`
- Uses: `BusinessAccount`, `CardStore`, `Cars`, `CreditCard`, `Debt`, `DetailViews`, `DistributionLadder`, `GradingBills`, `InventoryView`, `LateGame`, `LivingCosts`, `Losses`, `Panels`, `PsaBox`, `Quotes`, `RentedSpace`, `RipSettings`, `StoreLease`, `StoreStaff`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**CREDIT-11** You pay income tax each quarter.
- Direct: `Taxes`, `Bills`, `TaxBox`
- Uses: `BusinessAccount`, `CardStore`, `Cars`, `CreditCard`, `Debt`, `DetailViews`, `DistributionLadder`, `GradingBills`, `InventoryView`, `LateGame`, `LivingCosts`, `Losses`, `Panels`, `PsaBox`, `Quotes`, `RentedSpace`, `RipSettings`, `StoreLease`, `StoreStaff`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**CREDIT-12** You select if you report cash sales. An audit can occur.
- Direct: `Taxes`, `TaxBox`
- Uses: `BusinessAccount`, `CreditCard`, `Debt`, `DetailViews`, `InventoryView`, `LateGame`, `Panels`, `RipSettings`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**CREDIT-13** Debt and tax reminders warn you before a due day.
- Direct: `Taxes`, `Debt`, `HubView`, `Inbox`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Charts`, `Collabs`, `ContactFavors`, `CounterEvents`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FavorLedger`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `GoalsMarketViews`, `GoView`, `GradingBills`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `InfluencerAmbient`, `InfluencerCallouts`, `Influencers`, `InventoryView`, `Job`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `MarketCalls`, `Meets`, `Meetups`, `Messages`, `OfferLotViews`, `Offers`, `Opportunities`, `OpportunityView`, `Packing`, `Panels`, `Plug`, `ProtectAnimation`, `PullBoxes`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipSettings`, `RipShip`, `RipView`, `SaleReceiptView`, `SeriesSchedule`, `SetPoll`, `Shorts`, `ShowDayView`, `Social`, `Storage`, `StoreBuying`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Travel`, `UIFixtures`, `Upgrades`, `Vehicles`, `Vending`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Getting around

```mermaid
flowchart LR
  TRAVEL0(["TRAVEL-01"])
  TRAVEL1(["TRAVEL-02"])
  TRAVEL2(["TRAVEL-03"])
  TRAVEL3(["TRAVEL-04"])
  TRAVEL4(["TRAVEL-05..06, 10..12"])
  TRAVEL5(["TRAVEL-07..09"])
  TRAVEL6(["TRAVEL-13"])
  TRAVEL7(["TRAVEL-14"])
  TRAVEL8(["TRAVEL-15"])
  f_GettingAroundView["GettingAroundView"]
  f_GoView["GoView"]
  f_HubOverview["HubOverview"]
  f_Cars["Cars"]
  f_GameStore["GameStore"]
  f_Packing["Packing"]
  f_StoreTrips["StoreTrips"]
  f_Supplies["Supplies"]
  f_Travel["Travel"]
  f_Vehicles["Vehicles"]
  f_Weather["Weather"]
  TRAVEL0 --> f_Travel
  TRAVEL1 --> f_GoView
  TRAVEL2 --> f_GettingAroundView
  TRAVEL2 --> f_Cars
  TRAVEL2 --> f_Travel
  TRAVEL2 --> f_Vehicles
  TRAVEL3 --> f_GettingAroundView
  TRAVEL3 --> f_Cars
  TRAVEL4 --> f_GettingAroundView
  TRAVEL4 --> f_Vehicles
  TRAVEL5 --> f_GettingAroundView
  TRAVEL5 --> f_Cars
  TRAVEL5 --> f_Vehicles
  TRAVEL6 --> f_HubOverview
  TRAVEL6 --> f_GameStore
  TRAVEL6 --> f_Travel
  TRAVEL7 --> f_Packing
  TRAVEL7 --> f_StoreTrips
  TRAVEL7 --> f_Vehicles
  TRAVEL8 --> f_Supplies
  TRAVEL8 --> f_Vehicles
  TRAVEL8 --> f_Weather
  f_GettingAroundView -.-> f_Vehicles
  f_GettingAroundView -.-> f_Cars
  f_Vehicles -.-> f_Cars
  f_Cars -.-> f_Vehicles
  f_Travel -.-> f_Cars
  f_GameStore -.-> f_Supplies
  f_GoView -.-> f_Vehicles
  f_GoView -.-> f_StoreTrips
  f_Cars -.-> f_Travel
  f_GameStore -.-> f_StoreTrips
  f_GoView -.-> f_Cars
  f_GoView -.-> f_Travel
  f_StoreTrips -.-> f_Travel
  f_Travel -.-> f_Vehicles
  f_GoView -.-> f_Weather
  f_HubOverview -.-> f_Weather
  f_GameStore -.-> f_Cars
  f_Travel -.-> f_Weather
  f_Weather -.-> f_Vehicles
  f_HubOverview -.-> f_StoreTrips
  f_HubOverview -.-> f_Travel
  f_GameStore -.-> f_Travel
  f_Packing -.-> f_Vehicles
  f_Weather -.-> f_Cars
  f_GoView -.-> f_Packing
  f_HubOverview -.-> f_Cars
  f_GameStore -.-> f_Packing
  f_GameStore -.-> f_Vehicles
  f_Packing -.-> f_Cars
  f_Packing -.-> f_Travel
  f_StoreTrips -.-> f_Cars
  f_StoreTrips -.-> f_Vehicles
  f_Supplies -.-> f_Packing
  f_Travel -.-> f_StoreTrips
  f_Vehicles -.-> f_StoreTrips
  f_Vehicles -.-> f_Travel
  f_Vehicles -.-> f_Weather
```

**TRAVEL-01** A town map sets the distance and time of each trip.
- Direct: `Travel`
- Uses: `Camping`, `CardStore`, `Cars`, `GameCalendar`, `LocalStores`, `Meets`, `StoreTrips`, `Upgrades`, `Vehicles`, `Vending`, `Weather`. Hubs: `Balance`, `GameStore`, `Shows`, `Support`

**TRAVEL-02** The Go screen shows where you can go now.
- Direct: `GoView`
- Uses: `AppNav`, `Camping`, `Cars`, `FleaMarket`, `GarageSales`, `HubView`, `LiveAuction`, `LivingCosts`, `Meets`, `Meetups`, `OpportunityView`, `Packing`, `StoreRunViews`, `StoreTrips`, `Travel`, `Upgrades`, `Vehicles`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Shows`, `Support`

**TRAVEL-03** You can walk, ride the bus, or use a rideshare.
- Direct: `Vehicles`, `Cars`, `Travel`, `GettingAroundView`
- Uses: `Camping`, `CardStore`, `Debt`, `DetailViews`, `GameCalendar`, `HubView`, `Job`, `JobCourses`, `LivingCosts`, `LocalStores`, `Losses`, `Meets`, `StoreTrips`, `Upgrades`, `Vending`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Shows`, `Support`

**TRAVEL-04** You can buy a car: beater, used, or newer.
- Direct: `Cars`, `GettingAroundView`
- Uses: `Debt`, `DetailViews`, `HubView`, `Job`, `JobCourses`, `LivingCosts`, `Losses`, `Travel`, `Upgrades`, `Vehicles`. Hubs: `Balance`, `Components`, `GameStore`, `Support`

**TRAVEL-05** You can buy a bike, commuter bike, e-scooter, e-bike, moped, or motorcycle.
- Direct: `Vehicles`, `GettingAroundView`
- Uses: `Cars`, `Debt`, `DetailViews`, `HubView`, `LivingCosts`, `StoreTrips`, `Travel`, `Upgrades`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Support`

**TRAVEL-06** A motorcycle needs a license test.
- Direct: `Vehicles`, `GettingAroundView`
- Uses: `Cars`, `Debt`, `DetailViews`, `HubView`, `LivingCosts`, `StoreTrips`, `Travel`, `Upgrades`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Support`

**TRAVEL-07** You can pay cash or take a vehicle loan.
- Direct: `Cars`, `Vehicles`, `GettingAroundView`
- Uses: `Debt`, `DetailViews`, `HubView`, `Job`, `JobCourses`, `LivingCosts`, `Losses`, `StoreTrips`, `Travel`, `Upgrades`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Support`

**TRAVEL-08** Vehicles can break down. You repair or scrap them.
- Direct: `Cars`, `Vehicles`, `GettingAroundView`
- Uses: `Debt`, `DetailViews`, `HubView`, `Job`, `JobCourses`, `LivingCosts`, `Losses`, `StoreTrips`, `Travel`, `Upgrades`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Support`

**TRAVEL-09** You can sell a vehicle. A lender can repossess it.
- Direct: `Cars`, `Vehicles`, `GettingAroundView`
- Uses: `Debt`, `DetailViews`, `HubView`, `Job`, `JobCourses`, `LivingCosts`, `Losses`, `StoreTrips`, `Travel`, `Upgrades`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Support`

**TRAVEL-10** A thief can take a parked bike or scooter.
- Direct: `Vehicles`, `GettingAroundView`
- Uses: `Cars`, `Debt`, `DetailViews`, `HubView`, `LivingCosts`, `StoreTrips`, `Travel`, `Upgrades`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Support`

**TRAVEL-11** Electric vehicles have a range.
- Direct: `Vehicles`, `GettingAroundView`
- Uses: `Cars`, `Debt`, `DetailViews`, `HubView`, `LivingCosts`, `StoreTrips`, `Travel`, `Upgrades`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Support`

**TRAVEL-12** You select the default travel mode.
- Direct: `Vehicles`, `GettingAroundView`
- Uses: `Cars`, `Debt`, `DetailViews`, `HubView`, `LivingCosts`, `StoreTrips`, `Travel`, `Upgrades`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Support`

**TRAVEL-13** Gas costs money. Traffic events change drive times.
- Direct: `Travel`, `GameStore`, `HubOverview`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `HubView`, `Hunting`, `Inbox`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Upgrades`, `Vehicles`, `Vending`, `Weather`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**TRAVEL-14** How you travel limits how much sealed product you can carry.
- Direct: `Packing`, `StoreTrips`, `Vehicles`
- Uses: `CardStore`, `Cars`, `Debt`, `EventResume`, `HubView`, `Hunting`, `Job`, `LivingCosts`, `LocalStores`, `Losses`, `Meets`, `Retail`, `Shorts`, `StoreHours`, `Travel`, `Upgrades`, `Weather`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Shows`

**TRAVEL-15** Rain can ruin sealed product on an open ride.
- Direct: `Weather`, `Supplies`, `Vehicles`
- Uses: `BusinessAccount`, `CardStore`, `Cars`, `CreditCard`, `Debt`, `GameCalendar`, `LivingCosts`, `Packing`, `StoreTrips`, `Taxes`, `Travel`, `Upgrades`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`


## Buy: online

```mermaid
flowchart LR
  ONLINE0(["ONLINE-01"])
  ONLINE1(["ONLINE-02..03"])
  ONLINE2(["ONLINE-04"])
  ONLINE3(["ONLINE-05"])
  ONLINE4(["ONLINE-06"])
  ONLINE5(["ONLINE-07"])
  ONLINE6(["ONLINE-08..10"])
  ONLINE7(["ONLINE-11"])
  ONLINE8(["ONLINE-12"])
  ONLINE9(["ONLINE-13"])
  ONLINE10(["ONLINE-14"])
  f_BuyViews["BuyViews"]
  f_ChainSitesView["ChainSitesView"]
  f_FlipperViews["FlipperViews"]
  f_Counterfeits["Counterfeits"]
  f_GameStore["GameStore"]
  f_Market["Market"]
  f_Meetups["Meetups"]
  f_RetailOnline["RetailOnline"]
  f_Upgrades["Upgrades"]
  ONLINE0 --> f_BuyViews
  ONLINE0 --> f_GameStore
  ONLINE0 --> f_Market
  ONLINE0 --> f_RetailOnline
  ONLINE1 --> f_BuyViews
  ONLINE1 --> f_Market
  ONLINE2 --> f_BuyViews
  ONLINE2 --> f_Counterfeits
  ONLINE2 --> f_Market
  ONLINE3 --> f_BuyViews
  ONLINE3 --> f_Market
  ONLINE3 --> f_Meetups
  ONLINE4 --> f_BuyViews
  ONLINE4 --> f_GameStore
  ONLINE4 --> f_Meetups
  ONLINE5 --> f_BuyViews
  ONLINE5 --> f_GameStore
  ONLINE5 --> f_Market
  ONLINE6 --> f_ChainSitesView
  ONLINE6 --> f_RetailOnline
  ONLINE7 --> f_FlipperViews
  ONLINE7 --> f_RetailOnline
  ONLINE7 --> f_Upgrades
  ONLINE8 --> f_BuyViews
  ONLINE8 --> f_ChainSitesView
  ONLINE8 --> f_GameStore
  ONLINE8 --> f_RetailOnline
  ONLINE8 --> f_Upgrades
  ONLINE9 --> f_BuyViews
  ONLINE9 --> f_RetailOnline
  ONLINE10 --> f_BuyViews
  ONLINE10 --> f_GameStore
  f_BuyViews -.-> f_Market
  f_ChainSitesView -.-> f_RetailOnline
  f_GameStore -.-> f_Market
  f_GameStore -.-> f_Counterfeits
  f_GameStore -.-> f_Upgrades
  f_FlipperViews -.-> f_RetailOnline
  f_RetailOnline -.-> f_Market
  f_Meetups -.-> f_Market
  f_ChainSitesView -.-> f_Market
  f_GameStore -.-> f_Meetups
  f_Market -.-> f_Counterfeits
  f_BuyViews -.-> f_RetailOnline
  f_BuyViews -.-> f_Upgrades
  f_Counterfeits -.-> f_Upgrades
  f_GameStore -.-> f_RetailOnline
  f_ChainSitesView -.-> f_Upgrades
  f_Meetups -.-> f_Counterfeits
  f_RetailOnline -.-> f_Upgrades
  f_ChainSitesView -.-> f_BuyViews
  f_FlipperViews -.-> f_Upgrades
  f_Counterfeits -.-> f_Market
```

**ONLINE-01** Pokemon Center has drops. You get one attempt, and the order can be cancelled.
- Direct: `GameStore`, `Market`, `BuyViews`, `RetailOnline`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cars`, `CaseOpenSheet`, `Cases`, `CollectionBuyViews`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `ErrorPrints`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `HubView`, `Hunting`, `InfluencerCallouts`, `InfluencerPacks`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `LookInsideSheet`, `Losses`, `Lots`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `MysteryShop`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `SetSections`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**ONLINE-02** Amazon sells items at or above market price.
- Direct: `Market`, `BuyViews`
- Uses: `AppNav`, `AuctionBuying`, `BusinessAccount`, `CardViews`, `CaseOpenSheet`, `Cases`, `CollectionBuyViews`, `Counterfeits`, `CreditCard`, `Distributor`, `ErrorPrints`, `HubView`, `InfluencerPacks`, `InventoryView`, `LookInsideSheet`, `MysteryShop`, `Plug`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Retail`, `RetailOnline`, `SetSections`, `StoreRunViews`, `StoreTrips`, `Supplies`, `Upgrades`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**ONLINE-03** Hyped Reseller always has stock at a high price.
- Direct: `Market`, `BuyViews`
- Uses: `AppNav`, `AuctionBuying`, `BusinessAccount`, `CardViews`, `CaseOpenSheet`, `Cases`, `CollectionBuyViews`, `Counterfeits`, `CreditCard`, `Distributor`, `ErrorPrints`, `HubView`, `InfluencerPacks`, `InventoryView`, `LookInsideSheet`, `MysteryShop`, `Plug`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Retail`, `RetailOnline`, `SetSections`, `StoreRunViews`, `StoreTrips`, `Supplies`, `Upgrades`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**ONLINE-04** eBay sells sealed product and singles. Sellers have ratings.
- Direct: `Market`, `BuyViews`, `Counterfeits`
- Uses: `AppNav`, `AuctionBuying`, `BusinessAccount`, `Callouts`, `CardViews`, `CaseOpenSheet`, `Cases`, `CollectionBuyViews`, `CreditCard`, `Distributor`, `ErrorPrints`, `HubView`, `InfluencerPacks`, `InventoryView`, `LocalStores`, `LookInsideSheet`, `MysteryShop`, `Perks`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RetailOnline`, `SetSections`, `Social`, `StoreRunViews`, `StoreTrips`, `Supplies`, `Upgrades`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**ONLINE-05** Facebook Marketplace has local listings with pickup or shipping.
- Direct: `Market`, `Meetups`, `BuyViews`
- Uses: `AppNav`, `AuctionBuying`, `BusinessAccount`, `CardViews`, `CaseOpenSheet`, `Cases`, `CollectionBuyViews`, `Condition`, `Counterfeits`, `CreditCard`, `Demand`, `Distributor`, `ErrorPrints`, `HubView`, `InfluencerPacks`, `InventoryView`, `LookInsideSheet`, `MysteryShop`, `Payments`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Retail`, `RetailOnline`, `Sales`, `Seasons`, `SetSections`, `StoreRunViews`, `StoreTrips`, `Supplies`, `Upgrades`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**ONLINE-06** A Facebook pickup can be on a later day.
- Direct: `Meetups`, `GameStore`, `BuyViews`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cars`, `CaseOpenSheet`, `Cases`, `CollectionBuyViews`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `HubView`, `Hunting`, `InfluencerCallouts`, `InfluencerPacks`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `LookInsideSheet`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Messages`, `Milestones`, `MoveItems`, `MysteryShop`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `SetSections`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**ONLINE-07** Ordered items arrive after a delivery time.
- Direct: `GameStore`, `Market`, `BuyViews`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cars`, `CaseOpenSheet`, `Cases`, `CollectionBuyViews`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `ErrorPrints`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `HubView`, `Hunting`, `InfluencerCallouts`, `InfluencerPacks`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `LookInsideSheet`, `Losses`, `Lots`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `MysteryShop`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `SetSections`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**ONLINE-08** A Walmart drawing opens each week.
- Direct: `RetailOnline`, `ChainSitesView`
- Uses: `BusinessAccount`, `BuyViews`, `Callouts`, `CreditCard`, `Debt`, `DetailViews`, `Flippers`, `GameCalendar`, `HubView`, `Hunting`, `InventoryView`, `LocalStores`, `Market`, `QuotedPrice`, `Quotes`, `Retail`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**ONLINE-09** Target.com has drops.
- Direct: `RetailOnline`, `ChainSitesView`
- Uses: `BusinessAccount`, `BuyViews`, `Callouts`, `CreditCard`, `Debt`, `DetailViews`, `Flippers`, `GameCalendar`, `HubView`, `Hunting`, `InventoryView`, `LocalStores`, `Market`, `QuotedPrice`, `Quotes`, `Retail`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**ONLINE-10** Strict chains use drawings.
- Direct: `RetailOnline`, `ChainSitesView`
- Uses: `BusinessAccount`, `BuyViews`, `Callouts`, `CreditCard`, `Debt`, `DetailViews`, `Flippers`, `GameCalendar`, `HubView`, `Hunting`, `InventoryView`, `LocalStores`, `Market`, `QuotedPrice`, `Quotes`, `Retail`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**ONLINE-11** Monthly restock alerts have tiers.
- Direct: `RetailOnline`, `FlipperViews`, `Upgrades`
- Uses: `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `CreditCard`, `Debt`, `DetailViews`, `Flippers`, `GameCalendar`, `Hunting`, `LateGame`, `LocalStores`, `Losses`, `Market`, `Packing`, `Panels`, `Payments`, `Perks`, `PrintRuns`, `Quotes`, `Retail`, `RipShip`, `Rivals`, `SellerLevels`, `Shorts`, `Showcase`, `Social`, `StorePricing`, `StoreUpgrades`, `Vehicles`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**ONLINE-12** A checkout bot increases drop odds and adds risk.
- Direct: `Upgrades`, `RetailOnline`, `GameStore`, `BuyViews`, `ChainSitesView`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `CardViews`, `Cars`, `CaseOpenSheet`, `Cases`, `CollectionBuyViews`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `HubView`, `Hunting`, `InfluencerCallouts`, `InfluencerPacks`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `LookInsideSheet`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `MysteryShop`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `SetSections`, `ShopTies`, `Shorts`, `Showcase`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**ONLINE-13** An online shipment can get lost. You claim a refund.
- Direct: `RetailOnline`, `BuyViews`
- Uses: `AppNav`, `AuctionBuying`, `BusinessAccount`, `Callouts`, `CardViews`, `CaseOpenSheet`, `CollectionBuyViews`, `CreditCard`, `Debt`, `Distributor`, `Flippers`, `GameCalendar`, `HubView`, `Hunting`, `InfluencerPacks`, `InventoryView`, `LocalStores`, `LookInsideSheet`, `Market`, `MysteryShop`, `Plug`, `QuotedPrice`, `Retail`, `SetSections`, `StoreRunViews`, `StoreTrips`, `Supplies`, `Upgrades`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**ONLINE-14** The game shows a drop chance before you try.
- Direct: `GameStore`, `BuyViews`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cars`, `CaseOpenSheet`, `Cases`, `CollectionBuyViews`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `HubView`, `Hunting`, `InfluencerCallouts`, `InfluencerPacks`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `LookInsideSheet`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `MysteryShop`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `SetSections`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`


## Mystery boxes (online)

```mermaid
flowchart LR
  MYSTERY0(["MYSTERY-01"])
  MYSTERY1(["MYSTERY-02..08, 10..11"])
  MYSTERY2(["MYSTERY-09"])
  MYSTERY3(["MYSTERY-12"])
  MYSTERY4(["MYSTERY-13"])
  f_AppNav["AppNav"]
  f_BuyViews["BuyViews"]
  f_MysteryShopViews["MysteryShopViews"]
  f_OddsSheet["OddsSheet"]
  f_Counterfeits["Counterfeits"]
  f_MysteryShop["MysteryShop"]
  f_OddsEngine["OddsEngine"]
  f_PackEditions["PackEditions"]
  f_PackRun["PackRun"]
  MYSTERY0 --> f_AppNav
  MYSTERY0 --> f_BuyViews
  MYSTERY0 --> f_MysteryShopViews
  MYSTERY0 --> f_MysteryShop
  MYSTERY1 --> f_MysteryShopViews
  MYSTERY1 --> f_MysteryShop
  MYSTERY2 --> f_Counterfeits
  MYSTERY2 --> f_MysteryShop
  MYSTERY3 --> f_OddsSheet
  MYSTERY3 --> f_MysteryShop
  MYSTERY3 --> f_OddsEngine
  MYSTERY3 --> f_PackRun
  MYSTERY4 --> f_MysteryShopViews
  MYSTERY4 --> f_OddsSheet
  MYSTERY4 --> f_MysteryShop
  MYSTERY4 --> f_PackEditions
  f_PackEditions -.-> f_PackRun
  f_PackRun -.-> f_OddsEngine
  f_MysteryShopViews -.-> f_MysteryShop
  f_MysteryShop -.-> f_PackRun
  f_OddsSheet -.-> f_PackRun
  f_MysteryShopViews -.-> f_PackRun
  f_PackEditions -.-> f_OddsEngine
  f_PackRun -.-> f_PackEditions
  f_BuyViews -.-> f_AppNav
  f_OddsSheet -.-> f_OddsEngine
  f_OddsSheet -.-> f_PackEditions
  f_MysteryShopViews -.-> f_OddsEngine
  f_MysteryShop -.-> f_OddsEngine
  f_MysteryShop -.-> f_PackEditions
  f_PackEditions -.-> f_MysteryShop
  f_AppNav -.-> f_BuyViews
  f_BuyViews -.-> f_MysteryShop
  f_MysteryShop -.-> f_Counterfeits
  f_AppNav -.-> f_MysteryShopViews
  f_MysteryShopViews -.-> f_OddsSheet
  f_MysteryShopViews -.-> f_PackEditions
```

**MYSTERY-01** An online mystery shop is under Buy > Mystery boxes. All seller names are not real companies.
- Direct: `MysteryShop`, `MysteryShopViews`, `BuyViews`, `AppNav`
- Uses: `AuctionBuying`, `AuctionsView`, `BackRoomView`, `BankView`, `BusinessAccount`, `BusinessView`, `CalendarView`, `CalloutViews`, `CardStoreView`, `CardViews`, `CaseOpenSheet`, `ChainSitesView`, `ChaseBoardView`, `CollectionBuyViews`, `CollectionViews`, `ContactsView`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `Distributor`, `GettingAroundView`, `GoalsMarketViews`, `GoView`, `GradeFinderView`, `HubView`, `InboxView`, `InfluencerAmbientViews`, `InfluencerPacks`, `InfluencerViews`, `InventoryView`, `JobView`, `LiveStream`, `LoansView`, `LocalStores`, `LookInsideSheet`, `Market`, `MarketCallsView`, `MessagesView`, `OddsEngine`, `OddsSheet`, `OpportunityView`, `PackDropViews`, `PackEditions`, `PackRun`, `PackStudioViews`, `Plug`, `PokemonBinderViews`, `QuotedPrice`, `RentalViews`, `RetailOnline`, `RipCard`, `RipModel`, `RipShip`, `SetPollViews`, `SetSections`, `SettingsView`, `ShipQueueView`, `Shorts`, `SocialViews`, `SponsorDirectoryView`, `StorageView`, `StoreRunViews`, `StoreTrips`, `Supplies`, `SuppliesViews`, `UIFixtures`, `Upgrades`, `UpgradesView`, `VendingViews`, `WalletView`, `Wholesale`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**MYSTERY-02** "Rip Vault" sells Bronze, Silver, Gold, Platinum, and Diamond packs, from $15 to $1,000.
- Direct: `MysteryShop`, `MysteryShopViews`
- Uses: `BusinessAccount`, `CardViews`, `Counterfeits`, `CreatorEconomy`, `DetailViews`, `HubView`, `InventoryView`, `OddsEngine`, `OddsSheet`, `PackEditions`, `PackRun`, `RipCard`, `StoreRunViews`, `Supplies`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**MYSTERY-03** A Rip Vault pack gives one card or slab. You see it immediately.
- Direct: `MysteryShop`, `MysteryShopViews`
- Uses: `BusinessAccount`, `CardViews`, `Counterfeits`, `CreatorEconomy`, `DetailViews`, `HubView`, `InventoryView`, `OddsEngine`, `OddsSheet`, `PackEditions`, `PackRun`, `RipCard`, `StoreRunViews`, `Supplies`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**MYSTERY-04** You keep a vault pull, or you sell it back for 85% of market.
- Direct: `MysteryShop`, `MysteryShopViews`
- Uses: `BusinessAccount`, `CardViews`, `Counterfeits`, `CreatorEconomy`, `DetailViews`, `HubView`, `InventoryView`, `OddsEngine`, `OddsSheet`, `PackEditions`, `PackRun`, `RipCard`, `StoreRunViews`, `Supplies`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**MYSTERY-05** A kept vault pull ships to you in 3 days.
- Direct: `MysteryShop`, `MysteryShopViews`
- Uses: `BusinessAccount`, `CardViews`, `Counterfeits`, `CreatorEconomy`, `DetailViews`, `HubView`, `InventoryView`, `OddsEngine`, `OddsSheet`, `PackEditions`, `PackRun`, `RipCard`, `StoreRunViews`, `Supplies`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**MYSTERY-06** "Sealed Crate" sells a Pack stack, a Box crate, and a Vintage vault. They hold sealed product or packs.
- Direct: `MysteryShop`, `MysteryShopViews`
- Uses: `BusinessAccount`, `CardViews`, `Counterfeits`, `CreatorEconomy`, `DetailViews`, `HubView`, `InventoryView`, `OddsEngine`, `OddsSheet`, `PackEditions`, `PackRun`, `RipCard`, `StoreRunViews`, `Supplies`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**MYSTERY-07** "The Anything Box" sells Small, Medium, and Huge boxes. A box can hold cards, slabs, sealed product, bulk, or supplies.
- Direct: `MysteryShop`, `MysteryShopViews`
- Uses: `BusinessAccount`, `CardViews`, `Counterfeits`, `CreatorEconomy`, `DetailViews`, `HubView`, `InventoryView`, `OddsEngine`, `OddsSheet`, `PackEditions`, `PackRun`, `RipCard`, `StoreRunViews`, `Supplies`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**MYSTERY-08** Rip Vault and Sealed Crate show pull odds: Floor, Solid, Big hit, and Grail.
- Direct: `MysteryShop`, `MysteryShopViews`
- Uses: `BusinessAccount`, `CardViews`, `Counterfeits`, `CreatorEconomy`, `DetailViews`, `HubView`, `InventoryView`, `OddsEngine`, `OddsSheet`, `PackEditions`, `PackRun`, `RipCard`, `StoreRunViews`, `Supplies`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**MYSTERY-09** The Anything Box does not show odds. Some of its items can be fake.
- Direct: `MysteryShop`, `Counterfeits`
- Uses: `BusinessAccount`, `Callouts`, `Cases`, `CreatorEconomy`, `LocalStores`, `Market`, `OddsEngine`, `PackEditions`, `PackRun`, `Perks`, `PriceCycle`, `Relationships`, `Social`, `Supplies`, `Upgrades`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`

**MYSTERY-10** Crates and Anything Boxes ship in 3 or 5 days. You open them when they arrive.
- Direct: `MysteryShop`, `MysteryShopViews`
- Uses: `BusinessAccount`, `CardViews`, `Counterfeits`, `CreatorEconomy`, `DetailViews`, `HubView`, `InventoryView`, `OddsEngine`, `OddsSheet`, `PackEditions`, `PackRun`, `RipCard`, `StoreRunViews`, `Supplies`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**MYSTERY-11** An open screen reveals the contents, the value of each item, and the total.
- Direct: `MysteryShop`, `MysteryShopViews`
- Uses: `BusinessAccount`, `CardViews`, `Counterfeits`, `CreatorEconomy`, `DetailViews`, `HubView`, `InventoryView`, `OddsEngine`, `OddsSheet`, `PackEditions`, `PackRun`, `RipCard`, `StoreRunViews`, `Supplies`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**MYSTERY-12** Each box is one unit of a finite print run. An Odds sheet shows the counts and the units sold.
- Direct: `OddsEngine`, `PackRun`, `MysteryShop`, `OddsSheet`
- Uses: `BusinessAccount`, `Counterfeits`, `CreatorEconomy`, `DetailViews`, `InfluencerPacks`, `Influencers`, `PackEditions`, `Perks`, `PlayerPacks`, `Supplies`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`

**MYSTERY-13** Each box has numbered editions. A new edition has a new chase board and new items.
- Direct: `PackEditions`, `MysteryShop`, `MysteryShopViews`, `OddsSheet`
- Uses: `BusinessAccount`, `CardViews`, `Counterfeits`, `CreatorEconomy`, `DetailViews`, `HubView`, `InfluencerAmbient`, `InfluencerCatalog`, `InfluencerPacks`, `Influencers`, `InventoryView`, `OddsEngine`, `PackRun`, `Perks`, `RipCard`, `StoreRunViews`, `Supplies`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`


## Buy: local stores

```mermaid
flowchart LR
  LOCAL0(["LOCAL-01"])
  LOCAL1(["LOCAL-02..03"])
  LOCAL2(["LOCAL-04"])
  LOCAL3(["LOCAL-05"])
  LOCAL4(["LOCAL-06..09"])
  LOCAL5(["LOCAL-10"])
  LOCAL6(["LOCAL-11"])
  LOCAL7(["LOCAL-12..13"])
  LOCAL8(["LOCAL-14"])
  LOCAL9(["LOCAL-15"])
  LOCAL10(["LOCAL-16"])
  LOCAL11(["LOCAL-17"])
  f_BuyViews["BuyViews"]
  f_StoreRunViews["StoreRunViews"]
  f_FlipperViews["FlipperViews"]
  f_GoView["GoView"]
  f_HubView["HubView"]
  f_OpportunityView["OpportunityView"]
  f_Camping["Camping"]
  f_Flippers["Flippers"]
  f_GameStore["GameStore"]
  f_Hunting["Hunting"]
  f_Inventory["Inventory"]
  f_LocalStores["LocalStores"]
  f_Retail["Retail"]
  f_ShopEncounters["ShopEncounters"]
  f_StoreTrips["StoreTrips"]
  f_Travel["Travel"]
  f_UnboxView["UnboxView"]
  LOCAL0 --> f_StoreRunViews
  LOCAL0 --> f_StoreTrips
  LOCAL0 --> f_Travel
  LOCAL1 --> f_StoreRunViews
  LOCAL1 --> f_LocalStores
  LOCAL2 --> f_StoreRunViews
  LOCAL2 --> f_Hunting
  LOCAL2 --> f_LocalStores
  LOCAL3 --> f_BuyViews
  LOCAL3 --> f_StoreRunViews
  LOCAL3 --> f_GameStore
  LOCAL3 --> f_LocalStores
  LOCAL4 --> f_StoreRunViews
  LOCAL4 --> f_Retail
  LOCAL5 --> f_GoView
  LOCAL5 --> f_HubView
  LOCAL5 --> f_OpportunityView
  LOCAL5 --> f_Camping
  LOCAL6 --> f_StoreRunViews
  LOCAL6 --> f_Camping
  LOCAL7 --> f_StoreRunViews
  LOCAL7 --> f_Hunting
  LOCAL8 --> f_FlipperViews
  LOCAL8 --> f_Flippers
  LOCAL8 --> f_Retail
  LOCAL9 --> f_Flippers
  LOCAL10 --> f_StoreRunViews
  LOCAL10 --> f_FlipperViews
  LOCAL10 --> f_Inventory
  LOCAL10 --> f_Retail
  LOCAL10 --> f_UnboxView
  LOCAL11 --> f_StoreRunViews
  LOCAL11 --> f_ShopEncounters
  f_GameStore -.-> f_LocalStores
  f_Retail -.-> f_LocalStores
  f_StoreRunViews -.-> f_ShopEncounters
  f_StoreRunViews -.-> f_Retail
  f_StoreRunViews -.-> f_LocalStores
  f_GoView -.-> f_Camping
  f_Flippers -.-> f_Retail
  f_StoreRunViews -.-> f_Hunting
  f_Travel -.-> f_LocalStores
  f_OpportunityView -.-> f_Camping
  f_GameStore -.-> f_Retail
  f_StoreRunViews -.-> f_StoreTrips
  f_FlipperViews -.-> f_Retail
  f_Camping -.-> f_Retail
  f_HubView -.-> f_GoView
  f_HubView -.-> f_Camping
  f_Camping -.-> f_LocalStores
  f_GoView -.-> f_StoreTrips
  f_Hunting -.-> f_LocalStores
  f_HubView -.-> f_Retail
  f_GameStore -.-> f_StoreTrips
  f_Retail -.-> f_Flippers
  f_GoView -.-> f_Travel
  f_GameStore -.-> f_Flippers
  f_ShopEncounters -.-> f_LocalStores
  f_StoreTrips -.-> f_Hunting
  f_StoreTrips -.-> f_Travel
  f_FlipperViews -.-> f_LocalStores
  f_GameStore -.-> f_Hunting
  f_BuyViews -.-> f_StoreRunViews
  f_StoreRunViews -.-> f_FlipperViews
  f_StoreRunViews -.-> f_HubView
  f_StoreRunViews -.-> f_Flippers
  f_StoreRunViews -.-> f_Travel
  f_GoView -.-> f_HubView
  f_HubView -.-> f_Flippers
  f_HubView -.-> f_StoreTrips
  f_OpportunityView -.-> f_HubView
  f_OpportunityView -.-> f_Flippers
  f_OpportunityView -.-> f_Retail
```

The diagram omits 29 weaker dependencies.

**LOCAL-01** You drive to local stores. Each visit uses time.
- Direct: `StoreTrips`, `StoreRunViews`, `Travel`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `Camping`, `CardStore`, `CardViews`, `Cars`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CostViews`, `CreditCard`, `DetailViews`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Hunting`, `Job`, `LocalStores`, `LookInsideSheet`, `Losses`, `Market`, `Meets`, `Panels`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `Retail`, `RetailOnline`, `RipView`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `StoreBuying`, `Upgrades`, `Vehicles`, `Vending`, `Vendors`, `Weather`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**LOCAL-02** Big stores are Target, Walmart, Best Buy, GameStop, Barnes & Noble, and a warehouse club.
- Direct: `LocalStores`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CostViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Hunting`, `Job`, `LookInsideSheet`, `Market`, `Meets`, `Panels`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `Retail`, `RetailOnline`, `RipView`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `StoreBuying`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**LOCAL-03** Game shops are Cardboard Castle and Top Deck Games.
- Direct: `LocalStores`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CostViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Hunting`, `Job`, `LookInsideSheet`, `Market`, `Meets`, `Panels`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `Retail`, `RetailOnline`, `RipView`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `StoreBuying`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**LOCAL-04** Hunting places are two thrift stores, an antique mall, and a pawn shop.
- Direct: `Hunting`, `LocalStores`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CostViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `ErrorPrints`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Influencers`, `Job`, `LookInsideSheet`, `Market`, `Meets`, `Panels`, `Perks`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `Retail`, `RetailOnline`, `RipView`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `StoreBuying`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**LOCAL-05** Stores sell from a shelf at retail price.
- Direct: `GameStore`, `LocalStores`, `BuyViews`, `StoreRunViews`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cars`, `CaseOpenSheet`, `Cases`, `CollectionBuyViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `ContactAsks`, `ContactFavors`, `CostViews`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GarageSales`, `Giveaway`, `GoodsDetailSheet`, `GoView`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `HubView`, `Hunting`, `InfluencerCallouts`, `InfluencerPacks`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LookInsideSheet`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `MysteryShop`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `SaleProblems`, `Sales`, `SealedSales`, `Seasons`, `SellerLevels`, `SellSealedBox`, `Sentiment`, `SetPoll`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `Shorts`, `ShowGoodsDetail`, `ShowGoodsRows`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Vendors`, `Wholesale`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**LOCAL-06** Chains set purchase limits. They become more strict if you buy too much.
- Direct: `Retail`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CostViews`, `CreditCard`, `DetailViews`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Hunting`, `Job`, `LocalStores`, `LookInsideSheet`, `Market`, `Meets`, `Panels`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RetailOnline`, `RipView`, `Rivals`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `StoreBuying`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**LOCAL-07** A chain can ban you.
- Direct: `Retail`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CostViews`, `CreditCard`, `DetailViews`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Hunting`, `Job`, `LocalStores`, `LookInsideSheet`, `Market`, `Meets`, `Panels`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RetailOnline`, `RipView`, `Rivals`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `StoreBuying`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**LOCAL-08** The warehouse club needs a membership.
- Direct: `Retail`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CostViews`, `CreditCard`, `DetailViews`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Hunting`, `Job`, `LocalStores`, `LookInsideSheet`, `Market`, `Meets`, `Panels`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RetailOnline`, `RipView`, `Rivals`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `StoreBuying`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**LOCAL-09** Another shopper can take the stock before you.
- Direct: `Retail`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CostViews`, `CreditCard`, `DetailViews`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Hunting`, `Job`, `LocalStores`, `LookInsideSheet`, `Market`, `Meets`, `Panels`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RetailOnline`, `RipView`, `Rivals`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `StoreBuying`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**LOCAL-10** You can camp a restock day.
- Direct: `Camping`, `HubView`, `GoView`, `OpportunityView`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `CardStore`, `Cars`, `Charts`, `CostViews`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `FlipperViews`, `GameCalendar`, `GarageSales`, `GoalsMarketViews`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InventoryView`, `Job`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `Market`, `MarketCalls`, `Meets`, `Meetups`, `OfferLotViews`, `Opportunities`, `Packing`, `Panels`, `Plug`, `PrintRuns`, `ProtectAnimation`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipShip`, `RipView`, `Rivals`, `SaleReceiptView`, `SeriesSchedule`, `SetSections`, `Shorts`, `ShowDayView`, `Social`, `Storage`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vehicles`, `Vending`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**LOCAL-11** Official card machines restock. You can wait at a machine.
- Direct: `Camping`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CostViews`, `CreditCard`, `DetailViews`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GarageSales`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Hunting`, `Job`, `LocalStores`, `LookInsideSheet`, `Market`, `Meets`, `Panels`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `Retail`, `RetailOnline`, `RipView`, `Rivals`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `StoreBuying`, `StoreShift`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**LOCAL-12** Hunting places have new stock each week, with cards, slabs, sealed product, binders, and bulk boxes.
- Direct: `Hunting`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CostViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `ErrorPrints`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Influencers`, `Job`, `LocalStores`, `LookInsideSheet`, `Market`, `Meets`, `Panels`, `Perks`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `Retail`, `RetailOnline`, `RipView`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `StoreBuying`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**LOCAL-13** The game keeps notes on each hunting place.
- Direct: `Hunting`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CostViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `ErrorPrints`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Influencers`, `Job`, `LocalStores`, `LookInsideSheet`, `Market`, `Meets`, `Panels`, `Perks`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `Retail`, `RetailOnline`, `RipView`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `StoreBuying`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**LOCAL-14** Flippers drain shelves and dump stock.
- Direct: `Flippers`, `Retail`, `FlipperViews`
- Uses: `Callouts`, `CardStore`, `DetailViews`, `GameCalendar`, `Hunting`, `LocalStores`, `Market`, `Panels`, `PriceCycle`, `PrintRuns`, `Relationships`, `RetailOnline`, `Rivals`, `Seasons`, `StorePricing`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**LOCAL-15** Scalper heat builds when you resell hot product.
- Direct: `Flippers`
- Uses: `Callouts`, `CardStore`, `GameCalendar`, `LocalStores`, `PriceCycle`, `PrintRuns`, `Retail`, `Seasons`, `StorePricing`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`

**LOCAL-16** You can rip product at the shop, when the shop offers it.
- Direct: `Retail`, `Inventory`, `StoreRunViews`, `UnboxView`, `FlipperViews`
- Uses: `add_extra_promos.py`, `add_full_art.py`, `AppNav`, `AuctionHouse`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cases`, `cases.py`, `catalog.py`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CopyErrors`, `CostViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `Effects.metal`, `ErrorPrints`, `EventResume`, `fill_graded.py`, `finish_catalog.py`, `Flippers`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HitEffects`, `HubView`, `Hunting`, `Job`, `LocalStores`, `LookInsideSheet`, `Market`, `MasterSets`, `Meets`, `PackEditions`, `PackView`, `Panels`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `RetailOnline`, `RipCard`, `RipView`, `Rivals`, `SealedSales`, `SellSealedBox`, `set_index.py`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `SlabViews`, `StoreBuying`, `StoreTrips`, `Supplies`, `Travel`, `Upgrades`, `Vendors`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `SetData`, `Shows`, `Support`

**LOCAL-17** Random store encounters occur: a kid with a hit, a buyer, a seller, a tip, or a trader.
- Direct: `ShopEncounters`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CostViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GarageSales`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Hunting`, `Job`, `LocalStores`, `LookInsideSheet`, `Market`, `Meets`, `Messages`, `Panels`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `Retail`, `RetailOnline`, `RipView`, `Sales`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `Social`, `StoreBuying`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Game shops

```mermaid
flowchart LR
  SHOP0(["SHOP-01"])
  SHOP1(["SHOP-02..03"])
  SHOP2(["SHOP-04"])
  SHOP3(["SHOP-05..06"])
  SHOP4(["SHOP-07"])
  SHOP5(["SHOP-08"])
  SHOP6(["SHOP-09"])
  f_SellSealedBox["SellSealedBox"]
  f_ShopTiesViews["ShopTiesViews"]
  f_StoreRunViews["StoreRunViews"]
  f_Consignment["Consignment"]
  f_GameStore["GameStore"]
  f_LocalStores["LocalStores"]
  f_Relationships["Relationships"]
  f_SealedSales["SealedSales"]
  f_ShopTies["ShopTies"]
  SHOP0 --> f_StoreRunViews
  SHOP0 --> f_LocalStores
  SHOP0 --> f_Relationships
  SHOP1 --> f_StoreRunViews
  SHOP1 --> f_GameStore
  SHOP1 --> f_LocalStores
  SHOP2 --> f_StoreRunViews
  SHOP2 --> f_Relationships
  SHOP3 --> f_StoreRunViews
  SHOP3 --> f_GameStore
  SHOP4 --> f_SellSealedBox
  SHOP4 --> f_StoreRunViews
  SHOP4 --> f_SealedSales
  SHOP5 --> f_StoreRunViews
  SHOP5 --> f_Consignment
  SHOP6 --> f_ShopTiesViews
  SHOP6 --> f_ShopTies
  f_GameStore -.-> f_LocalStores
  f_ShopTiesViews -.-> f_ShopTies
  f_StoreRunViews -.-> f_LocalStores
  f_GameStore -.-> f_Relationships
  f_SealedSales -.-> f_LocalStores
  f_ShopTies -.-> f_LocalStores
  f_Relationships -.-> f_LocalStores
  f_SellSealedBox -.-> f_SealedSales
  f_StoreRunViews -.-> f_Consignment
  f_StoreRunViews -.-> f_Relationships
  f_Consignment -.-> f_LocalStores
  f_ShopTiesViews -.-> f_LocalStores
  f_Consignment -.-> f_Relationships
  f_ShopTies -.-> f_Relationships
  f_StoreRunViews -.-> f_SealedSales
  f_SealedSales -.-> f_Relationships
  f_SellSealedBox -.-> f_LocalStores
  f_StoreRunViews -.-> f_SellSealedBox
  f_StoreRunViews -.-> f_ShopTiesViews
  f_StoreRunViews -.-> f_ShopTies
  f_Consignment -.-> f_ShopTies
  f_GameStore -.-> f_Consignment
  f_GameStore -.-> f_ShopTies
```

**SHOP-01** Your standing at a shop goes from Stranger to Friend.
- Direct: `LocalStores`, `Relationships`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `ContactAsks`, `ContactFavors`, `ContactNetwork`, `ContactVisits`, `ContactWants`, `CostViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Hunting`, `Introductions`, `Job`, `KeepTags`, `LookInsideSheet`, `Market`, `Meets`, `Panels`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `RentalViews`, `Retail`, `RetailOnline`, `RipView`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `Social`, `StoreBuying`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SHOP-02** Shops have a display case of singles.
- Direct: `LocalStores`, `GameStore`, `StoreRunViews`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cars`, `Cases`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `ContactAsks`, `ContactFavors`, `CostViews`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GarageSales`, `Giveaway`, `GoodsDetailSheet`, `GoView`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `HubView`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LookInsideSheet`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `SaleProblems`, `Sales`, `SealedSales`, `Seasons`, `SellerLevels`, `SellSealedBox`, `Sentiment`, `SetPoll`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `Shorts`, `ShowGoodsDetail`, `ShowGoodsRows`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Vendors`, `Wholesale`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**SHOP-03** Shops show "buy-ins" that they got from local sellers.
- Direct: `LocalStores`, `GameStore`, `StoreRunViews`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cars`, `Cases`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `ContactAsks`, `ContactFavors`, `CostViews`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GarageSales`, `Giveaway`, `GoodsDetailSheet`, `GoView`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `HubView`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LookInsideSheet`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `SaleProblems`, `Sales`, `SealedSales`, `Seasons`, `SellerLevels`, `SellSealedBox`, `Sentiment`, `SetPoll`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `Shorts`, `ShowGoodsDetail`, `ShowGoodsRows`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Vendors`, `Wholesale`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**SHOP-04** A shop can set items aside for you.
- Direct: `Relationships`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `ContactAsks`, `ContactFavors`, `ContactNetwork`, `ContactVisits`, `ContactWants`, `CostViews`, `CreditCard`, `DetailViews`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Hunting`, `Introductions`, `Job`, `KeepTags`, `LocalStores`, `LookInsideSheet`, `Market`, `Meets`, `Panels`, `QuotedPrice`, `Quotes`, `RentalViews`, `Retail`, `RetailOnline`, `RipView`, `SealedSales`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `Social`, `StoreBuying`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SHOP-05** You sell singles to the buylist for cash.
- Direct: `GameStore`, `StoreRunViews`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cars`, `Cases`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `ContactAsks`, `ContactFavors`, `CostViews`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GarageSales`, `Giveaway`, `GoodsDetailSheet`, `GoView`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `HubView`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `LookInsideSheet`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `SaleProblems`, `Sales`, `SealedSales`, `Seasons`, `SellerLevels`, `SellSealedBox`, `Sentiment`, `SetPoll`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `Shorts`, `ShowGoodsDetail`, `ShowGoodsRows`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Vendors`, `Wholesale`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**SHOP-06** You sell bulk for store credit.
- Direct: `GameStore`, `StoreRunViews`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cars`, `Cases`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `ContactAsks`, `ContactFavors`, `CostViews`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GarageSales`, `Giveaway`, `GoodsDetailSheet`, `GoView`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `HubView`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `LookInsideSheet`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `SaleProblems`, `Sales`, `SealedSales`, `Seasons`, `SellerLevels`, `SellSealedBox`, `Sentiment`, `SetPoll`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `Shorts`, `ShowGoodsDetail`, `ShowGoodsRows`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Vendors`, `Wholesale`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**SHOP-07** You sell sealed product to local places. A shop can want specific items each week.
- Direct: `SealedSales`, `SellSealedBox`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `CostViews`, `Counterfeits`, `CreditCard`, `Debt`, `DetailViews`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Hunting`, `InventoryView`, `Job`, `LocalStores`, `LookInsideSheet`, `Market`, `Meets`, `Panels`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `Retail`, `RetailOnline`, `RipView`, `Sales`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `StoreBuying`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOP-08** You consign cards in a shop's display case.
- Direct: `Consignment`, `StoreRunViews`
- Uses: `AppNav`, `BoxContents`, `BusinessAccount`, `CardStore`, `CardViews`, `Collections`, `Condition`, `ConditionViews`, `CostViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `EventResume`, `Flippers`, `FlipperViews`, `GameCalendar`, `GoodsDetailSheet`, `GoView`, `Haggling`, `HubView`, `Hunting`, `Job`, `LocalStores`, `LookInsideSheet`, `Market`, `Meets`, `Panels`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `Retail`, `RetailOnline`, `RipView`, `Sales`, `SealedSales`, `Seasons`, `SellSealedBox`, `SetSections`, `ShopEncounters`, `ShopTies`, `ShopTiesViews`, `ShowGoodsDetail`, `ShowGoodsRows`, `StoreBuying`, `StoreTrips`, `Travel`, `Upgrades`, `Vendors`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOP-09** With your own store, you can swap, send referrals, co-host, and buy cases shop to shop.
- Direct: `ShopTies`, `ShopTiesViews`
- Uses: `BusinessAccount`, `CardStore`, `Cases`, `Counterfeits`, `DetailViews`, `LocalStores`, `QuotedPrice`, `Relationships`, `SetSections`, `StoreAttention`, `StoreBusiness`, `StoreEvents`, `StoreLoans`, `Travel`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Wholesale, distributor, and gray market

```mermaid
flowchart LR
  WHOLE0(["WHOLE-01, 08"])
  WHOLE1(["WHOLE-02, 04"])
  WHOLE2(["WHOLE-03"])
  WHOLE3(["WHOLE-05"])
  WHOLE4(["WHOLE-06"])
  WHOLE5(["WHOLE-07"])
  WHOLE6(["WHOLE-09"])
  WHOLE7(["WHOLE-10..11"])
  f_PlugViews["PlugViews"]
  f_WholesaleViews["WholesaleViews"]
  f_BusinessView["BusinessView"]
  f_DistributionLadder["DistributionLadder"]
  f_Distributor["Distributor"]
  f_Plug["Plug"]
  f_RetailOnline["RetailOnline"]
  f_Wholesale["Wholesale"]
  f_WholesaleAccount["WholesaleAccount"]
  WHOLE0 --> f_WholesaleViews
  WHOLE0 --> f_Wholesale
  WHOLE1 --> f_WholesaleViews
  WHOLE1 --> f_Distributor
  WHOLE2 --> f_WholesaleViews
  WHOLE2 --> f_Distributor
  WHOLE2 --> f_WholesaleAccount
  WHOLE3 --> f_Distributor
  WHOLE4 --> f_BusinessView
  WHOLE4 --> f_DistributionLadder
  WHOLE5 --> f_WholesaleViews
  WHOLE5 --> f_DistributionLadder
  WHOLE6 --> f_RetailOnline
  WHOLE6 --> f_Wholesale
  WHOLE7 --> f_PlugViews
  WHOLE7 --> f_Plug
  f_WholesaleViews -.-> f_Wholesale
  f_Distributor -.-> f_WholesaleAccount
  f_BusinessView -.-> f_DistributionLadder
  f_PlugViews -.-> f_Plug
  f_DistributionLadder -.-> f_WholesaleAccount
  f_WholesaleViews -.-> f_Distributor
  f_WholesaleViews -.-> f_WholesaleAccount
  f_Wholesale -.-> f_WholesaleAccount
  f_PlugViews -.-> f_Wholesale
  f_WholesaleAccount -.-> f_Distributor
  f_WholesaleAccount -.-> f_Wholesale
  f_Plug -.-> f_Wholesale
  f_BusinessView -.-> f_WholesaleAccount
  f_Wholesale -.-> f_Distributor
  f_WholesaleAccount -.-> f_DistributionLadder
  f_Distributor -.-> f_DistributionLadder
  f_Plug -.-> f_WholesaleAccount
  f_Wholesale -.-> f_DistributionLadder
  f_WholesaleViews -.-> f_Plug
  f_Distributor -.-> f_Plug
  f_Wholesale -.-> f_RetailOnline
  f_WholesaleViews -.-> f_PlugViews
  f_WholesaleViews -.-> f_BusinessView
  f_DistributionLadder -.-> f_Distributor
  f_Distributor -.-> f_Wholesale
```

**WHOLE-01** A distributor sells cases at wholesale prices.
- Direct: `Wholesale`, `WholesaleViews`
- Uses: `BusinessAccount`, `BusinessView`, `CardStore`, `Cases`, `Consignment`, `CostViews`, `CreditCard`, `DetailViews`, `DistributionLadder`, `Distributor`, `HubView`, `Introductions`, `InventoryView`, `LocalStores`, `LookInsideSheet`, `Market`, `Plug`, `PlugViews`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RetailOnline`, `SetSections`, `StoreTrips`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**WHOLE-02** You apply for a hobby distributor account.
- Direct: `Distributor`, `WholesaleViews`
- Uses: `BusinessAccount`, `BusinessView`, `Callouts`, `CardStore`, `Consignment`, `CostViews`, `DetailViews`, `DistributionLadder`, `HubView`, `Introductions`, `InventoryView`, `LocalStores`, `LookInsideSheet`, `Plug`, `PlugViews`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `SetSections`, `StoreEvents`, `StoreTrips`, `Taxes`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**WHOLE-03** Spending and events increase your allocation.
- Direct: `Distributor`, `WholesaleAccount`, `WholesaleViews`
- Uses: `BusinessAccount`, `BusinessView`, `Callouts`, `CardStore`, `Consignment`, `CostViews`, `DetailViews`, `DistributionLadder`, `HubView`, `Introductions`, `InventoryView`, `LocalStores`, `LookInsideSheet`, `Plug`, `PlugViews`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `SetSections`, `StoreEvents`, `StoreTrips`, `Taxes`, `Wholesale`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**WHOLE-04** You can push for more allocation.
- Direct: `Distributor`, `WholesaleViews`
- Uses: `BusinessAccount`, `BusinessView`, `Callouts`, `CardStore`, `Consignment`, `CostViews`, `DetailViews`, `DistributionLadder`, `HubView`, `Introductions`, `InventoryView`, `LocalStores`, `LookInsideSheet`, `Plug`, `PlugViews`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `SetSections`, `StoreEvents`, `StoreTrips`, `Taxes`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**WHOLE-05** The distributor checks for back-door sales of hot product.
- Direct: `Distributor`
- Uses: `Callouts`, `CardStore`, `DistributionLadder`, `Introductions`, `Plug`, `Relationships`, `StoreEvents`, `Taxes`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `GameStore`, `SetData`

**WHOLE-06** The distributor ladder has Store, Preferred, and Premier tiers.
- Direct: `DistributionLadder`, `BusinessView`
- Uses: `AppNav`, `BusinessAccount`, `CardStore`, `DetailViews`, `Distributor`, `HubView`, `InventoryView`, `QuotedPrice`, `StorageView`, `StoreBusiness`, `StoreEvents`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreMarketing`, `StoreOpening`, `StoreStaff`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Support`

**WHOLE-07** Net-30 terms let you pay later.
- Direct: `DistributionLadder`, `WholesaleViews`
- Uses: `BusinessAccount`, `BusinessView`, `Consignment`, `CostViews`, `DetailViews`, `Distributor`, `HubView`, `Introductions`, `InventoryView`, `LocalStores`, `LookInsideSheet`, `Plug`, `PlugViews`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `SetSections`, `StoreBusiness`, `StoreEvents`, `StoreTrips`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**WHOLE-08** Case splits divide a case between trusted people.
- Direct: `Wholesale`, `WholesaleViews`
- Uses: `BusinessAccount`, `BusinessView`, `CardStore`, `Cases`, `Consignment`, `CostViews`, `CreditCard`, `DetailViews`, `DistributionLadder`, `Distributor`, `HubView`, `Introductions`, `InventoryView`, `LocalStores`, `LookInsideSheet`, `Market`, `Plug`, `PlugViews`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RetailOnline`, `SetSections`, `StoreTrips`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**WHOLE-09** A wholesale order can ship short.
- Direct: `Wholesale`, `RetailOnline`
- Uses: `BusinessAccount`, `Callouts`, `CardStore`, `Cases`, `CreditCard`, `Debt`, `DistributionLadder`, `Distributor`, `Flippers`, `GameCalendar`, `Hunting`, `LocalStores`, `Market`, `PrintRuns`, `Relationships`, `Retail`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`

**WHOLE-10** "The plug" sells hot cases for full prepayment.
- Direct: `Plug`, `PlugViews`
- Uses: `BusinessAccount`, `Callouts`, `Cases`, `Counterfeits`, `CreditCard`, `DetailViews`, `HubView`, `InventoryView`, `Market`, `PrintRuns`, `Quotes`, `Relationships`, `Retail`, `RipShip`, `Social`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**WHOLE-11** The plug can vanish, and stock can be seized.
- Direct: `Plug`, `PlugViews`
- Uses: `BusinessAccount`, `Callouts`, `Cases`, `Counterfeits`, `CreditCard`, `DetailViews`, `HubView`, `InventoryView`, `Market`, `PrintRuns`, `Quotes`, `Relationships`, `Retail`, `RipShip`, `Social`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`


## Supplies and card protection

```mermaid
flowchart LR
  SUPPLY0(["SUPPLY-01..02"])
  SUPPLY1(["SUPPLY-03"])
  SUPPLY2(["SUPPLY-04"])
  SUPPLY3(["SUPPLY-05"])
  SUPPLY4(["SUPPLY-06"])
  SUPPLY5(["SUPPLY-07"])
  f_SuppliesViews["SuppliesViews"]
  f_DetailViews["DetailViews"]
  f_InventoryView["InventoryView"]
  f_GameStore["GameStore"]
  f_Shows["Shows"]
  f_Supplies["Supplies"]
  f_ProtectAnimation["ProtectAnimation"]
  SUPPLY0 --> f_SuppliesViews
  SUPPLY0 --> f_Supplies
  SUPPLY1 --> f_DetailViews
  SUPPLY1 --> f_InventoryView
  SUPPLY1 --> f_Supplies
  SUPPLY1 --> f_ProtectAnimation
  SUPPLY2 --> f_DetailViews
  SUPPLY2 --> f_Supplies
  SUPPLY3 --> f_ProtectAnimation
  SUPPLY4 --> f_Shows
  SUPPLY4 --> f_Supplies
  SUPPLY5 --> f_GameStore
  SUPPLY5 --> f_Supplies
  f_SuppliesViews -.-> f_Supplies
  f_Shows -.-> f_Supplies
  f_DetailViews -.-> f_Supplies
  f_InventoryView -.-> f_Supplies
  f_GameStore -.-> f_Supplies
  f_DetailViews -.-> f_InventoryView
  f_ProtectAnimation -.-> f_Supplies
  f_InventoryView -.-> f_ProtectAnimation
  f_SuppliesViews -.-> f_DetailViews
  f_DetailViews -.-> f_ProtectAnimation
  f_InventoryView -.-> f_DetailViews
```

**SUPPLY-01** You buy supplies: sleeves, top loaders, team bags, card savers, mailers, and boxes.
- Direct: `Supplies`, `SuppliesViews`
- Uses: `BusinessAccount`, `CardStore`, `CreditCard`, `DetailViews`, `HubView`, `Packing`, `Taxes`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SUPPLY-02** You also buy magnetic cases, slab sleeves, slab guards, price stickers, count boxes, and business cards.
- Direct: `Supplies`, `SuppliesViews`
- Uses: `BusinessAccount`, `CardStore`, `CreditCard`, `DetailViews`, `HubView`, `Packing`, `Taxes`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SUPPLY-03** You protect cards with a sleeve, top loader, or magnetic case.
- Direct: `Supplies`, `ProtectAnimation`, `DetailViews`, `InventoryView`
- Uses: `AppNav`, `AuctionHouse`, `AuctionsView`, `AuctionViews`, `BackRoomView`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `ChallengeRules`, `Charts`, `CollectionViews`, `ConditionViews`, `Consignment`, `Counterfeits`, `CreditCard`, `EpisodeGiveaway`, `ErrorPrints`, `Flippers`, `GameCalendar`, `Giveaway`, `GiveawayPile`, `GradeFinder`, `GradeFinderView`, `GradingBills`, `HitEffects`, `Hold`, `HubView`, `Influencers`, `KeepMenu`, `KeepTags`, `LookInsideSheet`, `Lots`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackEditions`, `Packing`, `PackTrust`, `PackView`, `Panels`, `Perks`, `Placement`, `PlayerPacks`, `PriceChangeViews`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `Resubmit`, `RetailOnline`, `RipCard`, `SellGradeSheets`, `SetPollViews`, `SetSections`, `Shorts`, `Showcase`, `SlabViews`, `Social`, `SocialViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfControls`, `StoreShelfViews`, `Taxes`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SUPPLY-04** You protect slabs with a slab sleeve or slab guard.
- Direct: `Supplies`, `DetailViews`
- Uses: `AppNav`, `AuctionHouse`, `AuctionsView`, `AuctionViews`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `Charts`, `CollectionViews`, `ConditionViews`, `Consignment`, `Counterfeits`, `CreditCard`, `EpisodeGiveaway`, `ErrorPrints`, `Flippers`, `GameCalendar`, `Giveaway`, `GiveawayPile`, `GradeFinder`, `GradingBills`, `HubView`, `Influencers`, `InventoryView`, `KeepMenu`, `LookInsideSheet`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackEditions`, `Packing`, `Panels`, `Perks`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `RetailOnline`, `SellGradeSheets`, `Showcase`, `SlabViews`, `Social`, `SocialViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfControls`, `StoreShelfViews`, `Taxes`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SUPPLY-05** A protect animation shows the card going into the holder.
- Direct: `ProtectAnimation`
- Uses: `CardViews`, `HitEffects`, `RipCard`, `StoreShelfViews`, `Supplies`. Hubs: `GameStore`, `Inventory`, `Support`

**SUPPLY-06** Cards without protection can wear.
- Direct: `Supplies`, `Shows`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `CreditCard`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `Shorts`, `Showcase`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`

**SUPPLY-07** Sales and grading use shipping and grading supplies.
- Direct: `Supplies`, `GameStore`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Inventory`, `SetData`, `Shows`, `Support`


## Unbox and rip

```mermaid
flowchart LR
  RIP0(["RIP-01"])
  RIP1(["RIP-02..03"])
  RIP2(["RIP-04"])
  RIP3(["RIP-05"])
  RIP4(["RIP-06"])
  RIP5(["RIP-07"])
  RIP6(["RIP-08"])
  RIP7(["RIP-09"])
  RIP8(["RIP-10"])
  RIP9(["RIP-11"])
  RIP10(["RIP-12"])
  RIP11(["RIP-13"])
  RIP12(["RIP-14"])
  RIP13(["RIP-15"])
  RIP14(["RIP-16"])
  RIP15(["RIP-17"])
  RIP16(["RIP-18"])
  RIP17(["RIP-19"])
  RIP18(["RIP-20..21"])
  RIP19(["RIP-22"])
  RIP20(["RIP-23"])
  f_SettingsView["SettingsView"]
  f_ConditionViews["ConditionViews"]
  f_CostViews["CostViews"]
  f_Counterfeits["Counterfeits"]
  f_GameStore["GameStore"]
  f_Inventory["Inventory"]
  f_MasterSets["MasterSets"]
  f_PackBuilder["PackBuilder"]
  f_RipCard["RipCard"]
  f_RipModel["RipModel"]
  f_RipSettings["RipSettings"]
  f_SetData["SetData"]
  f_Social["Social"]
  f_CardFinish["CardFinish"]
  f_Effects_metal["Effects.metal"]
  f_HitEffects["HitEffects"]
  f_HitFlourishes["HitFlourishes"]
  f_HitFlourishesMore["HitFlourishesMore"]
  f_PackView["PackView"]
  f_Panels["Panels"]
  f_ProtectAnimation["ProtectAnimation"]
  f_RarityMark["RarityMark"]
  f_ResealedBanner["ResealedBanner"]
  f_RipView_Reveal["RipView+Reveal"]
  f_RipView_Special["RipView+Special"]
  f_RipView_Tear["RipView+Tear"]
  f_RipView["RipView"]
  f_TableLayout["TableLayout"]
  f_UnboxView["UnboxView"]
  f_rip_set_py["rip_set.py"]
  f_odds_py["odds.py"]
  f_validate_py["validate.py"]
  RIP0 --> f_GameStore
  RIP0 --> f_Inventory
  RIP0 --> f_UnboxView
  RIP1 --> f_UnboxView
  RIP2 --> f_GameStore
  RIP2 --> f_SetData
  RIP2 --> f_UnboxView
  RIP3 --> f_PackView
  RIP3 --> f_RipView_Tear
  RIP3 --> f_RipView
  RIP3 --> f_TableLayout
  RIP4 --> f_Effects_metal
  RIP4 --> f_HitEffects
  RIP4 --> f_PackView
  RIP4 --> f_RipView_Tear
  RIP5 --> f_PackView
  RIP6 --> f_PackBuilder
  RIP6 --> f_SetData
  RIP6 --> f_rip_set_py
  RIP6 --> f_odds_py
  RIP6 --> f_validate_py
  RIP7 --> f_PackBuilder
  RIP7 --> f_HitEffects
  RIP7 --> f_RipView_Special
  RIP7 --> f_RipView
  RIP8 --> f_RipModel
  RIP8 --> f_RipSettings
  RIP8 --> f_RipView
  RIP9 --> f_SettingsView
  RIP9 --> f_RipModel
  RIP9 --> f_RipSettings
  RIP10 --> f_RipModel
  RIP10 --> f_RipView
  RIP11 --> f_RipModel
  RIP11 --> f_RipView_Reveal
  RIP11 --> f_RipView
  RIP12 --> f_ConditionViews
  RIP12 --> f_CostViews
  RIP12 --> f_Panels
  RIP13 --> f_HitEffects
  RIP13 --> f_RipView_Reveal
  RIP13 --> f_RipView
  RIP14 --> f_HitEffects
  RIP14 --> f_HitFlourishes
  RIP14 --> f_HitFlourishesMore
  RIP14 --> f_RipView_Reveal
  RIP15 --> f_RipCard
  RIP15 --> f_CardFinish
  RIP15 --> f_HitFlourishes
  RIP15 --> f_RarityMark
  RIP16 --> f_HitFlourishes
  RIP16 --> f_RipView
  RIP17 --> f_MasterSets
  RIP17 --> f_HitFlourishes
  RIP17 --> f_RipView
  RIP18 --> f_Panels
  RIP19 --> f_Social
  RIP19 --> f_Panels
  RIP19 --> f_ProtectAnimation
  RIP20 --> f_Counterfeits
  RIP20 --> f_RipModel
  RIP20 --> f_ResealedBanner
  RIP20 --> f_RipView
  f_RipView -.-> f_RipModel
  f_Panels -.-> f_RipModel
  f_RipView_Reveal -.-> f_RipView
  f_RipView_Reveal -.-> f_RipModel
  f_RipView -.-> f_HitEffects
  f_RipView_Tear -.-> f_RipView
  f_RipView -.-> f_RipView_Reveal
  f_SettingsView -.-> f_RipSettings
  f_GameStore -.-> f_Counterfeits
  f_RipModel -.-> f_RipCard
  f_HitFlourishesMore -.-> f_HitFlourishes
  f_Panels -.-> f_RipCard
  f_RipView_Reveal -.-> f_TableLayout
  f_RipView_Tear -.-> f_RipModel
  f_RipView -.-> f_TableLayout
  f_GameStore -.-> f_Social
  f_RipView_Reveal -.-> f_RipCard
  f_RipView -.-> f_RipCard
  f_HitEffects -.-> f_RipCard
  f_HitFlourishes -.-> f_RipCard
  f_HitEffects -.-> f_HitFlourishes
  f_RipView_Reveal -.-> f_RarityMark
  f_RipView_Tear -.-> f_HitEffects
  f_RipView -.-> f_RipSettings
  f_RipView -.-> f_HitFlourishes
  f_RipView -.-> f_RarityMark
  f_RipModel -.-> f_MasterSets
  f_RipModel -.-> f_Social
  f_RipSettings -.-> f_RipCard
  f_HitFlourishes -.-> f_CardFinish
  f_RarityMark -.-> f_CardFinish
  f_RipView_Reveal -.-> f_HitFlourishes
  f_RipView_Special -.-> f_RipView
  f_RipView_Tear -.-> f_PackView
  f_RipView_Tear -.-> f_TableLayout
  f_RipView -.-> f_PackView
  f_RipCard -.-> f_CardFinish
  f_RipModel -.-> f_RipSettings
  f_RipModel -.-> f_HitFlourishes
  f_CardFinish -.-> f_RipCard
```

The diagram omits 47 weaker dependencies.

**RIP-01** You open sealed products: booster packs, blisters, tins, collections, Elite Trainer Boxes, bundles, and booster boxes.
- Direct: `GameStore`, `UnboxView`, `Inventory`
- Uses: `add_extra_promos.py`, `add_full_art.py`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cars`, `Cases`, `cases.py`, `catalog.py`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CopyErrors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `Effects.metal`, `EpisodeGiveaway`, `ErrorPrints`, `EventResume`, `fill_graded.py`, `finish_catalog.py`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `HitEffects`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `PackView`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `set_index.py`, `SetPoll`, `ShopTies`, `Shorts`, `SlabViews`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `SetData`, `Shows`, `Support`

**RIP-02** You peel a blister with your finger.
- Direct: `UnboxView`
- Uses: `CardViews`, `DetailViews`, `Effects.metal`, `ErrorPrints`, `HitEffects`, `PackView`, `Panels`, `QuotedPrice`, `Quotes`, `RipCard`. Hubs: `Components`, `Inventory`, `SetData`, `Support`

**RIP-03** You open a box or tin lid, then pick packs.
- Direct: `UnboxView`
- Uses: `CardViews`, `DetailViews`, `Effects.metal`, `ErrorPrints`, `HitEffects`, `PackView`, `Panels`, `QuotedPrice`, `Quotes`, `RipCard`. Hubs: `Components`, `Inventory`, `SetData`, `Support`

**RIP-04** Products give promo cards. You can tilt and inspect them.
- Direct: `UnboxView`, `SetData`, `GameStore`
- Uses: `add_errors.py`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cars`, `Cases`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `Effects.metal`, `EpisodeGiveaway`, `ErrorPrints`, `EventResume`, `fill_graded.py`, `Flippers`, `GameCalendar`, `GarageSales`, `gem_rates.py`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `HitEffects`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `PackView`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `rip_set.py`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `Shows`, `Support`

**RIP-05** You can tap, tear, or swipe to rip a pack.
- Direct: `RipView`, `RipView+Tear`, `PackView`, `TableLayout`
- Uses: `AppNav`, `CardFinish`, `CardViews`, `Effects.metal`, `HitEffects`, `HitFlourishes`, `Panels`, `ProtectAnimation`, `QuotedPrice`, `RarityMark`, `ResealedBanner`, `RipCard`, `RipModel`, `RipSettings`, `RipShip`, `RipView+Live`, `RipView+Reveal`, `RipView+Special`, `SettingsView`, `UnboxView`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**RIP-06** The pack tears under your finger, with light and foil flecks.
- Direct: `PackView`, `RipView+Tear`, `HitEffects`, `Effects.metal`
- Uses: `CardViews`, `HitFlourishes`, `QuotedPrice`, `RipCard`, `RipModel`, `RipView`, `RipView+Live`, `RipView+Special`, `Shorts`, `TableLayout`. Hubs: `SetData`, `Support`

**RIP-07** Packs use real wrapper photos.
- Direct: `PackView`
- Uses: `Effects.metal`. Hubs: `Support`

**RIP-08** Packs use the slot map of each set.
- Direct: `PackBuilder`, `SetData`, `rip_set.py`, `odds.py`, `validate.py`
- Uses: `add_errors.py`, `check_photos.py`, `CopyErrors`, `destamp.py`, `download.py`, `ErrorPrints`, `fill_graded.py`, `gem_rates.py`, `join.py`, `PriceCycle`, `pull_sealed.py`, `RipCard`. Hubs: `Balance`, `Inventory`

**RIP-09** Demigod packs and god packs have a celebration.
- Direct: `PackBuilder`, `HitEffects`, `RipView`, `RipView+Special`
- Uses: `AppNav`, `CardFinish`, `CardViews`, `CopyErrors`, `ErrorPrints`, `HitFlourishes`, `PackView`, `Panels`, `ProtectAnimation`, `QuotedPrice`, `RarityMark`, `ResealedBanner`, `RipCard`, `RipModel`, `RipSettings`, `RipShip`, `RipView+Live`, `RipView+Reveal`, `RipView+Tear`, `SettingsView`, `Shorts`, `TableLayout`, `UnboxView`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**RIP-10** Three rip modes are Normal, Fast, and Sift.
- Direct: `RipSettings`, `RipModel`, `RipView`
- Uses: `AppNav`, `BusinessAccount`, `CardFinish`, `CardViews`, `Counterfeits`, `HitEffects`, `HitFlourishes`, `MasterSets`, `PackBuilder`, `PackView`, `Panels`, `Pokedex`, `PokemonBinders`, `ProtectAnimation`, `QuotedPrice`, `RarityMark`, `ResealedBanner`, `RipCard`, `RipShip`, `RipView+Live`, `RipView+Reveal`, `RipView+Special`, `RipView+Tear`, `SettingsView`, `Shorts`, `Social`, `TableLayout`, `UnboxView`, `Upgrades`, `WheelChallenge`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**RIP-11** A stop rule stops on a dollar amount or on selected rarities.
- Direct: `RipSettings`, `RipModel`, `SettingsView`
- Uses: `AppNav`, `BusinessAccount`, `BusinessName`, `Counterfeits`, `GameCalendar`, `HitFlourishes`, `MasterSets`, `PackBuilder`, `Pokedex`, `PokemonBinders`, `RipCard`, `RipShip`, `Shorts`, `Social`, `Supplies`, `Upgrades`, `Vending`, `WheelChallenge`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**RIP-12** You can flip the stack of cards.
- Direct: `RipView`, `RipModel`
- Uses: `AppNav`, `CardFinish`, `CardViews`, `Counterfeits`, `HitEffects`, `HitFlourishes`, `MasterSets`, `PackBuilder`, `PackView`, `Panels`, `Pokedex`, `PokemonBinders`, `ProtectAnimation`, `QuotedPrice`, `RarityMark`, `ResealedBanner`, `RipCard`, `RipSettings`, `RipShip`, `RipView+Live`, `RipView+Reveal`, `RipView+Special`, `RipView+Tear`, `SettingsView`, `Shorts`, `Social`, `TableLayout`, `UnboxView`, `Upgrades`, `WheelChallenge`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**RIP-13** A card trick moves back cards to the front.
- Direct: `RipView`, `RipView+Reveal`, `RipModel`
- Uses: `AppNav`, `CardFinish`, `CardViews`, `Counterfeits`, `HitEffects`, `HitFlourishes`, `MasterSets`, `PackBuilder`, `PackView`, `Panels`, `Pokedex`, `PokemonBinders`, `ProtectAnimation`, `QuotedPrice`, `RarityMark`, `ResealedBanner`, `RipCard`, `RipSettings`, `RipShip`, `RipView+Live`, `RipView+Special`, `RipView+Tear`, `SettingsView`, `Shorts`, `Social`, `TableLayout`, `UnboxView`, `Upgrades`, `WheelChallenge`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**RIP-14** A card panel shows the price, condition, cut, and graded prices.
- Direct: `Panels`, `CostViews`, `ConditionViews`
- Uses: `Charts`, `Condition`, `DetailViews`, `EpisodeGiveaway`, `ErrorPrints`, `GradeFinder`, `HitEffects`, `Hold`, `InventoryView`, `MasterFillViews`, `PriceChangeViews`, `ProtectAnimation`, `QuotedPrice`, `Quotes`, `RipCard`, `RipModel`, `Sales`, `ShortsViews`, `SlabViews`, `Social`, `Supplies`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**RIP-15** You can inspect a hit up close. It moves with your finger and the phone.
- Direct: `HitEffects`, `RipView`, `RipView+Reveal`
- Uses: `AppNav`, `CardFinish`, `CardViews`, `HitFlourishes`, `MasterSets`, `PackView`, `Panels`, `ProtectAnimation`, `QuotedPrice`, `RarityMark`, `ResealedBanner`, `RipCard`, `RipModel`, `RipSettings`, `RipShip`, `RipView+Live`, `RipView+Special`, `RipView+Tear`, `SettingsView`, `Shorts`, `TableLayout`, `UnboxView`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**RIP-16** Hits have glows, sparkles, banners, shockwaves, and suspense effects.
- Direct: `HitEffects`, `HitFlourishes`, `HitFlourishesMore`, `RipView+Reveal`
- Uses: `CardFinish`, `CardViews`, `MasterSets`, `QuotedPrice`, `RarityMark`, `RipCard`, `RipModel`, `RipView`, `Shorts`, `TableLayout`. Hubs: `Inventory`, `SetData`, `Support`

**RIP-17** Each rarity has its own mark and card effect.
- Direct: `RarityMark`, `RipCard`, `CardFinish`, `HitFlourishes`
- Uses: `CardViews`, `Condition`, `CopyErrors`, `Effects.metal`, `HitEffects`, `HitFlourishesMore`, `MasterSets`, `QuotedPrice`, `Shorts`. Hubs: `Inventory`, `SetData`, `Support`

**RIP-18** The top chase card of a set has a full-screen celebration.
- Direct: `HitFlourishes`, `RipView`
- Uses: `AppNav`, `CardFinish`, `CardViews`, `HitEffects`, `HitFlourishesMore`, `MasterSets`, `PackView`, `Panels`, `ProtectAnimation`, `QuotedPrice`, `RarityMark`, `ResealedBanner`, `RipCard`, `RipModel`, `RipSettings`, `RipShip`, `RipView+Live`, `RipView+Reveal`, `RipView+Special`, `RipView+Tear`, `SettingsView`, `Shorts`, `TableLayout`, `UnboxView`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**RIP-19** A stamp marks a hit that a master set needs.
- Direct: `HitFlourishes`, `RipView`, `MasterSets`
- Uses: `AppNav`, `CardFinish`, `CardViews`, `ErrorPrints`, `HitEffects`, `HitFlourishesMore`, `InventoryView`, `PackView`, `Panels`, `PokemonBinders`, `PriceCycle`, `ProtectAnimation`, `QuotedPrice`, `RarityMark`, `Relationships`, `ResealedBanner`, `RipCard`, `RipModel`, `RipSettings`, `RipShip`, `RipView+Live`, `RipView+Reveal`, `RipView+Special`, `RipView+Tear`, `SettingsView`, `Shorts`, `Social`, `TableLayout`, `ThemeBinders`, `UnboxView`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**RIP-20** A best pull ribbon and a profit stamp show on the summary.
- Direct: `Panels`
- Uses: `ConditionViews`, `EpisodeGiveaway`, `ErrorPrints`, `HitEffects`, `InventoryView`, `MasterFillViews`, `ProtectAnimation`, `QuotedPrice`, `Quotes`, `RipCard`, `RipModel`, `ShortsViews`, `Social`, `Supplies`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**RIP-21** The rip summary shows value, profit, and hits.
- Direct: `Panels`
- Uses: `ConditionViews`, `EpisodeGiveaway`, `ErrorPrints`, `HitEffects`, `InventoryView`, `MasterFillViews`, `ProtectAnimation`, `QuotedPrice`, `Quotes`, `RipCard`, `RipModel`, `ShortsViews`, `Social`, `Supplies`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**RIP-22** You can protect hits and post a pull from the summary.
- Direct: `Panels`, `ProtectAnimation`, `Social`
- Uses: `Callouts`, `CardViews`, `ConditionViews`, `EpisodeGiveaway`, `ErrorPrints`, `Giveaway`, `HitEffects`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `MasterFillViews`, `PriceCycle`, `QuotedPrice`, `Quotes`, `RipCard`, `RipModel`, `Shorts`, `ShortsViews`, `Sponsors`, `StoreAttention`, `StoreShelfViews`, `Supplies`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**RIP-23** A resealed product stops the rip with a warning.
- Direct: `ResealedBanner`, `RipView`, `RipModel`, `Counterfeits`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `CardFinish`, `CardViews`, `Cases`, `HitEffects`, `HitFlourishes`, `LocalStores`, `Market`, `MasterSets`, `PackBuilder`, `PackView`, `Panels`, `Perks`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `ProtectAnimation`, `QuotedPrice`, `RarityMark`, `Relationships`, `RipCard`, `RipSettings`, `RipShip`, `RipView+Live`, `RipView+Reveal`, `RipView+Special`, `RipView+Tear`, `SettingsView`, `Shorts`, `Social`, `TableLayout`, `UnboxView`, `Upgrades`, `WheelChallenge`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`


## Sets, products, and cards

```mermaid
flowchart LR
  SETS0(["SETS-01"])
  SETS1(["SETS-02"])
  SETS2(["SETS-03"])
  SETS3(["SETS-04"])
  SETS4(["SETS-05"])
  SETS5(["SETS-06"])
  SETS6(["SETS-07"])
  SETS7(["SETS-08"])
  SETS8(["SETS-09"])
  f_LookInsideSheet["LookInsideSheet"]
  f_BoxContents["BoxContents"]
  f_CopyErrors["CopyErrors"]
  f_ErrorPrints["ErrorPrints"]
  f_Inventory["Inventory"]
  f_PackBuilder["PackBuilder"]
  f_PriceCycle["PriceCycle"]
  f_PrintRuns["PrintRuns"]
  f_RipCard["RipCard"]
  f_SetData["SetData"]
  f_CardFinish["CardFinish"]
  f_CardViews["CardViews"]
  f_Effects_metal["Effects.metal"]
  f_Support["Support"]
  f_cardlist_py["cardlist.py"]
  f_download_py["download.py"]
  f_from_tcgcsv_py["from_tcgcsv.py"]
  f_prizepack_py["prizepack.py"]
  f_add_errors_py["add_errors.py"]
  f_add_extra_promos_py["add_extra_promos.py"]
  f_add_full_art_py["add_full_art.py"]
  f_catalog_py["catalog.py"]
  f_finish_catalog_py["finish_catalog.py"]
  f_rip_set_py["rip_set.py"]
  f_set_index_py["set_index.py"]
  f_check_photos_py["check_photos.py"]
  f_destamp_py["destamp.py"]
  f_join_py["join.py"]
  f_pull_py["pull.py"]
  f_pull_sealed_py["pull_sealed.py"]
  f_sealed_catalog_py["sealed_catalog.py"]
  f_sealed_contents_py["sealed_contents.py"]
  SETS0 --> f_Inventory
  SETS0 --> f_SetData
  SETS0 --> f_cardlist_py
  SETS0 --> f_download_py
  SETS0 --> f_from_tcgcsv_py
  SETS0 --> f_prizepack_py
  SETS0 --> f_add_extra_promos_py
  SETS0 --> f_add_full_art_py
  SETS0 --> f_catalog_py
  SETS0 --> f_finish_catalog_py
  SETS0 --> f_rip_set_py
  SETS0 --> f_set_index_py
  SETS0 --> f_join_py
  SETS0 --> f_pull_py
  SETS0 --> f_pull_sealed_py
  SETS0 --> f_sealed_catalog_py
  SETS1 --> f_SetData
  SETS1 --> f_CardViews
  SETS1 --> f_Support
  SETS1 --> f_check_photos_py
  SETS1 --> f_destamp_py
  SETS2 --> f_RipCard
  SETS2 --> f_CardFinish
  SETS2 --> f_Effects_metal
  SETS3 --> f_CardFinish
  SETS3 --> f_Effects_metal
  SETS3 --> f_Support
  SETS4 --> f_Inventory
  SETS4 --> f_SetData
  SETS4 --> f_rip_set_py
  SETS4 --> f_join_py
  SETS5 --> f_CopyErrors
  SETS5 --> f_Inventory
  SETS5 --> f_PackBuilder
  SETS6 --> f_CopyErrors
  SETS6 --> f_ErrorPrints
  SETS6 --> f_add_errors_py
  SETS7 --> f_LookInsideSheet
  SETS7 --> f_BoxContents
  SETS7 --> f_sealed_contents_py
  SETS8 --> f_PriceCycle
  SETS8 --> f_PrintRuns
  f_PriceCycle -.-> f_PrintRuns
  f_PrintRuns -.-> f_PriceCycle
  f_CardViews -.-> f_RipCard
  f_PackBuilder -.-> f_CopyErrors
  f_SetData -.-> f_PriceCycle
  f_LookInsideSheet -.-> f_BoxContents
  f_RipCard -.-> f_CopyErrors
  f_RipCard -.-> f_CardFinish
  f_CardFinish -.-> f_RipCard
  f_Inventory -.-> f_PriceCycle
  f_PackBuilder -.-> f_ErrorPrints
  f_PackBuilder -.-> f_RipCard
  f_SetData -.-> f_RipCard
  f_CardViews -.-> f_CardFinish
  f_add_full_art_py -.-> f_catalog_py
  f_catalog_py -.-> f_rip_set_py
  f_Inventory -.-> f_CopyErrors
  f_Inventory -.-> f_ErrorPrints
  f_Inventory -.-> f_add_extra_promos_py
  f_Inventory -.-> f_add_full_art_py
  f_Inventory -.-> f_catalog_py
  f_Inventory -.-> f_finish_catalog_py
  f_Inventory -.-> f_set_index_py
  f_SetData -.-> f_ErrorPrints
  f_SetData -.-> f_add_errors_py
  f_SetData -.-> f_rip_set_py
  f_CardFinish -.-> f_Effects_metal
  f_Support -.-> f_destamp_py
  f_cardlist_py -.-> f_download_py
  f_cardlist_py -.-> f_from_tcgcsv_py
  f_from_tcgcsv_py -.-> f_download_py
  f_add_errors_py -.-> f_rip_set_py
  f_add_extra_promos_py -.-> f_catalog_py
  f_catalog_py -.-> f_download_py
  f_catalog_py -.-> f_pull_sealed_py
  f_catalog_py -.-> f_sealed_contents_py
  f_finish_catalog_py -.-> f_download_py
  f_finish_catalog_py -.-> f_catalog_py
  f_rip_set_py -.-> f_download_py
  f_rip_set_py -.-> f_check_photos_py
```

The diagram omits 15 weaker dependencies.

**SETS-01** The game has 142 card sets and about 1,900 sealed products.
- Direct: `Inventory`, `SetData`, `rip_set.py`, `catalog.py`, `set_index.py`, `cardlist.py`, `download.py`, `from_tcgcsv.py`, `prizepack.py`, `sealed_catalog.py`, `pull.py`, `pull_sealed.py`, `join.py`, `add_extra_promos.py`, `add_full_art.py`, `finish_catalog.py`
- Uses: `add_errors.py`, `AuctionHouse`, `BusinessAccount`, `Cases`, `cases.py`, `check_photos.py`, `Condition`, `CopyErrors`, `Counterfeits`, `destamp.py`, `ErrorPrints`, `fill_graded.py`, `gem_rates.py`, `LocalStores`, `MasterSets`, `odds.py`, `PackEditions`, `PokemonBinders`, `pricecharting_sales.py`, `pricecharting_sealed.py`, `PriceCycle`, `RentedSpace`, `RipCard`, `sealed_contents.py`, `SlabViews`, `Supplies`, `validate.py`. Hubs: `Balance`, `Support`

**SETS-02** Card images are real and load from the internet. The app keeps them.
- Direct: `CardViews`, `Support`, `SetData`, `destamp.py`, `check_photos.py`
- Uses: `add_errors.py`, `CardFinish`, `ErrorPrints`, `fill_graded.py`, `gem_rates.py`, `PriceCycle`, `rip_set.py`, `RipCard`. Hubs: `Inventory`

**SETS-03** Cards have foil finishes: reverse, Poke Ball, Master Ball, holo, gold, and full art.
- Direct: `CardFinish`, `Effects.metal`, `RipCard`
- Uses: `Condition`, `CopyErrors`. Hubs: `Inventory`, `SetData`, `Support`

**SETS-04** Foil effects move when you tilt the phone.
- Direct: `CardFinish`, `Support`, `Effects.metal`
- Uses: `destamp.py`, `RipCard`. Hubs: `Inventory`, `SetData`

**SETS-05** WOTC sets show 1st Edition and Unlimited prints.
- Direct: `Inventory`, `SetData`, `rip_set.py`, `join.py`
- Uses: `add_errors.py`, `add_extra_promos.py`, `add_full_art.py`, `AuctionHouse`, `BusinessAccount`, `Cases`, `cases.py`, `catalog.py`, `check_photos.py`, `Condition`, `CopyErrors`, `Counterfeits`, `destamp.py`, `download.py`, `ErrorPrints`, `fill_graded.py`, `finish_catalog.py`, `gem_rates.py`, `LocalStores`, `MasterSets`, `odds.py`, `PackEditions`, `PokemonBinders`, `PriceCycle`, `pull.py`, `pull_sealed.py`, `RentedSpace`, `RipCard`, `set_index.py`, `SlabViews`, `Supplies`, `validate.py`. Hubs: `Balance`, `Support`

**SETS-06** Cards can have factory errors: crimp, ink, and miscut.
- Direct: `CopyErrors`, `PackBuilder`, `Inventory`
- Uses: `add_extra_promos.py`, `add_full_art.py`, `AuctionHouse`, `BusinessAccount`, `Cases`, `cases.py`, `catalog.py`, `Condition`, `Counterfeits`, `ErrorPrints`, `fill_graded.py`, `finish_catalog.py`, `LocalStores`, `MasterSets`, `PackEditions`, `PokemonBinders`, `PriceCycle`, `RentedSpace`, `RipCard`, `set_index.py`, `SlabViews`, `Supplies`. Hubs: `Balance`, `SetData`, `Support`

**SETS-07** Error prints have different values.
- Direct: `ErrorPrints`, `CopyErrors`, `add_errors.py`
- Uses: `rip_set.py`, `Upgrades`, `Vendors`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`

**SETS-08** "Look inside" lets you tilt a box to see front packs.
- Direct: `LookInsideSheet`, `BoxContents`, `sealed_contents.py`
- Uses: `InventoryView`, `sealed_catalog.py`, `UnboxView`. Hubs: `Inventory`, `SetData`, `Support`

**SETS-09** Products can be in print or out of print. Reprints are announced.
- Direct: `PrintRuns`, `PriceCycle`
- Uses: `Flippers`, `GameCalendar`, `Quotes`, `Retail`, `Seasons`, `Social`, `Upgrades`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`


## Cases

```mermaid
flowchart LR
  CASE0(["CASE-01"])
  CASE1(["CASE-02"])
  CASE2(["CASE-03"])
  CASE3(["CASE-04"])
  CASE4(["CASE-05"])
  f_CaseOpenSheet["CaseOpenSheet"]
  f_DetailViews["DetailViews"]
  f_InventoryView["InventoryView"]
  f_StoreShelfViews["StoreShelfViews"]
  f_CaseSplit["CaseSplit"]
  f_Cases["Cases"]
  f_GameStore["GameStore"]
  f_Quotes["Quotes"]
  f_cases_py["cases.py"]
  CASE0 --> f_CaseOpenSheet
  CASE0 --> f_Cases
  CASE0 --> f_cases_py
  CASE1 --> f_CaseOpenSheet
  CASE1 --> f_StoreShelfViews
  CASE1 --> f_CaseSplit
  CASE2 --> f_CaseOpenSheet
  CASE2 --> f_DetailViews
  CASE2 --> f_Cases
  CASE3 --> f_DetailViews
  CASE3 --> f_Cases
  CASE3 --> f_Quotes
  CASE4 --> f_InventoryView
  CASE4 --> f_CaseSplit
  CASE4 --> f_Cases
  CASE4 --> f_GameStore
  f_DetailViews -.-> f_InventoryView
  f_DetailViews -.-> f_Quotes
  f_InventoryView -.-> f_Cases
  f_DetailViews -.-> f_Cases
  f_InventoryView -.-> f_Quotes
  f_GameStore -.-> f_Cases
  f_CaseOpenSheet -.-> f_Cases
  f_InventoryView -.-> f_StoreShelfViews
  f_GameStore -.-> f_Quotes
  f_DetailViews -.-> f_CaseOpenSheet
  f_Cases -.-> f_Quotes
  f_CaseOpenSheet -.-> f_InventoryView
  f_CaseOpenSheet -.-> f_Quotes
  f_DetailViews -.-> f_StoreShelfViews
  f_InventoryView -.-> f_CaseOpenSheet
  f_StoreShelfViews -.-> f_CaseSplit
  f_StoreShelfViews -.-> f_Cases
  f_CaseSplit -.-> f_Cases
  f_Quotes -.-> f_Cases
  f_InventoryView -.-> f_DetailViews
  f_StoreShelfViews -.-> f_InventoryView
  f_Cases -.-> f_CaseSplit
```

**CASE-01** You buy and open sealed cases.
- Direct: `Cases`, `CaseOpenSheet`, `cases.py`
- Uses: `AppNav`, `CardStore`, `CaseSplit`, `catalog.py`, `Counterfeits`, `Distributor`, `download.py`, `HubView`, `InventoryView`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `sealed_contents.py`, `Shorts`, `Upgrades`, `Wholesale`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**CASE-02** You split a case between the shelf, pack display, and back room.
- Direct: `CaseSplit`, `StoreShelfViews`, `CaseOpenSheet`
- Uses: `AppNav`, `CardStore`, `Cases`, `Counterfeits`, `HubView`, `InventoryView`, `MoveItems`, `PriceCycle`, `QuotedPrice`, `Quotes`, `StoreConsignment`, `StorePricing`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**CASE-03** You check the tape and label of a case for a reseal.
- Direct: `Cases`, `CaseOpenSheet`, `DetailViews`
- Uses: `AppNav`, `AuctionHouse`, `AuctionsView`, `AuctionViews`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseSplit`, `Charts`, `CollectionViews`, `ConditionViews`, `Consignment`, `Counterfeits`, `CreditCard`, `Distributor`, `EpisodeGiveaway`, `ErrorPrints`, `Flippers`, `GameCalendar`, `Giveaway`, `GiveawayPile`, `GradeFinder`, `GradingBills`, `HubView`, `Influencers`, `InventoryView`, `KeepMenu`, `LookInsideSheet`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackEditions`, `Panels`, `Perks`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `RetailOnline`, `SellGradeSheets`, `Shorts`, `Showcase`, `SlabViews`, `Social`, `SocialViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfControls`, `StoreShelfViews`, `Supplies`, `Upgrades`, `Wholesale`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**CASE-04** A case has a price premium.
- Direct: `Cases`, `Quotes`, `DetailViews`
- Uses: `AppNav`, `AuctionHouse`, `AuctionsView`, `AuctionViews`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseOpenSheet`, `CaseSplit`, `Charts`, `Collections`, `CollectionViews`, `Condition`, `ConditionViews`, `Consignment`, `CopyErrors`, `Counterfeits`, `CreditCard`, `Distributor`, `EpisodeGiveaway`, `ErrorPrints`, `Flippers`, `GameCalendar`, `Giveaway`, `GiveawayPile`, `GradeFinder`, `GradingBills`, `HubView`, `Influencers`, `InventoryView`, `KeepMenu`, `LookInsideSheet`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackEditions`, `Panels`, `Perks`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Relationships`, `RentalViews`, `RentedSpace`, `RetailOnline`, `SellerLevels`, `SellGradeSheets`, `Shorts`, `Showcase`, `SlabViews`, `Social`, `SocialViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfControls`, `StoreShelfViews`, `Supplies`, `Upgrades`, `Vendors`, `Wholesale`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**CASE-05** You can break a box into packs or a case into units.
- Direct: `CaseSplit`, `Cases`, `GameStore`, `InventoryView`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `BackRoomView`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cars`, `CaseOpenSheet`, `ChallengeRules`, `Collections`, `CollectionViews`, `Condition`, `ConditionViews`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradeFinderView`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `KeepMenu`, `KeepTags`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `MoveViews`, `OfferLotViews`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `PackTrust`, `PackView`, `Panels`, `Payments`, `Placement`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceChangeViews`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `SellGradeSheets`, `Sentiment`, `SetPoll`, `SetPollViews`, `SetSections`, `ShopTies`, `Shorts`, `SlabViews`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShelfViews`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`


## Condition and grading

```mermaid
flowchart LR
  GRADE0(["GRADE-01"])
  GRADE1(["GRADE-02"])
  GRADE2(["GRADE-03"])
  GRADE3(["GRADE-04"])
  GRADE4(["GRADE-05..06"])
  GRADE5(["GRADE-07"])
  GRADE6(["GRADE-08"])
  GRADE7(["GRADE-09"])
  GRADE8(["GRADE-10"])
  GRADE9(["GRADE-11"])
  GRADE10(["GRADE-12"])
  GRADE11(["GRADE-13"])
  GRADE12(["GRADE-14"])
  f_GoalsMarketViews["GoalsMarketViews"]
  f_GradeRevealStage["GradeRevealStage"]
  f_HubView["HubView"]
  f_ConditionViews["ConditionViews"]
  f_GradeFinderView["GradeFinderView"]
  f_InventoryView["InventoryView"]
  f_SellGradeSheets["SellGradeSheets"]
  f_SlabViews["SlabViews"]
  f_Balance["Balance"]
  f_Condition["Condition"]
  f_CopyErrors["CopyErrors"]
  f_GameStore["GameStore"]
  f_GradeFinder["GradeFinder"]
  f_GradingBills["GradingBills"]
  f_Inventory["Inventory"]
  f_PsaBox["PsaBox"]
  f_Resubmit["Resubmit"]
  f_Shows["Shows"]
  f_Upgrades["Upgrades"]
  f_ShowFloorStage["ShowFloorStage"]
  f_ShowGoodsDetail["ShowGoodsDetail"]
  f_gem_rates_py["gem_rates.py"]
  f_gemrate_pop_py["gemrate_pop.py"]
  GRADE0 --> f_Condition
  GRADE0 --> f_Inventory
  GRADE1 --> f_ConditionViews
  GRADE1 --> f_Condition
  GRADE2 --> f_ConditionViews
  GRADE2 --> f_GameStore
  GRADE2 --> f_Upgrades
  GRADE3 --> f_CopyErrors
  GRADE3 --> f_Inventory
  GRADE4 --> f_SellGradeSheets
  GRADE4 --> f_Balance
  GRADE4 --> f_GameStore
  GRADE5 --> f_GradingBills
  GRADE6 --> f_InventoryView
  GRADE6 --> f_SellGradeSheets
  GRADE6 --> f_PsaBox
  GRADE7 --> f_Shows
  GRADE7 --> f_ShowFloorStage
  GRADE7 --> f_ShowGoodsDetail
  GRADE8 --> f_InventoryView
  GRADE8 --> f_SellGradeSheets
  GRADE8 --> f_Resubmit
  GRADE9 --> f_SlabViews
  GRADE9 --> f_Inventory
  GRADE10 --> f_GoalsMarketViews
  GRADE10 --> f_GradeRevealStage
  GRADE10 --> f_HubView
  GRADE11 --> f_GradeFinderView
  GRADE11 --> f_GradeFinder
  GRADE11 --> f_gem_rates_py
  GRADE12 --> f_ConditionViews
  GRADE12 --> f_GradeFinder
  GRADE12 --> f_gem_rates_py
  GRADE12 --> f_gemrate_pop_py
  f_GradeFinderView -.-> f_GradeFinder
  f_Shows -.-> f_Upgrades
  f_GameStore -.-> f_Upgrades
  f_ConditionViews -.-> f_GradeFinder
  f_InventoryView -.-> f_PsaBox
  f_SellGradeSheets -.-> f_GradeFinder
  f_GradeFinderView -.-> f_Upgrades
  f_GameStore -.-> f_GradingBills
  f_GradeFinder -.-> f_Upgrades
  f_PsaBox -.-> f_GradingBills
  f_Resubmit -.-> f_GradingBills
  f_SellGradeSheets -.-> f_Upgrades
  f_GoalsMarketViews -.-> f_SlabViews
  f_GradeRevealStage -.-> f_SlabViews
  f_HubView -.-> f_GoalsMarketViews
  f_GradeFinderView -.-> f_ConditionViews
  f_InventoryView -.-> f_GradingBills
  f_SellGradeSheets -.-> f_GradingBills
  f_GameStore -.-> f_Condition
  f_ShowGoodsDetail -.-> f_Upgrades
  f_HubView -.-> f_InventoryView
  f_HubView -.-> f_Upgrades
  f_GradeFinderView -.-> f_InventoryView
  f_InventoryView -.-> f_SellGradeSheets
  f_SellGradeSheets -.-> f_ConditionViews
  f_SellGradeSheets -.-> f_InventoryView
  f_SellGradeSheets -.-> f_Condition
  f_SellGradeSheets -.-> f_Resubmit
  f_GameStore -.-> f_Resubmit
  f_GradeFinder -.-> f_PsaBox
  f_Inventory -.-> f_SlabViews
  f_Resubmit -.-> f_Upgrades
  f_Shows -.-> f_Condition
  f_GoalsMarketViews -.-> f_GradeRevealStage
  f_ConditionViews -.-> f_Condition
  f_GradeFinderView -.-> f_PsaBox
  f_InventoryView -.-> f_ConditionViews
  f_InventoryView -.-> f_GradeFinderView
  f_InventoryView -.-> f_SlabViews
  f_InventoryView -.-> f_Resubmit
```

The diagram omits 14 weaker dependencies.

**GRADE-01** Each raw card has hidden corners, edges, surface, and centering.
- Direct: `Inventory`, `Condition`
- Uses: `add_extra_promos.py`, `add_full_art.py`, `AuctionHouse`, `BusinessAccount`, `Cases`, `cases.py`, `catalog.py`, `CopyErrors`, `Counterfeits`, `ErrorPrints`, `fill_graded.py`, `finish_catalog.py`, `LocalStores`, `MasterSets`, `PackEditions`, `PokemonBinders`, `PriceCycle`, `Quotes`, `RentedSpace`, `set_index.py`, `SlabViews`, `Supplies`. Hubs: `Balance`, `GameStore`, `SetData`, `Support`

**GRADE-02** You see wear from Near Mint to Damaged.
- Direct: `Condition`, `ConditionViews`
- Uses: `CopyErrors`, `GradeFinder`, `Quotes`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`

**GRADE-03** Tools read centering and subgrades.
- Direct: `Upgrades`, `ConditionViews`, `GameStore`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `ShopTies`, `Shorts`, `Showcase`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Inventory`, `SetData`, `Shows`, `Support`

**GRADE-04** Sealed product has a hidden print batch that changes quality.
- Direct: `Inventory`, `CopyErrors`
- Uses: `add_extra_promos.py`, `add_full_art.py`, `AuctionHouse`, `BusinessAccount`, `Cases`, `cases.py`, `catalog.py`, `Condition`, `Counterfeits`, `ErrorPrints`, `fill_graded.py`, `finish_catalog.py`, `LocalStores`, `MasterSets`, `PackEditions`, `PokemonBinders`, `PriceCycle`, `RentedSpace`, `set_index.py`, `SlabViews`, `Supplies`. Hubs: `Balance`, `SetData`, `Support`

**GRADE-05** You send cards to PSA, CGC, or BGS.
- Direct: `GameStore`, `Balance`, `SellGradeSheets`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `ContactAsks`, `ContactFavors`, `CopyErrors`, `CostViews`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `OfferLotViews`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `SellerLevelViews`, `Sentiment`, `SetPoll`, `SetSections`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**GRADE-06** Each company has service levels, fees, times, and value limits.
- Direct: `Balance`, `GameStore`, `SellGradeSheets`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `ContactAsks`, `ContactFavors`, `CopyErrors`, `CostViews`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `OfferLotViews`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `SellerLevelViews`, `Sentiment`, `SetPoll`, `SetSections`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**GRADE-07** PSA can add an upcharge. PSA bills you when grades come back.
- Direct: `GradingBills`
- Uses: `BusinessAccount`, `Upgrades`. Hubs: `Balance`, `GameStore`, `Inventory`

**GRADE-08** A grading box collects cards for the next order.
- Direct: `PsaBox`, `InventoryView`, `SellGradeSheets`
- Uses: `AppNav`, `BackRoomView`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `ChallengeRules`, `CollectionViews`, `Condition`, `ConditionViews`, `CopyErrors`, `CostViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `EpisodeGiveaway`, `GradeFinder`, `GradeFinderView`, `GradingBills`, `Hold`, `KeepMenu`, `KeepTags`, `Lots`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `Offers`, `PackTrust`, `PackView`, `Panels`, `Placement`, `PlayerPacks`, `PriceChangeViews`, `ProtectAnimation`, `QuotedPrice`, `Quotes`, `Resubmit`, `Sales`, `SellerLevels`, `SellerLevelViews`, `SetPollViews`, `SetSections`, `Shorts`, `SlabViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfViews`, `Supplies`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**GRADE-09** You can grade on site at a show booth.
- Direct: `Shows`, `ShowFloorStage`, `ShowGoodsDetail`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cases`, `Collabs`, `Collections`, `Condition`, `ConditionViews`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CostViews`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Distributor`, `ErrorPrints`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `InfluencerAmbientViews`, `Influencers`, `InventoryView`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `NewItemsViews`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `SetSections`, `Shorts`, `Showcase`, `ShowGoodsRows`, `ShowTableStage`, `ShowVendorStage`, `Social`, `Stashes`, `StashPanel`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**GRADE-10** You can resubmit, crack, or cross a slab.
- Direct: `Resubmit`, `SellGradeSheets`, `InventoryView`
- Uses: `AppNav`, `BackRoomView`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `ChallengeRules`, `CollectionViews`, `Condition`, `ConditionViews`, `CopyErrors`, `CostViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `EpisodeGiveaway`, `GradeFinder`, `GradeFinderView`, `GradingBills`, `Hold`, `KeepMenu`, `KeepTags`, `Lots`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `Offers`, `PackTrust`, `PackView`, `Panels`, `Placement`, `PlayerPacks`, `PriceChangeViews`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Sales`, `SellerLevels`, `SellerLevelViews`, `SetPollViews`, `SetSections`, `Shorts`, `SlabViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfViews`, `Supplies`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**GRADE-11** Slabs have company labels. BGS slabs show subgrades and Black Label.
- Direct: `SlabViews`, `Inventory`
- Uses: `add_extra_promos.py`, `add_full_art.py`, `AuctionHouse`, `BusinessAccount`, `CardViews`, `Cases`, `cases.py`, `catalog.py`, `Condition`, `CopyErrors`, `Counterfeits`, `ErrorPrints`, `fill_graded.py`, `finish_catalog.py`, `LocalStores`, `MasterSets`, `PackEditions`, `PokemonBinders`, `PriceCycle`, `RentedSpace`, `set_index.py`, `Supplies`. Hubs: `Balance`, `SetData`, `Support`

**GRADE-12** A grade reveal hides the label until you tap, with shake and haptics.
- Direct: `GradeRevealStage`, `GoalsMarketViews`, `HubView`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Charts`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `FlipperViews`, `GameCalendar`, `GarageSales`, `GoView`, `HitEffects`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InventoryView`, `Job`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `MarketCalls`, `Meets`, `Meetups`, `Milestones`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `Packing`, `Panels`, `Plug`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipCard`, `RipShip`, `RipView`, `SaleReceiptView`, `Seasons`, `SeriesSchedule`, `Shorts`, `ShowDayView`, `SlabViews`, `Social`, `Storage`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vending`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**GRADE-13** A grading finder lists raw cards that could get a PSA 10.
- Direct: `GradeFinder`, `GradeFinderView`, `gem_rates.py`
- Uses: `AppNav`, `CardStore`, `ConditionViews`, `DetailViews`, `gemrate_pop.py`, `InventoryView`, `MoveItems`, `PsaBox`, `QuotedPrice`, `Quotes`, `rip_set.py`, `SetSections`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**GRADE-14** A grade estimate shows the chance of each grade.
- Direct: `GradeFinder`, `ConditionViews`, `gem_rates.py`, `gemrate_pop.py`
- Uses: `CardStore`, `Condition`, `MoveItems`, `PsaBox`, `Quotes`, `rip_set.py`, `set_index.py`, `Upgrades`. Hubs: `Balance`, `GameStore`, `Inventory`, `Support`


## Market and prices

```mermaid
flowchart LR
  MARKET0(["MARKET-01"])
  MARKET1(["MARKET-02"])
  MARKET2(["MARKET-03"])
  MARKET3(["MARKET-04"])
  MARKET4(["MARKET-05"])
  MARKET5(["MARKET-06"])
  MARKET6(["MARKET-07"])
  MARKET7(["MARKET-08"])
  MARKET8(["MARKET-09"])
  MARKET9(["MARKET-10"])
  f_FlipperViews["FlipperViews"]
  f_GoalsMarketViews["GoalsMarketViews"]
  f_CostViews["CostViews"]
  f_DetailViews["DetailViews"]
  f_Demand["Demand"]
  f_GameStore["GameStore"]
  f_PriceCycle["PriceCycle"]
  f_PrintRuns["PrintRuns"]
  f_Quotes["Quotes"]
  f_Upgrades["Upgrades"]
  f_ShowGoodsDetail["ShowGoodsDetail"]
  f_Charts["Charts"]
  f_QuotedPrice["QuotedPrice"]
  f_catalog_py["catalog.py"]
  f_fill_graded_py["fill_graded.py"]
  f_pricecharting_sales_py["pricecharting_sales.py"]
  f_pricecharting_sealed_py["pricecharting_sealed.py"]
  f_pull_py["pull.py"]
  f_pull_sealed_py["pull_sealed.py"]
  MARKET0 --> f_GameStore
  MARKET0 --> f_PriceCycle
  MARKET0 --> f_catalog_py
  MARKET0 --> f_fill_graded_py
  MARKET0 --> f_pricecharting_sales_py
  MARKET0 --> f_pricecharting_sealed_py
  MARKET0 --> f_pull_py
  MARKET0 --> f_pull_sealed_py
  MARKET1 --> f_PriceCycle
  MARKET2 --> f_PriceCycle
  MARKET2 --> f_PrintRuns
  MARKET3 --> f_GoalsMarketViews
  MARKET3 --> f_PriceCycle
  MARKET4 --> f_CostViews
  MARKET4 --> f_DetailViews
  MARKET4 --> f_Charts
  MARKET5 --> f_Quotes
  MARKET5 --> f_QuotedPrice
  MARKET6 --> f_DetailViews
  MARKET6 --> f_Quotes
  MARKET6 --> f_QuotedPrice
  MARKET7 --> f_Demand
  MARKET7 --> f_GameStore
  MARKET8 --> f_FlipperViews
  MARKET8 --> f_DetailViews
  MARKET8 --> f_PrintRuns
  MARKET8 --> f_Upgrades
  MARKET9 --> f_CostViews
  MARKET9 --> f_DetailViews
  MARKET9 --> f_Upgrades
  MARKET9 --> f_ShowGoodsDetail
  f_QuotedPrice -.-> f_Quotes
  f_GameStore -.-> f_Upgrades
  f_DetailViews -.-> f_Upgrades
  f_DetailViews -.-> f_Quotes
  f_GoalsMarketViews -.-> f_PriceCycle
  f_PriceCycle -.-> f_PrintRuns
  f_PrintRuns -.-> f_PriceCycle
  f_DetailViews -.-> f_QuotedPrice
  f_GameStore -.-> f_Demand
  f_GameStore -.-> f_PriceCycle
  f_Quotes -.-> f_PriceCycle
  f_GoalsMarketViews -.-> f_PrintRuns
  f_GameStore -.-> f_Quotes
  f_Quotes -.-> f_Upgrades
  f_Upgrades -.-> f_Quotes
  f_GoalsMarketViews -.-> f_QuotedPrice
  f_CostViews -.-> f_Upgrades
  f_CostViews -.-> f_QuotedPrice
  f_DetailViews -.-> f_PrintRuns
  f_PriceCycle -.-> f_Upgrades
  f_ShowGoodsDetail -.-> f_Upgrades
  f_ShowGoodsDetail -.-> f_QuotedPrice
  f_Charts -.-> f_PriceCycle
  f_CostViews -.-> f_DetailViews
  f_GameStore -.-> f_PrintRuns
  f_ShowGoodsDetail -.-> f_Quotes
  f_FlipperViews -.-> f_DetailViews
  f_FlipperViews -.-> f_PrintRuns
  f_FlipperViews -.-> f_Upgrades
  f_GoalsMarketViews -.-> f_FlipperViews
  f_GoalsMarketViews -.-> f_DetailViews
  f_CostViews -.-> f_Quotes
  f_CostViews -.-> f_Charts
  f_DetailViews -.-> f_Charts
  f_GameStore -.-> f_QuotedPrice
  f_PriceCycle -.-> f_Quotes
  f_Quotes -.-> f_PrintRuns
  f_Quotes -.-> f_QuotedPrice
  f_ShowGoodsDetail -.-> f_CostViews
  f_Charts -.-> f_GoalsMarketViews
```

The diagram omits 8 weaker dependencies.

**MARKET-01** Card and sealed prices move each day.
- Direct: `PriceCycle`, `GameStore`, `catalog.py`, `fill_graded.py`, `pricecharting_sales.py`, `pricecharting_sealed.py`, `pull.py`, `pull_sealed.py`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `download.py`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `rip_set.py`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `sealed_contents.py`, `Seasons`, `SellerLevels`, `Sentiment`, `set_index.py`, `SetPoll`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Inventory`, `SetData`, `Shows`, `Support`

**MARKET-02** The market has booms and corrections.
- Direct: `PriceCycle`
- Uses: `Flippers`, `GameCalendar`, `PrintRuns`, `Quotes`, `Retail`, `Seasons`, `Social`, `Upgrades`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`

**MARKET-03** Market news changes prices, for example hype and reprints.
- Direct: `PriceCycle`, `PrintRuns`
- Uses: `Flippers`, `GameCalendar`, `Quotes`, `Retail`, `Seasons`, `Social`, `Upgrades`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`

**MARKET-04** The Market screen shows the market and your biggest movers.
- Direct: `GoalsMarketViews`, `PriceCycle`
- Uses: `AppNav`, `DetailViews`, `Flippers`, `FlipperViews`, `GameCalendar`, `GradeRevealStage`, `Milestones`, `Panels`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Retail`, `Seasons`, `SlabViews`, `Social`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**MARKET-05** Price charts show the last 30 days.
- Direct: `Charts`, `CostViews`, `DetailViews`
- Uses: `AppNav`, `AuctionHouse`, `AuctionsView`, `AuctionViews`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `CollectionViews`, `ConditionViews`, `Consignment`, `Counterfeits`, `CreditCard`, `EpisodeGiveaway`, `ErrorPrints`, `Flippers`, `GameCalendar`, `Giveaway`, `GiveawayPile`, `GoalsMarketViews`, `GradeFinder`, `GradingBills`, `Hold`, `HubView`, `Influencers`, `InventoryView`, `KeepMenu`, `LookInsideSheet`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackEditions`, `Panels`, `Perks`, `PriceChangeViews`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `RetailOnline`, `Sales`, `SellGradeSheets`, `Showcase`, `SlabViews`, `Social`, `SocialViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfControls`, `StoreShelfViews`, `Supplies`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**MARKET-06** Seen prices are quotes with a spread. They are not exact.
- Direct: `Quotes`, `QuotedPrice`
- Uses: `AuctionBuying`, `Cases`, `Collections`, `Condition`, `CopyErrors`, `Counterfeits`, `ErrorPrints`, `LiveStream`, `Market`, `PersonalCollection`, `PriceCycle`, `PrintRuns`, `RipCard`, `SellerLevels`, `ShopEncounters`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**MARKET-07** You can "Look up comps" to see a better price.
- Direct: `Quotes`, `QuotedPrice`, `DetailViews`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `AuctionsView`, `AuctionViews`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `Charts`, `Collections`, `CollectionViews`, `Condition`, `ConditionViews`, `Consignment`, `CopyErrors`, `Counterfeits`, `CreditCard`, `EpisodeGiveaway`, `ErrorPrints`, `Flippers`, `GameCalendar`, `Giveaway`, `GiveawayPile`, `GradeFinder`, `GradingBills`, `HubView`, `Influencers`, `InventoryView`, `KeepMenu`, `LiveStream`, `LookInsideSheet`, `Market`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackEditions`, `Panels`, `Perks`, `PersonalCollection`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `Relationships`, `RentalViews`, `RentedSpace`, `RetailOnline`, `RipCard`, `SellerLevels`, `SellGradeSheets`, `ShopEncounters`, `Showcase`, `SlabViews`, `Social`, `SocialViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfControls`, `StoreShelfViews`, `Supplies`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**MARKET-08** Your own sales change demand.
- Direct: `Demand`, `GameStore`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Inventory`, `SetData`, `Shows`, `Support`

**MARKET-09** A reprint radar warns about your sealed product.
- Direct: `PrintRuns`, `Upgrades`, `FlipperViews`, `DetailViews`
- Uses: `AppNav`, `AuctionHouse`, `AuctionsView`, `AuctionViews`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `CardViews`, `Cars`, `CaseOpenSheet`, `Cases`, `Charts`, `Collections`, `CollectionViews`, `ConditionViews`, `Consignment`, `Counterfeits`, `CreditCard`, `EpisodeGiveaway`, `ErrorPrints`, `Flippers`, `GameCalendar`, `Giveaway`, `GiveawayPile`, `GradeFinder`, `GradingBills`, `HubView`, `Hunting`, `Influencers`, `InventoryView`, `KeepMenu`, `LateGame`, `LocalStores`, `LookInsideSheet`, `Losses`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackEditions`, `Packing`, `Panels`, `Payments`, `Perks`, `PriceCycle`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `Retail`, `RetailOnline`, `RipShip`, `Rivals`, `SellerLevels`, `SellGradeSheets`, `Shorts`, `Showcase`, `SlabViews`, `Social`, `SocialViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfControls`, `StoreShelfViews`, `StoreUpgrades`, `Supplies`, `Vehicles`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**MARKET-10** A readout shows the expected value of sealed product.
- Direct: `Upgrades`, `CostViews`, `DetailViews`, `ShowGoodsDetail`
- Uses: `AppNav`, `AuctionHouse`, `AuctionsView`, `AuctionViews`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `CardViews`, `Cars`, `CaseOpenSheet`, `Cases`, `Charts`, `Collections`, `CollectionViews`, `ConditionViews`, `Consignment`, `Counterfeits`, `CreditCard`, `EpisodeGiveaway`, `ErrorPrints`, `Flippers`, `GameCalendar`, `Giveaway`, `GiveawayPile`, `GradeFinder`, `GradingBills`, `Hold`, `HubView`, `Influencers`, `InventoryView`, `KeepMenu`, `LateGame`, `LookInsideSheet`, `Losses`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackEditions`, `Packing`, `Panels`, `Payments`, `Perks`, `PriceChangeViews`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `RetailOnline`, `RipShip`, `Sales`, `SellerLevels`, `SellGradeSheets`, `Shorts`, `Showcase`, `ShowGoodsRows`, `SlabViews`, `Social`, `SocialViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfControls`, `StoreShelfViews`, `StoreUpgrades`, `Supplies`, `Vehicles`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Fakes and authenticity

```mermaid
flowchart LR
  FAKE0(["FAKE-01..02"])
  FAKE1(["FAKE-03"])
  FAKE2(["FAKE-04"])
  FAKE3(["FAKE-05"])
  f_DetailViews["DetailViews"]
  f_Cases["Cases"]
  f_Counterfeits["Counterfeits"]
  f_GameStore["GameStore"]
  f_RipModel["RipModel"]
  f_ResealedBanner["ResealedBanner"]
  FAKE0 --> f_Counterfeits
  FAKE1 --> f_DetailViews
  FAKE1 --> f_Counterfeits
  FAKE1 --> f_GameStore
  FAKE2 --> f_Counterfeits
  FAKE2 --> f_GameStore
  FAKE3 --> f_Cases
  FAKE3 --> f_Counterfeits
  FAKE3 --> f_RipModel
  FAKE3 --> f_ResealedBanner
  f_GameStore -.-> f_Counterfeits
  f_DetailViews -.-> f_Counterfeits
  f_DetailViews -.-> f_Cases
  f_Cases -.-> f_Counterfeits
  f_GameStore -.-> f_Cases
  f_Counterfeits -.-> f_Cases
  f_RipModel -.-> f_Counterfeits
```

**FAKE-01** Some items are fake: bootleg, convincing, or professional.
- Direct: `Counterfeits`
- Uses: `BusinessAccount`, `Callouts`, `Cases`, `LocalStores`, `Market`, `Perks`, `PriceCycle`, `Relationships`, `Social`, `Upgrades`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`

**FAKE-02** Risk depends on the source.
- Direct: `Counterfeits`
- Uses: `BusinessAccount`, `Callouts`, `Cases`, `LocalStores`, `Market`, `Perks`, `PriceCycle`, `Relationships`, `Social`, `Upgrades`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`

**FAKE-03** You check by eye, with a tool, or with paid authentication.
- Direct: `Counterfeits`, `DetailViews`, `GameStore`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `AuctionsView`, `AuctionViews`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cars`, `CaseOpenSheet`, `Cases`, `Charts`, `Collections`, `CollectionViews`, `Condition`, `ConditionViews`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `ErrorPrints`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GiveawayPile`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `HubView`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `KeepMenu`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `LookInsideSheet`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `MoveViews`, `OfferLotViews`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `Perks`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `SellGradeSheets`, `Sentiment`, `SetPoll`, `ShopTies`, `Shorts`, `Showcase`, `SlabViews`, `Social`, `SocialViews`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShelfControls`, `StoreShelfViews`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**FAKE-04** A buyer can find a fake after a sale. This hurts you.
- Direct: `Counterfeits`, `GameStore`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Inventory`, `SetData`, `Shows`, `Support`

**FAKE-05** Product can be resealed.
- Direct: `Counterfeits`, `Cases`, `RipModel`, `ResealedBanner`
- Uses: `BusinessAccount`, `Callouts`, `CardStore`, `CaseSplit`, `Distributor`, `HitFlourishes`, `LocalStores`, `Market`, `MasterSets`, `PackBuilder`, `Perks`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `Quotes`, `Relationships`, `RipCard`, `RipSettings`, `RipShip`, `Shorts`, `Social`, `Upgrades`, `WheelChallenge`, `Wholesale`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`


## Inventory and storage

```mermaid
flowchart LR
  INV0(["INV-01"])
  INV1(["INV-02..03"])
  INV2(["INV-04"])
  INV3(["INV-05"])
  INV4(["INV-06"])
  INV5(["INV-07"])
  INV6(["INV-08"])
  INV7(["INV-09"])
  INV8(["INV-10..11"])
  INV9(["INV-12"])
  f_StorageView["StorageView"]
  f_CostViews["CostViews"]
  f_DetailViews["DetailViews"]
  f_InventoryView["InventoryView"]
  f_KeepMenu["KeepMenu"]
  f_MoveViews["MoveViews"]
  f_PriceChangeViews["PriceChangeViews"]
  f_SlabViews["SlabViews"]
  f_Hold["Hold"]
  f_KeepTags["KeepTags"]
  f_MoveItems["MoveItems"]
  f_Packing["Packing"]
  f_Placement["Placement"]
  f_PsaBox["PsaBox"]
  f_Shows["Shows"]
  f_Storage["Storage"]
  f_NewItemsViews["NewItemsViews"]
  f_SetSections["SetSections"]
  INV0 --> f_InventoryView
  INV0 --> f_Placement
  INV1 --> f_InventoryView
  INV2 --> f_InventoryView
  INV2 --> f_SetSections
  INV3 --> f_DetailViews
  INV3 --> f_InventoryView
  INV3 --> f_SlabViews
  INV4 --> f_CostViews
  INV4 --> f_DetailViews
  INV4 --> f_PriceChangeViews
  INV4 --> f_Hold
  INV5 --> f_MoveViews
  INV5 --> f_MoveItems
  INV6 --> f_KeepMenu
  INV6 --> f_KeepTags
  INV6 --> f_PsaBox
  INV7 --> f_Packing
  INV7 --> f_Storage
  INV8 --> f_StorageView
  INV8 --> f_Storage
  INV9 --> f_Shows
  INV9 --> f_NewItemsViews
  f_Shows -.-> f_Packing
  f_StorageView -.-> f_Storage
  f_InventoryView -.-> f_Placement
  f_MoveItems -.-> f_Storage
  f_DetailViews -.-> f_InventoryView
  f_InventoryView -.-> f_PsaBox
  f_MoveViews -.-> f_MoveItems
  f_InventoryView -.-> f_Storage
  f_KeepMenu -.-> f_KeepTags
  f_MoveViews -.-> f_Placement
  f_MoveItems -.-> f_Placement
  f_Shows -.-> f_KeepTags
  f_CostViews -.-> f_Hold
  f_InventoryView -.-> f_MoveItems
  f_CostViews -.-> f_PriceChangeViews
  f_DetailViews -.-> f_MoveViews
  f_InventoryView -.-> f_PriceChangeViews
  f_MoveViews -.-> f_PriceChangeViews
  f_PriceChangeViews -.-> f_Hold
  f_StorageView -.-> f_InventoryView
  f_CostViews -.-> f_DetailViews
  f_DetailViews -.-> f_SlabViews
  f_DetailViews -.-> f_PsaBox
  f_InventoryView -.-> f_MoveViews
  f_InventoryView -.-> f_Hold
  f_InventoryView -.-> f_KeepTags
  f_KeepTags -.-> f_MoveItems
  f_Shows -.-> f_Storage
  f_Storage -.-> f_Packing
  f_StorageView -.-> f_DetailViews
  f_StorageView -.-> f_Hold
  f_StorageView -.-> f_MoveItems
  f_StorageView -.-> f_SetSections
  f_CostViews -.-> f_InventoryView
  f_CostViews -.-> f_SlabViews
  f_DetailViews -.-> f_KeepMenu
  f_DetailViews -.-> f_MoveItems
  f_DetailViews -.-> f_Storage
  f_InventoryView -.-> f_DetailViews
  f_InventoryView -.-> f_KeepMenu
```

The diagram omits 10 weaker dependencies.

**INV-01** Inventory shows items by place: Home, Store, Unit, and Away.
- Direct: `Placement`, `InventoryView`
- Uses: `AppNav`, `AuctionHouse`, `BackRoomView`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `ChallengeRules`, `CollectionViews`, `ConditionViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `EpisodeGiveaway`, `GradeFinderView`, `GradingBills`, `Hold`, `KeepMenu`, `KeepTags`, `Lots`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackTrust`, `PackView`, `Panels`, `PlayerPacks`, `PriceChangeViews`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Resubmit`, `SellGradeSheets`, `SetPollViews`, `SetSections`, `Shorts`, `SlabViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfViews`, `Supplies`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**INV-02** Filters show item type, owner, tags, and status.
- Direct: `InventoryView`
- Uses: `AppNav`, `BackRoomView`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `ChallengeRules`, `CollectionViews`, `ConditionViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `EpisodeGiveaway`, `GradeFinderView`, `GradingBills`, `Hold`, `KeepMenu`, `KeepTags`, `Lots`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackTrust`, `PackView`, `Panels`, `Placement`, `PlayerPacks`, `PriceChangeViews`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Resubmit`, `SellGradeSheets`, `SetPollViews`, `SetSections`, `Shorts`, `SlabViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfViews`, `Supplies`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**INV-03** You search, sort, and select many items.
- Direct: `InventoryView`
- Uses: `AppNav`, `BackRoomView`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `ChallengeRules`, `CollectionViews`, `ConditionViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `EpisodeGiveaway`, `GradeFinderView`, `GradingBills`, `Hold`, `KeepMenu`, `KeepTags`, `Lots`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackTrust`, `PackView`, `Panels`, `Placement`, `PlayerPacks`, `PriceChangeViews`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Resubmit`, `SellGradeSheets`, `SetPollViews`, `SetSections`, `Shorts`, `SlabViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfViews`, `Supplies`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**INV-04** Sets fold, and "Collapse all" folds all groups.
- Direct: `SetSections`, `InventoryView`
- Uses: `AppNav`, `BackRoomView`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `ChallengeRules`, `CollectionViews`, `ConditionViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `EpisodeGiveaway`, `GradeFinderView`, `GradingBills`, `Hold`, `KeepMenu`, `KeepTags`, `LocalStores`, `Lots`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackTrust`, `PackView`, `Panels`, `Placement`, `PlayerPacks`, `PriceChangeViews`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Resubmit`, `SellGradeSheets`, `SetPollViews`, `Shorts`, `SlabViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfViews`, `Supplies`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**INV-05** Items have detail screens for cards, slabs, sealed product, and bulk.
- Direct: `DetailViews`, `SlabViews`, `InventoryView`
- Uses: `AppNav`, `AuctionHouse`, `AuctionsView`, `AuctionViews`, `BackRoomView`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `ChallengeRules`, `Charts`, `CollectionViews`, `ConditionViews`, `Consignment`, `Counterfeits`, `CreditCard`, `EpisodeGiveaway`, `ErrorPrints`, `Flippers`, `GameCalendar`, `Giveaway`, `GiveawayPile`, `GradeFinder`, `GradeFinderView`, `GradingBills`, `Hold`, `HubView`, `Influencers`, `KeepMenu`, `KeepTags`, `LookInsideSheet`, `Lots`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackEditions`, `PackTrust`, `PackView`, `Panels`, `Perks`, `Placement`, `PlayerPacks`, `PriceChangeViews`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `Resubmit`, `RetailOnline`, `SellGradeSheets`, `SetPollViews`, `SetSections`, `Shorts`, `Showcase`, `Social`, `SocialViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfControls`, `StoreShelfViews`, `Supplies`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**INV-06** You see what you paid and your price change for each item.
- Direct: `CostViews`, `Hold`, `PriceChangeViews`, `DetailViews`
- Uses: `AppNav`, `AuctionHouse`, `AuctionsView`, `AuctionViews`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `Charts`, `CollectionViews`, `ConditionViews`, `Consignment`, `Counterfeits`, `CreditCard`, `EpisodeGiveaway`, `ErrorPrints`, `Flippers`, `GameCalendar`, `Giveaway`, `GiveawayPile`, `GradeFinder`, `GradingBills`, `HubView`, `Influencers`, `InventoryView`, `KeepMenu`, `LookInsideSheet`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackEditions`, `Panels`, `Perks`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `RetailOnline`, `Sales`, `SellGradeSheets`, `Showcase`, `SlabViews`, `Social`, `SocialViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfControls`, `StoreShelfViews`, `Supplies`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**INV-07** A Move sheet moves items and keeps a trail.
- Direct: `MoveItems`, `MoveViews`
- Uses: `CardStore`, `Cases`, `CaseSplit`, `CounterEvents`, `DetailViews`, `Hold`, `Placement`, `PriceChangeViews`, `Storage`, `StoreBackRoom`, `StoreConsignment`, `StoreShelfViews`, `StoreTrips`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**INV-08** A Keep tag saves an item for grading or for a contact.
- Direct: `KeepTags`, `KeepMenu`, `PsaBox`
- Uses: `CardStore`, `ContactWants`, `GradingBills`, `Haggling`, `MoveItems`, `Quotes`, `Relationships`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**INV-09** Home space has a limit.
- Direct: `Storage`, `Packing`
- Uses: `CardStore`, `Cars`, `Condition`, `Counterfeits`, `Hold`, `LivingCosts`, `Losses`, `SellerLevels`, `Shorts`, `StoreHours`, `Travel`, `Upgrades`, `Vehicles`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Shows`

**INV-10** You rent a storage unit: 5x5, 10x10, or 10x20.
- Direct: `Storage`, `StorageView`
- Uses: `AppNav`, `CardStore`, `Cases`, `Condition`, `Counterfeits`, `DetailViews`, `Hold`, `InventoryView`, `Losses`, `MoveItems`, `Packing`, `QuotedPrice`, `Quotes`, `SellerLevels`, `SetSections`, `StoreBackRoom`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**INV-11** You can ship store and storage orders from the unit.
- Direct: `Storage`, `StorageView`
- Uses: `AppNav`, `CardStore`, `Cases`, `Condition`, `Counterfeits`, `DetailViews`, `Hold`, `InventoryView`, `Losses`, `MoveItems`, `Packing`, `QuotedPrice`, `Quotes`, `SellerLevels`, `SetSections`, `StoreBackRoom`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**INV-12** A new items list moves show purchases to your table.
- Direct: `NewItemsViews`, `Shows`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `SetSections`, `Shorts`, `Showcase`, `ShowItemViews`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`


## Collection

```mermaid
flowchart LR
  COLL0(["COLL-01"])
  COLL1(["COLL-02"])
  COLL2(["COLL-03"])
  COLL3(["COLL-04"])
  COLL4(["COLL-05"])
  COLL5(["COLL-06"])
  COLL6(["COLL-07"])
  COLL7(["COLL-08"])
  f_CollectionViews["CollectionViews"]
  f_PokemonBinderViews["PokemonBinderViews"]
  f_ChallengeRules["ChallengeRules"]
  f_GameStore["GameStore"]
  f_MasterSets["MasterSets"]
  f_PersonalCollection["PersonalCollection"]
  f_Pokedex["Pokedex"]
  f_PokemonBinders["PokemonBinders"]
  f_RipModel["RipModel"]
  f_Showcase["Showcase"]
  f_ThemeBinders["ThemeBinders"]
  f_MasterFillViews["MasterFillViews"]
  f_ChallengeRulesViews["ChallengeRulesViews"]
  COLL0 --> f_CollectionViews
  COLL0 --> f_GameStore
  COLL0 --> f_PersonalCollection
  COLL1 --> f_CollectionViews
  COLL1 --> f_MasterSets
  COLL2 --> f_CollectionViews
  COLL2 --> f_PokemonBinderViews
  COLL2 --> f_ChallengeRules
  COLL2 --> f_Pokedex
  COLL2 --> f_PokemonBinders
  COLL2 --> f_ChallengeRulesViews
  COLL3 --> f_CollectionViews
  COLL3 --> f_PokemonBinderViews
  COLL3 --> f_ThemeBinders
  COLL4 --> f_CollectionViews
  COLL4 --> f_MasterSets
  COLL4 --> f_PokemonBinders
  COLL4 --> f_RipModel
  COLL4 --> f_MasterFillViews
  COLL5 --> f_MasterFillViews
  COLL6 --> f_CollectionViews
  COLL6 --> f_MasterSets
  COLL6 --> f_PokemonBinders
  COLL7 --> f_CollectionViews
  COLL7 --> f_Showcase
  f_CollectionViews -.-> f_MasterSets
  f_PokemonBinders -.-> f_MasterSets
  f_CollectionViews -.-> f_Showcase
  f_MasterFillViews -.-> f_PokemonBinders
  f_ChallengeRulesViews -.-> f_ChallengeRules
  f_PokemonBinderViews -.-> f_PokemonBinders
  f_Pokedex -.-> f_ChallengeRules
  f_CollectionViews -.-> f_PokemonBinders
  f_PokemonBinderViews -.-> f_ChallengeRules
  f_ChallengeRules -.-> f_Pokedex
  f_PokemonBinders -.-> f_ChallengeRules
  f_MasterFillViews -.-> f_RipModel
  f_PokemonBinderViews -.-> f_ThemeBinders
  f_PokemonBinders -.-> f_ThemeBinders
  f_ThemeBinders -.-> f_ChallengeRules
  f_ThemeBinders -.-> f_MasterSets
  f_ChallengeRules -.-> f_MasterSets
  f_PokemonBinders -.-> f_Pokedex
  f_MasterSets -.-> f_ThemeBinders
  f_RipModel -.-> f_MasterSets
  f_ThemeBinders -.-> f_PokemonBinders
  f_ChallengeRules -.-> f_ThemeBinders
  f_MasterSets -.-> f_PokemonBinders
  f_ChallengeRulesViews -.-> f_Pokedex
  f_CollectionViews -.-> f_PokemonBinderViews
  f_CollectionViews -.-> f_Pokedex
  f_CollectionViews -.-> f_ThemeBinders
  f_PokemonBinderViews -.-> f_Pokedex
  f_PokemonBinderViews -.-> f_ChallengeRulesViews
  f_RipModel -.-> f_PokemonBinders
  f_CollectionViews -.-> f_PersonalCollection
  f_PokemonBinderViews -.-> f_CollectionViews
  f_ChallengeRules -.-> f_PokemonBinders
  f_GameStore -.-> f_MasterSets
  f_GameStore -.-> f_Pokedex
  f_GameStore -.-> f_PokemonBinders
  f_GameStore -.-> f_ThemeBinders
  f_RipModel -.-> f_Pokedex
  f_ThemeBinders -.-> f_Pokedex
  f_ChallengeRulesViews -.-> f_ThemeBinders
```

**COLL-01** The PC holds items that are not for sale.
- Direct: `PersonalCollection`, `GameStore`, `CollectionViews`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `Cars`, `Cases`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PokemonBinderViews`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `SetSections`, `ShopTies`, `Shorts`, `Showcase`, `SlabViews`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**COLL-02** You start set master sets.
- Direct: `MasterSets`, `CollectionViews`
- Uses: `AppNav`, `CardStore`, `CardViews`, `DetailViews`, `ErrorPrints`, `InventoryView`, `Panels`, `PersonalCollection`, `Pokedex`, `PokemonBinders`, `PokemonBinderViews`, `PriceCycle`, `ProtectAnimation`, `QuotedPrice`, `Quotes`, `Relationships`, `SetSections`, `Shorts`, `Showcase`, `SlabViews`, `Social`, `ThemeBinders`, `Travel`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**COLL-03** You start Pokémon master sets with a rarity floor and promo rule.
- Direct: `PokemonBinders`, `ChallengeRules`, `Pokedex`, `PokemonBinderViews`, `ChallengeRulesViews`, `CollectionViews`
- Uses: `AppNav`, `build_dex.py`, `CardStore`, `CardViews`, `DetailViews`, `GiveawayPile`, `InventoryView`, `MasterSets`, `Panels`, `PersonalCollection`, `ProtectAnimation`, `QuotedPrice`, `Quotes`, `Relationships`, `SeriesSchedule`, `SetSections`, `Shorts`, `Showcase`, `SlabViews`, `Social`, `ThemeBinders`, `Travel`, `Upgrades`, `WheelChallenge`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**COLL-04** You start theme master sets: "TAG TEAM GX" and "Mega Attack Rare".
- Direct: `ThemeBinders`, `PokemonBinderViews`, `CollectionViews`
- Uses: `AppNav`, `CardStore`, `CardViews`, `ChallengeRules`, `ChallengeRulesViews`, `DetailViews`, `InventoryView`, `MasterSets`, `Panels`, `PersonalCollection`, `Pokedex`, `PokemonBinders`, `ProtectAnimation`, `QuotedPrice`, `Quotes`, `SetSections`, `Shorts`, `Showcase`, `SlabViews`, `Travel`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**COLL-05** You add cards or bulk to binders. A rip can fill them.
- Direct: `MasterSets`, `PokemonBinders`, `MasterFillViews`, `RipModel`, `CollectionViews`
- Uses: `AppNav`, `CardStore`, `CardViews`, `ChallengeRules`, `Counterfeits`, `DetailViews`, `ErrorPrints`, `GoalsMarketViews`, `HitFlourishes`, `InventoryView`, `PackBuilder`, `Panels`, `PersonalCollection`, `Pokedex`, `PokemonBinderViews`, `PriceCycle`, `ProtectAnimation`, `QuotedPrice`, `Quotes`, `Relationships`, `RipCard`, `RipSettings`, `RipShip`, `SetSections`, `Shorts`, `Showcase`, `SlabViews`, `Social`, `ThemeBinders`, `Travel`, `Upgrades`, `Vendors`, `WheelChallenge`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**COLL-06** A review animation flies new cards into the binder.
- Direct: `MasterFillViews`
- Uses: `CardViews`, `GoalsMarketViews`, `PokemonBinders`, `RipModel`. Hubs: `Components`, `GameStore`, `Support`

**COLL-07** A finished binder gives rewards.
- Direct: `MasterSets`, `PokemonBinders`, `CollectionViews`
- Uses: `AppNav`, `CardStore`, `CardViews`, `ChallengeRules`, `DetailViews`, `ErrorPrints`, `InventoryView`, `Panels`, `PersonalCollection`, `Pokedex`, `PokemonBinderViews`, `PriceCycle`, `ProtectAnimation`, `QuotedPrice`, `Quotes`, `Relationships`, `SetSections`, `Shorts`, `Showcase`, `SlabViews`, `Social`, `ThemeBinders`, `Travel`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**COLL-08** A showcase holds cards and sealed items of high value, with your price.
- Direct: `Showcase`, `CollectionViews`
- Uses: `AppNav`, `CardStore`, `CardViews`, `Cases`, `CounterEvents`, `DetailViews`, `Haggling`, `InventoryView`, `LiveStream`, `MasterSets`, `Panels`, `PersonalCollection`, `Pokedex`, `PokemonBinders`, `PokemonBinderViews`, `ProtectAnimation`, `QuotedPrice`, `Quotes`, `Relationships`, `SetSections`, `Shorts`, `SlabViews`, `Social`, `Storage`, `StoreBackRoom`, `StoreConsignment`, `StorePricing`, `ThemeBinders`, `Travel`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Sell

```mermaid
flowchart LR
  SELL0(["SELL-01"])
  SELL1(["SELL-02"])
  SELL2(["SELL-03"])
  SELL3(["SELL-04"])
  SELL4(["SELL-05"])
  SELL5(["SELL-06"])
  SELL6(["SELL-07"])
  SELL7(["SELL-08"])
  SELL8(["SELL-09"])
  SELL9(["SELL-10"])
  SELL10(["SELL-11"])
  f_InboxView["InboxView"]
  f_PaymentViews["PaymentViews"]
  f_SellerLevelViews["SellerLevelViews"]
  f_SettingsView["SettingsView"]
  f_OfferLotViews["OfferLotViews"]
  f_SaleReceiptView["SaleReceiptView"]
  f_SellGradeSheets["SellGradeSheets"]
  f_Balance["Balance"]
  f_GameStore["GameStore"]
  f_LiveStream["LiveStream"]
  f_Lots["Lots"]
  f_Meetups["Meetups"]
  f_Offers["Offers"]
  f_Payments["Payments"]
  f_SaleProblems["SaleProblems"]
  f_Sales["Sales"]
  f_SellerLevels["SellerLevels"]
  f_Social["Social"]
  f_StorePricing["StorePricing"]
  f_Upgrades["Upgrades"]
  f_SocialViews["SocialViews"]
  f_StreamView["StreamView"]
  SELL0 --> f_SellGradeSheets
  SELL0 --> f_Balance
  SELL0 --> f_GameStore
  SELL1 --> f_LiveStream
  SELL1 --> f_Social
  SELL1 --> f_StorePricing
  SELL1 --> f_SocialViews
  SELL1 --> f_StreamView
  SELL2 --> f_InboxView
  SELL2 --> f_OfferLotViews
  SELL2 --> f_Offers
  SELL3 --> f_OfferLotViews
  SELL3 --> f_Lots
  SELL4 --> f_InboxView
  SELL4 --> f_Meetups
  SELL5 --> f_SellerLevelViews
  SELL5 --> f_SellerLevels
  SELL6 --> f_SellGradeSheets
  SELL6 --> f_Balance
  SELL6 --> f_GameStore
  SELL6 --> f_Upgrades
  SELL7 --> f_SaleProblems
  SELL8 --> f_Payments
  SELL9 --> f_PaymentViews
  SELL9 --> f_SettingsView
  SELL9 --> f_Payments
  SELL10 --> f_SaleReceiptView
  SELL10 --> f_Sales
  f_StreamView -.-> f_LiveStream
  f_SocialViews -.-> f_Social
  f_OfferLotViews -.-> f_Offers
  f_LiveStream -.-> f_Social
  f_SaleReceiptView -.-> f_Sales
  f_GameStore -.-> f_Upgrades
  f_GameStore -.-> f_LiveStream
  f_GameStore -.-> f_Social
  f_SellerLevelViews -.-> f_SellerLevels
  f_GameStore -.-> f_Lots
  f_Meetups -.-> f_Payments
  f_PaymentViews -.-> f_Payments
  f_OfferLotViews -.-> f_Lots
  f_SaleProblems -.-> f_Lots
  f_GameStore -.-> f_SellerLevels
  f_SellGradeSheets -.-> f_Offers
  f_SellGradeSheets -.-> f_Upgrades
  f_GameStore -.-> f_Meetups
  f_GameStore -.-> f_Payments
  f_GameStore -.-> f_SaleProblems
  f_GameStore -.-> f_StorePricing
  f_InboxView -.-> f_Meetups
  f_GameStore -.-> f_Offers
  f_LiveStream -.-> f_Upgrades
  f_Upgrades -.-> f_Payments
  f_Upgrades -.-> f_SellerLevels
  f_Upgrades -.-> f_StorePricing
  f_SellGradeSheets -.-> f_Sales
  f_GameStore -.-> f_Sales
  f_Payments -.-> f_Sales
  f_Sales -.-> f_Upgrades
  f_StorePricing -.-> f_Social
  f_StorePricing -.-> f_Upgrades
  f_Upgrades -.-> f_Social
  f_InboxView -.-> f_OfferLotViews
  f_InboxView -.-> f_Lots
  f_InboxView -.-> f_Offers
  f_SettingsView -.-> f_Upgrades
  f_SellGradeSheets -.-> f_SellerLevelViews
  f_SellGradeSheets -.-> f_OfferLotViews
```

The diagram omits 13 weaker dependencies.

**SELL-01** You list on TCGplayer, eBay, eBay auction, or Facebook Marketplace.
- Direct: `GameStore`, `SellGradeSheets`, `Balance`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `ContactAsks`, `ContactFavors`, `CopyErrors`, `CostViews`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `OfferLotViews`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `SellerLevelViews`, `Sentiment`, `SetPoll`, `SetSections`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**SELL-02** You sell through Social posts, Whatnot streams, and your website.
- Direct: `Social`, `SocialViews`, `LiveStream`, `StreamView`, `StorePricing`
- Uses: `AppNav`, `AuctionBuying`, `Callouts`, `CalloutViews`, `CardStore`, `CaseOpenSheet`, `Collabs`, `Condition`, `CostViews`, `CounterEvents`, `Counterfeits`, `DetailViews`, `EpisodeGiveaway`, `EpisodeGiveawayViews`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `HubView`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `Losses`, `MarketCalls`, `Panels`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `RipCard`, `RipSettings`, `RipShip`, `RipShipViews`, `RipView`, `SaleProblems`, `Sales`, `Seasons`, `SetSections`, `Shorts`, `ShortsViews`, `Showcase`, `SlabViews`, `Sponsors`, `SponsorViews`, `StoreAttention`, `StoreBackRoom`, `StoreFloor`, `StoreLoans`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Travel`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SELL-03** eBay Best Offers: you accept, counter, or decline.
- Direct: `Offers`, `OfferLotViews`, `InboxView`
- Uses: `AppNav`, `BusinessAccount`, `ContactFavors`, `CostViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `FavorsBox`, `GradingBills`, `Inbox`, `InventoryView`, `Lots`, `Meetups`, `Messages`, `MessagesView`, `Quotes`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**SELL-04** You sell several items as one lot.
- Direct: `Lots`, `OfferLotViews`
- Uses: `CostViews`, `Counterfeits`, `Demand`, `DetailViews`, `Meetups`, `Offers`, `PriceCycle`, `Quotes`, `Seasons`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SELL-05** Facebook buyers make offers and set meetups.
- Direct: `Meetups`, `InboxView`
- Uses: `AppNav`, `BusinessAccount`, `Condition`, `ContactFavors`, `CostViews`, `Counterfeits`, `CreditCard`, `Demand`, `DetailViews`, `FavorsBox`, `GradingBills`, `Inbox`, `InventoryView`, `Lots`, `Market`, `Messages`, `MessagesView`, `OfferLotViews`, `Offers`, `Payments`, `PriceCycle`, `Sales`, `Seasons`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SELL-06** eBay and TCGplayer have seller levels.
- Direct: `SellerLevels`, `SellerLevelViews`
- Uses: no other file. Hubs: `Balance`, `GameStore`, `Inventory`, `Support`

**SELL-07** Fees, shipping, and insurance reduce your money.
- Direct: `GameStore`, `Balance`, `Upgrades`, `SellGradeSheets`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `ConditionViews`, `Consignment`, `ContactAsks`, `ContactFavors`, `CopyErrors`, `CostViews`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `OfferLotViews`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `SellerLevelViews`, `Sentiment`, `SetPoll`, `SetSections`, `ShopTies`, `Shorts`, `Showcase`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Components`, `Inventory`, `SetData`, `Shows`, `Support`

**SELL-08** Sales can have problems: lost mail, claims, returns, and scams.
- Direct: `SaleProblems`
- Uses: `Lots`, `Relationships`, `SellerLevels`, `Supplies`. Hubs: `Balance`, `GameStore`, `Inventory`

**SELL-09** Buyers pay with cash, card, or payment apps. A payment can be reversed.
- Direct: `Payments`
- Uses: `BusinessAccount`, `Sales`, `StorePricing`, `Taxes`, `Upgrades`. Hubs: `Balance`, `GameStore`, `Inventory`

**SELL-10** You set which payment methods you accept.
- Direct: `Payments`, `PaymentViews`, `SettingsView`
- Uses: `AppNav`, `BusinessAccount`, `BusinessName`, `GameCalendar`, `RipSettings`, `Sales`, `StorePricing`, `Supplies`, `Taxes`, `Upgrades`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SELL-11** A sale receipt shows the profit, with a money animation.
- Direct: `Sales`, `SaleReceiptView`
- Uses: `Distributor`, `Influencers`, `MarketCalls`, `Panels`, `Pokedex`, `Shorts`, `Upgrades`. Hubs: `Components`, `GameStore`, `Inventory`, `Shows`, `Support`


## Auctions

```mermaid
flowchart LR
  AUCTION0(["AUCTION-01"])
  AUCTION1(["AUCTION-02"])
  AUCTION2(["AUCTION-03"])
  AUCTION3(["AUCTION-04"])
  AUCTION4(["AUCTION-05"])
  f_AuctionsView["AuctionsView"]
  f_AuctionViews["AuctionViews"]
  f_SellGradeSheets["SellGradeSheets"]
  f_AuctionBuying["AuctionBuying"]
  f_AuctionHouse["AuctionHouse"]
  f_LiveAuction["LiveAuction"]
  f_LiveAuctionView["LiveAuctionView"]
  AUCTION0 --> f_AuctionsView
  AUCTION0 --> f_AuctionBuying
  AUCTION1 --> f_AuctionsView
  AUCTION1 --> f_SellGradeSheets
  AUCTION1 --> f_AuctionBuying
  AUCTION2 --> f_AuctionsView
  AUCTION2 --> f_AuctionViews
  AUCTION2 --> f_AuctionHouse
  AUCTION3 --> f_AuctionViews
  AUCTION3 --> f_AuctionHouse
  AUCTION4 --> f_LiveAuction
  AUCTION4 --> f_LiveAuctionView
  f_LiveAuctionView -.-> f_LiveAuction
  f_AuctionsView -.-> f_AuctionBuying
  f_AuctionViews -.-> f_AuctionHouse
  f_AuctionsView -.-> f_AuctionHouse
  f_AuctionBuying -.-> f_AuctionHouse
  f_AuctionsView -.-> f_AuctionViews
```

**AUCTION-01** You bid on eBay lots and auction house lots.
- Direct: `AuctionBuying`, `AuctionsView`
- Uses: `AppNav`, `AuctionHouse`, `AuctionViews`, `BoxContents`, `BusinessAccount`, `Condition`, `CostViews`, `Counterfeits`, `CreditCard`, `Demand`, `DetailViews`, `Flippers`, `GoodsDetailSheet`, `InventoryView`, `Market`, `PriceCycle`, `QuotedPrice`, `Relationships`, `Seasons`, `SetSections`, `ShowGoodsDetail`, `ShowGoodsRows`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**AUCTION-02** You run your own eBay auctions with live bids.
- Direct: `AuctionBuying`, `AuctionsView`, `SellGradeSheets`
- Uses: `AppNav`, `AuctionHouse`, `AuctionViews`, `BoxContents`, `BusinessAccount`, `CardStore`, `Condition`, `ConditionViews`, `CopyErrors`, `CostViews`, `Counterfeits`, `CreditCard`, `Demand`, `DetailViews`, `Flippers`, `GoodsDetailSheet`, `GradeFinder`, `GradingBills`, `InventoryView`, `Market`, `OfferLotViews`, `Offers`, `PriceCycle`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `Resubmit`, `Sales`, `Seasons`, `SellerLevels`, `SellerLevelViews`, `SetSections`, `ShowGoodsDetail`, `ShowGoodsRows`, `Storage`, `StoreBackRoom`, `StorePricing`, `Supplies`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**AUCTION-03** You consign slabs and sealed items to Goldin, Heritage, or Fanatics Collect.
- Direct: `AuctionHouse`, `AuctionViews`, `AuctionsView`
- Uses: `AppNav`, `AuctionBuying`, `BusinessAccount`, `CostViews`, `Counterfeits`, `CreditCard`, `Demand`, `DetailViews`, `GoodsDetailSheet`, `InventoryView`, `Panels`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `Sales`, `Seasons`, `SetSections`, `ShowGoodsDetail`, `ShowGoodsRows`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**AUCTION-04** You set a reserve. You can consign many items at once.
- Direct: `AuctionHouse`, `AuctionViews`
- Uses: `CostViews`, `Counterfeits`, `Demand`, `DetailViews`, `Panels`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `Sales`, `Seasons`, `SetSections`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**AUCTION-05** The Tuesday card auction is live. You sell lots and bid lot by lot.
- Direct: `LiveAuction`, `LiveAuctionView`
- Uses: `CardViews`, `Collections`, `Counterfeits`, `CreditCard`, `DetailViews`, `Haggling`, `InfluencerAmbientViews`, `InventoryView`, `Meets`, `Pokedex`, `QuotedPrice`, `Quotes`, `RipCard`, `Sales`, `SetSections`, `StoreTrips`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Collections for sale

```mermaid
flowchart LR
  CSALE0(["CSALE-01..02, 05..06"])
  CSALE1(["CSALE-03"])
  CSALE2(["CSALE-04"])
  f_BuyViews["BuyViews"]
  f_Collections["Collections"]
  f_StoreCredit["StoreCredit"]
  f_CollectionBuyViews["CollectionBuyViews"]
  CSALE0 --> f_Collections
  CSALE0 --> f_CollectionBuyViews
  CSALE1 --> f_Collections
  CSALE1 --> f_StoreCredit
  CSALE1 --> f_CollectionBuyViews
  CSALE2 --> f_BuyViews
  CSALE2 --> f_Collections
  CSALE2 --> f_CollectionBuyViews
  f_CollectionBuyViews -.-> f_Collections
  f_BuyViews -.-> f_CollectionBuyViews
```

**CSALE-01** People bring whole collections: binders, mixed boxes, estates, and sealed hoards.
- Direct: `Collections`, `CollectionBuyViews`
- Uses: `BusinessAccount`, `CardViews`, `Cases`, `Condition`, `ConditionViews`, `CostViews`, `CounterEvents`, `Counterfeits`, `DetailViews`, `ErrorPrints`, `GoodsDetailSheet`, `Haggling`, `HubView`, `InventoryView`, `MasterSets`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `SetSections`, `Shorts`, `ShowGoodsDetail`, `ShowTableStage`, `StoreBuying`, `StorePricing`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**CSALE-02** You buy all of a collection or selected pieces.
- Direct: `Collections`, `CollectionBuyViews`
- Uses: `BusinessAccount`, `CardViews`, `Cases`, `Condition`, `ConditionViews`, `CostViews`, `CounterEvents`, `Counterfeits`, `DetailViews`, `ErrorPrints`, `GoodsDetailSheet`, `Haggling`, `HubView`, `InventoryView`, `MasterSets`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `SetSections`, `Shorts`, `ShowGoodsDetail`, `ShowTableStage`, `StoreBuying`, `StorePricing`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**CSALE-03** You pay with cash, store credit, or a trade.
- Direct: `Collections`, `CollectionBuyViews`, `StoreCredit`
- Uses: `BusinessAccount`, `CardViews`, `Cases`, `Condition`, `ConditionViews`, `CostViews`, `CounterEvents`, `Counterfeits`, `DetailViews`, `ErrorPrints`, `GoodsDetailSheet`, `Haggling`, `HubView`, `InventoryView`, `MasterSets`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `SetSections`, `Shorts`, `ShowGoodsDetail`, `ShowTableStage`, `StoreBuying`, `StoreConsignment`, `StoreExtras`, `StorePricing`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**CSALE-04** eBay collection lots show blind, photos, a card list, or all cards.
- Direct: `Collections`, `CollectionBuyViews`, `BuyViews`
- Uses: `AppNav`, `AuctionBuying`, `BusinessAccount`, `CardViews`, `CaseOpenSheet`, `Cases`, `Condition`, `ConditionViews`, `CostViews`, `CounterEvents`, `Counterfeits`, `CreditCard`, `DetailViews`, `Distributor`, `ErrorPrints`, `GoodsDetailSheet`, `Haggling`, `HubView`, `InfluencerPacks`, `InventoryView`, `LookInsideSheet`, `Market`, `MasterSets`, `MysteryShop`, `Plug`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `RetailOnline`, `SetSections`, `Shorts`, `ShowGoodsDetail`, `ShowTableStage`, `StoreBuying`, `StorePricing`, `StoreRunViews`, `StoreTrips`, `Supplies`, `Upgrades`, `Vendors`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**CSALE-05** You can ask for more photos of a lot.
- Direct: `Collections`, `CollectionBuyViews`
- Uses: `BusinessAccount`, `CardViews`, `Cases`, `Condition`, `ConditionViews`, `CostViews`, `CounterEvents`, `Counterfeits`, `DetailViews`, `ErrorPrints`, `GoodsDetailSheet`, `Haggling`, `HubView`, `InventoryView`, `MasterSets`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `SetSections`, `Shorts`, `ShowGoodsDetail`, `ShowTableStage`, `StoreBuying`, `StorePricing`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**CSALE-06** People ask if they must grade a card. Your advice can be honest or not.
- Direct: `Collections`, `CollectionBuyViews`
- Uses: `BusinessAccount`, `CardViews`, `Cases`, `Condition`, `ConditionViews`, `CostViews`, `CounterEvents`, `Counterfeits`, `DetailViews`, `ErrorPrints`, `GoodsDetailSheet`, `Haggling`, `HubView`, `InventoryView`, `MasterSets`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `SetSections`, `Shorts`, `ShowGoodsDetail`, `ShowTableStage`, `StoreBuying`, `StorePricing`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Card shows

```mermaid
flowchart LR
  SHOW0(["SHOW-01..02, 17"])
  SHOW1(["SHOW-03"])
  SHOW2(["SHOW-04"])
  SHOW3(["SHOW-05"])
  SHOW4(["SHOW-06"])
  SHOW5(["SHOW-07, 09..10"])
  SHOW6(["SHOW-08"])
  SHOW7(["SHOW-11"])
  SHOW8(["SHOW-12"])
  SHOW9(["SHOW-13"])
  SHOW10(["SHOW-14"])
  SHOW11(["SHOW-15"])
  SHOW12(["SHOW-16"])
  SHOW13(["SHOW-18"])
  SHOW14(["SHOW-19"])
  f_CalendarView["CalendarView"]
  f_PaymentViews["PaymentViews"]
  f_Haggling["Haggling"]
  f_Losses["Losses"]
  f_Packing["Packing"]
  f_Payments["Payments"]
  f_QuickShift["QuickShift"]
  f_Rumors["Rumors"]
  f_Shorts["Shorts"]
  f_Shows["Shows"]
  f_Stashes["Stashes"]
  f_StoreAttention["StoreAttention"]
  f_Vendors["Vendors"]
  f_CoinFlipView["CoinFlipView"]
  f_GoodsDetailSheet["GoodsDetailSheet"]
  f_ShowDayView["ShowDayView"]
  f_ShowFloorStage["ShowFloorStage"]
  f_ShowSetupStage["ShowSetupStage"]
  f_ShowSummaryStage["ShowSummaryStage"]
  f_ShowTableStage["ShowTableStage"]
  f_ShowVendorSellSheet["ShowVendorSellSheet"]
  f_ShowVendorStage["ShowVendorStage"]
  f_ShowVendorTradeSheet["ShowVendorTradeSheet"]
  f_StashPanel["StashPanel"]
  SHOW0 --> f_CalendarView
  SHOW0 --> f_Shows
  SHOW1 --> f_Packing
  SHOW1 --> f_Shows
  SHOW1 --> f_ShowSetupStage
  SHOW2 --> f_PaymentViews
  SHOW2 --> f_Payments
  SHOW2 --> f_Shows
  SHOW2 --> f_ShowSetupStage
  SHOW3 --> f_Shows
  SHOW3 --> f_ShowDayView
  SHOW3 --> f_ShowTableStage
  SHOW4 --> f_Haggling
  SHOW4 --> f_ShowTableStage
  SHOW5 --> f_Shows
  SHOW5 --> f_ShowTableStage
  SHOW6 --> f_Shows
  SHOW6 --> f_CoinFlipView
  SHOW6 --> f_ShowTableStage
  SHOW7 --> f_Stashes
  SHOW7 --> f_StashPanel
  SHOW8 --> f_Shows
  SHOW8 --> f_Vendors
  SHOW8 --> f_GoodsDetailSheet
  SHOW8 --> f_ShowFloorStage
  SHOW8 --> f_ShowVendorStage
  SHOW9 --> f_Shows
  SHOW9 --> f_GoodsDetailSheet
  SHOW9 --> f_ShowVendorSellSheet
  SHOW9 --> f_ShowVendorStage
  SHOW9 --> f_ShowVendorTradeSheet
  SHOW10 --> f_Shows
  SHOW10 --> f_ShowDayView
  SHOW10 --> f_ShowSetupStage
  SHOW11 --> f_QuickShift
  SHOW11 --> f_ShowTableStage
  SHOW12 --> f_Losses
  SHOW12 --> f_Shows
  SHOW13 --> f_CalendarView
  SHOW13 --> f_Rumors
  SHOW13 --> f_Shows
  SHOW13 --> f_StoreAttention
  SHOW13 --> f_ShowSetupStage
  SHOW14 --> f_Shorts
  SHOW14 --> f_ShowSummaryStage
  f_Shows -.-> f_Vendors
  f_Shows -.-> f_Packing
  f_Shows -.-> f_Haggling
  f_ShowVendorStage -.-> f_Vendors
  f_GoodsDetailSheet -.-> f_Vendors
  f_Shows -.-> f_Payments
  f_Shows -.-> f_Rumors
  f_ShowTableStage -.-> f_Haggling
  f_PaymentViews -.-> f_Payments
  f_Stashes -.-> f_Haggling
  f_Stashes -.-> f_Vendors
  f_ShowSetupStage -.-> f_Packing
  f_ShowSummaryStage -.-> f_Shorts
  f_ShowTableStage -.-> f_Vendors
  f_ShowVendorSellSheet -.-> f_Vendors
  f_StashPanel -.-> f_Stashes
  f_CalendarView -.-> f_Vendors
  f_Rumors -.-> f_Packing
  f_Shows -.-> f_Shorts
  f_ShowVendorSellSheet -.-> f_Haggling
  f_ShowVendorTradeSheet -.-> f_Vendors
  f_StashPanel -.-> f_Haggling
  f_CalendarView -.-> f_Packing
  f_ShowTableStage -.-> f_QuickShift
  f_CalendarView -.-> f_Rumors
  f_Shows -.-> f_Stashes
  f_Shows -.-> f_StoreAttention
  f_Vendors -.-> f_Haggling
  f_ShowFloorStage -.-> f_ShowTableStage
  f_ShowSetupStage -.-> f_Payments
  f_ShowTableStage -.-> f_GoodsDetailSheet
  f_ShowVendorStage -.-> f_GoodsDetailSheet
  f_ShowVendorTradeSheet -.-> f_GoodsDetailSheet
  f_Packing -.-> f_Shorts
  f_Shows -.-> f_Losses
  f_ShowDayView -.-> f_CoinFlipView
  f_ShowDayView -.-> f_ShowFloorStage
  f_ShowDayView -.-> f_ShowSetupStage
  f_ShowDayView -.-> f_ShowSummaryStage
  f_ShowDayView -.-> f_ShowTableStage
```

The diagram omits 12 weaker dependencies.

**SHOW-01** Shows are small, local, or regional.
- Direct: `Shows`, `CalendarView`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FlipperViews`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `Seasons`, `Shorts`, `Showcase`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-02** You book a table and buy a vendor kit.
- Direct: `Shows`, `CalendarView`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FlipperViews`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `Seasons`, `Shorts`, `Showcase`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-03** You select what to bring within the space of your binder, slab box, and tote.
- Direct: `Shows`, `Packing`, `ShowSetupStage`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FlipperViews`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `PackChannels`, `PackEditions`, `PackRun`, `Payments`, `PaymentViews`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `SetSections`, `Shorts`, `Showcase`, `ShowItemViews`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vehicles`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-04** You set prices and payment rules at the table.
- Direct: `Shows`, `ShowSetupStage`, `Payments`, `PaymentViews`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FlipperViews`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `SetSections`, `Shorts`, `Showcase`, `ShowItemViews`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-05** Visitors buy, trade, or sell. Visitor types behave differently.
- Direct: `Shows`, `ShowDayView`, `ShowTableStage`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `CardViews`, `Cases`, `CoinFlipView`, `Collabs`, `CollectionBuyViews`, `Collections`, `Condition`, `ConditionViews`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `CreditCard`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `GoodsDetailSheet`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepMenu`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `NewItemsViews`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `PackStudioViews`, `Panels`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuickShift`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `Rumors`, `Sales`, `SetSections`, `Shorts`, `ShowAutoplay`, `Showcase`, `ShowFloorStage`, `ShowGoodsDetail`, `ShowGoodsRows`, `ShowItemViews`, `ShowSetupStage`, `ShowSummaryStage`, `Social`, `Stashes`, `StashPanel`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-06** You haggle with price sliders in round numbers.
- Direct: `Haggling`, `ShowTableStage`
- Uses: `BusinessAccount`, `Callouts`, `CardViews`, `CollectionBuyViews`, `ConditionViews`, `CostViews`, `CounterEvents`, `CounterEventViews`, `CreatorEconomy`, `GoodsDetailSheet`, `InventoryView`, `KeepMenu`, `KeepTags`, `MasterSets`, `Messages`, `NewItemsViews`, `PackChannels`, `PackStudioViews`, `PsaBox`, `QuickShift`, `QuotedPrice`, `Relationships`, `Sales`, `SetSections`, `Shorts`, `ShowGoodsDetail`, `ShowItemViews`, `Social`, `StashPanel`, `StoreBuying`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**SHOW-07** You can accept, counter, decline, or pass.
- Direct: `Shows`, `ShowTableStage`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `CardViews`, `Cases`, `Collabs`, `CollectionBuyViews`, `Collections`, `Condition`, `ConditionViews`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `GoodsDetailSheet`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepMenu`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `NewItemsViews`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `PackStudioViews`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuickShift`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `SetSections`, `Shorts`, `Showcase`, `ShowGoodsDetail`, `ShowItemViews`, `Social`, `Stashes`, `StashPanel`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-08** You can offer a package, a trade instead of cash, or a coin flip.
- Direct: `Shows`, `ShowTableStage`, `CoinFlipView`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `CardViews`, `Cases`, `Collabs`, `CollectionBuyViews`, `Collections`, `Condition`, `ConditionViews`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `GoodsDetailSheet`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepMenu`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `NewItemsViews`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `PackStudioViews`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuickShift`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `SetSections`, `Shorts`, `Showcase`, `ShowGoodsDetail`, `ShowItemViews`, `Social`, `Stashes`, `StashPanel`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-09** You can lie about a value to a seller. They can find out.
- Direct: `Shows`, `ShowTableStage`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `CardViews`, `Cases`, `Collabs`, `CollectionBuyViews`, `Collections`, `Condition`, `ConditionViews`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `GoodsDetailSheet`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepMenu`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `NewItemsViews`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `PackStudioViews`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuickShift`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `SetSections`, `Shorts`, `Showcase`, `ShowGoodsDetail`, `ShowItemViews`, `Social`, `Stashes`, `StashPanel`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-10** You can give a card to a kid.
- Direct: `Shows`, `ShowTableStage`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `CardViews`, `Cases`, `Collabs`, `CollectionBuyViews`, `Collections`, `Condition`, `ConditionViews`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `GoodsDetailSheet`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepMenu`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `NewItemsViews`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `PackStudioViews`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuickShift`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `SetSections`, `Shorts`, `Showcase`, `ShowGoodsDetail`, `ShowItemViews`, `Social`, `Stashes`, `StashPanel`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-11** You can see a trader's binder or a seller's stash and make offers.
- Direct: `Stashes`, `StashPanel`
- Uses: `Counterfeits`, `GoodsDetailSheet`, `Haggling`, `InventoryView`, `LocalStores`, `MasterSets`, `PersonalCollection`, `QuotedPrice`, `Quotes`, `Relationships`, `SetSections`, `ShowGoodsDetail`, `ShowGoodsRows`, `ShowTableStage`, `StoreBuying`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Shows`, `Support`

**SHOW-12** You walk the floor and visit vendor tables.
- Direct: `Shows`, `Vendors`, `ShowFloorStage`, `ShowVendorStage`, `GoodsDetailSheet`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `CardViews`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `DetailViews`, `Distributor`, `ErrorPrints`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `InfluencerAmbientViews`, `Influencers`, `InventoryView`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `NewItemsViews`, `OddsEngine`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `SetSections`, `Shorts`, `Showcase`, `ShowGoodsDetail`, `ShowGoodsRows`, `ShowTableStage`, `ShowVendorSellSheet`, `ShowVendorTradeSheet`, `SlabViews`, `Social`, `Stashes`, `StashPanel`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-13** You buy, sell, and trade with vendors.
- Direct: `Shows`, `ShowVendorStage`, `ShowVendorSellSheet`, `ShowVendorTradeSheet`, `GoodsDetailSheet`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `CardViews`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CostViews`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `DetailViews`, `Distributor`, `ErrorPrints`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `NewItemsViews`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `SetSections`, `Shorts`, `Showcase`, `ShowGoodsDetail`, `ShowGoodsRows`, `ShowItemViews`, `SlabViews`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-14** A helper, a friend or a paid helper, watches your table.
- Direct: `Shows`, `ShowDayView`, `ShowSetupStage`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cases`, `CoinFlipView`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `CreditCard`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FlipperViews`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `PaymentViews`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `Rumors`, `Sales`, `SetSections`, `Shorts`, `ShowAutoplay`, `Showcase`, `ShowFloorStage`, `ShowGoodsRows`, `ShowItemViews`, `ShowSummaryStage`, `ShowTableStage`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-15** "Quick shift" handles routine visitors.
- Direct: `QuickShift`, `ShowTableStage`
- Uses: `BusinessAccount`, `CardViews`, `CollectionBuyViews`, `ConditionViews`, `CostViews`, `CounterEvents`, `CounterEventViews`, `CreatorEconomy`, `GoodsDetailSheet`, `Haggling`, `InventoryView`, `KeepMenu`, `KeepTags`, `LocalStores`, `MasterSets`, `NewItemsViews`, `PackChannels`, `PackStudioViews`, `PsaBox`, `QuotedPrice`, `Relationships`, `Sales`, `SetSections`, `Shorts`, `ShowGoodsDetail`, `ShowItemViews`, `StashPanel`, `StoreBuying`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**SHOW-16** Theft can occur at your table.
- Direct: `Losses`, `Shows`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `Hold`, `HubView`, `InfluencerAmbient`, `Influencers`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Market`, `MasterSets`, `Meets`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `PlayerPacks`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `Shorts`, `Showcase`, `Social`, `Sponsors`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreConsignment`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-17** Shows list the expected crowd and big spenders.
- Direct: `Shows`, `CalendarView`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FlipperViews`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `Seasons`, `Shorts`, `Showcase`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-18** A show can ban sealed product that is still at retail.
- Direct: `Shows`, `CalendarView`, `ShowSetupStage`, `Rumors`, `StoreAttention`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FlipperViews`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `Messages`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PaymentViews`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Sales`, `Seasons`, `SetSections`, `Shorts`, `Showcase`, `ShowItemViews`, `Social`, `Stashes`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreContacts`, `StoreEvents`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHOW-19** A summary shows the results. You can post a show vlog.
- Direct: `ShowSummaryStage`, `Shorts`
- Uses: `Callouts`, `ChallengeRules`, `CoolStuff`, `EpisodeGiveaway`, `GiveawayPile`, `Haggling`, `Influencers`, `MasterSets`, `Panels`, `Pokedex`, `PokemonBinders`, `QuotedPrice`, `Relationships`, `RipSettings`, `SeriesSchedule`, `Social`, `Sponsors`, `Upgrades`, `WheelChallenge`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Mystery packs at shows

```mermaid
flowchart LR
  SPACK0(["SPACK-01..02"])
  SPACK1(["SPACK-03"])
  SPACK2(["SPACK-04"])
  SPACK3(["SPACK-05"])
  f_OddsSheet["OddsSheet"]
  f_OddsEngine["OddsEngine"]
  f_PackEditions["PackEditions"]
  f_PackRun["PackRun"]
  f_Shows["Shows"]
  f_Vendors["Vendors"]
  f_ShowGoodsRows["ShowGoodsRows"]
  SPACK0 --> f_Shows
  SPACK0 --> f_Vendors
  SPACK0 --> f_ShowGoodsRows
  SPACK1 --> f_Shows
  SPACK1 --> f_ShowGoodsRows
  SPACK2 --> f_OddsEngine
  SPACK2 --> f_PackRun
  SPACK2 --> f_Vendors
  SPACK3 --> f_OddsSheet
  SPACK3 --> f_PackEditions
  SPACK3 --> f_Vendors
  SPACK3 --> f_ShowGoodsRows
  f_Shows -.-> f_Vendors
  f_PackEditions -.-> f_PackRun
  f_PackRun -.-> f_OddsEngine
  f_OddsSheet -.-> f_PackRun
  f_ShowGoodsRows -.-> f_Vendors
  f_PackEditions -.-> f_OddsEngine
  f_PackRun -.-> f_PackEditions
  f_Vendors -.-> f_PackEditions
  f_OddsSheet -.-> f_OddsEngine
  f_PackEditions -.-> f_Vendors
  f_Vendors -.-> f_PackRun
  f_OddsSheet -.-> f_PackEditions
  f_Vendors -.-> f_OddsEngine
  f_Shows -.-> f_PackEditions
  f_Shows -.-> f_PackRun
  f_ShowGoodsRows -.-> f_OddsSheet
  f_ShowGoodsRows -.-> f_PackRun
```

**SPACK-01** Vendors sell a Modern mystery pack and a Vintage mystery pack.
- Direct: `Vendors`, `Shows`, `ShowGoodsRows`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `Collabs`, `Collections`, `Condition`, `ConditionViews`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Distributor`, `ErrorPrints`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `GoodsDetailSheet`, `Haggling`, `HitEffects`, `HubView`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `LookInsideSheet`, `Losses`, `Market`, `MasterSets`, `Meets`, `MysteryShopViews`, `OddsEngine`, `OddsSheet`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `Shorts`, `Showcase`, `ShowGoodsDetail`, `SlabViews`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SPACK-02** Vendors sell a Slab mystery box.
- Direct: `Vendors`, `Shows`, `ShowGoodsRows`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `Collabs`, `Collections`, `Condition`, `ConditionViews`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Distributor`, `ErrorPrints`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `GoodsDetailSheet`, `Haggling`, `HitEffects`, `HubView`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `LookInsideSheet`, `Losses`, `Market`, `MasterSets`, `Meets`, `MysteryShopViews`, `OddsEngine`, `OddsSheet`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `Shorts`, `Showcase`, `ShowGoodsDetail`, `SlabViews`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SPACK-03** A reveal shows the filler cards, then the hit.
- Direct: `ShowGoodsRows`, `Shows`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `Collabs`, `Collections`, `Condition`, `ConditionViews`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Distributor`, `ErrorPrints`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `GoodsDetailSheet`, `Haggling`, `HitEffects`, `HubView`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `LookInsideSheet`, `Losses`, `Market`, `MasterSets`, `Meets`, `MysteryShopViews`, `OddsSheet`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `Shorts`, `Showcase`, `ShowGoodsDetail`, `SlabViews`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SPACK-04** A vendor repack is one unit of a finite print run.
- Direct: `Vendors`, `PackRun`, `OddsEngine`
- Uses: `BusinessAccount`, `Cases`, `Condition`, `Counterfeits`, `CreatorEconomy`, `ErrorPrints`, `GarageSales`, `Haggling`, `InfluencerPacks`, `Influencers`, `PackEditions`, `PlayerPacks`, `Quotes`, `Relationships`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Shows`

**SPACK-05** Repacks have numbered editions. The price and the odds change with the sales of the last edition.
- Direct: `PackEditions`, `Vendors`, `ShowGoodsRows`, `OddsSheet`
- Uses: `BoxContents`, `CardViews`, `CaseOpenSheet`, `Cases`, `Condition`, `ConditionViews`, `Counterfeits`, `CreatorEconomy`, `DetailViews`, `ErrorPrints`, `GarageSales`, `GoodsDetailSheet`, `Haggling`, `HitEffects`, `InfluencerAmbient`, `InfluencerCatalog`, `InfluencerPacks`, `Influencers`, `InventoryView`, `LookInsideSheet`, `MysteryShop`, `MysteryShopViews`, `OddsEngine`, `PackRun`, `Perks`, `QuotedPrice`, `Quotes`, `Relationships`, `RipCard`, `ShowGoodsDetail`, `SlabViews`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Meets, sales, and flea market

```mermaid
flowchart LR
  MEET0(["MEET-01"])
  MEET1(["MEET-02"])
  MEET2(["MEET-03"])
  MEET3(["MEET-04"])
  MEET4(["MEET-05"])
  MEET5(["MEET-06"])
  MEET6(["MEET-07"])
  f_CalendarView["CalendarView"]
  f_GoView["GoView"]
  f_HubView["HubView"]
  f_FleaMarket["FleaMarket"]
  f_GarageSales["GarageSales"]
  f_Meets["Meets"]
  f_Rumors["Rumors"]
  f_Shows["Shows"]
  f_ShowDayView["ShowDayView"]
  f_SocialViews["SocialViews"]
  MEET0 --> f_GoView
  MEET0 --> f_HubView
  MEET0 --> f_Meets
  MEET1 --> f_Meets
  MEET2 --> f_Meets
  MEET2 --> f_Rumors
  MEET2 --> f_Shows
  MEET2 --> f_ShowDayView
  MEET3 --> f_CalendarView
  MEET3 --> f_GarageSales
  MEET4 --> f_GarageSales
  MEET5 --> f_GarageSales
  MEET5 --> f_SocialViews
  MEET6 --> f_GoView
  MEET6 --> f_FleaMarket
  MEET6 --> f_Meets
  f_GoView -.-> f_Meets
  f_HubView -.-> f_FleaMarket
  f_GoView -.-> f_GarageSales
  f_GoView -.-> f_FleaMarket
  f_HubView -.-> f_GoView
  f_HubView -.-> f_Meets
  f_Shows -.-> f_Rumors
  f_Rumors -.-> f_Meets
  f_Shows -.-> f_Meets
  f_HubView -.-> f_GarageSales
  f_SocialViews -.-> f_GarageSales
  f_CalendarView -.-> f_Rumors
  f_GoView -.-> f_HubView
  f_Meets -.-> f_Rumors
  f_HubView -.-> f_ShowDayView
  f_FleaMarket -.-> f_GarageSales
  f_Shows -.-> f_HubView
  f_Shows -.-> f_FleaMarket
  f_Shows -.-> f_GarageSales
```

**MEET-01** Weekly meets are trade night, park swap, trading circle, league night, trade-in night, and pack night.
- Direct: `Meets`, `HubView`, `GoView`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Charts`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `GoalsMarketViews`, `Haggling`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `InventoryView`, `Job`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `MarketCalls`, `Meetups`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `Packing`, `Panels`, `Plug`, `ProtectAnimation`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipShip`, `RipView`, `Rumors`, `SaleReceiptView`, `SeriesSchedule`, `Shorts`, `ShowDayView`, `Social`, `Storage`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vehicles`, `Vending`, `Vendors`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**MEET-02** Some meets need reputation or an invitation.
- Direct: `Meets`
- Uses: `EventResume`, `Haggling`, `LocalStores`, `Packing`, `Relationships`, `Rumors`, `StoreShift`, `StoreTrips`, `Vendors`, `Weather`. Hubs: `Balance`, `GameStore`, `Shows`, `Support`

**MEET-03** You can browse binders at a meet.
- Direct: `Meets`, `Shows`, `ShowDayView`, `Rumors`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cases`, `CoinFlipView`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `CreditCard`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Messages`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `RipView`, `Rivals`, `Sales`, `Shorts`, `ShowAutoplay`, `Showcase`, `ShowFloorStage`, `ShowGoodsRows`, `ShowSetupStage`, `ShowSummaryStage`, `ShowTableStage`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**MEET-04** Garage sales and estate sales show on the calendar.
- Direct: `GarageSales`, `CalendarView`
- Uses: `AppNav`, `Counterfeits`, `CreditCard`, `DetailViews`, `EventResume`, `FlipperViews`, `GameCalendar`, `Market`, `Packing`, `PriceCycle`, `Relationships`, `Rumors`, `Seasons`, `Social`, `StoreTrips`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Shows`, `Support`

**MEET-05** Early arrival finds better items.
- Direct: `GarageSales`
- Uses: `Counterfeits`, `EventResume`, `Market`, `Social`, `StoreTrips`, `Vendors`, `Weather`. Hubs: `Balance`, `GameStore`, `Shows`, `Support`

**MEET-06** Follower tips show hidden garage sales.
- Direct: `GarageSales`, `SocialViews`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `Counterfeits`, `DetailViews`, `EpisodeGiveaway`, `EpisodeGiveawayViews`, `EventResume`, `GameCalendar`, `Giveaway`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `InventoryView`, `LiveStream`, `Market`, `MarketCalls`, `QuotedPrice`, `RipShip`, `ShortsViews`, `Social`, `Sponsors`, `SponsorViews`, `StoreAttention`, `StoreTrips`, `StreamView`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**MEET-07** A weekend flea market lets you sell at a table or walk in.
- Direct: `FleaMarket`, `GoView`, `Meets`
- Uses: `AppNav`, `Camping`, `Cars`, `EventResume`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `LiveAuction`, `LivingCosts`, `LocalStores`, `Meetups`, `OpportunityView`, `Packing`, `Relationships`, `Rumors`, `StoreRunViews`, `StoreShift`, `StoreTrips`, `Travel`, `Upgrades`, `Vehicles`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`


## Vending and rented space

```mermaid
flowchart LR
  VEND0(["VEND-01..03"])
  VEND1(["VEND-04"])
  VEND2(["VEND-05..06"])
  f_RentalViews["RentalViews"]
  f_VendingViews["VendingViews"]
  f_RentedSpace["RentedSpace"]
  f_Vending["Vending"]
  VEND0 --> f_VendingViews
  VEND0 --> f_Vending
  VEND1 --> f_Vending
  VEND2 --> f_RentalViews
  VEND2 --> f_RentedSpace
  f_VendingViews -.-> f_Vending
  f_RentalViews -.-> f_RentedSpace
```

**VEND-01** You buy vending machines and place them at a gas station, laundromat, mall, or your store.
- Direct: `Vending`, `VendingViews`
- Uses: `Counterfeits`, `Demand`, `DetailViews`, `HubView`, `Market`, `Panels`, `PriceCycle`, `Relationships`, `Sales`, `Seasons`, `SetSections`, `Taxes`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**VEND-02** You visit, restock, price, and collect cash from each machine.
- Direct: `Vending`, `VendingViews`
- Uses: `Counterfeits`, `Demand`, `DetailViews`, `HubView`, `Market`, `Panels`, `PriceCycle`, `Relationships`, `Sales`, `Seasons`, `SetSections`, `Taxes`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**VEND-03** Machine add-ons are a card reader, a camera, and remote stock data.
- Direct: `Vending`, `VendingViews`
- Uses: `Counterfeits`, `Demand`, `DetailViews`, `HubView`, `Market`, `Panels`, `PriceCycle`, `Relationships`, `Sales`, `Seasons`, `SetSections`, `Taxes`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**VEND-04** Machines can jam or suffer a break-in. A host takes a share.
- Direct: `Vending`
- Uses: `Counterfeits`, `Demand`, `Market`, `PriceCycle`, `Relationships`, `Sales`, `Seasons`, `Taxes`. Hubs: `Balance`, `GameStore`, `Inventory`

**VEND-05** You rent a showcase at a game shop or a booth at the antique mall.
- Direct: `RentedSpace`, `RentalViews`
- Uses: `AppNav`, `CostViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `GameCalendar`, `LocalStores`, `PriceCycle`, `QuotedPrice`, `Sales`, `Seasons`, `ShopTies`, `StoreTrips`, `Travel`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**VEND-06** You stock and price items in rented space. Theft can occur.
- Direct: `RentedSpace`, `RentalViews`
- Uses: `AppNav`, `CostViews`, `Counterfeits`, `CreditCard`, `DetailViews`, `GameCalendar`, `LocalStores`, `PriceCycle`, `QuotedPrice`, `Sales`, `Seasons`, `ShopTies`, `StoreTrips`, `Travel`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`


## Own store: setup and premises

```mermaid
flowchart LR
  SSET0(["SSET-01, 07, 11"])
  SSET1(["SSET-02..03"])
  SSET2(["SSET-04"])
  SSET3(["SSET-05"])
  SSET4(["SSET-06"])
  SSET5(["SSET-08"])
  SSET6(["SSET-09"])
  SSET7(["SSET-10"])
  f_BusinessView["BusinessView"]
  f_CardStoreView["CardStoreView"]
  f_StoreGrowthViews["StoreGrowthViews"]
  f_CardStore["CardStore"]
  f_StoreBackRoom["StoreBackRoom"]
  f_StoreExpansion["StoreExpansion"]
  f_StoreHours["StoreHours"]
  f_StoreLease["StoreLease"]
  f_StoreOpening["StoreOpening"]
  f_StoreShift["StoreShift"]
  f_StoreUpgrades["StoreUpgrades"]
  SSET0 --> f_CardStoreView
  SSET0 --> f_CardStore
  SSET1 --> f_BusinessView
  SSET1 --> f_StoreOpening
  SSET2 --> f_CardStoreView
  SSET2 --> f_StoreLease
  SSET3 --> f_CardStore
  SSET3 --> f_StoreLease
  SSET4 --> f_CardStoreView
  SSET4 --> f_StoreHours
  SSET5 --> f_CardStoreView
  SSET5 --> f_CardStore
  SSET5 --> f_StoreBackRoom
  SSET5 --> f_StoreShift
  SSET5 --> f_StoreUpgrades
  SSET6 --> f_CardStoreView
  SSET6 --> f_CardStore
  SSET6 --> f_StoreUpgrades
  SSET7 --> f_StoreGrowthViews
  SSET7 --> f_StoreExpansion
  f_CardStoreView -.-> f_CardStore
  f_CardStoreView -.-> f_StoreLease
  f_BusinessView -.-> f_StoreOpening
  f_CardStoreView -.-> f_StoreHours
  f_CardStore -.-> f_StoreLease
  f_CardStore -.-> f_StoreHours
  f_StoreLease -.-> f_CardStore
  f_CardStore -.-> f_StoreBackRoom
  f_StoreUpgrades -.-> f_CardStore
  f_CardStore -.-> f_StoreUpgrades
  f_StoreBackRoom -.-> f_CardStore
  f_StoreHours -.-> f_CardStore
  f_BusinessView -.-> f_StoreHours
  f_CardStore -.-> f_StoreOpening
  f_StoreExpansion -.-> f_CardStore
  f_CardStoreView -.-> f_StoreOpening
  f_StoreOpening -.-> f_CardStore
  f_BusinessView -.-> f_CardStore
  f_CardStoreView -.-> f_BusinessView
  f_CardStoreView -.-> f_StoreGrowthViews
  f_CardStoreView -.-> f_StoreBackRoom
  f_StoreGrowthViews -.-> f_StoreExpansion
  f_CardStore -.-> f_StoreShift
  f_StoreShift -.-> f_CardStore
  f_StoreGrowthViews -.-> f_CardStore
  f_StoreShift -.-> f_StoreHours
  f_CardStoreView -.-> f_StoreShift
  f_StoreExpansion -.-> f_StoreLease
  f_StoreHours -.-> f_StoreShift
  f_BusinessView -.-> f_StoreLease
  f_StoreExpansion -.-> f_StoreBackRoom
  f_StoreLease -.-> f_StoreExpansion
  f_StoreUpgrades -.-> f_StoreHours
  f_StoreUpgrades -.-> f_StoreOpening
```

**SSET-01** You lease a store on a strip mall, main street, or mall.
- Direct: `CardStore`, `CardStoreView`
- Uses: `AppNav`, `Auras`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Collabs`, `ContactVisits`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `Distributor`, `EventResume`, `FloorRunner`, `GameCalendar`, `GradingBills`, `HubView`, `Inbox`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `MoveItems`, `Panels`, `Payments`, `Perks`, `PriceCycle`, `PsaBox`, `PullListBox`, `QuotedPrice`, `Quotes`, `Relationships`, `Sales`, `Seasons`, `SellGradeSheets`, `SetPoll`, `SetPollViews`, `SetSections`, `ShopTies`, `Showcase`, `ShowItemViews`, `Social`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEvents`, `StoreEventsBox`, `StoreExtras`, `StoreFloor`, `StoreGrowthViews`, `StoreHours`, `StoreLease`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vending`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SSET-02** Opening tasks include a license, an inspection, a point of sale, and a soft open.
- Direct: `StoreOpening`, `BusinessView`
- Uses: `AppNav`, `BusinessAccount`, `CardStore`, `DetailViews`, `DistributionLadder`, `HubView`, `InventoryView`, `QuotedPrice`, `StorageView`, `StoreBusiness`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreMarketing`, `StoreStaff`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SSET-03** You can take an investor and buy them out.
- Direct: `StoreOpening`, `BusinessView`
- Uses: `AppNav`, `BusinessAccount`, `CardStore`, `DetailViews`, `DistributionLadder`, `HubView`, `InventoryView`, `QuotedPrice`, `StorageView`, `StoreBusiness`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreMarketing`, `StoreStaff`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SSET-04** The lease has a term, renewal offers, negotiation, and a buyout.
- Direct: `StoreLease`, `CardStoreView`
- Uses: `AppNav`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `CardStore`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Collabs`, `CostViews`, `CounterEvents`, `CounterEventViews`, `DetailViews`, `Distributor`, `EventResume`, `FloorRunner`, `GameCalendar`, `HubView`, `Inbox`, `InventoryView`, `LocalStores`, `MoveItems`, `Panels`, `PullListBox`, `QuotedPrice`, `Quotes`, `SellGradeSheets`, `SetPollViews`, `SetSections`, `Showcase`, `ShowItemViews`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEventsBox`, `StoreExpansion`, `StoreExtras`, `StoreFloor`, `StoreGrowthViews`, `StoreHours`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**SSET-05** The store has monthly overhead.
- Direct: `StoreLease`, `CardStore`
- Uses: `Auras`, `BusinessAccount`, `Cases`, `ContactVisits`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `EventResume`, `FloorRunner`, `GradingBills`, `HubView`, `InfluencerCallouts`, `Influencers`, `Introductions`, `LocalStores`, `Payments`, `Perks`, `PriceCycle`, `PsaBox`, `Quotes`, `Relationships`, `Sales`, `Seasons`, `SetPoll`, `ShopTies`, `Showcase`, `Social`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEvents`, `StoreExpansion`, `StoreExtras`, `StoreFloor`, `StoreHours`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vending`, `Weather`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SSET-06** You set opening hours and plan closed days.
- Direct: `StoreHours`, `CardStoreView`
- Uses: `AppNav`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `CardStore`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Collabs`, `CostViews`, `CounterEvents`, `CounterEventViews`, `DetailViews`, `Distributor`, `EventResume`, `FloorRunner`, `GameCalendar`, `HubView`, `Inbox`, `InventoryView`, `MoveItems`, `Panels`, `PullListBox`, `QuotedPrice`, `Quotes`, `SellGradeSheets`, `SetPollViews`, `SetSections`, `Showcase`, `ShowItemViews`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEventsBox`, `StoreFloor`, `StoreGrowthViews`, `StoreLease`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**SSET-07** You buy fixtures, for example cases, play tables, cameras, a sign, and a point of sale.
- Direct: `CardStore`, `CardStoreView`
- Uses: `AppNav`, `Auras`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Collabs`, `ContactVisits`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `Distributor`, `EventResume`, `FloorRunner`, `GameCalendar`, `GradingBills`, `HubView`, `Inbox`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `MoveItems`, `Panels`, `Payments`, `Perks`, `PriceCycle`, `PsaBox`, `PullListBox`, `QuotedPrice`, `Quotes`, `Relationships`, `Sales`, `Seasons`, `SellGradeSheets`, `SetPoll`, `SetPollViews`, `SetSections`, `ShopTies`, `Showcase`, `ShowItemViews`, `Social`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEvents`, `StoreEventsBox`, `StoreExtras`, `StoreFloor`, `StoreGrowthViews`, `StoreHours`, `StoreLease`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vending`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SSET-08** Larger fixtures include a back room, vault, shipping desk, grading desk, and stream corner.
- Direct: `CardStore`, `StoreUpgrades`, `StoreBackRoom`, `StoreShift`, `CardStoreView`
- Uses: `AppNav`, `Auras`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Collabs`, `Condition`, `ContactVisits`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `Distributor`, `EventResume`, `FloorRunner`, `GameCalendar`, `GradingBills`, `HubView`, `Inbox`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `MoveItems`, `Panels`, `Payments`, `Perks`, `PriceCycle`, `PsaBox`, `PullListBox`, `QuotedPrice`, `Quotes`, `Relationships`, `Sales`, `Seasons`, `SellGradeSheets`, `SetPoll`, `SetPollViews`, `SetSections`, `ShopTies`, `Showcase`, `ShowItemViews`, `Social`, `Storage`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEvents`, `StoreEventsBox`, `StoreExtras`, `StoreFloor`, `StoreGrowthViews`, `StoreHours`, `StoreLease`, `StoreOpening`, `StorePricing`, `StoreStaff`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vending`, `Vendors`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SSET-09** Other fixtures include climate control, a snack bar, a trade kiosk, a prize wall, and a showcase.
- Direct: `CardStore`, `StoreUpgrades`, `CardStoreView`
- Uses: `AppNav`, `Auras`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Collabs`, `ContactVisits`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `Distributor`, `EventResume`, `FloorRunner`, `GameCalendar`, `GradingBills`, `HubView`, `Inbox`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `MoveItems`, `Panels`, `Payments`, `Perks`, `PriceCycle`, `PsaBox`, `PullListBox`, `QuotedPrice`, `Quotes`, `Relationships`, `Sales`, `Seasons`, `SellGradeSheets`, `SetPoll`, `SetPollViews`, `SetSections`, `ShopTies`, `Showcase`, `ShowItemViews`, `Social`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEvents`, `StoreEventsBox`, `StoreExtras`, `StoreFloor`, `StoreGrowthViews`, `StoreHours`, `StoreLease`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vending`, `Vendors`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SSET-10** You can move to a bigger unit.
- Direct: `StoreExpansion`, `StoreGrowthViews`
- Uses: `BusinessAccount`, `CardStore`, `DetailViews`, `Panels`, `StoreBackRoom`, `StoreBuying`, `StoreConsignment`, `StoreCredit`, `StoreExtras`, `StoreLease`, `StorePricing`, `StoreSealedBuylist`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SSET-11** You can close the store.
- Direct: `CardStore`, `CardStoreView`
- Uses: `AppNav`, `Auras`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Collabs`, `ContactVisits`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `Distributor`, `EventResume`, `FloorRunner`, `GameCalendar`, `GradingBills`, `HubView`, `Inbox`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `MoveItems`, `Panels`, `Payments`, `Perks`, `PriceCycle`, `PsaBox`, `PullListBox`, `QuotedPrice`, `Quotes`, `Relationships`, `Sales`, `Seasons`, `SellGradeSheets`, `SetPoll`, `SetPollViews`, `SetSections`, `ShopTies`, `Showcase`, `ShowItemViews`, `Social`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEvents`, `StoreEventsBox`, `StoreExtras`, `StoreFloor`, `StoreGrowthViews`, `StoreHours`, `StoreLease`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vending`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Own store: stock and sales

```mermaid
flowchart LR
  SSTOCK0(["SSTOCK-01"])
  SSTOCK1(["SSTOCK-02"])
  SSTOCK2(["SSTOCK-03, 14"])
  SSTOCK3(["SSTOCK-04"])
  SSTOCK4(["SSTOCK-05"])
  SSTOCK5(["SSTOCK-06"])
  SSTOCK6(["SSTOCK-07"])
  SSTOCK7(["SSTOCK-08"])
  SSTOCK8(["SSTOCK-09"])
  SSTOCK9(["SSTOCK-10"])
  SSTOCK10(["SSTOCK-11"])
  SSTOCK11(["SSTOCK-12"])
  SSTOCK12(["SSTOCK-13"])
  SSTOCK13(["SSTOCK-15"])
  SSTOCK14(["SSTOCK-16"])
  f_SuppliesViews["SuppliesViews"]
  f_BackRoomView["BackRoomView"]
  f_CardStoreView["CardStoreView"]
  f_PullListBox["PullListBox"]
  f_StoreGrowthViews["StoreGrowthViews"]
  f_StoreShelfControls["StoreShelfControls"]
  f_SetPollViews["SetPollViews"]
  f_StoreShelfViews["StoreShelfViews"]
  f_CardStore["CardStore"]
  f_ContactFavors["ContactFavors"]
  f_FloorRunner["FloorRunner"]
  f_PullBoxes["PullBoxes"]
  f_SetPoll["SetPoll"]
  f_Shows["Shows"]
  f_StoreBackRoom["StoreBackRoom"]
  f_StoreBusiness["StoreBusiness"]
  f_StoreBuying["StoreBuying"]
  f_StoreConsignment["StoreConsignment"]
  f_StoreCredit["StoreCredit"]
  f_StoreExtras["StoreExtras"]
  f_StoreLoans["StoreLoans"]
  f_StorePricing["StorePricing"]
  f_StoreSealedBuylist["StoreSealedBuylist"]
  f_StoreShift["StoreShift"]
  f_Supplies["Supplies"]
  SSTOCK0 --> f_CardStoreView
  SSTOCK0 --> f_CardStore
  SSTOCK1 --> f_StoreShelfViews
  SSTOCK2 --> f_CardStoreView
  SSTOCK2 --> f_StoreShelfControls
  SSTOCK2 --> f_StorePricing
  SSTOCK3 --> f_BackRoomView
  SSTOCK3 --> f_StoreBackRoom
  SSTOCK4 --> f_CardStoreView
  SSTOCK4 --> f_FloorRunner
  SSTOCK5 --> f_CardStoreView
  SSTOCK5 --> f_Shows
  SSTOCK5 --> f_StoreShift
  SSTOCK6 --> f_StoreBusiness
  SSTOCK7 --> f_PullListBox
  SSTOCK7 --> f_PullBoxes
  SSTOCK8 --> f_CardStoreView
  SSTOCK8 --> f_Shows
  SSTOCK8 --> f_StoreBuying
  SSTOCK9 --> f_StoreGrowthViews
  SSTOCK9 --> f_StoreBuying
  SSTOCK9 --> f_StoreCredit
  SSTOCK9 --> f_StoreExtras
  SSTOCK10 --> f_StoreGrowthViews
  SSTOCK10 --> f_StoreSealedBuylist
  SSTOCK11 --> f_StoreGrowthViews
  SSTOCK11 --> f_StoreConsignment
  SSTOCK11 --> f_StoreExtras
  SSTOCK12 --> f_SuppliesViews
  SSTOCK12 --> f_CardStore
  SSTOCK12 --> f_Supplies
  SSTOCK13 --> f_SetPollViews
  SSTOCK13 --> f_SetPoll
  SSTOCK14 --> f_ContactFavors
  SSTOCK14 --> f_StoreLoans
  f_CardStoreView -.-> f_CardStore
  f_StorePricing -.-> f_CardStore
  f_SuppliesViews -.-> f_Supplies
  f_StoreBusiness -.-> f_CardStore
  f_SetPollViews -.-> f_SetPoll
  f_StoreGrowthViews -.-> f_StoreExtras
  f_CardStore -.-> f_StoreBusiness
  f_CardStoreView -.-> f_StoreBuying
  f_StoreConsignment -.-> f_StoreExtras
  f_CardStoreView -.-> f_StorePricing
  f_Shows -.-> f_CardStore
  f_Shows -.-> f_Supplies
  f_FloorRunner -.-> f_CardStore
  f_BackRoomView -.-> f_CardStore
  f_CardStore -.-> f_StoreBackRoom
  f_StoreCredit -.-> f_StoreExtras
  f_StoreShelfViews -.-> f_CardStore
  f_StoreBackRoom -.-> f_CardStore
  f_PullListBox -.-> f_PullBoxes
  f_StoreShelfControls -.-> f_StorePricing
  f_CardStore -.-> f_FloorRunner
  f_StoreConsignment -.-> f_CardStore
  f_StoreSealedBuylist -.-> f_StoreExtras
  f_BackRoomView -.-> f_StoreBackRoom
  f_PullBoxes -.-> f_CardStore
  f_SetPoll -.-> f_CardStore
  f_CardStore -.-> f_StoreConsignment
  f_PullBoxes -.-> f_StoreBusiness
  f_CardStoreView -.-> f_StoreGrowthViews
  f_CardStoreView -.-> f_FloorRunner
  f_CardStoreView -.-> f_StoreBackRoom
  f_CardStore -.-> f_StoreBuying
  f_CardStore -.-> f_StorePricing
  f_CardStore -.-> f_StoreShift
  f_StoreBuying -.-> f_CardStore
  f_StoreShift -.-> f_CardStore
  f_StoreShift -.-> f_StoreBusiness
  f_StoreGrowthViews -.-> f_CardStore
  f_StoreGrowthViews -.-> f_StoreCredit
  f_SetPollViews -.-> f_StoreShelfViews
```

The diagram omits 46 weaker dependencies.

**SSTOCK-01** A store has singles cases, a sealed shelf, and a pack display.
- Direct: `CardStore`, `CardStoreView`
- Uses: `AppNav`, `Auras`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Collabs`, `ContactVisits`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `Distributor`, `EventResume`, `FloorRunner`, `GameCalendar`, `GradingBills`, `HubView`, `Inbox`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `MoveItems`, `Panels`, `Payments`, `Perks`, `PriceCycle`, `PsaBox`, `PullListBox`, `QuotedPrice`, `Quotes`, `Relationships`, `Sales`, `Seasons`, `SellGradeSheets`, `SetPoll`, `SetPollViews`, `SetSections`, `ShopTies`, `Showcase`, `ShowItemViews`, `Social`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEvents`, `StoreEventsBox`, `StoreExtras`, `StoreFloor`, `StoreGrowthViews`, `StoreHours`, `StoreLease`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vending`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SSTOCK-02** A shelf picture shows the stock by set.
- Direct: `StoreShelfViews`
- Uses: `CardStore`, `Cases`, `CaseSplit`, `InventoryView`, `StoreConsignment`, `StorePricing`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SSTOCK-03** You set prices for singles, slabs, sealed product, and packs.
- Direct: `StorePricing`, `CardStoreView`, `StoreShelfControls`
- Uses: `AppNav`, `AuctionBuying`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `CardStore`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Collabs`, `Condition`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `DetailViews`, `Distributor`, `EventResume`, `Flippers`, `FloorRunner`, `GameCalendar`, `HubView`, `Inbox`, `InventoryView`, `MoveItems`, `Panels`, `PullListBox`, `QuotedPrice`, `Quotes`, `Relationships`, `SellGradeSheets`, `SetPollViews`, `SetSections`, `Showcase`, `ShowItemViews`, `Social`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEventsBox`, `StoreFloor`, `StoreGrowthViews`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreShift`, `StoreStaff`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SSTOCK-04** The back room holds extra stock.
- Direct: `StoreBackRoom`, `BackRoomView`
- Uses: `CardStore`, `Cases`, `Condition`, `Counterfeits`, `DetailViews`, `InventoryView`, `Storage`, `StorageView`, `StoreBusiness`, `StoreTrips`, `Travel`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SSTOCK-05** A floor runner refills the shelves.
- Direct: `FloorRunner`, `CardStoreView`
- Uses: `AppNav`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `CardStore`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Collabs`, `CostViews`, `CounterEventViews`, `Counterfeits`, `DetailViews`, `Distributor`, `EventResume`, `GameCalendar`, `HubView`, `Inbox`, `InventoryView`, `MoveItems`, `Panels`, `PullListBox`, `QuotedPrice`, `Quotes`, `SellGradeSheets`, `SetPollViews`, `SetSections`, `Showcase`, `ShowItemViews`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEventsBox`, `StoreFloor`, `StoreGrowthViews`, `StoreHours`, `StoreLease`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**SSTOCK-06** You work a counter shift and lock up.
- Direct: `StoreShift`, `Shows`, `CardStoreView`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessAccountViews`, `BusinessName`, `BusinessView`, `Callouts`, `CardStore`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `DetailViews`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `Inbox`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `MoveItems`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `PullListBox`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `SellGradeSheets`, `SetPollViews`, `SetSections`, `Shorts`, `Showcase`, `ShowItemViews`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreContacts`, `StoreEventsBox`, `StoreFloor`, `StoreGrowthViews`, `StoreHours`, `StoreLease`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreStaff`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SSTOCK-07** Customer types are kids and parents, players, collectors, investors, and casual buyers.
- Direct: `StoreBusiness`
- Uses: `Auras`, `BusinessAccount`, `CardStore`, `CounterEvents`, `CreatorEconomy`, `PullBoxes`, `Social`, `StoreAttention`, `StoreConsignment`, `StoreEvents`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreMarketing`, `StoreOpening`, `StorePricing`, `StoreStaff`. Hubs: `Balance`, `GameStore`, `Inventory`

**SSTOCK-08** Regulars have pull lists with a discount.
- Direct: `PullBoxes`, `PullListBox`
- Uses: `CardStore`, `CounterEvents`, `Counterfeits`, `DetailViews`, `GameCalendar`, `LocalStores`, `PrintRuns`, `Quotes`, `Relationships`, `StoreBusiness`, `StorePricing`, `StoreShift`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SSTOCK-09** You buy from walk-in sellers with a buylist.
- Direct: `StoreBuying`, `CardStoreView`, `Shows`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessAccountViews`, `BusinessName`, `BusinessView`, `Callouts`, `CardStore`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `DetailViews`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `Inbox`, `InfluencerAmbient`, `Influencers`, `InventoryView`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `MoveItems`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Panels`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `PullListBox`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `SellGradeSheets`, `SetPollViews`, `SetSections`, `Shorts`, `Showcase`, `ShowItemViews`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBusiness`, `StoreConsignment`, `StoreContacts`, `StoreEventsBox`, `StoreExtras`, `StoreFloor`, `StoreGrowthViews`, `StoreHours`, `StoreLease`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreSealedBuylist`, `StoreShift`, `StoreStaff`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SSTOCK-10** You give store credit, and it expires.
- Direct: `StoreBuying`, `StoreCredit`, `StoreExtras`, `StoreGrowthViews`
- Uses: `BusinessAccount`, `CardStore`, `Condition`, `Counterfeits`, `DetailViews`, `Haggling`, `Panels`, `StoreConsignment`, `StoreExpansion`, `StorePricing`, `StoreSealedBuylist`, `Taxes`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SSTOCK-11** You buy sealed product with a sealed buylist.
- Direct: `StoreSealedBuylist`, `StoreGrowthViews`
- Uses: `BusinessAccount`, `CardStore`, `Counterfeits`, `DetailViews`, `Panels`, `StoreBuying`, `StoreConsignment`, `StoreCredit`, `StoreExpansion`, `StoreExtras`, `StorePricing`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SSTOCK-12** You take consignment from customers.
- Direct: `StoreConsignment`, `StoreExtras`, `StoreGrowthViews`
- Uses: `BusinessAccount`, `CardStore`, `DetailViews`, `Panels`, `Sales`, `StoreBuying`, `StoreCredit`, `StoreExpansion`, `StorePricing`, `StoreSealedBuylist`, `Taxes`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**SSTOCK-13** You sell accessories.
- Direct: `Supplies`, `SuppliesViews`, `CardStore`
- Uses: `Auras`, `BusinessAccount`, `Cases`, `ContactVisits`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `EventResume`, `FloorRunner`, `GradingBills`, `HubView`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Packing`, `Payments`, `Perks`, `PriceCycle`, `PsaBox`, `Quotes`, `Relationships`, `Sales`, `Seasons`, `SetPoll`, `ShopTies`, `Showcase`, `Social`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEvents`, `StoreExtras`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `Taxes`, `Travel`, `Upgrades`, `Vending`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SSTOCK-14** You list store items online. A store website sells the shelf.
- Direct: `StorePricing`, `CardStoreView`, `StoreShelfControls`
- Uses: `AppNav`, `AuctionBuying`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `CardStore`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Collabs`, `Condition`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `DetailViews`, `Distributor`, `EventResume`, `Flippers`, `FloorRunner`, `GameCalendar`, `HubView`, `Inbox`, `InventoryView`, `MoveItems`, `Panels`, `PullListBox`, `QuotedPrice`, `Quotes`, `Relationships`, `SellGradeSheets`, `SetPollViews`, `SetSections`, `Showcase`, `ShowItemViews`, `Social`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEventsBox`, `StoreFloor`, `StoreGrowthViews`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreShift`, `StoreStaff`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SSTOCK-15** A set poll shows what customers want. Customers also ask for products.
- Direct: `SetPoll`, `SetPollViews`
- Uses: `AppNav`, `CardStore`, `CaseSplit`, `DetailViews`, `MoveItems`, `MoveViews`, `Placement`, `StoreBusiness`, `StoreOpening`, `StorePricing`, `StoreShelfViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SSTOCK-16** You can lend stock for a contact's visit.
- Direct: `StoreLoans`, `ContactFavors`
- Uses: `CardStore`, `ContactWants`, `CounterEvents`, `LocalStores`, `Pokedex`, `Relationships`, `Sales`, `Showcase`, `Social`, `Storage`, `StoreBackRoom`, `Travel`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Own store: counter events

```mermaid
flowchart LR
  COUNTER0(["COUNTER-01..03"])
  COUNTER1(["COUNTER-04"])
  f_CounterEvents["CounterEvents"]
  f_CounterScenes["CounterScenes"]
  f_CounterEventViews["CounterEventViews"]
  COUNTER0 --> f_CounterEvents
  COUNTER0 --> f_CounterEventViews
  COUNTER1 --> f_CounterEvents
  COUNTER1 --> f_CounterScenes
  COUNTER1 --> f_CounterEventViews
  f_CounterEventViews -.-> f_CounterEvents
  f_CounterScenes -.-> f_CounterEvents
  f_CounterEventViews -.-> f_CounterScenes
  f_CounterEvents -.-> f_CounterScenes
```

**COUNTER-01** Visitors need gifts, ask you to rip a pack, or return items.
- Direct: `CounterEvents`, `CounterEventViews`
- Uses: `AskContactSheet`, `BusinessAccount`, `CardStore`, `ConditionViews`, `ContactAsks`, `Counterfeits`, `CounterScenes`, `DetailViews`, `GoodsDetailSheet`, `Haggling`, `InventoryView`, `Payments`, `PullBoxes`, `QuotedPrice`, `Relationships`, `SetSections`, `Showcase`, `ShowGoodsDetail`, `ShowItemViews`, `StoreBusiness`, `StoreBuying`, `StorePricing`, `Taxes`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**COUNTER-02** You take special orders, and holds with a deposit.
- Direct: `CounterEvents`, `CounterEventViews`
- Uses: `AskContactSheet`, `BusinessAccount`, `CardStore`, `ConditionViews`, `ContactAsks`, `Counterfeits`, `CounterScenes`, `DetailViews`, `GoodsDetailSheet`, `Haggling`, `InventoryView`, `Payments`, `PullBoxes`, `QuotedPrice`, `Relationships`, `SetSections`, `Showcase`, `ShowGoodsDetail`, `ShowItemViews`, `StoreBusiness`, `StoreBuying`, `StorePricing`, `Taxes`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**COUNTER-03** You handle shoplifters, price checks, trade-ups, and trade-ins.
- Direct: `CounterEvents`, `CounterEventViews`
- Uses: `AskContactSheet`, `BusinessAccount`, `CardStore`, `ConditionViews`, `ContactAsks`, `Counterfeits`, `CounterScenes`, `DetailViews`, `GoodsDetailSheet`, `Haggling`, `InventoryView`, `Payments`, `PullBoxes`, `QuotedPrice`, `Relationships`, `SetSections`, `Showcase`, `ShowGoodsDetail`, `ShowItemViews`, `StoreBusiness`, `StoreBuying`, `StorePricing`, `Taxes`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**COUNTER-04** Counter scenes need a choice, for example a scalper, a slab swap, or a possible fake.
- Direct: `CounterScenes`, `CounterEvents`, `CounterEventViews`
- Uses: `AskContactSheet`, `BusinessAccount`, `CardStore`, `ConditionViews`, `ContactAsks`, `ContactWants`, `Counterfeits`, `DetailViews`, `GoodsDetailSheet`, `Haggling`, `InventoryView`, `Payments`, `PullBoxes`, `QuotedPrice`, `Relationships`, `SetSections`, `Showcase`, `ShowGoodsDetail`, `ShowItemViews`, `StoreBusiness`, `StoreBuying`, `StorePricing`, `Taxes`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Own store: business

```mermaid
flowchart LR
  SBIZ0(["SBIZ-01..02"])
  SBIZ1(["SBIZ-03..06"])
  SBIZ2(["SBIZ-07"])
  SBIZ3(["SBIZ-08"])
  SBIZ4(["SBIZ-09"])
  SBIZ5(["SBIZ-10"])
  SBIZ6(["SBIZ-11..13"])
  SBIZ7(["SBIZ-14"])
  SBIZ8(["SBIZ-15"])
  SBIZ9(["SBIZ-16"])
  f_BusinessAccountViews["BusinessAccountViews"]
  f_BusinessView["BusinessView"]
  f_CardStoreView["CardStoreView"]
  f_SettingsView["SettingsView"]
  f_StoreEventsBox["StoreEventsBox"]
  f_BusinessAccount["BusinessAccount"]
  f_BusinessName["BusinessName"]
  f_StoreBusiness["StoreBusiness"]
  f_StoreEvents["StoreEvents"]
  f_StoreFloor["StoreFloor"]
  f_StoreHours["StoreHours"]
  f_StoreLease["StoreLease"]
  f_StoreMarketing["StoreMarketing"]
  f_StoreStaff["StoreStaff"]
  SBIZ0 --> f_BusinessAccountViews
  SBIZ0 --> f_BusinessAccount
  SBIZ1 --> f_BusinessView
  SBIZ1 --> f_StoreBusiness
  SBIZ2 --> f_BusinessView
  SBIZ2 --> f_StoreMarketing
  SBIZ3 --> f_BusinessView
  SBIZ3 --> f_CardStoreView
  SBIZ3 --> f_StoreHours
  SBIZ3 --> f_StoreStaff
  SBIZ4 --> f_StoreStaff
  SBIZ5 --> f_BusinessView
  SBIZ5 --> f_StoreStaff
  SBIZ6 --> f_BusinessView
  SBIZ6 --> f_StoreFloor
  SBIZ7 --> f_BusinessView
  SBIZ7 --> f_StoreFloor
  SBIZ7 --> f_StoreLease
  SBIZ8 --> f_StoreEventsBox
  SBIZ8 --> f_StoreEvents
  SBIZ9 --> f_SettingsView
  SBIZ9 --> f_BusinessName
  f_CardStoreView -.-> f_StoreLease
  f_BusinessView -.-> f_StoreStaff
  f_BusinessView -.-> f_StoreMarketing
  f_StoreEventsBox -.-> f_StoreEvents
  f_BusinessView -.-> f_StoreBusiness
  f_CardStoreView -.-> f_StoreHours
  f_StoreFloor -.-> f_StoreBusiness
  f_BusinessView -.-> f_StoreFloor
  f_BusinessAccountViews -.-> f_BusinessAccount
  f_StoreMarketing -.-> f_StoreBusiness
  f_StoreBusiness -.-> f_StoreMarketing
  f_StoreHours -.-> f_StoreStaff
  f_BusinessView -.-> f_StoreHours
  f_StoreStaff -.-> f_StoreBusiness
  f_CardStoreView -.-> f_BusinessView
  f_StoreBusiness -.-> f_StoreFloor
  f_StoreBusiness -.-> f_StoreLease
  f_StoreHours -.-> f_StoreBusiness
  f_CardStoreView -.-> f_StoreFloor
  f_SettingsView -.-> f_BusinessName
  f_StoreBusiness -.-> f_StoreStaff
  f_BusinessView -.-> f_BusinessAccount
  f_CardStoreView -.-> f_BusinessAccount
  f_StoreMarketing -.-> f_BusinessAccount
  f_StoreStaff -.-> f_StoreHours
  f_CardStoreView -.-> f_BusinessAccountViews
  f_CardStoreView -.-> f_StoreBusiness
  f_CardStoreView -.-> f_StoreStaff
  f_BusinessAccount -.-> f_StoreLease
  f_StoreBusiness -.-> f_StoreEvents
  f_StoreEvents -.-> f_StoreFloor
  f_StoreEvents -.-> f_StoreStaff
  f_StoreFloor -.-> f_BusinessAccount
  f_BusinessAccountViews -.-> f_StoreStaff
  f_BusinessView -.-> f_StoreLease
  f_CardStoreView -.-> f_StoreEventsBox
  f_BusinessAccount -.-> f_StoreHours
  f_BusinessAccount -.-> f_StoreStaff
  f_StoreBusiness -.-> f_BusinessAccount
  f_StoreBusiness -.-> f_StoreHours
```

The diagram omits 4 weaker dependencies.

**SBIZ-01** A separate business account holds store money.
- Direct: `BusinessAccount`, `BusinessAccountViews`
- Uses: `AppNav`, `Bills`, `CardStore`, `Counterfeits`, `CreditCard`, `Debt`, `DetailViews`, `DistributionLadder`, `Panels`, `RipSettings`, `StoreBuying`, `StoreHours`, `StoreLease`, `StoreRunViews`, `StoreStaff`, `Taxes`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SBIZ-02** You move money between accounts and pay yourself.
- Direct: `BusinessAccount`, `BusinessAccountViews`
- Uses: `AppNav`, `Bills`, `CardStore`, `Counterfeits`, `CreditCard`, `Debt`, `DetailViews`, `DistributionLadder`, `Panels`, `RipSettings`, `StoreBuying`, `StoreHours`, `StoreLease`, `StoreRunViews`, `StoreStaff`, `Taxes`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SBIZ-03** A dashboard shows results for 7 and 28 days, reviews, and a cash forecast.
- Direct: `BusinessView`, `StoreBusiness`
- Uses: `AppNav`, `Auras`, `BusinessAccount`, `CardStore`, `CounterEvents`, `CreatorEconomy`, `DetailViews`, `DistributionLadder`, `HubView`, `InventoryView`, `PullBoxes`, `QuotedPrice`, `Social`, `StorageView`, `StoreAttention`, `StoreConsignment`, `StoreEvents`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreMarketing`, `StoreOpening`, `StorePricing`, `StoreStaff`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SBIZ-04** The store gets XP and levels.
- Direct: `StoreBusiness`, `BusinessView`
- Uses: `AppNav`, `Auras`, `BusinessAccount`, `CardStore`, `CounterEvents`, `CreatorEconomy`, `DetailViews`, `DistributionLadder`, `HubView`, `InventoryView`, `PullBoxes`, `QuotedPrice`, `Social`, `StorageView`, `StoreAttention`, `StoreConsignment`, `StoreEvents`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreMarketing`, `StoreOpening`, `StorePricing`, `StoreStaff`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SBIZ-05** A month review gives a grade.
- Direct: `StoreBusiness`, `BusinessView`
- Uses: `AppNav`, `Auras`, `BusinessAccount`, `CardStore`, `CounterEvents`, `CreatorEconomy`, `DetailViews`, `DistributionLadder`, `HubView`, `InventoryView`, `PullBoxes`, `QuotedPrice`, `Social`, `StorageView`, `StoreAttention`, `StoreConsignment`, `StoreEvents`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreMarketing`, `StoreOpening`, `StorePricing`, `StoreStaff`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SBIZ-06** Customers write reviews.
- Direct: `StoreBusiness`, `BusinessView`
- Uses: `AppNav`, `Auras`, `BusinessAccount`, `CardStore`, `CounterEvents`, `CreatorEconomy`, `DetailViews`, `DistributionLadder`, `HubView`, `InventoryView`, `PullBoxes`, `QuotedPrice`, `Social`, `StorageView`, `StoreAttention`, `StoreConsignment`, `StoreEvents`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreMarketing`, `StoreOpening`, `StorePricing`, `StoreStaff`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SBIZ-07** Marketing channels include flyers, ads, maps, school, window, pizza, and loyalty.
- Direct: `StoreMarketing`, `BusinessView`
- Uses: `AppNav`, `BusinessAccount`, `CardStore`, `DetailViews`, `DistributionLadder`, `HubView`, `InventoryView`, `QuotedPrice`, `Social`, `StorageView`, `StoreBusiness`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreStaff`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SBIZ-08** You hire clerks and managers, set schedules, give raises, and fire staff.
- Direct: `StoreStaff`, `StoreHours`, `BusinessView`, `CardStoreView`
- Uses: `AppNav`, `BusinessAccount`, `BusinessAccountViews`, `CardStore`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Collabs`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `DetailViews`, `DistributionLadder`, `Distributor`, `EventResume`, `FloorRunner`, `GameCalendar`, `HubView`, `Inbox`, `InventoryView`, `Market`, `MoveItems`, `Panels`, `PullListBox`, `QuotedPrice`, `Quotes`, `SellGradeSheets`, `SetPollViews`, `SetSections`, `Showcase`, `ShowItemViews`, `Sponsors`, `Storage`, `StorageView`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEventsBox`, `StoreFloor`, `StoreGrowthViews`, `StoreLease`, `StoreMarketing`, `StoreOpening`, `StorePricing`, `StoreShift`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**SBIZ-09** Staff have traits and morale. Staff can steal.
- Direct: `StoreStaff`
- Uses: `BusinessAccount`, `CardStore`, `CounterEvents`, `Counterfeits`, `Market`, `Sponsors`, `StoreBusiness`, `StoreHours`. Hubs: `Balance`, `GameStore`, `Inventory`, `Support`

**SBIZ-10** You count stock to find missing items.
- Direct: `StoreStaff`, `BusinessView`
- Uses: `AppNav`, `BusinessAccount`, `CardStore`, `CounterEvents`, `Counterfeits`, `DetailViews`, `DistributionLadder`, `HubView`, `InventoryView`, `Market`, `QuotedPrice`, `Sponsors`, `StorageView`, `StoreBusiness`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreMarketing`, `StoreOpening`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SBIZ-11** A morning decision can occur, for example a news crew or a roof leak.
- Direct: `StoreFloor`, `BusinessView`
- Uses: `AppNav`, `BusinessAccount`, `CardStore`, `DetailViews`, `DistributionLadder`, `HubView`, `InventoryView`, `QuotedPrice`, `StorageView`, `StoreBusiness`, `StoreHours`, `StoreLease`, `StoreMarketing`, `StoreOpening`, `StorePricing`, `StoreStaff`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SBIZ-12** Floor layouts are impulse rack, slabs in front, and play area in view.
- Direct: `StoreFloor`, `BusinessView`
- Uses: `AppNav`, `BusinessAccount`, `CardStore`, `DetailViews`, `DistributionLadder`, `HubView`, `InventoryView`, `QuotedPrice`, `StorageView`, `StoreBusiness`, `StoreHours`, `StoreLease`, `StoreMarketing`, `StoreOpening`, `StorePricing`, `StoreStaff`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SBIZ-13** You mark down dead stock.
- Direct: `StoreFloor`, `BusinessView`
- Uses: `AppNav`, `BusinessAccount`, `CardStore`, `DetailViews`, `DistributionLadder`, `HubView`, `InventoryView`, `QuotedPrice`, `StorageView`, `StoreBusiness`, `StoreHours`, `StoreLease`, `StoreMarketing`, `StoreOpening`, `StorePricing`, `StoreStaff`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SBIZ-14** Rivals start price wars, event clashes, or new shops.
- Direct: `StoreLease`, `StoreFloor`, `BusinessView`
- Uses: `AppNav`, `BusinessAccount`, `CardStore`, `CounterEvents`, `DetailViews`, `DistributionLadder`, `HubView`, `InventoryView`, `LocalStores`, `QuotedPrice`, `StorageView`, `StoreBusiness`, `StoreExpansion`, `StoreExtras`, `StoreHours`, `StoreMarketing`, `StoreOpening`, `StorePricing`, `StoreStaff`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SBIZ-15** You run league nights and tournaments with fees and prize packs.
- Direct: `StoreEvents`, `StoreEventsBox`
- Uses: `BusinessAccount`, `CardStore`, `Counterfeits`, `DetailViews`, `DistributionLadder`, `Losses`, `Relationships`, `ShopTies`, `StoreAttention`, `StoreBuying`, `StoreConsignment`, `StoreExtras`, `StoreFloor`, `StoreStaff`, `StoreUpgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**SBIZ-16** The store has a business name. A buyer can take a business card.
- Direct: `BusinessName`, `SettingsView`
- Uses: `AppNav`, `GameCalendar`, `RipSettings`, `Supplies`, `Upgrades`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`


## Social media

```mermaid
flowchart LR
  SOCIAL0(["SOCIAL-01, 04..05"])
  SOCIAL1(["SOCIAL-02..03"])
  SOCIAL2(["SOCIAL-06"])
  SOCIAL3(["SOCIAL-07"])
  f_Giveaway["Giveaway"]
  f_Social["Social"]
  f_StoreAttention["StoreAttention"]
  f_SocialViews["SocialViews"]
  SOCIAL0 --> f_Social
  SOCIAL0 --> f_SocialViews
  SOCIAL1 --> f_Social
  SOCIAL1 --> f_StoreAttention
  SOCIAL1 --> f_SocialViews
  SOCIAL2 --> f_Social
  SOCIAL3 --> f_Giveaway
  SOCIAL3 --> f_SocialViews
  f_SocialViews -.-> f_Social
  f_SocialViews -.-> f_Giveaway
  f_Giveaway -.-> f_Social
  f_Social -.-> f_StoreAttention
  f_Giveaway -.-> f_SocialViews
  f_Social -.-> f_Giveaway
  f_SocialViews -.-> f_StoreAttention
```

**SOCIAL-01** You create a social account. Social media is optional.
- Direct: `Social`, `SocialViews`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `DetailViews`, `EpisodeGiveaway`, `EpisodeGiveawayViews`, `GameCalendar`, `GarageSales`, `Giveaway`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `Introductions`, `InventoryView`, `LiveStream`, `MarketCalls`, `PriceCycle`, `QuotedPrice`, `RipShip`, `Shorts`, `ShortsViews`, `Sponsors`, `SponsorViews`, `StoreAttention`, `StreamView`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**SOCIAL-02** Post types are pull reveal, collection flex, hot take, for sale, show promo, and store event.
- Direct: `Social`, `SocialViews`, `StoreAttention`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `CardStore`, `DetailViews`, `EpisodeGiveaway`, `EpisodeGiveawayViews`, `GameCalendar`, `GarageSales`, `Giveaway`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `Introductions`, `InventoryView`, `LiveStream`, `MarketCalls`, `PriceCycle`, `QuotedPrice`, `Relationships`, `RipShip`, `Shorts`, `ShortsViews`, `Sponsors`, `SponsorViews`, `StoreBusiness`, `StoreEvents`, `StoreHours`, `StoreOpening`, `StreamView`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**SOCIAL-03** Posts bring views, followers, and sales. A post can go viral.
- Direct: `Social`, `SocialViews`, `StoreAttention`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `CardStore`, `DetailViews`, `EpisodeGiveaway`, `EpisodeGiveawayViews`, `GameCalendar`, `GarageSales`, `Giveaway`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `Introductions`, `InventoryView`, `LiveStream`, `MarketCalls`, `PriceCycle`, `QuotedPrice`, `Relationships`, `RipShip`, `Shorts`, `ShortsViews`, `Sponsors`, `SponsorViews`, `StoreBusiness`, `StoreEvents`, `StoreHours`, `StoreOpening`, `StreamView`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**SOCIAL-04** Follower tiers unlock features.
- Direct: `Social`, `SocialViews`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `DetailViews`, `EpisodeGiveaway`, `EpisodeGiveawayViews`, `GameCalendar`, `GarageSales`, `Giveaway`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `Introductions`, `InventoryView`, `LiveStream`, `MarketCalls`, `PriceCycle`, `QuotedPrice`, `RipShip`, `Shorts`, `ShortsViews`, `Sponsors`, `SponsorViews`, `StoreAttention`, `StreamView`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**SOCIAL-05** You can buy analytics for likes, reach, burnout, and authenticity.
- Direct: `Social`, `SocialViews`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `DetailViews`, `EpisodeGiveaway`, `EpisodeGiveawayViews`, `GameCalendar`, `GarageSales`, `Giveaway`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `Introductions`, `InventoryView`, `LiveStream`, `MarketCalls`, `PriceCycle`, `QuotedPrice`, `RipShip`, `Shorts`, `ShortsViews`, `Sponsors`, `SponsorViews`, `StoreAttention`, `StreamView`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**SOCIAL-06** Burnout and lost authenticity lower reach.
- Direct: `Social`
- Uses: `Callouts`, `Giveaway`, `InfluencerCallouts`, `Influencers`, `Introductions`, `PriceCycle`, `Shorts`, `Sponsors`, `StoreAttention`, `Upgrades`. Hubs: `Balance`, `GameStore`, `Inventory`, `Shows`, `Support`

**SOCIAL-07** You run giveaways of one item.
- Direct: `Giveaway`, `SocialViews`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `DetailViews`, `EpisodeGiveaway`, `EpisodeGiveawayViews`, `GameCalendar`, `GarageSales`, `GiveawayPile`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `InventoryView`, `LiveStream`, `MarketCalls`, `QuotedPrice`, `RipShip`, `Shorts`, `ShortsViews`, `Social`, `Sponsors`, `SponsorViews`, `StoreAttention`, `StreamView`, `Supplies`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`


## Video series and shorts

```mermaid
flowchart LR
  SHORTS0(["SHORTS-01"])
  SHORTS1(["SHORTS-02"])
  SHORTS2(["SHORTS-03"])
  SHORTS3(["SHORTS-04"])
  SHORTS4(["SHORTS-05"])
  SHORTS5(["SHORTS-06"])
  SHORTS6(["SHORTS-07"])
  SHORTS7(["SHORTS-08"])
  SHORTS8(["SHORTS-09"])
  SHORTS9(["SHORTS-10"])
  f_ChallengeRules["ChallengeRules"]
  f_CoolStuff["CoolStuff"]
  f_EpisodeGiveaway["EpisodeGiveaway"]
  f_GiveawayPile["GiveawayPile"]
  f_Pokedex["Pokedex"]
  f_SeriesSchedule["SeriesSchedule"]
  f_Shorts["Shorts"]
  f_WheelChallenge["WheelChallenge"]
  f_ChallengeRulesViews["ChallengeRulesViews"]
  f_EpisodeGiveawayViews["EpisodeGiveawayViews"]
  f_RecordEpisodeSheet["RecordEpisodeSheet"]
  f_ShortsViews["ShortsViews"]
  f_SocialViews["SocialViews"]
  f_WheelSpinView["WheelSpinView"]
  f_build_dex_py["build_dex.py"]
  SHORTS0 --> f_Shorts
  SHORTS0 --> f_ShortsViews
  SHORTS1 --> f_CoolStuff
  SHORTS1 --> f_Shorts
  SHORTS1 --> f_ShortsViews
  SHORTS2 --> f_SeriesSchedule
  SHORTS2 --> f_ShortsViews
  SHORTS3 --> f_Shorts
  SHORTS3 --> f_RecordEpisodeSheet
  SHORTS4 --> f_WheelChallenge
  SHORTS4 --> f_WheelSpinView
  SHORTS5 --> f_ChallengeRules
  SHORTS5 --> f_ChallengeRulesViews
  SHORTS6 --> f_Pokedex
  SHORTS6 --> f_ShortsViews
  SHORTS6 --> f_build_dex_py
  SHORTS7 --> f_CoolStuff
  SHORTS7 --> f_ShortsViews
  SHORTS8 --> f_EpisodeGiveaway
  SHORTS8 --> f_EpisodeGiveawayViews
  SHORTS9 --> f_GiveawayPile
  SHORTS9 --> f_ShortsViews
  SHORTS9 --> f_SocialViews
  f_ShortsViews -.-> f_Shorts
  f_ChallengeRules -.-> f_Shorts
  f_ShortsViews -.-> f_SeriesSchedule
  f_GiveawayPile -.-> f_Shorts
  f_WheelChallenge -.-> f_Shorts
  f_EpisodeGiveawayViews -.-> f_EpisodeGiveaway
  f_Pokedex -.-> f_Shorts
  f_RecordEpisodeSheet -.-> f_WheelChallenge
  f_RecordEpisodeSheet -.-> f_Shorts
  f_ChallengeRulesViews -.-> f_ChallengeRules
  f_ShortsViews -.-> f_WheelChallenge
  f_CoolStuff -.-> f_Shorts
  f_Shorts -.-> f_WheelChallenge
  f_Pokedex -.-> f_ChallengeRules
  f_Shorts -.-> f_ChallengeRules
  f_ShortsViews -.-> f_GiveawayPile
  f_ShortsViews -.-> f_Pokedex
  f_SeriesSchedule -.-> f_Shorts
  f_Shorts -.-> f_SeriesSchedule
  f_ChallengeRules -.-> f_Pokedex
  f_GiveawayPile -.-> f_ChallengeRules
  f_ShortsViews -.-> f_ChallengeRules
  f_WheelSpinView -.-> f_WheelChallenge
  f_WheelChallenge -.-> f_ChallengeRules
  f_ShortsViews -.-> f_CoolStuff
  f_WheelChallenge -.-> f_Pokedex
  f_EpisodeGiveaway -.-> f_Shorts
  f_ShortsViews -.-> f_EpisodeGiveaway
  f_GiveawayPile -.-> f_Pokedex
  f_ChallengeRulesViews -.-> f_Shorts
  f_ChallengeRules -.-> f_WheelChallenge
  f_Pokedex -.-> f_WheelChallenge
  f_Shorts -.-> f_CoolStuff
  f_Shorts -.-> f_EpisodeGiveaway
  f_Shorts -.-> f_GiveawayPile
  f_ChallengeRulesViews -.-> f_Pokedex
  f_ChallengeRulesViews -.-> f_WheelChallenge
  f_RecordEpisodeSheet -.-> f_EpisodeGiveaway
  f_SocialViews -.-> f_EpisodeGiveaway
  f_CoolStuff -.-> f_EpisodeGiveaway
```

The diagram omits 20 weaker dependencies.

**SHORTS-01** You film shorts and spend editing time.
- Direct: `Shorts`, `ShortsViews`
- Uses: `AppNav`, `Callouts`, `ChallengeRules`, `ChallengeRulesViews`, `CoolStuff`, `DetailViews`, `EpisodeGiveaway`, `GameCalendar`, `GiveawayPile`, `Influencers`, `MasterSets`, `Pokedex`, `PokemonBinders`, `QuotedPrice`, `RecordEpisodeSheet`, `Relationships`, `RipModel`, `RipSettings`, `SeriesSchedule`, `SetSections`, `Social`, `Sponsors`, `ThemeBinders`, `Upgrades`, `WheelChallenge`, `WheelSpinView`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SHORTS-02** Series types are "Rip until I hit", P&L challenge, vlog, grading reveal, master set, Pokédex, and Cool Stuff.
- Direct: `Shorts`, `CoolStuff`, `ShortsViews`
- Uses: `AppNav`, `Callouts`, `ChallengeRules`, `ChallengeRulesViews`, `DetailViews`, `EpisodeGiveaway`, `GameCalendar`, `GiveawayPile`, `Influencers`, `MasterSets`, `Pokedex`, `PokemonBinders`, `QuotedPrice`, `RecordEpisodeSheet`, `Relationships`, `RipModel`, `RipSettings`, `SeriesSchedule`, `SetSections`, `Social`, `Sponsors`, `ThemeBinders`, `Upgrades`, `WheelChallenge`, `WheelSpinView`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SHORTS-03** You set a schedule. Missed days and fatigue have effects.
- Direct: `SeriesSchedule`, `ShortsViews`
- Uses: `AppNav`, `ChallengeRules`, `ChallengeRulesViews`, `CoolStuff`, `DetailViews`, `EpisodeGiveaway`, `GameCalendar`, `GiveawayPile`, `MasterSets`, `Pokedex`, `PokemonBinders`, `QuotedPrice`, `RecordEpisodeSheet`, `RipModel`, `SetSections`, `Shorts`, `Social`, `Sponsors`, `ThemeBinders`, `WheelChallenge`, `WheelSpinView`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SHORTS-04** "Record today's episode" rips product for a series.
- Direct: `Shorts`, `RecordEpisodeSheet`
- Uses: `Callouts`, `ChallengeRules`, `CoolStuff`, `EpisodeGiveaway`, `GiveawayPile`, `Influencers`, `InventoryView`, `MasterSets`, `PackStudioViews`, `Pokedex`, `PokemonBinders`, `QuotedPrice`, `Relationships`, `RipSettings`, `SeriesSchedule`, `Social`, `Sponsors`, `Upgrades`, `WheelChallenge`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SHORTS-05** Challenge wheels pick the target and the pack count. A free re-spin can occur.
- Direct: `WheelChallenge`, `WheelSpinView`
- Uses: `ChallengeRules`, `MasterSets`, `Pokedex`, `Shorts`, `Social`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHORTS-06** Challenge rules set a rarity floor, promos, and pulls only.
- Direct: `ChallengeRules`, `ChallengeRulesViews`
- Uses: `GiveawayPile`, `MasterSets`, `Pokedex`, `PokemonBinders`, `SeriesSchedule`, `Shorts`, `Social`, `ThemeBinders`, `WheelChallenge`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHORTS-07** A Pokédex screen shows each Pokémon got or missing.
- Direct: `Pokedex`, `ShortsViews`, `build_dex.py`
- Uses: `AppNav`, `catalog.py`, `ChallengeRules`, `ChallengeRulesViews`, `CoolStuff`, `DetailViews`, `EpisodeGiveaway`, `GameCalendar`, `GiveawayPile`, `MasterSets`, `PokemonBinders`, `QuotedPrice`, `RecordEpisodeSheet`, `rip_set.py`, `RipModel`, `SeriesSchedule`, `SetSections`, `Shorts`, `Social`, `Sponsors`, `ThemeBinders`, `WheelChallenge`, `WheelSpinView`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHORTS-08** "Keep it sealed" posts a video about a sealed item.
- Direct: `CoolStuff`, `ShortsViews`
- Uses: `AppNav`, `ChallengeRules`, `ChallengeRulesViews`, `DetailViews`, `EpisodeGiveaway`, `GameCalendar`, `GiveawayPile`, `MasterSets`, `Pokedex`, `PokemonBinders`, `QuotedPrice`, `RecordEpisodeSheet`, `RipModel`, `SeriesSchedule`, `SetSections`, `Shorts`, `Social`, `Sponsors`, `ThemeBinders`, `WheelChallenge`, `WheelSpinView`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**SHORTS-09** You give away the pulls of an episode to one or many winners.
- Direct: `EpisodeGiveaway`, `EpisodeGiveawayViews`
- Uses: `Callouts`, `DetailViews`, `Giveaway`, `GiveawayPile`, `LiveStream`, `Pokedex`, `Shorts`, `Social`, `Supplies`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**SHORTS-10** You give away the leftover pile of an ended series.
- Direct: `GiveawayPile`, `ShortsViews`, `SocialViews`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `ChallengeRules`, `ChallengeRulesViews`, `CoolStuff`, `DetailViews`, `EpisodeGiveaway`, `EpisodeGiveawayViews`, `GameCalendar`, `GarageSales`, `Giveaway`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `InventoryView`, `LiveStream`, `MarketCalls`, `MasterSets`, `Pokedex`, `PokemonBinders`, `QuotedPrice`, `RecordEpisodeSheet`, `RipModel`, `RipShip`, `SeriesSchedule`, `SetSections`, `Shorts`, `Social`, `Sponsors`, `SponsorViews`, `StoreAttention`, `StreamView`, `Supplies`, `ThemeBinders`, `WheelChallenge`, `WheelSpinView`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Live stream

```mermaid
flowchart LR
  STREAM0(["STREAM-01..06, 08"])
  STREAM1(["STREAM-07"])
  STREAM2(["STREAM-09"])
  STREAM3(["STREAM-10"])
  STREAM4(["STREAM-11"])
  STREAM5(["STREAM-12"])
  f_LiveStream["LiveStream"]
  f_RipModel["RipModel"]
  f_RipShip["RipShip"]
  f_RipView_Live["RipView+Live"]
  f_RipView["RipView"]
  f_RipShipViews["RipShipViews"]
  f_ShipQueueView["ShipQueueView"]
  f_StreamView["StreamView"]
  STREAM0 --> f_LiveStream
  STREAM0 --> f_StreamView
  STREAM1 --> f_LiveStream
  STREAM1 --> f_RipView_Live
  STREAM2 --> f_LiveStream
  STREAM2 --> f_RipShip
  STREAM2 --> f_RipShipViews
  STREAM2 --> f_StreamView
  STREAM3 --> f_RipShip
  STREAM3 --> f_ShipQueueView
  STREAM4 --> f_RipModel
  STREAM4 --> f_RipShip
  STREAM4 --> f_RipView
  STREAM5 --> f_RipShip
  f_StreamView -.-> f_LiveStream
  f_RipView -.-> f_RipModel
  f_LiveStream -.-> f_RipShip
  f_ShipQueueView -.-> f_RipShip
  f_RipShipViews -.-> f_RipShip
  f_RipShipViews -.-> f_LiveStream
  f_RipView_Live -.-> f_RipView
  f_StreamView -.-> f_RipShip
  f_RipView -.-> f_RipView_Live
  f_StreamView -.-> f_RipShipViews
  f_RipView_Live -.-> f_LiveStream
  f_RipModel -.-> f_RipShip
  f_RipView -.-> f_RipShip
  f_StreamView -.-> f_RipView
```

**STREAM-01** You stream now or schedule a stream for later.
- Direct: `LiveStream`, `StreamView`
- Uses: `AppNav`, `CardStore`, `CaseOpenSheet`, `Collabs`, `CostViews`, `CounterEvents`, `Counterfeits`, `DetailViews`, `HubView`, `InventoryView`, `Job`, `Losses`, `Panels`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `RipCard`, `RipSettings`, `RipShip`, `RipShipViews`, `RipView`, `SaleProblems`, `Sales`, `Seasons`, `SetSections`, `Shorts`, `SlabViews`, `Social`, `StoreLoans`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Travel`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**STREAM-02** You bring cards and sealed product to the stream.
- Direct: `LiveStream`, `StreamView`
- Uses: `AppNav`, `CardStore`, `CaseOpenSheet`, `Collabs`, `CostViews`, `CounterEvents`, `Counterfeits`, `DetailViews`, `HubView`, `InventoryView`, `Job`, `Losses`, `Panels`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `RipCard`, `RipSettings`, `RipShip`, `RipShipViews`, `RipView`, `SaleProblems`, `Sales`, `Seasons`, `SetSections`, `Shorts`, `SlabViews`, `Social`, `StoreLoans`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Travel`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**STREAM-03** One real second is one stream minute.
- Direct: `LiveStream`, `StreamView`
- Uses: `AppNav`, `CardStore`, `CaseOpenSheet`, `Collabs`, `CostViews`, `CounterEvents`, `Counterfeits`, `DetailViews`, `HubView`, `InventoryView`, `Job`, `Losses`, `Panels`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `RipCard`, `RipSettings`, `RipShip`, `RipShipViews`, `RipView`, `SaleProblems`, `Sales`, `Seasons`, `SetSections`, `Shorts`, `SlabViews`, `Social`, `StoreLoans`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Travel`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**STREAM-04** Live chat reacts, and viewers send tips.
- Direct: `LiveStream`, `StreamView`
- Uses: `AppNav`, `CardStore`, `CaseOpenSheet`, `Collabs`, `CostViews`, `CounterEvents`, `Counterfeits`, `DetailViews`, `HubView`, `InventoryView`, `Job`, `Losses`, `Panels`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `RipCard`, `RipSettings`, `RipShip`, `RipShipViews`, `RipView`, `SaleProblems`, `Sales`, `Seasons`, `SetSections`, `Shorts`, `SlabViews`, `Social`, `StoreLoans`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Travel`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**STREAM-05** You show a card, talk, rip, or give away.
- Direct: `LiveStream`, `StreamView`
- Uses: `AppNav`, `CardStore`, `CaseOpenSheet`, `Collabs`, `CostViews`, `CounterEvents`, `Counterfeits`, `DetailViews`, `HubView`, `InventoryView`, `Job`, `Losses`, `Panels`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `RipCard`, `RipSettings`, `RipShip`, `RipShipViews`, `RipView`, `SaleProblems`, `Sales`, `Seasons`, `SetSections`, `Shorts`, `SlabViews`, `Social`, `StoreLoans`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Travel`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**STREAM-06** You run auctions and "Buy now" sales.
- Direct: `LiveStream`, `StreamView`
- Uses: `AppNav`, `CardStore`, `CaseOpenSheet`, `Collabs`, `CostViews`, `CounterEvents`, `Counterfeits`, `DetailViews`, `HubView`, `InventoryView`, `Job`, `Losses`, `Panels`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `RipCard`, `RipSettings`, `RipShip`, `RipShipViews`, `RipView`, `SaleProblems`, `Sales`, `Seasons`, `SetSections`, `Shorts`, `SlabViews`, `Social`, `StoreLoans`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Travel`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**STREAM-07** Reactions float on the screen during a stream rip.
- Direct: `RipView+Live`, `LiveStream`
- Uses: `CardStore`, `Collabs`, `CounterEvents`, `Counterfeits`, `HubView`, `Job`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `RipCard`, `RipShip`, `RipView`, `SaleProblems`, `Sales`, `Seasons`, `Shorts`, `Social`, `StoreLoans`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `TableLayout`, `Travel`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**STREAM-08** A summary shows viewers, tips, sales, and followers.
- Direct: `LiveStream`, `StreamView`
- Uses: `AppNav`, `CardStore`, `CaseOpenSheet`, `Collabs`, `CostViews`, `CounterEvents`, `Counterfeits`, `DetailViews`, `HubView`, `InventoryView`, `Job`, `Losses`, `Panels`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `RipCard`, `RipSettings`, `RipShip`, `RipShipViews`, `RipView`, `SaleProblems`, `Sales`, `Seasons`, `SetSections`, `Shorts`, `SlabViews`, `Social`, `StoreLoans`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Travel`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**STREAM-09** Rip & Ship: a buyer pays, you rip on camera, and you ship the cards.
- Direct: `RipShip`, `RipShipViews`, `LiveStream`, `StreamView`
- Uses: `AppNav`, `Callouts`, `CardStore`, `CaseOpenSheet`, `Cases`, `Collabs`, `CostViews`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `Demand`, `DetailViews`, `Distributor`, `HubView`, `InventoryView`, `Job`, `Losses`, `Panels`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `RipCard`, `RipSettings`, `RipView`, `SaleProblems`, `Sales`, `Seasons`, `SetSections`, `Shorts`, `SlabViews`, `Social`, `StoreLoans`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**STREAM-10** A ship queue lists orders that wait for a label.
- Direct: `RipShip`, `ShipQueueView`
- Uses: `Callouts`, `Cases`, `CreatorEconomy`, `Demand`, `DetailViews`, `Distributor`, `HubView`, `QuotedPrice`, `Relationships`, `Sales`, `Shorts`, `Social`, `Taxes`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**STREAM-11** You can "Palm" a hit. It is a scam, and Whatnot can ban you.
- Direct: `RipShip`, `RipView`, `RipModel`
- Uses: `AppNav`, `Callouts`, `CardFinish`, `CardViews`, `Cases`, `Counterfeits`, `CreatorEconomy`, `Demand`, `Distributor`, `HitEffects`, `HitFlourishes`, `MasterSets`, `PackBuilder`, `PackView`, `Panels`, `Pokedex`, `PokemonBinders`, `ProtectAnimation`, `QuotedPrice`, `RarityMark`, `Relationships`, `ResealedBanner`, `RipCard`, `RipSettings`, `RipView+Live`, `RipView+Reveal`, `RipView+Special`, `RipView+Tear`, `Sales`, `SettingsView`, `Shorts`, `Social`, `TableLayout`, `Taxes`, `UnboxView`, `Upgrades`, `WheelChallenge`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**STREAM-12** Unshipped or resealed orders get refunds. Whatnot gives strikes.
- Direct: `RipShip`
- Uses: `Callouts`, `Cases`, `CreatorEconomy`, `Demand`, `Distributor`, `Relationships`, `Sales`, `Shorts`, `Social`, `Taxes`, `Upgrades`, `WholesaleAccount`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Shows`


## Market calls

```mermaid
flowchart LR
  CALLS0(["CALLS-01..05"])
  f_MarketCalls["MarketCalls"]
  f_MarketCallsView["MarketCallsView"]
  CALLS0 --> f_MarketCalls
  CALLS0 --> f_MarketCallsView
  f_MarketCallsView -.-> f_MarketCalls
```

**CALLS-01** A daily topic has two opposite opinions.
- Direct: `MarketCalls`, `MarketCallsView`
- Uses: `AppNav`, `Callouts`, `Charts`, `DetailViews`, `GoalsMarketViews`, `HubView`, `Influencers`, `InventoryView`, `Market`, `Panels`, `Perks`, `PriceCycle`, `Quotes`, `RipCard`, `SeriesSchedule`, `Shorts`, `Social`, `SocialViews`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**CALLS-02** You make a public call on a card, a sealed product, or a set.
- Direct: `MarketCalls`, `MarketCallsView`
- Uses: `AppNav`, `Callouts`, `Charts`, `DetailViews`, `GoalsMarketViews`, `HubView`, `Influencers`, `InventoryView`, `Market`, `Panels`, `Perks`, `PriceCycle`, `Quotes`, `RipCard`, `SeriesSchedule`, `Shorts`, `Social`, `SocialViews`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**CALLS-03** You select how confident you are.
- Direct: `MarketCalls`, `MarketCallsView`
- Uses: `AppNav`, `Callouts`, `Charts`, `DetailViews`, `GoalsMarketViews`, `HubView`, `Influencers`, `InventoryView`, `Market`, `Panels`, `Perks`, `PriceCycle`, `Quotes`, `RipCard`, `SeriesSchedule`, `Shorts`, `Social`, `SocialViews`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**CALLS-04** The result is hit, push, or miss. It changes your followers and record.
- Direct: `MarketCalls`, `MarketCallsView`
- Uses: `AppNav`, `Callouts`, `Charts`, `DetailViews`, `GoalsMarketViews`, `HubView`, `Influencers`, `InventoryView`, `Market`, `Panels`, `Perks`, `PriceCycle`, `Quotes`, `RipCard`, `SeriesSchedule`, `Shorts`, `Social`, `SocialViews`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**CALLS-05** Other channels make calls with their own accuracy.
- Direct: `MarketCalls`, `MarketCallsView`
- Uses: `AppNav`, `Callouts`, `Charts`, `DetailViews`, `GoalsMarketViews`, `HubView`, `Influencers`, `InventoryView`, `Market`, `Panels`, `Perks`, `PriceCycle`, `Quotes`, `RipCard`, `SeriesSchedule`, `Shorts`, `Social`, `SocialViews`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`


## Sponsors

```mermaid
flowchart LR
  SPONSOR0(["SPONSOR-01, 04"])
  SPONSOR1(["SPONSOR-02"])
  SPONSOR2(["SPONSOR-03, 05..06"])
  SPONSOR3(["SPONSOR-07"])
  f_InfluencerCallouts["InfluencerCallouts"]
  f_Social["Social"]
  f_Sponsors["Sponsors"]
  f_SponsorDirectoryView["SponsorDirectoryView"]
  f_SponsorViews["SponsorViews"]
  SPONSOR0 --> f_Sponsors
  SPONSOR0 --> f_SponsorDirectoryView
  SPONSOR1 --> f_Social
  SPONSOR1 --> f_Sponsors
  SPONSOR1 --> f_SponsorDirectoryView
  SPONSOR1 --> f_SponsorViews
  SPONSOR2 --> f_Sponsors
  SPONSOR2 --> f_SponsorViews
  SPONSOR3 --> f_InfluencerCallouts
  SPONSOR3 --> f_Sponsors
  SPONSOR3 --> f_SponsorViews
  f_Sponsors -.-> f_Social
  f_SponsorDirectoryView -.-> f_Sponsors
  f_SponsorViews -.-> f_Sponsors
  f_SponsorViews -.-> f_Social
  f_Social -.-> f_Sponsors
  f_InfluencerCallouts -.-> f_Social
  f_InfluencerCallouts -.-> f_Sponsors
  f_SponsorDirectoryView -.-> f_Social
  f_Social -.-> f_InfluencerCallouts
  f_Sponsors -.-> f_InfluencerCallouts
  f_SponsorViews -.-> f_InfluencerCallouts
```

**SPONSOR-01** A directory lists sponsor companies by category.
- Direct: `Sponsors`, `SponsorDirectoryView`
- Uses: `AppNav`, `Callouts`, `ContactFavors`, `CounterEvents`, `Debt`, `DetailViews`, `EpisodeGiveaway`, `InfluencerCallouts`, `PrintRuns`, `Shorts`, `Social`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SPONSOR-02** Companies send offers. You can also pitch for cash, product, or both.
- Direct: `Sponsors`, `SponsorViews`, `SponsorDirectoryView`, `Social`
- Uses: `AppNav`, `Callouts`, `ContactFavors`, `CounterEvents`, `Debt`, `DetailViews`, `EpisodeGiveaway`, `Giveaway`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `PriceCycle`, `PrintRuns`, `Shorts`, `ShowGoodsRows`, `StoreAttention`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SPONSOR-03** Sponsors send cash, sealed product, or mystery packs.
- Direct: `Sponsors`, `SponsorViews`
- Uses: `AppNav`, `Callouts`, `ContactFavors`, `CounterEvents`, `Debt`, `DetailViews`, `EpisodeGiveaway`, `InfluencerCallouts`, `InventoryView`, `PrintRuns`, `Shorts`, `ShowGoodsRows`, `Social`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SPONSOR-04** Some companies are pushy or shady. Viewer comments give hints.
- Direct: `Sponsors`, `SponsorDirectoryView`
- Uses: `AppNav`, `Callouts`, `ContactFavors`, `CounterEvents`, `Debt`, `DetailViews`, `EpisodeGiveaway`, `InfluencerCallouts`, `PrintRuns`, `Shorts`, `Social`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SPONSOR-05** A shady company can cause a scandal.
- Direct: `Sponsors`, `SponsorViews`
- Uses: `AppNav`, `Callouts`, `ContactFavors`, `CounterEvents`, `Debt`, `DetailViews`, `EpisodeGiveaway`, `InfluencerCallouts`, `InventoryView`, `PrintRuns`, `Shorts`, `ShowGoodsRows`, `Social`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SPONSOR-06** You can misuse sponsor product. Sponsors can drop you.
- Direct: `Sponsors`, `SponsorViews`
- Uses: `AppNav`, `Callouts`, `ContactFavors`, `CounterEvents`, `Debt`, `DetailViews`, `EpisodeGiveaway`, `InfluencerCallouts`, `InventoryView`, `PrintRuns`, `Shorts`, `ShowGoodsRows`, `Social`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**SPONSOR-07** A hot callout from a large influencer pauses or ends a sponsor deal.
- Direct: `InfluencerCallouts`, `Sponsors`, `SponsorViews`
- Uses: `AppNav`, `Auras`, `Callouts`, `Collabs`, `ContactFavors`, `CounterEvents`, `CreatorEconomy`, `Debt`, `DetailViews`, `EpisodeGiveaway`, `InfluencerCatalog`, `Influencers`, `InventoryView`, `OddsEngine`, `Perks`, `PlayerPacks`, `PrintRuns`, `Sentiment`, `Shorts`, `ShowGoodsRows`, `Social`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Rivals and callouts

```mermaid
flowchart LR
  RIVAL0(["RIVAL-01"])
  RIVAL1(["RIVAL-02"])
  RIVAL2(["RIVAL-03"])
  RIVAL3(["RIVAL-04..06"])
  RIVAL4(["RIVAL-07"])
  RIVAL5(["RIVAL-08"])
  RIVAL6(["RIVAL-09"])
  RIVAL7(["RIVAL-10..11"])
  f_ContactsView["ContactsView"]
  f_Callouts["Callouts"]
  f_Inbox["Inbox"]
  f_InfluencerCallouts["InfluencerCallouts"]
  f_Rivals["Rivals"]
  f_Shows["Shows"]
  f_CalloutViews["CalloutViews"]
  RIVAL0 --> f_Rivals
  RIVAL1 --> f_Rivals
  RIVAL1 --> f_Shows
  RIVAL2 --> f_Callouts
  RIVAL3 --> f_Callouts
  RIVAL3 --> f_CalloutViews
  RIVAL4 --> f_ContactsView
  RIVAL4 --> f_Callouts
  RIVAL4 --> f_CalloutViews
  RIVAL5 --> f_Inbox
  RIVAL5 --> f_InfluencerCallouts
  RIVAL5 --> f_CalloutViews
  RIVAL6 --> f_Callouts
  RIVAL6 --> f_InfluencerCallouts
  RIVAL7 --> f_InfluencerCallouts
  RIVAL7 --> f_CalloutViews
  f_InfluencerCallouts -.-> f_Callouts
  f_CalloutViews -.-> f_Callouts
  f_CalloutViews -.-> f_InfluencerCallouts
  f_Callouts -.-> f_InfluencerCallouts
  f_Shows -.-> f_Rivals
  f_Shows -.-> f_Callouts
  f_Callouts -.-> f_Rivals
  f_Rivals -.-> f_Callouts
  f_Inbox -.-> f_Callouts
  f_ContactsView -.-> f_Callouts
  f_Inbox -.-> f_InfluencerCallouts
  f_CalloutViews -.-> f_Rivals
  f_ContactsView -.-> f_CalloutViews
```

**RIVAL-01** The game has rival characters that remember you.
- Direct: `Rivals`
- Uses: `Callouts`, `LocalStores`, `Market`, `PriceCycle`, `Retail`, `Social`. Hubs: `Balance`, `GameStore`, `Support`

**RIVAL-02** A rival flipper can take a table near you at a show.
- Direct: `Rivals`, `Shows`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rumors`, `Sales`, `Shorts`, `Showcase`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBuying`, `StoreContacts`, `StoreHours`, `StoreLoans`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`

**RIVAL-03** The game records your shady acts. They can become public.
- Direct: `Callouts`
- Uses: `Auras`, `CreatorEconomy`, `Flippers`, `Haggling`, `InfluencerCallouts`, `Influencers`, `LocalStores`, `Messages`, `Relationships`, `RipShip`, `Rivals`, `Sentiment`, `Social`, `Upgrades`. Hubs: `Balance`, `GameStore`, `Shows`

**RIVAL-04** People post callouts about you.
- Direct: `Callouts`, `CalloutViews`
- Uses: `Auras`, `CreatorEconomy`, `DetailViews`, `Flippers`, `Haggling`, `InfluencerAmbientViews`, `InfluencerCallouts`, `Influencers`, `InventoryView`, `LocalStores`, `Messages`, `Relationships`, `RipShip`, `Rivals`, `Sentiment`, `Social`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Shows`, `Support`

**RIVAL-05** You reply: stay silent, deny, make it right, or counter.
- Direct: `Callouts`, `CalloutViews`
- Uses: `Auras`, `CreatorEconomy`, `DetailViews`, `Flippers`, `Haggling`, `InfluencerAmbientViews`, `InfluencerCallouts`, `Influencers`, `InventoryView`, `LocalStores`, `Messages`, `Relationships`, `RipShip`, `Rivals`, `Sentiment`, `Social`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Shows`, `Support`

**RIVAL-06** You can call out a rival with proof or without proof.
- Direct: `Callouts`, `CalloutViews`
- Uses: `Auras`, `CreatorEconomy`, `DetailViews`, `Flippers`, `Haggling`, `InfluencerAmbientViews`, `InfluencerCallouts`, `Influencers`, `InventoryView`, `LocalStores`, `Messages`, `Relationships`, `RipShip`, `Rivals`, `Sentiment`, `Social`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Shows`, `Support`

**RIVAL-07** A serious true callout leaves a record for 90 days.
- Direct: `Callouts`, `CalloutViews`, `ContactsView`
- Uses: `AppNav`, `Auras`, `ContactFavors`, `ContactNetwork`, `ContactWants`, `CreatorEconomy`, `DetailViews`, `FavorsBox`, `Flippers`, `Haggling`, `InfluencerAmbientViews`, `InfluencerCallouts`, `Influencers`, `IntroSheet`, `InventoryView`, `LocalStores`, `Messages`, `QuotedPrice`, `Relationships`, `RipShip`, `Rivals`, `Sentiment`, `SetSections`, `Social`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**RIVAL-08** An influencer starts a rumor before a callout. You can fix the cause first.
- Direct: `InfluencerCallouts`, `CalloutViews`, `Inbox`
- Uses: `AppNav`, `Auras`, `BusinessAccount`, `Callouts`, `CardStore`, `Collabs`, `ContactFavors`, `CounterEvents`, `CreatorEconomy`, `Debt`, `DetailViews`, `DistributionLadder`, `FavorLedger`, `GradingBills`, `InfluencerAmbient`, `InfluencerAmbientViews`, `InfluencerCatalog`, `Influencers`, `InventoryView`, `Meetups`, `Messages`, `OddsEngine`, `Offers`, `Perks`, `PlayerPacks`, `PullBoxes`, `Relationships`, `RipShip`, `Rivals`, `Sentiment`, `SetPoll`, `Social`, `Sponsors`, `StoreLease`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**RIVAL-09** The tier of the accuser sets the heat, the pile-on, and the cost of a callout.
- Direct: `InfluencerCallouts`, `Callouts`
- Uses: `Auras`, `Collabs`, `CreatorEconomy`, `Flippers`, `Haggling`, `InfluencerCatalog`, `Influencers`, `LocalStores`, `Messages`, `OddsEngine`, `Perks`, `PlayerPacks`, `Relationships`, `RipShip`, `Rivals`, `Sentiment`, `Social`, `Sponsors`, `Upgrades`. Hubs: `Balance`, `GameStore`, `Inventory`, `Shows`

**RIVAL-10** Other influencers attack you or defend you in a callout.
- Direct: `InfluencerCallouts`, `CalloutViews`
- Uses: `Auras`, `Callouts`, `Collabs`, `CreatorEconomy`, `DetailViews`, `InfluencerAmbientViews`, `InfluencerCatalog`, `Influencers`, `InventoryView`, `OddsEngine`, `Perks`, `PlayerPacks`, `Rivals`, `Sentiment`, `Social`, `Sponsors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**RIVAL-11** You can apologize for an influencer callout, or refund the buyers.
- Direct: `InfluencerCallouts`, `CalloutViews`
- Uses: `Auras`, `Callouts`, `Collabs`, `CreatorEconomy`, `DetailViews`, `InfluencerAmbientViews`, `InfluencerCatalog`, `Influencers`, `InventoryView`, `OddsEngine`, `Perks`, `PlayerPacks`, `Rivals`, `Sentiment`, `Social`, `Sponsors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`


## Influencers and collabs

```mermaid
flowchart LR
  INFL0(["INFL-01"])
  INFL1(["INFL-02"])
  INFL2(["INFL-03"])
  INFL3(["INFL-04, 06"])
  INFL4(["INFL-05"])
  INFL5(["INFL-07"])
  INFL6(["INFL-08"])
  INFL7(["INFL-09"])
  INFL8(["INFL-10"])
  INFL9(["INFL-11, 14"])
  INFL10(["INFL-12"])
  INFL11(["INFL-13"])
  INFL12(["INFL-15"])
  f_AppNav["AppNav"]
  f_ChaseBoardView["ChaseBoardView"]
  f_HubView["HubView"]
  f_Auras["Auras"]
  f_Collabs["Collabs"]
  f_CreatorEconomy["CreatorEconomy"]
  f_FavorLedger["FavorLedger"]
  f_GameStore["GameStore"]
  f_Inbox["Inbox"]
  f_InfluencerAmbient["InfluencerAmbient"]
  f_InfluencerCallouts["InfluencerCallouts"]
  f_InfluencerCatalog["InfluencerCatalog"]
  f_Influencers["Influencers"]
  f_LiveStream["LiveStream"]
  f_Perks["Perks"]
  f_Sentiment["Sentiment"]
  f_Shorts["Shorts"]
  f_LiveAuctionView["LiveAuctionView"]
  f_ShowFloorStage["ShowFloorStage"]
  f_AuraViews["AuraViews"]
  f_CalloutViews["CalloutViews"]
  f_CollabViews["CollabViews"]
  f_InfluencerAmbientViews["InfluencerAmbientViews"]
  f_InfluencerViews["InfluencerViews"]
  f_SocialViews["SocialViews"]
  INFL0 --> f_AppNav
  INFL0 --> f_InfluencerCatalog
  INFL0 --> f_Influencers
  INFL0 --> f_InfluencerViews
  INFL0 --> f_SocialViews
  INFL1 --> f_CreatorEconomy
  INFL1 --> f_Influencers
  INFL1 --> f_InfluencerViews
  INFL2 --> f_FavorLedger
  INFL2 --> f_Influencers
  INFL2 --> f_InfluencerViews
  INFL3 --> f_Collabs
  INFL3 --> f_CollabViews
  INFL4 --> f_Collabs
  INFL4 --> f_LiveStream
  INFL4 --> f_Shorts
  INFL4 --> f_CollabViews
  INFL5 --> f_FavorLedger
  INFL5 --> f_CollabViews
  INFL6 --> f_HubView
  INFL6 --> f_Auras
  INFL6 --> f_AuraViews
  INFL7 --> f_InfluencerCatalog
  INFL7 --> f_Perks
  INFL7 --> f_InfluencerViews
  INFL8 --> f_InfluencerAmbient
  INFL8 --> f_Influencers
  INFL9 --> f_Inbox
  INFL9 --> f_InfluencerAmbient
  INFL9 --> f_InfluencerAmbientViews
  INFL10 --> f_InfluencerAmbient
  INFL10 --> f_LiveAuctionView
  INFL10 --> f_ShowFloorStage
  INFL10 --> f_InfluencerAmbientViews
  INFL11 --> f_InfluencerAmbient
  INFL11 --> f_InfluencerCallouts
  INFL11 --> f_CalloutViews
  INFL12 --> f_ChaseBoardView
  INFL12 --> f_GameStore
  INFL12 --> f_Sentiment
  f_Collabs -.-> f_CreatorEconomy
  f_InfluencerViews -.-> f_Influencers
  f_InfluencerCatalog -.-> f_Influencers
  f_CollabViews -.-> f_Collabs
  f_InfluencerAmbient -.-> f_CreatorEconomy
  f_HubView -.-> f_AppNav
  f_InfluencerAmbient -.-> f_Influencers
  f_CollabViews -.-> f_CreatorEconomy
  f_Influencers -.-> f_CreatorEconomy
  f_Collabs -.-> f_Influencers
  f_CalloutViews -.-> f_InfluencerCallouts
  f_InfluencerAmbientViews -.-> f_InfluencerAmbient
  f_InfluencerViews -.-> f_CreatorEconomy
  f_Auras -.-> f_CreatorEconomy
  f_InfluencerCallouts -.-> f_Influencers
  f_FavorLedger -.-> f_CreatorEconomy
  f_FavorLedger -.-> f_Influencers
  f_AuraViews -.-> f_Auras
  f_Auras -.-> f_Influencers
  f_HubView -.-> f_Shorts
  f_GameStore -.-> f_LiveStream
  f_InfluencerAmbient -.-> f_InfluencerCallouts
  f_Perks -.-> f_Influencers
  f_AuraViews -.-> f_CreatorEconomy
  f_Influencers -.-> f_Shorts
  f_Sentiment -.-> f_Influencers
  f_CalloutViews -.-> f_Influencers
  f_CollabViews -.-> f_FavorLedger
  f_CollabViews -.-> f_Influencers
  f_InfluencerViews -.-> f_Collabs
  f_HubView -.-> f_Inbox
  f_GameStore -.-> f_Shorts
  f_InfluencerAmbient -.-> f_FavorLedger
  f_InfluencerCallouts -.-> f_CreatorEconomy
  f_InfluencerAmbientViews -.-> f_CreatorEconomy
  f_Inbox -.-> f_AppNav
  f_AuraViews -.-> f_Influencers
  f_InfluencerAmbientViews -.-> f_Influencers
  f_GameStore -.-> f_Influencers
  f_InfluencerAmbient -.-> f_Sentiment
```

The diagram omits 79 weaker dependencies.

**INFL-01** A directory lists 24 invented influencers with a tier, a niche, a pack, and a perk.
- Direct: `InfluencerCatalog`, `Influencers`, `InfluencerViews`, `AppNav`, `SocialViews`
- Uses: `AuctionsView`, `Auras`, `BackRoomView`, `BankView`, `BusinessView`, `BuyViews`, `CalendarView`, `Callouts`, `CalloutViews`, `CardStoreView`, `ChainSitesView`, `ChaseBoardView`, `Collabs`, `CollabViews`, `CollectionViews`, `ContactsView`, `CreatorEconomy`, `DetailViews`, `EpisodeGiveaway`, `EpisodeGiveawayViews`, `FavorLedger`, `GameCalendar`, `GarageSales`, `GettingAroundView`, `Giveaway`, `GoalsMarketViews`, `GoView`, `GradeFinderView`, `InboxView`, `InfluencerAmbient`, `InfluencerAmbientViews`, `InfluencerCallouts`, `InfluencerPacks`, `InventoryView`, `JobView`, `LiveStream`, `LoansView`, `LocalStores`, `MarketCalls`, `MarketCallsView`, `MessagesView`, `MysteryShopViews`, `OddsEngine`, `OpportunityView`, `PackDropViews`, `PackEditions`, `PackRun`, `PackStudioViews`, `PackTrust`, `Perks`, `PokemonBinderViews`, `QuotedPrice`, `RentalViews`, `RipModel`, `RipShip`, `SealedSales`, `Sentiment`, `SetPollViews`, `SettingsView`, `ShipQueueView`, `Shorts`, `ShortsViews`, `Social`, `SponsorDirectoryView`, `Sponsors`, `SponsorViews`, `StorageView`, `StoreAttention`, `StoreRunViews`, `StreamView`, `SuppliesViews`, `UIFixtures`, `UpgradesView`, `VendingViews`, `WalletView`, `WholesaleViews`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**INFL-02** You follow influencers. Your relationship with each one rises with contact and decays.
- Direct: `Influencers`, `CreatorEconomy`, `InfluencerViews`
- Uses: `AppNav`, `Auras`, `Callouts`, `Collabs`, `CollabViews`, `DetailViews`, `FavorLedger`, `GameCalendar`, `InfluencerAmbient`, `InfluencerAmbientViews`, `InfluencerCatalog`, `InfluencerPacks`, `InventoryView`, `OddsEngine`, `PackEditions`, `PackRun`, `PackTrust`, `Perks`, `Sentiment`, `Shorts`, `Social`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**INFL-03** A network screen shows the circles, the rivalries, and the favors.
- Direct: `InfluencerViews`, `Influencers`, `FavorLedger`
- Uses: `AppNav`, `Auras`, `Collabs`, `CollabViews`, `CreatorEconomy`, `DetailViews`, `GameCalendar`, `Giveaway`, `HubView`, `InfluencerAmbient`, `InfluencerAmbientViews`, `InfluencerCatalog`, `InfluencerPacks`, `InventoryView`, `MoveItems`, `OddsEngine`, `PackEditions`, `PackRun`, `PackTrust`, `Perks`, `Pokedex`, `Sales`, `Sentiment`, `Shorts`, `Social`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**INFL-04** You pitch a collab by mutual benefit, payment, or favors. The answer gives a reason.
- Direct: `Collabs`, `CollabViews`
- Uses: `Auras`, `Callouts`, `CardStore`, `CreatorEconomy`, `DetailViews`, `FavorLedger`, `GameCalendar`, `HubView`, `InfluencerAmbient`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `OddsEngine`, `PackChannels`, `PackRun`, `Perks`, `PlayerPacks`, `Relationships`, `Shorts`, `Social`, `StoreBusiness`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**INFL-05** A collab is a crossover short, a co-stream, a store visit, or a pack promotion.
- Direct: `Collabs`, `Shorts`, `LiveStream`, `CollabViews`
- Uses: `Auras`, `Callouts`, `CardStore`, `ChallengeRules`, `CoolStuff`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `DetailViews`, `EpisodeGiveaway`, `FavorLedger`, `GameCalendar`, `GiveawayPile`, `HubView`, `InfluencerAmbient`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `Job`, `MasterSets`, `OddsEngine`, `PackChannels`, `PackRun`, `Perks`, `PlayerPacks`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `RipCard`, `RipSettings`, `RipShip`, `SaleProblems`, `Sales`, `Seasons`, `SeriesSchedule`, `Social`, `Sponsors`, `StoreBusiness`, `StoreLoans`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Travel`, `Upgrades`, `WheelChallenge`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**INFL-06** A collab can go wrong: a late post, an off-script video, or a scandal.
- Direct: `Collabs`, `CollabViews`
- Uses: `Auras`, `Callouts`, `CardStore`, `CreatorEconomy`, `DetailViews`, `FavorLedger`, `GameCalendar`, `HubView`, `InfluencerAmbient`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `OddsEngine`, `PackChannels`, `PackRun`, `Perks`, `PlayerPacks`, `Relationships`, `Shorts`, `Social`, `StoreBusiness`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**INFL-07** You do favors for influencers. A ledger records what they owe you. Favors expire.
- Direct: `FavorLedger`, `CollabViews`
- Uses: `Collabs`, `CreatorEconomy`, `DetailViews`, `GameCalendar`, `Giveaway`, `HubView`, `InfluencerAmbient`, `InfluencerCatalog`, `InfluencerPacks`, `Influencers`, `MoveItems`, `OddsEngine`, `PackChannels`, `PackRun`, `PlayerPacks`, `Pokedex`, `Sales`, `Social`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**INFL-08** A collab gives a reputation aura for a limited time. A scandal flips it.
- Direct: `Auras`, `AuraViews`, `HubView`
- Uses: `AppNav`, `AuctionBuying`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Charts`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `GameCalendar`, `GarageSales`, `GoalsMarketViews`, `GoView`, `HubOverview`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `Influencers`, `InventoryView`, `Job`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `MarketCalls`, `Meets`, `Meetups`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `Packing`, `Panels`, `Plug`, `ProtectAnimation`, `Relationships`, `RentedSpace`, `Retail`, `RetailOnline`, `RipShip`, `RipView`, `SaleReceiptView`, `SeriesSchedule`, `Shorts`, `ShowDayView`, `Social`, `Storage`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreOpening`, `StoreRunViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vending`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**INFL-09** Each influencer has one perk. It is active while you are close to that influencer.
- Direct: `Perks`, `InfluencerCatalog`, `InfluencerViews`
- Uses: `AppNav`, `Collabs`, `CollabViews`, `CreatorEconomy`, `DetailViews`, `GameCalendar`, `Hunting`, `InfluencerAmbient`, `InfluencerAmbientViews`, `InfluencerPacks`, `Influencers`, `InventoryView`, `LocalStores`, `OddsEngine`, `PackEditions`, `PackRun`, `PackTrust`, `SealedSales`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**INFL-10** Influencers grow, decline, feud, and retire each day without you.
- Direct: `InfluencerAmbient`, `Influencers`
- Uses: `Auras`, `Callouts`, `Collabs`, `Counterfeits`, `CreatorEconomy`, `FavorLedger`, `GameCalendar`, `Haggling`, `HubView`, `InfluencerCallouts`, `InfluencerCatalog`, `InfluencerPacks`, `Meets`, `OddsEngine`, `PackEditions`, `PackRun`, `PackTrust`, `Perks`, `Pokedex`, `Sales`, `Sentiment`, `Shorts`, `Social`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**INFL-11** A Creator news screen shows the news and the openings that the events make.
- Direct: `InfluencerAmbient`, `InfluencerAmbientViews`, `Inbox`
- Uses: `AppNav`, `Auras`, `BusinessAccount`, `Callouts`, `CardStore`, `ChaseBoardView`, `Collabs`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `Debt`, `DetailViews`, `DistributionLadder`, `FavorLedger`, `GameCalendar`, `GradingBills`, `Haggling`, `HubView`, `InfluencerCallouts`, `InfluencerCatalog`, `InfluencerPacks`, `Influencers`, `InventoryView`, `Meets`, `Meetups`, `Messages`, `OddsEngine`, `Offers`, `PackEditions`, `PackRun`, `Perks`, `Pokedex`, `PullBoxes`, `Relationships`, `RipShip`, `Sales`, `Sentiment`, `SetPoll`, `Social`, `StoreLease`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**INFL-12** Influencers appear at shows, shop nights, the flea market, and card auctions.
- Direct: `InfluencerAmbient`, `InfluencerAmbientViews`, `ShowFloorStage`, `LiveAuctionView`
- Uses: `AppNav`, `Auras`, `Callouts`, `CardViews`, `ChaseBoardView`, `Collabs`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `FavorLedger`, `GameCalendar`, `Haggling`, `HubView`, `InfluencerCallouts`, `InfluencerCatalog`, `InfluencerPacks`, `Influencers`, `InventoryView`, `LiveAuction`, `Meets`, `NewItemsViews`, `OddsEngine`, `PackEditions`, `PackRun`, `Perks`, `Pokedex`, `QuotedPrice`, `Relationships`, `RipCard`, `Sales`, `Sentiment`, `SetSections`, `ShowGoodsDetail`, `ShowTableStage`, `ShowVendorStage`, `Social`, `StashPanel`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**INFL-13** You can take a side in a feud between two influencers.
- Direct: `InfluencerAmbient`, `InfluencerCallouts`, `CalloutViews`
- Uses: `Auras`, `Callouts`, `Collabs`, `Counterfeits`, `CreatorEconomy`, `DetailViews`, `FavorLedger`, `GameCalendar`, `Haggling`, `HubView`, `InfluencerAmbientViews`, `InfluencerCatalog`, `InfluencerPacks`, `Influencers`, `InventoryView`, `Meets`, `OddsEngine`, `PackRun`, `Perks`, `PlayerPacks`, `Pokedex`, `Rivals`, `Sales`, `Sentiment`, `Social`, `Sponsors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**INFL-14** A private buyer offers a premium for one card each 28 days.
- Direct: `InfluencerAmbient`, `Inbox`, `InfluencerAmbientViews`
- Uses: `AppNav`, `Auras`, `BusinessAccount`, `Callouts`, `CardStore`, `ChaseBoardView`, `Collabs`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `Debt`, `DetailViews`, `DistributionLadder`, `FavorLedger`, `GameCalendar`, `GradingBills`, `Haggling`, `HubView`, `InfluencerCallouts`, `InfluencerCatalog`, `InfluencerPacks`, `Influencers`, `InventoryView`, `Meets`, `Meetups`, `Messages`, `OddsEngine`, `Offers`, `PackEditions`, `PackRun`, `Perks`, `Pokedex`, `PullBoxes`, `Relationships`, `RipShip`, `Sales`, `Sentiment`, `SetPoll`, `Social`, `StoreLease`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**INFL-15** Audience sentiment for each segment changes the demand for your packs and listings.
- Direct: `Sentiment`, `ChaseBoardView`, `GameStore`
- Uses: `AppNav`, `AuctionBuying`, `AuctionHouse`, `Auras`, `Bank`, `BoxContents`, `BusinessAccount`, `Callouts`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `Flippers`, `GameCalendar`, `GarageSales`, `Giveaway`, `GradeFinder`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InfluencerCallouts`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `LateGame`, `LiveAuction`, `LiveStream`, `LivingCosts`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `Milestones`, `MoveItems`, `OddsEngine`, `Offers`, `Opportunities`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `SetPoll`, `ShopTies`, `Shorts`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `ThemeBinders`, `Travel`, `Upgrades`, `Vehicles`, `Vending`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Inventory`, `SetData`, `Shows`, `Support`


## Influencer packs and your own packs

```mermaid
flowchart LR
  PACK0(["PACK-01"])
  PACK1(["PACK-02"])
  PACK2(["PACK-03"])
  PACK3(["PACK-04"])
  PACK4(["PACK-05"])
  PACK5(["PACK-06"])
  PACK6(["PACK-07"])
  PACK7(["PACK-08"])
  PACK8(["PACK-09"])
  PACK9(["PACK-10"])
  PACK10(["PACK-11"])
  PACK11(["PACK-12"])
  PACK12(["PACK-13"])
  PACK13(["PACK-14"])
  PACK14(["PACK-15"])
  f_BuyViews["BuyViews"]
  f_ChaseBoardView["ChaseBoardView"]
  f_PackDropViews["PackDropViews"]
  f_DetailViews["DetailViews"]
  f_InventoryView["InventoryView"]
  f_PackMarketingViews["PackMarketingViews"]
  f_PackStudioViews["PackStudioViews"]
  f_Callouts["Callouts"]
  f_CardStore["CardStore"]
  f_Collabs["Collabs"]
  f_InfluencerPacks["InfluencerPacks"]
  f_Inventory["Inventory"]
  f_Losses["Losses"]
  f_OddsEngine["OddsEngine"]
  f_PackChannels["PackChannels"]
  f_PackEditions["PackEditions"]
  f_PackRun["PackRun"]
  f_PackTrust["PackTrust"]
  f_Perks["Perks"]
  f_PlayerPacks["PlayerPacks"]
  f_Shorts["Shorts"]
  f_Shows["Shows"]
  f_PackOpenView["PackOpenView"]
  f_ShowTableStage["ShowTableStage"]
  f_CollabViews["CollabViews"]
  PACK0 --> f_BuyViews
  PACK0 --> f_PackDropViews
  PACK0 --> f_InfluencerPacks
  PACK0 --> f_OddsEngine
  PACK0 --> f_PackRun
  PACK1 --> f_OddsEngine
  PACK1 --> f_PackRun
  PACK2 --> f_InfluencerPacks
  PACK2 --> f_Shorts
  PACK2 --> f_PackOpenView
  PACK3 --> f_PackDropViews
  PACK3 --> f_InfluencerPacks
  PACK4 --> f_ChaseBoardView
  PACK4 --> f_PackRun
  PACK5 --> f_InventoryView
  PACK5 --> f_PackStudioViews
  PACK5 --> f_PlayerPacks
  PACK6 --> f_Inventory
  PACK6 --> f_Losses
  PACK6 --> f_PlayerPacks
  PACK7 --> f_PackStudioViews
  PACK7 --> f_Callouts
  PACK7 --> f_PlayerPacks
  PACK8 --> f_CardStore
  PACK8 --> f_PackChannels
  PACK8 --> f_PlayerPacks
  PACK8 --> f_Shows
  PACK8 --> f_ShowTableStage
  PACK9 --> f_PackMarketingViews
  PACK9 --> f_Collabs
  PACK9 --> f_PackChannels
  PACK9 --> f_CollabViews
  PACK10 --> f_PackStudioViews
  PACK10 --> f_PackTrust
  PACK10 --> f_PlayerPacks
  PACK11 --> f_PackTrust
  PACK11 --> f_PlayerPacks
  PACK12 --> f_PackStudioViews
  PACK12 --> f_PackTrust
  PACK12 --> f_Perks
  PACK13 --> f_PackDropViews
  PACK13 --> f_InfluencerPacks
  PACK13 --> f_PackEditions
  PACK14 --> f_DetailViews
  PACK14 --> f_Inventory
  PACK14 --> f_PackEditions
  f_PackStudioViews -.-> f_PlayerPacks
  f_PackEditions -.-> f_PackRun
  f_InfluencerPacks -.-> f_PackRun
  f_CollabViews -.-> f_Collabs
  f_PackRun -.-> f_OddsEngine
  f_PlayerPacks -.-> f_PackRun
  f_PackOpenView -.-> f_InfluencerPacks
  f_PackDropViews -.-> f_PackRun
  f_PackStudioViews -.-> f_PackTrust
  f_PackMarketingViews -.-> f_PackChannels
  f_Shows -.-> f_CardStore
  f_PackDropViews -.-> f_InfluencerPacks
  f_InfluencerPacks -.-> f_PackEditions
  f_PackEditions -.-> f_OddsEngine
  f_PackOpenView -.-> f_PackRun
  f_PackRun -.-> f_PackEditions
  f_ChaseBoardView -.-> f_PackRun
  f_PackChannels -.-> f_PlayerPacks
  f_DetailViews -.-> f_InventoryView
  f_InventoryView -.-> f_Shorts
  f_PackStudioViews -.-> f_PackRun
  f_InfluencerPacks -.-> f_OddsEngine
  f_PlayerPacks -.-> f_OddsEngine
  f_PlayerPacks -.-> f_PackChannels
  f_Shows -.-> f_Callouts
  f_Collabs -.-> f_OddsEngine
  f_PlayerPacks -.-> f_Callouts
  f_PlayerPacks -.-> f_PackTrust
  f_PackDropViews -.-> f_PackEditions
  f_Losses -.-> f_CardStore
  f_PackChannels -.-> f_CardStore
  f_PackEditions -.-> f_InfluencerPacks
  f_Perks -.-> f_OddsEngine
  f_ChaseBoardView -.-> f_OddsEngine
  f_PackDropViews -.-> f_OddsEngine
  f_Collabs -.-> f_PackChannels
  f_PackTrust -.-> f_PlayerPacks
  f_Shows -.-> f_Shorts
  f_BuyViews -.-> f_InfluencerPacks
  f_DetailViews -.-> f_CardStore
```

The diagram omits 59 weaker dependencies.

**PACK-01** Each influencer sells a themed mystery pack in a finite run with full odds.
- Direct: `InfluencerPacks`, `PackRun`, `OddsEngine`, `PackDropViews`, `BuyViews`
- Uses: `AppNav`, `AuctionBuying`, `BusinessAccount`, `CardViews`, `CaseOpenSheet`, `ChaseBoardView`, `CollectionBuyViews`, `CreatorEconomy`, `CreditCard`, `DetailViews`, `Distributor`, `GameCalendar`, `HubView`, `InfluencerAmbient`, `InfluencerCatalog`, `Influencers`, `InventoryView`, `LookInsideSheet`, `Market`, `MysteryShop`, `MysteryShopViews`, `OddsSheet`, `PackEditions`, `PackOpenView`, `Perks`, `PlayerPacks`, `Plug`, `QuotedPrice`, `RetailOnline`, `SetSections`, `Shorts`, `Storage`, `StoreRunViews`, `StoreTrips`, `Supplies`, `Upgrades`, `Wholesale`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**PACK-02** The draws are without replacement. A relaunch does not change a unit.
- Direct: `OddsEngine`, `PackRun`
- Uses: `BusinessAccount`, `CreatorEconomy`, `InfluencerPacks`, `Influencers`, `PackEditions`, `PlayerPacks`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`

**PACK-03** You open a pack, make an opening video, keep the items, or sell them back.
- Direct: `PackOpenView`, `InfluencerPacks`, `Shorts`
- Uses: `BusinessAccount`, `Callouts`, `CardViews`, `ChallengeRules`, `CoolStuff`, `CreatorEconomy`, `DetailViews`, `EpisodeGiveaway`, `GiveawayPile`, `HitEffects`, `InfluencerAmbient`, `InfluencerCatalog`, `Influencers`, `InventoryView`, `MasterSets`, `MysteryShop`, `OddsEngine`, `PackDropViews`, `PackEditions`, `PackRun`, `Perks`, `Pokedex`, `PokemonBinders`, `QuotedPrice`, `Relationships`, `RipCard`, `RipSettings`, `SeriesSchedule`, `Social`, `Sponsors`, `Storage`, `Upgrades`, `WheelChallenge`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**PACK-04** A limited run never restocks. A run that sells badly closes.
- Direct: `InfluencerPacks`, `PackDropViews`
- Uses: `AppNav`, `BusinessAccount`, `ChaseBoardView`, `CreatorEconomy`, `DetailViews`, `GameCalendar`, `HubView`, `InfluencerAmbient`, `InfluencerCatalog`, `Influencers`, `InventoryView`, `MysteryShop`, `MysteryShopViews`, `OddsEngine`, `OddsSheet`, `PackEditions`, `PackOpenView`, `PackRun`, `Perks`, `Shorts`, `Storage`, `StoreRunViews`. Hubs: `Balance`, `Components`, `GameStore`, `Support`

**PACK-05** A chase board lists the top pulls of each run and the top units that are left.
- Direct: `ChaseBoardView`, `PackRun`
- Uses: `AppNav`, `BusinessAccount`, `CreatorEconomy`, `DetailViews`, `GameCalendar`, `InfluencerPacks`, `Influencers`, `InventoryView`, `OddsEngine`, `PackEditions`, `PlayerPacks`, `Sentiment`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`

**PACK-06** You make your own mystery packs in Pack Studio from items that you own.
- Direct: `PlayerPacks`, `PackStudioViews`, `InventoryView`
- Uses: `AppNav`, `BackRoomView`, `BusinessAccount`, `Callouts`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `ChallengeRules`, `ChaseBoardView`, `CollectionViews`, `ConditionViews`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `Demand`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `GameCalendar`, `GradeFinderView`, `GradingBills`, `Hold`, `HubView`, `InfluencerAmbient`, `InfluencerCallouts`, `Influencers`, `KeepMenu`, `KeepTags`, `Lots`, `MasterSets`, `MoveItems`, `MoveViews`, `MysteryShopViews`, `OddsEngine`, `OddsSheet`, `OfferLotViews`, `PackChannels`, `PackMarketingViews`, `PackRun`, `PackTrust`, `PackView`, `Panels`, `Perks`, `Placement`, `Pokedex`, `PriceChangeViews`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Resubmit`, `SellerLevels`, `SellGradeSheets`, `Sentiment`, `SetPollViews`, `SetSections`, `Shorts`, `SlabViews`, `Social`, `Sponsors`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfViews`, `StoreTrips`, `Supplies`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**PACK-07** The items of a published pack are in escrow. You cannot sell them a second time.
- Direct: `PlayerPacks`, `Inventory`, `Losses`
- Uses: `add_extra_promos.py`, `add_full_art.py`, `AuctionHouse`, `BusinessAccount`, `Callouts`, `CardStore`, `Cars`, `Cases`, `cases.py`, `catalog.py`, `Condition`, `CopyErrors`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `Demand`, `Distributor`, `ErrorPrints`, `EventResume`, `fill_graded.py`, `finish_catalog.py`, `GameCalendar`, `Hold`, `InfluencerAmbient`, `InfluencerCallouts`, `Influencers`, `LocalStores`, `MasterSets`, `OddsEngine`, `PackChannels`, `PackEditions`, `PackRun`, `PackTrust`, `Perks`, `Pokedex`, `PokemonBinders`, `PriceCycle`, `RentedSpace`, `SellerLevels`, `Sentiment`, `set_index.py`, `Shorts`, `SlabViews`, `Social`, `Sponsors`, `StoreConsignment`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Upgrades`, `Weather`. Hubs: `Balance`, `GameStore`, `SetData`, `Shows`, `Support`

**PACK-08** You select how much of the odds the listing shows. You can also lie on the listing.
- Direct: `PlayerPacks`, `PackStudioViews`, `Callouts`
- Uses: `AppNav`, `Auras`, `BusinessAccount`, `ChaseBoardView`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `Demand`, `DetailViews`, `Distributor`, `EventResume`, `Flippers`, `GameCalendar`, `Haggling`, `HubView`, `InfluencerAmbient`, `InfluencerCallouts`, `Influencers`, `InventoryView`, `LocalStores`, `Messages`, `MysteryShopViews`, `OddsEngine`, `OddsSheet`, `PackChannels`, `PackMarketingViews`, `PackRun`, `PackTrust`, `Perks`, `Pokedex`, `Relationships`, `RipShip`, `Rivals`, `SellerLevels`, `Sentiment`, `Shorts`, `Social`, `Sponsors`, `StoreTrips`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**PACK-09** You sell packs online, by a social campaign, at a convention booth, or in your store.
- Direct: `PackChannels`, `PlayerPacks`, `Shows`, `CardStore`, `ShowTableStage`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardViews`, `Cases`, `Collabs`, `CollectionBuyViews`, `Collections`, `Condition`, `ConditionViews`, `ContactFavors`, `ContactVisits`, `ContactWants`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `CreditCard`, `Demand`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `GoodsDetailSheet`, `GradingBills`, `Haggling`, `HubView`, `InfluencerAmbient`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `Introductions`, `InventoryView`, `Job`, `KeepMenu`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `NewItemsViews`, `OddsEngine`, `PackEditions`, `Packing`, `PackRun`, `PackStudioViews`, `PackTrust`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `Pokedex`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuickShift`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `SetSections`, `ShopTies`, `Shorts`, `Showcase`, `ShowGoodsDetail`, `ShowItemViews`, `Social`, `Sponsors`, `Stashes`, `StashPanel`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreContacts`, `StoreEvents`, `StoreExtras`, `StoreFloor`, `StoreHours`, `StoreLease`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vending`, `Vendors`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**PACK-10** You market a pack with a post, a paid promotion, or a free pack for a video.
- Direct: `PackChannels`, `Collabs`, `PackMarketingViews`, `CollabViews`
- Uses: `Auras`, `Callouts`, `CardStore`, `CounterEvents`, `CreatorEconomy`, `DetailViews`, `FavorLedger`, `GameCalendar`, `HubView`, `InfluencerAmbient`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `OddsEngine`, `PackRun`, `PackStudioViews`, `PackTrust`, `Perks`, `PlayerPacks`, `Relationships`, `Shorts`, `Social`, `StoreBusiness`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**PACK-11** Buyers review each pack. A Trust Score limits the run size and the sales.
- Direct: `PackTrust`, `PlayerPacks`, `PackStudioViews`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `ChaseBoardView`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `Demand`, `DetailViews`, `Distributor`, `EventResume`, `GameCalendar`, `HubView`, `InfluencerAmbient`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `InventoryView`, `MysteryShopViews`, `OddsEngine`, `OddsSheet`, `PackChannels`, `PackMarketingViews`, `PackRun`, `Perks`, `Pokedex`, `SellerLevels`, `Sentiment`, `Shorts`, `Social`, `Sponsors`, `StoreTrips`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**PACK-12** A run of junk packs ends in a full refund and a ban on new packs.
- Direct: `PlayerPacks`, `PackTrust`
- Uses: `BusinessAccount`, `Callouts`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `Demand`, `Distributor`, `EventResume`, `GameCalendar`, `InfluencerAmbient`, `InfluencerCallouts`, `InfluencerCatalog`, `Influencers`, `OddsEngine`, `PackChannels`, `PackRun`, `Perks`, `Pokedex`, `SellerLevels`, `Sentiment`, `Shorts`, `Social`, `Sponsors`, `StoreTrips`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`

**PACK-13** A watchdog influencer can test your packs and give a Verified Odds seal.
- Direct: `PackTrust`, `Perks`, `PackStudioViews`
- Uses: `AppNav`, `ChaseBoardView`, `CreatorEconomy`, `DetailViews`, `GameCalendar`, `HubView`, `Hunting`, `InfluencerCatalog`, `Influencers`, `InventoryView`, `LocalStores`, `MysteryShopViews`, `OddsEngine`, `OddsSheet`, `PackMarketingViews`, `PackRun`, `PlayerPacks`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**PACK-14** A limited run is a numbered edition. The next edition opens 364 days or more after the close.
- Direct: `PackEditions`, `InfluencerPacks`, `PackDropViews`
- Uses: `AppNav`, `BusinessAccount`, `ChaseBoardView`, `CreatorEconomy`, `DetailViews`, `GameCalendar`, `HubView`, `InfluencerAmbient`, `InfluencerCatalog`, `Influencers`, `InventoryView`, `MysteryShop`, `MysteryShopViews`, `OddsEngine`, `OddsSheet`, `PackOpenView`, `PackRun`, `Perks`, `Shorts`, `Storage`, `StoreRunViews`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**PACK-15** An item from a numbered edition keeps the name of the product and the edition.
- Direct: `PackEditions`, `Inventory`, `DetailViews`
- Uses: `add_extra_promos.py`, `add_full_art.py`, `AppNav`, `AuctionHouse`, `AuctionsView`, `AuctionViews`, `BusinessAccount`, `CardStore`, `CardViews`, `CaseOpenSheet`, `Cases`, `cases.py`, `catalog.py`, `Charts`, `CollectionViews`, `Condition`, `ConditionViews`, `Consignment`, `CopyErrors`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `EpisodeGiveaway`, `ErrorPrints`, `fill_graded.py`, `finish_catalog.py`, `Flippers`, `GameCalendar`, `Giveaway`, `GiveawayPile`, `GradeFinder`, `GradingBills`, `HubView`, `InfluencerAmbient`, `InfluencerCatalog`, `InfluencerPacks`, `Influencers`, `InventoryView`, `KeepMenu`, `LocalStores`, `LookInsideSheet`, `MasterSets`, `MoveItems`, `MoveViews`, `MysteryShop`, `OddsEngine`, `OfferLotViews`, `PackRun`, `Panels`, `Perks`, `PokemonBinders`, `PriceCycle`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `RetailOnline`, `SellGradeSheets`, `set_index.py`, `Showcase`, `SlabViews`, `Social`, `SocialViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfControls`, `StoreShelfViews`, `Supplies`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `SetData`, `Support`


## People, reputation, and messages

```mermaid
flowchart LR
  PEOPLE0(["PEOPLE-01, 05"])
  PEOPLE1(["PEOPLE-02..03"])
  PEOPLE2(["PEOPLE-04, 11"])
  PEOPLE3(["PEOPLE-06"])
  PEOPLE4(["PEOPLE-07"])
  PEOPLE5(["PEOPLE-08"])
  PEOPLE6(["PEOPLE-09"])
  PEOPLE7(["PEOPLE-10"])
  PEOPLE8(["PEOPLE-12"])
  PEOPLE9(["PEOPLE-13"])
  PEOPLE10(["PEOPLE-14"])
  PEOPLE11(["PEOPLE-15"])
  f_AskContactSheet["AskContactSheet"]
  f_ContactsView["ContactsView"]
  f_DailySceneSheet["DailySceneSheet"]
  f_FavorsBox["FavorsBox"]
  f_InboxView["InboxView"]
  f_IntroSheet["IntroSheet"]
  f_MessagesView["MessagesView"]
  f_ContactAsks["ContactAsks"]
  f_ContactFavors["ContactFavors"]
  f_ContactNetwork["ContactNetwork"]
  f_ContactVisits["ContactVisits"]
  f_ContactWants["ContactWants"]
  f_DailyScenes["DailyScenes"]
  f_Haggling["Haggling"]
  f_Introductions["Introductions"]
  f_Messages["Messages"]
  f_Relationships["Relationships"]
  f_Rumors["Rumors"]
  f_Shows["Shows"]
  f_Social["Social"]
  f_StoreContacts["StoreContacts"]
  PEOPLE0 --> f_ContactsView
  PEOPLE0 --> f_Relationships
  PEOPLE1 --> f_ContactsView
  PEOPLE1 --> f_ContactNetwork
  PEOPLE1 --> f_Relationships
  PEOPLE2 --> f_ContactsView
  PEOPLE2 --> f_ContactNetwork
  PEOPLE3 --> f_AskContactSheet
  PEOPLE3 --> f_ContactAsks
  PEOPLE4 --> f_ContactsView
  PEOPLE4 --> f_ContactWants
  PEOPLE5 --> f_FavorsBox
  PEOPLE5 --> f_InboxView
  PEOPLE5 --> f_ContactFavors
  PEOPLE6 --> f_IntroSheet
  PEOPLE6 --> f_Introductions
  PEOPLE7 --> f_ContactVisits
  PEOPLE7 --> f_Shows
  PEOPLE7 --> f_StoreContacts
  PEOPLE8 --> f_MessagesView
  PEOPLE8 --> f_Messages
  PEOPLE8 --> f_Rumors
  PEOPLE9 --> f_DailySceneSheet
  PEOPLE9 --> f_DailyScenes
  PEOPLE10 --> f_Haggling
  PEOPLE10 --> f_Relationships
  PEOPLE11 --> f_Haggling
  PEOPLE11 --> f_Social
  f_ContactsView -.-> f_Relationships
  f_Shows -.-> f_Relationships
  f_ContactNetwork -.-> f_Relationships
  f_Shows -.-> f_Haggling
  f_Introductions -.-> f_Relationships
  f_ContactsView -.-> f_ContactNetwork
  f_DailySceneSheet -.-> f_DailyScenes
  f_MessagesView -.-> f_Messages
  f_FavorsBox -.-> f_ContactFavors
  f_AskContactSheet -.-> f_ContactAsks
  f_ContactFavors -.-> f_Relationships
  f_ContactAsks -.-> f_Relationships
  f_ContactVisits -.-> f_Relationships
  f_StoreContacts -.-> f_ContactWants
  f_IntroSheet -.-> f_Relationships
  f_AskContactSheet -.-> f_Relationships
  f_Rumors -.-> f_Messages
  f_Shows -.-> f_Rumors
  f_StoreContacts -.-> f_Relationships
  f_Introductions -.-> f_ContactNetwork
  f_ContactWants -.-> f_Relationships
  f_Introductions -.-> f_Messages
  f_IntroSheet -.-> f_ContactNetwork
  f_AskContactSheet -.-> f_ContactNetwork
  f_ContactAsks -.-> f_Messages
  f_DailyScenes -.-> f_Social
  f_Messages -.-> f_Relationships
  f_Relationships -.-> f_Haggling
  f_Relationships -.-> f_Introductions
  f_Shows -.-> f_Social
  f_ContactsView -.-> f_ContactWants
  f_InboxView -.-> f_Messages
  f_IntroSheet -.-> f_Introductions
  f_MessagesView -.-> f_ContactAsks
  f_ContactNetwork -.-> f_ContactWants
  f_ContactVisits -.-> f_ContactNetwork
  f_Haggling -.-> f_Social
  f_Messages -.-> f_Social
  f_Relationships -.-> f_ContactNetwork
  f_Relationships -.-> f_ContactVisits
```

The diagram omits 41 weaker dependencies.

**PEOPLE-01** Reputation has tiers that unlock content.
- Direct: `Relationships`, `ContactsView`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `Condition`, `ContactAsks`, `ContactFavors`, `ContactNetwork`, `ContactVisits`, `ContactWants`, `DetailViews`, `FavorsBox`, `Haggling`, `Introductions`, `IntroSheet`, `KeepTags`, `LocalStores`, `Market`, `QuotedPrice`, `Quotes`, `SetSections`, `Social`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**PEOPLE-02** A contact book remembers people, with a level and a size limit.
- Direct: `Relationships`, `ContactNetwork`, `ContactsView`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `Condition`, `ContactAsks`, `ContactFavors`, `ContactVisits`, `ContactWants`, `DetailViews`, `FavorsBox`, `Haggling`, `Introductions`, `IntroSheet`, `KeepTags`, `LocalStores`, `Market`, `QuotedPrice`, `Quotes`, `SetSections`, `Social`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**PEOPLE-03** Contacts have interests, a specialty, and influence.
- Direct: `Relationships`, `ContactNetwork`, `ContactsView`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `Condition`, `ContactAsks`, `ContactFavors`, `ContactVisits`, `ContactWants`, `DetailViews`, `FavorsBox`, `Haggling`, `Introductions`, `IntroSheet`, `KeepTags`, `LocalStores`, `Market`, `QuotedPrice`, `Quotes`, `SetSections`, `Social`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**PEOPLE-04** You search, filter, and sort contacts.
- Direct: `ContactNetwork`, `ContactsView`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `ContactFavors`, `ContactWants`, `DetailViews`, `FavorsBox`, `IntroSheet`, `LocalStores`, `QuotedPrice`, `Relationships`, `SetSections`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**PEOPLE-05** You keep a want list.
- Direct: `Relationships`, `ContactsView`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `Condition`, `ContactAsks`, `ContactFavors`, `ContactNetwork`, `ContactVisits`, `ContactWants`, `DetailViews`, `FavorsBox`, `Haggling`, `Introductions`, `IntroSheet`, `KeepTags`, `LocalStores`, `Market`, `QuotedPrice`, `Quotes`, `SetSections`, `Social`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**PEOPLE-06** You ask contacts to find a card.
- Direct: `ContactAsks`, `AskContactSheet`
- Uses: `ContactFavors`, `ContactNetwork`, `ContactsView`, `LocalStores`, `Messages`, `Relationships`, `SetSections`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**PEOPLE-07** Contacts hunt for items. You can fill their wants.
- Direct: `ContactWants`, `ContactsView`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `ContactAsks`, `ContactFavors`, `ContactNetwork`, `DetailViews`, `FavorsBox`, `IntroSheet`, `LocalStores`, `QuotedPrice`, `Relationships`, `SetSections`, `Upgrades`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**PEOPLE-08** Contacts ask favors, and they can owe you.
- Direct: `ContactFavors`, `FavorsBox`, `InboxView`
- Uses: `AppNav`, `BusinessAccount`, `ContactWants`, `CostViews`, `CreditCard`, `DetailViews`, `GradingBills`, `Inbox`, `InventoryView`, `LocalStores`, `Lots`, `Meetups`, `Messages`, `MessagesView`, `OfferLotViews`, `Offers`, `Pokedex`, `Relationships`, `Sales`, `Social`, `Travel`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**PEOPLE-09** A contact can introduce you to new people.
- Direct: `Introductions`, `IntroSheet`
- Uses: `CardStore`, `Collections`, `ContactFavors`, `ContactNetwork`, `ContactsView`, `DetailViews`, `Distributor`, `LocalStores`, `Messages`, `Relationships`, `SetSections`, `Social`, `StoreContacts`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**PEOPLE-10** Contacts visit your table or store and bring friends.
- Direct: `ContactVisits`, `StoreContacts`, `Shows`
- Uses: `AuctionBuying`, `AuctionHouse`, `Auras`, `BoxContents`, `BusinessAccount`, `BusinessName`, `Callouts`, `CardStore`, `Cases`, `Collabs`, `Collections`, `Condition`, `ContactFavors`, `ContactNetwork`, `ContactWants`, `CounterEvents`, `Counterfeits`, `CounterScenes`, `CreatorEconomy`, `Distributor`, `EventResume`, `Events`, `FleaMarket`, `Flippers`, `FloorRunner`, `GameCalendar`, `GarageSales`, `Haggling`, `HubView`, `InfluencerAmbient`, `Influencers`, `Job`, `KeepTags`, `LateGame`, `LiveStream`, `LocalStores`, `Losses`, `Market`, `MasterSets`, `Meets`, `PackChannels`, `PackEditions`, `Packing`, `PackRun`, `Payments`, `Perks`, `PersonalCollection`, `Plug`, `PriceCycle`, `PrintRuns`, `QuotedPrice`, `Quotes`, `Relationships`, `Retail`, `RipSettings`, `RipShip`, `Rivals`, `Rumors`, `Sales`, `Shorts`, `Showcase`, `Social`, `Stashes`, `Storage`, `StoreAttention`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreTrips`, `Supplies`, `Taxes`, `Travel`, `Upgrades`, `Vendors`, `Weather`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Support`

**PEOPLE-11** You check in with contacts. Old contacts fade.
- Direct: `ContactNetwork`, `ContactsView`
- Uses: `AppNav`, `Callouts`, `CalloutViews`, `ContactFavors`, `ContactWants`, `DetailViews`, `FavorsBox`, `IntroSheet`, `LocalStores`, `QuotedPrice`, `Relationships`, `SetSections`, `Upgrades`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**PEOPLE-12** Direct messages bring offers, requests, trades, and rumors.
- Direct: `Messages`, `MessagesView`, `Rumors`
- Uses: `AskContactSheet`, `CardViews`, `Collections`, `ContactAsks`, `CostViews`, `Counterfeits`, `DetailViews`, `ErrorPrints`, `FavorsBox`, `Meets`, `Packing`, `Pokedex`, `PriceCycle`, `QuotedPrice`, `Quotes`, `Relationships`, `Social`, `StoreAttention`, `Vendors`, `WorkDeals`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**PEOPLE-13** A scene of the day gives you a choice, for example a lost binder or a fake card.
- Direct: `DailyScenes`, `DailySceneSheet`
- Uses: `BusinessAccount`, `Callouts`, `CardViews`, `Cars`, `Collections`, `ContactAsks`, `CostViews`, `Counterfeits`, `GarageSales`, `Haggling`, `InventoryView`, `LivingCosts`, `Pokedex`, `PrintRuns`, `Relationships`, `Retail`, `RipCard`, `Sales`, `Social`, `Vendors`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**PEOPLE-14** Your deal fairness changes your reputation.
- Direct: `Haggling`, `Relationships`
- Uses: `Callouts`, `Condition`, `ContactAsks`, `ContactFavors`, `ContactNetwork`, `ContactVisits`, `ContactWants`, `Introductions`, `KeepTags`, `LocalStores`, `Market`, `Messages`, `Quotes`, `Social`, `Upgrades`, `Vendors`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**PEOPLE-15** Deal stories can become posts later.
- Direct: `Haggling`, `Social`
- Uses: `Callouts`, `Giveaway`, `InfluencerCallouts`, `Influencers`, `Introductions`, `Messages`, `PriceCycle`, `Relationships`, `Shorts`, `Sponsors`, `StoreAttention`, `Upgrades`. Hubs: `Balance`, `GameStore`, `Inventory`, `Shows`, `Support`


## Theft, damage, and insurance

```mermaid
flowchart LR
  LOSS0(["LOSS-01"])
  LOSS1(["LOSS-02"])
  LOSS2(["LOSS-03"])
  LOSS3(["LOSS-04"])
  f_CardStoreView["CardStoreView"]
  f_WalletView["WalletView"]
  f_Losses["Losses"]
  f_StoreEvents["StoreEvents"]
  LOSS0 --> f_Losses
  LOSS0 --> f_StoreEvents
  LOSS1 --> f_Losses
  LOSS2 --> f_WalletView
  LOSS2 --> f_Losses
  LOSS3 --> f_CardStoreView
  LOSS3 --> f_WalletView
  LOSS3 --> f_Losses
  f_WalletView -.-> f_Losses
  f_StoreEvents -.-> f_Losses
```

**LOSS-01** Theft can occur at shows, from your car, at home, in storage, and at your store.
- Direct: `Losses`, `StoreEvents`
- Uses: `BusinessAccount`, `CardStore`, `Cars`, `Condition`, `Counterfeits`, `DistributionLadder`, `EventResume`, `Hold`, `PlayerPacks`, `Relationships`, `ShopTies`, `Sponsors`, `StoreAttention`, `StoreBuying`, `StoreConsignment`, `StoreExtras`, `StoreFloor`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Upgrades`, `Weather`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Shows`

**LOSS-02** Water damage can harm raw cards.
- Direct: `Losses`
- Uses: `CardStore`, `Cars`, `Condition`, `Counterfeits`, `EventResume`, `Hold`, `PlayerPacks`, `Sponsors`, `StoreConsignment`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `Upgrades`, `Weather`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Shows`

**LOSS-03** You buy collection insurance and file claims.
- Direct: `Losses`, `WalletView`
- Uses: `AppNav`, `Bank`, `BusinessAccount`, `BusinessAccountViews`, `CardStore`, `Cars`, `Charts`, `Condition`, `Counterfeits`, `Debt`, `DetailViews`, `EventResume`, `FinanceViews`, `Hold`, `InventoryView`, `Panels`, `PlayerPacks`, `SellerLevels`, `SellerLevelViews`, `Sponsors`, `StoreConsignment`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `TaxBox`, `Upgrades`, `Vehicles`, `Weather`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**LOSS-04** A store stock rider insures sealed stock.
- Direct: `Losses`, `WalletView`, `CardStoreView`
- Uses: `AppNav`, `Bank`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `CardStore`, `Cars`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `Charts`, `Collabs`, `Condition`, `CostViews`, `CounterEventViews`, `Counterfeits`, `Debt`, `DetailViews`, `Distributor`, `EventResume`, `FinanceViews`, `FloorRunner`, `GameCalendar`, `Hold`, `HubView`, `Inbox`, `InventoryView`, `MoveItems`, `Panels`, `PlayerPacks`, `PullListBox`, `QuotedPrice`, `Quotes`, `SellerLevels`, `SellerLevelViews`, `SellGradeSheets`, `SetPollViews`, `SetSections`, `Showcase`, `ShowItemViews`, `Sponsors`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEventsBox`, `StoreFloor`, `StoreGrowthViews`, `StoreHours`, `StoreLease`, `StoreOpening`, `StorePricing`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `TaxBox`, `Upgrades`, `Vehicles`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Upgrades

```mermaid
flowchart LR
  UPG0(["UPG-01..03, 06..08, 10..13"])
  UPG1(["UPG-04"])
  UPG2(["UPG-05"])
  UPG3(["UPG-09"])
  f_UpgradesView["UpgradesView"]
  f_ConditionViews["ConditionViews"]
  f_DetailViews["DetailViews"]
  f_Packing["Packing"]
  f_Upgrades["Upgrades"]
  UPG0 --> f_UpgradesView
  UPG0 --> f_Upgrades
  UPG1 --> f_UpgradesView
  UPG1 --> f_ConditionViews
  UPG1 --> f_DetailViews
  UPG1 --> f_Upgrades
  UPG2 --> f_UpgradesView
  UPG2 --> f_ConditionViews
  UPG2 --> f_Upgrades
  UPG3 --> f_UpgradesView
  UPG3 --> f_Packing
  UPG3 --> f_Upgrades
  f_UpgradesView -.-> f_Upgrades
  f_DetailViews -.-> f_Upgrades
  f_Packing -.-> f_Upgrades
  f_Upgrades -.-> f_Packing
  f_DetailViews -.-> f_ConditionViews
  f_UpgradesView -.-> f_DetailViews
```

**UPG-01** The Upgrades screen sells one-time upgrades. A badge shows new ones.
- Direct: `Upgrades`, `UpgradesView`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `DetailViews`, `FlipperViews`, `InventoryView`, `LateGame`, `Losses`, `Packing`, `Payments`, `Perks`, `Quotes`, `RipShip`, `SellerLevels`, `Shorts`, `Showcase`, `Social`, `StorePricing`, `StoreUpgrades`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**UPG-02** Information: Expected value readout, Grade estimate service, Price tracker app, Comps subscription, and Error card guide.
- Direct: `Upgrades`, `UpgradesView`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `DetailViews`, `FlipperViews`, `InventoryView`, `LateGame`, `Losses`, `Packing`, `Payments`, `Perks`, `Quotes`, `RipShip`, `SellerLevels`, `Shorts`, `Showcase`, `Social`, `StorePricing`, `StoreUpgrades`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**UPG-03** Information: Reprint radar, Sales analytics, Seller research, Lot appraisal app, and Saved eBay searches.
- Direct: `Upgrades`, `UpgradesView`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `DetailViews`, `FlipperViews`, `InventoryView`, `LateGame`, `Losses`, `Packing`, `Payments`, `Perks`, `Quotes`, `RipShip`, `SellerLevels`, `Shorts`, `Showcase`, `Social`, `StorePricing`, `StoreUpgrades`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**UPG-04** Card tools: Corner loupe, Edge light, Raking lamp, Authentication tool, UV light, and Seal inspection kit.
- Direct: `Upgrades`, `UpgradesView`, `ConditionViews`, `DetailViews`
- Uses: `AppNav`, `AuctionHouse`, `AuctionsView`, `AuctionViews`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `CardViews`, `Cars`, `CaseOpenSheet`, `Cases`, `Charts`, `Collections`, `CollectionViews`, `Condition`, `Consignment`, `Counterfeits`, `CreditCard`, `EpisodeGiveaway`, `ErrorPrints`, `Flippers`, `FlipperViews`, `GameCalendar`, `Giveaway`, `GiveawayPile`, `GradeFinder`, `GradingBills`, `HubView`, `Influencers`, `InventoryView`, `KeepMenu`, `LateGame`, `LookInsideSheet`, `Losses`, `MasterSets`, `MoveItems`, `MoveViews`, `OfferLotViews`, `PackEditions`, `Packing`, `Panels`, `Payments`, `Perks`, `PrintRuns`, `ProtectAnimation`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `RetailOnline`, `RipShip`, `SellerLevels`, `SellGradeSheets`, `Shorts`, `Showcase`, `SlabViews`, `Social`, `SocialViews`, `Storage`, `StoreBackRoom`, `StorePricing`, `StoreShelfControls`, `StoreShelfViews`, `StoreUpgrades`, `Supplies`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**UPG-05** Centering tools: centering ruler and centering scanner.
- Direct: `Upgrades`, `UpgradesView`, `ConditionViews`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `Condition`, `DetailViews`, `FlipperViews`, `GradeFinder`, `InventoryView`, `LateGame`, `Losses`, `Packing`, `Payments`, `Perks`, `Quotes`, `RipShip`, `SellerLevels`, `Shorts`, `Showcase`, `Social`, `StorePricing`, `StoreUpgrades`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**UPG-06** Buying: Drop alert Discord, Restock alert bot, Checkout bot, Machine map app, and Purchase records app.
- Direct: `Upgrades`, `UpgradesView`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `DetailViews`, `FlipperViews`, `InventoryView`, `LateGame`, `Losses`, `Packing`, `Payments`, `Perks`, `Quotes`, `RipShip`, `SellerLevels`, `Shorts`, `Showcase`, `Social`, `StorePricing`, `StoreUpgrades`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**UPG-07** Selling: Shipping scale and label printer, TCGplayer auto-repricer, TCGplayer Pro seller, Card reader, and Store website.
- Direct: `Upgrades`, `UpgradesView`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `DetailViews`, `FlipperViews`, `InventoryView`, `LateGame`, `Losses`, `Packing`, `Payments`, `Perks`, `Quotes`, `RipShip`, `SellerLevels`, `Shorts`, `Showcase`, `Social`, `StorePricing`, `StoreUpgrades`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**UPG-08** Video: Studio lights, Camera kit, Editing software, Overhead camera, and Shipping station.
- Direct: `Upgrades`, `UpgradesView`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `DetailViews`, `FlipperViews`, `InventoryView`, `LateGame`, `Losses`, `Packing`, `Payments`, `Perks`, `Quotes`, `RipShip`, `SellerLevels`, `Shorts`, `Showcase`, `Social`, `StorePricing`, `StoreUpgrades`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**UPG-09** Carry: Vendor binder, Slab case, Folding cart, Hand truck, Cargo van, and Dry bag.
- Direct: `Upgrades`, `UpgradesView`, `Packing`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `DetailViews`, `FlipperViews`, `InventoryView`, `LateGame`, `LivingCosts`, `Losses`, `Payments`, `Perks`, `Quotes`, `RipShip`, `SellerLevels`, `Shorts`, `Showcase`, `Social`, `StoreHours`, `StorePricing`, `StoreUpgrades`, `Travel`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**UPG-10** Show table: Premium booth, Slab stands, LED light bar, Table cloth and banner, and Locked display case.
- Direct: `Upgrades`, `UpgradesView`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `DetailViews`, `FlipperViews`, `InventoryView`, `LateGame`, `Losses`, `Packing`, `Payments`, `Perks`, `Quotes`, `RipShip`, `SellerLevels`, `Shorts`, `Showcase`, `Social`, `StorePricing`, `StoreUpgrades`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**UPG-11** Home: Dehumidifier, Fire safe, Your own warehouse, and Buy a home.
- Direct: `Upgrades`, `UpgradesView`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `DetailViews`, `FlipperViews`, `InventoryView`, `LateGame`, `Losses`, `Packing`, `Payments`, `Perks`, `Quotes`, `RipShip`, `SellerLevels`, `Shorts`, `Showcase`, `Social`, `StorePricing`, `StoreUpgrades`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**UPG-12** Other: A better car, Traffic app, U-lock, Display case, and Premium master set binder.
- Direct: `Upgrades`, `UpgradesView`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `DetailViews`, `FlipperViews`, `InventoryView`, `LateGame`, `Losses`, `Packing`, `Payments`, `Perks`, `Quotes`, `RipShip`, `SellerLevels`, `Shorts`, `Showcase`, `Social`, `StorePricing`, `StoreUpgrades`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**UPG-13** Other: Contact book, Big contact book, PSA membership, Sorting trays, Bulk broker, and Supply wholesale account.
- Direct: `Upgrades`, `UpgradesView`
- Uses: `AppNav`, `BusinessAccount`, `Callouts`, `Camping`, `CardStore`, `Cars`, `Cases`, `Collections`, `DetailViews`, `FlipperViews`, `InventoryView`, `LateGame`, `Losses`, `Packing`, `Payments`, `Perks`, `Quotes`, `RipShip`, `SellerLevels`, `Shorts`, `Showcase`, `Social`, `StorePricing`, `StoreUpgrades`, `Vehicles`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`


## Settings, feel, and accessibility

```mermaid
flowchart LR
  FEEL0(["FEEL-01"])
  FEEL1(["FEEL-02"])
  FEEL2(["FEEL-03"])
  FEEL3(["FEEL-04"])
  FEEL4(["FEEL-05"])
  FEEL5(["FEEL-06"])
  FEEL6(["FEEL-07"])
  FEEL7(["FEEL-08"])
  FEEL8(["FEEL-09"])
  FEEL9(["FEEL-10"])
  FEEL10(["FEEL-11"])
  FEEL11(["FEEL-12"])
  f_AppNav["AppNav"]
  f_CardStoreView["CardStoreView"]
  f_HubOverview["HubOverview"]
  f_HubView["HubView"]
  f_PaymentViews["PaymentViews"]
  f_SettingsView["SettingsView"]
  f_UpgradesView["UpgradesView"]
  f_InventoryView["InventoryView"]
  f_BusinessName["BusinessName"]
  f_EventResume["EventResume"]
  f_GameStore["GameStore"]
  f_LiveAuction["LiveAuction"]
  f_Payments["Payments"]
  f_RipSettings["RipSettings"]
  f_PokeVendorApp["PokeVendorApp"]
  f_HitEffects["HitEffects"]
  f_HitFlourishes["HitFlourishes"]
  f_ShowDayView["ShowDayView"]
  f_ShowSetupStage["ShowSetupStage"]
  f_ShowTableStage["ShowTableStage"]
  f_Charts["Charts"]
  f_Components["Components"]
  f_Support["Support"]
  FEEL0 --> f_SettingsView
  FEEL0 --> f_RipSettings
  FEEL1 --> f_PaymentViews
  FEEL1 --> f_SettingsView
  FEEL1 --> f_Payments
  FEEL2 --> f_SettingsView
  FEEL2 --> f_BusinessName
  FEEL3 --> f_SettingsView
  FEEL3 --> f_UpgradesView
  FEEL4 --> f_PokeVendorApp
  FEEL4 --> f_Support
  FEEL5 --> f_HitEffects
  FEEL5 --> f_HitFlourishes
  FEEL5 --> f_Support
  FEEL6 --> f_Support
  FEEL7 --> f_AppNav
  FEEL7 --> f_Charts
  FEEL7 --> f_Components
  FEEL7 --> f_Support
  FEEL8 --> f_Components
  FEEL8 --> f_Support
  FEEL9 --> f_Charts
  FEEL9 --> f_Components
  FEEL9 --> f_Support
  FEEL10 --> f_CardStoreView
  FEEL10 --> f_HubOverview
  FEEL10 --> f_HubView
  FEEL10 --> f_InventoryView
  FEEL10 --> f_ShowDayView
  FEEL10 --> f_ShowSetupStage
  FEEL10 --> f_ShowTableStage
  FEEL10 --> f_Components
  FEEL11 --> f_AppNav
  FEEL11 --> f_EventResume
  FEEL11 --> f_GameStore
  FEEL11 --> f_LiveAuction
  f_HubView -.-> f_AppNav
  f_SettingsView -.-> f_RipSettings
  f_HubOverview -.-> f_AppNav
  f_InventoryView -.-> f_AppNav
  f_CardStoreView -.-> f_InventoryView
  f_HubView -.-> f_HubOverview
  f_PaymentViews -.-> f_Payments
  f_CardStoreView -.-> f_AppNav
  f_UpgradesView -.-> f_AppNav
  f_HitEffects -.-> f_HitFlourishes
  f_AppNav -.-> f_InventoryView
  f_SettingsView -.-> f_AppNav
  f_SettingsView -.-> f_BusinessName
  f_GameStore -.-> f_Payments
  f_HitFlourishes -.-> f_HitEffects
  f_ShowSetupStage -.-> f_InventoryView
  f_HubView -.-> f_InventoryView
  f_GameStore -.-> f_EventResume
  f_ShowDayView -.-> f_EventResume
  f_ShowSetupStage -.-> f_Payments
  f_ShowTableStage -.-> f_InventoryView
  f_Components -.-> f_InventoryView
  f_AppNav -.-> f_CardStoreView
  f_AppNav -.-> f_SettingsView
  f_AppNav -.-> f_UpgradesView
  f_CardStoreView -.-> f_HubView
  f_CardStoreView -.-> f_EventResume
  f_HubOverview -.-> f_HubView
  f_HubView -.-> f_EventResume
  f_HubView -.-> f_LiveAuction
  f_HubView -.-> f_ShowDayView
  f_HubView -.-> f_Charts
  f_UpgradesView -.-> f_InventoryView
  f_GameStore -.-> f_LiveAuction
  f_GameStore -.-> f_RipSettings
  f_PokeVendorApp -.-> f_AppNav
  f_PokeVendorApp -.-> f_HubView
  f_ShowDayView -.-> f_AppNav
  f_ShowDayView -.-> f_ShowSetupStage
  f_ShowDayView -.-> f_ShowTableStage
```

The diagram omits 2 weaker dependencies.

**FEEL-01** Settings sets the default rip mode and the stop rule for each set.
- Direct: `SettingsView`, `RipSettings`
- Uses: `AppNav`, `BusinessAccount`, `BusinessName`, `GameCalendar`, `RipCard`, `Supplies`, `Upgrades`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `SetData`, `Support`

**FEEL-02** Settings sets the payment methods you accept.
- Direct: `SettingsView`, `Payments`, `PaymentViews`
- Uses: `AppNav`, `BusinessAccount`, `BusinessName`, `GameCalendar`, `RipSettings`, `Sales`, `StorePricing`, `Supplies`, `Taxes`, `Upgrades`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Support`

**FEEL-03** Settings sets and renames your business name.
- Direct: `SettingsView`, `BusinessName`
- Uses: `AppNav`, `GameCalendar`, `RipSettings`, `Supplies`, `Upgrades`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**FEEL-04** Settings shows your play record and opens Upgrades.
- Direct: `SettingsView`, `UpgradesView`
- Uses: `AppNav`, `BusinessName`, `CardStore`, `Cars`, `DetailViews`, `FlipperViews`, `GameCalendar`, `InventoryView`, `Quotes`, `RipSettings`, `Social`, `Supplies`, `Upgrades`, `Vending`. Hubs: `Balance`, `Components`, `GameStore`, `Inventory`, `Shows`, `Support`

**FEEL-05** The app uses a dark theme.
- Direct: `PokeVendorApp`, `Support`
- Uses: `AppNav`, `destamp.py`, `FoilGallery`, `HangReports`, `HubView`, `Losses`, `MarkGallery`. Hubs: `GameStore`

**FEEL-06** Haptics react to taps, hits, sales, losses, reveals, and tears.
- Direct: `Support`, `HitEffects`, `HitFlourishes`
- Uses: `CardFinish`, `CardViews`, `destamp.py`, `HitFlourishesMore`, `MasterSets`, `QuotedPrice`, `RarityMark`, `RipCard`, `Shorts`. Hubs: `Inventory`, `SetData`

**FEEL-07** The game has no sound.
- Direct: `Support`
- Uses: `destamp.py`

**FEEL-08** Screens use zoom transitions, rolling numbers, and sparklines.
- Direct: `AppNav`, `Support`, `Components`, `Charts`
- Uses: `AuctionsView`, `BackRoomView`, `BankView`, `BusinessView`, `BuyViews`, `CalendarView`, `CalloutViews`, `CardStoreView`, `ChainSitesView`, `ChaseBoardView`, `CollectionViews`, `ContactsView`, `destamp.py`, `DetailViews`, `GettingAroundView`, `GoalsMarketViews`, `GoView`, `GradeFinderView`, `InboxView`, `InfluencerAmbientViews`, `InfluencerViews`, `InventoryView`, `Job`, `JobView`, `LiveStream`, `LoansView`, `LocalStores`, `MarketCallsView`, `MessagesView`, `MysteryShopViews`, `OpportunityView`, `PackDropViews`, `PackStudioViews`, `PokemonBinderViews`, `PriceCycle`, `RentalViews`, `RipModel`, `RipShip`, `SetPollViews`, `SettingsView`, `ShipQueueView`, `Shorts`, `SocialViews`, `SponsorDirectoryView`, `StorageView`, `StoreRunViews`, `SuppliesViews`, `UIFixtures`, `UpgradesView`, `VendingViews`, `WalletView`, `WholesaleViews`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Shows`

**FEEL-09** Buttons shake, pulse, or sink as feedback.
- Direct: `Components`, `Support`
- Uses: `AppNav`, `destamp.py`, `DetailViews`, `InventoryView`, `Job`. Hubs: `Balance`, `GameStore`

**FEEL-10** Reduce Motion stops or calms animations.
- Direct: `Support`, `Charts`, `Components`
- Uses: `AppNav`, `destamp.py`, `DetailViews`, `GoalsMarketViews`, `InventoryView`, `Job`, `PriceCycle`. Hubs: `Balance`, `GameStore`, `SetData`

**FEEL-11** Layouts adapt to large accessibility text sizes.
- Direct: `Components`, `ShowDayView`, `ShowTableStage`, `ShowSetupStage`, `InventoryView`, `HubOverview`, `HubView`, `CardStoreView`
- Uses: `AppNav`, `AuctionBuying`, `AuraViews`, `BackRoomView`, `Bank`, `Bills`, `BusinessAccount`, `BusinessAccountViews`, `BusinessView`, `Callouts`, `Camping`, `CardStore`, `CardViews`, `Cars`, `CaseOpenSheet`, `Cases`, `CaseSplit`, `ChallengeRules`, `Charts`, `CoinFlipView`, `Collabs`, `CollectionBuyViews`, `CollectionViews`, `ConditionViews`, `CostViews`, `CounterEvents`, `CounterEventViews`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `DailySceneSheet`, `Debt`, `DetailViews`, `Distributor`, `EpisodeGiveaway`, `EventResume`, `FleaMarket`, `Flippers`, `FlipperViews`, `FloorRunner`, `GameCalendar`, `GarageSales`, `GoalsMarketViews`, `GoodsDetailSheet`, `GoView`, `GradeFinderView`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `HubView+Debug`, `Hunting`, `Inbox`, `Job`, `KeepMenu`, `KeepTags`, `LateGame`, `LiveAuction`, `LiveAuctionView`, `LiveStream`, `LivingCosts`, `LocalStores`, `Lots`, `MarketCalls`, `MasterSets`, `Meets`, `Meetups`, `Milestones`, `MoveItems`, `MoveViews`, `NewItemsViews`, `OfferLotViews`, `Opportunities`, `OpportunityView`, `PackChannels`, `Packing`, `PackStudioViews`, `PackTrust`, `PackView`, `Panels`, `Payments`, `PaymentViews`, `Placement`, `PlayerPacks`, `Plug`, `PriceChangeViews`, `ProtectAnimation`, `PsaBox`, `PullListBox`, `QuickShift`, `QuotedPrice`, `Quotes`, `Relationships`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipShip`, `RipView`, `Rumors`, `SaleReceiptView`, `Sales`, `SellGradeSheets`, `SeriesSchedule`, `SetPollViews`, `SetSections`, `Shorts`, `ShowAutoplay`, `Showcase`, `ShowFloorStage`, `ShowGoodsDetail`, `ShowGoodsRows`, `ShowItemViews`, `ShowSummaryStage`, `SlabViews`, `Social`, `StashPanel`, `Storage`, `StoreBackRoom`, `StoreBusiness`, `StoreBuying`, `StoreConsignment`, `StoreEventsBox`, `StoreFloor`, `StoreGrowthViews`, `StoreHours`, `StoreLease`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShelfViews`, `StoreShift`, `StoreStaff`, `StoreTrips`, `StreamView`, `Supplies`, `Taxes`, `Travel`, `UIFixtures`, `Upgrades`, `Vending`, `Vendors`, `Weather`, `WholesaleAccount`. Hubs: `Balance`, `GameStore`, `Inventory`, `SetData`, `Shows`, `Support`

**FEEL-12** A visit in progress, a live stream, or an auction stays in the save.
- Direct: `EventResume`, `GameStore`, `LiveAuction`, `AppNav`
- Uses: `AuctionBuying`, `AuctionHouse`, `AuctionsView`, `Auras`, `BackRoomView`, `Bank`, `BankView`, `BoxContents`, `BusinessAccount`, `BusinessView`, `BuyViews`, `CalendarView`, `Callouts`, `CalloutViews`, `CardStore`, `CardStoreView`, `Cars`, `Cases`, `ChainSitesView`, `ChaseBoardView`, `Collections`, `CollectionViews`, `Condition`, `Consignment`, `ContactAsks`, `ContactFavors`, `ContactsView`, `CounterEvents`, `Counterfeits`, `CreatorEconomy`, `CreditCard`, `DailyScenes`, `Debt`, `Demand`, `DetailViews`, `DistributionLadder`, `Distributor`, `EpisodeGiveaway`, `Flippers`, `GameCalendar`, `GarageSales`, `GettingAroundView`, `Giveaway`, `GoalsMarketViews`, `GoView`, `GradeFinder`, `GradeFinderView`, `GradingBills`, `Haggling`, `Hold`, `HubSummary`, `Hunting`, `InboxView`, `InfluencerAmbientViews`, `InfluencerCallouts`, `Influencers`, `InfluencerViews`, `Introductions`, `InventoryView`, `Job`, `JobCourses`, `JobView`, `LateGame`, `LiveStream`, `LivingCosts`, `LoansView`, `LocalStores`, `Losses`, `Lots`, `Market`, `MarketCalls`, `MarketCallsView`, `MasterSets`, `Meets`, `Meetups`, `Messages`, `MessagesView`, `Milestones`, `MoveItems`, `MysteryShopViews`, `Offers`, `Opportunities`, `OpportunityView`, `PackDropViews`, `PackEditions`, `Packing`, `PackRun`, `PackStudioViews`, `Payments`, `PlayerPacks`, `Plug`, `Pokedex`, `PokemonBinders`, `PokemonBinderViews`, `PriceCycle`, `PrintRuns`, `PsaBox`, `QuotedPrice`, `Quotes`, `Relationships`, `RentalViews`, `RentedSpace`, `Resubmit`, `Retail`, `RetailOnline`, `RipCard`, `RipModel`, `RipSettings`, `RipShip`, `Rivals`, `SaleProblems`, `Sales`, `Seasons`, `SellerLevels`, `Sentiment`, `SetPoll`, `SetPollViews`, `SettingsView`, `ShipQueueView`, `ShopTies`, `Shorts`, `Social`, `SocialViews`, `SponsorDirectoryView`, `Sponsors`, `Storage`, `StorageView`, `StoreBackRoom`, `StoreBusiness`, `StoreContacts`, `StoreCredit`, `StoreHours`, `StoreLoans`, `StoreOpening`, `StorePricing`, `StoreRunViews`, `StoreShift`, `StoreTrips`, `StoreUpgrades`, `Supplies`, `SuppliesViews`, `Taxes`, `ThemeBinders`, `Travel`, `UIFixtures`, `Upgrades`, `UpgradesView`, `Vehicles`, `Vending`, `VendingViews`, `Vendors`, `WalletView`, `Wholesale`, `WholesaleAccount`, `WholesaleViews`. Hubs: `Balance`, `Inventory`, `SetData`, `Shows`, `Support`

## File names

The names above are short. The full paths are:

- `add_errors.py`: `tools/export/add_errors.py`
- `add_extra_promos.py`: `tools/export/add_extra_promos.py`
- `add_full_art.py`: `tools/export/add_full_art.py`
- `AppNav`: `app/PokeVendor/App/AppNav.swift`
- `AskContactSheet`: `app/PokeVendor/Hub/AskContactSheet.swift`
- `AuctionBuying`: `app/PokeVendor/Model/AuctionBuying.swift`
- `AuctionHouse`: `app/PokeVendor/Model/AuctionHouse.swift`
- `AuctionsView`: `app/PokeVendor/Hub/AuctionsView.swift`
- `AuctionViews`: `app/PokeVendor/Inventory/AuctionViews.swift`
- `audit_guesses.py`: `tools/ppt/audit_guesses.py`
- `Auras`: `app/PokeVendor/Model/Auras.swift`
- `AuraViews`: `app/PokeVendor/Social/AuraViews.swift`
- `BackRoomView`: `app/PokeVendor/Hub/BackRoomView.swift`
- `Balance`: `app/PokeVendor/Model/Balance.swift`
- `Bank`: `app/PokeVendor/Model/Bank.swift`
- `BankView`: `app/PokeVendor/Hub/BankView.swift`
- `Bills`: `app/PokeVendor/Model/Bills.swift`
- `BoxContents`: `app/PokeVendor/Model/BoxContents.swift`
- `build_dex.py`: `tools/pokedex/build_dex.py`
- `BusinessAccount`: `app/PokeVendor/Model/BusinessAccount.swift`
- `BusinessAccountViews`: `app/PokeVendor/Hub/BusinessAccountViews.swift`
- `BusinessName`: `app/PokeVendor/Model/BusinessName.swift`
- `BusinessView`: `app/PokeVendor/Hub/BusinessView.swift`
- `BuyViews`: `app/PokeVendor/Buy/BuyViews.swift`
- `CalendarView`: `app/PokeVendor/Hub/CalendarView.swift`
- `Callouts`: `app/PokeVendor/Model/Callouts.swift`
- `CalloutViews`: `app/PokeVendor/Social/CalloutViews.swift`
- `CallSim`: `app/PokeVendor/Hub/CallSim.swift`
- `Camping`: `app/PokeVendor/Model/Camping.swift`
- `CardFinish`: `app/PokeVendor/Rip/CardFinish.swift`
- `cardlist.py`: `tools/cardlist/cardlist.py`
- `CardStore`: `app/PokeVendor/Model/CardStore.swift`
- `CardStoreView`: `app/PokeVendor/Hub/CardStoreView.swift`
- `CardViews`: `app/PokeVendor/Rip/CardViews.swift`
- `Cars`: `app/PokeVendor/Model/Cars.swift`
- `CaseOpenSheet`: `app/PokeVendor/Inventory/CaseOpenSheet.swift`
- `Cases`: `app/PokeVendor/Model/Cases.swift`
- `cases.py`: `tools/export/cases.py`
- `CaseSplit`: `app/PokeVendor/Model/CaseSplit.swift`
- `catalog.py`: `tools/export/catalog.py`
- `ChainSitesView`: `app/PokeVendor/Buy/ChainSitesView.swift`
- `ChallengeRules`: `app/PokeVendor/Model/ChallengeRules.swift`
- `ChallengeRulesViews`: `app/PokeVendor/Social/ChallengeRulesViews.swift`
- `Charts`: `app/PokeVendor/Support/Charts.swift`
- `ChaseBoardView`: `app/PokeVendor/Buy/ChaseBoardView.swift`
- `check_photos.py`: `tools/images/check_photos.py`
- `CoinFlipView`: `app/PokeVendor/Show/CoinFlipView.swift`
- `Collabs`: `app/PokeVendor/Model/Collabs.swift`
- `CollabViews`: `app/PokeVendor/Social/CollabViews.swift`
- `CollectionBuyViews`: `app/PokeVendor/Show/CollectionBuyViews.swift`
- `Collections`: `app/PokeVendor/Model/Collections.swift`
- `CollectionViews`: `app/PokeVendor/Inventory/CollectionViews.swift`
- `Components`: `app/PokeVendor/Support/Components.swift`
- `Condition`: `app/PokeVendor/Model/Condition.swift`
- `ConditionViews`: `app/PokeVendor/Inventory/ConditionViews.swift`
- `Consignment`: `app/PokeVendor/Model/Consignment.swift`
- `ContactAsks`: `app/PokeVendor/Model/ContactAsks.swift`
- `ContactFavors`: `app/PokeVendor/Model/ContactFavors.swift`
- `ContactNetwork`: `app/PokeVendor/Model/ContactNetwork.swift`
- `ContactsView`: `app/PokeVendor/Hub/ContactsView.swift`
- `ContactVisits`: `app/PokeVendor/Model/ContactVisits.swift`
- `ContactWants`: `app/PokeVendor/Model/ContactWants.swift`
- `CoolStuff`: `app/PokeVendor/Model/CoolStuff.swift`
- `CopyErrors`: `app/PokeVendor/Model/CopyErrors.swift`
- `CostViews`: `app/PokeVendor/Inventory/CostViews.swift`
- `CounterEvents`: `app/PokeVendor/Model/CounterEvents.swift`
- `CounterEventViews`: `app/PokeVendor/Show/CounterEventViews.swift`
- `Counterfeits`: `app/PokeVendor/Model/Counterfeits.swift`
- `CounterScenes`: `app/PokeVendor/Model/CounterScenes.swift`
- `CreatorEconomy`: `app/PokeVendor/Model/CreatorEconomy.swift`
- `CreditCard`: `app/PokeVendor/Model/CreditCard.swift`
- `CreditCardViews`: `app/PokeVendor/Hub/CreditCardViews.swift`
- `DailyScenes`: `app/PokeVendor/Model/DailyScenes.swift`
- `DailySceneSheet`: `app/PokeVendor/Hub/DailySceneSheet.swift`
- `Debt`: `app/PokeVendor/Model/Debt.swift`
- `DeliveryJob`: `app/PokeVendor/Model/DeliveryJob.swift`
- `Demand`: `app/PokeVendor/Model/Demand.swift`
- `destamp.py`: `tools/images/destamp.py`
- `DetailViews`: `app/PokeVendor/Inventory/DetailViews.swift`
- `DistributionLadder`: `app/PokeVendor/Model/DistributionLadder.swift`
- `Distributor`: `app/PokeVendor/Model/Distributor.swift`
- `download.py`: `tools/cardlist/download.py`
- `EarlySim`: `app/PokeVendor/Hub/EarlySim.swift`
- `Effects.metal`: `app/PokeVendor/Rip/Effects.metal`
- `EpisodeGiveaway`: `app/PokeVendor/Model/EpisodeGiveaway.swift`
- `EpisodeGiveawayViews`: `app/PokeVendor/Social/EpisodeGiveawayViews.swift`
- `ErrorPrints`: `app/PokeVendor/Model/ErrorPrints.swift`
- `EventResume`: `app/PokeVendor/Model/EventResume.swift`
- `Events`: `app/PokeVendor/Model/Events.swift`
- `FavorLedger`: `app/PokeVendor/Model/FavorLedger.swift`
- `FavorsBox`: `app/PokeVendor/Hub/FavorsBox.swift`
- `fill_graded.py`: `tools/export/fill_graded.py`
- `FinanceViews`: `app/PokeVendor/Hub/FinanceViews.swift`
- `finish_catalog.py`: `tools/export/finish_catalog.py`
- `FleaMarket`: `app/PokeVendor/Model/FleaMarket.swift`
- `Flippers`: `app/PokeVendor/Model/Flippers.swift`
- `FlipperViews`: `app/PokeVendor/Hub/FlipperViews.swift`
- `FloorRunner`: `app/PokeVendor/Model/FloorRunner.swift`
- `FoilGallery`: `app/PokeVendor/Rip/FoilGallery.swift`
- `from_tcgcsv.py`: `tools/cardlist/from_tcgcsv.py`
- `GameCalendar`: `app/PokeVendor/Model/GameCalendar.swift`
- `GameStore`: `app/PokeVendor/Model/GameStore.swift`
- `GarageSales`: `app/PokeVendor/Model/GarageSales.swift`
- `gem_rates.py`: `tools/export/gem_rates.py`
- `gemrate_pop.py`: `tools/ppt/gemrate_pop.py`
- `GettingAroundView`: `app/PokeVendor/Hub/GettingAroundView.swift`
- `Giveaway`: `app/PokeVendor/Model/Giveaway.swift`
- `GiveawayPile`: `app/PokeVendor/Model/GiveawayPile.swift`
- `GoalsMarketViews`: `app/PokeVendor/Hub/GoalsMarketViews.swift`
- `GoodsDetailSheet`: `app/PokeVendor/Show/GoodsDetailSheet.swift`
- `GoView`: `app/PokeVendor/Hub/GoView.swift`
- `GradeFinder`: `app/PokeVendor/Model/GradeFinder.swift`
- `GradeFinderView`: `app/PokeVendor/Inventory/GradeFinderView.swift`
- `GradeRevealStage`: `app/PokeVendor/Hub/GradeRevealStage.swift`
- `GradingBills`: `app/PokeVendor/Model/GradingBills.swift`
- `Haggling`: `app/PokeVendor/Model/Haggling.swift`
- `HangReports`: `app/PokeVendor/Support/HangReports.swift`
- `HitEffects`: `app/PokeVendor/Rip/HitEffects.swift`
- `HitFlourishes`: `app/PokeVendor/Rip/HitFlourishes.swift`
- `HitFlourishesMore`: `app/PokeVendor/Rip/HitFlourishesMore.swift`
- `Hold`: `app/PokeVendor/Model/Hold.swift`
- `HubOverview`: `app/PokeVendor/Hub/HubOverview.swift`
- `HubSummary`: `app/PokeVendor/Model/HubSummary.swift`
- `HubView`: `app/PokeVendor/Hub/HubView.swift`
- `HubView+Debug`: `app/PokeVendor/Hub/HubView+Debug.swift`
- `Hunting`: `app/PokeVendor/Model/Hunting.swift`
- `icon.py`: `tools/icon/icon.py`
- `Inbox`: `app/PokeVendor/Model/Inbox.swift`
- `InboxView`: `app/PokeVendor/Hub/InboxView.swift`
- `InfluencerAmbient`: `app/PokeVendor/Model/InfluencerAmbient.swift`
- `InfluencerAmbientViews`: `app/PokeVendor/Social/InfluencerAmbientViews.swift`
- `InfluencerCallouts`: `app/PokeVendor/Model/InfluencerCallouts.swift`
- `InfluencerCatalog`: `app/PokeVendor/Model/InfluencerCatalog.swift`
- `InfluencerPacks`: `app/PokeVendor/Model/InfluencerPacks.swift`
- `Influencers`: `app/PokeVendor/Model/Influencers.swift`
- `InfluencerViews`: `app/PokeVendor/Social/InfluencerViews.swift`
- `Introductions`: `app/PokeVendor/Model/Introductions.swift`
- `IntroSheet`: `app/PokeVendor/Hub/IntroSheet.swift`
- `Inventory`: `app/PokeVendor/Model/Inventory.swift`
- `InventoryView`: `app/PokeVendor/Inventory/InventoryView.swift`
- `Job`: `app/PokeVendor/Model/Job.swift`
- `JobCourses`: `app/PokeVendor/Model/JobCourses.swift`
- `JobView`: `app/PokeVendor/Hub/JobView.swift`
- `join.py`: `tools/ppt/join.py`
- `KeepMenu`: `app/PokeVendor/Inventory/KeepMenu.swift`
- `KeepTags`: `app/PokeVendor/Model/KeepTags.swift`
- `LateGame`: `app/PokeVendor/Model/LateGame.swift`
- `LiveAuction`: `app/PokeVendor/Model/LiveAuction.swift`
- `LiveAuctionView`: `app/PokeVendor/Show/LiveAuctionView.swift`
- `LiveStream`: `app/PokeVendor/Model/LiveStream.swift`
- `LivingCosts`: `app/PokeVendor/Model/LivingCosts.swift`
- `LoansView`: `app/PokeVendor/Hub/LoansView.swift`
- `LocalStores`: `app/PokeVendor/Model/LocalStores.swift`
- `LookInsideSheet`: `app/PokeVendor/Inventory/LookInsideSheet.swift`
- `Losses`: `app/PokeVendor/Model/Losses.swift`
- `Lots`: `app/PokeVendor/Model/Lots.swift`
- `Market`: `app/PokeVendor/Model/Market.swift`
- `MarketCalls`: `app/PokeVendor/Model/MarketCalls.swift`
- `MarketCallsView`: `app/PokeVendor/Social/MarketCallsView.swift`
- `MarkGallery`: `app/PokeVendor/Rip/MarkGallery.swift`
- `MasterFillViews`: `app/PokeVendor/Rip/MasterFillViews.swift`
- `MasterSets`: `app/PokeVendor/Model/MasterSets.swift`
- `Meets`: `app/PokeVendor/Model/Meets.swift`
- `Meetups`: `app/PokeVendor/Model/Meetups.swift`
- `Messages`: `app/PokeVendor/Model/Messages.swift`
- `MessagesView`: `app/PokeVendor/Hub/MessagesView.swift`
- `Milestones`: `app/PokeVendor/Model/Milestones.swift`
- `MoveItems`: `app/PokeVendor/Model/MoveItems.swift`
- `MoveViews`: `app/PokeVendor/Inventory/MoveViews.swift`
- `MysteryShop`: `app/PokeVendor/Model/MysteryShop.swift`
- `MysteryShopViews`: `app/PokeVendor/Buy/MysteryShopViews.swift`
- `NewItemsViews`: `app/PokeVendor/Show/NewItemsViews.swift`
- `odds.py`: `tools/slotmap/odds.py`
- `OddsEngine`: `app/PokeVendor/Model/OddsEngine.swift`
- `OddsSheet`: `app/PokeVendor/Buy/OddsSheet.swift`
- `OfferLotViews`: `app/PokeVendor/Inventory/OfferLotViews.swift`
- `Offers`: `app/PokeVendor/Model/Offers.swift`
- `Opportunities`: `app/PokeVendor/Model/Opportunities.swift`
- `OpportunityView`: `app/PokeVendor/Hub/OpportunityView.swift`
- `PackBuilder`: `app/PokeVendor/Model/PackBuilder.swift`
- `PackChannels`: `app/PokeVendor/Model/PackChannels.swift`
- `PackDropViews`: `app/PokeVendor/Buy/PackDropViews.swift`
- `PackEditions`: `app/PokeVendor/Model/PackEditions.swift`
- `Packing`: `app/PokeVendor/Model/Packing.swift`
- `PackMarketingViews`: `app/PokeVendor/Inventory/PackMarketingViews.swift`
- `PackOpenView`: `app/PokeVendor/Rip/PackOpenView.swift`
- `PackRun`: `app/PokeVendor/Model/PackRun.swift`
- `PackStudioViews`: `app/PokeVendor/Inventory/PackStudioViews.swift`
- `PackTrust`: `app/PokeVendor/Model/PackTrust.swift`
- `PackView`: `app/PokeVendor/Rip/PackView.swift`
- `Panels`: `app/PokeVendor/Rip/Panels.swift`
- `Payments`: `app/PokeVendor/Model/Payments.swift`
- `PaymentViews`: `app/PokeVendor/Hub/PaymentViews.swift`
- `Perks`: `app/PokeVendor/Model/Perks.swift`
- `PersonalCollection`: `app/PokeVendor/Model/PersonalCollection.swift`
- `Placement`: `app/PokeVendor/Model/Placement.swift`
- `PlayerPacks`: `app/PokeVendor/Model/PlayerPacks.swift`
- `Plug`: `app/PokeVendor/Model/Plug.swift`
- `PlugViews`: `app/PokeVendor/Buy/PlugViews.swift`
- `Pokedex`: `app/PokeVendor/Model/Pokedex.swift`
- `PokemonBinders`: `app/PokeVendor/Model/PokemonBinders.swift`
- `PokemonBinderViews`: `app/PokeVendor/Inventory/PokemonBinderViews.swift`
- `PokeVendorApp`: `app/PokeVendor/PokeVendorApp.swift`
- `PriceChangeViews`: `app/PokeVendor/Inventory/PriceChangeViews.swift`
- `pricecharting_sales.py`: `tools/ppt/pricecharting_sales.py`
- `pricecharting_sealed.py`: `tools/ppt/pricecharting_sealed.py`
- `PriceCycle`: `app/PokeVendor/Model/PriceCycle.swift`
- `PrintRuns`: `app/PokeVendor/Model/PrintRuns.swift`
- `prizepack.py`: `tools/cardlist/prizepack.py`
- `ProtectAnimation`: `app/PokeVendor/Rip/ProtectAnimation.swift`
- `PsaBox`: `app/PokeVendor/Model/PsaBox.swift`
- `pull.py`: `tools/ppt/pull.py`
- `pull_sealed.py`: `tools/ppt/pull_sealed.py`
- `PullBoxes`: `app/PokeVendor/Model/PullBoxes.swift`
- `PullListBox`: `app/PokeVendor/Hub/PullListBox.swift`
- `QuickShift`: `app/PokeVendor/Model/QuickShift.swift`
- `QuotedPrice`: `app/PokeVendor/Support/QuotedPrice.swift`
- `Quotes`: `app/PokeVendor/Model/Quotes.swift`
- `RarityMark`: `app/PokeVendor/Rip/RarityMark.swift`
- `RecordEpisodeSheet`: `app/PokeVendor/Social/RecordEpisodeSheet.swift`
- `Relationships`: `app/PokeVendor/Model/Relationships.swift`
- `RentalViews`: `app/PokeVendor/Hub/RentalViews.swift`
- `RentedSpace`: `app/PokeVendor/Model/RentedSpace.swift`
- `ResealedBanner`: `app/PokeVendor/Rip/ResealedBanner.swift`
- `Resubmit`: `app/PokeVendor/Model/Resubmit.swift`
- `Retail`: `app/PokeVendor/Model/Retail.swift`
- `RetailOnline`: `app/PokeVendor/Model/RetailOnline.swift`
- `RetailSim`: `app/PokeVendor/Hub/RetailSim.swift`
- `rip_set.py`: `tools/export/rip_set.py`
- `RipCard`: `app/PokeVendor/Model/RipCard.swift`
- `RipModel`: `app/PokeVendor/Model/RipModel.swift`
- `RipSettings`: `app/PokeVendor/Model/RipSettings.swift`
- `RipShip`: `app/PokeVendor/Model/RipShip.swift`
- `RipShipViews`: `app/PokeVendor/Stream/RipShipViews.swift`
- `RipView`: `app/PokeVendor/Rip/RipView.swift`
- `RipView+Live`: `app/PokeVendor/Rip/RipView+Live.swift`
- `RipView+Reveal`: `app/PokeVendor/Rip/RipView+Reveal.swift`
- `RipView+Special`: `app/PokeVendor/Rip/RipView+Special.swift`
- `RipView+Tear`: `app/PokeVendor/Rip/RipView+Tear.swift`
- `Rivals`: `app/PokeVendor/Model/Rivals.swift`
- `Rumors`: `app/PokeVendor/Model/Rumors.swift`
- `SaleProblems`: `app/PokeVendor/Model/SaleProblems.swift`
- `SaleReceiptView`: `app/PokeVendor/Inventory/SaleReceiptView.swift`
- `Sales`: `app/PokeVendor/Model/Sales.swift`
- `sealed_catalog.py`: `tools/ppt/sealed_catalog.py`
- `sealed_contents.py`: `tools/ppt/sealed_contents.py`
- `SealedSales`: `app/PokeVendor/Model/SealedSales.swift`
- `Seasons`: `app/PokeVendor/Model/Seasons.swift`
- `SellerLevels`: `app/PokeVendor/Model/SellerLevels.swift`
- `SellerLevelViews`: `app/PokeVendor/Hub/SellerLevelViews.swift`
- `SellGradeSheets`: `app/PokeVendor/Inventory/SellGradeSheets.swift`
- `SellSealedBox`: `app/PokeVendor/Buy/SellSealedBox.swift`
- `Sentiment`: `app/PokeVendor/Model/Sentiment.swift`
- `SeriesSchedule`: `app/PokeVendor/Model/SeriesSchedule.swift`
- `set_index.py`: `tools/export/set_index.py`
- `SetData`: `app/PokeVendor/Model/SetData.swift`
- `SetPoll`: `app/PokeVendor/Model/SetPoll.swift`
- `SetPollViews`: `app/PokeVendor/Inventory/SetPollViews.swift`
- `SetSections`: `app/PokeVendor/Support/SetSections.swift`
- `SettingsView`: `app/PokeVendor/Hub/SettingsView.swift`
- `ShipQueueView`: `app/PokeVendor/Stream/ShipQueueView.swift`
- `ShopEncounters`: `app/PokeVendor/Model/ShopEncounters.swift`
- `ShopTies`: `app/PokeVendor/Model/ShopTies.swift`
- `ShopTiesViews`: `app/PokeVendor/Buy/ShopTiesViews.swift`
- `Shorts`: `app/PokeVendor/Model/Shorts.swift`
- `ShortsViews`: `app/PokeVendor/Social/ShortsViews.swift`
- `show.py`: `tools/slotmap/show.py`
- `ShowAutoplay`: `app/PokeVendor/Show/ShowAutoplay.swift`
- `Showcase`: `app/PokeVendor/Model/Showcase.swift`
- `ShowDayView`: `app/PokeVendor/Show/ShowDayView.swift`
- `ShowFloorStage`: `app/PokeVendor/Show/ShowFloorStage.swift`
- `ShowGoodsDetail`: `app/PokeVendor/Show/ShowGoodsDetail.swift`
- `ShowGoodsRows`: `app/PokeVendor/Show/ShowGoodsRows.swift`
- `ShowItemViews`: `app/PokeVendor/Show/ShowItemViews.swift`
- `Shows`: `app/PokeVendor/Model/Shows.swift`
- `ShowSetupStage`: `app/PokeVendor/Show/ShowSetupStage.swift`
- `ShowSummaryStage`: `app/PokeVendor/Show/ShowSummaryStage.swift`
- `ShowTableStage`: `app/PokeVendor/Show/ShowTableStage.swift`
- `ShowVendorSellSheet`: `app/PokeVendor/Show/ShowVendorSellSheet.swift`
- `ShowVendorStage`: `app/PokeVendor/Show/ShowVendorStage.swift`
- `ShowVendorTradeSheet`: `app/PokeVendor/Show/ShowVendorTradeSheet.swift`
- `SlabViews`: `app/PokeVendor/Inventory/SlabViews.swift`
- `Social`: `app/PokeVendor/Model/Social.swift`
- `SocialViews`: `app/PokeVendor/Social/SocialViews.swift`
- `SponsorDirectoryView`: `app/PokeVendor/Social/SponsorDirectoryView.swift`
- `Sponsors`: `app/PokeVendor/Model/Sponsors.swift`
- `SponsorViews`: `app/PokeVendor/Social/SponsorViews.swift`
- `Stashes`: `app/PokeVendor/Model/Stashes.swift`
- `StashPanel`: `app/PokeVendor/Show/StashPanel.swift`
- `Storage`: `app/PokeVendor/Model/Storage.swift`
- `StorageView`: `app/PokeVendor/Hub/StorageView.swift`
- `StoreAttention`: `app/PokeVendor/Model/StoreAttention.swift`
- `StoreBackRoom`: `app/PokeVendor/Model/StoreBackRoom.swift`
- `StoreBusiness`: `app/PokeVendor/Model/StoreBusiness.swift`
- `StoreBuying`: `app/PokeVendor/Model/StoreBuying.swift`
- `StoreConsignment`: `app/PokeVendor/Model/StoreConsignment.swift`
- `StoreContacts`: `app/PokeVendor/Model/StoreContacts.swift`
- `StoreCredit`: `app/PokeVendor/Model/StoreCredit.swift`
- `StoreEvents`: `app/PokeVendor/Model/StoreEvents.swift`
- `StoreEventsBox`: `app/PokeVendor/Hub/StoreEventsBox.swift`
- `StoreExpansion`: `app/PokeVendor/Model/StoreExpansion.swift`
- `StoreExtras`: `app/PokeVendor/Model/StoreExtras.swift`
- `StoreFloor`: `app/PokeVendor/Model/StoreFloor.swift`
- `StoreGrowthViews`: `app/PokeVendor/Hub/StoreGrowthViews.swift`
- `StoreHours`: `app/PokeVendor/Model/StoreHours.swift`
- `StoreLease`: `app/PokeVendor/Model/StoreLease.swift`
- `StoreLoans`: `app/PokeVendor/Model/StoreLoans.swift`
- `StoreMarketing`: `app/PokeVendor/Model/StoreMarketing.swift`
- `StoreOpening`: `app/PokeVendor/Model/StoreOpening.swift`
- `StorePricing`: `app/PokeVendor/Model/StorePricing.swift`
- `StoreRunViews`: `app/PokeVendor/Buy/StoreRunViews.swift`
- `StoreSealedBuylist`: `app/PokeVendor/Model/StoreSealedBuylist.swift`
- `StoreShelfControls`: `app/PokeVendor/Hub/StoreShelfControls.swift`
- `StoreShelfViews`: `app/PokeVendor/Inventory/StoreShelfViews.swift`
- `StoreShift`: `app/PokeVendor/Model/StoreShift.swift`
- `StoreStaff`: `app/PokeVendor/Model/StoreStaff.swift`
- `StoreTrips`: `app/PokeVendor/Model/StoreTrips.swift`
- `StoreUpgrades`: `app/PokeVendor/Model/StoreUpgrades.swift`
- `StreamView`: `app/PokeVendor/Stream/StreamView.swift`
- `Supplies`: `app/PokeVendor/Model/Supplies.swift`
- `SuppliesViews`: `app/PokeVendor/Buy/SuppliesViews.swift`
- `Support`: `app/PokeVendor/Support/Support.swift`
- `TableLayout`: `app/PokeVendor/Rip/TableLayout.swift`
- `TaxBox`: `app/PokeVendor/Hub/TaxBox.swift`
- `Taxes`: `app/PokeVendor/Model/Taxes.swift`
- `ThemeBinders`: `app/PokeVendor/Model/ThemeBinders.swift`
- `Travel`: `app/PokeVendor/Model/Travel.swift`
- `UIFixtures`: `app/PokeVendor/Hub/UIFixtures.swift`
- `UnboxView`: `app/PokeVendor/Rip/UnboxView.swift`
- `Upgrades`: `app/PokeVendor/Model/Upgrades.swift`
- `UpgradesView`: `app/PokeVendor/Hub/UpgradesView.swift`
- `validate.py`: `tools/slotmap/validate.py`
- `Vehicles`: `app/PokeVendor/Model/Vehicles.swift`
- `Vending`: `app/PokeVendor/Model/Vending.swift`
- `VendingViews`: `app/PokeVendor/Hub/VendingViews.swift`
- `Vendors`: `app/PokeVendor/Model/Vendors.swift`
- `WalletView`: `app/PokeVendor/Hub/WalletView.swift`
- `Weather`: `app/PokeVendor/Model/Weather.swift`
- `WheelChallenge`: `app/PokeVendor/Model/WheelChallenge.swift`
- `WheelSpinView`: `app/PokeVendor/Social/WheelSpinView.swift`
- `Wholesale`: `app/PokeVendor/Model/Wholesale.swift`
- `WholesaleAccount`: `app/PokeVendor/Model/WholesaleAccount.swift`
- `WholesaleViews`: `app/PokeVendor/Buy/WholesaleViews.swift`
- `WorkDeals`: `app/PokeVendor/Model/WorkDeals.swift`
- `YearSim`: `app/PokeVendor/Hub/YearSim.swift`
