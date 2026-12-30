# 83. Influencers and mystery packs

This file is the design record of the influencer system and the mystery pack system as the code has them. The plan
was `INFLUENCER_MYSTERY_PACK_PLAN.md`. The record of the build, with each deviation and each open check, is
`INFLUENCER_PACK_IMPLEMENTATION_NOTES.md`.

All influencer names, pack names, and seller names are invented. The feature adds no real person and no real brand.

**No verification ran for this feature.** AJ superseded all checks of the plan on 2026-12-23. No test and no sim
exists for it. Each number in this file is a starting value that nobody tested in play.

## The parts

| Part | Code | Screens |
|---|---|---|
| State root | `Model/CreatorEconomy.swift` (`GameData.creator`) | |
| Odds Engine | `Model/OddsEngine.swift`, `Model/PackRun.swift` | `Buy/OddsSheet.swift` |
| Editions | `Model/PackEditions.swift` | `Buy/OddsSheet.swift`, `Buy/ChaseBoardView.swift` |
| Influencers | `Model/Influencers.swift`, `Model/InfluencerCatalog.swift` | `Social/InfluencerViews.swift` |
| Collabs and favors | `Model/Collabs.swift`, `Model/FavorLedger.swift` | `Social/CollabViews.swift` |
| Reputation aura | `Model/Auras.swift` | `Social/AuraViews.swift` |
| Perks | `Model/Perks.swift`, and one hook in each system that a perk changes | |
| Influencer packs | `Model/InfluencerPacks.swift` | `Buy/PackDropViews.swift`, `Rip/PackOpenView.swift`, `Buy/ChaseBoardView.swift` |
| Player packs | `Model/PlayerPacks.swift`, `Model/PackChannels.swift`, `Model/PackTrust.swift` | `Inventory/PackStudioViews.swift`, `Inventory/PackMarketingViews.swift` |
| Influencer callouts | `Model/InfluencerCallouts.swift`, `Model/Callouts.swift` | `Social/CalloutViews.swift` |
| Ambient loop | `Model/InfluencerAmbient.swift` | `Social/InfluencerAmbientViews.swift` |
| Audience sentiment | `Model/Sentiment.swift` | `SentimentBox` in `Buy/ChaseBoardView.swift` |

Each file keeps its constants in its own `extension Balance`.

## The save

`GameData.currentSchema` is 4. The game reads the header of the save first. If the version is different, or the save
does not decode, the game deletes the save, starts a new run, and shows the notice "New game". The game has no
migration code and makes no backup.

## The Odds Engine

A pack run (`PackRun`) is a finite print run. Each tier has an exact count of units. The engine draws without
replacement. The seed of the run and the sold count fix the tier of each unit, so a relaunch cannot change a unit.

One set of tier data gives all four results: the odds that the game shows, the draw, the expected value (EV), and the
satisfaction of a buyer. No view holds a tier number.

- The sellers are the mystery shop, a show vendor, an influencer, and the player (`PackSeller`).
- The disclosure levels are: nothing, tiers only, full odds, and full odds with the live count of each tier.
- The Odds sheet shows the counts, the odds as 1:N, the value bands, the EV, the units sold, and the state of the
  top tier.
- A closed run stays in the save for 90 days.
- Each saved random sequence uses `SplitMix64`.

[81-mystery-shop.md](81-mystery-shop.md) has the rules of the online mystery shop on the engine.

## Editions of products that other sellers make

An edition is one `PackRun` with a number. A closed edition is final. `Model/PackEditions.swift` has the only
implementation. To give editions to a product, set its `EditionTerms`. The runs of the player do not use this system.

| Product | Closes | Next edition | Price |
|---|---|---|---|
| Each box of the online mystery shop | At a sell-out, or after 364 days | On the close | Never changes |
| A limited influencer run (Attic Archive, Vault Gala, Private Reserve) | At a sell-out, a flop, or a retirement | 364 days after the close, or later | Drifts |
| Each show repack (modern, vintage, slab) | At a sell-out, or after 364 days | On the close. The tables have it at the next show | Drifts |

AJ made two decisions about the time between editions on 2026-12-23:

1. **Shop editions turn over fast, and this is correct.** Other buyers empty a run in about 17 to 34 days, and the next
   edition opens on the close. The sell rates and the run sizes do not change.
2. **A repack has no wait** (`EditionTerms.repack.gapDays` is 0). The wait of 364 days applies only to the limited runs.

