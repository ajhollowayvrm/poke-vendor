# 62. Contacts: specialties, asks, favors, introductions, and visits

**Status: built (2026-12-09).** AJ approved the six ideas on 2026-12-09. The numbers are starting values for
balancing. This doc adds to [21-relationships-and-reputation.md](21-relationships-and-reputation.md). It does not
replace it. Code: `Model/ContactNetwork.swift`, `Model/ContactAsks.swift`, `Model/ContactWants.swift`,
`Model/ContactFavors.swift`, `Model/Introductions.swift`, `Model/ContactVisits.swift`, `Hub/ContactsView.swift`,
`Hub/AskContactSheet.swift`, `Hub/FavorsBox.swift`, `Hub/IntroSheet.swift`. Tests: `contactNetwork`, `contactAsks`,
`contactWants`, `contactFavors`, `contactIntros`, and `contactVisits` in `Hub/GameTests.swift`.

## The problem

The contact book was a passive list. The player added a contact, and then the contact worked alone. The room limit
was the only choice. This system makes the book a set of people that the player must choose, use, and keep.

## Words in this doc

| Word | Meaning |
| --- | --- |
| **Specialty** | The one kind of product that a contact knows best: vintage, modern, sealed, or graded |
| **Fit** | How well an item matches a contact: specialty, interest, or off. The player never sees it |
| **Ask** | The player asks a book contact to find a card for a request |
| **Favor** | A task that a contact asks the player to do |
| **Owed favor** | A token that a contact gives after the player does a favor. A contact holds at most 1 |
| **Introduction** | A contact brings the player a new person |
| **Influence** | How much a contact can do, from tier 1 (Local) to tier 5 (Industry) |
| **Circle** | The person kinds that a contact can introduce |
| **First meeting** | The result of an introduction: Good, Fine, or Cold |
| **Check-in** | A short call to a contact. It resets the quiet clock |
| **Contact want** | An item that a contact hunts for |

## Phase 1. Specialty, influence, circle, rip & shipper, roster limit, quiet rule, check-in

- **Specialty** (`Contact.specialty`). The game sets it from the kind and the interests. A vintage dealer is vintage.
  A game shop, a game shop booth, a rip & shipper, a distributor contact, and a landlord lead are sealed. About a
  third of the modern dealers are graded, set by the contact ID. A collector or a trader gets the specialty that
  most of their interests match. A save from before this field reads `specialtyValue`, which derives it.
- **Influence** (`Contact.influence`). Tier 1 to 5. A new contact rolls tier 1 at 40%, tier 2 at 35%, tier 3 at 15%,
  tier 4 at 8%, and tier 5 at 2% (`Balance.influenceWeights`). A rip & shipper is tier 3 or higher. A Trusted
  contact in the book with 5 or more deals gains 1 tier on 3% of weeks. Influence never drops. The card shows it at Familiar and
  up.
- **Circle** (`ContactKind.circle`, `store.circle(of:)`). Each kind lists the person kinds it can introduce. Each
  person kind has a lowest influence tier: distributor rep 4; big buyer, grader contact, estate lead, creator 3;
  private collector, landlord lead, other trader 2. The card shows the circle at Trusted and up.
- **Rip & shipper.** A new contact kind with sealed specialty. A new roster has 2. An older save gets 2 once.
- **Roster limit.** `Balance.maxContacts` is 100. The contact book size (4, 8, or 15) did not change.
- **Quiet rule** (`store.quietFade`). A contact outside the book loses 1 point each week after 6 quiet weeks. A
  contact in the book loses 1 point each 2 weeks after 8 quiet weeks. A contact that the player dealt with never
  fades below Familiar (10 points). A person that a contact brought keeps the same floor. A fake, a scam, or a missed
  favor can still go below it. The quiet clock reads the later of `lastDealDay` and `lastTouchDay`. A contact with no
  deal, no check-in, and no bringer never fades. A friend or an introduced person is new: the clock starts when they
  arrive. One of them that is not in the book, with no deal for 6 weeks, leaves the roster (`Balance.idleNewPersonDays`).
- **Check-in** (`store.checkIn`). It costs 15 minutes and no money. It works on a book contact once in 7 days. It
  resets the quiet clock. It is not a deal and gives no points. A game shop cannot be checked in with: it fades by
  its own visit day. A check-in can name a want (60%) and an open favor.

## Phase 2. Search, filters, and sort

`ContactFilter` and `store.filtered(_:by:)` are shared by the Contacts screen, the ask list, and the introduction
list. The search matches the name, the kind, the interests, and the notes from memory, and every word must match.
The filters are level, specialty, influence tier, kind, and has a want. The sort is level, influence, or last deal.
The book and the known list are lazy lists.

## Phase 3. Ask a contact

