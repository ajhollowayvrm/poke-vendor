# Influencer and Mystery Pack expansion: plan

Status: **all questions answered. Waiting for the order to start. No code is written.** Base commit: `609a11fb`.

All paths are under `app/PokeVendor/` unless they start with `docs/`. Line numbers are from the base commit and can move. All balance numbers are starting values, not tuned values.

## 0. What exists and what does not

### 0.1 Code that this plan extends

| Area | Existing code | Use in this plan |
|---|---|---|
| Game loop | `GameStore.endDay()` (`Model/GameStore.swift:1902`), hooks that return `[String]` | New hooks |
| State | `struct GameData` (`GameStore.swift:4`), `init(from:)` (`:247`) | New fields, version check |
| Money | `addLedger` (`:699`), `asBusiness {}`, `LedgerEntry.Category` (`Model/Inventory.swift:999`, has `creatorPayouts`, `sponsorship`, `refund`) | All cash flows |
| Social | `SocialState` (`Model/Social.swift:71`), `post()`, `advanceSocial`, `authenticity`, `burnout`, follower tiers | Followers, reach, trust |
| Video | `Model/Shorts.swift` (`ShortsState:203`, `postShort:436`), `Model/LiveStream.swift` (`StreamSession:130`) | Collab videos, pack openings |
| Sponsors | `Model/Sponsors.swift` (`Sponsor:41`, `SponsorBook:169`, `sponsorsEndDay:599`), `docs/79` | Pattern for catalog, standing, deals |
| Callouts | `Model/Callouts.swift` (`HiddenActKind:7`, `CalloutType:179`, `CalloutAccuser:224`, `CalloutReply:239`, `Callout:252`), `docs/35` | Drama system |
| Rivals | `Model/Rivals.swift` (`Rival:30`, kind `flipper` or `creator`) | See 0.3 |
| Contacts | `Model/Relationships.swift` (`Contact:134`, `addReputation:457`), `Model/ContactFavors.swift` (`Favor:37`), `Model/Introductions.swift` | Pattern for favors |
| Mystery shop | `Model/MysteryShop.swift` (`MysteryLine`, `PullBand`, `MysteryOrder`, `MysteryPacker`), `Buy/MysteryShopViews.swift` | Move to the new engine |
| Show repacks | `Model/Vendors.swift:191` (`MysteryPack`, $10/$35/$80) | Move to the new engine (Phase 7) |
| Escrow | `Model/Lots.swift` (`Lot`, `listLot`: items leave inventory) | Pattern for prize pools |
| Channels | Online listings (`GameStore.swift:~2340`), `Model/Shows.swift`, `Model/CardStore.swift`, `Model/Demand.swift`, `Model/SellerLevels.swift`, `Model/SaleProblems.swift`, `Model/Payments.swift` | Player pack sales |
| Store reviews | `StoreReview` (`Model/StoreBusiness.swift:78`) | Pattern for pack reviews |

### 0.2 Systems that do not exist

- Influencer entity or roster.
- Collaboration, contract or exclusivity.
- Ledger of favors that the player did, or a person-level network graph. (`Favor` is a request from a contact. `ContactKind.circle` links kinds, not persons.)
- Ongoing buff or debuff ("aura"). **Sponsors have no such buffs today.** They give pay, goods, an authenticity cost and standing. The aura system is new.
- Audience niche. Followers are one number.
- Shared odds engine, finite print run, player-made packs, trust score, pack reviews, pack returns, pack secondary market.
- Save version. A failed decode starts a new run with no notice (`GameStore.swift:~549`).
- Tests. Commit `a7583c43` deleted all of them.

### 0.3 Decisions

1. **Influencers replace creator rivals.** Remove `Rival.Kind.creator`. A hostile influencer does that job. Flipper rivals stay. **Accepted by AJ, 2026-12-23.**
2. **One odds engine** serves influencer packs, player packs, the online mystery shop and show repacks.
3. **Player pack odds come from the real pool.** A player can lie only in the advertised text. The lie is a hidden act that buyers can find. **Accepted by AJ, 2026-12-23.**
4. **No group breaks, preorders or Japanese product.** These are rejected features.

## 1. IP conflict (read first)

`docs/07-platform-and-scope.md:98-110` says that the game uses real Pokémon branding, that a public release would probably be rejected, and that nobody has designed a reskin.

- This expansion does not solve that problem. Pack contents come from the real card catalog.
- It must not make the problem larger. All influencer names, pack names, tier names and art are invented and contain no Pokémon terms.
- Pack pools refer to `setSlug` and print IDs only. A reskin then replaces data, not code.
- Player pack art is made from original shapes and colors. It does not copy card art onto a wrapper.
- The game has no real-money purchase. Apple guideline 3.1.1 (disclose loot box odds) applies to purchases. The plan publishes odds anyway. If real money ever buys packs, examine 3.1.1, the age rating and regional gambling law again.

## 2. Save schema (clean break)

- Add `var schemaVersion: Int` to `GameData` and `static let currentSchema = 2`.
- In `GameStore.init`, decode a probe `struct SaveHeader: Decodable { var schemaVersion: Int? }` first.
- If the version is missing or different, delete `game.json` (no backup copy), call `startRun()` and set `saveDiscardedNotice`.
- `HubView` shows one alert: "Your saved game is from an older version. It cannot load. A new game started."
- Put all new state in one struct, `var creator: CreatorEconomy`, so `GameData` gets one new decoder line.
- Do not write migration code. You can delete `adoptSave` repairs and `Model/FundingMigration.swift` in Phase 0. **Keep `refreshPrices`.** It is not only migration: it reprices owned cards on each load.
- Consequence: the first build with this change deletes the current saved game.

```swift
struct CreatorEconomy: Codable {
  var influencers: [String: InfluencerState]   // key = catalog id
  var favors: [FavorEntry]
  var collabs: [CollabDeal]
  var auras: [ActiveAura]
  var runs: [PackRun]            // influencer and player print runs
  var orders: [PackOrder]        // bought by the player, not yet opened
  var playerPacks: [PlayerPack]
  var reviews: [PackReview]
  var promos: [PackPromo]
  var sentiment: AudienceSentiment
  var world: AmbientState        // section 4A
}
```

## 3. Shared Mystery Pack Odds Engine

### Purpose
Make published odds equal real odds.

### Data model
```swift
struct PackTier: Codable { let id: String; let name: String; let count: Int   // units in the run
                           let low: Double; let high: Double }               // multiple of price
struct PackRun: Codable {
  let id: UUID; let seller: PackSeller          // .influencer(id), .player, .shop(line)
  let title: String; let price: Double
  let tiers: [PackTier]; let size: Int
  let seed: UInt64; var sold: Int               // units drawn so far
  var claimed: [PackTier]?                      // player only: advertised text if it differs
  var disclosure: Disclosure                    // .none, .tiers, .fullOdds, .fullOddsLive
  var limited: Bool; var closed: Bool
}
struct PackUnit { let index: Int; let tierID: String; let contents: MysteryContents }
```

### Two layers
- `Model/OddsEngine.swift` is pure: it imports only Foundation and uses no app type. It holds `PackTier`, `SplitMix64`, the shuffle, the draw, run validation and the band fill over `(id, value)` candidates.
- `Model/PackRun.swift` holds `PackRun`, `PackUnit` and the link to cards, sealed and the save.

This split lets the tests compile the engine alone.

### Core loop
1. A run is made with an exact count for each tier.
2. The engine shuffles the tier multiset with the run seed.
3. Each sale (player or NPC) takes unit `sold` and increments `sold`.
4. Contents are made for that unit only.

### Rules that keep the odds honest
- Draws are without replacement. `1:500` in a run of 500 means exactly one unit.
- Run size must make each tier count a whole number.
- The seed and `sold` are saved. A relaunch cannot reroll a unit.
- **Do not use `SeededRandom`** (`Support/Support.swift:493`). Its resolution is 1/10,000 and it is not a `RandomNumberGenerator`. Add `SplitMix64: RandomNumberGenerator`.
- Influencer and shop contents: select only cards or sealed whose market value is inside the tier band. `MysteryPacker.nearest` treats the band as a target and can miss it. Replace it with a filter. If no item fits, combine items until the total is in the band. If that also fails, the run fails validation at creation.
- A tier value is fixed at market value on the draw day. Later price changes do not change the tier.

### Formulas and levers
- `publishedOdds(tier) = tier.count / size`, shown as `1:round(size/count)`.
- `liveOdds(tier) = remaining(tier) / (size - sold)`.
- `EV = Σ (count/size) × mean(low, high)` as a multiple of price.
- NPC sales for each day: `npc = round(size × sellRate × hype)`, `sellRate` 0.02 to 0.10.

Three standard ladders (counts for each run):

| Ladder | Base | T4 | T3 | T2 | Grail | Run multiple | EV |
|---|---|---|---|---|---|---|---|
| Standard | 369 (73.8%), 0.4x | 1:5 = 100, 1.1x | 1:20 = 25, 2.5x | 1:100 = 5, 8x | 1:500 = 1, 50x | 500 | 0.82 |
| Steady | 313 (62.6%), 0.5x | 1:4 = 125, 1.0x | 1:10 = 50, 1.8x | 1:50 = 10, 4x | 1:250 = 2, 15x | 500 | 0.88 |
| Jackpot | 869 (86.9%), 0.35x | 1:10 = 100, 1.2x | 1:40 = 25, 3x | 1:200 = 5, 12x | 1:1000 = 1, 150x | 1000 | 0.71 |