- **The item lists.** Each tier above the base tier has a saved list: 6 items for the top tier (the chase board) and 40
  for each other tier. A unit takes its items from the list of its tier. If no item of the list is in the value band
  on that day, the unit uses the full pool without the retired items.
- **The rotation.** A new edition retires 1 or more chase items and 10% to 25% of each other list. New items take
  their places. A retired item does not come back. If the pool has no replacement, nothing retires, and the Odds
  sheet says so.
- **The drift.**

| Result of the last edition | Price | Odds |
|---|---|---|
| Sold out in under half of its time | +5% to +10% | No change |
| Sold out, or closed with 40% or more sold | -5% to +5% | No change |
| Flop: less than 40% sold | -10% to -15% | The low end of the base tier rises by 25% of its band |

- An influencer with a trust of 80 or more lifts the grail band by 10%. An influencer with a trust under 40 cannot
  raise the price. The shop and the show vendors have no trust value, so they are neutral.
- A product has 3 steps of each kind at most. A step cannot lift the expected value above 0.97 of the price.
- **The time of an edition** is 364 days for the shop and the repacks, and 21 days for an influencer.
- **Show repacks** have other buyers: 0.35 to 3.25 units each day. When the player buys the last unit at a show, the
  repack leaves the tables of that visit.
- **Provenance.** Each card and each sealed item keeps `packOrigin`. The item detail shows "Pulled from Rip Vault
  Bronze pack, Edition 1". Stacks do not change. Filler, bulk, and supplies have no origin.
- **News.** A new edition of a product that the player bought before gives one item: an Inbox message (one each 7 days
  at most) or a line in Creator news. It uses only the places that the ambient loop leaves.

## Influencers

The catalog has 24 influencers. Each entry is data only: the name, the archetype, the tier, the reach, the niche (a
share for each of the six audience segments), the aura effects, the callout style, the pack theme, the perk, the
circle, and the rivals. To add an influencer, add one catalog entry.

- The tiers are Micro, Mid, Macro, and Mega. The tier that the game shows comes from the followers of today.
- The audience segments are family, vintage, sealed, hype, slab, and bargain.
- The player has an audience vector from the posts, the episodes, and the sales of the last 60 days. The overlap of
  that vector with the niche of an influencer scales collabs and promotions.
- The relationship with each influencer rises with contact and decays with no contact.
- Entry: Social tab, row "Influencers". The Network screen shows the circles, the rivalries, and the favors.

### The catalog

| Influencer | Archetype | Tier | Perk |
|---|---|---|---|
| Maxx Tearwell | Mega ripper | Mega | The viral chance of a video with Maxx, or of his pack, is two times larger |
| Ripley Vance | Mega ripper | Macro | Pack opening videos get 25% more views |
| Ada Kessler | Vintage expert | Macro | Marks each fake that goes into a pack pool |
| Grandpa Orrin | Vintage expert | Mid | The store gets 8% more customers |
| Dr. Slab (Nils Aberg) | Grading guru | Macro | A raw card shows its chance of a gem grade |
| Juno Park | Grading guru | Mid | Each grading fee is 10% lower |
| Sterling Hale | Market analyst | Macro | One more open market call |
| Priya Raman | Market analyst | Mid | The Odds sheet shows the EV of the unsold units |
| The Bramble Family | Family | Macro | 15% more families at a show table |
| Miss Pia | Family | Mid | Her defense in a callout about kids removes two times the heat |
| Rex Calloway | Drama | Macro | Buries one rumor for a fee, one time each 30 days |
| Tilly Spills | Drama | Mid | A rumor takes 4 days, not 2 |
| Dee | Bargain hunter | Mid | Each thrift store has one more item at 50% to 70% of market |
| Flea Frank | Bargain hunter | Micro | A flea market seller accepts a counter 5% lower |
| Celeste Varga | Luxury | Mega | Packs of $100 or more sell 50% faster |
| Baron Quill | Luxury | Mid | A private buyer offers 1.1 times market each 28 days |
| Kit Navarro | Rising star | Micro | An early collab fixes the fee of Kit for the full game |
| Zuri Ocampo | Rising star | Micro | A collab with Zuri gives 20% more followers |
| Milo Fenn | Old school | Micro | Text only |
| Hattie Boone | Old school | Mid | Store loyalty rises each week |
| Vik Odesanya | Sealed investor | Mid | Marks a resealed item at the purchase |
| Lumen Sato-Reyes | Art and binders | Mid | Text only |
| Brick & Bo | Comedy duo | Macro | A bad gifted pack on their video costs 30% less |
| Inez Marrow | Watchdog | Mid | Gives the Verified Odds seal |

