# PokeVendor — Concept Reference

Status: every system in this folder is built in `app/`. This folder is
the design record, and each doc says what the code does now. The numbers
are starting values for balancing. See
[07-platform-and-scope.md](07-platform-and-scope.md#build-status) for
the list.

Private build. Full real Pokemon branding, for now. Not for public release in its
current form — see [07-platform-and-scope.md](07-platform-and-scope.md) for the
IP note.

## What this game is

You start as a solo Pokemon card trader, before any storefront. You build up
through sourcing, flipping, content creation, and arbitrage, using all of them
together. "Making it" is a personal feeling, not a fixed win screen — the game
tracks four separate currencies, and any one of them can be your route there.

## Docs in this folder

- [01-premise-and-loop.md](01-premise-and-loop.md) — starting point, what "making it" means, the day/time-tick structure, free actions vs. time-cost actions vs. multi-day shows, planning vs. surprises, variance and busts.
- [02-playstyles.md](02-playstyles.md) — the four archetypes (Sourcer, Flipper, Creator, Grinder), fully combinable, no path locking.
- [03-currencies.md](03-currencies.md) — cash, followers, reputation, collection value. Independent, connected only through what they unlock.
- [04-reputation-and-followers-unlocks.md](04-reputation-and-followers-unlocks.md) — what each currency actually gates: reputation = exclusivity/quality, followers = scale/speed. Five tiers each, with unlocks assigned per tier.
- [05-pricing-and-market.md](05-pricing-and-market.md) — realistic pricing model, real cards/sets/sealed product, prototype-first then scale up.
- [06-social-media.md](06-social-media.md) — the unified social media system: posts vs. live streams, virality, burnout, backlash, sponsorships, follower decay.
- [07-platform-and-scope.md](07-platform-and-scope.md) — iOS/Swift, private build status, the Pokemon IP consideration.
- [08-ui-direction.md](08-ui-direction.md) — visual direction, the home hub as the density ceiling and info+launch screen, confirmed tap targets, the Wallet / cash ledger destination screen, and the buy screen decisions.
- [09-upgrades.md](09-upgrades.md) — the upgrades system in general; will eventually cover every system in the game.
- [10-grading.md](10-grading.md) — the four subgrades (centering, corners, edges, surface), eyeball vs. paid vs. upgrade reveals, grading companies (PSA/BGS/CGC), grader variance. Fees/turnaround/prices are pulled live, not hardcoded — see the doc's "Data source" section.
- [11-card-archetypes-and-scaling.md](11-card-archetypes-and-scaling.md) — fallback-only mechanism for gem rate and grade-based price multipliers on cards not yet covered by real data, using a small set of per-card tags (era, finish, distribution, demand tier).
- [12-acquiring-product.md](12-acquiring-product.md) — how sealed product is acquired: five online storefronts (Pokemon Center timed drops, Amazon, Hyped Reseller, eBay, and Facebook Marketplace), camping as a time-cost event on the home hub, local store runs (big retail with vendor days and purchase limits, and the local game shop), the Walmart drawing and the Target.com drop, two wholesale tiers, sealed cases, the gray plug, reputation-gated case splits, collector items such as UPCs and SPCs, and the rip-or-hold decision from Inventory.
- [13-sets.md](13-sets.md) — index of per-set doc files under `docs/sets/`, one file per set, covering pull rates and any other set-specific quirks.
- [sets/base-set.md](sets/base-set.md) — Base Set (1999): researched real pull-rate structure (pack slots, holo odds, box/case collation, 1st Edition vs. Unlimited), the first set file.
- [14-counterfeit-risk.md](14-counterfeit-risk.md) — fake singles and resealed sealed product: which channels carry the risk, the eyeball/paid/upgrade detection pattern reused from grading, fake quality tiers, and consequences (loss, or a scam accusation if resold unknowingly).
- [15-selling.md](15-selling.md) — the selling channels: TCGPlayer (price ladder), eBay, Facebook Marketplace, Whatnot live auctions, the auction houses (Goldin, Heritage, Fanatics Collect), social media, the local game shop (buylist, bulk for store credit, consignment), and local meets. Card shows have their own doc.
- [16-time-and-day.md](16-time-and-day.md) — time in hours on a clock: 16 waking hours (7 AM–11 PM), the End Day button, travel included in each action, starting hour values, game days (End Day moves grading and every other wait forward by 1 day), the weekday day job (weekly pay, a four-job ladder, sick days and time off booked in advance, a dice roll to get hired), rent ($1,200 every 4 weeks, with a 3-day warning; miss it and the game is over), and the late-night choice (start tired, or sleep in).
- [17-calendar-and-events.md](17-calendar-and-events.md) — the weekly calendar: recurring entries (work shift, Friday paycheck, league night, fixed weekly meets), posted entries 2–3 days ahead (garage sales, estate sales, store restock days) where early arrival gets the best cards, scheduled entries (card shows, rent), surprise entries (Pokemon Center drops, store run stock, alert-banner events), and the fixed set list with no new releases.
- [18-ripping.md](18-ripping.md) — the rip screen: a rip queue of any products as one rip, three modes (Normal, Fast, Sift), a stop rule of a dollar amount or per-set rarities, the animated pack trick, the pile of seen cards, running pack and rip totals, and the summary.
- [19-prototype-values.md](19-prototype-values.md) — the starting values for everything the design leaves to balancing.
- [20-card-shows.md](20-card-shows.md) — card shows on the calendar: booking a table, setting up, live buyers who haggle and trade, walking the floor, the grading booth, and the summary.
- [21-relationships-and-reputation.md](21-relationships-and-reputation.md) — contacts (game shops, recurring show vendors, regulars, and strangers who become contacts), relationship levels, saved items, the want list, fair dealing, and the reputation tiers.
- [22-own-store.md](22-own-store.md) — the player's own card store: the requirements to sign a lease, three locations, the build-out and the grand opening, stock and one shelf price, the clerk and working the counter, open days, fixtures, the Friday tournament, shoplifting, wholesale for a store, store rent, eviction, and closing the store.
- [23-supplies.md](23-supplies.md) — supplies and accessories: the Supplies storefront (penny sleeves, top loaders, team bags, card savers, mailers, magnetic cases), what a shipped sale, a grading submission, and a show table use, the rush price when the stock is empty, and the accessory shelf of the player's own store.
- [24-theft-and-insurance.md](24-theft-and-insurance.md) — theft at a card show, a stolen bag from the car, water damage at home, the locked case, dehumidifier, and fire safe upgrades, and collection insurance (premium every 4 weeks, deductible, payouts in the Wallet ledger).
- [25-payment-methods.md](25-payment-methods.md) — payment methods on face-to-face sales: cash, card (the card reader upgrade and its fee), and Venmo or PayPal Goods and Services against Friends and Family. The payment policy, fees in the Wallet, fake screenshots, and chargebacks.
- [26-taxes.md](26-taxes.md) — sales tax at the store and the show table, the seller's permit, estimated income tax every 13 weeks, the 1099-K note, and the tax box in the Wallet.
- [05-pricing-and-market.md](05-pricing-and-market.md#the-moving-market) — the moving market: price waves, market news, and sealed appreciation.
- [27-debt-and-loans.md](27-debt-and-loans.md) — the credit score, personal and business loans, the line of credit and overdraft protection, payday loans, the pawn shop, missed payments, collections and wage garnishment, and how interest counts for income tax.
- [28-messages-and-encounters.md](28-messages-and-encounters.md) — notoriety, direct messages about cards, encounters at game shop stops, and the bulk buyer and sealed buyer opportunities.
- [29-packing-and-crowds.md](29-packing-and-crowds.md) — what to bring to a table: three carry bins and their upgrades, setup time, the crowd at each show and meet (who comes, their budgets, the trade share), buyers who find nothing and leave, and regulars who pass on stale stock.
- [30-haggling-and-deal-reputation.md](30-haggling-and-deal-reputation.md) — the fair band for counters, trades by valuation, tells, reputation from each deal with a daily cap, deal stories that can go viral, offer trade instead of cash, final offers, picking the trader's cards, and bundles.
- [31-vending-machines.md](31-vending-machines.md) — vending machines: hosts, stock and prices, the cash box and card reader, jams, break-ins, neglect, and the parts for each machine.
- [33-collections.md](33-collections.md) — whole collections at the table and the store counter (all of it or cherry-picked, for cash, store credit, or a trade), grading advice with the choice to lie and buy, and blind eBay collection lots.
- [34-flippers-and-retail-limits.md](34-flippers-and-retail-limits.md) — how big stores release hot sealed product: vendor days and batches, purchase limits and the strictness ladder, scalper heat and store bans, rival flippers, flipper pressure and the flipper dump, the Walmart drawing and the Target.com drop, the checkout bot, restock alerts, the warehouse club, official card machines, shows that ban in-print sealed, the opened-at-MSRP offer, and price gouging.
- [35-callouts.md](35-callouts.md) — the hidden log of shady acts and its 14 kinds, discovery, public callouts and heat, the four replies, rival callouts and credibility, receipts, player callouts, the record, the kid gift, sponsors, and gouge.
- [43-hunting-places.md](43-hunting-places.md) — thrift stores, the antique mall, and the pawn shop: the weekly stock, the visit, and the hidden quality that the player learns.
- [44-rented-space.md](44-rented-space.md) — a rented showcase at a game shop or a booth at the antique mall: rent, the host cut, sales, theft, and restocking at the place.
- [45-seller-levels.md](45-seller-levels.md) — seller levels on eBay and TCGplayer from 90 days of sales, problems, and late shipments.
- [46-flea-market.md](46-flea-market.md) — the weekend flea market: a table or a walk-in, a casual crowd, and sellers with old cards.
- [47-deals-at-work.md](47-deals-at-work.md) — coworkers who buy, sell, and trade, and the boss's warnings.
- [48-business-name.md](48-business-name.md) — the business name and business cards.
- [49-delivery-side-job.md](49-delivery-side-job.md) — the delivery app: shifts, drops on the town map, pay, and gas.
- [59-wheel-challenges.md](59-wheel-challenges.md) — challenge rules (rarity floor, promos, pulls only), the Pokémon master set, the wheel mode (the target and the pack count, Rip till you hit), sourcing the packs, the giveaway pile, and the quality and values tables.
- [55-quotes.md](55-quotes.md) — uncertain prices: the quote, its spread and lag, the comps subscription, and the lookup.
- [83-influencers-and-mystery-packs.md](83-influencers-and-mystery-packs.md) — the 24 influencers and their perks, collabs and favors, the reputation aura, the Odds Engine and its print runs, influencer pack drops, the packs of the player with escrowed items and the Trust Score, influencer callouts with rumors, the ambient loop, and audience sentiment.

## Open topics

- Balancing. Every number in the design is a starting value. The code
  keeps them in `Balance` extensions, one per system, and
  [19-prototype-values.md](19-prototype-values.md) lists them. Playtesting
  sets them.
- The archetype-formula coefficients (see [11-card-archetypes-and-scaling.md](11-card-archetypes-and-scaling.md#open-topics)).
- PokemonPriceTracker data-pull cadence: one-time pull vs. periodic re-pulls.
- Sets: all 131 English booster sets are in the game (see [13-sets.md](13-sets.md#sets-in-the-game)). Open: the Prize Pack Series, Trick or Trade 2022, and the POP Series, and the 1st Edition images in the Wizards of the Coast sets.
- Base Set's own two remaining question marks: the common/energy split, and whether the 16 rares are equally weighted (see [sets/base-set.md](sets/base-set.md#open-topics)).