The multiple after each count is the mean value. Each band is mean ±30%.

### UI
- `OddsSheet`: tier names, counts, odds, value bands, EV, run size, units sold, "Grail still in the run" or "Grail pulled on day N".

### Integration
- New `Model/OddsEngine.swift` and `Model/PackRun.swift`. `MysteryShop.swift` changes to `PackRun`s with rolling runs. `PullBand` is removed.

### Save impact
Clean break. `data.mysteryOrders` changes to `creator.orders`.

### Edge cases
- Run sold out: close it. A new run of the same line starts after 7 to 21 days.
- NPC draws the grail: news line, and live odds show zero.
- A grail band is above the value of each card in the pool: run validation fails.
- A bought unit must survive a day change and a relaunch before it is opened.

### Acceptance criteria
- A full draw of a run gives exactly `count` units for each tier.
- 100% of units have a value inside their band on the draw day.
- The same seed gives the same order.

### Test plan
Real tests: see section 14. `-packsim` stays only to check that the real card pool can fill each band at current prices.

## 4. System 1: Influencer roster

### Purpose
Named people whose opinion, audience and packs matter.

### Data model
```swift
struct Influencer {            // static catalog, like Sponsor.catalog
  let id, name, handle: String; let archetype: Archetype; let tier: ReachTier
  let reach: Int; let trust: Int; let volatility: Double
  let niche: [Segment: Double]                 // sums to 1
  let aura: [AuraEffect]; let startRelationship: Int
  let priceRange: ClosedRange<Double>; let pack: PackTheme
  let calloutStyle: CalloutStyle; let perk: Perk
  let startPhase: CareerPhase
  let circle: [String]; let rivals: [String]
}
struct Perk { let id: PerkID; let label: String; var flavor: Bool = false }   // flavor: text only, no mechanic
struct InfluencerState: Codable {
  var relationship: Int; var followers: Int; var trust: Double; var heat: Double
  var lastCollabDay, snubDay: Int?; var met: Bool; var memory: [String]; var phase: CareerPhase
  var followed: Bool; var momentum: Double; var phaseDay, nextRunDay: Int
}
```
Segments: `family`, `vintage`, `sealed`, `hype`, `slab`, `bargain`.

### Stats and formulas
| Stat | Range | Rule |
|---|---|---|
| Reach | followers | Micro 5k-50k, Mid 50k-250k, Macro 250k-1M, Mega 1M+ |
| Trust | 0-100 | Changes with their scandals. Scales the weight of their praise and callouts |
| Aura | six signed axes | Table below; see System 3 |
| Relationship | -100..+100 | Decays 1 each 7 days toward 0 after 14 days with no contact |
| Volatility | 0-1 | Daily random event chance = `0.004 × volatility` |
| Niche | segment vector | Audience overlap uses it |

Player audience vector: **new**. Compute it from the last 60 days of posts, shorts and sales. Example: vintage sales add to `vintage`. Start with all segments equal.

`overlap = Σ min(player[s], influencer[s])` (0 to 1).

### Roster
Columns: relationship is the start value. Price is the flat collab fee.

| # | Name | Archetype, niche | Tier, followers | Personality | Rel. | Price | Pack theme | Callout style | Perk |
|--|--|--|--|--|--|--|--|--|--|
|1|Maxx Tearwell|Mega Ripper, hype|Mega 2.4M|Loud, generous, impatient|0|$6k-15k|Tear Storm|Reaction video|Viral chance x2|
|2|Ripley Vance|Mega Ripper, hype/family|Macro 640k|Cheerful, restless|5|$1.8k-4k|Wall of Wrappers|Joke that stings|Pack videos +25% views|
|3|Ada Kessler|Vintage Expert|Macro 310k|Precise, dry|0|$900-2k|The Attic Archive|Long evidence post|Spots fakes in your pool|
|4|Grandpa Orrin|Vintage Expert / family|Mid 90k|Warm storyteller|10|$250-600|Shoebox Summer|Disappointed letter|Vintage buyers visit store|
|5|Dr. Slab (Nils Aberg)|Grading Guru, slab|Macro 420k|Clinical|0|$1.2k-3k|The Clean Room|Side-by-side grade proof|Shows gem chance of raw cards|
|6|Juno Park|Grading Guru, slab/bargain|Mid 75k|Patient teacher|5|$200-500|Ten or Bust|Gentle correction|Grading fee -10%|
|7|Sterling Hale|Market Analyst, sealed|Macro 280k|Cold, data first|-5|$1k-2.5k|Blue Chip|Price chart thread|One more open market call|
|8|Priya Raman|Market Analyst, sealed/slab|Mid 130k|Calm, fair|0|$500-1.1k|Portfolio Night|Audit of your EV|Shows EV of any pack|
|9|The Bramble Family|Family, family|Macro 750k|Kind, careful|0|$2k-4.5k|Kitchen Table Club|Quiet public statement|Show family traffic +15%|
|10|Miss Pia|Family, family/bargain|Mid 110k|Patient, protective|10|$300-800|Story Time Pulls|Warning to parents|Callouts on kids weigh less if she defends|
|11|Rex Calloway|Drama/Commentary|Macro 890k|Sharp, hungry for stories|-10|$2k-5k|The Receipts|Exposé series|Can bury one rumor for a fee|
|12|Tilly Spills|Drama/Commentary|Mid 160k|Gossipy, quick|-5|$350-900|Hot Tea|Short clip with screenshots|Warns you of rumors early|
|13|Dee "Dollar" Alvarez|Bargain Hunter|Mid 190k|Cheap, honest|5|$300-700|Couch Cushion|Price-per-pull math|Deals appear at thrift places|
|14|Flea Frank|Bargain Hunter|Micro 32k|Gruff, loyal|10|$60-150|Table Scraps|Tells it at the flea market|Flea haggle +|
|15|Celeste Varga|Luxury/High-Roller|Mega 1.3M|Polished, demanding|-15|$8k-20k|The Vault Gala|Icy one-line post|Wealthy buyers for high packs|
|16|Baron Quill|Luxury, slab/vintage|Mid 85k|Theatrical|0|$500-1.2k|The Private Reserve|Formal "open letter"|Private buyer for one card each month|
|17|Kit Navarro|Rising Star|Micro 8k|Eager, grateful|20|$30-90|First Pull|Hurt video|Grows fast; cheap forever if early|
|18|Zuri Ocampo|Rising Star, hype/slab|Micro 41k|Ambitious|10|$100-300|Liftoff|Competitive jab|Follower gain +20% on collabs|
|19|Milo Fenn|Old-School Collector, vintage|Micro 22k|Stubborn, sincere|0|$50-200 (often free)|Binder Days|Refuses to deal, says why|Trades at fair value (flavor)|
|20|Hattie Boone|Old-School Collector, vintage/family|Mid 60k|Community anchor|5|$150-400|The Saturday Club|Word of mouth|Store loyalty +|
|21|Vik Odesanya|Sealed investor|Mid 210k|Quiet, strategic|-5|$700-1.6k|Shrinkwrap|Warns about reseals|Spots resealed product|
|22|Lumen Sato-Reyes|Art and binder creator|Mid 140k|Gentle, aesthetic|0|$300-900|Gallery Walk|Comparison of art quality|Better pack art rating (flavor)|
|23|Brick & Bo|Comedy duo, hype/bargain|Macro 380k|Chaotic|0|$900-2.2k|Mystery Lunchbox|Skit about you|Bad packs hurt 30% less on their videos|
|24|Inez Marrow|Consumer watchdog|Mid 120k|Strict, incorruptible|-10|Takes no fee|Audited Box|Test-buys your packs|Gives "Verified Odds" seal|

Names are invented. Before release, search each name to find an accidental match with a real creator.

#### Aura table (the only aura vocabulary)
The values are the base magnitude of each axis. Section 6 multiplies them by `strength`. A positive `dramaRisk` is bad for the player. The directory, the detail view, the `AuraSheet` and the sim read this table. They show the labels Store trust, Collector, Family, Hype sales, Premium and Drama risk.

| # | Name | storeTrust | collector | family | hypeSales | premium | dramaRisk |
|--|--|--|--|--|--|--|--|
|1|Maxx|0|-0.10|0|+0.20|0|+0.08|
|2|Ripley|0|0|+0.04|+0.15|0|0|
|3|Ada|0|+0.18|0|-0.08|0|0|
|4|Orrin|+0.12|+0.06|+0.06|0|0|0|
|5|Dr. Slab|0|+0.12|0|0|+0.10|0|
|6|Juno|+0.10|+0.06|0|0|0|0|
|7|Sterling|0|0|-0.10|0|+0.14|0|
|8|Priya|+0.10|0|0|0|+0.06|0|
|9|Bramble|+0.06|0|+0.18|0|0|-0.08|
|10|Pia|+0.10|0|+0.14|0|0|-0.04|
|11|Rex|0|0|0|+0.14|0|+0.15|
|12|Tilly|0|0|0|+0.06|0|+0.12|
|13|Dee|+0.10|0|+0.04|0|-0.04|0|
|14|Frank|+0.08|0|0|0|-0.03|0|
|15|Celeste|0|0|0|0|+0.20|0|
|16|Quill|0|+0.06|0|0|+0.14|0|
|17|Kit|+0.03|+0.03|+0.03|+0.03|+0.03|-0.02|
|18|Zuri|0|0|0|+0.12|0|0|
|19|Milo|0|+0.14|0|0|0|0|
|20|Hattie|+0.14|+0.06|+0.06|0|0|0|
|21|Vik|0|+0.06|0|0|+0.10|0|
|22|Lumen|0|+0.12|+0.10|0|0|0|
|23|Brick & Bo|0|0|0|+0.12|0|+0.08|
|24|Inez|+0.20|0|0|0|0|0|

