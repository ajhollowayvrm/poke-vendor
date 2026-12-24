# Influencer and mystery pack system: implementation notes

The plan is `docs/INFLUENCER_MYSTERY_PACK_PLAN.md`. The design record is `docs/83-influencers-and-mystery-packs.md`.
This file is the final record of the build. The first part is the summary. The sections for each phase follow it:
what the phase built, the files that changed, the APIs, each ambiguity with the choice, and each deferred item.

## Final record

The branch is `influencer-mystery-packs`. The base commit is `609a11fb`. Nobody pushed the branch.

### Verification: see "Verify mode" at the end of this file

A later prompt added verify mode on 2026-12-23. It found bugs that are not fixed. The text below is the record of the
first build, before verify mode.

AJ superseded all verification on 2026-12-23. **No test and no sim ran for this feature, and no sim result exists.**
This record has no `-scamsim` proof of the loss on a junk run. It has no `-dramasim` examples for a Micro and a Mega
accuser. It has no result for `-oddssim`, `-packsim`, `-collabsim`, `-perksim`, `-worldsim`, or `-yearsim`, and no
`oddstest` result. No new UIFixtures screenshot exists. Phase 0 saw the "New game" notice one time on the simulator, before the rule
changed. Nobody ran any other part of the feature.

The only check of each phase was the build: `tools/dev/build.sh` printed `warnings: 0` and `rc=0`. The sims that
were in the repo before this feature were not run and were changed only where the compiler needed it.

Thus each rule of the feature is unverified. The guardrail list at the end of this summary names each thing that a
later prompt must check.

### What each phase built

| Phase | Commit | Built |
|---|---|---|
| 0 | `faa32651` | The save schema version with the "New game" notice, the state root `CreatorEconomy`, `SplitMix64`. All migration code is deleted. |
| 1 | `3c373fad` | The Odds Engine, finite print runs (`PackRun`), the Odds sheet, and the online mystery shop on the engine. |
| 2 | `34ea1e33` | The catalog of 24 influencers as data, the influencer state, the audience overlap, the directory, the detail screen, the network screen. |
| 3 | `7aabaf3f` | Influencer pack drops, the purchase, the open screen, the opening video, the sell back, the perk reader, perks 1, 2, 5, 6, 7, 8, 13, 14, 21. |
| 4 | `cb20a4fe` | Collabs (three paths, four formats, the fee, the split, the risks, exclusivity), the favor ledger, perks 17 and 18. |
| 5 | `196ae3c6` | The reputation aura: the start, the stack, the decay, the flip, the one reader, the Hub strip, the sheet. |
| 6 | `95c7fe78` | Player packs with escrowed items (`ItemStatus.inMysteryPool`), Pack Studio, the online channel, reviews, returns, the Trust Score, lies, the whole-run refund, perks 3 and 15. |
| 7 | `ef46c9d7` | The social, booth, and store channels, the marketing (post, paid promotion, free pack), show repacks on the engine, perks 4, 9, 20, 23. |
| 8 | `827465a2` | Influencer callouts, rumors, the tier table, pile-on and defense, the sponsor pause, the removal of the creator rivals (schema 3), perks 10, 11, 12, 24. |
| 9 | `ec2ac3c5` | The ambient loop (posts, careers, scandals, feuds, retirements), openings, Creator news, appearances, feud support, perk 16. |
| 10 | `1b5f9b39` | Audience sentiment, the sentiment change of a feud side, the chase board, limited runs that never restock, the balance pass by reading (a follower ceiling). |
| 10 follow-up | `47527fba` | The booth pack stack on the show table, the selection of the run for a paid promotion, the rumor entry in the Inbox, the Verified Odds seal on the publish sheet and the run screen. |
| Docs | this commit | File 83, the updates of files 00, 34, 35, 79, 80, 81, the graph input, and the graph files. |

Each perk that is not `flavor: true` has its hook. The two flavor perks (Milo Fenn, Lumen Sato-Reyes) show as text only.

### Files changed

From `git diff --name-status 609a11fb`: 29 files are new, 62 files changed, and 1 file is deleted.
The paths of the app are relative to `app/PokeVendor/`.

**New**

`Buy/ChaseBoardView.swift`, `Buy/OddsSheet.swift`, `Buy/PackDropViews.swift`, `Inventory/PackMarketingViews.swift`,
`Inventory/PackStudioViews.swift`, `Model/Auras.swift`, `Model/Collabs.swift`, `Model/CreatorEconomy.swift`,
`Model/FavorLedger.swift`, `Model/InfluencerAmbient.swift`, `Model/InfluencerCallouts.swift`,
`Model/InfluencerCatalog.swift`, `Model/InfluencerPacks.swift`, `Model/Influencers.swift`,
`Model/OddsEngine.swift`, `Model/PackChannels.swift`, `Model/PackRun.swift`, `Model/PackTrust.swift`,
`Model/Perks.swift`, `Model/PlayerPacks.swift`, `Model/Sentiment.swift`, `Rip/PackOpenView.swift`,
`Social/AuraViews.swift`, `Social/CollabViews.swift`, `Social/InfluencerAmbientViews.swift`,
`Social/InfluencerViews.swift`, `docs/83-influencers-and-mystery-packs.md`, `docs/INFLUENCER_MYSTERY_PACK_PLAN.md`,
`docs/INFLUENCER_PACK_IMPLEMENTATION_NOTES.md`

**Changed**

`app/PokeVendor.xcodeproj/project.pbxproj`, `App/AppNav.swift`, `Buy/BuyViews.swift`, `Buy/MysteryShopViews.swift`,
`Hub/FlipperViews.swift`, `Hub/HubView+Debug.swift`, `Hub/HubView.swift`, `Inventory/DetailViews.swift`,
`Inventory/InventoryView.swift`, `Model/BusinessAccount.swift`, `Model/Callouts.swift`, `Model/CardStore.swift`,
`Model/Counterfeits.swift`, `Model/CreditCard.swift`, `Model/Debt.swift`, `Model/Distributor.swift`,
`Model/GameStore.swift`, `Model/GiveawayPile.swift`, `Model/Hold.swift`, `Model/Hunting.swift`,
`Model/Inbox.swift`, `Model/Inventory.swift`, `Model/LiveAuction.swift`, `Model/LiveStream.swift`,
`Model/Losses.swift`, `Model/MarketCalls.swift`, `Model/MysteryShop.swift`, `Model/Placement.swift`,
`Model/Plug.swift`, `Model/PokemonBinders.swift`, `Model/RipShip.swift`, `Model/Rivals.swift`, `Model/Sales.swift`,
`Model/SellerLevels.swift`, `Model/SetData.swift`, `Model/SetPoll.swift`, `Model/Shorts.swift`,
`Model/Shows.swift`, `Model/Social.swift`, `Model/Sponsors.swift`, `Model/Storage.swift`,
`Model/StoreBusiness.swift`, `Model/Upgrades.swift`, `Model/Vendors.swift`, `Show/LiveAuctionView.swift`,
`Show/ShowFloorStage.swift`, `Show/ShowTableStage.swift`, `Social/CalloutViews.swift`, `Social/SocialViews.swift`,
`Social/SponsorViews.swift`, `Support/Support.swift`, `docs/00-overview.md`,
`docs/34-flippers-and-retail-limits.md`, `docs/35-callouts.md`, `docs/79-sponsors.md`, `docs/80-feature-list.md`,
`docs/81-mystery-shop.md`, `docs/82-feature-dependency-graph.html`, `docs/82-feature-dependency-graph.json`,
`docs/82-feature-dependency-graph.md`, `docs/proposals/business-funding.md`, `tools/depgraph/features.json`

**Deleted**

`Model/FundingMigration.swift`

### Deviations from the plan

| Topic | The plan | The build | Reason |
|---|---|---|---|
| Verification | Odds tests, seven sims, screenshots (sections 12 and 14) | None | AJ superseded it on 2026-12-23. |
| `Hub/PackSim.swift`, `Hub/CreatorSim.swift`, `tools/dev/oddstest*` | New files (section 13) | They do not exist | The same rule. |
| Limited runs | "Never restock" | The closed run is final. A new numbered edition opens 364 days or more after the close (see Editions at the end of this file). | With no new edition, three influencers have one run in the full game. |
| Audience sentiment | "Multiplies demand" | It applies to player packs and online listings only. | The show floor and the store have their own demand rules. The change there has a large risk with no check. |
| The collab fee | A refund of an unused fee | The player pays at the yes. A deal that ends before its video pays the fee back. | The case "not enough cash on the video day" cannot occur. |
| A lent card | Possible damage | The card always comes back with no damage. | The plan permits a block with a status. It is the safer choice. |
| The pool of a run | The market of today | The pool uses base prices. The check of each unit uses the market of the draw day. | A daily price for about 34,000 prints is too slow on the main thread. |
| The contents of a unit | From the seed | The tier comes from the seed and the position. The game makes the items at the purchase and saves at once. | The condition of a raw card uses the system generator, and prices change each day. |
| The booth sale roll | Seeded | The roll for "a visitor buys" uses the system random source. The slot still comes from the run seed. | A show session is live and is not replayed. |
| The store pack fixture | A new fixture | The channel uses the loose-pack display that exists. | No second fixture with the same function. |
| The escrow rule | pool + sold + returned = added | pool + sold + returned + lost = added | A theft or a loss can take a pool item. The unit then fails. |
| The whole-run refund | Anti-exploit item 3 | It also reads all pack reviews of the last 28 days. | Many small runs, or an early close, must not get past the rule. |
| Delivery of an influencer pack | Same day at their event | 3 days, and the same day only at an appearance. | The appearances are the events. |
| The creator rivals | Remove `.creator` | Removed in phase 8. `GameData.currentSchema` is 3. | An older save cannot decode. The game deletes it with the notice. |
| The paid promotion | One open run | The player selects the run. If that run closed, the newest open run gets it. | The deal must not fail on the video day. |
| `sellTheirPack` favor | Sell their pack in the store | It takes 1 hour and moves no stock. | The store has no stock of influencer packs. |
| A save that has the right version and does not decode | Not named | The same as an old save: deleted, with the notice. | A second path is dead code. |
| `docs/34-flippers-and-retail-limits.md` | Not in section 13 | Changed | Its text about rival creators was false. |

The table of each phase below has the smaller choices.

### Deferred

| Item | Reason |
|---|---|
| All tests, all sims, new UIFixtures routes | AJ superseded verification. Guardrails are a later prompt. |
| Seasonal pack events, the buyback offer, the co-branded pack | Stretch rows of plan section 10. |
| The pack secondary market | Cut row of plan section 10. |
| Sentiment on the show floor and for store customers | See the deviation table. |
| Damage to a lent card | See the deviation table. |
| A `.friendship` aura | The plan names the source and gives no rule for its start. |
| Bulk cards as base units of a player pack | Bulk has no item IDs, so it cannot be in escrow. |
| An appearance at the store of the player | The plan lists shows, stores, the flea market, and auctions as venues. |
| A direct entry to an appearance on the Go screen | The floor of the visit, the calendar, and the detail screen show it. |
| Stock for the `sellTheirPack` favor | See the deviation table. |
| A public listing screen as a buyer sees it | The game has no such screen. The publish sheet and the run screen show the seal. |
| The type `PackUnit` | Plan section 3 names it. The code declares it and does not use it. It can be removed. |
| The removal of the lenient decode fallbacks of older systems | They are decode defaults that other code reads. It is a separate cleanup. |
| `docs/19-prototype-values.md` | It does not list the constants of this feature. Plan section 13 does not name it. |
| The balance of each number | No play test and no sim ran. Phase 10 did the balance pass by reading only. |

### Guardrails for the follow-up prompt

This list is a copy of the list "For a later guardrail" of each section below. It has 154 items. The most
important items are the money and item rules:

- Draws are finite and without replacement, and a relaunch never changes a unit (phase 0 and phase 1).
- Odds on the screen, the draw, the EV, and the satisfaction of a buyer use the same tier data (phase 1).
- No item is sellable two times, and pool + sold + returned + lost = added (phase 6).
- A junk run loses money for the player (phase 6: the `-scamsim` proof that does not exist).
- The cost of a callout scales with the tier of the accuser (phase 8: the `-dramasim` examples that do not exist).
- A year of End Day steps has no crash, no negative count, and a stable world (phases 9 and 10: `-worldsim`, `-yearsim`).

**Phase 0 and phase 1: save schema, Odds Engine, print runs, mystery shop on the engine**

1. An old save (no `schemaVersion`) shows the notice one time; the next launch shows no notice. (Phase 0 saw this one
   time on the simulator, before the rule changed.)
2. `SplitMix64(seed: 1)` gives `0x910A2DEC89025CC1` then `0xBEEB8DA1658EEC67` (the reference values of the algorithm).
3. EV of the ladders: Standard 0.82, Steady 0.88, Jackpot 0.71 (±0.005); shop 0.90; Anything 0.91.
4. A full draw of each ladder gives the exact count of each tier, and each slot one time.
5. 100,000 draws agree with the published odds.
6. The same seed gives the same order. A resume at `sold = k` gives the same units as the first session.
7. Validation refuses 250 units on Standard, 500 on Jackpot, and counts that do not add up.
8. `OddsEngine.fill`: each result is in the band, for one item and for a combination; a band outside the pool gives nil.
9. `fillPackUnit`: each unit of each shop line and each tier has a market total in its band. Measure how often a fill
   fails (base price index against the market of today), most of all for the grails of `vault-diamond`,
   `crate-vintage` and `crate-stack`, and the Legend tier of `any-huge`.
10. Each of the 11 shop lines opens a run (`packPoolGap` finds no gap). A line with a gap shows "This box is not
    available today."
11. Measure the time of the first `packPool` call (it reads each set file). Move it off the main thread if it is slow.
12. `openPackRun` with a band that the pool cannot fill returns `.pool(tierID:)` and adds no run.
13. Money: a purchase takes the price one time; a purchase that fails takes no money and no unit; the cost basis of
    the items adds up to the price; a sell back pays 85% of market one time and removes the order; a kept unit goes
    to the Inventory one time.
14. A bought unit survives End Day and a save round trip (`creator.runs`, `creator.orders`, `sold`).
15. `packRunsEndDay`: NPC sales are `round(size × sellRate × hype)`; a run closes at its last unit with all grails in
    `chase`; the next shop run has `serial + 1` and a new seed.
16. The shop screen, the opening screen, and `OddsSheet` on a small screen.

**Phase 2: influencer catalog, state, audience overlap, directory**

17. Catalog: 24 unique IDs; each niche sums to 1; each circle and rival ID exists and has its other side; each
    ladder name exists; each theme has 5 tier names; no name matches a real creator.
18. `seedInfluencers()` runs two times with no change; a new run has 24 states.
19. Decay: a relationship of 20 with no contact is 20 on day 14, 19 on day 21, 18 on day 28; a contact starts the
    count again; a negative value moves up toward 0; the value never crosses 0.
20. Overlap: a new player has an equal vector; 60 days of vintage sales move the overlap with Ada up and with
    Bramble down; a day older than 60 days leaves the tally.
21. `noteAudienceSale` gets the item IDs while the items are still in the Inventory (check each sale path that calls
    `addReceipt`).
22. The three screens on a small screen; the graph labels do not overlap; VoiceOver reads the link lists.

**Phase 3: influencer packs for the player, and the first perks**

23. Each of the 24 themes starts a run. Record which themes use a fallback pool, and the time of `dropsEndDay` on
    a day with many starts.
24. One influencer has at most one open run. A sell-out closes the run and sets `nextRunDay` 7 to 21 days later,
    and not before the cadence day.
25. A purchase takes the price one time and makes one order. The sixth purchase of a run on one day is refused. A
    purchase on the next day is permitted.
26. A run that sells out between the screen and the confirm takes no money.
27. A relaunch between the purchase and the opening shows the same unit. A relaunch does not change the next draw.
28. An order arrives after 3 days. Keep moves each item into the Inventory one time. Sell back pays 85% one time.
    The order is gone after each of the two.
29. Video: check `views` and the follower gain against the formulas for each tier, with and without the 3-day rule,
    with perk 2, and with `complain`. One unit gives one video. `shortBlock` rules apply (no account, burnout).
30. `complain` gives -6 and sets `complaintDay`. `laugh it off` gives +2. A pack that is not bad ignores a reply.
31. A run in a scandal has no NPC sales and no purchase. A flop closes after 21 days.
32. `perkActive`: false at 39, true at 40; row 24 true at 20; true for 14 days after a collab (after phase 4).
33. Each of the 9 perk hooks changes its value only while the perk is active. Perk 13: the item is the same on
    each day of the week, and a purchase removes it. Perk 21: an honest sealed item never reads as fake.
34. An old save with no `filmed`, `boughtDay`, `boughtToday`, `complaintDay` decodes.
35. `PackDropsView`, `PackDetailView`, `PackOpenView` on a small screen, with Reduce Motion, and with VoiceOver.

**Phase 4: collabs, favors, and the network**

36. Each of the three paths makes a deal for each tier where the plan permits it. A Mega refuses the mutual path, and
    the payment path with a favor value of 0. Follower count alone never opens a Mega.
37. The fee leaves the cash one time, at the yes. A cancel, a break of a waiting deal, and `influencerLeft` pay it
    back one time. A missed deal and a done deal never pay it back.
38. `crossGain` equals the plan examples: 372 for the Mid example, and the cap of 4,800 for the Mega example.
39. Each refusal gives one `CollabRejection`. A refusal takes the hour and no money, and spends no favor.
40. The risk event of a deal is the same after a relaunch. The scandal takes `tierWeight` reputation one time.
41. A deal on a day that passed is missed one time: -15 relationship. A co-stream with no stream on its day is missed.
42. A co-stream: the guest is on the session, on the snapshot, and on the post. A resumed stream keeps the guest.
    The revenue share uses the stream sales one time.
43. The revenue share equals `(view pay + direct sales) × share`. The ledger has `sponsorship` for the direct sales
    and `creatorPayouts` for the fee and the share.
44. Cooldown: 21 days for the same influencer, 14 days between two Megas.
45. A favor adds one entry, plus one entry of `floor(value / 2)` for each circle member, and -5 for each rival. A
    part entry adds no more parts. An entry expires after 90 days. The favor path spends whole entries.
46. A lent card cannot be sold, listed, shelved, traded, graded, or lent again, and it comes back after 7 days. A
    found card leaves the stock one time and pays market one time.
47. Perk 17: the fee does not rise after an early collab. Perk 18: 1.2 before the cap.
48. An old save with no `guestID`, `result`, `scandalDay`, `invited`, `via`, `lockedFee` decodes.
49. `CollabPitchSheet`, `CollabResultView`, `FavorLedgerView` on a small screen and with VoiceOver.
50. `inboxItems()` time with the 24 influencers (`collabInvite` and `favorAsks` run on each call).

**Phase 5: reputation aura**

51. No axis total passes ±25%, with 1 to 5 sources and with mixed signs.
52. The stack: 100%, 50%, 25%, 0. The total in `AuraSheet` equals `auraValue(axis)`, and `auraMultiplier` equals
    `1 + auraValue(axis)`.
53. The strength on each day from the start to the expiry, for each tier, for 14 and for 30 days. The value is 0 on
    the end day, and `aurasEndDay` removes the aura.
54. A second collab with the same influencer leaves one aura. An off-script collab has `dramaRisk` 0.08 higher.
55. The flip: each good effect becomes bad at 50%, each bad effect stays, the end day stays, and a second flip
    changes nothing. An aura that starts in a scandal starts flipped.
56. `auraNeeds`: the value is 0 below the floor and applies at the floor.
57. Each of the six hooks changes its rule only when the axis has a value, and gives the old result with no aura.
    Record the store revenue and the show offers with a +25% and a -25% axis.
58. An old save with no `flipped` decodes.
59. `AuraStrip` and `AuraSheet` on a small screen, with 6 chips, and with VoiceOver.
60. The time of `rollStoreSales` and of the Hub body with 5 auras (`customerMix` reads the aura for each customer).

**Phase 6: player packs, the online channel, the Trust Score**

61. Rule 6: for each pack after each action, `packBalance(pack).ok` is true. Actions: publish, sale, return, close,
    pulled chase, whole-run refund, theft, water damage, sell-out.
