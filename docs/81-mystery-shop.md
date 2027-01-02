# Online mystery boxes

The player buys mystery products at Buy > Online > Mystery boxes. All seller names are original. Code: `Model/MysteryShop.swift` and `Buy/MysteryShopViews.swift`.

The Odds Engine also runs the packs of influencers, the packs of the player, and the repacks of show vendors. [83-influencers-and-mystery-packs.md](83-influencers-and-mystery-packs.md) describes them.

## Sellers

| Seller | Boxes | Contents | Delivery |
|---|---|---|---|
| Rip Vault | $15, $40, $100, $300, $1,000 | One or two items: cards, slabs, a booster pack, or sealed | 3 days, or 5 days for the $1,000 pack |
| Sealed Crate | $30, $150, $900 | Loose packs or one sealed product | 3 days, or 5 days for the $900 box |
| The Anything Box | $20, $75, $300 | Raw cards, slabs, sealed product, packs, bulk, supplies | 3 days |
| Loot Bank | $100 | 5 booster packs, XY to Mega Evolution | 3 days |
| Loot Bank Reserve | $2,400 | 5 booster packs of any era | 5 days |
| Bonus Break | $130 | 3 new booster packs and 1 bonus pack | 3 days |

## Partner boxes

Companies from the sponsor list sell a box too ([79-sponsors.md](79-sponsors.md)). Each uses the shop ladder and 100
units: Booster Barn $60 (packs), Rip City Cards $120 (sealed and packs), Case Cracker Supply $250 (sealed),
CardHarbor $75 (raw and slabs), Slab Standard $90 (slabs), Gem Mint Express $50 (slabs), Flipside Market $25 (raw).

## Bank bags and Bonus Break

AJ asked for these on 2026-12-31, from the products of two real sellers. The names are original.

- **Bank bags.** Each bag holds 5 sealed booster packs. The $100 bag is worth $50 to $750. The $2,400 bag is worth
  $1,400 to $6,000. A run has 100 bags, and the odds are published.
- **Bonus Break.** 3 Scarlet & Violet or Mega Evolution packs, and 1 bonus pack. The color of the bonus pack is the
  tier: Green 66% (Sword & Shield), Red 20% (XY or Sun & Moon), Silver 10% (Black & White), Gold 4% (WOTC, Diamond &
  Pearl, Platinum, HeartGold & SoulSilver).
- These editions have no chase board.

## Print runs

Each box is one unit of a finite print run (`PackRun`, `Model/PackRun.swift`). The Odds Engine (`Model/OddsEngine.swift`) makes the draws from the tier counts of the run, without replacement. The same tier data gives the odds in the shop, the Odds sheet, and the expected value.

- A Rip Vault run and a Sealed Crate run have 100 units. An Anything Box run has 1,000 units.
- Each run is a numbered edition with its own chase board. [83-influencers-and-mystery-packs.md](83-influencers-and-mystery-packs.md) has the rules.
- Other buyers take units at End Day: 6% of a Rip Vault run, 4% of a Sealed Crate run, 3% of an Anything Box run.
- An edition closes when it sells out, or 364 days after it opened. The next edition opens at End Day if the player bought from the line before. If not, it opens the next time the player opens the shop.
- The prices never change.
- The seed of the run and its sold count fix the tier of each unit. A relaunch cannot change a unit.

## Published odds (Rip Vault and Sealed Crate)

The ladder is `Balance.mysteryLadder`. The counts are for one run of 100 units.

| Pull | Units | Chance | Value (multiple of the price) |
|---|---|---|---|
| Floor | 60 | 60% | 0.25 to 0.7 |
| Solid | 28 | 28% | 0.7 to 1.2 |
| Big hit | 10 | 10% | 1.2 to 3 |
| Grail | 2 | 2% | 4 to 10 |

The expected value is 0.90 of the price. The game selects only items whose market value is in the band of the tier. If no one item is in the band, the game combines items until the total is in the band. A line whose item pool cannot fill a tier does not open a run.

The Odds button of a box opens the Odds sheet (`Buy/OddsSheet.swift`): the counts, the odds as 1:N, the bands in money, the expected value, the units sold, and the state of the grails.

## The Anything Box

The shop shows no odds and no Odds button. The hidden ladder is `Balance.anythingLadder`. The tier value comes from the cards and the sealed items. Bulk and supplies are extra. A card or sealed item can be a fake, at the eBay rate.

## Rules

- The game makes the contents at purchase and writes the save immediately. A relaunch does not change them.
- Each box is a physical box that ships sealed. No seller buys a pull back.
- The price of a box is the cost basis of its cards and sealed product, split by market value. Bulk and supplies have no cost.
- If the item pool cannot fill the next unit on a day, the shop does not sell the box on that day and takes no money.

## Recap before the opening

AJ asked for this on 2027-01-01. While the pack is sealed, the opening screen lists what can be inside: a line about
the product, each published tier with its chance and value range, and the chase board of the edition. It never shows
the tier of the unit. A seller that publishes no tiers says so.

## Screenshot aid

`-route mystery` orders three boxes. `-mysteryopen` opens a box that arrived.

## Unopened packs in Inventory

The **Packs** chip of Inventory shows each mystery pack that the player owns and did not open (`Inventory/HeldPacks.swift`): boxes of the mystery shop, influencer packs, show packs, and sponsor packs. The packs that the player makes to sell stay in the Pack Studio.

- At a show, **Buy** saves the pack unopened. **Buy and open** opens it at the table.
- Each pack can get an opening video (`PackVideoBox`). A sponsor pack is filmed as it opens (**Open on camera**).
- Most mystery packs hold one item. About one in three holds two or three cards or packs (`Balance.mysteryMultiChance`). Each pool has its own cap.
- **Pack Roulette One Shot** ($20): one random booster pack in a mystery bag. Common 69%, Rare 25%, Epic 5%, Legendary 1% (`Balance.oneShotLadder`). The EV is 0.90 of the price.
- A sealed pull can open on the rip screen at once (**Open it now**).
- `Rip/MysteryOpening.swift` is the opening of every mystery pack.