Translation of the old roster terms: hype → `hypeSales`; investor → `premium`; slab appeal → `collector`; sealed appeal → `premium`; drama → `dramaRisk`; all trust terms (store, listing, value, flea, fair-condition) → `storeTrust`; "small +all" → 0.03 on each axis (`dramaRisk` -0.02). The plan drops "bargain" because no axis measures it. Inez gives aura only at `relationship ≥ 20`.

#### Perk specifications
A perk is active while `relationship ≥ 40`, or for 14 days after a collab with that influencer. Row 24 has its own rule. `Model/Perks.swift` holds one reader, `perkActive(_:)`. Each hook calls it. `-perksim` runs each acceptance check with the perk off and on. A `flavor: true` perk has no hook, and the UI shows it as a description, not as a bonus.

| # | Perk | Mechanic | Hook | Acceptance check |
|--|--|--|--|--|
|1|Maxx: viral chance x2|`shortViralChance × 2` on a video with Maxx as guest or a Tear Storm opening|`postShort` (`Shorts.swift:436`)|With a fixed seed, the viral threshold is two times the base|
|2|Ripley: pack videos +25% views|`views × 1.25` on each pack opening video|Video formula in `InfluencerPacks.swift`|Views are 1.25 times the base|
|3|Ada: spots fakes in your pool|Marks each fake item when you add it to a pack pool|`PlayerPacks.swift` calls `markFakeKnown` (`Counterfeits.swift:350`)|A fake in a pool shows the fake mark|
|4|Orrin: vintage buyers visit store|`expectedCustomers × 1.08`|`expectedCustomers(day:)` (`CardStore.swift:743`)|Expected customers are 1.08 times the base|
|5|Dr. Slab: gem chance of raw cards|The raw card detail shows the `chance` of `gradeOdds`, with no other requirement|`gradeOdds(_:)` (`GradeFinder.swift:79`), raw card detail view|The shown value equals `gradeOdds(c).chance`|
|6|Juno: grading fee -10%|`gradingFee × 0.9`|`gradingFee(_:_:)` (`Upgrades.swift:338`)|The charged fee is 0.9 times the base|
|7|Sterling: one extra market call|The limit of open calls is `callsOpen + 1`|`callBlock(_:)` (`MarketCalls.swift:236`)|The player can open one more call than the base limit|
|8|Priya: EV of any pack|`OddsSheet` also shows the EV of the unsold units: `Σ remaining/(size-sold) × mean`|`OddsSheet` view|The value equals a hand calculation on a fixture run|
|9|Bramble: show family traffic +15%|Weight of the `.kid` visitor `× 1.15`|`makeVisitor` (`Shows.swift:1834`)|The `.kid` weight is 1.15 times the base|
|10|Pia: kid callouts weigh less|If Pia defends a `kids` callout, her defense is -20 heat, not -10|Defense rolls in `Callouts.swift`|Heat falls by 20|
|11|Rex: bury one rumor|Fee `0.5 × base` collab price. Cancels one rumor. One time each 30 days. The hidden act stays and can come out again|Rumor banner in `CalloutsView`|The rumor goes, cash falls, and a second use in 30 days is refused|
|12|Tilly: early rumor warning|Rumor time is 4 days, not 2|Rumor stage in `Callouts.swift`|The callout opens 4 days after the rumor|
|13|Dee: deals at thrift places|A thrift store gets one extra item at 50-70% of market|`huntStock(_:)` (`Hunting.swift:111`)|A thrift visit lists one more item, below market|
|14|Frank: flea haggle|A flea seller accepts a counter up to 5% lower|`counter(_:)` (`Shows.swift:2615`), flea sessions only|An offer 4% below the base floor is accepted|
|15|Celeste: wealthy buyers|Player packs with `price ≥ $100` get `convert × 1.5`|Sales formula in `PlayerPacks.swift`|The conversion is 1.5 times the base|
|16|Quill: private buyer|One inbox offer each 28 days at 1.1x market for one owned card of $200 or more|`InfluencerAmbient.swift`, shown by `inboxItems()` (`Inbox.swift:83`)|One offer in 28 days; accept pays 1.1x|
|17|Kit: cheap forever if early|If you collab before Kit has 50k followers, Kit's fee stays at the price of that collab. Kit's growth uses phase `rising`|Fee formula in `Collabs.swift`|At 80k followers the fee has not changed|
|18|Zuri: collab follower gain +20%|`crossGain × 1.2` before the cap|`crossGain` in `Collabs.swift`|The gain is 1.2 times the base, not above the cap|
|19|Milo: trades at fair value|`flavor: true`|None|The UI shows text only|
|20|Hattie: store loyalty|`nudgeLoyalty(+0.01)` each week|`nudgeLoyalty(_:)` (`CounterEvents.swift:657`)|Loyalty rises each week while the perk is active|
|21|Vik: spots resealed product|A resealed sealed item is marked when you buy it|`foundResealed(sourceID:name:)` (`Counterfeits.swift:367`)|The mark shows before the player opens the item|
|22|Lumen: better pack art rating|`flavor: true` (the plan has no pack art rating)|None|The UI shows text only|
|23|Brick & Bo: bad packs hurt 30% less|A bad gifted pull on their video costs `× 0.7` followers, relationship and heat|Gift video path in `InfluencerPacks.swift`|Each loss is 0.7 times the base|
|24|Inez: Verified Odds seal (**Core**)|At `relationship ≥ 20`, ask one time each 60 days. Inez test-buys 3 units. Pass: claimed odds equal real odds, no discovered lie in 90 days, `ratio ≥ 0.7`. Pass gives `trust + 10` (max 100) and a seal for 60 days. A later discovered lie removes both|`PackTrust.swift`; unit cost is paid to the player as a sale|An honest run passes; a run with a false claim fails|

### Core loop
Discover (news, shows, contacts) → follow → do favors or post → collab or buy packs → relationship changes.

### UI screens
| View | Content |
|---|---|
| `InfluencerDirectoryView` | Cards: name, tier, niche, relationship bar, overlap, filters |
| `InfluencerDetailView` | Stats, aura, packs, circle, rivals, history, actions with reasons when locked |
| `NetworkView` | Graph of circles and rivalries, favors owed to you |

### Integration
`Social/SocialViews.swift:36` gets the entry link. Add routes in `App/AppNav.swift`. Add `seedInfluencers()` next to `seedRivals`. Add `influencersEndDay()` after `rivalsEndDay`.

### Save impact
`creator.influencers`. The catalog is code and is not saved.

### Edge cases
A catalog ID with no state gets the start state. A retired influencer stays in history. Their open deals end with a refund of the unused fee.

### Acceptance criteria
24 entries. All 10 required archetypes exist. Each locked action shows a reason.

### Test plan
`-uiroute` fixtures for the three views. A debug check prints catalog errors (bad circle IDs, niche sums).

## 4A. Ambient influencer loop

### Purpose
Influencers have a life without the player. The player sees it and can use it.

### Data model
```swift
struct AmbientState: Codable {
  var news: [WorldNews]            // ring of 40
  var openings: [Opening]          // max 3
  var feuds: [Feud]                // two ids, end day
  var appearances: [Appearance]    // this week: id, day, venue
  var inboxDays: [Int]             // for the inbox cap
}
struct Opening: Codable { let kind: OpeningKind; let influencerID: String; let expiresDay: Int }  // .rivalFlop, .scandalAudience, .needsCard
```
All random draws use `SplitMix64` with a seed from (run seed, day, influencer id). A relaunch gives the same world.

`influencersEndDay()` runs after `rivalsEndDay`. It is in `Model/InfluencerAmbient.swift`. It updates numbers only for all 24. It makes text only for items that pass the caps.

| Each day | Each week (`weekday == 0`) |
|---|---|
| Posts that are due, heat decay, NPC pack sales, scandal roll, expiry of openings, feuds and pauses | Trust recovery, collabs, rival callouts, circle favors, appearances, career phase |

### Archetype values (starting values)
| Archetype | Post every N days | Volatility | Start trust | Appears at |
|---|---|---|---|---|
| Mega Ripper | 1 | 0.6 | 60 | Large shows |
| Drama/Commentary | 2 | 0.8 | 45 | Large shows |
| Rising Star | 2 | 0.5 | 65 | Shows, stores |
| Comedy duo | 3 | 0.7 | 60 | Large shows |
| Family | 3 | 0.15 | 80 | Stores, family shows |
| Bargain Hunter | 3 | 0.4 | 70 | Flea market |
| Grading Guru | 4 | 0.2 | 75 | Shows |
| Art and binder | 4 | 0.2 | 75 | Stores, shows |
| Vintage Expert | 5 | 0.2 | 80 | Shows |
| Market Analyst, Sealed investor | 7 | 0.25 | 65 | Auctions, shows |
| Luxury | 7 | 0.4 | 55 | Auctions |
| Old-School Collector | 7 | 0.2 | 80 | Stores, shows |
| Consumer watchdog | 7 | 0.15 | 95 | Shows |