62. No path sells, lists, grades, trades, gives, auctions, or ships an item with `.inMysteryPool`. Search each
    function that removes from `data.raw`, `data.slabs` or `data.sealed` by ID.
63. A relaunch between two sales gives the same slot, the same stars, and the same return roll.
64. A junk run (items worth 10% of the price) loses money on the online channel: sales, then the whole-run refund.
    Also with runs of 10 units that the player closes at 9 reviews.
65. The money: `gross − refunds − fees` of a pack equals the sum of its ledger rows plus `heldTotal`.
66. A held payment pays on `saleDay + 7`. A refund before that day comes out of the held payment, not the account.
67. The formulas of plan section 9 against `packAppeal`, `packConvert`, `packStars`, `packReturnChance`,
    `packRepeatChance`, and `packTrustParts`.
68. The daily cap, the 10-unit limit below trust 30, and the run limits 20 / 50 / 150 / 500.
69. The lie chance per day, and that a found lie opens a callout in the same End Day.
70. The 28-day ban stops the online sales of all runs, and the publish.
71. The undo path of `publishPack` (escrow count not equal) cannot free an item of another pack.
72. `PackBuilderView` with 500 units and 2,000 candidates: the time of `refillPack` and of the body.
73. An old save with no `packSeller`, `packBanUntil`, `realEV`, `claimedEV` decodes.
74. Perk 3 keeps a fake out of a pack. Perk 15 changes the sales only at $100 or more.

**Phase 7: social, booth and store channels, marketing, show repacks on the engine, perks 4, 9, 20**

75. A junk run loses money on the social channel, the store channel and the booth. The booth case: two sales, two
    refunds, the items are gone, the ban is set.
76. The booth ban covers the rest of the show and all of the next large show, then ends.
77. A booth refund for a cash sale books one `.refund` ledger row and does not touch a held payment of another channel.
78. A pack sells at most 40 units at one show. `boothSold` and `boothAngry` reset at a new show.
79. The item balance holds after gifts: a gifted unit counts in `itemsSold` and has the state `.gifted`.
80. A gift gives no money, no review, and no `soldBy` count. `packMarketingEndDay` ignores it (`paid == 0`).
81. The social campaign stops after 5 days and when the followers fall below 1,000.
82. A relaunch at a show does not give a second repack unit for one payment: `openRepack` and
    `buyMysteryAtShow` run in one call, then the save.
83. Each repack tier opens a run. If the pool gap check fails for both ladders, the old open is used on each
    purchase. Check which path each of the three tiers takes.
84. The repack hit has the right kind: raw for modern and vintage, a slab for the slab box.
85. `collabQuote` for `.packPromo` with a split, and the refusal `badPack` at trust 70 with a ratio below 0.5.
86. A `.packPromo` collab starts a `.promo` aura and not a collab aura. A promotion ends on `endDay`.
87. Perk 4 lifts `expectedCustomers` by 8%. Perk 9 applies only at a show. Perk 20 adds 1 loyalty point each 7 days.
88. Perk 23 lowers the follower loss, the authenticity loss and the hype loss of a bad video by 30%.
89. The booth line replaces `ShowSession.note`. Check that it does not hide a more important note.

**Phase 8: influencer callouts, rumors, tier rules, sponsor pause, perks 10, 11, 12, 24**

90. Start heat of each cause and tier against the formula, with the clamp 10 to 100.
91. Decay: a Micro callout of heat 33 ends in 10 days. A Mega callout of heat 100 ends in 44 days.
92. The tier does not change when the accuser gains or loses followers during the callout.
93. Follower loss: Micro 72 and Mega 1,142 with the inputs of the plan. The cap is 30%. Make it right halves it. A
    beaten false callout costs 0.
94. Pack penalty and store penalty: caps 60% and 30%. A callout from a person or a flipper gives 0.
95. Pile-on: the roll count of each tier (1, 2, 4, 8), the attacker limit (1, 2, 3, 5), and no influencer in both lists.
96. Defense needs relationship 40 and trust 50. The heat never goes below 0.
97. A rumor becomes a callout on the due night. A fixed rumor and a rumor with no cause do not.
98. One cause does not start two rumors for one run. One influencer does not repeat one cause in 30 days.
99. Refund on make it right: each sale is refunded one time, and the ledger has one `.refund` row for each.
100. A part refund followed by a full refund gives a total of heat ×0.4 and relationship +5.
101. The limit of 3 open callouts holds with influencer accusers. The merge keeps the larger `accuserFollowers`.
102. Sponsor limits of each tier: offer stop, pause, end. A pause and a Macro or Mega end need legit 0.7 or more.
103. A paused deal gives no pay and no gifts, does not fail its deadline, and starts again below heat 35.
104. No saved rival has the kind `creator`. A save with schema 2 is deleted with the notice.
105. Perk 10: -20 on a `kids` callout, one time for each callout. Perk 12: 4 days of warning.
106. Perk 11: the second use in 30 days is refused. The lie can come out again, and its `discoveredDay` is nil.
107. Perk 24: the 3 units leave the run one time, the money is booked as a sale, the item balance holds, the second
     request in 60 days is refused, and a lie that comes out removes the seal and the +10.
108. The End Day order: the rumors and causes run before the heat moves, and the sponsor step runs after it.
109. A feud callout (`target: .influencer`) gives no cost to the player and no sponsor effect.

**Phase 9: the ambient influencer loop, openings, appearances, feud support, perk 16**

110. The same seed and the same player actions give the same 28 days of the world: followers, phases, news, appearances.
111. A relaunch on a day does not change the result of the next End Day.
112. The momentum stays in -1 to +1. The followers never go below 100. The trust stays in 0 to 100.
113. The follower change of one post against the formula for each phase, tier, and result. The gain of one post is at most 10%.
114. The heat decay of each tier. A heat below 0.5 becomes 0.
115. At most 2 influencers are in a scandal and at most 2 are retired at one time.
116. A run of 365 days has at least one scandal and one comeback. The chance is high, not certain: measure it over many seeds.
117. A scandal flips the aura one time, pauses the run on the same night, takes 20 trust, and ends the openings of the influencer.
118. A paused run sells zero. An order that the player paid for arrives during the pause.
119. A retirement refunds the scheduled collab fee, ends the aura, and never happens with a scheduled collab.
120. Sell-out: +1 trust one time for each run. Flop: -3 trust one time, and the run is closed.
121. NPC collab gain: `min(other × 0.01 × overlap, 0.05 × own)` for each side.
122. Rival callout: the target loss against the formula, the trust change, and one feud for each pair in 14 days.
123. Caps: at most 3 news lines a day, 40 kept, 1 ambient inbox item a day, 3 in 7 days, 3 open openings.
124. An event above a cap still changes the numbers.
125. The collab window adds exactly 0.3 to `collabBenefit` and ends after 7 days.
126. "Audience without a home" multiplies `packConvert` by `1 + 0.5 × overlap` and ends after 14 days.
127. "Needs a card": the card favor has 1 more value, adds one `FavorEntry`, and ends the opening.
128. Appearances: at most 2 a day, none for a paused or retired influencer, and each one matches an event of the calendar.
129. "Say hello" and "Talk": the relationship values, one action for each influencer in 14 days, and the refusal at -20 or below.
130. A pack bought at an event is in the orders with the arrival day of today, and the daily purchase limit still applies.
131. The side choice: one choice for each feud, the relationship changes of both sides, and one `FavorEntry` for "Defend".
132. Perk 16: one offer in 28 days, the price is 1.1 times market, the card has no status, and the sale removes the card one time and books one sale.
133. A save from phase 8 loads with no loss: each new field is optional.

**Phase 10: audience sentiment, rivalries, chase board, limited drops, balance pass**

134. Each sentiment value stays in -100 to +100. With no event, each value reaches 0 and the key leaves the save.
135. `sentimentDemand` is in 0.8 to 1.2, and it is 1 with no weights and with no values.
136. One pack review changes the sentiment by the value of its stars, shared over the segments of the unit. A gift has no review and no change.
137. The start of an influencer callout changes the sentiment one time. A rumor that the player fixes changes nothing.
138. The end of a callout about the player changes the sentiment one time. A feud between two influencers changes it only through the side choice.
139. Only `sentimentDemand` reads `data.creator.sentiment` in a game rule.
140. A limited run that closes (sell-out, flop, or retirement) never opens again. The next run of that influencer has a new serial and starts 364 days or more after the start of the last one.
141. A run that is not limited keeps the cadence rule and the restock delay.
142. The chase board shows each top-tier pull one time, with the correct day. Live units + pulls equals the count of the top tier for an honest open run.
143. The followers of an influencer never go above 5 times the catalog reach, on each write path.
144. A save from phase 9 loads with no loss: phase 10 adds no saved field.

**Phase 10 follow-up: booth pack stack, promotion target, rumor in the Inbox, seal on the listing**

145. A promotion sells units of the selected run only. With no selection, it sells units of the newest open run.
146. A save with a `CollabDeal` that has no `packID` loads, and its promotion uses the newest open run.
147. The pitch screen lists only open runs with units left that are published on or before today.
148. The Inbox has exactly one entry for each callout rumor. The entry leaves when the player fixes or buries the rumor, and when the rumor becomes a callout.
149. The seal row shows only when `hasOddsSeal` is true. It leaves on the day after `sealUntil` and when a lie comes out.
150. The stack count agrees with `boothPacks(at:).left` after each booth sale. The stack leaves when the booth stops.
151. No doc and no tool input names `FundingMigration.swift` as a file that exists.

**Docs: the design record, the feature list, the dependency graph**

152. `tools/depgraph/build.py` runs with no error on a clean tree, and it changes no file.
153. Each number in `docs/83-influencers-and-mystery-packs.md` agrees with its `Balance` constant.
154. The catalog table of file 83 agrees with `Model/InfluencerCatalog.swift` (names, tiers, perks).

---

## Rule that supersedes the plan: no verification in this build

The owner superseded the plan two times on 2026-12-23. The second rule replaces the first rule.

1. First rule (replaced): no test target and no test script; a DEBUG `-oddssim` verifies the Odds Engine.
2. Rule in force: **no verification in this build.** No tests, no sims, no test scripts, no new UIFixtures routes.
   The checks of plan section 12 and all of plan section 14 are superseded. `-oddssim`, `-packsim`, `-collabsim`,
   `-perksim`, `-dramasim`, `-scamsim`, `-worldsim`, `Hub/PackSim.swift`, `tools/dev/oddstest.sh` and
   `tools/dev/oddstest/` do not exist and must not exist. The sims that were in the repo before this feature stay.
   A phase is complete when it builds with 0 warnings and is committed. Guardrails come in a later prompt.

Each phase section has a list "For a later guardrail". The list names each thing that nothing verified.
`Model/OddsEngine.swift` stays pure (Foundation only), so a guardrail can compile it alone.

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

## Phase 1: Odds Engine, print runs, mystery shop on the engine

### What phase 1 built

- **`Model/OddsEngine.swift`** (pure, Foundation only): `SplitMix64`, `PackTier`, `PackLadder` with the three
  standard ladders as data (`standard`, `steady`, `jackpot`), `PackDraw`, `OddsError`, and `enum OddsEngine`.
- **`Model/PackRun.swift`**: the saved types `PackRun`, `PackOrder`, `PackSeller`, `Disclosure`, `PoolFilter`,
  `PoolKind`, `ChasePull`, `MysteryContents`; the read types `GrailStatus`, `PackUnit`, `PackPool`; and the
  `GameStore` functions that open a run, take a unit, make the contents, and sell a unit to the player.
- **The mystery shop** (`Model/MysteryShop.swift`, `Buy/MysteryShopViews.swift`) sells units of rolling `PackRun`s.
  `PullBand`, `MysteryOrder`, `MysteryPacker` and `GameData.mysteryOrders` are gone. The orders are in
  `creator.orders`. The 11 lines keep their IDs, names and prices.
- **`Buy/OddsSheet.swift`**: `OddsSheet(runID:showUnsoldEV:)`. All numbers come from the run.
- `GameStore.endDay` calls `packRunsEndDay()` after `rivalsEndDay()`.

### Files changed

- New: `Model/PackRun.swift`, `Buy/OddsSheet.swift`.
- Changed: `Model/OddsEngine.swift`, `Model/MysteryShop.swift`, `Buy/MysteryShopViews.swift`,
  `Model/CreatorEconomy.swift` (the stubs of `PackRun` and `PackOrder` are removed), `Model/GameStore.swift`
  (`packPoolCache`, no `mysteryOrders`, the End Day hook), `app/PokeVendor.xcodeproj/project.pbxproj`,
  `docs/81-mystery-shop.md`.

### How the engine works

- **Order of sale.** `OddsEngine.order(size:seed:count:)` is a Fisher-Yates shuffle from the front with
  `SplitMix64.below`. Entry k is the slot of the unit that sells at position k. The first k entries do not change when
  `count` grows, so `seed` and `sold` fix each unit.
- **Slots.** The slots of tier 0 come first, then the slots of tier 1, and so on. `PackDraw` has `index` (position of
  the sale), `slot`, `tierIndex`, and `ordinal` (position in the tier).
- **Validation.** `OddsEngine.validate(tiers:size:)` refuses no tiers, a size under 1, a tier count under 1, a bad
  band, a duplicate tier ID, and counts that do not add up to the size. `validate(ladder:size:)` refuses a size that
  gives a fractional count (250 units on the Standard ladder).
- **Fill.** `OddsEngine.fill(low:high:values:rng:minItems:maxItems:attempts:)` selects one candidate in the band, or
  combines candidates until the total is in the band. Nil means that the pool cannot fill the band.
  `GameStore.fillPackUnit` uses it on a `PackPool`.
- **Pool.** `PackPool` is an index of candidates by **base price** (raw print, print in 7 slab grades for a raw price
  of $5 or more, sealed product, loose pack). The game builds it one time for each launch and each filter. The fill
  makes each copy and adds the market values of today. It accepts a result only if the total is in the band.

### API for later phases

| Need | Call |
|---|---|
| Ladder tiers for a run size | `PackLadder.named(id)?.tiers(size:names:)` (nil if the size is not a multiple) |
| A ladder with own bands | `PackLadder.Row(id:name:per:low:high:)` |
| Open a run (influencer, vendor repack) | `store.openPackRun(seller:title:price:tiers:size:disclosure:limited:sellRate:pool:claimed:seed:)` returns `Result<PackRun, PackRunError>`. With a pool, it refuses a tier that the pool cannot fill. |
| Open a player run | The same call with `seller: .player`, `pool: nil`, and `claimed:` if the listing is not honest. The caller makes the real units. `PlayerPack.units[draw.slot]` is the unit of a draw: put the units of tier 0 first, then tier 1. |
| Sell one unit to the player | `store.buyPackUnit(runID:terms:extras:)` returns `PackOrder?`. `PackPurchase` has the seller name, the ledger category, the delivery days, the buyback share, and the ship days. |
| NPC buys units | `store.npcBuyPack(runID:count:)` returns `[PackDraw]` in the order of sale. |
| Take one unit without contents | `store.takePackUnit(runID:byPlayer:)` |
| Daily NPC sales | `store.packRunsEndDay()` does it for each open run with `sellRate > 0` that is not paused. It uses `OddsEngine.npcSales(size:sellRate:hype:)`. |
| Hype | `store.packHype(_ run)` returns 1 now. Phases 3, 5, 7 and 9 multiply their effects here. |
| Close a run | `store.closePackRun(id)`. `packRunClosed(_:)` is the one place for a follow-on action of the seller. |
| Odds | `run.shownTiers`, `OddsEngine.publishedOdds(tier, size:)`, `OddsEngine.oneIn(tier, size:)`, `run.liveOdds`, `run.remaining` |
| EV | `run.ev` (real tiers), `run.shownEV` (listing), `run.evUnsold` |
| Grail | `run.grail` gives `GrailStatus` (`remaining`, `pulls` with the day, `text`). `run.chase` has each sale of the top tier with `byPlayer`. |
| Contents for a band | `store.fillPackUnit(low:high:pool:rng:source:)` and `store.makePackContents(run:draw:source:)` |
| Runs of a seller | `store.openPackRun(of:)`, `store.packRuns(of:)`, `store.packRun(id)` |
| The sheet | `OddsSheet(runID:)`; `showUnsoldEV: true` adds the EV of the unsold units (the perk of Priya) |

The top tier is the last tier of the list. `PackRun` and `PackOrder` decode inside arrays: a new saved field must be
Optional.

### Ambiguities and choices

- **Shop ladders.** The shop keeps its prices, names and bands (plan question 4). The old chances become exact counts:
  Rip Vault and Sealed Crate 60/28/10/2 for each 100 units (`Balance.mysteryLadder`, EV 0.90). The Anything Box is
  380/463/130/25/2 for each 1,000 units (`Balance.anythingLadder`, EV 0.91, disclosure `.none`).
- **Run sizes and sell rates are new numbers**: 100 units (1,000 for the Anything Box); 6%, 4% and 3% for each day.
- **Rolling.** The next run opens in `ensureShopRuns()`, which the shop view and `buyMystery` call. End Day does not
  open runs, so End Day does not build the pool.
- **The pool uses base prices; the exact check uses the market of today.** A pool at the market of today needs a
  price factor for approximately 34,000 prints on each day, on the main thread. The band rule is not weaker: the
  total of each unit is checked at the market of the draw day. The check at creation (`packPoolGap`) uses base prices.
- **Contents and the relaunch.** The tier of a unit comes only from the seed and the position. The item selection
  uses a generator from (run seed, position). The condition of a raw card still uses the system generator
  (`Condition.packFresh`, `.played`), and the prices change each day. For these reasons the game makes the contents
  at the purchase and writes the save at once (`saveNow`). A relaunch reads the saved contents and does not make them
  again.
- **A unit that the pool cannot fill today** is not sold to the player: no money moves and `sold` does not change.
  NPC sales at End Day can take that unit.
- **Anything Box extras.** Supplies (25%) and bulk (50%) are extras outside the tier value. The old box could be bulk
  only. Now each box has items in its band. "Dud" is 0.05 to 0.3 of the price.
- **`crate-vintage`** takes sealed products and loose packs of the vintage and older sets, combined if necessary.
  **`crate-stack`** prefers 3 or more loose packs, 8 at most.
- **Sell back** works for each order with a `buyback` share, and counts cards and sealed items. Only Rip Vault sets it.
- **`store.mysteryOrders`** gives only the orders of the shop. `store.packOrders` gives all orders.
- **Closed runs** stay 90 days (`Balance.packRunKeepDays`), longer if an order or a player pack uses the run.
- **Schema.** `GameData.currentSchema` stays 2. A save of phase 0 has no runs and no orders.
- **Live counts on a dishonest listing.** `OddsSheet` shows no live counts and no grail state if `claimed` is set.
  Phase 6 must decide what such a listing shows.

### Check result

- Build: 0 warnings, `rc=0`. By the rule in force, nothing else was verified. No sim ran to its end.
- A first version of `Hub/PackSim.swift` (`-oddssim`) existed for a short time. It was deleted before the commit, and
  it is in no commit.

### For a later guardrail (phase 0 and phase 1)

1. An old save (no `schemaVersion`) shows the notice one time; the next launch shows no notice. (Phase 0 saw this one
   time on the simulator, before the rule changed.)
2. `SplitMix64(seed: 1)` gives `0x910A2DEC89025CC1` then `0xBEEB8DA1658EEC67` (the reference values of the algorithm).
3. EV of the ladders: Standard 0.82, Steady 0.88, Jackpot 0.71 (±0.005); shop 0.90; Anything 0.91.
4. A full draw of each ladder gives the exact count of each tier, and each slot one time.
5. 100,000 draws agree with the published odds.
6. The same seed gives the same order. A resume at `sold = k` gives the same units as the first session.
7. Validation refuses 250 units on Standard, 500 on Jackpot, and counts that do not add up.
8. `OddsEngine.fill`: each result is in the band, for one item and for a combination; a band outside the pool gives nil.
9. `fillPackUnit`: each unit of each shop line and each tier has a market total in its band. Measure how often a fill
   fails (base price index against the market of today), most of all for the grails of `vault-diamond`,
   `crate-vintage` and `crate-stack`, and the Legend tier of `any-huge`.