### Perks

`perkActive(_:)` in `Model/Perks.swift` is the only reader. A perk is active while the relationship with its
influencer is 40 or more, or for 14 days after a collab with that influencer. The seal of Inez needs a relationship of
20. A perk with `flavor: true` shows as text only and changes no rule.

## Collabs and favors

- **Paths.** Mutual benefit, payment, and favors. A Mega has no mutual path. The payment path to a Mega needs an
  introduction (a favor value of 1 or more). The favor path to a Mega needs a value of 5.
- **Formats.** Crossover short, co-stream, store visit, and pack promotion.
- **The pitch** costs 1 hour. The answer is yes, or no with one reason. The player pays the flat fee at the yes. A
  deal that ends before its video pays the fee back, but a missed video day does not.
- **The split.** On the payment path, the player can pay a part of the fee and share the revenue.
- **Exclusivity.** A Macro or a Mega can sign a window. It gives 20% more reach and a longer aura. A collab with a
  rival breaks it: the relationship falls by 30 and the aura ends.
- **The result.** Views, followers from their audience, reputation, relationship, and revenue. The follower gain has
  a cap of 60% of the followers of the player, with a floor of 500.
- **Risks.** The influencer can post late, go off script, or have a scandal after the collab.
- **Favors.** The five kinds are: lend a card, find a card, appear at an event, defend, and sell their pack. A favor
  has a value of 1 to 3 and expires after 90 days. A favor also gives a part of its value with the circle of the
  influencer, and it costs relationship with each rival.
- **Find a card** (AJ, 2026-12-29). The card can be on a listing that can
  come down. The hand over ends the listing and its open offers. The card
  can also be store stock: the business account takes the money and the
  sales tax, and a customer hold on the card ends with a refund. A running
  eBay auction and the storage unit stay out.

## The reputation aura

A collab or a pack promotion starts an aura. An aura lasts 14 days, or 30 days with exclusivity. It changes game
rules on the axes of the catalog entry (for example sales hype, family traffic, or drama risk).

- The strength uses the tier and the relationship of today, and it falls with time.
- More than one source on one axis stacks at 100%, 50%, and 25%.
- A scandal flips an aura: each good effect becomes a bad effect at half its size.
- `auraMultiplier(_:)` is the only reader. The Hub shows a strip with one chip for each axis. The sheet shows each
  source.

## Influencer packs

Each influencer sells a themed pack as a `PackRun` with full odds and live counts.

- Entry: Buy tab, row "Pack drops". The detail screen shows the theme, the tiers, the Odds sheet, and the purchase.
- A purchase has a limit of 5 units of one run each day. Delivery takes 3 days. At an appearance, the player gets
  the pack on the same day.
- The player opens the pack: the tier shows first, then the items. The player can make an opening video. The
  influencer buys items back at 85% of market.
- After a bad pack, the player can complain. A complaint starts a rumor.
- A run with less than 40% sold after 21 days is a flop and closes.
- A regular run restocks after a sell-out. **A limited run never restocks.** A new numbered edition opens 364 days
  or more after the close of the last edition.
- **The chase board** (row on the Pack drops screen) lists each run that shows its tiers: the top tier, the units
  that are left, and each top pull with its unit number and its day.

## Player packs

The player makes and sells mystery packs in Pack Studio (first Inventory screen).

- **The builder.** Item picker, Auto-fill, a run size of 10 to 500, the tier editor, the price, the packaging, the
  look, and the disclosure level.
- **Escrow.** The publish gives each pool item the status `ItemStatus.inMysteryPool`. The player cannot sell, list,
  grade, or trade such an item. A sale removes the item. A return or a close sets the item free. The rule is:
  items added = in the pool + sold + returned + lost.
- **Channels.**

| Channel | Needs | Fee | Notes |
|---|---|---|---|
| Online | Nothing | 5% | 7-day hold. Shoppers: `20 + rating × 10` each day |
| Social campaign | An account and 1,000 followers | | 5 days. Shoppers: 2% of the followers each day |
| Convention booth | A table at a regional show | None | Cash. 40 units at most at one show. The buyer opens at the table |
| Own store | A store with the pack display | 3% | Sales move the store loyalty |

- **Marketing.** An own post (1 hour, hype × 1.3 for 3 days), a paid promotion (a collab format, 0.6 × the collab
  fee, for the open run that the player selects), and a free pack for a video (a real unit of the run).