Kit and Zuri start in phase `rising`. All others start in `peak`.

### Own activity
**Post (on a cadence day).** Roll `hit` 10%, `miss` 10%, else `normal`.
```
momentum  = clamp(0.8×momentum + (hit +0.3, miss -0.3, normal 0), -1, 1)
perPost   = weeklyGrowth(phase) × tierGrowth / (7 / cadence)
followers += followers × perPost × (hit 3, normal 1, miss -1) × (1 ± 0.5×momentum)   // "-" for a miss
```
`tierGrowth`: Micro 1.5, Mid 1.0, Macro 0.7, Mega 0.4. The current followers set the tier, so a Micro can become a Mid. `weeklyGrowth` is in the career table. For a negative phase, a `hit` gives zero and a `miss` gives a loss.

**Heat.** `heat × (1 - 0.15 × decayMult)` each day (section 8 table).

**Trust.** Each week it moves 10% of the gap to the start trust. A sold-out run gives +1. A flop gives -3. A scandal gives -20.

**Pack runs.** A drop starts when no run is open and the cadence day arrives: Micro 35, Mid 28, Macro 21, Mega 14 days. The restock delay of section 3 also applies after a sell-out.
```
hype   = clamp(sqrt(followers / catalogReach) × (0.5 + trust/100) × (1 + 0.5×momentum), 0.2, 2.5)
dailySold = round(size × sellRate × hype)       // sellRate 0.02-0.10, drawn when the run starts
```
Sell-out: `sold == size`. Flop: less than 40% sold after 21 days. A flop closes the run. A paused run sells zero.

**Random event.** `p = 0.004 × volatility` each day. 25% of events are a scandal. The other 75% are one extra `hit` or `miss`.

### Interaction with each other (weekly)
| Event | Chance for each pair | Effect |
|---|---|---|
| Collab (circle pair) | 0.06 | Each gains `min(other × 0.01 × overlap, 0.05 × own)` followers |
| Rival callout (rival pair) | `0.04 × average volatility` | One side is the accuser. `legit` 0.1 (50%), 0.4 (30%), 1.0 (20%). Heat uses `randomBeef`. Target followers use `followerLoss` with the target in place of the player. Target trust `- round(10 × legit × heat/100)`. Feud for 14 days |
| Circle favor | 0.05 | The receiver gets `momentum + 0.2` |

`overlap` between two influencers uses their niche vectors.

### Openings for the player
| Opening | Cause | Effect | Time |
|---|---|---|---|
| Collab window | A rival of X flops | `benefit + 0.3` with X | 7 days |
| Audience without a home | A scandal pauses a run | Your pack `convert × (1 + 0.5 × overlap)` with that influencer | 14 days |
| Needs a card | A circle favor or a scheduled post (5% each week for each followed influencer) | Lend or find the card; adds a `FavorEntry` (section 5) | 7 days |

A scandal also flips that influencer's aura (section 6) and pauses their runs (section 7).

### Appearances
Each week each influencer appears with `p`: Micro 0.35, Mid 0.25, Macro 0.15, Mega 0.07. The venue comes from the archetype table. The day comes from `calendarEntries(day:)` (`Shows.swift:638`) for that venue. No matching entry means no appearance. A day has a maximum of 2 appearances. The calendar and `InfluencerDetailView` show them for influencers that the player follows.

| Action at the venue | Cost | Effect |
|---|---|---|
| Say hello | 0.25 hour | `rel +2`; +4 if `overlap ≥ 0.5`; sets `met` |
| Talk | 1 hour | `rel +4`; shows their perk and one open opening |

One action for each influencer each 14 days. At `rel ≤ -20` they refuse, and `rel -2`.

### Career (weekly; replaces a monthly lifecycle roll)
| Phase | weeklyGrowth | Exit |
|---|---|---|
| rising | +3% | to `peak`: p 0.05 while momentum > 0.3 |
| peak | +0.5% | to `fading`: p 0.02 while momentum < -0.2 |
| fading | -1.5% | to `peak`: p 0.03 while momentum > 0.3. After 12 weeks, to `retired`: p 0.01 |
| scandal | -4% | After 3 to 8 weeks: `comeback` p 0.7, else `fading` |
| comeback | +2% | After 8 weeks: `peak` |
| retired | 0, no posts | to `comeback`: p 0.005 |

A scandal can start from each phase except `retired`. Maximum 2 scandals at one time and 2 retired influencers at one time. An influencer with an open player deal cannot retire.

### News and inbox
A routine post makes no item.

| Event | News line (example form) | Inbox item |
|---|---|---|
| Sell-out | "{name}'s {pack} sold out." | No |
| Flop | "{name}'s {pack} did not sell." | If it opens a collab window |
| NPC collab | "{a} and {b} made a video together." | No |
| Rival callout | "{a} called out {b}." | If the player has `rel ≥ 40` with one side (they ask for support) |
| Circle favor | "{a} helped {b}." | No |
| Needs a card | "{name} looks for {card}." | Yes |
| Scandal | "{name} is in a scandal. Their packs are on hold." | If followed |
| Appearance | "{name} will be at {venue} on {day}." | If `rel ≥ 40` |
| Phase change | "{name} stopped posting." / "{name} is back." | If followed |

Caps: maximum 3 news lines each day and 40 kept. Maximum 1 ambient inbox item each day and 3 in 7 days. Maximum 3 open openings. News goes only to influencers that are followed, met, Mega, or with a changed relationship. Priority: opening, scandal, rival callout, flop, sell-out, collab, favor, appearance, phase. The loop drops the items above a cap. The numbers still change.

### 28-day traces
These are one example path each, not a forecast. The assumed rolls, circle pairs and rival pairs are stated.

**Micro: Flea Frank** (32,000, trust 70, `peak`, posts each 3 days, one `hit` on day 9, one `miss` on day 21).

| Day | Followers | Trust | Event |
|---|---|---|---|
| 0 | 32,000 | 70 | |
| 7 | 32,206 | 70 | 2 normal posts |
| 14 | 34,010 | 70 | Collab with Dee (assumed circle, overlap 0.7): `min(190,000×0.01×0.7, 5%)` = +1,330. News: "Dee and Frank made a video together." |
| 21 | 34,128 | 70.9 | Table Scraps sold out on day 16 (+1 trust) |
| 28 | 34,334 | 70.8 | Trust recovers toward 70 |

**Mega: Maxx Tearwell** (2,400,000, trust 60, `peak`, posts each day, one `hit` on day 5, one `miss` on day 20).

| Day | Followers | Trust | Event |
|---|---|---|---|
| 0 | 2,400,000 | 60 | |
| 7 | 2,406,635 | 60 | |
| 14 | 2,411,661 | 60 | |
| 21 | 2,414,014 | 58.2 | Day 17: Rex calls out Maxx (assumed rivals, `legit` 0.4). Heat 38, `punch` 0.57, loss about 950 followers, trust -2 |
| 28 | 2,418,594 | 58.4 | Feud to day 31 |

A smaller accuser moves a Mega very little. This is the same rule that protects a large player in section 8.

### Edge cases
A retired or paused influencer makes no appearance. An opening ends if its influencer gets a scandal or retires. A feud does not change `rivals` in the catalog.

### Acceptance criteria
The same seed gives the same 28 days. No day goes above a cap. A run of 365 days has at least one scandal and one comeback, and no more than 2 of each state at one time.

### Test plan
`-worldsim`: run 365 days with no player action. Print followers, trust, phase for each influencer each 28 days, and counts of news and inbox items for each week.

## 5. System 2: Collaboration, favors, network

### Purpose
Turn relationships into joint videos, with real cost and risk.

### Data model
```swift
enum UnlockPath: Codable { case mutual, payment, favor }
struct CollabDeal: Codable { let id: UUID; let influencerID: String; let path: UnlockPath
  let format: CollabFormat     // .crossoverShort, .coStream, .storeVisit, .packPromo
  let flatFee: Double; let revenueShare: Double; let day: Int
  let exclusivityUntil: Int?; var state: DealState }
struct FavorEntry: Codable { let id: UUID; let influencerID: String; let kind: FavorKind
  let day, value: Int; var spent: Bool; var expiresDay: Int }
```

### Unlock conditions (any one)
| Path | Rule |
|---|---|
| Mutual benefit | Not for Mega. `relationship ≥ 0` and `benefit ≥ 1.0`, where `benefit = overlap×1.5 + min(1, playerFollowers/reach×10) + (auth-0.5)` |
| Payment | For Mega, also needs one favor from their circle. `relationship ≥ -20`. Fee = `base × tierMult × (1 - rel/300)`. Or 30-70% of the fee plus 10-18% revenue share |
| Favor | Unspent favor value ≥ tier need (Micro 1, Mid 2, Macro 3, Mega 5), from them or their circle |

`base` = middle of the price range. A request costs 1 hour (`spendHours`).

### Favor ledger and network graph
- Favor kinds: lend a card for a video (use the hold pattern of `ContactFavors`), find a card, appear at their event, defend them in a callout, sell their pack in your store.
- Value: 1 to 3. It expires after 90 days.
- A favor for A also gives `floor(value/2)` to each member of `A.circle`. The graph has one step only.
- A favor for A costs `-5` relationship with each rival of A.
- Example circle: 17 Kit → 2 Ripley → 1 Maxx. Help Kit twice, then Ripley. Then ask Ripley, and then Maxx.