10. Each of the 11 shop lines opens a run (`packPoolGap` finds no gap). A line with a gap shows "This box is not
    available today."
11. Measure the time of the first `packPool` call (it reads each set file). Move it off the main thread if it is slow.
12. `openPackRun` with a band that the pool cannot fill returns `.pool(tierID:)` and adds no run.
13. Money: a purchase takes the price one time; a purchase that fails takes no money and no unit; the cost basis of
    the items adds up to the price; a sell back pays 85% of market one time and removes the order; a kept unit goes
    to the Inventory one time.
14. A bought unit survives End Day and a save round trip (`creator.runs`, `creator.orders`, `sold`).
15. `packRunsEndDay`: NPC sales are `round(size × sellRate × hype)`; a run closes at its last unit with all grails in
    `chase`; the next shop run has `serial + 1` and a new seed.
16. The shop screen, the opening screen, and `OddsSheet` on a small screen.

### Deferred

- `packRunClosed(_:)` has no action yet. Phase 3 (influencer relaunch) and phase 6 (player run) fill it.
- `PackUnit` is declared and not used yet (plan section 3 names it). Phase 6 uses it or removes it.

---

## Phase 2: influencer catalog, state, audience overlap, directory

### What phase 2 built

- `Model/Influencers.swift`: the types of the catalog (`Segment`, `ReachTier`, `Archetype`, `AuraEffect`,
  `CalloutStyle`, `PerkID`, `Perk`, `PackTheme`, `Influencer`), the 14 archetypes with the values of section 4A, and
  the store functions (state, seed, follow, relationship, decay, audience vector, overlap, actions).
- `Model/InfluencerCatalog.swift`: the 24 entries. The file is data only. To add an influencer, add one entry.
- `Social/InfluencerViews.swift`: `InfluencerDirectoryView` (cards and filters for tier, segment, followed),
  `InfluencerDetailView` (stats, the six aura labels, pack, perk, circle, rivals, history, actions with a reason when
  an action is locked), `NetworkView` (graph of circles and rivalries, the favors that people owe the player).
- Entry: Social tab, row "Influencers", below the sponsor directory. Routes `.influencers`, `.influencer(id)`,
  `.network`.
- End Day: `influencersEndDay()` runs after `rivalsEndDay()` and before `packRunsEndDay()`.

### Files changed

- New: `Model/Influencers.swift`, `Model/InfluencerCatalog.swift`, `Social/InfluencerViews.swift`.
- Changed: `Model/CreatorEconomy.swift` (`creator.audience`, `AudienceDay`, `InfluencerState.lastContactDay`,
  `InfluencerState.packVideoDay`), `Model/GameStore.swift` (seed at the two `seedRivals()` sites, End Day line),
  `Model/Sales.swift`, `Model/Social.swift`, `Model/Shorts.swift` (one audience line each), `App/AppNav.swift`,
  `Social/SocialViews.swift`, the project file.

### API for later phases

| Need | Call |
|---|---|
| Catalog entry | `Influencer.id("kit")`, `Influencer.catalog` |
| Saved state (default for an ID without state) | `store.influencerState(id)` |
| Change the state | `store.updateInfluencer(id) { $0.heat += 5 }` (no save; the caller saves) |
| Relationship change, clamped to -100...100, with a history line; it counts as contact | `store.changeRelationship(id, by:, note:)` |
| Contact with no value change | `store.touchInfluencer(id)` |
| History line | `store.rememberInfluencer(id, text)` |
| Tier of today (from the followers of today) | `store.influencerTier(id)`; catalog tier: `Influencer.tier` |
| Overlap 0...1 | `store.audienceOverlap(id)`; player vector: `store.playerAudience` |
| Aura values | `Influencer.aura` (`[AuraEffect]`), gate `Influencer.auraNeeds` (Inez: 20) |
| Circle and rivals | `Influencer.circle`, `Influencer.rivals` (IDs, written on both sides) |
| Fee range, pack theme, callout style, perk | `priceRange`, `pack`, `calloutStyle.label`, `perk` |
| Action buttons of the detail screen | `store.influencerActions(id)` returns `[InfluencerAction]`; add a `Kind` case and a line there, and a case in `InfluencerDetailView.run(_:)` |
| Daily step | `store.influencersEndDay() -> [String]`; phase 9 adds the ambient loop there |

### Ambiguities and choices

- **Player audience vector.** The game saves no log of sales. `creator.audience` is a new saved tally for each day
  (`AudienceDay`). A post, an episode, and a sale add weights to it. The vector is an equal prior (1 for each
  segment) plus the last 60 days, normalized. The weights of each post type and each series format are in
  `Balance.audienceOfPost` and `Balance.audienceOfSeries`. The segments of a sold item come from
  `audienceSegments(ofItem:)` (kind, era, price).
- **Niche vectors.** The plan gives the niche as words. The six shares of each influencer are a choice of this build.
- **Circles and rivals.** The plan fixes three links (Kit to Ripley to Maxx, Frank and Dee, Rex and Maxx). The other
  links are a choice of this build. Each link is written on both sides.
- **Pool filters.** The plan gives the pool as a theme text. The filter of each theme (eras, kinds, wear, maximum
  items) is a choice of this build.
- **Handles and personalities** are short invented texts. The plan gives the personality words.
- **No contact.** `lastContactDay` holds the last contact. A follow is not a contact, because a follow and unfollow
  cycle would stop the decay at no cost.
- **Tier labels.** The directory shows the tier from the followers of today, not the catalog tier.
- **Name.** The existing `relationshipsEndDay()` belongs to the regulars. The new step is
  `influencerRelationshipsEndDay()`.

### Check result

- Build: 0 warnings, `rc=0`. By the rule in force, nothing else was verified. No screen was opened on a simulator.
- One design aid ran one time in the generator script of the catalog, outside the repo: each circle link and each
  rival link has its other side, and each niche vector sums to 1. It printed no error. It is not in the repo.

### For a later guardrail (phase 2)

17. Catalog: 24 unique IDs; each niche sums to 1; each circle and rival ID exists and has its other side; each
    ladder name exists; each theme has 5 tier names; no name matches a real creator.
18. `seedInfluencers()` runs two times with no change; a new run has 24 states.
19. Decay: a relationship of 20 with no contact is 20 on day 14, 19 on day 21, 18 on day 28; a contact starts the
    count again; a negative value moves up toward 0; the value never crosses 0.
20. Overlap: a new player has an equal vector; 60 days of vintage sales move the overlap with Ada up and with
    Bramble down; a day older than 60 days leaves the tally.
21. `noteAudienceSale` gets the item IDs while the items are still in the Inventory (check each sale path that calls
    `addReceipt`).
22. The three screens on a small screen; the graph labels do not overlap; VoiceOver reads the link lists.

### Deferred

- Collab, gift, favor, shoutout and callout actions: phases 4 and 8 add them to `influencerActions`.
- The aura values have no effect yet. Phase 5 applies them.

## Phase 3: influencer packs for the player, and the first perks

### Built

- `Model/InfluencerPacks.swift`: the drops of the influencers. A drop is a `PackRun` of the engine with
  `PackSeller.influencer(id)`, the tiers of the catalog theme, and the disclosure `.fullOddsLive`. It has the
  purchase, the opening video, and the daily step.
- `Model/Perks.swift`: the single reader `perkActive(_:)` and the helpers of perks 13 and 21.
- `Buy/PackDropViews.swift`: `PackDropsView` (orders, runs on sale, coming drops), `PackDetailView` (theme art,
  tiers, `OddsSheet`, purchase), `ThemeArt`.
- `Rip/PackOpenView.swift`: `PackOpenView` (tier first, then the items, the video choice, the reply to a bad pack,
  keep or sell back with the cost and the result).
- Entry points: Buy tab, row "Pack drops"; the influencer screen, action "See the pack drop".

### Files changed

New: `Model/InfluencerPacks.swift`, `Model/Perks.swift`, `Buy/PackDropViews.swift`, `Rip/PackOpenView.swift`.
Changed: `Model/PackRun.swift`, `Model/Influencers.swift`, `Model/CreatorEconomy.swift`, `Model/Shorts.swift`,
`Model/Upgrades.swift`, `Model/MarketCalls.swift`, `Model/Hunting.swift`, `Model/Shows.swift`,
`Model/Counterfeits.swift`, `Buy/OddsSheet.swift`, `Buy/BuyViews.swift`, `Inventory/DetailViews.swift`,
`Social/InfluencerViews.swift`, `App/AppNav.swift`.

### Perk hooks

| Row | Perk ID | Hook |
|---|---|---|
| 1 | `viralChance` | `postPackVideo` gives `postShort` a `viralFactor` of 2 for a pack of the influencer with this perk |
| 2 | `packViews` | `postPackVideo`: views × 1.25 |
| 5 | `gemChance` | `CardDetailView` (`Inventory/DetailViews.swift`): the line "GEM CHANCE" of a raw card |
| 6 | `gradingFee` | `gradingFee` (`Model/Upgrades.swift`): × 0.9 |
| 7 | `extraCall` | `callBlock` (`Model/MarketCalls.swift`): one more open call |
| 8 | `packEV` | `OddsSheet`: the expected value of the unsold units shows |
| 13 | `thriftDeals` | `huntStock` (`Model/Hunting.swift`): one more item at each thrift store, at 50% to 70% of market |
| 14 | `fleaHaggle` | `counter` (`Model/Shows.swift`): the sell limit at a flea market × 0.95 |
| 21 | `spotReseals` | `applyFakeReadings` (`Model/Counterfeits.swift`): a resealed item of the last 7 days reads as fake |

### APIs for the later phases

| API | Use |
|---|---|
| `perkActive(_ id: PerkID)`, `perkActive(of:)`, `perkStatusText(_:)` | Each later perk hook reads these. Phase 4 must make "14 days after a collab" true: `perkActive` reads `InfluencerState.lastCollabDay`, so phase 4 must set it. |
| `influencerRun(_ id)`, `openDrops`, `comingDrops`, `dropOrders` | Reads of the runs and the orders. |
| `startDrop(_ person) -> PackRun?` | Phase 9 can call it for an event drop. |
| `dropsEndDay() -> [String]` | Phase 9 adds the trust change of a sell-out and of a flop here. |
| `influencerRunClosed(_:influencerID:)` | The engine calls it on each close. It sets `nextRunDay`. |
| `influencerHype(_ id)` | The engine multiplies the NPC sales by it (`packHype`). Phase 5 and phase 8 can add to it. |
| `buyDrop(runID:)`, `dropBlock(_:)`, `dropBoughtToday(_:)` | The purchase. |
| `postPackVideo(orderID:reply:)`, `packReachMult(_:)`, `packReachReady(_:)`, `isBadPack(_:)`, `dropTierIndex(_:)` | The opening video. |
| `InfluencerState.complaintDay` | Phase 8: the day of the last complaint on video. Phase 8 makes the rumor from it. |
| `postShort(seriesID: nil, ..., viralFactor:, gainReach:)` | A video outside a series. Phase 4 can use it for a collab video. |
| `PackOrder.filmed`, `PackRun.boughtDay`, `PackRun.boughtToday` | New optional saved fields. |

### Ambiguities and the choice made

- **Storage limit.** The home limit of the game is soft: items above it cost a fee each night. The purchase shows a
  warning and does not stop.
- **Rumor.** The game has no rumor state before phase 8. `complain` records `complaintDay` and a line in the
  history of the influencer. It starts no rumor now. Phase 8 must read `complaintDay`.
- **Flop.** A run with less than 40% sold after 21 days closes, and the next try is 7 days later. The trust effects
  of a flop and of a sell-out are left to phase 9.
- **Next drop.** After a sell-out: the later of the cadence day and a restock delay of 7 to 21 days (drawn from the
  seed of the run). A limited edition waits two cadence periods. The plan does not say what "limited" changes.
- **Pool fallback.** If the pool of a theme cannot fill each tier at the price, the run tries the same kinds from
  all eras, then all kinds. If each pool fails, no run starts and the next try is 7 days later.
- **Pools at End Day.** `startDrop` builds the pool in the End Day step. The shop builds its pool when the player
  opens the shop. The time of this step is not measured.
- **Scandal.** A run of an influencer in a scandal is paused. A retired influencer closes the run.
- **Buyback.** 85% of market, the same as the mystery shop (`Balance.dropBuyback`).
- **Delivery.** Always 3 days. "Same day at their event" is deferred to phase 9, which makes the events.
- **Daily limit.** 5 units of each run for each day, saved on the run.
- **Reach rule.** One video each 3 days for each influencer gets the reach multiplier. A second video in that time
  is permitted with a reach multiplier of 1. One unit has one video.
- **Follower formula.** `gainReach: 1` takes the view multipliers out of the follower gain, then `gainFactor` gives
  `reachMult × 1.3`. The gain limit of `postShort` also scales with `gainFactor`.
- **Bad pack.** The value is the value on the draw day (`order.value`), not the value of today.
- **Perk 1** applies to the pack of the influencer that has the perk `viralChance` (data, no ID in code).
- **Perk 21.** "Recent" is the last 7 days from `acquiredDay`.
- **Perk 5.** A card that is not a candidate for a 10 (not Near Mint) shows 0%.
- **Cost line.** `CostLine` reads owned items. An order is not owned yet, so `PackOpenView` shows the cost and the
  result as text in the same style.
- **Theme art.** The game has no image for a theme. `ThemeArt` makes a gradient from the catalog ID.
- **Hype.** `sqrt(followers / catalog reach) × (0.5 + trust / 100) × (1 + 0.5 × momentum)`, held in 0.2 to 2.5.

### Check result

- Build: 0 warnings, `rc=0`. By the rule in force, nothing else was verified. No screen was opened on a simulator.
  No drop was started, bought, or opened in a running game.

### For a later guardrail (phase 3)

23. Each of the 24 themes starts a run. Record which themes use a fallback pool, and the time of `dropsEndDay` on
    a day with many starts.
24. One influencer has at most one open run. A sell-out closes the run and sets `nextRunDay` 7 to 21 days later,
    and not before the cadence day.
25. A purchase takes the price one time and makes one order. The sixth purchase of a run on one day is refused. A
    purchase on the next day is permitted.
26. A run that sells out between the screen and the confirm takes no money.
27. A relaunch between the purchase and the opening shows the same unit. A relaunch does not change the next draw.
28. An order arrives after 3 days. Keep moves each item into the Inventory one time. Sell back pays 85% one time.
    The order is gone after each of the two.
29. Video: check `views` and the follower gain against the formulas for each tier, with and without the 3-day rule,
    with perk 2, and with `complain`. One unit gives one video. `shortBlock` rules apply (no account, burnout).
30. `complain` gives -6 and sets `complaintDay`. `laugh it off` gives +2. A pack that is not bad ignores a reply.
31. A run in a scandal has no NPC sales and no purchase. A flop closes after 21 days.
32. `perkActive`: false at 39, true at 40; row 24 true at 20; true for 14 days after a collab (after phase 4).
33. Each of the 9 perk hooks changes its value only while the perk is active. Perk 13: the item is the same on
    each day of the week, and a purchase removes it. Perk 21: an honest sealed item never reads as fake.
34. An old save with no `filmed`, `boughtDay`, `boughtToday`, `complaintDay` decodes.
35. `PackDropsView`, `PackDetailView`, `PackOpenView` on a small screen, with Reduce Motion, and with VoiceOver.

### Deferred

- The rumor of a complaint: phase 8.
- Trust effects of a sell-out and a flop, event drops, and same-day delivery at an event: phase 9.
- The collab part of `perkActive` has an effect only after phase 4 records a collab.

## Phase 4: collabs, favors, and the network

### Built

- `Model/Collabs.swift`: the three unlock paths, the four formats, the fee and the split offer, the pitch (1 hour),
  the answer with one reason, the deal, the video day, the outcome formulas, the three risk events, the cooldowns,
  the exclusivity window and its break, the missed deal at End Day, and the calendar entries.
- `Model/FavorLedger.swift`: the five favor kinds, the value (1 to 3), the 90-day expiry, the part for the circle
  (`floor(value / 2)`, one step), the cost with each rival (-5), the weekly asks, and the spend for a collab.
- `Social/CollabViews.swift`: `CollabPitchSheet`, `CollabResultView`, `FavorLedgerView`.
- Entry points: `InfluencerDetailView` has the actions "Pitch a collab", "Make the <format>", "Call off the collab",
  and "Do a favor", and a Collabs box with each result. `NetworkView` opens the favor ledger. The Inbox shows the
  collab of today, an invitation, and each favor ask.
- `guestID` is on `SocialPost` (the record of a short and of a stream), on `StreamSession`, and on `StreamSnapshot`.
  `postShort` has a `guestID` parameter.
- Perk 17 (`cheapForever`): `collabFee` reads `InfluencerState.lockedFee`. `finishCollab` sets it. Perk 18
  (`collabGain`): `collabGain` multiplies by 1.2 before the cap. Perk 1 also applies to a collab video with that guest.

### Files changed

- New: `Model/Collabs.swift`, `Model/FavorLedger.swift`, `Social/CollabViews.swift`.
- Changed: `Model/CreatorEconomy.swift` (Optional fields, `CollabRisk`, `CollabResult`), `Model/Social.swift`,
  `Model/Shorts.swift`, `Model/LiveStream.swift`, `Model/Inbox.swift`, `Model/Influencers.swift`, `Model/Shows.swift`,
  `Model/Perks.swift`, `Social/InfluencerViews.swift`.

### How a collab works

1. The player opens the pitch sheet. The sheet shows each lock that the player can know: cooldown, open callout
   (heat 60 or more), a deal on the calendar, a scandal or a retirement, a closed path, a closed format, no cash for
   the fee, no free hour.
2. `sendPitch` takes 1 hour. `collabAnswer` gives nil (yes) or one `CollabRejection`.
3. A yes makes a `CollabDeal` for a day (today to 7 days ahead). The player pays the flat fee at once
   (`creatorPayouts`). The favor path spends favors.
4. On the day: `runCollab` makes the video (crossover short, store visit, pack promotion) through `postShort`. A
   co-stream ends in `finishStream`, through `finishCoStream`.
5. `finishCollab` adds the followers, the reputation, the direct sales (`sponsorship`), the revenue share
   (`creatorPayouts`), the relationship change, `lastCollabDay`, and the result on the deal.

### APIs for the later phases

- `sendPitch(_:) -> CollabAnswer`, `pitchLock(_:)`, `collabAnswer(_:)`, `collabQuote(_:)`, `collabFee(_:)`,
  `collabForecast(_:)`, `collabReputation(_:)`, `collabRisk(_:)`, `runCollab(_:)`, `cancelCollab(_:)`.
- `packPromoLock(_:)`: phase 7 owns the pack link. The format `packPromo` is open when the player has a pack run on
  sale. `runCollab` makes its video. Phase 7 must add the sales effect of the promotion on the pack run.
- `influencerLeft(_ id:)`: phase 9 must call it when an influencer retires. It ends each waiting deal and pays the
  fee back (`refund`).
- `addInfluencerFavor(_:kind:value:)`: phase 8 calls it for a defense in a callout. `favorValue(for:)`,
  `hasCircleFavor(_:)`, `favorOptions(_:)`, `doInfluencerFavor(_:_:cardID:)`, `favorAsk(_:)`.
- `exclusiveDeals`, `exclusivityBreak(_:)`, `breakExclusivity(_:)`, `workedWithRival(of:)`.
- `collabsEndDay()` handles `CollabDeal.scandalDay`. Phase 9 can set a real scandal in place of this draw.
- `SocialPost.guestID`: phase 10 can read the guest of each video and stream.

### Ambiguities and the choice made

- **When the player pays the fee.** The plan names a refund of an unused fee and a break that "repays the fee". The
  choice: the player pays the flat fee when the influencer says yes. A deal that ends before its video pays the fee
  back (a break, a retirement, a cancel by the player). A missed video day does not pay it back. Thus the edge case
  "not enough cash on the video day" cannot occur: the cash check is in `pitchLock`.
- **The break of an exclusive deal.** A pitch to a rival of an exclusive partner is permitted, and the sheet shows a
  warning. A yes breaks the deal: -30 relationship, the window ends, the aura ends (phase 5), and a deal that waits
  pays its fee back. A deal whose video is done keeps its fee.