- **Reviews and trust.** Each buyer gives stars from the value of the unit against the price. The Trust Score has
  five parts. A low score limits the run size and the daily sales.
- **Lies.** The listing can show false tier counts or a false chase value, and the player can pull the chase unit.
  Each lie is a hidden act with a daily chance to come out (`0.02 + 0.004 × units sold`, 0.5 at most).
- **The junk run.** When buyers find a run of junk, all paid sales get the money back, the channels keep the fees,
  the sold items do not come back, the run closes, and the player cannot publish for 28 days. The 28 days apply
  only to a run with 5 paid sales or more. A smaller bad run gets the refunds and the trust cost only.
- **The price and the contents.** The real mean value of a unit changes the demand on each channel. At 50% of the price
  or more, it changes nothing. At 10% or less, nobody buys, also with a false listing.
- **The bad run.** A run is bad when its sold units give less than 50% of the price paid for them, in total. The count
  of weak sales does not matter, so an honest run of many small units and a few large ones is not bad. The platform
  reads this each night from 10 reviews and from a half of the run sold, and at each close with no minimum.
  **An honest run is exempt from the nightly rule** (the definition is in "Returns"). The large units of such a run can
  sell late, so a part of the run can give little. The close and the sell-out read each run.
- **A weak sale.** A buyer who got less than 35% of the price gives 1 star, before the packaging bonus.
- **Returns.** A buyer of a weak unit can send it back. In an honest run (true odds on the listing, no lie, and units
  that give 80% of the price or more on average), the return chance is 1% for each unit.
- **A false listing.** An early close of a run with a false listing shows the lie, and each buyer who got less than the
  price gets the money back.
- **The Verified Odds seal.** Inez Marrow buys 3 real units and tests the listing. An honest listing gets the seal
  for 60 days and trust +10. The publish sheet and the run screen show the seal. A lie that comes out removes it.

## Influencer callouts

The callout system of [35-callouts.md](35-callouts.md) has an influencer as accuser.

- **Causes.** Bad packs, misleading odds, price gouging, a snub, a side with a rival, and random beef.
- **Rumor first.** A cause starts a rumor. The rumor becomes a callout after 2 days (4 with the perk of Tilly). The
  player can refund the buyers, close the run, or talk in private. A rumor whose cause is gone drops. Each rumor is
  an Inbox entry.
- **The tier of the accuser** sets the start heat, the decay, the pile-on, and the sponsor effect. The followers of
  the accuser are saved at the start. `Balance.calloutTierRule(_:)` is the one table.
- **Replies.** Apologize, ignore, clap back, and make it right. The sheet shows the effect and the cost of each reply.
- **Pile-on and defense.** In the first 3 nights, rivals of the player can attack and friends can defend.
- **Sponsors.** A hot callout from a large influencer pauses or ends the active sponsor deal
  ([79-sponsors.md](79-sponsors.md)).

## The ambient loop

`influencersEndDay()` moves each influencer each night without the player.

- Daily: posts with hits and misses, momentum, follower growth, and a rare random event. One event in four is a
  scandal.
- Weekly: trust recovery, the career table (rise, peak, decline, retirement), collabs between influencers, callouts
  between rivals, and the appearances of the week.
- A scandal pauses the pack run, flips the aura, and takes 20 trust. A retirement closes the run and ends the aura.
- **Openings.** An event can make an opening for the player: a collab window, an audience without a home (packs
  sell faster to that audience), or an influencer who needs a card.
- **News.** The Creator news screen (from the influencer directory) shows the openings and the news. The game shows
  3 news lines a day at most and 1 Inbox item a day at most.
- **Feuds.** A feud between two rivals lasts 14 days. The player can defend or back one side, one time.
- **Appearances.** An influencer can be at a show, a shop night, the flea market, or a card auction. The player can
  say hello, talk, and buy their pack.
- The followers of an influencer stay at or below 5 times the catalog reach.

## Audience sentiment

`CreatorEconomy.sentiment` has one value for each segment, from -100 to +100.

- Pack reviews, the start and the end of a callout, and a side in a feud change it.
- Each End Day takes 4% of each value.
- `sentimentDemand(_:)` is the only reader. It changes the demand for player packs and for online listings by 20% at
  most.
- The Trust screen and the Creator news screen show the values.

## Not built

- Seasonal pack events, the buyback offer, and the co-branded pack.
- The pack secondary market.
- Damage to a lent card.
- An appearance at the store of the player.
- All tests and sims of the plan. See the notes file for the list of checks that a later guardrail must make.