### Outcome formulas
```
quality   = post quality as in Social.post()
crossGain = theirReach × 0.012 × overlap × quality × (0.5 + authenticity) × relFactor
relFactor = 1 + rel/200
repDelta  = round(theirTrust/100 × sign(net) × tierWeight)      // tierWeight 2,4,7,12
net       = storeTrust + collector + family + hypeSales + premium - dramaRisk   // section 4 aura table
revenue   = videoViews × payRate (Shorts view pay) + direct sales × (1 - revenueShare)
relChange = +6 good, +2 weak, -8 if a risk event is your fault
```
Cap: `crossGain ≤ max(500, 0.6 × playerFollowers)`.

Example: player 8,000 followers, auth 0.7, quality 1.0. Zuri (41k, overlap 0.6, rel 10): `41000×0.012×0.6×1.0×1.2×1.05 = 372` followers (before the 20% perk). Maxx (2.4M, overlap 0.4, rel 20): raw 15,206, cap 4,800.

### Risk events
`p = volatility × 0.15`: they post late (reach x0.6), they go off script (the collab aura gets `dramaRisk +0.08`), or their scandal breaks within 7 days (you lose `tierWeight` reputation).

### Cooldowns and contracts
- Same influencer: 21 days. Any Mega: 14 days.
- Exclusivity (Macro and Mega, optional): 14 or 30 days, +20% pay or reach, no collab with their rivals. A break ends the deal, costs `-30` relationship and repays the fee.
- Rejection reasons (one `enum`, one sentence each): audience does not match; your following is too small; trust is too low; relationship is too low; they are exclusive; cooldown; you worked with their rival; you have an open callout (heat ≥ 60); they are busy.

### UI screens
| View | Content |
|---|---|
| `CollabPitchSheet` | Path, format, fee or share, predicted range, risks, rejection reason |
| `CollabResultView` | Followers, reputation, revenue, relationship |
| `FavorLedgerView` | Favors you did, value, expiry, what each unlocks |

### Integration
`Model/Shorts.swift` and `Model/LiveStream.swift` get an optional `guestID`. `Model/Inbox.swift` gets influencer offers and requests. Fees use `creatorPayouts`; income uses `sponsorship`. Calendar entries go through `calendarEntries(day:)`.

### Save impact
`creator.collabs`, `creator.favors`, `guestID` on stream and short records.

### Edge cases
Not enough cash on the video day; the influencer retires; a lent card is sold or damaged (block the sale with a status); End Day runs while a deal is due (missed: -15 relationship).

### Acceptance criteria
Each of the three paths can unlock a collab. A favor for A can unlock B. Each refusal shows one reason.

### Test plan
`-collabsim`: run all three paths for each tier and print outcomes. Screenshot each view.

## 6. System 3: Reputation aura

### Purpose
Association has an effect that lasts after the video.

### Data model
```swift
enum AuraAxis: Codable { case storeTrust, collector, family, hypeSales, premium, dramaRisk }
struct ActiveAura: Codable { let influencerID: String; let effects: [AuraAxis: Double]
  let startDay, endDay: Int; let source: AuraSource }   // .collab, .promo, .public friendship
```

### Loop
A collab or promotion starts an aura. It loses strength and then expires.

### Formulas
- `value(axis) = magnitude(section 4 aura table) × strength`.
- `strength = tierScale × relFactor × daysLeft/duration`. `tierScale` 0.5, 0.75, 1.0, 1.5. Duration 14 days (30 with exclusivity).
- Stack on one axis: strongest 100%, second 50%, third 25%, others 0.
- Clamp each axis to ±25%.
- Same influencer: refresh, do not add.
- `dramaRisk` multiplies the callout discovery chance (`Callouts.swift`) by `1 + value`.

| Axis | Applies to |
|---|---|
| storeTrust | Store loyalty and conversion (`CardStore.rollStoreSales`) |
| collector | Ask acceptance from collector buyers at shows and for slabs |
| family | Family visitor share at shows and store |
| hypeSales | Demand for modern sealed and packs |
| premium | Sale chance above $200 |
| dramaRisk | Callouts |

### UI
`AuraStrip` on the Hub: chips with sign and days left. `AuraSheet`: each source, each axis, the stacked total.

### Integration
One function, `auraMultiplier(_ axis)`, is the only reader. Sponsors stay as they are and give no aura.

### Save impact
`creator.auras`.

### Edge cases
A scandal of the source flips positive effects to negative at 50% strength for the remaining days. Opposite effects add to a net value.

### Acceptance criteria
No axis passes ±25%. The sheet total equals the value that the sim uses.

### Test plan
`-collabsim` prints aura totals on each day until expiry.

## 7. System 4: Influencer mystery packs

### Purpose
A themed product with honest odds and a larger video moment.

### Data model
`PackRun` (section 3) with `PackTheme { title, ladder, price, runSize, limited, pool: PoolFilter, tierNames: [5] }`. `PoolFilter` selects sets, eras, kinds (raw, slab, sealed) and a condition floor.

### Themes (tier names from lowest to highest)
| Influencer | Price | Ladder, run | Tier names |
|---|---|---|---|
|Maxx|$60|Jackpot 1000|Drizzle, Gust, Thunder, Cyclone, Eye of the Storm|
|Ripley|$25|Standard 500|Scrap, Crinkle, Snap, Burst, Golden Wrapper|
|Ada|$90|Standard 500, limited|Dust, Keepsake, Heirloom, Relic, The Lost Trunk|
|Orrin|$20|Steady 500|Button, Marble, Pocketknife, Silver Dollar, Time Capsule|
|Dr. Slab|$75|Standard 500|Specimen, Verified, Pristine, Flawless, Zero Defect|
|Juno|$35|Steady 500|Try, Close, Sharp, Gem, Perfect Ten|
|Sterling|$120|Steady 500|Par, Yield, Rally, Breakout, Moonshot|
|Priya|$60|Steady 500|Cash, Bond, Growth, Alpha, Legacy|
|Bramble|$15|Steady 500|Snack, Treat, Surprise, Celebration, Family Jewel|
|Pia|$10|Steady 500|Sticker, Gold Star, Ribbon, Trophy, Storybook Ending|
|Rex|$45|Jackpot 1000|Rumor, Leak, Scoop, Exposé, Smoking Gun|
|Tilly|$20|Jackpot 1000|Lukewarm, Sip, Spill, Scalding, Full Kettle|
|Dee|$8|Steady 500|Lint, Nickel, Fiver, Windfall, Jackpot Jar|
|Frank|$5|Steady 500|Junk, Find, Score, Steal, Barn Find|
|Celeste|$400|Jackpot 1000, limited|Silk, Velvet, Sapphire, Diamond, The Crown|
|Quill|$150|Standard 500, limited|Cellar, Vintage, Cuvée, Grand Cru, The Reserve|
|Kit|$12|Standard 500|Hello, Nice, Whoa, No Way, Dream Pull|
|Zuri|$25|Standard 500|Ignition, Climb, Orbit, Comet, Supernova|
|Milo|$30|Steady 500|Page, Sleeve, Favorite, Centerpiece, The One That Got Away|
|Hattie|$18|Steady 500|Regular, Member, Officer, Founder, Hall of Fame|
|Vik|$100|Standard 500|Shrink, Seal, Stack, Pallet, Untouched|
|Lumen|$40|Standard 500|Sketch, Print, Canvas, Masterwork, Gallery Centerpiece|
|Brick & Bo|$22|Jackpot 1000|Crumbs, Sandwich, Cookie, Cake, Feast|
|Inez|$50|Steady 500|Pass, Merit, Distinction, Honor, Certified Grail|

### Core loop
A drop is announced → player buys (online, 3-day delivery; same day at their event) → opens on video or in private → keeps or sells.

### Video formulas
```
reachMult = 1 + log10(1 + theirReach/10000) × 0.5 × (1 + max(rel,0)/100)     // cap 3.0
tierMult  = Base 0.8, T4 1.0, T3 1.4, T2 2.5, Grail 6.0
views     = shortViews(postShort) × reachMult × tierMult
followers = normal gain × reachMult × (tier ≥ T3 ? 1.3 : 1.0)
```
Bad pack (value < 0.5 × price): `complain` or `laugh it off`. `complain` costs `-6` relationship and starts a rumor, and gives +20% views. `laugh it off` gives +2 relationship and normal views.
Do not apply the reach multiplier more than one time each 3 days for each influencer. Daily purchase limit: 5 units for each run.

Example: Maxx (2.4M), rel 40: `1 + log10(241)×0.5×1.4 = 2.67`.

### UI screens
| View | Content |
|---|---|
| `PackDropsView` | Open and coming runs, price, units left, grail status |
| `PackDetailView` | Theme art, `OddsSheet`, buy |
| `PackOpenView` | Tier reveal then items; reuse the flourishes in `Rip/` and `MysteryOpenView`; video choice; keep or sell back |

No sound and no full-screen white flash. Use haptics.

### Integration
`Buy/BuyViews.swift:32` gets the entry. Money through `payAsBuyer`. Items go to `raw`, `slabs`, `sealed` as `keepMystery` does. `CostLine` shows the cost on each sell surface.

### Save impact
`creator.runs`, `creator.orders`.

### Edge cases
Sold out between view and confirm; storage limit; the seller is in a scandal (runs pause, paid orders still arrive).

### Acceptance criteria
The odds sheet matches the run counts. Grail status is correct after NPC sales.

### Test plan
`-packsim` for each of the 24 themes: validate the pool can fill each band with current prices.