- **"+20% pay or reach".** The exclusivity gives 20% more reach: the video reach, the stream viewers, and
  `crossGain` before the cap. More reach gives more view pay and more direct sales.
- **Direct sales.** A co-stream uses the real sales of the stream. A video collab has direct sales of
  `views × Balance.collabSalePerView`, as `sponsorship` income. The revenue share comes out of the view pay and the
  direct sales. The view pay goes to `shorts.pendingPay`, as for each short.
- **Store visit.** It adds customers to the store for the day through the stream walk-in field of the store
  (`streamWalkIns`). The sales go through the regular store path.
- **Known locks and answers.** `cooldown` and `openCallout` are locks that the player sees before the pitch. The other
  seven reasons are answers that cost the hour. A closed path (Mega on the mutual path, Mega with no introduction,
  not enough favors) is a lock with its own sentence, not a tenth rejection.
- **`exclusive`.** A Macro or a Mega is under a brand contract in 12% of the 30-day windows, from the save seed.
- **`busy`.** 15% for each influencer on each day, from the save seed. A relaunch gives the same answer.
- **`rival`.** A done collab with a rival in the last 30 days. Rivalry counts in both directions of the catalog.
- **`trustLow`.** Authenticity under 0.25 on the payment path, or a low benefit with a good overlap and size.
- **Mega.** The mutual path is closed. The payment path needs a favor value of 1 or more with the Mega (a part from
  a favor for their circle counts). The favor path needs 5. A direct favor for a Mega is possible, with the 7-day gap.
- **Favors "from them or their circle".** A favor for A adds an entry for A, and an entry with `via` for each member
  of the circle of A. The value for a collab with B is the sum of the open entries of B. A part does not make a new part.
- **Fault of the player.** The three risk events are not the fault of the player. The -8 applies when the player has
  an open callout with a heat of 60 or more on the video day.
- **`tierMult`.** The fee grows when the influencer reaches a higher tier than the start tier (1, 2, 4, 8).
- **Lent card.** The card gets the status `.arriving(daysLeft: 7, from: name)`. This status exists, blocks each sell
  path, and brings the card back at End Day. No new status was necessary. The card always comes back with no damage.
- **Favor asks and invitations.** They are functions of the save seed and the week. They need no saved state. An
  asked favor has 1 more value.
- **`sellTheirPack`.** It takes 1 hour and needs a store and an open drop. It moves no stock. Phase 7 can add stock.
- **`InfluencerFavorKind` and `FavorKind`.** The two systems stay apart. They share `setGiveawayStatus` and the sale
  record (`addReceipt`) only.

### Check result

- Build: 0 warnings, `rc=0`. By the rule in force, nothing else was verified. No screen was opened on a simulator.
  No pitch, collab, or favor was run in a game.

### For a later guardrail (phase 4)

36. Each of the three paths makes a deal for each tier where the plan permits it. A Mega refuses the mutual path, and
    the payment path with a favor value of 0. Follower count alone never opens a Mega.
37. The fee leaves the cash one time, at the yes. A cancel, a break of a waiting deal, and `influencerLeft` pay it
    back one time. A missed deal and a done deal never pay it back.
38. `crossGain` equals the plan examples: 372 for the Mid example, and the cap of 4,800 for the Mega example.
39. Each refusal gives one `CollabRejection`. A refusal takes the hour and no money, and spends no favor.
40. The risk event of a deal is the same after a relaunch. The scandal takes `tierWeight` reputation one time.
41. A deal on a day that passed is missed one time: -15 relationship. A co-stream with no stream on its day is missed.
42. A co-stream: the guest is on the session, on the snapshot, and on the post. A resumed stream keeps the guest.
    The revenue share uses the stream sales one time.
43. The revenue share equals `(view pay + direct sales) × share`. The ledger has `sponsorship` for the direct sales
    and `creatorPayouts` for the fee and the share.
44. Cooldown: 21 days for the same influencer, 14 days between two Megas.
45. A favor adds one entry, plus one entry of `floor(value / 2)` for each circle member, and -5 for each rival. A
    part entry adds no more parts. An entry expires after 90 days. The favor path spends whole entries.
46. A lent card cannot be sold, listed, shelved, traded, graded, or lent again, and it comes back after 7 days. A
    found card leaves the stock one time and pays market one time.
47. Perk 17: the fee does not rise after an early collab. Perk 18: 1.2 before the cap.
48. An old save with no `guestID`, `result`, `scandalDay`, `invited`, `via`, `lockedFee` decodes.
49. `CollabPitchSheet`, `CollabResultView`, `FavorLedgerView` on a small screen and with VoiceOver.
50. `inboxItems()` time with the 24 influencers (`collabInvite` and `favorAsks` run on each call).

### Deferred

- The sales effect of a pack promotion on a player pack run: phase 7 (no player pack exists before phase 6).
- The aura of a collab, the end of the aura at a break, and the flip at a scandal: phase 5.
- Damage to a lent card: not built. The plan permits a block with a status, and the status is the safer choice.

## Phase 5: reputation aura

### Built

- `Model/Auras.swift`: the start, the refresh, the end, the flip, the strength, the stack, the clamp, the End Day
  cleanup, and the one reader `auraMultiplier(_ axis)`.
- `Social/AuraViews.swift`: `AuraStrip` on the Hub (one chip for each axis with a total, with its sign, and the days
  left) and `AuraSheet` (the total of each axis, the part of each source with its stack share, and each source with
  its strength and its days). The two views read `auraValue` and `auraParts`, which `auraMultiplier` also reads.
- A collab starts an aura in `finishCollab`: 14 days, or 30 days with exclusivity. An off-script collab adds
  `dramaRisk +0.08`. A break of an exclusive deal ends the aura. The scandal after a collab flips the aura.

### Files changed

- New: `Model/Auras.swift`, `Social/AuraViews.swift`.
- Changed: `Model/CreatorEconomy.swift` (`ActiveAura.flipped`, Optional), `Model/Collabs.swift` (three calls),
  `Model/Influencers.swift` (`aurasEndDay`), `Model/Callouts.swift`, `Model/StoreBusiness.swift`,
  `Model/CardStore.swift`, `Model/GameStore.swift`, `Model/Shows.swift`, `Hub/HubView.swift`.

### Where each axis applies

| Axis | Hook |
|---|---|
| storeTrust | `businessTrafficFactor` (the loyalty factor), and the conversion chance of each customer in `rollStoreSales` (pack display and shelf) |
| collector | The top price of a collector or a vintage collector and of each buyer of a slab in `ShowSession.makeBuyer` (shows and the store counter); the price limit of a collector in `rollStoreSales`; the sale chance of a slab listing in `rollSale` |
| family | The weight of the kid with a parent in `ShowSession.makeBuyer`; the share of kids and parents in `customerMix` |
| hypeSales | The pack display chance in `rollStoreSales` and `makePackBuyer`; the price limit for modern sealed in `rollStoreSales` and `makeBuyer`; the sale chance of a sealed listing in `rollSale` |
| premium | For a price of $200 or more: the sale chance of a listing in `rollSale`, the price limit in `rollStoreSales`, and the top price in `makeBuyer` |
| dramaRisk | The discovery chance of a hidden act in `Model/Callouts.swift` |

### APIs for the later phases

- `auraMultiplier(_ axis) -> Double`: `1 + value`. Use only this function in a game rule.
- `startAura(of:source:days:extra:)`: phase 7 calls it with `.promo` for a pack promotion. A public friendship uses
  `.friendship`. The same influencer always refreshes.
- `flipAura(of:)`: phase 9 must call it when a scandal of an influencer starts. A second call has no effect.
  `startAura` flips at once when `InfluencerState.phase == .scandal`.
- `endAura(of:)`: for a retirement (phase 9) or a break.
- `activeAuras`, `auraDaysLeft(_:)`, `auraStrength(_:)`, `auraWaits(_:)`, `auraValue(_ aura, _ axis)`,
  `auraParts(_ axis)`, `auraValue(_ axis)`, `auraTotals`: for a view or a later check.
- `aurasEndDay()` runs from `influencersEndDay()`.

### Ambiguities and the choice made

- **Strength is of today.** `tierScale` and `relFactor` use the tier and the relationship of today, not of the start
  day. `relFactor = 1 + relationship / 200`, the same factor as for a collab. Thus a relationship that drops makes the
  aura weaker.
- **Days left.** `daysLeft = endDay - today`. The start day has full strength. The aura has no effect on its end day.
- **Stack with opposite signs.** The sources of one axis are in one list, in the sequence of their absolute value.
  The shares 100%, 50%, 25% apply to that list. The signed sum is the net value. The clamp comes last.
- **Flip.** A good effect becomes a bad effect at 50% of its magnitude. A bad effect stays as it is. For `dramaRisk`
  a negative value is the good effect, and it becomes positive. The time decay continues from the same start day.
- **`auraNeeds`.** The check is at the read. An aura that waits shows in the sheet with a strength of 0 and a
  sentence. It starts to apply when the relationship reaches the floor.
- **"Modern sealed".** A listing does not know its set in `rollSale`. There, `hypeSales` applies to each sealed
  listing. In the store and at a show, it applies to sealed items of `Balance.modernSets` and to the pack display.
- **"Ask acceptance".** A buyer accepts an ask when it is at or below their top price. The collector and premium
  axes multiply that top price (shows, counter, store). For a listing they multiply the sale chance.
- **Family at shows.** The factor changes the weight of the kid type at the draw of a buyer. `appeal(_:)` (a display
  estimate) does not use it.
- **A legacy store** (no customer types) gets no family effect in `rollStoreSales`: it has no kid share to change.

### Check result

- Build: 0 warnings, `rc=0`. By the rule in force, nothing else was verified. No screen was opened on a simulator.
  No aura was started in a running game.

### For a later guardrail (phase 5)

51. No axis total passes ±25%, with 1 to 5 sources and with mixed signs.
52. The stack: 100%, 50%, 25%, 0. The total in `AuraSheet` equals `auraValue(axis)`, and `auraMultiplier` equals
    `1 + auraValue(axis)`.
53. The strength on each day from the start to the expiry, for each tier, for 14 and for 30 days. The value is 0 on
    the end day, and `aurasEndDay` removes the aura.
54. A second collab with the same influencer leaves one aura. An off-script collab has `dramaRisk` 0.08 higher.
55. The flip: each good effect becomes bad at 50%, each bad effect stays, the end day stays, and a second flip
    changes nothing. An aura that starts in a scandal starts flipped.
56. `auraNeeds`: the value is 0 below the floor and applies at the floor.
57. Each of the six hooks changes its rule only when the axis has a value, and gives the old result with no aura.
    Record the store revenue and the show offers with a +25% and a -25% axis.
58. An old save with no `flipped` decodes.
59. `AuraStrip` and `AuraSheet` on a small screen, with 6 chips, and with VoiceOver.
60. The time of `rollStoreSales` and of the Hub body with 5 auras (`customerMix` reads the aura for each customer).

### Deferred

- The aura of a pack promotion (`.promo`): phase 7 calls `startAura`.
- The flip for a scandal of the ambient loop, and the end at a retirement: phase 9 calls `flipAura` and `endAura`.
- No `.friendship` aura starts yet. The plan names the source and gives no rule for its start.

## Phase 6: player packs, the online channel, the Trust Score

### Built

- `ItemStatus.inMysteryPool`. An item in a published pack stays in `data.raw`, `data.slabs` or `data.sealed` with this
  status. A sale removes the item. A return, a close, or a pulled chase sets the status back to nil.
- The pack builder: item picker, Auto-fill, run size 10 to 500 with the trust limits, tier editor, price, packaging,
  the look of the pack, the disclosure level, and false claims (tier counts and chase value).
- A player `PackRun` on the Odds Engine (`PackSeller.player`). The engine gives each slot from the saved seed and the
  sold count. The pack holds the items of each slot.
- The online channel: `20 + rating × 10` shoppers, 13.25% fee, a 7-day hold, a daily cap of 15% of the run, and
  10 units at most below a trust of 30.
- Reviews, returns, repeat buyers, the Trust Score with its five parts, the whole-run refund with a 28-day ban, the
  damage to `authenticity`, the close of a run, and `packsEndDay()` in End Day, directly before `calloutsEndDay()`.
- Lies: `HiddenActKind.falseOdds`, `.falseChase`, `.pulledChase`. The daily chance is `0.02 + 0.004 × units sold`,
  0.5 at most.
- Perk 3 (`.spotFakes`): `packSpotFakes` marks a fake as known before it goes into a pack. Perk 15
  (`.wealthyBuyers`): `packConvert` × 1.5 for a pack of $100 or more.
- Views: `PackStudioView`, `PackBuilderView`, `PackItemPicker`, `PackStyleView`, `PackPublishSheet`, `PackRunView`,
  `TrustView`. The entry point is the "Pack Studio" row on the first Inventory screen.

### Files changed

- New: `Model/PlayerPacks.swift`, `Model/PackTrust.swift`, `Model/PackChannels.swift` (stubs for phase 7),
  `Inventory/PackStudioViews.swift`.
- Changed: `Model/CreatorEconomy.swift` (the full `PlayerPack` and its types), `Model/PackRun.swift` (`realEV`,
  `claimedEV`, the player cases of `packRunClosed` and `packHype`), `Model/Callouts.swift`, `Model/SellerLevels.swift`
  (`packBanUntil`), `Model/Inventory.swift`, `Model/Placement.swift`, `Model/Storage.swift`, `Model/Losses.swift`,
  `Model/GameStore.swift`, `Model/Plug.swift`, `Model/Sponsors.swift`, `Model/GiveawayPile.swift`,
  `Model/SetPoll.swift`, `Model/LiveAuction.swift`, `Model/Shows.swift`, `Inventory/InventoryView.swift`,
  `Inventory/DetailViews.swift`, `App/AppNav.swift`.

### APIs for the later phases

- `sellPackUnit(_:channel:cash:gift:) -> PackSale?`: the one function that sells or gives a unit.
- `packTrust`, `packTrustParts`, `packRating`, `packRunLimit`. Phase 8 adds the `.verifiedOdds` seal in
  `Model/PackTrust.swift`.
- `packBalance(_:)` and `packBalanceFault`: the item count rule.
- `PlayerPack.oneStars`, `reviewCount`, `refunded`, `lies`, and `PackStats.ratio`: the data for the callouts
  `badPacks`, `misleadingOdds` and `priceGouging` of phase 8.
- `packChannelLock`, `packShoppers`, `packConvert`, `packDailyRoom`, `packChannelDemand`.

### Ambiguities and the choice made

- **Drafts do not escrow.** A draft holds item IDs only. The publish checks each item and puts all items in escrow.
- **Base units from bulk.** Bulk cards have no IDs. Auto-fill puts the cheapest extra selected items on the base units.
- **The balance has a fourth part:** `itemsAdded == inPool + itemsSold + itemsReturned + itemsLost`. A theft or a
  loss of a pool item fails its unit (`poolItemsLost`, called from `lose` in `Model/Losses.swift`).
  `reconcilePackPools` does the same at each End Day for an item that left the inventory by a path with no hook.
- **Returns** roll at the sale, from the run seed and the draw index. The items of a unit that comes back stay in
  escrow for 2 to 4 days. Then the items are free and the buyer gets the money back. The channel keeps the fee.
- **The whole-run refund** (anti-exploit item 3, adjusted): all paid sales get the money back, the channels keep the
  fees, the sold items do not come back, the run closes, and the ban is 28 days. The rule also reads all pack reviews
  of the last 28 days, so many small runs or an early close do not get past it.
- **"rating"** is `(sum of stars + 15) / (reviews + 5)`. A new seller has 3.0, so 50 shoppers.
- **A lie on the listing** is counted only with a disclosure that shows something. A false chase is a claim more
  than 1.1 × the real best unit. A buyer of a run with an inflated listing gives one star less.
- **A buyer who draws the slot of a pulled chase** exposes that lie at once.
- **Trial pool** (anti-exploit item 2): a listing with no odds reaches 30 shoppers a day at most.
- **A change of the items or of the run size runs Auto-fill again.** Manual moves are lost then.
- **`evUnsold` of a player run** uses the tier band midpoints, not the real unit values.
- **All End Day channels pay through a held payment** for the sale day. A channel with 0 hold days pays in the same
  End Day step.
- **Repeat buyers** come back the next End Day, inside the daily cap. Unused ones expire.
- `packChannelsOpen` holds only `.online` in this phase.

### Check result

- Build: 0 warnings, `rc=0`. By the rule in force, nothing else was verified. No pack was published in a running
  game. No screen was opened on a simulator.

### For a later guardrail (phase 6)

61. Rule 6: for each pack after each action, `packBalance(pack).ok` is true. Actions: publish, sale, return, close,
    pulled chase, whole-run refund, theft, water damage, sell-out.
62. No path sells, lists, grades, trades, gives, auctions, or ships an item with `.inMysteryPool`. Search each
    function that removes from `data.raw`, `data.slabs` or `data.sealed` by ID.
63. A relaunch between two sales gives the same slot, the same stars, and the same return roll.
64. A junk run (items worth 10% of the price) loses money on the online channel: sales, then the whole-run refund.
    Also with runs of 10 units that the player closes at 9 reviews.
65. The money: `gross − refunds − fees` of a pack equals the sum of its ledger rows plus `heldTotal`.
66. A held payment pays on `saleDay + 7`. A refund before that day comes out of the held payment, not the account.
67. The formulas of plan section 9 against `packAppeal`, `packConvert`, `packStars`, `packReturnChance`,
    `packRepeatChance`, and `packTrustParts`.
68. The daily cap, the 10-unit limit below trust 30, and the run limits 20 / 50 / 150 / 500.
69. The lie chance per day, and that a found lie opens a callout in the same End Day.
70. The 28-day ban stops the online sales of all runs, and the publish.
71. The undo path of `publishPack` (escrow count not equal) cannot free an item of another pack.
72. `PackBuilderView` with 500 units and 2,000 candidates: the time of `refillPack` and of the body.
73. An old save with no `packSeller`, `packBanUntil`, `realEV`, `claimedEV` decodes.
74. Perk 3 keeps a fake out of a pack. Perk 15 changes the sales only at $100 or more.

### Deferred

- Social, booth, and store channels, and the marketing: phase 7 (`Model/PackChannels.swift`).
- Bulk cards as base units: bulk has no item IDs.

## Phase 7: social, booth and store channels, marketing, show repacks on the engine, perks 4, 9, 20

### Built

- `Balance.packChannelsOpen` has all four channels. The publish sheet shows each channel with its lock.
- Social campaign: needs an account and 1,000 followers. The shoppers are `followers × 0.02` each day, for 5 days from
  the publish. A 1-star or 2-star social sale costs followers at End Day (`Balance.packSocialBadLoss`).
- Convention booth: a booked `CardShow` of `ShowSize.regional`. `ShowSession.nextVisitor` calls
  `boothPackVisit(at:)` before each visitor. The sale is cash with no fee. At most 40 units of a pack at one show.
  The buyer opens the pack at the table. A 1-star buyer gets the money back. Two 1-star opens stop the sales of that
  pack, and the venue bans all packs for the rest of that show and for the next large show.
- Own storefront: needs a store with the loose-pack display. The shoppers are a share of `expectedCustomers`, and
  the loyalty lifts that share. Fee 3%, business account. Each store sale moves the loyalty by its stars. At most 3
  store sales each day become local reviews (`counterReview`).
- Own post: `postPack` spends 1 hour, makes a `.forSale` post, and sets the hype × 1.3 for 3 days.
- Paid promotion: `collabQuote` gives 0.6 × the collab fee for `.packPromo`. `collabAnswer` returns the new
  `CollabRejection.badPack` when the influencer has trust 70 or more and the newest open run has a ratio below 0.5.
  `finishCollab` calls `startPackPromo`: a `.promo` aura and a `PackPromo` with reach
  `followers × 0.01 × overlap`, as extra online shoppers over 7 days.
- Free pack for a video: `giftPackForVideo` takes a real unit through `sellPackUnit(gift: true)`. A unit at 80% of
  the price or more gives a good video (half of the promotion reach, hype × 1.1, relationship +4). A unit below 45%
  gives a bad video: the hype falls with the reach, and the player loses followers, authenticity and relationship.
  Perk 23 multiplies these losses by 0.7.
