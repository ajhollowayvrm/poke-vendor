# Breaks

**Status: built.** Both sides: the player hosts breaks, and the player buys slots in other sellers' breaks
(`Model/Breaks.swift`, `Model/BreakBoard.swift`, `Stream/BreakViews.swift`, `Stream/BreakBoardView.swift`,
`Stream/BreakRipView.swift`). AJ decided this on 2026-12-24. It replaces the earlier rule that the game has no
livestream group breaks. Rip & Ship does not change: one buyer, one whole product
([06-social-media.md](06-social-media.md#rip--ship)).

## What a break is

A host puts up one sealed product with 2 packs or more. The product is carved into slots. Buyers buy slots before the
rip. The host rips the whole product live, and every card goes to the owner of the slot that it fell in.

There are two slot schemes:

- **Pack slots.** Each pack is a slot. The slot owner gets everything that the pack held.
- **Type slots.** One slot for each energy type of the product's sets, plus a Trainer slot. Every card of a type, hits
  included, goes to the owner of that type. Trainer cards, Basic Energy, and cards with no type go to the Trainer slot.
  Bulk follows its type. The types are Grass, Fire, Water, Lightning, Psychic, Fighting, Darkness, Metal, Fairy,
  Dragon, and Colorless. Only the types of the product's sets get a slot. Fairy is a type of the XY and Sun & Moon sets.

A promo card of a product goes with its pack slot (the first pack of its unit) or with its type.

A "hit" is the hit of the rip summary ([18-ripping.md](18-ripping.md#what-counts-as-a-hit)).

The energy types come from `Resources/card-types.json`. `tools/export/card_types.py` writes it from the TCGdex cache.

## Fair share

- **Pack slots:** the product market divided by the packs. One reference serves all packs.
- **Type slots:** the type's share of the expected pull value of the whole product, times the product market. The
  expected value comes from the card pools, the pull rates, the special packs, and the promos.

The game shows the reference next to each price.

## Hosting

**Unlock.** Breaks are a Whatnot sale. They open at follower tier 1. A Whatnot ban closes them. A closed Rip & Ship
access closes them too.

**Create.** The product must be in hand, not in a PC or a display case, and not a known fake. The player picks the
scheme, the price (one price for pack slots, a price for each type), and the rip day: now, or up to 14 days later.
Flat pricing across types is not offered.

### The fill model

Slots sell in daily ticks: one tick at the create, then one at each day rollover until the rip day.

- **Shoppers in one tick:** `(8 + 0.02 × followers) × production quality × (0.4 + authenticity) × 0.20`, and at least
  1.5. The part before 0.20 is the crowd that decides stream viewers.
- **Pack slots** are one pool. Each shopper looks at one open slot.
- **Type slots** fill one by one. Each open type gets one shopper at a chance of `shoppers ÷ slots`, at most 1.
- **Demand by price**, as a share of fair share, with straight lines between the points:

| Price | Chance that a shopper buys |
| --- | --- |
| 100% or less | 100% |
| 110% | 50% |
| 125% | 25% |
| 140% | 8% |
| under 145% | to 5% |
| 145% or more | stalled |

- **Stalled:** a tick sells nothing, or one slot at most. Only a contact at Trusted or better buys it, at a 25% chance
  in a tick, and only up to 155% of fair share.
- Half of the time a shopper is a repeat buyer from the contacts. A repeat buyer who did well last time takes up to 5%
  more price. One who did badly takes up to 5% less.

The player can lower the price of unsold slots at any time before the rip. Nothing reprices itself.

**Cancel.** Every buyer gets the full slot price back. Whatnot returns its commission. The processing fees of the
refunded slots are the host's cost. A break that was more than half sold also costs 0.02 authenticity.

**Postpone.** The sold slots stay sold. The first postpone is free. Each later one makes 10% of the sold slots' buyers
leave (at least one), and costs 0.01 authenticity. A break that the player does not rip on its day moves to the next
day at End Day, by the same rules.

A Whatnot ban that reaches past the rip day cancels the break, and every buyer gets the money back.

## Running it

The rip is its own stream. No other sale runs on it, and Rip & Ship orders never share it. The stream is 2 hours, or 3
hours when the packs need more: 3 minutes a pack, or 0.75 minutes a pack for a case.

With unsold slots, the player picks: postpone, or run it and keep the unsold slots.

The rip shows pack by pack, with each card sorted to its slot owner. Chat names the hits. A big hit is a clip: 3% of
the viewers become followers. There is no Palm it, and no opening verdict.

A resealed product shows on camera. Whatnot cancels every slot sale before it ships, and the host loses 0.05
authenticity. The junk stays with the host.

## Money and shipping

- Each slot sale lands in the ledger when it sells.
- The fees are those of Rip & Ship: the commission tier on the 28-day gross, and processing (2.9% of the price plus
  the $4.47 label of a mailer, plus $0.30) **for each slot order**.
- After the rip, each sold slot becomes one order in the ship queue. The deadline, the late act, the chargeback, and
  the strikes are those of Rip & Ship. All the late orders of one break give one strike and one hidden act.
- Shipping takes 10 minutes for each order (5 with the shipping station). The queue can ship the orders that fit in
  the day.
- A slot order takes its supplies from the stock when it ships: 1 bubble mailer, 1 team bag, and 1 penny sleeve and 1
  top loader for each hit. A hit at $100 or more takes a magnetic case in place of the top loader
  ([23-supplies.md](23-supplies.md#use)).
- A shipped order gives the repeat buyer 2 contact points, as every Rip & Ship order does.
- A slot worth 1.5 times its price or more gives a delighted buyer. Under half of the price, the buyer pays less next
  time. A slot with no hit is **skunked**: the summary names it.
- The cost of the product splits by fair share. The part of the sold slots leaves with the sales. The part of the unsold
  slots goes to the host's kept cards.

## The summary

The stream summary and the Breaks screen show the slots sold, the gross, the fees, the best slot, the worst slot, the
skunked slots, the followers, and the kept cards with their value. Kept cards are not sales.

## The board

The Social hub opens the break board. It holds up to 6 breaks of other sellers and refreshes each day.

- **Hosts:** 40% of new breaks come from an influencer of the roster. The rest come from 5 generic sellers
  (`BreakSeller.all`), each with its own price band.
- **Products:** booster boxes, Elite Trainer Boxes, and booster bundles from the catalog, 6 to 36 packs, $20 to $1,500
  market. 70% of the picks are in print.
- **Prices:** each slot has its own price, as a share of its own fair share. A generic seller has a band from 100% to
  145%. An influencer's band goes up with reach: 105%–120% (micro), 110%–125% (mid), 115%–135% (macro), 125%–150%
  (mega). A slot has an 8% chance of a price under fair share (85%–97%).
- **Rip day:** 1 to 4 days ahead. Other buyers take open slots as the days pass.
- **Reputation:** each host keeps its last 4 breaks: skunked slots, a generous run, or a resealed scandal.

### Buying in

The player picks slots and pays. The payment is one Wallet entry, as a product buy. Nothing buys a slot on its own.

### The rip and the results

At End Day after its day, a break rips with no player: the real pack generation of the product. The player's cards
arrive in Inventory 1 or 2 days after the rip day, with a results card: the host, the product, the cards with prices,
and "Cards $X vs slots $Y". It also names the top card of the rip when another slot took it. The slot cost spreads over
the player's hits by market.

### Risks

A generic seller or an influencer can run a resealed product (0.5% to 8%, by host). The hits are gone from the whole
rip. It surfaces at a 70% chance: the host record shows it, and for an influencer host another creator opens a callout
against them ([35-callouts.md](35-callouts.md)). There is no refund. No outcome is rigged.

## Out of scope for v1

Letter slots, hit drafts, random slot assignment, mixer breaks, co-hosted breaks, breaks at a show table or in the
player's store, and staff who run a break.