## 8. System 5: Callouts and drama

### Purpose
Make influencer opinion dangerous, and make honesty matter.

### Data model (extend `Model/Callouts.swift`)
- `CalloutAccuser` gets `.influencer(String)`.
- `CalloutType` gets `badPacks`, `misleadingOdds`, `priceGouging`, `snub`, `sidedWithRival`, `randomBeef`.
- `HiddenActKind` gets `falseOdds`, `falseChase`, `pulledChase`.
- `CalloutReply` gets `apologize`. `silent` = ignore, `counter` = clap back, `makeRight` = refund.
- `Callout` gets `allies: [String]`, `attackers: [String]`, `legit: Double`.

### Loop
Cause → **rumor** (2 days, a warning; you can fix it) → callout → pile-on or defense → reply → settle.

### Causes
| Cause | Trigger | Legit |
|---|---|---|
| Bad packs | Run rating < 2.5 with 10+ reviews | 1.0 |
| Misleading odds | Discovery of a false claim | 1.0 |
| Scam price | EV ratio < 0.4 and price > $20 | 0.7 |
| Snub | You refuse or miss their deal | 0.5 |
| Rival side | Collab with their rival | 0.3 |
| Random | `0.004 × volatility` each day, rel < 20 | 0.1 |

### Formulas
```
startHeat = base(type) × tierFactor × (0.5 + theirTrust/100) × (0.4 + 0.6×legit)      // clamp 10-100
```
`base(type)` for the new types: `badPacks` 50, `misleadingOdds` 60, `priceGouging` 40, `snub` 35, `sidedWithRival` 35, `randomBeef` 30. The current types keep their values.

The accuser tier comes from their followers when the callout opens. The callout saves `accuserFollowers` and keeps that tier until it ends.

| Accuser tier | tierFactor | decayMult | Pile-on and defense rolls | chanceMult | Max attackers |
|---|---|---|---|---|---|
| Micro | 0.6 | 1.3 | 1 | 0.5 | 1 |
| Mid | 1.0 | 1.0 | 2 | 1.0 | 2 |
| Macro | 1.8 | 0.7 | 4 | 1.4 | 3 |
| Mega | 3.0 | 0.45 | 8 | 2.0 | 5 |

A callout from a person or a rival that is not an influencer keeps the current rules.

**Duration.** `advanceCallouts` uses `heat × (1 - calloutDecay × decayMult)` each night. The daily loss is Micro 19.5%, Mid 15%, Macro 10.5%, Mega 6.75%. The current end rules stay (heat < 5, or 45 days). `CalloutsView` shows the rate of that callout.

**Pile-on and defense.** The rolls run over the first 3 days. Each roll tests one person who is not yet in the callout.
- Attack pool: the accuser circle and each influencer with `rel < -20`. Macro adds each with `rel < 0`. Mega adds each with `rel < 20`.
- Attack: `p = min(0.9, volatility × legit × chanceMult)`. Success: +8 heat.
- Defense pool: each with `rel ≥ 40` and `trust ≥ 50`. Defense uses the same roll count. `p = min(0.9, rel/100 × (1 - legit) × chanceMult)`. Success: -10 heat.

**Consequences.** Two terms set the size. `punch` is the size of the accuser compared to the player. `vuln` is the weakness of a small player.
```
punch        = clamp(1 + log10(accuserFollowers / max(playerFollowers, 500)), 0.5, 3.5)   // peer 1, 100x = 3
vuln         = clamp(2.2 - 0.3 × log10(max(playerFollowers, 500)), 0.5, 1.5)             // 10k = 1.0
followerLoss = min(0.30, 0.01 × punch² × vuln × (0.4 + 0.6×legit) × peakHeat/100)        // share of followers
packPenalty  = min(0.60, heat/100 × 0.20 × punch × vuln)                                 // each day, your packs
storePenalty = min(0.30, packPenalty × 0.5)                                              // each day, store and listings
```
- `followerLoss` applies in `settle`. For an influencer accuser it replaces the `storyBadViralFollowerShare` loss. "Make it right" halves it. A false callout that the player beats costs nothing.
- The penalties replace the old rule `demand × (1 - heat/200)`.
- The current reputation costs stay. They already depend on `peak`.

**Sponsors.** The accuser tier sets the thresholds. The hottest open influencer callout applies.

| Accuser tier | New offers stop at heat | Active deal pauses at heat | Active deal ends at heat |
|---|---|---|---|
| Micro, Mid | 60 (current) | never | 80 |
| Macro | 50 | 55 | 75 |
| Mega | 40 | 45 | 65 |

A pause and a Macro or Mega end need `legit ≥ 0.7`. A paused deal gives no pay and no gifts, and its deadlines move. It starts again below heat 35. `Sponsors.swift` (lines 330, 360, 377) and `Social.swift:309` read one value, `sponsorBlockHeat`, in place of `calloutSponsorBlockHeat`.

### Worked examples
Same offence for both: `badPacks`, `legit` 1.0, accuser trust 60, player 10,000 followers, no reply, no successful pile-on or defense roll.

| Result | Micro accuser (30k) | Mega accuser (2.4M) |
|---|---|---|
| `punch`, `vuln` | 1.48, 1.0 | 3.38, 1.0 |
| Initial heat | `50×0.6×1.1×1.0` = **33** | `50×3.0×1.1×1.0` = 165, clamp **100** |
| Days to settle | **10** | **44** |
| Follower loss | 0.72% = **72** | 11.4% = **1,142** |
| Pack sales penalty, first day | 10% | 60% (cap) |
| Store sales penalty, first day | 5% | 30% (cap) |
| Lost sales over the full callout | about 0.5 days of pack sales | about 10 days of pack sales |
| Sponsors | No effect | Offers stop; an active deal ends (heat ≥ 65) |
| Reputation | `storyBadRep` (peak ≥ 30) | `storyBadViralRep` (peak ≥ 70) |

The Mega callout also has 8 pile-on rolls in place of 1, so its real result is usually worse than this table.

| Reply | If the cause is true | If it is false |
|---|---|---|
| Apologize | Heat x0.6, small follower loss | Heat x0.9, -auth 0.05 |
| Ignore | Normal decay; heat +10 if Reach is Macro+ | Normal decay |
| Clap back | Heat x1.3, -auth 0.1 when proof exists | Heat x0.6 with receipts |
| Make it right | Refund affected buyers, heat x0.4, rel +5 | Cost with little effect |

### UI
Current `CalloutsView` and `CalloutReplySheet`, plus: accuser profile, rumor banner, allies and attackers list, refund cost preview.

### Integration
`calloutsEndDay` (`:685`) handles the new types. `Rivals.swift` loses creator behavior.

### Save impact
New fields on `CalloutState`.

### Edge cases
Keep the current limit of 3 open callouts; more heat merges. A merged callout keeps the larger `accuserFollowers`. The accuser retires. Not enough cash to refund: partial refund, half effect.

### Acceptance criteria
A true cause gives more heat than a false cause, with equal stats. The UI shows the cause and the cost of each reply before the player selects it.

### Test plan
`-dramasim`: each cause × each reply; print heat, reputation, followers.

## 9. System 6: Player mystery packs

### Purpose
The player sells their own packs and lives with the result.

### Data model
```swift
struct PlayerPack: Codable { let id: UUID; var name: String; var style: PackStyle
  var packaging: Packaging       // bag $0.25, box $1.50, premium $5 per unit
  var tiers: [PlayerTier]; var price: Double; var disclosure: Disclosure
  var claimedTiers: [PackTier]?; var units: [UnitContents]   // escrowed item IDs
  var runID: UUID; var channels: Set<PackChannel>; var held: [HeldPayment] }
struct PackReview: Codable { let day, stars: Int; let paid, got: Double; let text: String; let runID: UUID }
```
Items in a pack get `ItemStatus.inMysteryPool`. Then current sell, list, shelf and vend paths refuse them.

### Core loop
Select items → set tiers → assign items to units → set price, packaging, disclosure, art → choose channels → pay packaging and fees → sales and reviews arrive → sell out or close (unsold items return).

The builder has **Auto-fill**: sort by value, put items into tiers, and fill base units with bulk. Each unit must have at least one item. Run size 10 to 500.

### Sales channels
| Channel | Reach for each day | Fee | Needs | Speed and trade-off |
|---|---|---|---|---|
| Online listing | `20 + rating×10` shoppers | 13.25% (`ebayFeeRate`) | Trust 30 (else max 10 units) | Steady; buyer protection; funds held 7 days |
| Social campaign | `followers × 0.02` for 5 days | 2.9% + $0.30 | 1,000 followers | Fast burst; bad reviews spread to followers |
| Convention booth | Show turnout (`Shows.swift:1650`) | Table fee only | A booked `CardShow`; max 40 units each show | Cash; buyers open at the table; 2 angry buyers stop sales |
| Own storefront | Store traffic | 3% card | A leased store; a fixture slot | Slow; loyalty effect; local reviews |

"Convention" means a current `CardShow` of a large `ShowSize`. No new venue type.

### Formulas
```
EV       = mean unit market value
ratio    = EV / price
seen     = disclosure == .none ? 0.55 + 0.35 × trust/100 : claimedEV / price
appeal   = clamp(exp(3 × (seen - 0.75)), 0.02, 2.0)
convert  = base(channel) × appeal × (0.3 + trust/100) × discMult × hype
discMult = none 0.7, tiers 0.9, fullOdds 1.0, fullOddsLive 1.15
```
`base`: online 0.04, social 0.01, booth 0.06, store 0.02. `Demand.swift` channel heat applies.