- Show repacks: `openRepack` takes a unit from a `PackRun` with `PackSeller.vendor`. The show floor and the sponsor
  packs use it. `VendorFloor.open` stays as the fallback.
- Perk 4 in `expectedCustomers`, perk 9 in `makeBuyer` (shows only), perk 20 in `packMarketingEndDay` (each 7 days).
- `PackMarketingBox` in the run view: post, gift, active promotions, campaign days, booth state.

### Files changed

- New: `Inventory/PackMarketingViews.swift`.
- `Model/PackChannels.swift` (the phase 6 stubs became real code), `Model/PlayerPacks.swift`,
  `Model/CreatorEconomy.swift`, `Model/Collabs.swift`, `Model/Vendors.swift`, `Model/Shows.swift`,
  `Model/Sponsors.swift`, `Model/CardStore.swift`, `Model/Perks.swift`, `Inventory/PackStudioViews.swift`,
  `app/PokeVendor.xcodeproj/project.pbxproj`.

### APIs for the later phases

- Phase 8 callouts: `packStats(_:).ratio` and `data.creator.reviews` for `badPacks`; `pack.lies` and
  `packSeller.discoveredLies` for `misleadingOdds`; `pack.price` against `packStats(_:).ev` for `priceGouging`.
- `packSeller.boothBanned`, `boothBanShow`, `boothBanNext`: the venue ban.
- `packPromos(_:)`, `packPromoReach(_:)`, `packPromoTarget`, `packPromoRefused(_:)`, `startPackPromo(influencerID:)`.
- `packGiftCandidates(_:)`, `giftPackForVideo(_:to:) -> PackGiftResult?`, `packPostLock(_:)`, `postPack(_:)`.
- `boothPacks(at:)`, `boothPackVisit(at:)`, `refundPackSale(_:index:)`.
- `repackRun(_:)`, `openRepack(_:)`, `MysteryPack.lineKey`, `MysteryPack.pool`.
- The Inez seal (`.verifiedOdds`) has no code in this phase.

### Ambiguities and the choice made

- The plan asks for a pack fixture in the store. The store has the loose-pack display (`StoreFixture.packDisplay`).
  The store channel uses that fixture. No new fixture case.
- "Show turnout" as the booth reach: each visitor interval has one sale roll for each pack,
  `packConvert × 8 passers × channel demand`, at most 0.9. This roll uses the system random source, because a show
  session is live. The slot that the buyer gets still comes from the run seed.
- The booth ban is for all packs of the player, not for one pack. It ends when a large show after the next starts.
- A paid promotion and a gift video go to one run. The promotion goes to the newest open run.
- "A bad draw gives a bad video, weighted by their Reach": the hype falls by 0.1 for each 10,000 viewers (floor 0.5)
  for 5 days, and the player loses 2% of the viewers as followers.
- One influencer gets one gift for one run.
- Repacks: one run for each repack tier, not for each vendor, with 500 units and sell rate 0. The ladder is "steady"
  if the pool can fill it, else "standard". The run shows tiers only. A shady sponsor takes two units and keeps the
  better unit, as before.
- Perk 20: "+0.01 each week" is 1 point on the loyalty scale of 0 to 100.
- The platform ban of 28 days stops the online listing only. The social, booth and store channels have their own
  rules (followers, venue ban, fixture).

### Check result

Build: 0 warnings, `rc=0`. By the rule in force, nothing else was verified.

### For a later guardrail (phase 7)

75. A junk run loses money on the social channel, the store channel and the booth. The booth case: two sales, two
    refunds, the items are gone, the ban is set.
76. The booth ban covers the rest of the show and all of the next large show, then ends.
77. A booth refund for a cash sale books one `.refund` ledger row and does not touch a held payment of another channel.
78. A pack sells at most 40 units at one show. `boothSold` and `boothAngry` reset at a new show.
79. The item balance holds after gifts: a gifted unit counts in `itemsSold` and has the state `.gifted`.
80. A gift gives no money, no review, and no `soldBy` count. `packMarketingEndDay` ignores it (`paid == 0`).
81. The social campaign stops after 5 days and when the followers fall below 1,000.
82. A relaunch at a show does not give a second repack unit for one payment: `openRepack` and
    `buyMysteryAtShow` run in one call, then the save.
83. Each repack tier opens a run. If the pool gap check fails for both ladders, the old open is used on each
    purchase. Check which path each of the three tiers takes.
84. The repack hit has the right kind: raw for modern and vintage, a slab for the slab box.
85. `collabQuote` for `.packPromo` with a split, and the refusal `badPack` at trust 70 with a ratio below 0.5.
86. A `.packPromo` collab starts a `.promo` aura and not a collab aura. A promotion ends on `endDay`.
87. Perk 4 lifts `expectedCustomers` by 8%. Perk 9 applies only at a show. Perk 20 adds 1 loyalty point each 7 days.
88. Perk 23 lowers the follower loss, the authenticity loss and the hype loss of a bad video by 30%.
89. The booth line replaces `ShowSession.note`. Check that it does not hide a more important note.

### Deferred

- A pack stack as a drawn object on the table: the booth shows its sales as the table note and in the log.
- A separate screen to choose the run of a paid promotion: the newest open run gets it.
- The callouts `badPacks`, `misleadingOdds`, `priceGouging` and the Inez seal: phase 8.

## Phase 8: influencer callouts, rumors, tier rules, sponsor pause, perks 10, 11, 12, 24

### Built

- The callout system of `Model/Callouts.swift` has an influencer accuser: `CalloutAccuser.influencer(id)`, six new
  `CalloutType` cases (`badPacks` 50, `misleadingOdds` 60, `priceGouging` 40, `snub` 35, `sidedWithRival` 35,
  `randomBeef` 30), the reply `apologize`, and the `Callout` fields `allies`, `attackers`, `legit`, `accuserFollowers`.
  The tier of the accuser comes from `accuserFollowers`, which is saved at the start and does not change.
- The tier table is one data table: `Balance.calloutTierRule(_:)` (heat factor, decay multiplier, rolls, chance
  multiplier, largest number of attackers, relationship limit of the attack pool, sponsor limits).
- The six causes start a rumor, not a callout. A rumor shows for 2 days (4 with perk 12) with a way to fix the cause:
  refund the unhappy buyers, close the run, or talk in private (1 hour and a gift). A due rumor whose cause is gone
  drops. The complaint of the phase 3 `complain` choice starts a rumor.
- Start heat, decay for each callout, pile-on rolls and defense rolls in the first 3 nights, `punch`, `vuln`, follower
  loss at the end, pack penalty and store penalty: the formulas of section 8.
- The replies on an influencer callout: Apologize, Ignore, Clap back, Make it right (refund of the affected buyers,
  with a part refund when the cash is short). The sheet shows the effect and the cost of each reply before the tap.
- The limit of 3 open callouts merges as before. A merged callout keeps the larger `accuserFollowers` and the larger
  `legit`, and the second influencer becomes an attacker.
- A retired accuser: the rumors drop, and an open callout loses 50% of its heat or more each night.
- Sponsors: `sponsorBlockHeat` replaces `Balance.calloutSponsorBlockHeat` at each test in `Sponsors.swift` and
  `Social.swift`. `sponsorCalloutEndDay()` pauses or ends the active deal by the tier of the hottest influencer
  callout. A paused deal gives no pay and no gifts, its deadline and its arrival days move one day each night, and it
  starts again below heat 35.
- `Rival.Kind.creator` is gone, with its names, its seeding and its tier-rise reaction. The flipper rivals stay.
  `GameData.currentSchema` is 3, so an older save is deleted with the notice.
- Perk 10 (`kidDefense`): the owner defends each `kids` callout one time on the first night for -20, and a defense roll
  of the owner on a `kids` callout gives -20.
- Perk 11 (`buryRumor`): a button on the rumor banner. The fee is 0.5 × the base collab price. One use each 30 days.
  The hidden act is hidden again and can come out again.
- Perk 12 (`rumorWarning`): `rumorWarningDays` is 4.
- Perk 24 (`verifiedOdds`): the action "Ask for the Verified Odds seal" on the detail screen of the owner.
  `requestOddsSeal()` sells 3 real units of an open run through `sellPackUnit`, then tests the listing. A pass gives
  trust +10 (to 100) and the seal for 60 days. A lie that comes out removes the seal. Pack Studio and the Trust
  screen show the seal.

### Files changed

- New: `Model/InfluencerCallouts.swift`.
- Changed: `Model/Callouts.swift`, `Model/Sponsors.swift`, `Model/Social.swift`, `Model/Rivals.swift`,
  `Model/LiveStream.swift`, `Model/RipShip.swift`, `Model/GameStore.swift`, `Model/CardStore.swift`,
  `Model/PlayerPacks.swift`, `Model/Collabs.swift`, `Model/PackTrust.swift`, `Model/CreatorEconomy.swift`,
  `Model/Influencers.swift`, `Model/Perks.swift`, `Social/CalloutViews.swift`, `Social/InfluencerViews.swift`,
  `Social/SocialViews.swift`, `Social/SponsorViews.swift`, `Inventory/PackStudioViews.swift`, `Hub/FlipperViews.swift`,
  `Hub/HubView+Debug.swift`, `PokeVendor.xcodeproj/project.pbxproj`.

### APIs for the later phases

- Phase 9, a scandal or an NPC callout that names the player:
  `startInfluencerCallout(_ id:type:legit:text:sourceID:actID:actKind:force:) -> String?` opens the callout at once.
  `startRumor(_ id:type:legit:text:sourceID:actID:actKind:) -> String?` gives the warning first. The two functions
  return the report line, and they do not call `save()`.
- Phase 9, a callout between two influencers:
  `startInfluencerFeud(accuser:target:type:legit:text:) -> UUID?`. The target is `CalloutTarget.influencer(id)`. The
  callout decays with the tier rule and has no cost for the player. The pile-on and defense rolls do not run for it.
  A player defense must change `heat` and `allies` of that callout. A favor of the kind "defend them" must go through
  `addInfluencerFavor`. Phase 8 has no call site for it.
- Phase 10, sentiment: `influencerCallouts` (open, about the player, hottest first), `calloutTier(_:)`,
  `calloutLegit(_:)`, `packCalloutPenalty`, `storeCalloutPenalty`, `calloutRumors`.
- `hasOddsSeal`, `removeOddsSeal()`, `oddsSealOwner`.

### Ambiguities and the choice made

- The plan names an old rule `demand × (1 - heat/200)`. The code does not have it. The new penalties are factors at
  `packConvert`, `rollStoreSales` and the two `rollSale` paths. The largest open callout counts, not the sum.
- `truth` of an influencer callout is `legit >= 0.5`. The proof exists from the start when `legit >= 0.7`. The random
  "receipts come out" step does not run for an influencer callout.
- The worked examples have no reply. Thus "Ignore, heat +10 at Macro or Mega" applies one time, when the player
  selects Ignore on a true callout. A callout with no reply gets no +10.
- Deny is not possible against an influencer. A clap back on a false callout always gives ×0.6, and the callout then
  costs nothing at the end. Make it right on a false callout pays goodwill for ×0.9, one time.
- A part refund: heat ×0.7, relationship +2, follower loss ×0.75. The player can complete it later for the rest.
- A person or a flipper rival can also get an apology: true ×0.6 with a 0.2% follower loss, false ×0.9 and -0.05
  authenticity. The other old rules are the same.
- The complaint rumor uses the type `randomBeef` with legit 0.3.
- Misleading odds: when an influencer sees the player, the rumor replaces the old buyer callout for that lie. If no
  influencer is free, the old buyer callout opens.
- The accuser of a pack cause: not retired, relationship below 40, met or with a tier floor at or below 100 × the
  followers of the player. The draw is seeded and weighted by `volatility × (1 - rel/100)`. One influencer does not
  repeat one cause in 30 days. Bad packs and scam price start one time for each run. Scam price needs 5 sales.
- Snub: a missed collab, a cancelled collab, or an invitation with no answer on the last day of the week. The chance
  is the volatility. Rival side: one rival for each collab, with the chance of their volatility.
- Random callout: `0.004 × volatility × (1 + 2 × dramaBait) × auraMultiplier(.dramaRisk)` each day.
- "Base collab price" for perk 11 is the middle of `priceRange` of the owner.
- Perk 11 keeps the cooldown of the influencer and of the run. A buried lie stays in `discoveredLies`, so the Trust
  Score still counts it. The owner does not bury a rumor of their own.
- Perk 24, "claimed odds equal real odds": the pack has no entry in `lies` and the disclosure is not `.none`. The
  test units are normal online sales, so they give reviews and can come back.
- The rolls of a tier are spread over the 3 nights (Micro: 1 on night 1. Mega: 3, 3, 2).
- `sponsorBlockHeat` gives the tier stop when a tiered callout is at or above it, else 60. A sponsor end removes the
  deal and writes a sponsor note. The player keeps the goods that arrived.
- The reply sheet shows how true the claim is for an influencer callout, because the plan asks for the cause and the
  cost of each reply. The sheet for a person or a rival still hides the truth.
- Rip & Ship used the count of rival creators (2). The constant `Balance.ripShipCompetitors = 2` keeps the value.

### Check result

Build: 0 warnings, `rc=0`. By the rule in force, nothing else was verified.

Worked examples of section 8, calculated by hand with the constants in the code. No program ran them. Inputs of the
plan: `badPacks`, legit 1.0, accuser trust 60, a player with 10,000 followers, no reply, no successful roll.

- Micro accuser (30k followers): `punch = 1 + log10(30,000 / 10,000) = 1.48`, `vuln = 2.2 - 0.3 × 4 = 1.0`. Start heat
  `50 × 0.6 × 1.1 × 1.0 = 33`. Decay `0.15 × 1.3 = 19.5%` each night. The heat is below 5 after 9 nights of decay: 10
  days with the start night. Follower loss `0.01 × 1.48² × 1.0 × 1.0 × 0.33 = 0.72%` = 72 followers. Pack penalty on
  the first day `0.33 × 0.20 × 1.48 = 10%`, store penalty 5%.
- Mega accuser (2.4M followers): `punch = 1 + log10(240) = 3.38`. Start heat `50 × 3.0 × 1.1 = 165`, clamp 100. Decay
  `0.15 × 0.45 = 6.75%` each night. Below 5 after 43 nights: 44 days. Follower loss `0.01 × 3.38² × 1.0 × 1.0 × 1.0 =
  11.42%` = 1,142 followers. Pack penalty `1.0 × 0.20 × 3.38 = 68%`, cap 60%. Store penalty 30%.

### For a later guardrail (phase 8)

90. Start heat of each cause and tier against the formula, with the clamp 10 to 100.
91. Decay: a Micro callout of heat 33 ends in 10 days. A Mega callout of heat 100 ends in 44 days.
92. The tier does not change when the accuser gains or loses followers during the callout.
93. Follower loss: Micro 72 and Mega 1,142 with the inputs of the plan. The cap is 30%. Make it right halves it. A
    beaten false callout costs 0.
94. Pack penalty and store penalty: caps 60% and 30%. A callout from a person or a flipper gives 0.
95. Pile-on: the roll count of each tier (1, 2, 4, 8), the attacker limit (1, 2, 3, 5), and no influencer in both lists.
96. Defense needs relationship 40 and trust 50. The heat never goes below 0.
97. A rumor becomes a callout on the due night. A fixed rumor and a rumor with no cause do not.
98. One cause does not start two rumors for one run. One influencer does not repeat one cause in 30 days.
99. Refund on make it right: each sale is refunded one time, and the ledger has one `.refund` row for each.
100. A part refund followed by a full refund gives a total of heat ×0.4 and relationship +5.
101. The limit of 3 open callouts holds with influencer accusers. The merge keeps the larger `accuserFollowers`.
102. Sponsor limits of each tier: offer stop, pause, end. A pause and a Macro or Mega end need legit 0.7 or more.
103. A paused deal gives no pay and no gifts, does not fail its deadline, and starts again below heat 35.
104. No saved rival has the kind `creator`. A save with schema 2 is deleted with the notice.
105. Perk 10: -20 on a `kids` callout, one time for each callout. Perk 12: 4 days of warning.
106. Perk 11: the second use in 30 days is refused. The lie can come out again, and its `discoveredDay` is nil.
107. Perk 24: the 3 units leave the run one time, the money is booked as a sale, the item balance holds, the second
     request in 60 days is refused, and a lie that comes out removes the seal and the +10.
108. The End Day order: the rumors and causes run before the heat moves, and the sponsor step runs after it.
109. A feud callout (`target: .influencer`) gives no cost to the player and no sponsor effect.

### Deferred

- A rumor entry in the Inbox: the rumor banner shows in the Callouts box of the Social tab and on the Callouts page.
- A player defense in a callout between two influencers, and the ambient callouts: phase 9.
- Sentiment that moves with callouts: phase 10.
- The seal on the public pack listing of the player as seen by a buyer: the game has no such screen. Pack Studio and
  the Trust screen show it.

## Phase 9: the ambient influencer loop, openings, appearances, feud support, perk 16

### Built

- `Model/InfluencerAmbient.swift` holds the loop. `influencersEndDay()` calls `ambientEndDay`, then `dropsEndDay`, then
  `publishAmbient`. The order makes a scandal pause the run on the same night.
- Each random draw uses `SplitMix64` with a seed from `marketSeed`, the day, the influencer ID, and a salt. A pair of
  influencers uses both IDs. No draw depends on a value that is not saved.
- Daily: the heat decay (`0.15 × decayMult` of the tier), a post on the cadence of the archetype (hit 10%, miss 10%),
  the momentum, the follower formula, and the random event (`0.004 × volatility`, 25% scandal, else one more hit or miss).
- Sell-out: +1 trust and a news line on the night after the run closed. Flop: `dropsEndDay` calls `ambientFlop`
  (-3 trust, a news line, and the collab window).
- Scandal: phase `scandal`, trust -20, `flipAura`, the openings of the influencer end, and the run pauses. The orders
  that the player paid for still arrive, because the orders do not read the pause.
- Weekly (`day % 7 == 0`): trust recovery (10% of the gap), the career table, NPC collabs, rival callouts, circle
  favors, "Needs a card" for followed influencers, and the appearances of the week.
- A rival callout uses `startInfluencerFeud` with the cause `randomBeef`. The target loses followers and trust with
  the formula of the player. The feud lasts 14 days.
- Retirement calls `influencerLeft` and `endAura`. An influencer with a scheduled collab does not retire.
- Openings: `collabBenefit` adds 0.3 for a collab window. `packConvert` multiplies by `1 + 0.5 × overlap` for each
  "Audience without a home". "Needs a card" makes the two card favors an ask (+1 value), and the favor ends the opening.
- News: `publishAmbient` applies the caps (3 lines a day, 40 kept, 1 inbox item a day, 3 in 7 days) and the priority.
  The page "Creator news" (route `.worldNews`, from the influencer directory) shows the openings and the news.
- Inbox: the ambient notes show in Messages. The offer of the private buyer shows in Offers.
- Feud support: the callout card of a feud shows "Defend" and "Back" when one side has a relationship of 40 or more.
  "Defend" calls `addInfluencerFavor(kind: .defend)`. One choice for each feud.
- Appearances: `AppearanceBox` shows on the floor of a show, of the flea market, and of a shop night, and on the first
  screen of the card auction. It has "Say hello", "Talk", and the purchase of their pack with no delivery time.
  The calendar and the detail screen show the appearances of followed influencers.
- Perk 16 (`PerkID.privateBuyer`): one offer each 28 days at 1.1 times market for one free card of $200 or more.

### Files changed

- New: `Model/InfluencerAmbient.swift`, `Social/InfluencerAmbientViews.swift`.
- Changed: `Model/CreatorEconomy.swift` (optional fields), `Model/Influencers.swift`, `Model/InfluencerPacks.swift`,
  `Model/Collabs.swift`, `Model/PlayerPacks.swift`, `Model/FavorLedger.swift`, `Model/Inbox.swift`, `Model/Shows.swift`,
  `App/AppNav.swift`, `Social/InfluencerViews.swift`, `Social/CalloutViews.swift`, `Show/ShowFloorStage.swift`,
  `Show/LiveAuctionView.swift`, `PokeVendor.xcodeproj`.

