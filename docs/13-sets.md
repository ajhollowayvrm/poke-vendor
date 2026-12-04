# Sets

An index, not a knowledge base — each set's own quirks live in its own
file under `docs/sets/`, not here. This mirrors how
[00-overview.md](00-overview.md) indexes the whole doc folder, scoped
down to just sets.

## Why one file per set

This is the same scaling reasoning behind splitting
[09-upgrades.md](09-upgrades.md) from [10-grading.md](10-grading.md),
just at much bigger scale — there are roughly 150-180 official sets,
so a single combined doc would eventually be unmanageable. One file
per set keeps each set's data independently readable and editable
without touching the others.

## What goes in a set file

Primarily **pull rates** — see
[12-acquiring-product.md](12-acquiring-product.md) for why this is
real, researched-once data rather than a live pull: pack structure for
an already-printed set is fixed historical fact, not something that
drifts like a market price. A set file should cover:

- Pack slot structure (rarity breakdown per pack).
- Rare/holo slot odds, and confidence level for each figure (Wizards
  of the Coast and The Pokemon Company have rarely published exact
  odds, so most of this is community-derived).
- Box and case structure (packs per box, boxes per case), and whether
  collation is fixed or variable.
- Pack order: the order the cards come out of a pack, and where the
  hit sits. The default is that the hit is one of the last three cards.
  The set file records every exception, because the rip screen follows
  it (see [18-ripping.md](18-ripping.md#where-the-hit-sits)).
- Card list: every card in the set, with its number, name, category,
  rarity, and variants. The source is the TCGdex API. A set that TCGdex
  does not have uses the Bulbapedia set list.
- Slot map: how the game builds one pack from the card list. Each row
  is one outcome of one slot, with the exact TCGdex rarity and variant,
  a card filter, and the odds in the slot. Check it with
  `python3 tools/slotmap/validate.py <set>`. See
  [sets/black-bolt.md](sets/black-bolt.md#slot-map) and
  [sets/base-set.md](sets/base-set.md#slot-map) for the format.
- Rarity list: every rarity, variant, and subset in the set, for
  example the Poké Ball pattern, in order of pull odds from the most
  common to the rarest. The stop rule menu
  on the rip screen shows this list (see
  [18-ripping.md](18-ripping.md#the-stop-rule)).
- Anything else set-specific that comes up: print-run notes, known
  errors, special mechanics unique to that set.

## Era files

Each era file holds the pack template that the sets of that era share:
the slot structure, the pack order, and the rarity system. A set file
records only its set data and its exceptions to the template.

## Sets in the game

The game has 133 English sets: every English booster expansion from
Base Set to the current Mega Evolution sets (Delta Reign and 30th
Celebration included), plus the McDonald's Collection 2021 and 2022. `tools/export/rip_set.py` exports each set
file to `app/PokeVendor/Resources/Sets/`, `tools/export/set_index.py`
writes the list of sets, and `tools/export/catalog.py` writes 1,853
sealed products from them.

- **Prices:** PPT's sealed price first. When PPT has none, the TCGCSV
  market price of the product.
- **Guessed pack mixes (406 products):** when a product's contents name
  no set, or only a series ("four XY Series booster packs"), the
  catalog guesses the mix and marks it with `mixGuess`. The rules, in
  order: a product in a set's own TCGplayer group holds that set's
  packs. A product whose name holds a set name, for example "Darkness
  Ablaze 3 Pack Blister", holds packs of that set. Else the packs come
  from the 4 newest sets of the named series (or of any series) that
  were out at the product's release. The same product always gives the
  same guess. Real products like these hold assorted packs.
- **Still out of the catalog (482):** 287 have no price anywhere, 132
  have no mix and no release date to guess from, 30 have no pack
  count, 21 are 1st Edition or Shadowless (the set files use Unlimited
  prints), and 12 are Prize Packs or decks.
- Amazon does not sell store exclusives (Pokémon Center and warehouse
  club product).
- **Lists of sealed product show by set.** Each set gets a title (the
  set name, its series, and its year) with a divider under it, and the
  newest set comes first. The sort order that the player picks holds
  inside each set. This is true in the Inventory Sealed tab, the online
  stores, the local shop shelves, a show vendor's Sealed section
  (mystery packs come first, under their own title), and the show's
  table setup (singles and slabs first, then sealed by set). A product
  shows under its home set: the first set of its pack mix.
- **Each group folds.** A tap on a set's title folds or unfolds its
  items, and the chevron turns. Each list keeps its own folds between
  visits (on the player's device only): the Inventory, the online
  stores, the shop shelves, and the card show. The "Mystery packs" and
  "Singles and slabs" titles fold too.
  `set-index.json` holds each set's release date for the order.

- The game groups the sets by era. **Vintage** is the Wizards of the
  Coast and e-Card eras. **Older** is EX through Sword & Shield.
  **Modern** is Scarlet & Violet and Mega Evolution. Card show tables,
  traders, sellers, eBay singles, and game shop display cases draw from
  these groups.
- Only Scarlet & Violet and Mega Evolution product is in print, so only
  it sells at retail.
- An EX-era count of "4 or 5" commons is a conflict between sources.
  The export uses 5 commons and 2 uncommons (see
  [sets/eras/ex.md](sets/eras/ex.md#conflicts-in-the-template)).
- **Not in the game yet:** the Prize Pack Series and Trick or Trade
  2022 (their cards have no prices in the data), and the POP Series
  (its set file puts nine POP packs in one pack, so it needs a set file
  for each POP pack).
- 12 older sets have no sealed product in the catalog, and no loose
  pack price. Their cards still show up as singles.

## 1st Edition and Unlimited

Nine WOTC sets have a 1st Edition print run and an Unlimited print run:
Jungle, Fossil, Team Rocket, Gym Heroes, Gym Challenge, Neo Genesis,
Neo Discovery, Neo Revelation, and Neo Destiny. A pack holds one run.

- **Two set files.** `<set>.json` holds the Unlimited run.
  `<set>-1st-edition.json` holds the 1st Edition run, with the 1st
  Edition prices and the 1st Edition pack (`tools/export/rip_set.py
  --first <set>`). The 1st Edition set is a set of its own in the game,
  for example "Jungle 1st Edition", with its own master set.
- **Products.** The catalog sells the Unlimited packs and boxes from the
  Unlimited file, and the 1st Edition packs and boxes from the 1st
  Edition file. Shadowless Base Set product stays out.
- **Images.** TCGplayer, pokemontcg.io, TCGdex, and pkmncards all show
  the 1st Edition scan for these sets. `tools/images/destamp.py` finds
  the stamp on each scan and inpaints it, and keeps a small patch of
  each image in `Resources/destamp.json` (about 1.8 MB for 836 images).
  An Unlimited print with a patch has "#destamp" on its image URL, and
  the app lays the patch over the stamp when it loads the image. A 1st
  Edition print keeps the stamp. A card from an older save gets the
  patched image when the save loads.
- **In the wild.** Vendors, sellers, and collections draw a card from
  the Unlimited set. 15% of the time it is 1st Edition instead, because
  the 1st Edition run was far smaller.
- **Graded prices.** The eBay sales of a card mix the two runs. PPT
  also lists the sales of each printing (`salesByPrinting`), but often
  for one printing only, usually Unlimited. A listed printing gets its
  own sales. The other printing gets the other sales: all the sales
  minus the listed sales, as a count and a total value for each grade.
  The two lists do not always cover the same days. Thus a grade gets
  no price when the average of the other sales is outside the lowest
  and the highest sale. A 1st Edition slab sells for a median of about
  1.6x the Unlimited slab.
- **Order of the runs.** The 1st Edition run was far smaller, so a 1st
  Edition price is at least the Unlimited price of the same print, at
  the same grade and at each lower grade of the same company.
  `rip_set.py` removes a real price that breaks this order: of the two
  prices, the price with fewer sales goes (on a tie, the 1st Edition
  price). A 1st Edition raw price below the Unlimited raw price goes
  too. Then `fill_graded.py` fills the gaps, raises a 1st Edition
  estimate to the Unlimited price, and lowers an Unlimited estimate to
  the 1st Edition price. Real prices and the ladder rules win, so about
  170 of 40,080 graded prices stay a little below Unlimited.

## Error prints

An error card (Blaine's Charizard with the wrong Energy symbol, a Jungle holo with no expansion symbol) is an error
print. The research is in `tools/export/errors.json` (28 entries, with the sources and the premium of each). The file
`tools/export/add_errors.py` adds each error print to the `errors` list of its set file. Run it after `rip_set.py`,
`catalog.py`, and `fill_graded.py`, because the ladder of an error print comes from the filled ladder of its normal
print. The script is idempotent.

- **An error print is not in `prints`.** The slot map indexes, the master set count, and the vendor pools never see it.
  A saved card keeps its set, number, name, and variant, so an old save loads the same print as before.
- **The price.** The raw price is the normal price × the premium. Each grade is the normal grade price × the premium of
  that grade (or the raw premium). The ladder rises with the grade, and a 10 is above its 9. An estimated entry shows "est.".
- **Where the player meets it.** `PackBuilder` swaps an error print in for its normal print at the pull share
  (`ErrorPrints.swapped`). Vendors, lots, hunting stock, and private sellers use the same swap. A dealer, a game shop, and an
  online store price it at the error price. A collector, a garage sale, an estate sale, a thrift store, and a private
  seller price it as the normal print.
- **Hidden until seen.** Lists and buy screens show the normal variant. The card detail says "Something looks different"
  after one day of ownership, or at once with the Error card guide ($40, docs/09-upgrades.md).
- **Blaine's Charizard and Fossil Zapdos.** The common print is the error. The game keeps the normal print and its key,
  and the print shows the error name (`errorName`). The corrected print is the rare print (90% error, 10% corrected for Blaine's
  Charizard, and 70% and 30% for Zapdos).
- **Dark Dragonite.** The error print takes the place of Dark Vaporeon on the uncommon sheet (2%), not a Dark Dragonite pull.

## Sets done so far

142 set files: 133 in 11 eras, and 9 Play! Pokémon Prize Pack series. Every English
set with booster packs has a file.

- **Wizards of the Coast (1999–2002)** —
  [eras/wizards-of-the-coast.md](sets/eras/wizards-of-the-coast.md):
  [Base Set](sets/base-set.md), [Jungle](sets/jungle.md),
  [Fossil](sets/fossil.md), [Base Set 2](sets/base-set-2.md),
  [Team Rocket](sets/team-rocket.md), [Gym Heroes](sets/gym-heroes.md),
  [Gym Challenge](sets/gym-challenge.md), [Neo Genesis](sets/neo-genesis.md),
  [Neo Discovery](sets/neo-discovery.md),
  [Neo Revelation](sets/neo-revelation.md),
  [Neo Destiny](sets/neo-destiny.md),
  [Southern Islands](sets/southern-islands.md).
- **e-Card (2002–2003)** — [eras/e-card.md](sets/eras/e-card.md):
  [Legendary Collection](sets/legendary-collection.md),
  [Expedition Base Set](sets/expedition-base-set.md),
  [Aquapolis](sets/aquapolis.md), [Skyridge](sets/skyridge.md).
- **EX (2003–2007)** — [eras/ex.md](sets/eras/ex.md):
  [EX Ruby & Sapphire](sets/ruby-sapphire.md),
  [EX Sandstorm](sets/sandstorm.md), [EX Dragon](sets/dragon.md),
  [EX Team Magma vs Team Aqua](sets/team-magma-vs-team-aqua.md),
  [EX Hidden Legends](sets/hidden-legends.md),
  [EX FireRed & LeafGreen](sets/firered-leafgreen.md),
  [EX Team Rocket Returns](sets/team-rocket-returns.md),
  [EX Deoxys](sets/deoxys.md), [EX Emerald](sets/emerald.md),
  [EX Unseen Forces](sets/unseen-forces.md),
  [EX Delta Species](sets/delta-species.md),
  [EX Legend Maker](sets/legend-maker.md),
  [EX Holon Phantoms](sets/holon-phantoms.md),
  [EX Crystal Guardians](sets/crystal-guardians.md),
  [EX Dragon Frontiers](sets/dragon-frontiers.md),
  [EX Power Keepers](sets/power-keepers.md). POP Series 1–5 are EX era
  promotional sets; they are in [POP Series 1–9](sets/pop-series.md).
- **Diamond & Pearl and Platinum (2007–2009)** —
  [eras/diamond-pearl-platinum.md](sets/eras/diamond-pearl-platinum.md):
  [Diamond & Pearl](sets/diamond-and-pearl.md),
  [Mysterious Treasures](sets/mysterious-treasures.md),
  [Secret Wonders](sets/secret-wonders.md),
  [Great Encounters](sets/great-encounters.md),
  [Majestic Dawn](sets/majestic-dawn.md),
  [Legends Awakened](sets/legends-awakened.md),
  [Stormfront](sets/stormfront.md), [Platinum](sets/platinum.md),
  [Rising Rivals](sets/rising-rivals.md),
  [Supreme Victors](sets/supreme-victors.md), [Arceus](sets/arceus.md),
  [POP Series 1–9](sets/pop-series.md).
- **HeartGold & SoulSilver (2010–2011)** —
  [eras/heartgold-soulsilver.md](sets/eras/heartgold-soulsilver.md):
  [HeartGold & SoulSilver](sets/heartgold-soulsilver.md),
  [Unleashed](sets/unleashed.md), [Undaunted](sets/undaunted.md),
  [Triumphant](sets/triumphant.md),
  [Call of Legends](sets/call-of-legends.md).
- **Black & White (2011–2013)** —
  [eras/black-white.md](sets/eras/black-white.md):
  [Black & White](sets/black-white.md),
  [Emerging Powers](sets/emerging-powers.md),
  [Noble Victories](sets/noble-victories.md),
  [Next Destinies](sets/next-destinies.md),
  [Dark Explorers](sets/dark-explorers.md),
  [Dragons Exalted](sets/dragons-exalted.md),
  [Dragon Vault](sets/dragon-vault.md),
  [Boundaries Crossed](sets/boundaries-crossed.md),
  [Plasma Storm](sets/plasma-storm.md),
  [Plasma Freeze](sets/plasma-freeze.md),
  [Plasma Blast](sets/plasma-blast.md),
  [Legendary Treasures](sets/legendary-treasures.md).
- **XY (2014–2016)** — [eras/xy.md](sets/eras/xy.md):
  [XY](sets/xy.md), [Flashfire](sets/flashfire.md),
  [Furious Fists](sets/furious-fists.md),
  [Phantom Forces](sets/phantom-forces.md),
  [Primal Clash](sets/primal-clash.md),
  [Double Crisis](sets/double-crisis.md),
  [Roaring Skies](sets/roaring-skies.md),
  [Ancient Origins](sets/ancient-origins.md),
  [BREAKthrough](sets/breakthrough.md), [BREAKpoint](sets/breakpoint.md),
  [Generations](sets/generations.md),
  [Fates Collide](sets/fates-collide.md),
  [Steam Siege](sets/steam-siege.md), [Evolutions](sets/evolutions.md).
- **Sun & Moon (2017–2019)** — [eras/sun-moon.md](sets/eras/sun-moon.md):
  [Sun & Moon](sets/sun-moon.md),
  [Guardians Rising](sets/guardians-rising.md),
  [Burning Shadows](sets/burning-shadows.md),
  [Shining Legends](sets/shining-legends.md),
  [Crimson Invasion](sets/crimson-invasion.md),
  [Ultra Prism](sets/ultra-prism.md),
  [Forbidden Light](sets/forbidden-light.md),
  [Celestial Storm](sets/celestial-storm.md),
  [Dragon Majesty](sets/dragon-majesty.md),
  [Lost Thunder](sets/lost-thunder.md), [Team Up](sets/team-up.md),
  [Detective Pikachu](sets/detective-pikachu.md),
  [Unbroken Bonds](sets/unbroken-bonds.md),
  [Unified Minds](sets/unified-minds.md),
  [Hidden Fates](sets/hidden-fates.md),
  [Cosmic Eclipse](sets/cosmic-eclipse.md).
- **Sword & Shield (2020–2023)** —
  [eras/sword-shield.md](sets/eras/sword-shield.md):
  [Sword & Shield](sets/sword-shield.md),
  [Rebel Clash](sets/rebel-clash.md),
  [Darkness Ablaze](sets/darkness-ablaze.md),
  [Champion's Path](sets/champions-path.md),
  [Vivid Voltage](sets/vivid-voltage.md),
  [Shining Fates](sets/shining-fates.md),
  [Battle Styles](sets/battle-styles.md),
  [Chilling Reign](sets/chilling-reign.md),
  [Evolving Skies](sets/evolving-skies.md),
  [Celebrations](sets/celebrations.md),
  [Fusion Strike](sets/fusion-strike.md),
  [Brilliant Stars](sets/brilliant-stars.md),
  [Astral Radiance](sets/astral-radiance.md),
  [Pokémon GO](sets/pokemon-go.md), [Lost Origin](sets/lost-origin.md),
  [Silver Tempest](sets/silver-tempest.md),
  [Crown Zenith](sets/crown-zenith.md),
  [McDonald's Collection 2021](sets/mcdonalds-collection-2021.md),
  [McDonald's Collection 2022](sets/mcdonalds-collection-2022.md),
  [Trick or Trade 2022](sets/trick-or-trade-2022.md).
- **Scarlet & Violet (2023–2025)** —
  [eras/scarlet-violet.md](sets/eras/scarlet-violet.md):
  [Scarlet & Violet](sets/scarlet-violet.md),
  [Paldea Evolved](sets/paldea-evolved.md),
  [Obsidian Flames](sets/obsidian-flames.md), [151](sets/151.md),
  [Paradox Rift](sets/paradox-rift.md),
  [Paldean Fates](sets/paldean-fates.md),
  [Temporal Forces](sets/temporal-forces.md),
  [Twilight Masquerade](sets/twilight-masquerade.md),
  [Shrouded Fable](sets/shrouded-fable.md),
  [Stellar Crown](sets/stellar-crown.md),
  [Surging Sparks](sets/surging-sparks.md),
  [Prismatic Evolutions](sets/prismatic-evolutions.md),
  [Journey Together](sets/journey-together.md),
  [Destined Rivals](sets/destined-rivals.md),
  [Black Bolt](sets/black-bolt.md), [White Flare](sets/white-flare.md).
- **Mega Evolution (2025–2026)** —
  [eras/mega-evolution.md](sets/eras/mega-evolution.md):
  [Mega Evolution](sets/mega-evolution.md),
  [Phantasmal Flames](sets/phantasmal-flames.md),
  [Ascended Heroes](sets/ascended-heroes.md),
  [Perfect Order](sets/perfect-order.md),
  [Chaos Rising](sets/chaos-rising.md), [Pitch Black](sets/pitch-black.md),
  [30th Celebration](sets/30th-celebration.md),
  [Delta Reign](sets/delta-reign.md).
- **Play! Pokémon Prize Packs (2022–2026)** — no era file. Each pack holds 6
  stamped reprints; no source gives slots or odds: [Series One](sets/prize-pack-series-one.md), [Series Two](sets/prize-pack-series-two.md), [Series Three](sets/prize-pack-series-three.md), [Series Four](sets/prize-pack-series-four.md), [Series Five](sets/prize-pack-series-five.md), [Series Six](sets/prize-pack-series-six.md), [Series Seven](sets/prize-pack-series-seven.md), [Series Eight](sets/prize-pack-series-eight.md), [Series Nine](sets/prize-pack-series-nine.md).

## Open topics

- Slot maps: every set file has one, and each passes
  `python3 tools/slotmap/validate.py`. Each row links the exact TCGdex
  rarity and variant to a rarity list entry, so the rarity name map is
  done. Still open:
  - Outcomes with no odds (`—`): 123 outcomes in 44 sets. The era
    fallback fills them (see
    [18-ripping.md](18-ripping.md#missing-odds)): 60 by era medians
    and 63 by card counts. Each era file has a **Fallback odds** table.
    A value from the fallback is an estimate, not a sourced figure.
  - Splits by card number that no source confirms, and other
    assumptions. Each set file lists them in Open topics, in bullets
    that start with **Slot map:**.
- Rarity lists (see [18-ripping.md](18-ripping.md#the-stop-rule)): every
  set file has one. Each set file records, in its own Open
  topics, the entries with no odds and each choice about the order.
  A new set file must also get a rarity list.
- At least six of the eleven eras do not put the hit in the last three
  cards: Wizards of the Coast, Diamond & Pearl and Platinum,
  HeartGold & SoulSilver, Black & White, XY, and Sword & Shield. Decide
  if the rip screen uses the real order or the pack-trick order (see
  [18-ripping.md](18-ripping.md#where-the-hit-sits)).