Buyer satisfaction for each unit:
```
v      = got / paid
stars  = v<0.2:1, v<0.45:2, v<0.8:3, v<1.3:4, else 5        (+1 for premium packaging, max 5)
if claimed odds > real odds: stars -1
return chance = v<0.25: 0.30, v<0.45: 0.10, else 0.01       (online and social only)
repeat buyer  = stars≥4: 0.35, stars 3: 0.10, else 0
```

### Transparency and Trust Score (0-100, derived, not typed by the player)
```
value    = (sum of min(v,1.5) + 10×0.5) / (n + 10) / 0.9           // clamp 0-1
reviews  = (sum stars + 5×3.0) / (n + 5) / 5
honesty  = 1 - 0.35 × discovered lies in 90 days                  // clamp 0-1
open     = mean disclosure of last 5 runs: 0, 0.5, 0.9, 1.0
history  = min(1, units sold / 300)
trust    = 100 × (0.30 value + 0.25 reviews + 0.25 honesty + 0.10 open + 0.10 history)
```
A new seller starts at about 57. Run-size limit: trust < 40: 20 units; < 60: 50; < 75: 150; else 500.

### Anti-exploit design ($1 of cards in a $50 pack)
1. **Honest disclosure:** ratio 0.02 gives appeal at the floor 0.02. Almost no sales.
2. **Hidden odds:** a new seller can sell only to the trial pool. The run limit is 50.
3. **Platform hold:** online funds wait 7 days. If more than 40% of a run is 1-star, the platform refunds the whole run, keeps the fees and bans packs for 28 days (`SellerLevels`).
4. **Booth:** buyers open at the table. Two 1-star opens end sales and the venue bans packs for the next show.
5. **Lasting damage:** reviews drop trust (the run limit can fall to 20), a callout starts, and `authenticity` falls.
6. **Daily cap:** each channel sells at most 15% of a run each day, so reviews arrive before the run sells out.

Target: the expected net profit of a junk run is negative on each channel. `-scamsim` must prove it. Adjust items 3, 4 and 6 until it does.

### Lies
The player can edit the advertised odds or chase. Each lie records a `HiddenAct`. Discovery chance for each day = `0.02 + 0.004 × units sold`, maximum 0.5. Removal of the chase from an open run is `pulledChase`.

### Marketing
| Method | Cost | Effect | Link |
|---|---|---|---|
| Own post | 1 hour | `hype ×1.3` for 3 days | `post()` with `forSale` |
| Paid promotion | Fee ≈ 0.6 × collab fee | Reach = their followers × 0.01 × overlap | `CollabFormat.packPromo` |
| Free packs for a video | Units from your run | They open real units; the video shows the real result | Collab; needs rel ≥ 0 or trust ≥ 70 |

A gifted unit is a real draw from the run. A bad draw gives a bad video, weighted by their Reach. An influencer with high Trust refuses to promote a run with `ratio < 0.5`.

### UI screens
| View | Content |
|---|---|
| `PackStudioView` | Your packs, drafts, trust score |
| `PackBuilderView` | Item picker (set sections, cost lines), tier editor, auto-fill, price, live EV and margin |
| `PackStyleView` | Name, theme, colors, packaging |
| `PackPublishSheet` | Disclosure, advertised odds, channels, fees, warnings |
| `PackRunView` | Sold, held funds, reviews, returns, live odds, close run |
| `TrustView` | Each part of the score |

### Integration
`Model/Inventory.swift` (`ItemStatus`, `Listing.Channel` not used; packs have their own channels). `Show/` gets a pack stack on the table and in `nextVisitor`. `CardStore` gets a pack fixture. `SaleProblems.swift` and `Payments.swift` handle refunds and holds. New `packsEndDay()` before `calloutsEndDay`.

### Save impact
`creator.playerPacks`, `creator.reviews`, new `ItemStatus` case.

### Edge cases
Item is damaged or stolen in a pool (the unit fails, buyer refund); debt collection or theft must skip or correctly take pool items; `sponsorsEndDay` must run after `packsEndDay`; a price spike makes a base item valuable (the pack does not change); close a run with held funds; business bankruptcy.

### Acceptance criteria
No item can be sold two times. Money and items balance: items in pool + sold + returned = items added. `-scamsim` shows a loss for a junk run. An honest run with ratio 0.8 to 0.9 gives a 10-30% margin on market value.

### Test plan
`-scamsim` (junk, fair, generous × each channel × each disclosure; 200 seeds). Screenshots of each view.

## 10. Additional systems

| # | System | Mark | Short design |
|--|--|--|--|
|1|Rumor stage|**Core**|Two-day warning before a callout (section 8)|
|2|Influencer rivalries|**Core**|`rivals` pairs; side choice costs relationship; both sides ask for support|
|3|Audience sentiment|**Core**|One value for each segment, -100..+100; moves with reviews and callouts; decays to 0; multiplies demand|
|4|Chase board|**Core**|Public list of pulled and live grails for each run|
|5|Limited and exclusive drops|**Core**|`limited` runs, never restock; no preorders|
|6|Influencer lifecycle|**Core**|Rising, peak, fading, scandal, retired, comeback; driven by the ambient loop (section 4A)|
|7|Verified Odds seal|**Core**|Inez's perk (section 4, perk row 24): 3 test units; pass gives +10 trust for 60 days|
|8|Seasonal pack events|Stretch|Use `Seasons.swift` bumps; holiday runs|
|9|Buyback offer|Stretch|Player offers 80% buyback; raises appeal; needs cash|
|10|Pack secondary market|**Cut**|Large work, low value; invites money loops|
|11|Co-branded pack with an influencer|Stretch|Shared run, split profit and blame|

## 11. Research findings applied

The sources are mostly vendor and affiliate pages. Treat the numbers as rough ranges. Most were read as search summaries only.