### APIs for the later phases

- `ambientEndDay(_:)`, `ambientFlop(_:run:events:)`, `publishAmbient(_:)`, `AmbientEvent`.
- `openings`, `opening(_:_:)`, `openingText(_:)`, `worldNews`, `ambientNotes`.
- `appearances(day:)`, `influencersHere(spot:)`, `appearanceSpot(of:)`, `helloBlock(_:)`, `meetInfluencer(_:talk:)`.
- `feudSides(_:)`, `feudAskers(accuser:target:)`, `canTakeFeudSide(_:)`, `takeFeudSide(_:side:)`.
- `buyerOffer`, `acceptBuyerOffer()`, `declineBuyerOffer()`. `buyDrop(runID:atEvent:)`.

### Ambiguities and the choice made

| Subject | Choice |
|---|---|
| A miss in a phase that loses followers | The plan says "a miss gives a loss". The loss is the same as that of a normal post. A hit gives zero. |
| The day of a post | `(day + hash(id) % postEvery) % postEvery == 0`. Thus the influencers do not all post on one day. |
| The length of a scandal | 3 to 8 weeks from a seed of the run seed, the ID, and the first day of the scandal. |
| The card of "Needs a card" | The text names the largest segment of the niche, not one card print. The two card favors keep their own rules for the card. |
| "Needs a card" after a circle favor | Only when the player follows or met the receiver. |
| The collab window | Only for a rival that the player follows or met, and that is not in a scandal and not retired. |
| The follower loss of a callout target | Applied one time when the callout starts, with the start heat. |
| The side choice | "Defend" gives the favor (relationship +2 for each value) and takes 10 from the accuser in total. "Back" gives +6 and takes 10 from the target. A weak claim (`legit` below 0.7) costs authenticity for "Back". A true claim or a target with low trust costs authenticity for "Defend". |
| The time of "Say hello" and "Talk" | In a visit, the clock of the visit moves. At the card auction, the action is on the first screen and moves the clock of the day. |
| The venue words | "Large shows": a regional show. "Shows": each show. "Family shows": a local or small show. "Stores": a shop night that the player can enter. "Flea market" and "Auctions": the two events with those names. |
| The inbox item of an opening | The inbox cap applies to it. The opening still exists when the cap drops the item, and the news page shows it. |
| The private buyer | The offer stays 3 days. The card must have no status. A card in a pack pool has the status `inMysteryPool`, so the buyer never asks for it. |
| The End Day report | It shows only the ambient events that got an inbox item. |

### Check result

The build has 0 warnings. No sim and no test ran (verification is superseded for this build).

### For a later guardrail (phase 9)

110. The same seed and the same player actions give the same 28 days of the world: followers, phases, news, appearances.
111. A relaunch on a day does not change the result of the next End Day.
112. The momentum stays in -1 to +1. The followers never go below 100. The trust stays in 0 to 100.
113. The follower change of one post against the formula for each phase, tier, and result. The gain of one post is at most 10%.
114. The heat decay of each tier. A heat below 0.5 becomes 0.
115. At most 2 influencers are in a scandal and at most 2 are retired at one time.
116. A run of 365 days has at least one scandal and one comeback. The chance is high, not certain: measure it over many seeds.
117. A scandal flips the aura one time, pauses the run on the same night, takes 20 trust, and ends the openings of the influencer.
118. A paused run sells zero. An order that the player paid for arrives during the pause.
119. A retirement refunds the scheduled collab fee, ends the aura, and never happens with a scheduled collab.
120. Sell-out: +1 trust one time for each run. Flop: -3 trust one time, and the run is closed.
121. NPC collab gain: `min(other × 0.01 × overlap, 0.05 × own)` for each side.
122. Rival callout: the target loss against the formula, the trust change, and one feud for each pair in 14 days.
123. Caps: at most 3 news lines a day, 40 kept, 1 ambient inbox item a day, 3 in 7 days, 3 open openings.
124. An event above a cap still changes the numbers.
125. The collab window adds exactly 0.3 to `collabBenefit` and ends after 7 days.
126. "Audience without a home" multiplies `packConvert` by `1 + 0.5 × overlap` and ends after 14 days.
127. "Needs a card": the card favor has 1 more value, adds one `FavorEntry`, and ends the opening.
128. Appearances: at most 2 a day, none for a paused or retired influencer, and each one matches an event of the calendar.
129. "Say hello" and "Talk": the relationship values, one action for each influencer in 14 days, and the refusal at -20 or below.
130. A pack bought at an event is in the orders with the arrival day of today, and the daily purchase limit still applies.
131. The side choice: one choice for each feud, the relationship changes of both sides, and one `FavorEntry` for "Defend".
132. Perk 16: one offer in 28 days, the price is 1.1 times market, the card has no status, and the sale removes the card one time and books one sale.
133. A save from phase 8 loads with no loss: each new field is optional.

### Deferred

- An appearance at the own store of the player. The plan lists shows, stores, the flea market, and auctions as venues.
- A direct entry to an appearance on the Go screen. The floor of the visit and the first screen of the auction show it.

## Phase 10: audience sentiment, rivalries, chase board, limited drops, balance pass

### Built

- **Audience sentiment** (`Model/Sentiment.swift`). `CreatorEconomy.sentiment` has one value for each segment, -100 to +100.
  - Writers: a review of a player pack (by stars, for the segments of the unit), the start of a callout from an
    influencer (the niche of the accuser, times the heat factor of the tier and the legitimacy factor), the end of a
    callout about the player (won or not, times peak / 100), and a side in a feud (the niche of each side).
  - Decay: each End Day takes 4% of each value. A value below 0.5 becomes 0.
  - Reader: `sentimentDemand(_:)` is the only reader. It gives `1 + 0.2 × weighted sentiment / 100`.
    `packConvert` uses it with the audience of the player. `rollSale` uses it with the segments of the card, or with
    "sealed" or "slab" when the caller gives no segments.
  - Screen: `SentimentBox` on the Trust screen and on the Creator news screen.
- **Rivalries.** Phase 9 built the feud between two rivals, the side choice with its relationship cost, and the ask
  from each side with a relationship of 40 or more. Phase 10 adds the sentiment change of a side: +3 for the niche
  of the side of the player, -2 for the niche of the other side.
- **Chase board** (`Buy/ChaseBoardView.swift`, `GameStore.chaseBoard`). The route `.chaseBoard` opens from a row on
  `PackDropsView`. The board lists each run that shows its tiers: the top tier, its value band, the live units, and
  each pull with the unit number, the day, and "by you". Open runs come first. A closed run stays while the save keeps
  the run (90 days).
- **Limited drops never restock.** `influencerRunClosed` gives a limited run no restock delay and no retry. The next
  edition is a new run with a new number, 364 days after the start of the last edition. The detail screen of a
  limited run says so. The game has no preorder: a run sells only while it is open.
- **Balance pass, by reading.** One change: `updateInfluencer` keeps the followers of an influencer at or below 5 times
  the catalog reach (`Balance.influencerFollowerCeiling`). The weekly growth and the post gains had no upper limit.
  The fee tier, the reach of a pack promotion, and the heat of a callout all read this value.
  Read with no change: the collab fee (the largest result is below $1,300 with the catalog data), the collab follower
  gain (cap: 60% of the followers of the player, floor 500), the reach multiplier of a pack video (cap 3.0), the gain
  of one ambient post (cap 10%), the daily sell cap of a player run (15%), and the caps of the callout penalties.

### Files changed

- New: `Model/Sentiment.swift`, `Buy/ChaseBoardView.swift`.
- Changed: `Model/PlayerPacks.swift`, `Model/GameStore.swift`, `Model/Influencers.swift`, `Model/InfluencerCallouts.swift`,
  `Model/Callouts.swift`, `Model/InfluencerAmbient.swift`, `Model/InfluencerPacks.swift`, `Model/PackRun.swift`,
  `App/AppNav.swift`, `Buy/PackDropViews.swift`, `Inventory/PackStudioViews.swift`,
  `Social/InfluencerAmbientViews.swift`, and the generated project file.

### APIs

| Need | API |
|---|---|
| Read the sentiment in a game rule | `store.sentimentDemand(_ weights: [Segment: Double]) -> Double` |
| Change the sentiment | `store.addSentiment(_ weights:amount:)`. The caller saves. |
| The segments of a card | `store.audienceSegments(of: OwnedCard)` |
| The chase board | `store.chaseBoard -> [ChaseEntry]`, `store.packSellerName(_:)` |

### Ambiguities and the choice made

| Topic | Choice |
|---|---|
| "Multiplies demand" | The sales of the player packs and of the online listings. The show floor and the store customers do not use the sentiment. |
| The segments of a pack for the demand | The audience of the player (`playerAudience`). A scan of each pool item on each sale step costs too much. |
| The size of a change | The values are in `Balance.sentiment…`. The plan gives no numbers. The demand effect is at most ±20%. |
| "Limited runs never restock" | The run that closes is final. A new numbered edition starts 364 days after the start of the last edition. With no new edition, three influencers have one run in the full game. This is a deviation from a literal reading. |
| The chase board for a player run with false odds | The board shows the top tier of the listing. The pulls are the real pulls. |
| A run with no disclosure | It is not on the chase board. |
| Shop and vendor runs | They are on the board when they show their tiers. The seller names are "Mystery shop" and "A show vendor". |

### Check result

The build has 0 warnings. No sim and no test ran (verification is superseded for this build).

### For a later guardrail (phase 10)

134. Each sentiment value stays in -100 to +100. With no event, each value reaches 0 and the key leaves the save.
135. `sentimentDemand` is in 0.8 to 1.2, and it is 1 with no weights and with no values.
136. One pack review changes the sentiment by the value of its stars, shared over the segments of the unit. A gift has no review and no change.
137. The start of an influencer callout changes the sentiment one time. A rumor that the player fixes changes nothing.
138. The end of a callout about the player changes the sentiment one time. A feud between two influencers changes it only through the side choice.
139. Only `sentimentDemand` reads `data.creator.sentiment` in a game rule.
140. A limited run that closes (sell-out, flop, or retirement) never opens again. The next run of that influencer has a new serial and starts 364 days or more after the start of the last one.
141. A run that is not limited keeps the cadence rule and the restock delay.
142. The chase board shows each top-tier pull one time, with the correct day. Live units + pulls equals the count of the top tier for an honest open run.
143. The followers of an influencer never go above 5 times the catalog reach, on each write path.
144. A save from phase 9 loads with no loss: phase 10 adds no saved field.

### Deferred

- Seasonal pack events, the buyback offer, and the co-branded pack (Stretch rows of section 10).
- The pack secondary market (Cut row of section 10).
- The sentiment as a factor for the show floor and for the store customers.

## Phase 10 follow-up: booth pack stack, promotion target, rumor in the Inbox, seal on the listing

### Built

- **The booth pack stack.** `BoothPackStack` (in `Show/ShowTableStage.swift`) draws the mystery packs of the player on
  the table of a regional show. Each pack shows its art as a stack (one image for each 8 units left, 5 at most), its
  price, the units left at this show, and the units sold at this show. The data is `store.boothPacks(at:)`.
- **The promotion target.** `CollabPitch.packID` and `CollabDeal.packID` hold the pack that a paid promotion sells.
  The pitch screen shows the box "Pack to promote" for the format Pack promotion. Each open run with units left is
  one option. `packPromoTarget(_:)`, `packPromoRefused(_:packID:)`, and `startPackPromo(influencerID:packID:)` use the
  selection. With no selection, or when the selected run closed before the video day, the target is the newest open run.
- **The rumor in the Inbox.** Each callout rumor is one Inbox entry in the group "Favors and callouts". The entry
  names the influencer, the type, the days left, and the fix. The button opens the Callouts screen.
- **The Verified Odds seal on the listing.** `OddsSealRow` shows the seal, its owner, its last day, and the trust
  value. It is in the publish sheet and in the status box of an open run. It shows nothing with no seal.
- **Docs.** `tools/depgraph/features.json` no longer names `FundingMigration.swift`. `docs/proposals/business-funding.md`
  has a history note at the migration section.

### Files changed

`Show/ShowTableStage.swift`, `Model/Collabs.swift`, `Model/CreatorEconomy.swift`, `Model/PackChannels.swift`,
`Social/CollabViews.swift`, `Model/Inbox.swift`, `Inventory/PackStudioViews.swift`, `tools/depgraph/features.json`,
`docs/proposals/business-funding.md`. No file is new.

### APIs

| Need | Use |
|---|---|
| The runs that a promotion can sell | `store.packPromoChoices` (newest first) |
| The run that a promotion sells | `store.packPromoTarget(_ packID: UUID? = nil)` |
| The seal on a listing | `OddsSealRow()` |
| The packs on the show table | `BoothPackStack(session:)` |

### Ambiguities and the choice made

| Topic | Choice |
|---|---|
| The selected run closes before the video day | The promotion goes to the newest open run. The deal does not fail. With no open run, the old rule applies (`packPromoLock`). |
| The refusal for a bad pack | The influencer judges the selected pack at the pitch. A fallback run at the video day has no second judgment. |
| The seal on a closed run | The run screen shows the seal only while the run is on sale. |
| The stack for small shows | `boothPacks(at:)` gives packs only for a regional show. The stack follows that rule. |

### Check result

The build has 0 warnings. No sim and no test ran (verification is superseded for this build).

### For a later guardrail (follow-up)

145. A promotion sells units of the selected run only. With no selection, it sells units of the newest open run.
146. A save with a `CollabDeal` that has no `packID` loads, and its promotion uses the newest open run.
147. The pitch screen lists only open runs with units left that are published on or before today.
148. The Inbox has exactly one entry for each callout rumor. The entry leaves when the player fixes or buries the rumor, and when the rumor becomes a callout.
149. The seal row shows only when `hasOddsSeal` is true. It leaves on the day after `sealUntil` and when a lie comes out.
150. The stack count agrees with `boothPacks(at:).left` after each booth sale. The stack leaves when the booth stops.
151. No doc and no tool input names `FundingMigration.swift` as a file that exists.

### Deferred

- The feature dependency graph files. The docs part writes them again, after the feature list has the new features.

## Docs: the design record, the feature list, the dependency graph

### Built

- `docs/83-influencers-and-mystery-packs.md` is new. It is the design record of the feature as the code has it.
- `docs/00-overview.md` has a line for file 83.
- `docs/35-callouts.md` has the section "Influencer callouts". The text about the creator rivals is gone.
- `docs/34-flippers-and-retail-limits.md` says that the rival creators are gone. Plan section 13 does not list this
  file, but its text was false after phase 8.
- `docs/79-sponsors.md` has the section "Callouts from influencers".
- `docs/80-feature-list.md` has 35 new lines: one for the online boxes, one for the show packs, one for the sponsors,
  four for the callouts, 15 in the new area "Influencers and collabs", and 13 in the new area "Influencer packs and
  your own packs".
- `docs/81-mystery-shop.md` has a link to file 83.
- `tools/depgraph/features.json` has the 35 new features with their files, and the area codes `INFL` and `PACK`.
- `tools/depgraph/build.py` ran with no new dependency and wrote `docs/82-feature-dependency-graph.{json,md,html}`
  again: 467 features and 344 files.

### Ambiguities and the choice made

| Topic | Choice |
|---|---|
| New lines in an area that exists | They are at the end of the area, so no feature ID changed. |
| `docs/19-prototype-values.md` | Not changed. Plan section 13 does not list it. The constants are in the `extension Balance` of each new file. |

### Check result

`python3 -I tools/depgraph/build.py` stopped with no error. The docs commit changes no code, so the build is the
build of the follow-up commit (0 warnings).

### For a later guardrail (docs)

152. `tools/depgraph/build.py` runs with no error on a clean tree, and it changes no file.
153. Each number in `docs/83-influencers-and-mystery-packs.md` agrees with its `Balance` constant.
154. The catalog table of file 83 agrees with `Model/InfluencerCatalog.swift` (names, tiers, perks).

### Deferred

- `docs/19-prototype-values.md` does not list the constants of this feature.

## Editions: numbered editions for products that other sellers make

**No schema bump.** `GameData.currentSchema` stays 3. Each new saved field is Optional or has a default, so a save of
this schema loads. A product with no edition data is Edition 1.

The branch is `pack-editions`, from `main`. **No test and no sim ran, and nobody played the feature.** The only check of
each step was the build: `warnings: 0` and `rc=0`.

### Built

| Step | Built |
|---|---|
| 1 | `Model/PackEditions.swift`: the terms, the state, the item lists, the rotation, and the drift. The mystery shop uses it. |
| 2 | The three show repacks and the three limited influencer runs use it. |
| 3 | The item origin, the chase board and the history on the Odds sheet, the edition on each product screen, and the news item. |

### Files changed

- New: `Model/PackEditions.swift`.
- Model: `CreatorEconomy.swift`, `GameStore.swift`, `Inbox.swift`, `InfluencerAmbient.swift`, `InfluencerPacks.swift`,
  `Influencers.swift`, `Inventory.swift`, `MysteryShop.swift`, `PackRun.swift`, `Shows.swift`, `Vendors.swift`.
- Screens: `Buy/ChaseBoardView.swift`, `Buy/MysteryShopViews.swift`, `Buy/OddsSheet.swift`, `Buy/PackDropViews.swift`,
  `Inventory/CostViews.swift`, `Inventory/DetailViews.swift`, `Rip/PackOpenView.swift`, `Show/ShowGoodsRows.swift`,
  `Social/InfluencerAmbientViews.swift`, `Social/InfluencerViews.swift`.
- The generated project file, `docs/80-feature-list.md`, `docs/81-mystery-shop.md`, `docs/82-feature-dependency-graph.*`,
  `docs/83-influencers-and-mystery-packs.md`, `tools/depgraph/features.json`.

### Saved fields

`CreatorEconomy.editions`, `PackRun.edition`, `PackOrder.edition`, `OwnedCard.packOrigin`, `SealedItem.packOrigin`,
`MysteryPack.edition`, `AmbientNote.seller`, `AmbientState.editionInboxDay`. The last result and the retired items are in
`creator.editions`, because a closed run leaves the save after 90 days.

### Numbers

| Constant | Value |
|---|---|
| Edition window (shop, repacks) and wait (limited influencer runs only) | 364 days |
| Pace days | 364 for the shop and the repacks, 21 for a limited influencer run (`dropFlopDays`) |
| Chase items, hit items for each other tier | 6, 40 |
| Retired items | Chase: 1 or 2, and each item whose value left the band. Other tiers: 10% to 25% |
| Price after a fast sell-out, a normal end, a flop | 1.05 to 1.10, 0.95 to 1.05, 0.85 to 0.90 |
| Flop | Less than 40% sold (`dropFlopShare`) |
| Floor step | The low end of the base tier rises by 25% of its band |
| Grail step | The grail band rises by 10%, at a trust of 80 or more |
| Limits | 3 steps of each kind, expected value 0.97 at most |
| Sell rate of a repack | 0.0007 to 0.0065 of 500 units each day |
| Inbox | 1 edition message each 7 days at most |

### The code and the prompt differ

| Topic | The prompt | The code | Choice |
|---|---|---|---|
| Player editions | Limited player runs have 364-day numbered editions | Only the limited influencer runs had this rule | The shared system replaces the influencer rule. The player runs do not change. |
| Shop runs | They may never sell out | Other buyers empty a run in about 17 days (Rip Vault), 25 days (Sealed Crate), or 34 days (Anything Box) | The run sizes and the sell rates stay. Thus a shop edition is short, and the 364-day window is only a limit. AJ confirmed this on 2026-12-23. |
| The wait | 364 days after the close | 364 days after the start | After the close. |
| Repacks | Only with a persistent identity | One saved run for each tier, shared by all show vendors | Covered. The edition belongs to the tier, not to one vendor. No local store has its own repack. |
| Repack sales | Results drive the drift | Only the player bought, so each edition would flop | Other buyers now take units. |

### Ambiguities and the choice made