The player taps **Ask a contact** on a `lookingFor` message or on a store special order. The list shows the
specialty, the kind, the interests, the level, and how many asks the contact had this week. It does not show the fit.
The game rolls the result when the player sends the ask, and keeps it hidden until the answer day.

| Fit | Chance to find it | Answer time | Relationship |
| --- | --- | --- | --- |
| Specialty | 50%, +10% for each level above Familiar | 1 to 3 days | +1 when the player buys the find |
| Interest | 25%, +5% for each level above Familiar | 2 to 5 days | 0 |
| Off | 5% | 3 to 6 days | −3 when the contact answers |

- **Fit.** A vintage specialty matches vintage and older sets. A modern specialty matches the rest. A graded
  specialty matches a card worth $100 or more. A sealed specialty never matches a single card. An interest that
  matches a card gives interest fit.
- **Too many asks.** Each ask after the second to one contact in 7 days costs 1.
- **The find.** A found card comes as a Messages offer from the contact. The price is the market price of the card
  print, less the level bonus. The card comes pack fresh. The offer waits 4 days. The card ships in 3 days. The answer can
  come after the request ended.
- **Misses.** A miss says so in the End Day lines. An off-fit answer quotes the contact: "Why would I have a X? I
  only do vintage."
- **One find for each request.** After a contact found the card, the player cannot ask again for that request. A
  contact that leaves the book drops the asks that are still open.
- **Owed favor.** A contact that owes the player covers a poor choice for free. The ask sheet has a toggle. The game
  spends the owed favor only when the fit is off.
- **Haptics.** A light tap on send. `celebrate` when a contact finds the card. `loss` for a poor choice.

## Phase 4. Contact wants and matchmaking

- Each want names one print or one product (`ContactWant.image`). Another print with the same name does not fill it.
- Each contact has 0 to 2 wants (`Contact.wants`). A want lasts 14 to 21 days. A contact with room starts a want on
  1 day in 10. Half of the contacts start with 1 want.
- A vintage or modern contact hunts a card from their era. A Pokémon interest steers the pick. A graded contact hunts
  a PSA 9 or PSA 10 card. A sealed contact hunts a sealed product.
- The card shows the wants at Familiar and up. The Contacts screen shows 1 hint line for the book want that ends
  first.
- **Filling a want.** It happens when the player sells to a contact at a show table or to a vendor. A price up to 115%
  of market gives +4 on top of the deal points. A higher price ends the want with no bonus.
- **Matchmaking.** When the player buys an item from a vendor that another contact wants, the log says so. A contact
  that sells gets the normal deal points.
- Selling to a game shop does not fill a want.

## Phase 5. Favors and owed favors

A book contact at Trusted or higher asks a favor on about 1 day in 5. The game allows 1 new favor in 7 days for all
contacts, and 1 open favor for each contact. A favor shows in the Favors box (Messages and Contacts) and on the
calendar, with its last day.

| Favor | What the player does | Cost to the player |
| --- | --- | --- |
| **Watch my table** | At a show, opens the dealer's table and taps Watch their table | 1 hour of show time. The player's own table sells nothing in that hour |
| **Find me this** | Taps Hand over the card, with the card in the stock | The contact pays market for that copy, up to the price in the favor |
| **Lend me product** | Taps Yes. The game takes the cheapest unflagged sealed item | The item is away for 7 days. The contact returns it or pays market, 50% each |
| **Pick this up** | Taps Go there | A 1 hour trip to a store, by the travel system |
| **Vouch for me** | Taps Share a post. Needs a social account | 15 minutes. It costs 0.05 trust when the player rates the contact below 35 of 100 |

| Answer | Result |
| --- | --- |
| **Yes**, done in time | +6 relationship and 1 owed favor |
| **No**, or no answer | 0. Saying no is always safe |
| **Yes**, not done in time | −8 relationship. The contact remembers it on their card |

The 7 day gap between 2 favors reads `GameData.lastFavorAskDay`, so a no does not clear it.

An owed favor buys one of these: an ask with no off-fit loss, a hold that does not run out (`SavedItem.keep`, for a
hold at a game shop, not a hold at a show), or an introduction.

## Phase 6. Introductions

A contact brings a new person (`store.introduce`). The new person is a contact from that moment, with a specialty and
an influence tier. They do not visit a table until they are in the book at Regular or higher.

- **The ask.** The player spends the owed favor of a book contact (the Introductions box on the Contacts screen). The
  player picks the contact and a person kind. The kind must be in the contact's circle, cut by influence, and the
  player must be able to use it. A contact brings 1 person in 30 days by an ask. The person always comes.
- **Luck.** Each week, a book contact at Friend level brings a person with 2% for each influence tier. A Trusted
  contact has half of that. Each reputation tier above Known adds 1%. A contact outside the book never brings anyone.
  A player with a store gets more big buyers. A player with no store and a way to open one gets more landlord leads.