| Finding | Use in the plan |
|---|---|
| Common house edge 5-15%, some to 25% ([lines.com](https://www.lines.com/guides/how-mystery-box-sites-work), [mistery-boxes.com](https://mistery-boxes.com/guides/how-mystery-boxes-work/)) | EV 0.71-0.88 by ladder |
| Low chance to beat pack price, 17-29% in one small sample ([everything-pr](https://everything-pr.com/pack-rip-odds-buyback-terms)) | Stars follow the typical unit, not the mean |
| Buyback 85-100% of value (same source) | Current `mysteryBuyback` 0.85 stays |
| Complaints: resealed product, poor "hits" ([Athlon](https://athlonsports.com/collectibles/whatnot-repack-crackdown-2025-gouging)) | Platform bans and scandals |
| Seller knowledge of chase location ([Lexology](https://www.lexology.com/library/detail.aspx?g=ecd49242-1435-4037-a9c8-0a3cb0ff09f8)) | Finite shuffled run; `pulledChase` act |
| A marketplace needs approval for repacks and limits how mystery boxes advertise ([eBay](https://www.ebay.com/help/policies/prohibited-restricted-items/chance-listings-policy?id=4311)) | Trust gates and run limits |
| Median creator fee about $250 (<10k) to $1,500 (1M+); list prices much higher ([Kolect](https://www.kolect.ai/guides/influencer-rates), [Later](https://later.com/blog/influencer-pricing-benchmarks-the-complete-2026-guide/)) | Price ranges between these |
| Exclusivity premium 15-30% (Kolect) | +20% |
| Affiliate share 5-20% ([brandsforcreators](https://brandsforcreators.com/rates/affiliate-commission-rates)) | Revenue share 10-18% |
| Shop sims: fair prices win over time; slow reputation recovery deters more than fines ([PC Gamer](https://www.pcgamer.com/10-years-on-recettear-an-item-shops-tale-is-still-the-best-fantasy-shopkeeper-tycoon-game/)) | Trust is slow to gain and fast to lose |
| Guilt by association; cost of neutrality ([litrpgreads](https://litrpgreads.com/blog/reputation-as-a-dnd-game-mechanic-beyond-just-dm-notes)) | Aura flip on scandal; rival costs |
| App Store 3.1.1 asks for odds on randomized purchases ([Apple](https://developer.apple.com/app-store/review/guidelines/)) | Section 1 |

No real brand or person appears in the game content.

## 12. Implementation phases

Build all phases straight through (AJ, 2026-12-23). Do not stop between phases for review. Each phase still builds with 0 warnings, passes its check and gets its own commit.

| Phase | Content | Check |
|---|---|---|
|0|Save version and notice; `CreatorEconomy`; `SplitMix64`|Old save shows the notice|
|1|`OddsEngine` and its tests; online mystery shop uses it|`tools/dev/oddstest.sh`|
|2|Catalog, state, audience vector, aura table, `flavor` flag, directory and detail views|Screenshots|
|3|Influencer packs, opening, video multiplier, `Perks.swift` with perks 1, 2, 5, 6, 7, 8, 13, 14, 21|`-packsim` for 24 themes; `-perksim`|
|4|Collabs, favors, network; perks 17, 18|`-collabsim`; `-perksim`|
|5|Auras|`-collabsim` aura output|
|6|Player packs: builder, escrow, online channel, reviews, trust; perks 3, 15, 23|`-scamsim` online; `-perksim`|
|7|Social, booth, store channels; marketing; show repacks on the engine; perks 4, 9, 20|`-scamsim` all; `-perksim`|
|8|Callouts with tier scaling and sponsor thresholds, rumor, pile-on, remove creator rivals; perks 10, 11, 12, 24 (seal)|`-dramasim` prints the two worked examples of section 8|
|9|Ambient loop: activity, NPC interaction, openings, appearances, career, news caps; perk 16|`-worldsim`|
|10|Sentiment, rivalries, chase board, limited drops, balance pass|`-yearsim`|

Phase 8 comes after player packs because its causes need them. Phases 6 and 7 must not ship to play without phase 8 penalties being at least in the platform-ban form (section 9, items 3 and 4).

## 13. File-by-file change list

### New
| File | Content |
|---|---|
|`Model/CreatorEconomy.swift`|Root state struct|
|`Model/OddsEngine.swift`|Pure engine: tiers, shuffle, draw, fill, validation|
|`Model/PackRun.swift`|Runs, units, save types|
|`tools/dev/oddstest.sh`, `tools/dev/oddstest/main.swift`|Odds engine tests|
|`Model/Influencers.swift`, `Model/InfluencerCatalog.swift`|State and 24 entries|
|`Model/Collabs.swift`, `Model/FavorLedger.swift`, `Model/Auras.swift`|Systems 2 and 3|
|`Model/InfluencerPacks.swift`, `Model/PlayerPacks.swift`, `Model/PackTrust.swift`|Systems 4 and 6|
|`Model/Perks.swift`|`perkActive(_:)` and perk constants|
|`Model/InfluencerAmbient.swift`|Section 4A: `influencersEndDay`, openings, appearances, career, news|
|`Social/InfluencerViews.swift`, `Social/CollabViews.swift`, `Social/AuraViews.swift`|Views|
|`Buy/PackDropViews.swift`, `Inventory/PackStudioViews.swift`, `Rip/PackOpenView.swift`|Views|
|`Hub/PackSim.swift`, `Hub/CreatorSim.swift`|DEBUG sims|
|`docs/83-influencers-and-mystery-packs.md`|Design record|

### Changed
| File | Change |
|---|---|
|`Model/GameStore.swift`|`schemaVersion`, `creator`, init check, End Day hooks, seeds|
|`Model/Balance.swift`|Constants of section 15 (in `extension Balance` in each new file)|
|`Model/Inventory.swift`|`ItemStatus.inMysteryPool`, ledger categories if necessary|
|`Model/Social.swift`, `Model/Shorts.swift`, `Model/LiveStream.swift`|Guest, promotion, multipliers|
|`Model/Callouts.swift`, `Model/Rivals.swift`|System 5 with tier scaling, `accuserFollowers`, per-callout decay; remove `.creator`|
|`Model/Sponsors.swift`, `Model/Social.swift`|`sponsorBlockHeat`, deal pause and end by accuser tier|
|`Model/Upgrades.swift`, `Model/GradeFinder.swift`, `Model/MarketCalls.swift`, `Model/Hunting.swift`, `Model/CounterEvents.swift`, `Model/Counterfeits.swift`|Perk hooks (section 4)|
|`Model/Shows.swift`|Perks 9 and 14; appearance entries and venue actions|
|`Model/MysteryShop.swift`, `Buy/MysteryShopViews.swift`|Use the engine|
|`Model/Vendors.swift`, `Model/Shows.swift`, `Show/*.swift`|Repacks on the engine; booth packs|
|`Model/CardStore.swift`, `Hub/CardStoreView.swift`|Pack fixture|
|`Model/SaleProblems.swift`, `Model/Payments.swift`, `Model/SellerLevels.swift`|Returns, holds, bans|
|`Model/Inbox.swift`, `Hub/HubView.swift`, `App/AppNav.swift`|Entries, routes (`ZoomLink`)|
|`Social/SocialViews.swift`, `Social/CalloutViews.swift`, `Buy/BuyViews.swift`|Entry points|
|`Hub/UIFixtures.swift`, `Hub/HubView+Debug.swift`|Screenshot routes, sim arguments|
|`docs/00-overview.md`, `docs/35`, `docs/79`, `docs/80`, `docs/81`, `tools/depgraph/features.json`|Docs|

Run `xcodegen generate` after you add files (`tools/dev/build.sh gen`).

## 14. Verification

AJ deleted all tests on 2026-12-23. On the same day, AJ asked for **tests for the odds engine only**, and asked that they be extremely efficient.

### Odds engine tests
`tools/dev/oddstest.sh` compiles two files and runs the result:

```sh
swiftc -O -swift-version 6 app/PokeVendor/Model/OddsEngine.swift \
  tools/dev/oddstest/main.swift -o "${TMPDIR}/oddstest" && "${TMPDIR}/oddstest"
```

- No test target, no XCTest, no simulator, no `xcodegen` change.
- `main.swift` is outside the app sources, so it does not ship.
- A failed check prints one line and sets exit code 1.
- Budget: less than 10 seconds with the compile, and less than 1 second to run.
- The candidates are a small fixed list in `main.swift`. The tests load no set files.

| Check | Catches |
|---|---|
| A full draw of each ladder gives the exact count for each tier | Odds that are not true |
| The same seed gives the same order; a resume at `sold = k` gives the same units | Reroll after a relaunch |
| Run validation refuses a size that makes a fraction of a unit | Wrong published odds |
| Each filled unit is inside its band, also when the fill combines items | Value outside the band |
| A band that the pool cannot fill fails at creation | A broken run on sale |
| EV of each ladder equals 0.82, 0.88, 0.71 (±0.005) | A table edit that moves the economy |

One full run for each check is sufficient, because the counts are exact. Random repetition adds time and no information.

### All other systems
1. `tools/dev/build.sh` with 0 warnings (Swift 6).
2. DEBUG launch arguments in the style of `-retailsim` and `-yearsim`.
3. Screenshots with `UIFixtures` routes and `tools/dev/shot.sh`.

## 15. Balance starter numbers

| Constant | Value |
|---|---|
|Relationship decay|1 each 7 days, after 14 days|
|Collab cooldown|21 days; Mega 14 days for any Mega|
|Favor expiry|90 days|
|Favor need by tier|1, 2, 3, 5|
|Aura duration, clamp|14 days (30 exclusive), ±25%|
|Video reach multiplier cap|3.0|
|Influencer pack delivery|3 days|
|Buy limit|5 units for each run|
|Restock delay|7-21 days|
|Player run size|10-500, gated 20 / 50 / 150 / 500|
|Daily sell cap|15% of run|
|Online hold|7 days|
|Platform refund trigger|>40% 1-star, 10+ reviews|
|Platform ban|28 days|
|Packaging|$0.25 / $1.50 / $5|
|Lie discovery|`0.02 + 0.004 × sold`, max 0.5|
|Rumor time|2 days (4 with Tilly's perk)|
|Callout tierFactor (Micro, Mid, Macro, Mega)|0.6, 1.0, 1.8, 3.0|
|Callout decayMult|1.3, 1.0, 0.7, 0.45|
|Pile-on rolls, chanceMult, max attackers|1/2/4/8, 0.5/1.0/1.4/2.0, 1/2/3/5|
|Follower loss|`0.01 × punch² × vuln × legit factor × peak/100`, max 30%|
|Pack and store penalty caps|60%, 30%|
|Sponsor offers stop / pause / end (Macro; Mega)|50/55/75; 40/45/65|
|Perk active|`rel ≥ 40`, or 14 days after a collab|
|Aura base magnitude|Section 4 aura table|
|Influencer drop cadence (Micro to Mega)|35, 28, 21, 14 days|
|NPC collab, rival callout, favor chance each week|0.06, `0.04 × avg volatility`, 0.05|
|Appearance chance each week (Micro to Mega)|0.35, 0.25, 0.15, 0.07|
|Weekly growth (rising, peak, fading, scandal, comeback)|+3%, +0.5%, -1.5%, -4%, +2%|
|News and inbox caps|3 news each day, 40 kept; 1 inbox each day, 3 each 7 days; 3 openings|
|Scandals and retired at one time|2 and 2|

## 16. Risks

| Risk | Control |
|---|---|
|Scope is very large, and there is no review stop|A build, a check and a commit for each phase|
|`GameStore.swift` and `Callouts.swift` grow (2,517 and 1,205 lines)|New files with extensions|
|Fees and follower gains break the economy|Caps; `-yearsim` after each phase|
|A pool cannot fill a band after a price refresh|Validation at run creation; combine items|
|Pool items leak into sell, theft or debt paths|One `status` case; check each user of `ItemStatus`|
|Too many callouts|Current limit of 3; rumor stage|
|24 profiles of text are much writing|All 24 ship (AJ); write the catalog as data in phase 2|
|IP|Section 1|
|Only the odds engine has tests|Sims and screenshots (section 14)|

## 17. Questions

### Answered (AJ, 2026-12-23)
1. Influencers replace the creator rivals: **yes**.
2. Tests for the odds engine only: **yes**, and extremely efficient (section 14).
3. The player can lie about odds, with a risk of discovery: **yes**.

4. The online mystery shop keeps its current prices and names on the new engine: **yes**.
5. **All 24 influencers ship.**
6. An old save is deleted, with **no backup**.
7. A Mega influencer is possible in the first year only through a long favor chain: **yes**. A follower count alone does not unlock it (apply this to the mutual benefit path too).
8. Public release: **no**. The reskin has no priority. New names stay free of Pokémon terms.

Scope: **straight through**, all phases.

No question is open.