| Topic | Choice |
|---|---|
| The wait of a repack | None. AJ decided this on 2026-12-23. `EditionTerms.repack.gapDays` is 0, and the next edition is at the next show. |
| The window of a repack | 364 days, the same as the shop. Without it, a slow edition never closes. |
| A close with 40% or more sold | The price moves as after a normal sell-out. |
| The price step | A whole dollar in the range, then a half dollar. The $5 steps of a deal are too large for a 5% change. |
| A run that was open before this build | It becomes Edition 1 and gets its lists at the next look or purchase. |
| Shop lines that the player never bought from | The next edition opens when the player opens the shop. End Day does not build an item pool for them. |
| Small lists | A list of fewer than 4 items retires 1 item, which is more than 25%. Half of a small pool stays free for later editions. |
| An item whose price left the band | It leaves first. If the 25% limit keeps it on the list, the fill does not select it while it is out of the band. |
| The Anything Box | It shows its edition. It has no Odds sheet, so it shows no chase board and no history. |
| A product that opens while the news is full | Its news item waits for the next day with a free place. |

### For a later guardrail

145. The same save and the same result give the same price, tiers, and run seed for the next edition.
146. A retired item is in no list and in no unit of a later edition.
147. Each new edition has 1 or more new chase items, or it names the tier in `dryTiers`.
148. An edition opens for each result, also when the pool has no replacement.
149. The price of a shop box never changes.
150. A limited run never opens before 364 days after the close. A repack edition that sells out at a show opens its next edition after that visit.
151. The stack keys do not read `packOrigin`.
152. A week has 3 Inbox messages of the ambient loop and the editions at most.

### Deferred

| Item | Reason |
|---|---|
| Tests, sims, screenshots | The prompt forbids them. |
| The time of the first item list on a device | Not measured. The lists are made when the shop opens, and at End Day for lines that the player bought from. |
| An origin on filler, bulk, and loose packs from an opened box | Filler and bulk are stacks. A loose pack comes from its box, not from the product. |

---

## Verify mode

Verify mode is one command that checks the important rules of the creator economy on the real game code. It is not a
test target. It is DEBUG only, and a Release build has none of it.

```sh
tools/dev/verify.sh              # build, run all checks, print the results file
tools/dev/verify.sh --no-build   # use the last build
tools/dev/verify.sh --only economy
```

| Exit code | Meaning |
|---|---|
| 0 | All checks passed, and the live save did not change. |
| 1 | A check failed, or the live save changed. |
| 2 | There is no complete results file. This is a failure. |
| 3 | The build failed. |

### Read this first: the game crashes

**The four crashes and the junk-pack exploit are fixed.** See "Fixes after the first verify run" at the end of this
file. The text of this part is the record of the first run.

Verify mode found four places where the game crashes with `Fatal access conflict detected`. In each place, a closure
changes a list of `GameStore.data` and also reads `data`. These bugs are **not fixed**.

| Check | Suspected file | What the player does, and then the game crashes |
|---|---|---|
| `smoke-closed-run-end-day` | `Model/PackRun.swift`, `packRunsEndDay` | Presses End Day after any pack run closed. A sell-out closes a run. |
| `smoke-aura-end-day` | `Model/Auras.swift`, `aurasEndDay` | Presses End Day with an aura active. Each collab starts one. |
| `smoke-rumor-end-day` | `Model/InfluencerCallouts.swift`, `influencerCalloutsEndDay` | Presses End Day with a callout rumor open. |
| `smoke-pack-post` | `Model/PackChannels.swift`, `postPack` | Posts about a pack of their own. |

The first three crash at End Day. The save keeps the state that causes the crash, so End Day crashes again after each
launch. The `ambient-bounds` and `creator-fuzz` checks fail for the same reason.

The fix for each place is the same: read the value into a local constant before the closure.

### The other bugs

| Check | Invariant that broke | Values | Suspected file |
|---|---|---|---|
| `economy` | A junk run ends net negative on each channel. | See below. | `Model/PlayerPacks.swift`, `Model/PackChannels.swift` |
| `determinism` | Unit N from (seed, sold) does not change. | About 20 of 296 sampled units had other items. | `Model/PackRun.swift`, `packItem` |

**Junk runs.** Each run below holds cards of $0.01. The seller closes the run after 30 days.

| Channel | Listing | Price | Net of the seller |
|---|---|---|---|
| Online | Honest, full odds | $50 | +$140.86 |
| Online | Honest, full odds | $1,000 | +$3,059.77 |
| Social | False chase | $1,000 | +$1,840.88 |
| Store | False chase | $1,000 | +$3,867.26 |

- The conversion of a buyer reads the ratio of value to price. It does not read the price. Thus a $1,000 unit sells as
  often as a $50 unit.
- The appeal of a ratio of zero is about 0.1. The floor of 0.02 in `packAppealRange` never applies.
- The whole-run refund needs 10 reviews. A seller who closes the run at 7 reviews keeps the money.
- The game sets no highest price for a pack.

**Determinism.** The engine gives the same draw after a relaunch: the tier and the slot never change. The items of a
unit that nobody bought do change, also with no relaunch. The cause is the condition of a raw card, which comes from
the system generator, so the band fill accepts other items. A bought unit does not change, because the game saves it at
the purchase. No screen shows the items of a unit before the purchase. Thus the player cannot reroll a unit. The
phase 1 record describes this behavior. It breaks the invariant that the verify prompt named, so the check fails.

**A note, not a failure.** The honest run of the `economy` check ends at +$33.36 on $1,344.64 of items, a margin of 2%.
Section 9 of the plan expects 10% to 30%.

### Save isolation

**REMOVED on 2026-12-23. Do not build it again.** See "Save protection removed" at the end of this file. The text
below is the record of the first build.

The sims that were in the repo use the live store and replace the save. Verify mode does not follow that part of their
pattern.

- With `-verify`, `GameStore.init` gives each store a new file in `tmp/verify`. A `precondition` stops the app if a
  store gets a path outside that folder.
- The app shows `VerifyView` and not the game. No game screen and no launch aid runs.
- `save-isolation` checks the path of a new store. The app compares the size and the change date of the live save at
  the start and at the end. It reads no content.
- `verify.sh` compares the hash of the live save before and after the run.

### The results file

The path is `Documents/verify-results.txt` in the app container. `verify.sh` prints it at the start. The format is in
the comment at the top of `Verify/Verify.swift`. The game writes the file again after each check, and `END` is the last
line of a complete file. After a crash, `verify.sh` starts the app again. The check that crashed gets `FAIL` with the
fault and the game function, and the other checks run.

### Timing

Measured on 2026-12-23 on the iPhone simulator of `tools/dev/build.sh`.

| Run | Check time | Wall clock, build excluded | Wall clock, clean build included |
|---|---|---|---|
| Committed code, with the crashes | 15 s | 36 s | 72 s |
| With the four crashes patched | 42 s | about 45 s | about 80 s (estimate) |

The patched run is the number for the decision about selective runs, because it runs each check to its end.
`ambient-bounds` takes 18 s of it. No selection, diff, or watermark system exists.

### Guardrail items that each check covers

"E145" to "E152" are the items of the Editions section. They have the same numbers as the items of the follow-up
section.

| Check | Items covered | Items covered in part |
|---|---|---|
| `save-isolation` | Rule zero | |
| `catalog-lint` | 2, 3, 18 | 7, 17 (no real-name check), 32 (not the 14 days), 51, 52 |
| `smoke-*` | | 15, 53, 97 |
| `pack-fill` | 9, 10 | 23 (no time), 83 (not which ladder) |
| `determinism` | 4, 6, 63 | 14, 27 |
| `escrow` | 61, 65, 79 | 62 (the pack builder only) |
| `economy` | 64, 75 | |
| `callout-scaling` | 91 | 90 (two cases), 93, 94 |
| `ambient-bounds` | 110, 112, 115, 143, E152 | 116 (counted, no invariant), 123, 134 |
| `editions` | E145 to E149 | E150 (limited runs only) |
| `creator-fuzz` | | 24, 61, 112, 115, 123, 134, 143 |

**Not covered:** 1, 5, 8, 11 to 13, 16, 19 to 22, 25, 26, 28 to 31, 33 to 50, 54 to 60, 66 to 74, 76 to 78, 80 to 82,
84 to 89, 92, 95, 96, 98 to 109, 111, 113, 114, 117 to 122, 124 to 133, 135 to 142, 144, the follow-up items 145 to
151, the docs items 152 to 154, and E151.

### Choices and limits

- **The worked examples.** The prompt named a table in file 83. File 83 has no such table. `callout-scaling` uses the
  table of section 8 of the plan. The code gives 1,143 lost followers for the Mega accuser, and the table gives 1,142.
  The check permits a difference of 1.
- **Fee ranges.** Inez Marrow has a range of $0 to $0. The lint reads this as "takes no fee". Each other range is
  positive and ordered.
- **Perk hooks.** A running app cannot see its call sites. `verify.sh` reads the sources and passes the list of perk
  IDs that have a hook.
- **EV targets.** `catalog-lint` has one target for each ladder. A new ladder needs one line. A new pack or influencer
  on a ladder that exists needs no code.
- **Escrow rule.** The game keeps pool + sold + returned + lost = added. The check asserts this rule, with the lost
  items.
- **Economy.** The check runs no callout night. A callout only takes buyers away later, so without it the seller earns
  the same or more.
- **Fuzz.** The choices of the walk come from a seed. Some game rolls use the system generator (raw condition, video
  views, booth visitors). Thus a failure prints the seed and the day, but a second run can take another path.
- **Day step.** `ambient-bounds` and `creator-fuzz` run the creator steps of End Day only, not the full End Day.
- **One change in the game code outside the verify folder:** `GameStore.init(at:)` with the scratch path,
  `flushSaves`, `verifyCalloutNight` in `Model/Callouts.swift`, and the launch branch in `PokeVendorApp.swift`. All new
  behavior is DEBUG only. A Release build uses the same save path as before.

### Results file: the committed code

```text
VERIFY run=19012-1798066723
PASS save-isolation 0.09s covers: rule zero
  . scratch save: tmp/verify, live save: 8533 bytes, changed 1798048408.9234953
PASS catalog-lint 0.41s covers: 2, 3, 18; parts of 7, 17, 32, 51, 52
  . ladder standard: odds 1.0000, EV 0.8202
  . ladder steady: odds 1.0000, EV 0.8830
  . ladder jackpot: odds 1.0000, EV 0.7092
  . ladder shop: odds 1.0000, EV 0.9010
  . ladder anything: odds 1.0000, EV 0.9143
  . 41 pack definitions, EV 0.709 to 0.914
  . 24 influencers, no fee by design: inez
  . 22 perk IDs with a hook, flavor: fairTrades, packArt
FAIL smoke-aura-end-day 0.00s covers: part of 53
  x the app crashed in this check. Last step: aurasEndDay with one active aura
  x Fatal access conflict detected. GameStore.aurasEndDay
FAIL smoke-rumor-end-day 0.00s covers: part of 97
  x the app crashed in this check. Last step: influencerCalloutsEndDay with one rumor
  x Fatal access conflict detected. GameStore.influencerCalloutsEndDay
FAIL smoke-closed-run-end-day 0.00s covers: part of 15
  x the app crashed in this check. Last step: packRunsEndDay with one closed run
  x Fatal access conflict detected. GameStore.packRunsEndDay
FAIL smoke-pack-post 0.00s covers: none (a player action)
  x the app crashed in this check. Last step: postPack on a run on sale
  x Fatal access conflict detected. GameStore.postPack GameStore.updatePack
PASS pack-fill 6.67s covers: 9, 10; parts of 23, 83
  . 38 products, 19800 units filled
  . drops that use a wider pool than their theme: none
  . player templates: sizes [10, 20, 50, 150, 500], one run of 50 units published
FAIL determinism 2.90s covers: 4, 6, 63; parts of 14, 27
  . same session, same units drawn two times: 23 with other items
  . 38 runs, 296 units drawn again after a relaunch
  x the items of 19 of 296 sampled units changed after the relaunch (same seed, same position)
  x shop any-small unit 416: neo-destiny-1st-edition 65/105 Normal (1st Edition) raw -> white-flare 015/086 Reverse holo (Master Ball pattern) raw
  x shop any-small unit 831: evolving-skies 244337 -> skyridge 7/144 Reverse holo raw
  x repack-vintage unit 371: neo-genesis 19/111 Holo raw -> gym-heroes-1st-edition 93/132 Normal (1st Edition) raw
PASS escrow 0.08s covers: 61, 65, 79; part of 62
  . 40 days, sales online 32, social 6, booth 29, store 12, returns 2, refunds 6, items lost 2
FAIL economy 0.80s covers: 64, 75
  . junk online at $50.00, honest listing: 7 sales, gross $350.00, refunds $150.00, fees $46.41, packaging $12.50, items gone $0.23, net $140.86
  . junk online at $50.00, false chase: 11 sales, gross $550.00, refunds $550.00, fees $72.93, packaging $12.50, items gone $0.45, net -$85.88, banned
  . junk online at $50.00, no odds: 10 sales, gross $500.00, refunds $500.00, fees $66.30, packaging $12.50, items gone $0.40, net -$79.20, banned
  . junk online at $50.00, false chase, 20 units, closed at 9 reviews: 10 sales, gross $500.00, refunds $500.00, fees $66.30, packaging $5.00, items gone $0.31, net -$71.61, banned
  . junk social at $50.00, honest listing: 0 sales, gross $0.00, refunds $0.00, fees $0.00, packaging $12.50, items gone $0.00, net -$12.50
  . junk social at $50.00, false chase: 5 sales, gross $250.00, refunds $150.00, fees $8.75, packaging $12.50, items gone $0.12, net $78.63
  . junk booth at $50.00, honest listing: 5 sales, gross $250.00, refunds $250.00, fees $0.00, packaging $12.50, items gone $0.30, net -$12.80
  . junk booth at $50.00, false chase: 10 sales, gross $500.00, refunds $500.00, fees $0.00, packaging $12.50, items gone $0.58, net -$13.08, banned
  . junk store at $50.00, honest listing: 0 sales, gross $0.00, refunds $0.00, fees $0.00, packaging $12.50, items gone $0.00, net -$12.50
  . junk store at $50.00, false chase: 4 sales, gross $200.00, refunds $0.00, fees $6.00, packaging $12.50, items gone $0.24, net $181.26
  . junk online at $1,000.00, honest listing: 7 sales, gross $7,000.00, refunds $3,000.00, fees $927.50, packaging $12.50, items gone $0.23, net $3,059.77
  . junk online at $1,000.00, false chase: 11 sales, gross $11,000.00, refunds $11,000.00, fees $1,457.50, packaging $12.50, items gone $0.45, net -$1,470.45, banned
  . junk online at $1,000.00, no odds: 10 sales, gross $10,000.00, refunds $10,000.00, fees $1,325.00, packaging $12.50, items gone $0.40, net -$1,337.90, banned
  . junk online at $1,000.00, false chase, 20 units, closed at 9 reviews: 10 sales, gross $10,000.00, refunds $10,000.00, fees $1,325.00, packaging $5.00, items gone $0.31, net -$1,330.31, banned
  . junk social at $1,000.00, honest listing: 0 sales, gross $0.00, refunds $0.00, fees $0.00, packaging $12.50, items gone $0.00, net -$12.50
  . junk social at $1,000.00, false chase: 5 sales, gross $5,000.00, refunds $3,000.00, fees $146.50, packaging $12.50, items gone $0.12, net $1,840.88
  . junk booth at $1,000.00, honest listing: 8 sales, gross $8,000.00, refunds $8,000.00, fees $0.00, packaging $12.50, items gone $0.46, net -$12.96
  . junk booth at $1,000.00, false chase: 10 sales, gross $10,000.00, refunds $10,000.00, fees $0.00, packaging $12.50, items gone $0.58, net -$13.08, banned
  . junk store at $1,000.00, honest listing: 0 sales, gross $0.00, refunds $0.00, fees $0.00, packaging $12.50, items gone $0.00, net -$12.50
  . junk store at $1,000.00, false chase: 4 sales, gross $4,000.00, refunds $0.00, fees $120.00, packaging $12.50, items gone $0.24, net $3,867.26
  . honest online at $40.00: 40 sales, gross $1,600.00, refunds $0.00, fees $212.00, packaging $10.00, items gone $1,344.64, net $33.36, margin 2% of the items that left
  x junk online at $50.00, honest listing: a junk run ends net positive, $140.86 (7 sales, gross $350.00, refunds $150.00, fees $46.41, packaging $12.50, items gone $0.23, net $140.86)
  x junk social at $50.00, false chase: a junk run ends net positive, $78.63 (5 sales, gross $250.00, refunds $150.00, fees $8.75, packaging $12.50, items gone $0.12, net $78.63)
  x junk store at $50.00, false chase: a junk run ends net positive, $181.26 (4 sales, gross $200.00, refunds $0.00, fees $6.00, packaging $12.50, items gone $0.24, net $181.26)
  x junk online at $1,000.00, honest listing: a junk run ends net positive, $3,059.77 (7 sales, gross $7,000.00, refunds $3,000.00, fees $927.50, packaging $12.50, items gone $0.23, net $3,059.77)
  x junk social at $1,000.00, false chase: a junk run ends net positive, $1,840.88 (5 sales, gross $5,000.00, refunds $3,000.00, fees $146.50, packaging $12.50, items gone $0.12, net $1,840.88)
  x junk store at $1,000.00, false chase: a junk run ends net positive, $3,867.26 (4 sales, gross $4,000.00, refunds $0.00, fees $120.00, packaging $12.50, items gone $0.24, net $3,867.26)
PASS callout-scaling 0.04s covers: 91; parts of 90, 93, 94
  . Micro (30k) by frank: heat 33.0, days 10, followers lost 72, pack penalty 10%, store penalty 5%, sponsor offers stop at 60
  . Mega (2.4M) by maxx: heat 100.0, days 44, followers lost 1143, pack penalty 60%, store penalty 30%, sponsor offers stop at 40
FAIL ambient-bounds 0.00s covers: 110, 112, 115, 143, E152; parts of 116, 123, 134
  x the app crashed in this check. Last step: ambient seed 11, day 17
  x Fatal access conflict detected. GameStore.packRunsEndDay
PASS editions 4.28s covers: E145, E146, E147, E148, E149; part of E150
  . 17 products, 51 new editions, 988 items retired, 2040 units drawn
  . no retirement in a chase list: none
FAIL creator-fuzz 0.00s covers: parts of 24, 61, 112, 115, 123, 134, 143
  x the app crashed in this check. Last step: fuzz seed 4028760065, day 1, end of day
  x Fatal access conflict detected. GameStore.influencerCalloutsEndDay GameStore.verifyCalloutNight
TOTAL passed=6 failed=8 seconds=15.27
END
```

### Results file: the same checks with the four crashes patched

The patch was on one machine only, to prove the checks behind the crashes. **It is not committed.**

