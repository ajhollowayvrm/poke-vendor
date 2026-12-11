# 63. Store ties: the store and the other systems

**Status: built (2026-12-11).** AJ asked on 2026-12-11: "make sure owning your own store interacts with the rest of the
systems in the game correctly." AJ chose each feature below. The numbers are starting values for balancing.

Code: `Model/CardStore.swift` (stock from the unit), `Model/StoreContacts.swift`, `Model/StoreAttention.swift`,
`Model/Showcase.swift` and `Model/StoreLoans.swift` (the store showcase at a show), `Model/ShopTies.swift`,
`Buy/ShopTiesViews.swift`. Tests: `storage`, `storeContacts`, `storeAttention`, `storeCaseAtShow`, `shopTies`, and
`rentals` in `Hub/GameTests.swift`.

## The rule

A store adds to the other systems. It never takes a feature away. Where a system had a "no store" rule, the store now
changes the terms (a higher level), not the access.

## Part 1. Stock the store from the storage unit

- The Stock the shelves sheet lists the items in the unit (no online listing, not on hold), tagged IN STORAGE. The
  Inventory "To store" tile takes them too. On a visit day, the unit list on the Storage screen has a "To store" button.
- A pick from the unit needs a visit to the unit today. Without one, "Put in the store" makes the visit first: the drive
  and 15 minutes (`visitStorage`). The visit counts as the day's visit, so sold orders ship.
- With no time left for a visit, the items stay in the unit, and the sheet says why.
- Home items go in as before, with no trip. See [37-storage.md](37-storage.md).

## Part 2. Contacts

| Feature | Rule |
| --- | --- |
| **Shelf wants** | A book contact's want that matches a store item gets an End Day alert. The contact comes in 1 to 3 days later and buys it at the shelf price, up to 130% of market. The want fills (+4 at 115% or less), and the deal counts. Over 130%, the contact passes once, and that want gets no new alert |
| **Clerk-day drop-ins** | On a store day with no counter, each book contact at Regular and up drops by with the book visit chance (50%). A drop-in resets the quiet clock |
| **Counter check-in** | A book contact at the store counter counts as a check-in (the quiet clock) |
| **Introduction luck** | A store adds 1% to the weekly introduction chance of a Trusted or Friend contact, 2% at Local favorite, 3% at Destination store |

- A want on the shelf shows "(on your shelf, coming in)" on the contact card.
- `ContactWant.shelfItem`, `comeDay`, and `shelfPassed` are optional. An older save loads.

## Part 3. Attention

| Feature | Rule |
| --- | --- |
| **Notoriety** | The store level adds to notoriety: +1 at Local favorite, +2 at Destination store. Notoriety sets the message rate and the size of the offers |
| **Reputation** | Each store week with a rating of 4.3 or more and awareness of 50 or more gives +1 reputation |
| **Show tables** | The store name on a show table draws 5% more visitors for each store step (New 5%, Local favorite 10%, Destination 15%). A show day with a table adds 0.5 store awareness (1 at a regional show), once each day |
| **Social reach** | A post reaches more people and can gain more followers with a store: 10% for each store step |
| **Store event post** | The new post type "Store event" promotes the next store event in 7 days. That event gets 15% more players |

A legacy store (from a save before the business update) gets none of these factors, by the store business rule.

## Part 4. The store showcase at a show

- At a card show setup, the toggle "Bring the store showcase" packs it. It shows only at a card show table.
- When the load leaves the car, the store showcase cards leave the store (`fromStore`). At the table they stay in
  their case: they draw people and whales, a whale can buy one at its showcase price, and the sale pays the business.
- The cards sell only where the case is. While the case is at the show, the store has no showcase draw and no
  showcase buyers, and the clerk cannot sell the cards.
- After the visit, the cards go back to the store showcase (`returnStoreLoans`).
- The table showcase (the upgrade, personal cards) works as before. Both cases can be at one table.

## Part 5. Shop to shop

With a store, a game shop works with the player at **Trusted** (60 points). Before this, a store owner could not
consign or rent a case at a game shop at all.

| Feature | Level | Rule |
| --- | --- | --- |
| **Consignment** | Trusted | Opens at Trusted with a store (Regular without one). Below Trusted, consigned cards come home the next day |
| **Rented case** | Trusted | The shop rents its showcase to a store owner at Trusted. Below Trusted, the rental ends and the items come home |
| **Referrals** | Trusted | The shop sends about 1.5 more customers a day to the store. Each week: store awareness +0.5 and shop standing +1. Below Trusted, the deal ends |
| **Stock swap** | Trusted | The shop takes store sealed stock (no cases) at market as store credit at the shop. Up to $300 a week, $600 at Friend |
| **Co-hosted event** | Friend | The next store event gets 30% more players, the shop gives half the prize packs (or half the league promo cost), and standing +5 after it. Once each 14 days for each shop |
| **Emergency case** | Friend | When the distributor is short on hot product this week, the shop sells one case at its cost (the store wholesale price) plus 5%. The business account pays. Once each 14 days for each shop |

- The player must be at the shop to start referrals, swap, co-host, or buy a case.
- The Shop to shop box on the game shop screen holds the four ties.
- The new `ShopState` and `StoreEvents` fields are optional. An older save loads.

## Not built

- The swap credit buys product into the personal inventory, as any shop buy does. The player moves it to the store.
- The emergency case does not use the car load (`data.carry`).
- A store event post does not change the store's awareness. Only the players of that event change.
