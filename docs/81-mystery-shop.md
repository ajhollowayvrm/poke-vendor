# Online mystery boxes

The player buys mystery products at Buy > Online > Mystery boxes. All seller names are original. Code: `Model/MysteryShop.swift` and `Buy/MysteryShopViews.swift`.

## Sellers

| Seller | Boxes | Contents | Delivery |
|---|---|---|---|
| Rip Vault | $15, $40, $100, $300, $1,000 | One card or slab | The player sees the pull immediately |
| Sealed Crate | $30, $150, $900 | Loose packs or one sealed product | 3 days, or 5 days for the $900 box |
| The Anything Box | $20, $75, $300 | Raw cards, slabs, sealed product, packs, bulk, supplies | 3 days |

## Published odds (Rip Vault and Sealed Crate)

| Pull | Chance | Value (multiple of the price) |
|---|---|---|
| Floor | 60% | 0.25 to 0.7 |
| Solid | 28% | 0.7 to 1.2 |
| Big hit | 10% | 1.2 to 3 |
| Grail | 2% | 4 to 10 |

The expected value is approximately 0.89 of the price. The game picks real items near the rolled value. In a measurement on 2026-12-23, 94% to 100% of pulls of each box were in their band (with a 15% tolerance).

## The Anything Box

The shop shows no odds. The hidden bands are in `Balance.anythingBands`. A card or sealed item can be a fake, at the eBay rate.

## Rules

- The game rolls the contents at purchase. A relaunch does not change them.
- Rip Vault pays 85% of the market value to buy a pull back. A kept card arrives in 3 days.
- The price of a box is the cost basis of its cards and sealed product, split by market value. Bulk and supplies have no cost.

## Screenshot aid

`-route mystery` orders three boxes. `-mysteryopen` opens the Rip Vault pull.