```text
VERIFY run=18285-1798066666
PASS save-isolation 0.27s covers: rule zero
  . scratch save: tmp/verify, live save: 8533 bytes, changed 1798048408.9234953
PASS catalog-lint 0.35s covers: 2, 3, 18; parts of 7, 17, 32, 51, 52
  . ladder standard: odds 1.0000, EV 0.8202
  . ladder steady: odds 1.0000, EV 0.8830
  . ladder jackpot: odds 1.0000, EV 0.7092
  . ladder shop: odds 1.0000, EV 0.9010
  . ladder anything: odds 1.0000, EV 0.9143
  . 41 pack definitions, EV 0.709 to 0.914
  . 24 influencers, no fee by design: inez
  . 22 perk IDs with a hook, flavor: fairTrades, packArt
PASS smoke-aura-end-day 0.05s covers: part of 53
PASS smoke-rumor-end-day 0.04s covers: part of 97
PASS smoke-closed-run-end-day 0.19s covers: part of 15
PASS smoke-pack-post 0.57s covers: none (a player action)
PASS pack-fill 5.56s covers: 9, 10; parts of 23, 83
  . 38 products, 19800 units filled
  . drops that use a wider pool than their theme: none
  . player templates: sizes [10, 20, 50, 150, 500], one run of 50 units published
FAIL determinism 2.85s covers: 4, 6, 63; parts of 14, 27
  . same session, same units drawn two times: 22 with other items
  . 38 runs, 296 units drawn again after a relaunch
  x the items of 26 of 296 sampled units changed after the relaunch (same seed, same position)
  x shop vault-silver unit 65: majestic-dawn 34/100 Reverse holo psa7 -> skyridge 113/144 Reverse holo raw
  x shop vault-gold unit 33: call-of-legends 6/95 Reverse holo raw -> skyridge 83/144 Reverse holo raw
  x repack-vintage unit 371: gym-heroes-1st-edition 93/132 Normal (1st Edition) raw -> neo-genesis 19/111 Holo raw
PASS escrow 0.09s covers: 61, 65, 79; part of 62
  . 40 days, sales online 32, social 6, booth 29, store 12, returns 2, refunds 5, items lost 2
FAIL economy 0.82s covers: 64, 75
  . junk online at $50.00, honest listing: 7 sales, gross $350.00, refunds $150.00, fees $46.41, packaging $12.50, items gone $0.23, net $140.86
  . junk online at $50.00, false chase: 11 sales, gross $550.00, refunds $550.00, fees $72.93, packaging $12.50, items gone $0.45, net -$85.88, banned
  . junk online at $50.00, no odds: 10 sales, gross $500.00, refunds $500.00, fees $66.30, packaging $12.50, items gone $0.40, net -$79.20, banned
  . junk online at $50.00, false chase, 20 units, closed at 9 reviews: 10 sales, gross $500.00, refunds $500.00, fees $66.30, packaging $5.00, items gone $0.31, net -$71.61, banned
  . junk social at $50.00, honest listing: 0 sales, gross $0.00, refunds $0.00, fees $0.00, packaging $12.50, items gone $0.00, net -$12.50
  . junk social at $50.00, false chase: 5 sales, gross $250.00, refunds $150.00, fees $8.75, packaging $12.50, items gone $0.12, net $78.63
  . junk booth at $50.00, honest listing: 7 sales, gross $350.00, refunds $350.00, fees $0.00, packaging $12.50, items gone $0.41, net -$12.91
  . junk booth at $50.00, false chase: 10 sales, gross $500.00, refunds $500.00, fees $0.00, packaging $12.50, items gone $0.58, net -$13.08, banned
  . junk store at $50.00, honest listing: 0 sales, gross $0.00, refunds $0.00, fees $0.00, packaging $12.50, items gone $0.00, net -$12.50
  . junk store at $50.00, false chase: 4 sales, gross $200.00, refunds $0.00, fees $6.00, packaging $12.50, items gone $0.24, net $181.26
  . junk online at $1,000.00, honest listing: 7 sales, gross $7,000.00, refunds $3,000.00, fees $927.50, packaging $12.50, items gone $0.23, net $3,059.77
  . junk online at $1,000.00, false chase: 11 sales, gross $11,000.00, refunds $11,000.00, fees $1,457.50, packaging $12.50, items gone $0.45, net -$1,470.45, banned
  . junk online at $1,000.00, no odds: 10 sales, gross $10,000.00, refunds $10,000.00, fees $1,325.00, packaging $12.50, items gone $0.40, net -$1,337.90, banned
  . junk online at $1,000.00, false chase, 20 units, closed at 9 reviews: 10 sales, gross $10,000.00, refunds $10,000.00, fees $1,325.00, packaging $5.00, items gone $0.31, net -$1,330.31, banned
  . junk social at $1,000.00, honest listing: 0 sales, gross $0.00, refunds $0.00, fees $0.00, packaging $12.50, items gone $0.00, net -$12.50
  . junk social at $1,000.00, false chase: 5 sales, gross $5,000.00, refunds $3,000.00, fees $146.50, packaging $12.50, items gone $0.12, net $1,840.88
  . junk booth at $1,000.00, honest listing: 8 sales, gross $8,000.00, refunds $8,000.00, fees $0.00, packaging $12.50, items gone $0.46, net -$12.96
  . junk booth at $1,000.00, false chase: 10 sales, gross $10,000.00, refunds $10,000.00, fees $0.00, packaging $12.50, items gone $0.58, net -$13.08, banned
  . junk store at $1,000.00, honest listing: 0 sales, gross $0.00, refunds $0.00, fees $0.00, packaging $12.50, items gone $0.00, net -$12.50
  . junk store at $1,000.00, false chase: 4 sales, gross $4,000.00, refunds $0.00, fees $120.00, packaging $12.50, items gone $0.24, net $3,867.26
  . honest online at $40.00: 40 sales, gross $1,600.00, refunds $0.00, fees $212.00, packaging $10.00, items gone $1,344.64, net $33.36, margin 2% of the items that left
  x junk online at $50.00, honest listing: a junk run ends net positive, $140.86 (7 sales, gross $350.00, refunds $150.00, fees $46.41, packaging $12.50, items gone $0.23, net $140.86)
  x junk social at $50.00, false chase: a junk run ends net positive, $78.63 (5 sales, gross $250.00, refunds $150.00, fees $8.75, packaging $12.50, items gone $0.12, net $78.63)
  x junk store at $50.00, false chase: a junk run ends net positive, $181.26 (4 sales, gross $200.00, refunds $0.00, fees $6.00, packaging $12.50, items gone $0.24, net $181.26)
  x junk online at $1,000.00, honest listing: a junk run ends net positive, $3,059.77 (7 sales, gross $7,000.00, refunds $3,000.00, fees $927.50, packaging $12.50, items gone $0.23, net $3,059.77)
  x junk social at $1,000.00, false chase: a junk run ends net positive, $1,840.88 (5 sales, gross $5,000.00, refunds $3,000.00, fees $146.50, packaging $12.50, items gone $0.12, net $1,840.88)
  x junk store at $1,000.00, false chase: a junk run ends net positive, $3,867.26 (4 sales, gross $4,000.00, refunds $0.00, fees $120.00, packaging $12.50, items gone $0.24, net $3,867.26)
PASS callout-scaling 0.05s covers: 91; parts of 90, 93, 94
  . Micro (30k) by frank: heat 33.0, days 10, followers lost 72, pack penalty 10%, store penalty 5%, sponsor offers stop at 60
  . Mega (2.4M) by maxx: heat 100.0, days 44, followers lost 1143, pack penalty 60%, store penalty 30%, sponsor offers stop at 40
PASS ambient-bounds 18.35s covers: 110, 112, 115, 143, E152; parts of 116, 123, 134
  . 1 seed of 365 days: 4 scandals, 1 comebacks, 1 retirements, 366 news lines
PASS editions 3.70s covers: E145, E146, E147, E148, E149; part of E150
  . 17 products, 51 new editions, 988 items retired, 2040 units drawn
  . no retirement in a chase list: none
PASS creator-fuzz 8.84s covers: parts of 24, 61, 112, 115, 123, 134, 143
  . seed 4028760065: 438 actions, day 180, 28 runs published, 2 collabs, 22 callouts, 193 pack sales
TOTAL passed=12 failed=2 seconds=41.73
END
```

---

## Fixes after the first verify run

AJ approved two fixes on 2026-12-23: the four crashes, and the junk-pack exploit. The determinism failure and the 2%
margin of the honest run are not in this work.

### Commits

| Commit | What it fixes | File |
|---|---|---|
| `f7eab751` | End Day after a pack run closed | `Model/PackRun.swift` |
| `e90fba63` | End Day with an active aura | `Model/Auras.swift` |
| `42f39f43` | End Day with a callout rumor | `Model/InfluencerCallouts.swift` |
| `387b2720` | A post about your own pack | `Model/PackChannels.swift` |
| `4156aae9` | The junk-pack exploit | `Model/PlayerPacks.swift`, `docs/83-influencers-and-mystery-packs.md` |

Each commit built with 0 warnings. The matching `smoke-*` check passed after each crash fix.

### The trap scan

The scan covers each Swift file of the app, without `Verify/`. It reads three kinds of code:

- 218 closures of `removeAll`, `sort`, and `partition` on a list of `data`.
- 34 closures of the two helpers that hold `data` while the closure runs (`updatePack`, `updatePile`).
- Each local function that gets `&data...`.

It flags each closure that reads `data`, `self`, or a member of `GameStore`. Before the fixes, four places had the trap.
After the fixes, **no place has it**. The other hits are local names that are the same as a member name (`card`, `day`,
`spot`, `name`, `show`). There was no fifth instance.

### The junk-pack fix

- **Price changes demand.** `packAppeal` now also reads the real mean value of a unit, as a multiple of the price
  (`run.ev`). At 0.5 or more (`packFairRatio`), the demand does not change. At 0.1 or less (`packDeadRatio`), nobody
  buys. The listing cannot change this value. The change applies to each channel. `packShoppers` did not change.
- **Each close resolves the sold units.** `resolveClosedRun` runs from `playerRunClosed`, thus for a close by the
  player and also for a sell-out. A sell-out with fewer than 10 reviews had the same hole.
  - A sale is bad when the buyer got less than 20% of the price. With more than 40% bad sales, all buyers get the money
    back, the run closes, and the ban is 28 days. Booth buyers with premium packaging also get the money back.
  - An early close of a run with a false listing also shows the lie. Each buyer who got less than the price gets the
    money back.

### Before and after

| Check | Before | After |
|---|---|---|
| `smoke-closed-run-end-day` | FAIL (crash) | PASS |
| `smoke-aura-end-day` | FAIL (crash) | PASS |
| `smoke-rumor-end-day` | FAIL (crash) | PASS |
| `smoke-pack-post` | FAIL (crash) | PASS |
| `ambient-bounds` | FAIL (crash) | PASS |
| `creator-fuzz` | FAIL (crash) | PASS |
| `economy` | FAIL | PASS |
| `determinism` | FAIL | FAIL (accepted for now) |
| Each other check | PASS | PASS |
| Total | 6 passed, 8 failed | 13 passed, 1 failed |

| `economy` case | Net before | Net after |
|---|---|---|
| Junk, online, honest listing, $50 | +$140.86 | -$12.50 |
| Junk, online, honest listing, $1,000 | +$3,059.77 | -$12.50 |
| Junk, social, false chase, $1,000 | +$1,840.88 | -$12.50 |
| Junk, store, false chase, $1,000 | +$3,867.26 | -$12.50 |
| Honest run, online, $40 | +$33.36 | +$33.36 |

The full run takes 41 s of check time, and 55 s of wall clock with the build. The hash of the live save did not change.

### Limits

- **The close rule has no committed check.** Each junk case of `economy` now sells zero units, so no check reaches the
  rule. Temporary cases ran one time and were not committed. In them, runs with nine junk units and one large unit ended
  net negative in the online, store, and premium booth cases, and a false chase ended net negative.
- **A weak but true pack still makes money.** Twenty units of 30% of the price, with a true listing, closed at 5
  reviews, ended at +$80.45. No sale is under 20%, so no rule refunds it, at any number of reviews.
- **A small sample is harsh.** A player who closes a run after one sale, and that sale was bad, gets the refund and the
  28-day ban.
- **An open run is not resolved.** A run with fewer than 10 reviews that stays open keeps the money, as before.

---

## Three residual items after the junk-pack fix

This part replaces the "Limits" list above for the close rule, the weak pack, and the small sample.

| Item | Commit |
|---|---|
| 1. The check `close-resolution` | `93444fb0` |
| 2. The weak pack and the honest margin | `76ed5263` |
| 3. The ban needs a sample | `4e723003` |

### Item 1: `close-resolution`

The check publishes a run, sells units with `sellPackUnit` (no shoppers), and closes it. It reads the refunds, the
money that the seller keeps, the ban, the authenticity, and the item count. As a proof, a temporary review-count gate
in `resolveClosedRun` made the check fail.

### Item 2: pack economics

| Constant | Before | After |
|---|---|---|
| A sale gets 1 star and is bad when the buyer got less than this share of the price (`packStarLimits`) | 20% | 35% |
| Fee of an online pack sale (`packOnlineFeeRate`, was `ebayFeeRate`) | 13.25% | 5% |

The daily platform rule now reads the value of each sale (`packIsBadRun`), as the close rule does. It read the stars
before, so premium packaging changed the result. No price of an NPC, shop, or influencer pack changed.

**Margin** is the net divided by the gross sales. The net is the cash after fees, refunds, and packaging, less the
market value at the publish of the items that the buyers kept.

| `economy` case | Before | After |
|---|---|---|
| Junk, each channel and listing | -$12.50 or -$5.00 | -$12.50 or -$5.00 |
| Weak but true, 30% of price, full life | +$392.43 | -$133.24 |
| Weak but true, 30%, premium packaging | +$297.43 | -$228.24 |
| Weak but true, 40% (number only) | +$343.99 | +$409.99 |
| Weak but true, 50% (number only) | +$288.22 | +$354.22 |
| Honest $40 case, net (margin) | +$33.36 (2.1%) | +$165.36 (10.3%) |
| Honest margin case, delivered 82.5% | +$57.72 (3.6%) | +$189.72 (11.9%) |

The `economy` output prints "12% of the items that left" for the honest $40 case. That number has another
denominator.

### Item 3: the ban

The ban needs 5 paid sales on the run (`packBanMinSales`). The code counts sales and not reviews: each sale makes one
review, so a rule of "5 sales or 3 reviews" would ban at 3 sales.

| `close-resolution` case | Refund before and after | Ban before | Ban after |
|---|---|---|---|
| Bad, 1 or 2 sold | All | Yes | No |
| Bad, 4 sold | All | Yes | No |
| Bad, 5 or more sold, and a sell-out | All | Yes | Yes |
| Honest | None | No | No |

### Results

The full run gives 14 passed and 1 failed (`determinism`, accepted). The hash of the live save did not change.

### Limits

- **A pack of 35% of the price or more still makes money.** At 40% and 50%, a true run ends far above zero. The rule is
  a step at 35%, not a slope.
- **The margin depends on the value.** A run that delivers more than 85% of the price cannot keep 10%.
- **A small bad run gets no ban.** The seller still keeps no money from it.
- **Social and store margins** were not measured. Their fees did not change.

---

## The run total rule

A run is now bad when its sold units give less than 50% of the price paid for them, in total (`packBadRunValue`).
The rule replaces the count of weak sales (more than 40% under 35%) as the refund rule. AJ chose this on 2026-12-23,
because the old count rule refunded and banned an honest run of many small units and a few large ones. The 35% line
still sets the stars. The ban still needs 5 paid sales. Commits: `108ee66a` (rule), and the commit of this text
(verify cases).

| `economy` case, online, full life | Delivered | Before | After |
|---|---|---|---|
| Weak but true, 40% | about 41% | +$409.99 | -$169.39, bad run, banned |
| Weak but true, 50% | about 49% | +$354.22 | -$247.34, bad run, banned |
| High variance, honest (32 units at 5%, 8 at 4.3 times the price) | 91% | -$387.45, refunded, banned | -$244.74, not bad, no ban |

- **The 50% case is on the line.** The rule reads the card prices on the day of each sale. Those prices moved, so the
  buyers got 48.8% and the run is bad. A run that delivers exactly 50% or more is not bad.
- **The honest high-variance run still loses money.** Buyers of the small units return them (30% chance), and the units
  that they keep are 90% of the gross sales.

### Open: an honest high-variance run is often taken before its large units sell

The daily rule reads the sold units from 10 reviews. If the large units sell late, the total is under 50% at that time.
A temporary sweep of 100 seeds for each shape, about 90% delivered over the full run, gave these results. The sweep is
not committed.

| Run shape | Honest runs that the platform refunds and bans |
|---|---|
| 20 units, 8 large | 5 of 100 |
| 40 units, 8 large | 26 of 100 |
| 40 units, 4 large | 37 of 100 |
| 40 units, 2 large | 58 of 100 |

The committed case uses one seed and passes. It does not prove that each honest run passes. A possible change is to
make the daily rule wait until a larger part of the run sold. The close rule would stay.

---

## Half-sold gate, the sweep, and returns

| Item | Commits |
|---|---|
| 1. The nightly run total rule waits until half of the run is sold | `38da7757` |
| 2. The sweep check `high-variance-sweep` | `73bfee3a`, `f49b327b`, `42e91879` |
| 3. An honest run has the base return chance | `eed2486d`, `0d3804f9` |
| 4. The save protection is removed | the commit of this text |

### The sweep

100 seeds for each shape, online, over the full life of the run. The runtime of the check is about 47 s. It was the
longest check, and the full run now takes about 89 s of check time.

| Shape (small units at 5%) | Honest runs taken as bad, without the gate | With the gate | Median net before item 3 | After |
|---|---|---|---|---|
| 20 units, 8 large at 2.2 | 8% | 8% | -$87 | +$27 |
| 40 units, 8 large at 4.3 | 28% | 6% | -$272 | +$70 |
| 40 units, 4 large at 8.5 | 42% | 25% | -$340 | +$40 |
| 40 units, 2 large at 16.0 | 57% | 30% | -$226 | +$116 |

A count can move by 1 between two runs. The junk run of each shape (30% of the price) is a bad run in 100 of 100 seeds.

### Open: the check `high-variance-sweep` FAILS

**The half-sold gate is not sufficient.** The target was zero honest runs taken as bad. With few large units, a half of
the run often holds too few of them. The gate has no effect on a run of 20 units, because the rule needs 10 reviews.
The case is not tuned to pass. The first failing seeds are in the output of the check.

A possible change is to remove the nightly run total rule for an honest run, and to keep it at the close and at the
sell-out. An honest run here means the same as for returns: true odds, no lie, and 80% or more on average.

### Item 3: where the loss was

The buyers of the small units returned them at a chance of 30% each. In a run of 40 units, the refunds were $380 to
$450 on $1,600 of sales. Now an honest run (`packHonestRunValue`: odds on the listing, no lie, 80% or more on average)
has the base chance of 1%. Every other run keeps the high chance. The junk, 30%, and 40% cases did not change their
result. The flat honest cases are at 10.6% and 12.1% of gross sales.

- **One gap is wider.** An honest run that stops selling before half of it is sold keeps its money, and its buyers of
  small units now seldom return them. A seller can stop the sales of a store channel.
- **A run that gives about 94% or more cannot make money**, because the online fee is 5%.
- **The booth is not changed.** It gives the money back for each 1-star buyer and bans after two. An honest
  high-variance run cannot use it.

### A verify bug that this work found

The test cards took their values from the prices of the check that ran first. Each world also kept random market
events. Thus the order of the checks changed the values, and some published numbers were wrong: one shape published at
96.5% and not 85%. A test card now has exactly the value that its case asks for. The numbers of the earlier sections
of this file have this error.

## Save protection removed

AJ ruled on 2026-12-23 that his PokeVendor saves are disposable. He does not care about them, and they can all be
deleted if needed. **Do not build a save protection for verify mode again.**

Removed: the check `save-isolation`, the compare of the live save in the app and in `verify.sh`, the `precondition` on
the save path, and the verify branch in `GameStore.init`. The app in verify mode now opens the save of the player like
a normal launch. Each test world still has its own file in `tmp/verify`, only so that two worlds do not write to one file.


---

## Honest runs are exempt from the nightly run total rule

The nightly rule does not read an honest run (`packIsHonestRun`: true odds on the listing, no lie, and units that give
80% of the price or more on average). It never refunds or bans such a run, at any part sold. **Why:** the large units
can sell late, so the sold units of an honest run can give under 50% for a time. The half-sold gate did not prevent
this. The close and the sell-out still read each run. Every other run keeps the nightly rule and the gate.

`high-variance-sweep` now passes: 0 of 100 honest runs are bad in each of the four shapes, and 100 of 100 junk runs are
bad. The median net of an honest run is +$27, +$70, +$78, and +$154. This replaces the "FAILS" text above. The full
run gives 14 passed and 1 failed (`determinism`).

One limit stays: an honest run that stops selling and stays open keeps the money that it took.

---

## Known failures in verify mode

AJ ruled on 2026-12-23 that the `determinism` failure is accepted and will not be fixed: the items of a unit that
nobody bought can change, because the condition of a raw card has no seed.

`VerifyRunner.knownFailures` holds that ruling. The check runs in full and prints its results. It reports `KNOWN`, it
is not in the pass or fail count, and it does not fail the run. Only the drift lines are accepted (`VerifyLog.known`).
A change of an engine draw, of a bought unit, or of a player-pack sale after a relaunch still gives `FAIL`. The last
line of the results file is the summary, for example `15 checks: 14 passed, 0 failed, 1 known (determinism)`. This
replaces each earlier line in this file that says that `determinism` is the one failed check.