- **The first meeting.** Good is 60%, Fine is 30%, Cold is 10%. A bringer at Trusted or Friend adds 5% to Good for
  each level above Regular. Each reputation tier above Known adds 2%. The most is 90%.

| Result | Start points | Offer |
| --- | --- | --- |
| Good | 10 (Familiar) | The best one for that person kind |
| Fine | 5 | A normal one |
| Cold | 0 | None. The person can still become a contact by a later deal |

| Person | What they give |
| --- | --- |
| **Private collector** | A whole collection, once, in person. Good costs 80% of the dealer value. Fine costs 95% |
| **Estate lead** | A larger lot with unknown contents until the buy. 55 to 85% (Good) or 75 to 115% (Fine) of the dealer value |
| **Big buyer** | Every 21 days, a message that wants a slab worth $100 or more, at 112% (Good) or 105% (Fine) of market |
| **Grader contact** | One grading order each month while the grader is in the book, 70% (Good) or 50% (Fine) fewer days. It runs on the next order of 2 days or more |
| **Distributor rep** (the contact kind reads "Distributor contact") | The distributor decision comes 7 days (Good) or 4 days (Fine) sooner, for one decision. Needs a store and no decision yet |
| **Landlord lead** | 15% (Good) or 8% (Fine) off the rent of the next lease. The first rent and the deposit stay as they are. Needs no store |
| **Creator** | The next post reaches 3 times (Good) or 2 times (Fine) more people. Needs a social account |

- **The chain.** Every new kind has its own circle, so an introduced person can bring people too.
- **The bringer watches.** A fair first deal with the new person gives the bringer +2. A deal that favors the new
  person by more than 10% gives +3. A lowball, or a scam that comes out, costs the bringer 4, once. A deal under
  $20 gives the bringer nothing.
- **Haptics.** `Haptics.rising` plays when a person arrives.

## Phase 7. Contacts at the show table and the store

- A book contact at Regular or higher visits the show table and the store counter with the same chance, 50% a day
  (`Balance.bookVisitChance`). A contact that came more often before (80% at a regional show) keeps the higher
  chance. A dealer at their own table, a game shop, and a supplier are not part of this rule.
  People outside the book keep the older chances. An introduced person outside the book, such as a landlord lead,
  is never a regular.
- A visiting contact can buy, sell, or bring a friend, at a show or at the store counter, not at a meet. On 15% of
  visits, with 7 days between 2 friends from one
  contact, the friend is the visitor. The friend is a new contact that starts with 5, 10, or 15 points from a
  Regular, a Trusted, or a Friend bringer. The friend's first line names the bringer.
- A friend from a Trusted or Friend bringer starts at Familiar or higher and can go in the book at once. A friend
  from a Regular bringer reaches Familiar after a good first deal. The bringer rules in phase 6 apply to the
  friend. The show table uses the account that show deals use now. The store counter uses the business account.

## The store

A store adds to the contacts: shelf wants, clerk-day drop-ins, counter check-ins, and more introduction luck. See
[63-store-ties.md](63-store-ties.md), part 2.

## Rules for the build

- Each new field on `Contact` and `GameData` is optional or has a default, and decodes with `decodeIfPresent`.
- Each number is in `Balance`.
- Each new moment has haptics. No sounds.
- Do not read `data.y` inside a closure that changes `data.x`. A test crashed on this rule once.

## Old saves

An older save has none of the new fields. `upgradeContacts` fills the specialty and influence of each contact, adds
2 rip & shippers once, and gives half of the contacts 1 want. It runs at each End Day.

## Not built

- A buyer at the show table who asks for a card that the table does not have. The game has no such buyer. An ask
  works on messages and store special orders.
- Selling to a game shop does not fill a want.
- A lent item is the cheapest unflagged sealed item. The player cannot pick it.
- Local meets and league nights keep their older regular rule, except that an introduced person is never a regular
  there.
- A trade or a collection deal with a friend does not give the bringer the +3 for a generous deal. The game knows
  which side the player was on only for the show table sales and buys.

## UI fixtures and the walker

`-uistate contacts` builds the contact network (`UIFixtures.contactsNetwork`). `-uishow vendorfavor` seats the
player at a dealer's table with a watch favor. `-uisheet askContact` and `-uisheet introduction` open the new
sheets. The walker rows are `state-contacts-top`, `state-contacts-favors`, `state-contacts-book`,
`state-messages-contacts`, `state-show-watch-table`, `sheet-MessagesView-167`, `sheet-CounterEventViews-288`, and
`sheet-IntroSheet-23`. The list is in [ui-screens.md](ui-screens.md).
