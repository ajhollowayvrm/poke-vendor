# Proposal: business funding, supplier terms, and business deals

**Status: removed (2026-12-14), AJ's decision.** AJ asked on 2026-12-14: "Do we need the whole funding thing?" and then said: "Remove all". Every player-facing feature of phases 1 to 15 is out of the game. This document stays as a record of what was built and why. The "Removed" section at the end says what was taken out, what returned to its old behavior, and how an old save settles.

AJ asked for proposals for four features that the game does not have:

1. **Outside funding.** Money from other people for a share of the store profit, and sometimes a say in the store.
2. **Large funding.** A loan above the $25,000 cap of the business loan.
3. **Supplier terms beyond the distributor.** Net terms, consignment, and trade credit from other suppliers.
4. **Business-to-business deals.** Supply contracts, wholesale buyers, and landlord deals after the lease.

Each section gives what the player does, the rules and the numbers, and the risk. It also gives the code to extend,
the game tests, and the open choices for AJ. Section 5 is the build order. Section 6 lists what this proposal does not include.
Section 7 lists the sources.

**A number with a source is real.** Section 7 has the URL for each real number. A number marked **(game)** is a game
choice. It is a starting value for balancing.

## The rules for the whole proposal

- **No line of credit.** AJ removed the line of credit on 2026-12-01: "Let's just put it ask through the card". This
  proposal adds no revolving credit. The SBA has revolving products (CAPLines, the Working Capital Pilot, and a
  revolving SBA Express line). The game does not use them. Every new loan here has a fixed amount.
- **Rejected features stay out.** No group breaks, no preorders, no new set releases, no Japanese product, no crack
  and resubmit. Feature 1E (founders' credit) is near the preorder line. It is an open choice, and it is not in the
  build order.
- **No second wallet.** AJ declined a separate P&L budget (memory `feedback_pnl_no_budget.md`). No feature here adds a
  restricted wallet for loan money. Loan money goes into the business account or the player's own cash.
- **A store only adds** (docs/63). A new store feature reads `data.cardStore` and does nothing without it. It never
  takes a feature away.
- **A legacy store stays at ×1.** A store from an older save (`business.legacy`) gets no new store factor. The funding
  features are new choices, not factors, so a legacy store can use them.
- **Money paths pick the account on purpose** (memory `project_store_business.md`). Store money uses `bizLedger` and
  `bizAfford`. The business account never uses the card. A cash-only payment checks `canAffordCash`.
- **Every new Codable field on a saved type is Optional.** This covers `Loan`, `DebtState`, `Investor`,
  `BusinessState`, `StoreLease`, `LeaseOffer`, `Payable`, `DistributorAccount`, `ShopState`, `ConsignedCard`, and
  `PlugState`. A type with a custom decoder also gets a `decodeIfPresent` line (`BusinessState`, `PlugState`,
  `DistributorAccount`). A new field on `GameData` also gets `v(.field, field)` in its decoder.
- **End Day closures read `data.day` into a local first** (memory `project_exclusivity_and_soak.md`). `storeDayEnd`
  copies `data.cardStore` into `s` and writes it back. A store hook writes to the inout `s`, not to
  `data.cardStore`.
- **Closing the store resets store state** (memory `project_store_business.md`). Each new store field must reset or
  settle in `closeStore` (`Model/CardStore.swift`).
- **Anything with a deadline goes in the Inbox** (`Model/Inbox.swift`). Each new item uses `InboxItem.Kind.open`
  with an existing `AppRoute`: `.loans`, `.business`, `.cardStore`, `.wholesale`, `.shop(_)`, or `.contacts`.
- **Each phase** ends with its named checks in `Hub/GameTests.swift`, `-test` at `TEST OK`, a doc update, a commit to
  main, and a push. A new source file needs `xcodegen generate` in `app/`.

## What exists now

| System | Where | What it does now |
| --- | --- | --- |
| Business loan | `Model/Debt.swift`, `businessLoanOffer` | Score 620+, the seller's permit, 91 days of history. Up to half a year of sales, cap $25,000. 10% or 13% APR, 2% fee, 12 to 36 payments. The cash goes to the player's own account. |
| The lease investor | `Model/StoreOpening.swift`, `Investor` | At the lease only. Pays half of the build-out for 15% of each month's profit. Buyout at 2× the money. |
| Distributor terms | `Model/DistributionLadder.swift`, `Payable` | Net 30 at Preferred ($10,000 limit) and Premier ($25,000). A late bill puts the account on credit hold at once. |
| Lease renewal | `Model/StoreLease.swift`, `LeaseOffer` | An offer 60 days before the end. Accept, Negotiate (one try), or Leave. |
| Store consignment | `Model/StoreConsignment.swift` | Walk-in customers leave one card each. The store keeps 15%, 20%, or 25%. |
| Shop ties | `Model/ShopTies.swift` | Referrals, a stock swap, co-hosted events, and an emergency case. |
| The plug | `Model/Plug.swift` | Prepaid cases only. Vanish, short, and seize risks. |

The month-end review (`monthReviewIfDue` in `Model/StoreBusiness.swift`) computes the store's net: sales less
wages, rent, overhead, and marketing. It does not take off the cost of the goods. Features 1B and 2 read this net.
See open choice 1.6.

---

## 1. Outside funding

Five ways to get money from people, not from a bank. Each one costs something different.

| Kind | Who | Money | What the player gives |
| --- | --- | --- | --- |
| A. Family loan | A relative | $500 to $5,000 (game) | Interest at the IRS rate, and the relative can ask for the money back |
| B. Partner | A person from the contact book | Set by the store's value | A share of each month's profit, and sometimes a say |
| C. Revenue advance | The store's card processor | Up to 1 month of store sales (game) | A fixed fee and 10% of each day's store sales |
| D. Community loan | Many small lenders, through a platform | $1,000 to $15,000 | No interest, but the player's contacts carry the risk with the player |
| E. Founders' credit | Customers | Open choice | Store credit owed later. Not in the build order |

### 1A. The family loan

**What the player does.**

1. The player opens the Loans screen (`Hub/LoansView.swift`). A new **Family** box is under the personal loan.
2. The box shows one relative, by name, and the most that the relative can lend.
3. The player picks an amount and taps **Ask**. Asking takes 1 hour of the day (game).
4. The relative says yes. The money goes to the player's own cash.
5. The loan shows in the Loans list with its due day.

**The rules.**

| Rule | Value |
| --- | --- |
| Amount | $500 to $5,000, in steps of $100 (game) |
| How many | One family loan in a run (game) |
| Interest | The IRS short-term applicable federal rate (AFR), 4.60% a year for December 2026. The game keeps it fixed for the loan |
| Payments | No fixed payment. The whole loan is due 336 days after the ask (game). The player pays any amount at any time |
| Credit check | None. The loan does not report to the credit bureau |
| Before the store | Yes. AJ removed the before-lease freeze on 2026-12-09 |

Why the AFR: a family loan below the AFR can be a gift for tax purposes. Under US law, gift loans between people of
$10,000 or less are exempt from that rule. So a real relative can lend $5,000 at 0%. The game charges the AFR so that
the loan is not free money. Open choice 1.1 asks about this.

**The risk and the cost.**

- **The relative can ask for it back.** A family loan is a demand loan. Each 28 days, the relative needs the money back
  with a 4% chance (game). The whole balance is then due in 28 days. An Inbox item shows the day.
- **A miss ends the family's help.** When the due day passes with a balance, the game does not send the loan to
  collections. The balance stays, with no interest after that day. The family box closes for the rest of the run, and
  the family never cosigns (see 2C).
- The interest is personal interest (`.interest`). It does not lower the income tax.

**The code.**

- `Loan.Kind` gets `.family = "Family loan"`. A computed `reportsToBureau` is false for `.family`, `.payday`, and
  `.community`. `closeOrKeep` and `settle` use it, not the `!= .payday` checks.
- `Loan` gets `demandDay: Int?` (the call-back due day). `paymentsLeft` is 1. `payment` is the whole payoff.
- `DebtState` gets `family: FamilyState?` with `name`, `used: Bool`, and `closed: Bool`.
- `debtEndDay()` rolls the call-back each 28 days, and closes the family box on a miss.
- `Balance`: `familyMax`, `familyMin`, `familyCallChance`, `familyTermDays`, and `afrShortTerm = 0.046`.
- Inbox: section `.bills`, route `.loans`, `lastDay` = the due day or the call-back day, `mustAnswer` true in the last
  28 days.

**Tests** (`familyLoan`):

- A family loan adds the amount to cash, with no fee and no score change.
- A full payment closes the loan with no `scorePaidOff`.
- A forced call-back sets the due day 28 days out, and the Inbox shows it.
- A miss closes the family box and leaves no collection account.
- A second ask is blocked.

### 1B. A partner in the store

The lease investor stays as it is. A partner is a second kind of investor. The player can take one at any time after
the store opens.

**What the player does.**

1. The player opens the Business screen (`.business` route). The **Investor** box becomes **Investors and partners**.
2. The player taps **Look for a partner**. The game says that offers come in 7 days (game).
3. After 7 days, 1 to 3 offers come in the Inbox. Each offer has a name, the money, the share, the kind (silent or
   active), and a last day (7 days, game).
4. The player opens an offer in the Business screen and taps **Accept** or **Decline**.
5. The money goes into the business account. The partner shows in the box with the share, the money paid out so
   far, and the buyout price.

The partners come from the contact book first. A partner can be a big buyer, a private collector, or a vintage
dealer, with influence 3 or more and at Regular or more. When the book has none, the game makes a new person (game).

**Two kinds.**

| | Silent partner | Active partner |
| --- | --- | --- |
| Price of a share | The full store value | 20% below the store value (game) |
| A say in the store | None | One ask at each month-end review |
| What they bring | Money only | Money, and advice that helps when the player follows it |

A silent partner gives capital and has no part in the daily work. The liability of a silent partner stops at the
money that they put in. A real agreement must have terms to buy the partner out. The game follows this.

**The store value (game).** The game needs one value to price a share.

- The value is the larger of two numbers:
  - **The assets:** the business account, plus the store's stock at market, less the distributor bills and the store
    credit owed (`businessWorth`).
  - **The earnings:** 2.5 × the store's net of the last 12 month-end reviews. With fewer reviews, the game scales the
    reviews that exist to 12.
- Small businesses sell for a multiple of their yearly cash flow. I could not fetch the BizBuySell report with the
  retail multiple (see section 7). The 2.5 is a game choice.

**The share.**

| Rule | Value |
| --- | --- |
| The share for the money | money ÷ (store value + money). An active partner uses 0.8 × the store value |
| The money in one offer | 10% to 40% of the store value (game) |
| The most for all partners and the lease investor | 49% of the profit (game). The player keeps control |
| Number of partners | 2, plus the lease investor (game) |
| Profit share | Each month-end review with a net above $0 pays each partner the share of the net. A loss pays nothing |
| Buyout | The share × the store value today × 1.1 (game). The business account pays |

Example: the store value is $40,000. A silent partner puts in $10,000. The share is 10,000 ÷ 50,000 = 20%. An
active partner puts in $10,000 for 10,000 ÷ 42,000 = 24%.

**The active partner's ask.** At each month-end review, the active partner sends one ask to the Inbox. The ask has a
last day of 7 days (game). The game picks the ask from the store's weakest number:

| Weak number | The ask | Accept does |
| --- | --- | --- |
| Shelves under 40% full | "Restock to 60% this week" | Loyalty +3 when done in 7 days |
| Awareness under 30 | "Run one more marketing channel for 4 weeks" | The channel gets +20% effect while it runs |
| Rating under 3.8 | "Lower singles prices 5% for 4 weeks" | Rating +0.1 a week while it runs |
| Business account under 1 month of bills | "Keep 1 month of bills in the account" | Nothing extra. It prevents a failed bill |
| Nothing weak | "Run one more tournament this month" | Store XP +10% for that event |

- **Trust** starts at 50 (game). An accepted ask that the player completes gives +10. A declined ask gives −15. An
  ask with no answer gives −20.
- **At trust 0, the partner wants out.** The partner asks for the buyout price within 56 days (game). An Inbox item
  shows it. When the business account cannot pay on the last day, the buyout amount goes to collections as a debt to
  the partner. This is the real cost of a partner who is not happy.

**The risk and the cost.**

- A partner takes a share of every good month, for as long as the partner stays. A share of 20% of a $3,000 month is
  $600 each month. The buyout cost grows when the store grows.
- An active partner costs less money for each share, but the asks take the player's time and choices.
- At the close of the store, each partner gets a share of the business account. The game pays the lease buyout
  first (game).
- A partner with 20% or more must also guarantee an SBA loan (see 2C). A silent partner says no 30% of the time
  (game).

**The code.**

- `Investor` gets Optional fields: `name: String?`, `kind: PartnerKind?` (nil means the lease investor),
  `contactID: String?`, `value: Double?` (the value at signing), `trust: Double?`, `ask: PartnerAsk?`,
  `putDueDay: Int?`, and `signedDay: Int?`. `Investor` uses the synthesized decoder, so the fields must be Optional.
- `BusinessState` gets `partners: [Investor]?` and `partnerOffers: [PartnerOffer]?`, with `decodeIfPresent` lines.
- `payInvestor(net:)` pays the lease investor and each partner. Each share posts as `.businessCosts`, as the lease
  investor's share does now. This is correct for the player's tax: the player pays income tax only on the player's
  own part of the profit.
- New functions in `Model/StoreOpening.swift` or a new `Model/StorePartners.swift`: `storeValue`, `askForPartners()`,
  `acceptPartner(_:)`, `buyOutPartner(_:)`, `answerPartnerAsk(_:accept:)`, and `partnersEndDay()`.
- `closeBusinessAccount(storeName:)` pays the partners their share of what is left before the rest goes to the
  player.
- Hub: `Hub/BusinessView.swift`, the box at line 451 ("Investor").

**Tests** (`partners`):

- With a seeded store value, the share of a silent and an active offer matches the formula.
- The 49% cap blocks an offer that goes over it.
- A month-end review with a net above $0 pays each partner its share. A loss pays nothing.
- A buyout removes the partner and charges the business account.
- Trust at 0 sets `putDueDay`. An unpaid buyout makes a collection account.
- Closing the store pays the partners their share of what is left.
- An older save with only the lease investor loads, and its share does not change.

### 1C. The revenue advance

The card processor of the store lends against the store's card sales. The store pays it back with a share of each
day's sales. This is revenue-based financing. Square Loans and merchant cash advances work this way.

**What the player does.**

1. When the store qualifies, the Business screen shows a **Revenue advance** offer from the processor (game name:
   "Register Capital").
2. The player picks an amount up to the limit. The screen shows the fee, the total to pay, the share of each day's
   sales, and an estimated APR.
3. The player taps **Take it**. The money goes into the business account.
4. Each open day, the processor takes its share of the day's store sales. The box shows the balance left.

**The rules.**

| Rule | Value | Real |
| --- | --- | --- |
| To qualify | $10,000 of store sales in the last 28 days, and no advance open | Lenders often want at least $10,000 a month of sales |
| Limit | The store sales of the last 28 days, cap $50,000 (game) | — |
| Fee | 1.12 to 1.30 × the amount, by the store rating and months open (game) | Factor rates are usually 1.1 to 1.5 |
| Holdback | 10% of each day's store sales (game) | Usually 5% to 20% |
| Minimum | 1/12 of the total every 28 days (game) | Square sets a minimum in each offer |
| Interest | None. The fee is fixed | Square charges one fixed fee and no interest |
| Paying early | Allowed, but the total does not change | Square: a prepayment does not change the total |
| Credit score | No check, no report (game) | — |

Example: $12,000 at 1.18. The total is $14,160, and the fee is $2,160. At $430 of sales a day, the holdback is $43 a
day. The store pays it off in about 330 days. That is an APR of about 38%. The screen shows this number, as the payday
loan screen does.

**The risk and the cost.**

- The cost is high. Merchant cash advances can cost 40% to 350% APR. A faster payoff gives a higher APR, because the
  fee does not change.
- The holdback comes out of every good day. Less cash stays for stock, wages, and rent.
- **A miss.** On each 28-day mark, when the holdback did not reach the minimum, the business account pays the gap.
  When it cannot, that is a miss. Two misses in a row are a default (game). The balance goes to collections with the
  collection fee. The player gave a personal guarantee, so the collector garnishes the player's pay.

**The code.**

- `DebtState` gets `advance: RevenueAdvance?` with `amount`, `total`, `paid`, `holdback`, `startDay`,
  `periodStartDay`, `periodPaid`, and `misses`.
- The holdback runs in `storeDayEnd()` (`Model/CardStore.swift`), after the day's revenue is known, inside
  `asBusiness`. It posts two `bizLedger` entries: the principal part as `.loan`, and the fee part as
  `.businessInterest`. Each payment splits by `amount ÷ total`.
- `debtEndDay()` checks the 28-day minimum, and sends a default to `sendToCollections`.
- `totalDebt` adds `total − paid`. The month-end review counts the holdback as a cost only through the fee part.
- `Balance`: `advanceMinSales = 10_000`, `advanceCap = 50_000`, `advanceFactor = 1.12...1.30`,
  `advanceHoldback = 0.10`, `advancePeriods = 12`, `advanceMissesToDefault = 2`.

**Tests** (`revenueAdvance`):

- The offer needs $10,000 of store sales in 28 days.
- One store day with $500 of sales takes $50, split into principal and fee by the ratio.
- A prepayment pays the rest of the total, not less.
- A 28-day period under the minimum charges the gap to the business account.
- Two misses in a row make a collection account, and the advance closes.
- A store with no advance runs `storeDayEnd` with no change in cash.

### 1D. The community loan

A community lending platform (game name: "Neighbor Lend", modeled on Kiva US) lends 0% money that many small lenders
put up. The player's own network must lend first.

**What the player does.**

1. The player opens the Loans screen. A **Community loan** box shows the most that the player can ask for, and the
   number of lenders that the private round needs.
2. The player picks an amount and a term, and taps **Start the private round**.
3. For up to 15 days, contacts and followers join. The box shows the count. The Inbox shows the last day.
4. When the private round is full, the public round starts. It runs up to 30 days (game).
5. When the public round is full, the money goes into the business account, or into the player's own cash with no
   store.
6. When a round does not fill, the loan does not happen. Nothing is owed.

**The rules.**

| Rule | Value | Real |
| --- | --- | --- |
| Amount with the seller's permit | $1,000 to $15,000 | Kiva US: $1,000 to $15,000 |
| Amount without the permit | $1,000 to $3,000 | Kiva US: $1,000 to $3,000 with no proof of registration |
| Interest and fees | None | 0% interest, no fees |
| Term | 13, 26, or 39 payments every 28 days (game) | Usually 12 to 36 months |
| First payment | 28 days after the money comes | One month after |
| Lenders in the private round | 5 + 1 for each $400 above $1,000, at most 40 (game) | 5 to 40 lenders, by amount |
| Private round length | 15 days | Up to 15 days |
| Who counts | Each book contact at Regular or more is 1 lender. Each 1,000 followers is 1 lender (game) | Friends and family |
| Public round | 30 days. The chance to fill grows with reputation (game) | Not on the page that I read |
| How many | One community loan at a time (game) | — |

Example: $10,000 over 26 payments. Each payment is $384.62.

**The risk and the cost.**

- The cost is social. The contacts who lent are the player's own people.
- **A miss.** Each contact who lent loses 10 points (game). The late fee rule of `settle` does not apply, because the
  platform charges no fees.
- **Three misses in a row are a default (game).** Each contact who lent loses 25 more points. Reputation drops by 20.
  The balance stays as a debt with no due day, and the platform blocks a new loan for the run. It does not go to
  collections (game).
- The time cost: the rounds take up to 45 days. The money does not come at once.

**The code.**

- `Loan.Kind` gets `.community = "Community loan"`. `reportsToBureau` is false.
- `Loan` gets `account: MoneyAccount?` (see 2A) and `lenderIDs: [String]?` (the contacts who lent).
- `DebtState` gets `communityRound: CommunityRound?` with `amount`, `periods`, `phase` (private or public),
  `endDay`, `contactIDs`, and `needed`.
- `debtEndDay()` advances the round: each day, each eligible contact joins with a chance from `rapport` (game).
- `settle` handles `.community`: no late fee, the point losses, and the default rule.
- Inbox: section `.bills` while a round runs (not `mustAnswer`), and each payment due in 3 days or less.

**Tests** (`communityLoan`):

- The needed lender count for $1,000, $5,000, and $15,000 is 5, 15, and 40.
- Without the permit, the cap is $3,000.
- A round that does not fill closes with no loan and no cost.
- A filled round pays the amount with no fee, into the business account when the player has a store.
- A miss takes 10 points from each lender contact and adds no late fee.
- Three misses drop reputation by 20 and block a new loan.

### 1E. Founders' credit (open choice, not in the build order)

The store sells store credit before it opens, with a bonus: pay $100, get $115 of store credit (game). The player
runs it as a crowdfunding campaign. Kickstarter charges 5% of the money raised, plus 3% and $0.30 for each pledge.
When the goal is not met, nobody pays.

- The money comes now. The store owes the credit later. The existing store credit system (`Model/StoreCredit.swift`)
  holds it, and it shows in `storeCreditOwed`.
- The risk: the credit buys stock from the shelf later, at shelf prices. The store gives up future sales.
- **The preorder rule.** AJ rejected preorders. Founders' credit sells credit, not product. No product is promised.
  I think that it is not a preorder, but AJ must decide. See open choice 1.5.

### Open choices for feature 1

| # | Choice | My recommendation |
| --- | --- | --- |
| 1.1 | Family loan interest: the AFR (4.60%), or 0% as many real families do | **The AFR.** 0% with no fixed payment is close to free money. |
| 1.2 | Partner kinds: silent and active, or silent only | **Both.** The active partner's asks make it a real choice, not only a price. |
| 1.3 | The store value multiple: 2.5× the yearly net (game) | **2.5×** for the first build, then tune with a sim (see section 5). |
| 1.4 | Revenue advance default: to collections with a personal guarantee, or business only | **Collections with the guarantee.** It uses the existing system, and many real advances need a guarantee. |
| 1.5 | Founders' credit: build it, or not | **Not now.** It is near the preorder line. Build it only when AJ says that it is not a preorder. |
| 1.6 | The month-end net does not take off the cost of goods. Partner shares and the SBA check read it | **Fix it in phase 1**: add the cost of the goods sold to the net. Without this fix, a partner takes a share of money that paid for stock. This also changes the lease investor's share and the month-end grade. |
| 1.7 | The community loan default: no collections, or collections | **No collections.** The cost is social (contacts and reputation). That makes it different from a bank loan. |

---

## 2. Large funding

Two SBA loans above the $25,000 cap, and one large use for the money: moving the store to a bigger space.

### 2A. Foundation: loans that the business account pays

Today, every loan pays into the player's own cash, and autopay takes the payment from the player's own cash. The SBA
loans, the microloan with a store, and the community loan with a store use the business account.

- `Loan` gets `account: MoneyAccount?`. Nil means the player's own account, as now.
- `takeLoan` posts the cash with `bizLedger` when `account == .business`.
- `settle` pays a business loan with `bizAfford` and `bizLedger`. It never uses the card or a cash advance: the
  business account never uses the card (docs/51).
- `payLoan` checks the business account for a business loan. The Loans screen shows "Paid from the business account".
- The personal debt-to-income check (`installmentPayments`) leaves out loans with `account == .business`.
- When the store closes with a business loan open, the loan moves to the player's own account. The player still owes
  it (game).

### 2B. The microloan

A nonprofit lender (game name: "Main Street Microloan Fund") makes small SBA loans. It can fund the lease itself.

**What the player does.**

1. The player opens the Loans screen. A **Microloan** box is under the business loan.
2. The box shows what the lender wants, and what the player has.
3. The player taps **Apply**. The decision comes in 7 days (game). An Inbox item shows it.
4. The offer has an amount, a rate, and terms. It is good for 14 days (game).
5. The player signs. The money goes into the business account, or into the player's own cash before the lease.

**The rules.**

| Rule | Value | Real |
| --- | --- | --- |
| Amount | $5,000 to $50,000 | Up to $50,000. The average is about $13,000 |
| The limit | The smaller of $50,000 and half a year of card sales at the pace of the last 91 days, less the business loans now (game) | — |
| Rate | 8% at a score of 720+, 10.5% at 650+, 13% at 600+ (game) | Usually 8% to 13% |
| Term | 24, 48, or 72 payments every 28 days (game) | Up to 6 years (the lender page), or 7 years (the borrower page) |
| Fee | None (game) | Not on the pages that I read |
| Needs | The seller's permit, a score of 600+, no debt in collections (game) | The intermediary sets the terms |
| Before the store | Yes, when the player meets the store requirements of docs/22 | — |
| Collateral | Store stock and fixtures. Before the store, the player's own stock (game) | Collateral and personal guarantees are usually required |

Example: $30,000 at 10.5% over 72 payments. Each payment is $551.13.

### 2C. The SBA 7(a) loan

A bank loan with an SBA guarantee. It is larger and longer than the business loan. It is not cheaper.

**What the player does.**

1. The player opens the Loans screen. An **SBA loan** box is under the microloan. It shows each requirement with a
   check mark or the gap.
2. The player picks the use of the money: **Move the store** (2D), **Stock**, or **Pay off debt**. The use shows on
   the offer and in the ledger label. It does not lock the money (no second wallet).
3. The player taps **Apply**. The application costs 5 score points, as each application does now.
4. When a partner holds 20% or more, the partner must guarantee too. A silent partner says no 30% of the time
   (game). A no ends the application.
5. The decision comes in 10 days (game). An Inbox item shows it.
6. The offer is good for 14 days (game). The player picks the term and signs.
7. The money goes into the business account the next day, less the guaranty fee.

**The rules.**

| Rule | Value | Real |
| --- | --- | --- |
| Most | $350,000 | 7(a) Small loans go up to $350,000. All 7(a) loans go up to $5 million. SBA Express goes up to $500,000 |
| Least | $25,001 (game) | — |
| The limit | The smallest of $350,000, half a year of store sales at the 12-month pace, and the coverage limit below (game) | — |
| Coverage | All business loan payments every 28 days must stay at 80% or less of the average store net of the last 3 month-end reviews (game) | Lenders look at cash flow and existing debt |
| Store history | 336 days of store reviews (game). Real lenders usually want 2 years | Most lenders want 2 years or more |
| Store sales | $100,000 or more at the 12-month pace | Lenders generally want $100,000 or more of yearly revenue |
| Score | 650 or more | The SBA sets no minimum. Lenders usually want 650 or more |
| Other | No debt in collections. No late store rent in the last 6 periods (game) | — |
| Rate (fixed) | The SBA fixed maximum for the size, less 2% at 720+, less 1% at 680+ (game) | Fixed maximums in December 2026: 15.25% ($25,000 or less), 14.25% ($25,001 to $50,000), 13.25% ($50,001 to $250,000), 12.25% (more than $250,000). The prime rate is 7.25% |
| Term | 39, 65, or 91 payments every 28 days (3, 5, or 7 years, game) | Generally 10 years or less, and 25 for real estate |
| Guaranty fee | 2% of the 85% guaranteed part, up to $150,000. 3% of the 75% guaranteed part, from $150,001 to $350,000 | Fiscal year 2027 fees for terms over 12 months. The SBA guarantees 85% up to $150,000 and 75% above |
| Prepayment | No penalty | A penalty applies only to terms of 15 years or more |
| Collateral | None up to $50,000. Above $50,000, a lien on the store stock and fixtures (game) | No collateral is required up to $50,000. Above that, the lender's own policy |
| Personal guarantee | The player, and each partner with 20% or more | Each owner of 20% or more gives an unlimited personal guarantee |

Example: $75,000 at 12.25% (a score of 700) over 65 payments. Each payment is $1,548.32. The guaranty fee is 2% of
$63,750, or $1,275.

**The risk and the cost.**

- **The rate is not low.** At December 2026 rates, the SBA fixed maximum is 12.25% to 15.25%. The business loan in
  the game is 10% or 13%. The SBA loan gives size and time, not a better rate. The screen says so.
- **The payment is large and fixed.** A slow month does not lower it. The coverage rule leaves only 20% of an average
  net month as a margin.
- **A default takes the stock.** The miss rules of `settle` apply (late fee, score, 3 misses). On the third miss, the
  lender takes store stock at 50% of market (game) up to the balance. The rest goes to collections. The personal
  guarantee lets the collector garnish the player's pay.
- **A partner can block it.** See step 4.

### 2D. The use: move the store

A large loan needs a large use. The current game has small store costs: the largest build-out is $7,000. So this
proposal adds one large use: **Move the store** to another location, or to a bigger space at a closed rival's site.

**What the player does.**

1. The player opens the store screen, Setup tab, Lease box. A new row is **Move the store**.
2. The screen lists the other locations, with the rent, the build-out, the traffic, and the total cost to move.
3. When the rival shop "Pallet Town Cards" closes (`Model/StoreFloor.swift`), its space is a **Lease takeover**
   offer. The Inbox shows it for 14 days (game).
4. The player picks a location and a term, and taps **Move**. The business account must cover the total.
5. The store closes for a 7-day build-out at the new site (game). Stock stays in the store. The old lease ends that
   day.

**The rules (game).**

| Cost | Value |
| --- | --- |
| The old lease | The buyout of `leaseBuyout(_:)`. Zero in the notice window |
| The new lease | The first rent and a deposit of one rent. The old deposit comes back only in the notice window |
| The build-out | The new location's build-out |
| The move | $1,500 |
| A lease takeover | Key money of 3 rents. The rival's fixtures stay: the build-out is 50%. The rent is 10% below the location's rent |

- The store keeps its name, staff, rating, level, loyalty, events, and distributor account.
- Awareness drops by 10, because customers must find the new site. The grand opening rule (+50% for 7 days) applies
  again.
- The space upgrades (`growth.space`) reset. Fixtures in docs/22 stay with the building, so they reset too. The store
  upgrades in docs/64 move with the store.

**The code.**

- `Loan.Kind` gets `.sba = "SBA loan"` and `.microloan = "Microloan"`. The category for both is `.businessInterest`.
- `Loan` gets `guarantyFee: Double?`, `collateral: Bool?`, `use: String?`, and `account: MoneyAccount?`.
- `DebtState` gets `application: LoanApplication?` with `kind`, `use`, `decisionDay`, `offer` (a saved `LoanOffer`
  needs Codable), and `expiresDay`.
- New functions in `Model/Debt.swift` or a new `Model/BigLoans.swift`: `microloanBlock()`, `sbaBlock()`,
  `sbaLimit`, `applyForLoan(_:use:)`, `loanApplicationEndDay()`, and `seizeCollateral(for:)`.
- `seizeCollateral` takes store items (status `.inStore`) by market, highest first. It books them in the Losses
  ledger (`Model/Losses.swift`).
- Move the store: a new `moveStore(to:term:takeover:)` in `Model/StoreLease.swift`. It reuses `leaseBuyout`,
  `StoreLocation.upfront`, and the build-out of `signLease`. `CardStoreState.location` and `lease` change. The
  `OpeningPlan` starts again with only the build-out task.
- `RivalMove` (`Model/StoreFloor.swift`) gets `takeoverOffered: Bool?` for the takeover offer.
- Hub: `Hub/LoansView.swift` (two new boxes, and an application row), `Hub/CardStoreView.swift` (the Lease box).

**Tests** (`bigLoans`):

- The microloan opens before the lease with the store requirements met, and pays into the player's own cash.
- With a store, the microloan pays into the business account, and autopay takes the payment from it.
- The SBA limit is the smallest of the three limits, with seeded store reviews.
- The guaranty fee for $100,000 is $1,700. For $200,000 it is $4,500.
- A rate check: a score of 700 and $75,000 gives 12.25%.
- An application sets a decision day. The offer expires after 14 days.
- A partner at 20% with a forced no ends the application.
- A business loan payment never uses the card, with "Card first" on.
- A third miss with collateral takes store stock up to the balance, and the rest goes to collections.
- Closing the store moves an open business loan to the player's own account.

**Tests** (`moveStore`):

- A move charges the buyout, the new rent and deposit, the build-out, and the move fee.
- The store keeps its staff, rating, and level. Awareness drops by 10.
- A move in the notice window returns the old deposit.
- A takeover charges key money and half the build-out, and sets the rent 10% lower.

### Open choices for feature 2

| # | Choice | My recommendation |
| --- | --- | --- |
| 2.1 | One SBA product (7(a) Small), or two (also SBA Express: 50% guarantee, so the fee is lower, up to $500,000) | **One.** Two products with near-equal terms add a screen and little choice. |
| 2.2 | Fixed rate, or a variable rate that moves with a seeded prime walk (as the HYSA rate moves) | **Fixed** first. A variable rate is a good later risk, and `Model/Bank.swift` has the walk. |
| 2.3 | Store history for the SBA loan: 336 days (game) or 2 years (real) | **336 days.** 2 years of game time is long for one run. |
| 2.4 | The large use: move the store (this proposal), buy the building (SBA 504: 10% down, 25-year terms), or a second store | **Move the store now.** A second store is its own large proposal (docs/22 open topic). Buying the building is not in this proposal. |
| 2.5 | An owner's draw limit while an SBA loan is open (draws above the last 28 days of store net need the bank's yes) | **No limit** in the first build. The payment is the risk. Add a limit only if a sim shows that players borrow and draw at once. |

---

## 3. Supplier terms beyond the distributor

Five ways for a supplier to give the player time to pay, or stock with no money down.

| Kind | Who | What the player gets |
| --- | --- | --- |
| A. Real late rules and an early-pay discount | The hobby distributor | A 2% discount for paying in 10 days, and late steps |
| B. Trade terms | The secondary wholesaler | Net 15, then net 30 |
| C. A tab | A game shop at Trusted or Friend | Buy now, pay in 14 or 30 days |
| D. Collector consignment | A collector in the contact book | A lot of cards in the cases, paid only when they sell |
| E. A front | The plug | One order now, paid after it comes |

### 3A. The hobby distributor: real late rules and an early-pay discount

GTS Distribution publishes its terms of sale. The game follows them.

**The rules.**

| Rule | Now | New | Real (GTS) |
| --- | --- | --- | --- |
| First orders | Pay now (Store account) | No change | First orders are by credit card unless the distributor approves terms |
| Credit hold | On the due day | 8 days after the due day | More than 7 days past terms: credit hold |
| Late interest | None | 1.5% a month on the late bill, from 22 days after the due day | More than 21 days past terms: 1.5% a month (18% a year) |
| Collections | Never | From 36 days after the due day. Terms close for 84 days (game) | More than 35 days: a collection agency |
| Early-pay discount | None | 2% off for paying in 10 days, at Preferred and Premier (game) | "2/10 net 30" is a common trade term |

- The bill row shows the discount day and the saving. It also shows the cost of a late payment. To skip a 2%
  discount for 20 more days costs about 37% a year (2 ÷ 98 × 365 ÷ 20). This helps the player decide.
- The ladder review counts a bill as late from the credit hold day, not from the due day.

**The code.**

- `Payable` gets `discountDay: Int?`, `discountRate: Double?`, `interest: Double?`, `holdDay: Int?`, and
  `source: String?`.
- `ladderEndDay()` adds the three late steps. `payPayable` takes the discount before `discountDay`.
- `onCreditHold` reads `holdDay`, not `late`.
- A collection from the distributor uses `sendToCollections(creditor:balance:accrued:)` with the business balance.
- Accessories from the Supplies screen can go on the same terms (`Model/Supplies.swift`).

### 3B. The secondary wholesaler: trade terms

**The rules (game).**

| Step | Needs | Terms | Limit |
| --- | --- | --- | --- |
| Prepay | Now | Pay now | — |
| Net 15 | The seller's permit, 6 paid orders, and 90 days since the first order | Net 15 | $2,500. $1,000 with no store |
| Net 30 | 6 bills paid on time at net 15 | Net 30, with 2/10 | $5,000. $2,000 with no store |

- The late rules of 3A apply. A late bill drops the account one step.
- The secondary wholesaler's bills share the `Payable` list with a `source` of "secondary". The totals in
  `billsOwed` and `netWorth` already count them.
- A late secondary bill does not put the hobby account on credit hold. `onCreditHold` filters by `source`.
- Closing the store keeps the account step, but the limit drops to the no-store value (game).

**The code.** `DistributorAccount` gets `secondaryStep: Int?`, `secondaryPaid: Int?`, and `secondaryOnTime: Int?`,
with `v(.key, nil)` lines in its decoder. `buyWholesale` (`Model/Wholesale.swift`) gets the terms path that
`takeOnTerms` uses.

### 3C. A tab at a game shop

With a store, a game shop at Trusted or Friend sells to the player on a tab. This builds on the shop ties (docs/63).

**What the player does.**

1. At the game shop, the pay choice has a new option: **Put it on the tab**. It shows the tab room and the due day.
2. The shop's Shop to shop box shows the tab balance and a **Pay the tab** button.
3. The Inbox shows the tab 3 days before the due day.

**The rules (game).**

| Level | Limit | Due |
| --- | --- | --- |
| Trusted | $500 | 14 days after the first charge |
| Friend | $1,500 | 30 days after the first charge |

- The tab covers the shelf, the case, the buy-ins, and the emergency case.
- **Late:** standing −10, and the tab closes for 56 days. At 30 days late, the shop takes its store credit from the
  player first, then standing −25, and the tab closes for the run.
- The tab never goes to collections. A local shop uses standing, not a collector.

**The code.** `ShopState` gets `tab: Double?`, `tabDueDay: Int?`, and `tabClosedUntil: Int?`. The shop pay path is
`pay(_:at:credit:label:category:)` in `Model/GameStore.swift`. It gets a tab mode. `buyShopCase` in
`Model/ShopTies.swift` gets the same.

### 3D. Collector consignment

A collector leaves a lot of cards or slabs in the player's store cases. The store pays the collector only when a card
sells.

**What the player does.**

1. A book contact sends an offer to the Inbox. The offer is a lot of 5 to 20 cards or slabs. It shows the market
   total and a last day (7 days, game). Contacts who can offer: a private collector, an estate lead, a vintage dealer, or a big buyer, at
   Trusted or more.
2. The player opens the store screen, Buying tab, Consignment box. The offer shows the lot, the floor price, and the
   cut.
3. The player picks the cut (15%, 20%, or 25%, the cuts of docs/22) and taps **Take the lot**. A higher cut makes the
   collector less likely to say yes.
4. The cards go into the cases. They use card slots.
5. After 60 days (game), the cards that did not sell go back. The morning report says so.

**The rules (game).**

| Rule | Value |
| --- | --- |
| Lot value | $1,000 to $20,000, by the contact's influence |
| Floor price | Each card has a floor of 90% of market. The store cannot sell it for less |
| Cut | 15%: always yes. 20%: 80% yes. 25%: 50% yes |
| Length | 60 days |
| A sold card | The store keeps the cut. The contact gets the rest and +1 point for each $500 sold |
| A stolen card | The store pays the contact the payout, as docs/22 says now |
| The whole lot sells | The contact +5 points, and the next offer comes 14 days sooner |
| How many | One collector lot at a time |

Real: in consignment, a third party sells goods for the owner for a share of the sale. The terms are open to
negotiation. I found no source for card shop rates. The 15% to 25% cuts are the game's own (docs/22).

**The risk and the cost.** The lot takes card slots from the player's own stock for 60 days. Theft costs the full
payout. The floor price can leave cards unsold.

**The code.** `ConsignedCard` gets `ownerID: String?`, `floor: Double?`, `returnDay: Int?`, and `lotID: UUID?`.
`returnOldConsigned()` uses `returnDay ?? dayIn + 28`. `sellConsigned` credits the contact when `ownerID` is set.
The shelf price of a consigned card is the larger of the singles price and the floor. The offer roll goes in
`Model/StoreContacts.swift`.

### 3E. The plug's front (optional)

After 5 clean orders, the plug fronts one order up to $3,000 (game). The player pays 14 days after the cases come.

- When the order vanishes, the player owes nothing. When the cases are seized, the player still owes the plug.
- **Unpaid:** the plug is gone for the run, and the plug makes a callout (`Model/Callouts.swift`) with heat 40
  (game).
- `PlugOrder` gets `fronted: Bool?` and `frontDueDay: Int?`. `PlugState` gets `fronts: Int?`, with a `v(.key, nil)`
  line.

### Tests for feature 3

`supplierTerms`:

- A distributor bill paid by its discount day costs 98% of the bill.
- A bill 8 days late puts the account on hold. At 22 days, the interest starts. At 36 days, a collection account
  opens.
- The secondary wholesaler moves to net 15 after 6 paid orders and 90 days. A late secondary bill does not put the
  hobby account on hold.
- A Trusted shop takes a $400 charge on the tab and blocks a charge that goes over $500.
- A late tab takes 10 standing and closes the tab for 56 days.
- A collector lot puts its cards in the cases. A sale pays the contact the payout and the store the cut. A card does
  not sell under its floor. Unsold cards go back on day 60.
- A plug front that the player does not pay ends the plug and makes a callout.

### Open choices for feature 3

| # | Choice | My recommendation |
| --- | --- | --- |
| 3.1 | The early-pay discount: 2/10 net 30 at Preferred and Premier, or no discount | **Add it.** It gives a real choice between cash and a 2% saving. |
| 3.2 | Secondary wholesaler terms before the store (with the permit, at a lower limit) | **Yes, with the permit.** AJ removed the before-lease freeze. |
| 3.3 | Collector consignment: cards and slabs only, or sealed too | **Cards and slabs only.** `ConsignedCard` holds cards. Sealed consignment needs a new type. |
| 3.4 | The plug's front: build it, or not | **Build it last.** It is small and adds a new risk shape. Skip it if the build runs long. |

---

## 4. Business-to-business deals

Four deals: selling stock to other stores, a bulk buyer on contract, an overstock buyer, and landlord deals.

### 4A. A supply contract with another store

A game shop, or a store out of town, buys a fixed amount of sealed product from the player each 28 days.

**What the player does.**

1. A contract offer comes to the Inbox. It comes from a game shop at Trusted or more, or from a distributor rep
   contact who knows a store out of town. The last day is 7 days (game).
2. The player opens the Business screen. A new **Contracts** box shows the offer: the product, the units each 28
   days, the price, and the number of deliveries.
3. The player taps **Sign** or **Decline**.
4. On each delivery day, the buyer picks up at the store. The game takes the units from the store stock or the back
   room. The business account gets the money.

**The rules (game).**

| Rule | Value |
| --- | --- |
| Product | An in-print sealed product that is not hot on the signing day |
| Units | 6 to 24 each 28 days |
| Price | 64% to 68% of MSRP. That is between the store's cost (54% to 58%) and the secondary wholesaler (72%) |
| Length | 3 or 6 deliveries |
| A short delivery | The player pays 10% of the missing value, and standing (or contact points) −10 |
| Two short deliveries | The contract ends, and standing −20 |

**The risk: the back-door rule.** Real distributors forbid sub-distribution. GTS can close the account of a store that
sells to anyone who resells, and not to end users. The game already has this rule (`backDoorCheck` in
`Model/Distributor.swift`).

- A contract product can turn hot during the contract. Then the Inbox asks the player to choose. **Deliver**: the
  units count as hot product that did not reach customers. **Break**: the player pays the short-delivery penalty.
- A contract of non-hot product does not count in the back-door check.

**The code.** A new `Model/StoreContracts.swift` with `SupplyContract` (`id`, `buyer`, `productID`, `units`,
`price`, `deliveriesLeft`, `nextDay`, `shorts`). `BusinessState` gets `contracts: [SupplyContract]?` and
`contractOffers: [SupplyContract]?`. The delivery runs in `storeDayEnd()` on the inout `s`. A hot delivery calls
`noteAllocationSold(_:offShelf: true)`.

### 4B. A bulk buyer on contract

The game has a one-time bulk buyer now (`Opportunities.swift`, $0.03 to $0.05 a card, 100 cards or more). A contract
makes it steady.

**The rules (game).**

| Rule | Value |
| --- | --- |
| Offer | After the player sells to a one-time bulk buyer twice |
| Price | $35 for each 1,000 cards ($0.035 a card) |
| Pickup | Every 28 days, all bulk groups that the player marks "For the bulk buyer" |
| Minimum | 1,000 cards. Under the minimum, the buyer takes nothing that time |
| Length | 6 pickups, then a new offer |

- The store bulk box sells at $0.10 a card (docs/22), but slowly. The contract is less money for each card, but it
  is steady and it frees space.
- I found no source for Pokémon bulk prices. The contract price stays inside the game's current one-time range.

**The code.** `BusinessState` gets `bulkContract: BulkContract?`. When the player has no store, the contract sits in
`GameData.bulkContract: BulkContract?`, with a `v(.bulkContract, nil)` decoder line. Open choice 4.2 asks which.

### 4C. The overstock buyer

A liquidator buys dead stock: items in the store for 60 days or more (`deadStock` in `Model/StoreFloor.swift`).

**The rules (game).**

| Rule | Value |
| --- | --- |
| Offer | At a month-end review, when dead stock is worth $1,000 or more at market |
| Price | Sealed: 70% of market. Singles and slabs: 50% of market |
| Last day | 7 days, in the Inbox |
| Payment | 7 days after the pickup, into the business account |
| The player's choice | All the dead stock, or only the sealed, or only the singles |

The cost is clear: the player sells at a loss to market. The gain is cash and shelf room now.

**The code.** `BusinessState` gets `liquidatorOffer: LiquidatorOffer?` and `liquidatorPayDay: Int?`. The offer roll
goes in `monthReviewIfDue`. The pickup uses the item removal of the move engine (`Model/MoveItems.swift`).

### 4D. Landlord deals

The lease renewal exists (Accept, Negotiate, or Leave). Four additions.

**1. The Inbox.** The lease offer becomes an Inbox item in the "Your store" section, route `.cardStore`, area
`.today`. The last day is `lease.endDay − Balance.leaseNoticeDays`, the last day to leave with no buyout.
`mustAnswer` is true in the last 14 days. Now the offer shows only in the End Day report and on the store screen.

**2. A longer term at renewal.** The offer box gets a third choice: **Renew for 24 periods**.

| Renewal | Rent | Extra |
| --- | --- | --- |
| Same term (6 or 12 periods) | The offered rent | — |
| 24 periods (game) | The offered rent × 0.90 | The first period of the new term is free |

- A real renewal option sets the terms for a new term. The tenant must tell the landlord before a set day. I found no
  source for the size of free-rent concessions. The 10% and the free period are game choices.
- The risk: the buyout of a 24-period lease is still 3 rents, so leaving costs the same. But the player commits to
  the site for about 2 years.

**3. Rent relief.** The business account can be short for the next rent and overhead. Then the 3-day rent warning
gets a button: **Ask the landlord for relief**.

| Rule | Value (game) |
| --- | --- |
| Chance | 40%, +10% for each full year in the space, +20% with no late rent ever, +15% with a landlord lead contact at Trusted or more |
| A yes | The store pays 50% of the rent for the next 2 periods. The other 50% is due in 6 equal parts with the 6 rents after that |
| A no | Nothing changes |
| How often | Once in each lease term |
| The cost | The term gets 3 more periods (the landlord wants the time). The deferred rent counts in `billsOwed` |

**4. The landlord lead helps.** A landlord lead contact (`ContactKind.landlordLead`) at Trusted or more adds 15% to
the Negotiate chance and to the relief chance. Today the landlord lead only gives a lower rent at the first lease.

**The code.**

- `LeaseOffer` gets `longTerm: Bool?`. `StoreLease` gets `freePeriods: Int?`, `relief: RentRelief?`,
  `reliefUsed: Bool?`, and `lateRents: Int?`.
- `Balance.leaseRentFactor` stays for signing. A new `Balance.leaseRenewLongFactor = 0.90` is for renewal only.
- The store rent charge (in `Model/CardStore.swift`, at the rent day) reads `freePeriods` and `relief`.
- `negotiateLeaseOffer()` adds the landlord lead bonus.
- `inboxItems()` adds the lease offer.

### Tests for feature 4

`b2bDeals`:

- A contract delivery takes the units from the store and pays the business account.
- A short delivery charges 10% of the missing value and takes 10 standing.
- A contract product that turns hot sends an Inbox question. "Deliver" counts the units in the back-door check.
- The bulk contract takes all marked bulk at $35 for each 1,000, and takes nothing under 1,000 cards.
- The overstock offer comes only with $1,000 or more of dead stock. The sale pays 70% for sealed and 50% for singles,
  7 days later.

`landlordDeals`:

- The lease offer shows in the Inbox with the notice-window last day.
- A 24-period renewal sets the rent to 90% of the offer and makes the first period free.
- A relief "yes" charges 50% rent for 2 periods, then adds 1/6 of the deferred rent to each of the next 6 rents.
- Relief works once in a term.
- A landlord lead at Trusted adds 15% to the Negotiate chance.
- A legacy store (no `lease`) shows no offer and no relief button.

### Open choices for feature 4

| # | Choice | My recommendation |
| --- | --- | --- |
| 4.1 | Contract buyers: the two game shops only, or also stores out of town through the distributor rep | **Both.** The game shops are few, and an out-of-town store has no standing to lose. |
| 4.2 | The bulk contract: store only, or also before the store | **Also before the store.** Bulk is a problem from day 1. |
| 4.3 | Rent relief: also when the store has two D or F month-end grades, or only when the rent cannot be paid | **Only when the rent cannot be paid.** That is when a real tenant asks. |
| 4.4 | The 24-period renewal: also at the first lease signing | **Renewal only.** A new tenant has no history with the landlord. |

---

## 5. Build order

Each phase is one commit after `-test` passes. The size is the work for one Coder session: small is under a day,
medium is about a day, large is more.

| Phase | Part | Size | Needs |
| --- | --- | --- | --- |
| 1 | Foundation: `Loan.account` and the business-account autopay (2A), `reportsToBureau`, the month-end net with the cost of goods (choice 1.6), `Payable.source` | Medium | — |
| 2 | Inbox items: the lease offer, distributor bills due in 7 days, and the loan and funding deadlines | Small | 1 |
| 3 | The distributor's late rules and the early-pay discount (3A) | Small | 1 |
| 4 | Landlord deals: the 24-period renewal, rent relief, and the landlord lead (4D) | Medium | 2 |
| 5 | The family loan (1A) | Small | 1 |
| 6 | The revenue advance (1C) | Medium | 1 |
| 7 | The community loan (1D) | Medium | 1 |
| 8 | Partners: value, offers, asks, trust, buyout, and the close (1B) | Large | 1 |
| 9 | The microloan and the SBA loan, with applications, collateral, and the guarantee (2B, 2C) | Large | 1, 8 |
| 10 | Move the store and the lease takeover (2D) | Large | 9 |
| 11 | Secondary wholesaler terms (3B) | Medium | 3 |
| 12 | The game shop tab (3C) | Small | 1 |
| 13 | Collector consignment (3D) | Medium | 2 |
| 14 | Supply contracts, the bulk contract, and the overstock buyer (4A, 4B, 4C) | Large | 2 |
| 15 | The plug's front (3E) | Small | 1 |
| 16 | A funding sim, `-fundingsim`, as `-retailsim` does (`Hub/HubView+Debug.swift`). It runs a store for 2 years with each funding choice and prints the cash, the debt, and the net worth | Medium | 6 to 10 |

Phases 3 to 7 and 11 to 15 do not depend on each other after phase 1. Founders' credit (1E) is not in the order. It
waits for AJ (choice 1.5).

**Balance check.** Run phase 16 before the numbers are final. It must show three things:

- No funding choice is better than no funding in every run. Each one must lose in some runs.
- The SBA coverage rule leaves a store that can pay in an average month and fail in a bad one.
- The revenue advance costs more than the SBA loan for the same money.

---

## 6. Not in this proposal

- **A line of credit of any kind.** This includes the SBA revolving products (CAPLines, the Working Capital Pilot,
  and a revolving SBA Express line). AJ removed the line of credit on 2026-12-01.
- **A second store.** It stays an open topic of docs/22. It needs its own proposal.
- **Buying the building** with an SBA 504 loan (10% down, 25-year terms).
- **Equity crowdfunding** (selling shares to the public). Real equity crowdfunding needs securities filings. The game
  has no model for them.
- **Venture capital and angel rounds with board seats.** Angels invest in companies that can grow very large. A card
  store is not that kind of company. The active partner (1B) covers the "say in the store" part.
- **Preorders and product presales.** AJ rejected them. Founders' credit (1E) waits for AJ.
- **Group breaks, Japanese product, and crack and resubmit.** AJ rejected them.
- **A restricted wallet for loan money**, or a P&L budget. AJ declined a second wallet.
- **Invoice factoring.** The store has no invoices to sell. Its sales are paid at once.
- **Bankruptcy.** It stays an open topic of docs/27.
- **Selling the whole store** to a buyer. It is a good late-game goal, but it needs its own proposal.
- **Changes to the existing business loan, the personal loan, or the card.** Their numbers stay.

---

## 7. Sources

I fetched each page on 2026-12-13.

| Topic | Source | What it gave |
| --- | --- | --- |
| SBA 7(a) limits | https://www.sba.gov/funding-programs/loans/7a-loans | 7(a) up to $5 million. The variable rate caps of base + 6.5%, 6.0%, 4.5%, and 3.0% by size |
| SBA terms for lenders | https://www.sba.gov/partners/lenders/7a-loan-program/terms-conditions-eligibility | SBA Express up to $500,000. Guarantees of 85%, 75%, and 50%. Terms of 10 years or less (25 for real estate). The prepayment penalty only for 15 years or more. Microloans repaid within 6 years. 504: at least 10% equity |
| SBA 7(a) types | https://www.sba.gov/partners/lenders/7a-loan-program/types-7a-loans | 7(a) Small up to $350,000. A turnaround of 2 to 10 business days. No collateral needed up to $50,000 |
| SBA microloans | https://www.sba.gov/funding-programs/loans/microloans | Up to $50,000. The average is about $13,000. Up to 7 years. Usually 8% to 13% |
| SBA rates and fees | https://www.nerdwallet.com/article/small-business/sba-loan-rates (updated 2026-12-09) | The prime rate of 7.25% in December 2026. The fixed and variable maximums. The fiscal year 2027 guaranty fees |
| SBA requirements | https://www.nerdwallet.com/article/small-business/sba-loan-requirements (updated 2026-09-08) | A score of 650+, revenue of $100,000+, 2 years in business. The personal guarantee of owners at 20%+. The SBSS screen ended on 2026-03-01 |
| Revenue-based financing | https://www.nerdwallet.com/article/small-business/revenue-based-financing (updated 2026-03-05) | Repayment caps of 1.2 to 3.0. A revenue share of 1% to 15%, up to 25% |
| Merchant cash advance | https://www.nerdwallet.com/article/small-business/merchant-cash-advance (updated 2026-05-21) | Factor rates of 1.1 to 1.5. A holdback of 5% to 20%. 3 to 18 months. APRs of 40% to 350%. Often $10,000 of monthly sales |
| Square Loans | https://squareup.com/us/en/banking/loans | A fixed share of daily card sales. One fixed fee, no interest. A prepayment does not change the total. Minimums in each offer. No late fees |
| Kiva US | https://www.kiva.org/borrow | $1,000 to $15,000 at 0% with no fees. $1,000 to $3,000 with no proof of registration. 12 to 36 months. The first payment after one month. 5 to 40 private lenders in up to 15 days |
| Kickstarter fees | https://www.kickstarter.com/help/fees | 5% of the money raised. 3% and $0.30 for each pledge. No fees when the goal is not met |
| IRS AFR | https://www.irs.gov/pub/irs-drop/rr-26-24.pdf | December 2026 short-term AFR: 4.60% a year |
| Gift loans | https://www.law.cornell.edu/uscode/text/26/7872 | The $10,000 exception for gift loans between people. Demand loans use the short-term rate |
| Silent partners | https://www.investopedia.com/terms/s/silentpartner.asp | No part in daily work. Liability up to the money put in. Buyout terms in the agreement |
| Distributor terms | https://www.gtsdistribution.com/images/GTS_Terms-of-sale.pdf (revised 2026-04-23) | First orders by credit card. Hold after 7 days late. 1.5% a month after 21 days. Collections after 35 days. Allocation. No sub-distribution. A 2.5% cash discount in the prices |
| 2/10 net 30 | https://corporatefinanceinstitute.com/resources/accounting/2-10-net-30/ | The definition: 2% off for payment in 10 days, else net 30 |
| Trade credit | https://en.wikipedia.org/wiki/Trade_credit | Net 30 and net 60 with early-pay discounts |
| Consignment | https://www.investopedia.com/terms/c/consignment.asp | A third party sells for a share of the sale. Terms are open to negotiation |
| Lease renewal | https://www.investopedia.com/terms/r/renewal-option.asp | A renewal option sets a new term. The tenant tells the landlord before a set day |
| Small business sales | https://www.financialcontent.com/article/bizwire-2026-10-20-bizbuysell-releases-q3-2026-insight-report | The median sale price of $350,000 in Q3 2026. No retail multiple |

### Sources that I could not fetch or that had no number

| Source | Result | What the proposal uses instead |
| --- | --- | --- |
| https://www.bizbuysell.com/insight-report/ | 403 | The 2.5× store value multiple is a game choice |
| https://www.angelcapitalassociation.org/data/ | 403 | No angel deal numbers. The active partner is a game model |
| The SBA SOP 50 10 8.1 (the .docx on sba.gov) | The download returned an HTML page | The 7(a) equity injection rule is not in this proposal |
| https://www.sba.gov/funding-programs/loans/7a-loans/sba-express-loans | 404 | The lender page gave the SBA Express numbers |
| https://www.psacard.com/consignment | 404 | The consignment cuts of docs/22 |
| https://www.loopnet.com/cre-explained/lease/rent-escalation-clauses/ | 403 | The renewal rise of docs/22 stays. The 24-period numbers are game choices |
| Commercial lease concessions (free rent, rent deferral) | No source found | Game choices |
| Pokémon bulk buy prices | No source found | The game's own one-time bulk buyer range |
| Kiva's public round length | Not on the page | 30 days is a game choice |
| Microloan fees | Not on the pages | No fee in the game |
| Microloan term | The SBA pages say 6 years and 7 years | The game uses up to 72 payments of 28 days (about 5.5 years) |

---

## As built: phases 1 to 5 (2026-12-13)

AJ accepted every recommendation on 2026-12-13. Each phase is one commit. Each phase has game tests in the group `funding` (`Hub/GameTests.swift`):
`fundingBusinessLoan`, `fundingBureau`, `fundingPayables` (phase 1), `fundingInbox` (phase 2), `fundingDiscount` and `fundingLateRules` (phase 3),
`fundingRenewal` and `fundingRelief` (phase 4), and `fundingFamily` (phase 5). Every new saved field is Optional, so an old save loads.
Founders' credit (1E) and every line of credit are not built.

### Phase 1: the foundation

- `Loan.account` (Optional `MoneyAccount`) puts a loan on the business account. `LoanOffer.account` sets it at `takeLoan`. The money and the fee go
  into the business account with `.business`, and the card never takes part. `settle` and `payLoan` run on that account (`asBusiness`).
  A short business account misses the payment: the late fee, the score, and the three-miss rule of `settle` apply. The player's own cash does not pay it.
- `Loan.reportsToBureau` is false for a payday loan. `takeLoan`, `settle`, `closeOrKeep`, and the paid-off line in `debtEndDay` move the score only
  when it is true. The debt-to-income check (`installmentPayments`) leaves out a loan that does not report and a loan of the business account.
- The store owes its loans. `businessLoansOwed` is in `businessWorth`. The two money cards put the debt of a business loan on the store card
  (`WorthParts.loans`). The two cards still add up to the net worth.
- `closeBusinessAccount` moves each loan of the business account to the player's own account, and logs it.
- `Payable.source` (Optional). A late bill of another supplier does not put the hobby account on credit hold (`onCreditHold` reads it). No code sets
  it yet: phase 11 does.
- The month-end net needed no change. The audit (A1) already takes off the cost of goods and the card fees. `payInvestor` reads that net.

### Phase 2: the Inbox

- Lease offer: section "Your store", area Today, route `.cardStore`. It goes away when the player accepts.
- Distributor bills: section Bills, route `.business`, button "Pay". A bill shows in its last 7 days. A bill that the business account cannot cover is
  a must-answer. A late bill has no day and is a must-answer.
- Loan payments: section Bills, route `.loans`. A payment shows in its last 3 days, and in its last 7 days when the paying account cannot cover it.
  A short payment is a must-answer.

### Phase 3: the distributor's late rules and the early-pay discount

- A bill on terms has `discountDay` (10 days after the order) and `discountRate` (2%). `payPayable` takes the discount off a payment on or before that day, as one
  `.wholesale` entry. A bill with interest earns no discount. Autopay on the due day pays the whole bill.
- After the due day: credit hold on the 8th day (`late` is set then, and the ladder review counts it then), interest from the 22nd day (1.5% a month, accrued each day
  in `Payable.interest`), and a collection account on the 36th day. The collection uses `sendToCollections` with the bill as the balance and the interest as accrued, and the
  category `.wholesale`. The terms close for 84 days (`DistributorAccount.termsClosedUntil`, with its `decodeIfPresent` line). A payment before that clears the bill.
- `Payable.owed` is the bill with its interest. The totals (`payablesTotal`, the Wallet, the 30-day forecast) use it. The Business screen, the Wallet, and the Inbox show the discount day,
  the saving, and the next late step.

### Phase 4: the landlord deals

- "Renew for 24 periods" (`acceptLeaseOffer(longTerm: true)`): the rent is 90% of the offer, the term is 24 periods, and the first period has no rent
  (`LeaseOffer.longTerm`, `StoreLease.freePeriods`). The buyout stays 3 rents.
- Rent relief (`askLandlordForRelief`): shown in the last 3 days before a rent that the business account cannot pay. Once in each term. A yes: half the rent for 2 periods, the other half in
  6 equal parts with the next 6 rents, and 3 more periods on the term (`StoreLease.relief`, `RentRelief`). The deferred rent is in `billsOwed`, in `businessWorth`, and on the store card. A close by choice pays it.
- A landlord lead at Trusted or more adds 15% to the negotiate chance and to the relief chance (`landlordLeadBonus`).
- `StoreLease.rentPaid` holds the rent that the last rent day charged. The month-end review counts it, so a free period or a relief period does not count a rent that was not paid.
- Inbox: a short rent in the last 3 days before the rent is a must-answer in "Your store".

### Phase 5: the family loan

- `Loan.Kind.family`, `Loan.demandDay`, `DebtState.family` (`FamilyState`: name, used, closed). `ensureFamily` picks the relative once. The Loans screen has a Family box and
  family buttons on the loan row (Pay $100, Pay $500, Pay off).
- $500 to $5,000 in steps of $100, one in a run, 1 hour, 4.6% a year (`Balance.afrShortTerm`), no fee, no score change, due in 336 days. Every 4 weeks, 4% for a call-back, with 28 days to pay.
  On the due day or the call-back day, the game pays the whole balance when the cash is enough.
- A miss: the balance stays, interest stops, the family box closes for the run, no collection account, no score change. The player can still pay the balance.
- Inbox: the loan stays in Bills with its due day or call-back day, and it is a must-answer in its last 28 days.

### Differences from the proposal

- **The month-end net (choice 1.6):** the proposal says that the net has no cost of goods. The audit (A1) fixed it before this build. Phase 1 did nothing for it.
- **The last day of the lease offer (4D):** the proposal says `endDay - leaseNoticeDays` is "the last day to leave with no buyout". In the code, the notice window is the
  last 7 days, so that day is the first day to leave with no buyout. The last day is the day before the term ends, because the renewal runs at the End Day that moves the clock to
  `endDay`. The Inbox uses `endDay - 1`. A bill and a loan payment use the day before the due day for the same reason.
- **`lateRents` (4D):** a missed rent evicts the store, so a late rent never exists. The proposal's "+20% with no late rent ever" would be true for every store. It is now "+20% when the player never asked for relief before"
  (`StoreLease.reliefAsks`). The field `lateRents` is not built.
- **`StoreLease.periods`** is `var` now, because a renewal for 24 periods changes it.
- **Loan.account in 2A:** nothing in phases 1 to 5 puts a loan on the business account. The existing business loan stays on the player's own account (the proposal says that its numbers stay). A test and the
  fixture `bizloan` build one. Phase 6 on (the revenue advance, the microloan, the SBA loan) use it.
- **Inbox before the due day:** the proposal says "distributor bills due in 7 days" and "loan deadlines". The Inbox lists a loan payment only in its last 3 days (7 days when short), so the autopay does not fill the list.

### Choices that the proposal did not decide

- A loan payment that the autopay can cover is shown in the last 3 days, and is not a must-answer.
- Interest on a late distributor bill accrues each day from the 22nd day (1.5% of the bill divided by 28), and the collection takes the interest so far.
- The 2% discount lowers the cash that the bill costs. The cost basis of the items stays at the full price, so the cost of goods in the month review is 2% high for those items.
- A bill that has interest earns no discount.
- Relief: one ask in each term counts even when the landlord says no. The deferral covers the rent only, not the overhead. A close by choice pays the deferred rent. An eviction does not (the deposit is lost).
- The renewal for 24 periods needs the player to choose it before the term ends. With no answer, the lease renews as before.
- The family relative is one of six names, picked at random the first time the Loans screen opens, and kept. The ask is refused when the amount is outside the range or not a multiple of $100.
- The family loan is paid with cash only (no cash advance from the card), and the Wallet bill shows it with the due day.
- The debt of a business loan is on the store card, not the player's card.

### Screenshots

The walker rows are `state-funding-bizloan`, `state-funding-inbox`, `state-funding-bills`, `state-funding-renew`, `state-funding-relief`, `state-funding-family-box`, and `state-funding-family-loan`
(`tools/ui-walk/build_checklist.py`, `docs/ui-screens.md`).

## As built: phases 6 to 8 (2026-12-13)

AJ accepted every recommendation on 2026-12-13. Each phase has game tests in the group `funding` (`Hub/GameTests.swift`): `fundingAdvance` (phase 6),
`fundingCommunity` (phase 7), and `fundingPartners` and `fundingPartnerAsks` (phase 8). Every new saved field is Optional, so an old save loads.
Founders' credit (1E) and every line of credit are not built.

### Phase 6: the revenue advance (`Model/RevenueAdvance.swift`)

- The processor is "Register Capital". The offer needs a store and $10,000 of store sales in the last 28 days. The limit is those sales, to a cap of $50,000, in steps of $500.
  The least is $1,000. One advance is open at a time. The money goes into the business account (`bizLedger`), so the card never takes part.
- The factor is 1.30, less up to 0.10 for the store rating (3.5 stars gives 0, 4.5 stars or more gives the full cut), less up to 0.08 for the months open (6 months or more give
  the full cut). The range is 1.12 to 1.30. The total is the amount times the factor, and it never changes. The Business screen shows the fee, the total, the holdback for each day,
  and an estimated APR. The APR uses the sales pace of the last 28 days and an average balance of half the amount, so a small advance shows a high APR.
- The holdback is 10% of the day's store sales (`StoreDay.revenue`). Each payment splits by the fee share of the total: the principal part is `.loan`, and the fee part is
  `.businessInterest`. The holdback runs two times in one End Day: before `businessDayEnd`, so the month review sees the fee, and after `counterEventsEndDay`, for a sale that
  comes later in the day. `RevenueAdvance.heldDay` and `heldRevenue` make the second run take only the new sales.
- The minimum is 1/12 of the total for each 28 days. At the End Day that ends a period (`debtEndDay` calls `advanceEndDay`), the business account pays a gap. If it cannot, that is a miss.
  The second miss in a row sends the balance (`left`) to collections (`sendToCollections`, with the collection fee, the score loss, and the garnishment). A prepayment (`payAdvance`) pays what is
  left of the total, so it saves nothing.
- The advance is a store debt: `advanceOwed` is in `totalDebt` and in `businessLoansOwed`, so the net worth and the two money cards add up. A close of the store pays the advance from the
  business account first. What it cannot pay goes to collections (`settleAdvanceAtClose`).
- The month review counts the fee part (the `.businessInterest` entries "Revenue advance") in its costs. The principal is not a cost.
- Inbox: in the last 7 days of a period, with a gap, a row "Revenue advance minimum" in Bills (route `.business`). It is a must-answer when the business account cannot pay the gap.

### Phase 7: the community loan (`Model/CommunityLoan.swift`)

- The platform is "Neighbor Lend". $1,000 to $15,000 with a seller's permit, and $1,000 to $3,000 without one, in steps of $100. 13, 26, or 39 payments every 28 days, at 0% and with no fee.
  The lenders needed are 5, plus 1 for each $400 above $1,000, at most 40 ($1,000: 5, $5,000: 15, $15,000: 40).
- The private round runs 15 days. Each book contact at Regular or more joins each day with a chance of 20% times the rapport (0 to 1). Each 1,000 followers is one more lender, and each of them joins each
  day with 8%. When enough have joined, the public round runs up to 30 days. It fills each day with 3% plus 1.5% for each reputation tier. A round that runs out ends with no loan and no cost.
- A filled round pays the amount as one `.loan` entry into the business account when the player has a store (`Loan.account = .business`), and into the player's own account with no store.
  The loan has `Loan.lenderIDs`, the contacts who lent. It does not report to the credit bureau.
- A miss has no late fee and no score change. Each contact who lent loses 10 points. Three misses in a row are a default: each lender loses 25 more points, reputation falls by 20,
  `DebtState.communityBlocked` stops all later community loans, and the balance stays with no due day (`Loan.inDefault`). It never goes to collections. The player can still pay it.
- Inbox: a row "Community loan round" in Bills while a round runs (not a must-answer). The loan payments use the loan rows of phase 2.

### Phase 8: the partners (`Model/StorePartners.swift`)

- The store value is the larger of the assets (`businessWorth`) and 2.5 times the yearly net. The yearly net is the net of the last 12 month-end reviews, scaled to 12 when there are fewer. A store that
  lost money has no earnings value.
- "Look for a partner" needs an open store, less than 2 partners, 5% of room under the 49% limit, and a store value of $1,000 or more. The offers come in 7 days. 1 to 3 offers come, from the contact book
  first (a big buyer, a private collector, or a vintage dealer, with influence 3 or more, at Regular or more). The rest are people that the game makes. Each offer has a kind (silent or active), money that is 10% to 40% of
  the value in a round number (`Money.dealRound`), a share to the whole percent (money / (value + money), and an active partner uses 80% of the value), and 7 days to answer. The game keeps the share
  inside the room that is left under the 49%. An offer with no answer runs out with no cost.
- A partner is an `Investor` with a name, a kind, and the other Optional fields. All partners and the lease investor hold at most 49%. The money goes into the business account as `.startingCapital`.
- The month-end review pays each partner its share of a profitable month (`payPartners`), after the lease investor. A loss pays nothing. A share that the business account cannot pay carries (`Investor.owed`).
- The buyout is the share times the store value today times 1.1, in a round number, plus any share that was owed. The business account pays it. The equity part is `.startingCapital`, and the owed share is a business cost.
- The active partner sends one ask at each month-end review, from the store's weakest number, with 7 days to answer. Trust starts at 50. A done ask gives +10, a no gives −15, no answer gives −20.
  At trust 0 the partner wants out: the buyout is due in 56 days. On the last day the business account pays it. If it cannot, the amount goes to collections as a debt to the partner.
- The close of the store pays each partner its share of what is left in the business account, after the deficit is covered, the lease buyout and the deposits are paid, and the owed shares are paid
  (`payPartnersAtClose`). It is `.startingCapital`. The lease investor gets nothing at the close.
- Inbox: an offer, an ask that waits (a must-answer), an ask that runs, and a partner who wants out (a must-answer), in "Your store".

#### The accounting that I chose

- A partner's money is capital (`.startingCapital`), not income. A buyout and the part of a close that goes to a partner are `.startingCapital`: they buy back equity, so they are not a cost.
- A partner's share of a month's profit posts as `.businessCosts`. The proposal says this with a reason and no source. I checked the IRS page on partnerships
  (https://www.irs.gov/businesses/small-businesses-self-employed/partnerships): a partnership does not pay income tax, the profit passes through, and each partner reports its own share. So the part of the profit
  that goes to a partner is not the player's income, and the player pays tax on the player's own part. The ledger entry is the way that the game takes the partner's part out of the player's taxable profit.
  The page does not say that a distribution is a deductible expense, so this is the game's model of a pass-through, not a deduction. The lease investor's share already posts this way (docs/71, A7).
  If AJ wants a share to count as a distribution that the player is still taxed on, change the category of "Partner profit share" to a category that income tax does not read.
- A partner's money and share never change net worth by more than the cash that moved. There is no liability for the partner's equity (the lease investor has none either). A test checks this for the money in, a share, a buyout, and the close.

### Differences from the proposal

- **Tournament ask (1B):** the proposal says "Run one more tournament this month". The code has a weekly Friday tournament that is on at the start, and an optional league. The ask is now "Run the league and the tournament this month". It is done
  when both are on at the end of its 28 days. The reward ("Store XP +10% for that event") is `Balance.partnerEventXP` (5 XP, one event's XP).
- **The ask effects (1B):** "the channel gets +20% effect while it runs" is +20% on the awareness that marketing holds up, for 4 weeks after the ask is done (`partnerMarketingBoost`).
  "Rating +0.1 a week" is `BusinessState.rating` plus a bonus that grows 0.1 each week for 4 weeks, and ends at once if the singles price goes up again. "Loyalty +3" is one step of `nudgeLoyalty`.
- **Where the revenue advance shows (1C):** on the Business screen, not the Loans screen, as the proposal says. It sits in the Investors and partners area, under the investor box.
- **`payInvestor(net:)` (1B):** the proposal says that it pays the partners too. It pays the lease investor only. `payPartners(net:)` pays the partners. Both run in the month review.
- **The 7-day rule of the offers:** the proposal says "offers come in 7 days" and "a last day (7 days)". The offers come at the End Day that moves the clock to day 7. Their last day is the 7th day after that.
- **The close (1B):** "the game pays the lease buyout first" is the lease buyout to the landlord, which `closeStore` already pays before `closeBusinessAccount`. It is not the lease investor's buyout.
- **The month-end net (1C):** the fee of the advance is counted in the month-end costs, which the proposal says. The month-end net did not count the interest of any loan before, so this is the first interest in it.

### Choices that the proposal did not decide

- Revenue advance: the factor curve above. The least is $1,000. A default makes no block on a new advance. A close pays the advance from the business account and sends the rest to collections. The holdback runs after the sales of the day.
  A minimum that the holdback did not reach counts what the player paid early.
- Community loan: the join chances and the public round chance above. A round cannot be cancelled. The followers are not saved as contacts, so only the contacts lose points. A defaulted loan keeps no due day, and a payment
  of it must come from the player.
- Partners: the offers need an open store (the grand opening is past). A silent partner has no trust and never asks, so it never wants out. An accepted ask that is not done by its last day costs 10 trust. The ask days after a yes are 7
  (restock, marketing, prices) and 28 (cash, events). The cash and events asks are checked on their last day only. A partner at trust 0 gets no new ask. The buyout on the last day is paid by the game when the account can pay it.
  Offers are made one at a time from the room that is left. A contact that is a partner keeps its book place and gets no extra points.
- The Business screen "Investors and partners" box replaces the Investor box. It also shows the store value.

### Screenshots

The walker rows are `state-funding-advance-offer`, `state-funding-advance-open`, `state-funding-community-box`, `state-funding-community-round`, `state-funding-community-default`,
`state-funding-partners-offers`, `state-funding-partners-signed`, `state-funding-partners-out`, and `state-funding-partners-inbox` (`tools/ui-walk/build_checklist.py`, `docs/ui-screens.md`).

## As built: phases 9 and 10 (2026-12-13)

AJ accepted every recommendation on 2026-12-13: one SBA product (7(a) Small), a fixed rate, 336 days of store history, move the store as the large use, and no
limit on owner's draws. Every new saved field is Optional, so an old save loads. A second store, buying the building, and every line of credit are not built.

### Phase 9: the microloan and the SBA loan (`Model/BigLoans.swift`, `Hub/BigLoansView.swift`)

Game tests, group `funding` in `Hub/GameTests.swift`: `fundingMicroloan`, `fundingSba`, and `fundingBigLoanDefault`.

- **The application.** `DebtState.application` (`LoanApplication`) holds one application. The steps: it waits for the decision (7 days for a microloan, 10 days for an SBA loan),
  then an offer (`BigLoanOffer`) that stays open for 14 days, or a no that waits until the player reads it. The application lowers the score by 5. The decision looks at the requirements again.
  The player picks the amount and the term when the player signs. An offer that runs out costs nothing. The Loans screen has a Microloan box and an SBA loan box.
- **The microloan** ("Main Street Microloan Fund"). The player needs a seller's permit, a score of 600 or more, and no debt in collections. Before a store, the player must also meet the
  landlord's requirements of docs/22. The limit is the smaller of $50,000 and half a year of card sales at the pace of the last 91 days, less the business loans and microloans now, in steps of $500.
  It is 0 under $5,000. The rate is 8% at 720 or more, 10.5% at 650 or more, and 13% at 600 or more. The terms are 24, 48, and 72 payments. There is no fee. The money goes into the business account
  with a store, and into the player's own account before one. The loan has collateral at all times.
- **The SBA loan** ("Summit Community Bank"). Requirements: an open store, 12 month-end reviews (336 days), $100,000 of store sales in those reviews, a score of 650 or more, no debt in collections,
  no rent relief, and a limit of $25,001 or more. The limit for a term is the smallest of $350,000, half of the store sales of the last 12 reviews, and the coverage limit, down to $1,000. The coverage
  limit is the largest amount whose payment, with the payments of the other business loans, stays at 80% of the average net of the last 3 reviews. The rate follows the size (the SBA maximum:
  15.25%, 14.25%, 13.25%, 12.25%), less 2% at 720 or more and 1% at 680 or more. The terms are 39, 65, and 91 payments. The guaranty fee is 2% of the 85% part up to $150,000, and 3% of the 75%
  part above it. The money comes the next day, less the fee, into the business account (`LoanApplication.signed`, `SignedLoan`). The use (Move the store, Stock, Pay off debt) shows on the loan
  and in the ledger label.
- **The guarantee.** The player guarantees both loans. A partner with 20% or more must guarantee an SBA loan. A silent partner says no with a chance of 30%, and a no ends the application at once
  (the 5 points stay). An active partner says yes. The loan records the guarantors (`Loan.guarantors`).
- **A default.** The missed-payment rules of `settle` apply (late fee, score, three misses). The third miss calls `seizeCollateral` (the loan has `collateral`: a microloan always, an SBA loan above
  $50,000). The lender takes items at 50% of market, the highest first, while the next item fits in the balance that is left. The value pays the balance, and then the interest. The pool is the store stock
  (`.inStore`, with a store) or the player's own stock at home (with no store). A fake, a missing item, a kept item, an item in the collection, and an item at a show are not in it. What is left goes to
  collections with the collection fee, and the collector garnishes the player's pay.
- **Net worth.** A microloan changes net worth by 0. An SBA loan changes it by the guaranty fee. A seizure lowers it by 50% of the market of the items.
- **The Inbox.** An application, an offer, and a signed loan are rows in Bills (none is a must-answer). A microloan or an SBA loan with a missed payment stays in Bills as a must-answer, with the default
  rule in its text.

#### Differences from the proposal (phase 9)

- **No late rent (2C):** a missed rent evicts the store (see phase 4), so a late rent never exists. The requirement "No late rent" is met unless rent relief is open. Relief is rent that the store paid late.
- **The 336 days:** the code counts 12 month-end reviews (12 times 28 days), not days since the opening.
- **The limit for each term:** the coverage limit depends on the term and the rate, so the offer holds a limit for each term. The headline limit is the largest.
- **The rate follows the size.** The offer holds the cut for the score, and the rate is set when the player picks the amount.

#### Choices that the proposal did not decide (phase 9)

- A microloan needs no 91 days of history. The limit formula alone sets the sales need: a limit of $5,000 needs $10,000 of card sales a year.
- The amount of an SBA loan goes in steps of $1,000, so the least that the player can pick is $26,000. The rule is still "above $25,000".
- The coverage limit counts the payments of every loan on the business account, a business loan, a microloan, and an SBA loan. It does not count the revenue advance.
- A lender that seizes stock skips an item that is worth more than the balance left, and takes a cheaper one.
- A partner who guarantees a loan has no duty in a default.
- The microloan has a collateral lien with a store and before one. With no store, the pool is the player's own stock at home. After a close, an open loan keeps its lien on the player's stock at home.
- The 5-point application cost is paid at the application. Signing costs no more.

### Phase 10: move the store, and the lease takeover (`Model/StoreMove.swift`, `Hub/StoreMoveView.swift`)

Game tests, group `funding`: `fundingMove` and `fundingTakeover`.

- **Where.** The Setup tab of the store screen has a "Move the store" box under the Lease box. It shows the term (6 or 12 periods) and each other location with its rent, build-out, traffic,
  and the whole cost. "Move here" asks for a second tap ("Confirm the move"). The business account must hold the whole cost, less the old deposit that comes back.
- **The cost.** The old lease: the buyout of `leaseBuyout(_:)` (zero in the last 7 days of the term), and any rent that the landlord deferred (relief). The old deposit comes back only with no buyout
  (a ledger entry `.storeSetup`). The new lease: the first rent (with the space factor), a deposit of one rent, the build-out of the new location, and $1,500 for the move.
- **The new lease.** `CardStoreState.location`, `leaseDay`, and `deposit` are `var` now. The lease is new: the term, the end day, the rent, and `rentPaid`. The store opens 7 days later (`openDay`). The rent
  cycle and the month-end review cycle start at the move. `movedFrom` and `movedDay` (Optional) say that the store moved.
- **The build-out.** The opening plan starts again with the license, the inspection, and the register done, so the only work left is the build-out. The store sells nothing until `openDay`. The grand opening
  rule (+50% for 7 days) and its awareness gain run again. Awareness drops by 10 at the move. The vending machine of the store waits while the store is closed (`vendingEndDay`).
- **Every item goes with the store.** An item of the store keeps its status (`.inStore`, `.stockroom`, the back room flag, the showcase flag, and a keep tag), because the store is one thing and the status does not name a
  place. `placement(of:)` gives the same place, area, owner, and tag before and after the move, and each item gets a line in its trail ("Moved with the store to ..."). The consigned cards, the machine,
  the fixtures, the bigger unit, the staff, the rating, the loyalty, the events, the partners, and the distributor account stay. A test runs the 6 End Days of the build-out and checks the items and the machine each day.
- **Net worth.** A move changes net worth by the buyout, the first rent, the build-out, the move, and the old deposit when the landlord keeps it. The new deposit is an asset (`leaseDepositHeld`), so it changes nothing. A deferred
  rent was a bill already, so paying it changes nothing. In the notice window, net worth changes only by the first rent, the build-out, and the move.
- **The lease takeover.** When a rival shop with a life closes at a month-end review (`floorDayEnd`), `RivalMove.takeoverOffered` is true for 14 days from its closing day. The offer is in the Inbox ("Your store")
  and at the top of the move box. The rent is 10% under the location's rent for the term, the build-out is 50%, and the key money is 3 rents (of the rent that the store pays). The space is the rival's location.
- **The Inbox.** A takeover offer (not a must-answer), and "Moving from ... to ..." during the build-out (not a must-answer).

#### Differences from the proposal (phase 10)

- **Fixtures and the bigger unit go with the store.** The proposal says that the space upgrades and the docs/22 fixtures reset. AJ's brief for this build says that the back room, the shelves, and the showcase must go to the
  new place, and no item may be lost. A reset would leave items with no back room and more items than shelf slots. So fixtures, the store upgrades, and the bigger unit (`growth.space`) stay. The $1,500 for the move pays for
  moving them. The rent still follows the space factor. To make them reset, clear `fixtures` and `growth.space` in `moveStore`, and move the items that no longer fit with `moveItems`.
- **No `moveItems` call.** An item of the store keeps its status, so no item needs to move. The trail line and `placement(of:)` are the record.
- **The landlord lead.** A landlord lead's rent cut (`perks.landlordCut`) is for the first lease only. A move does not use it.
- **`takeoverOffered`** is set at the closing and cleared when the player takes the space. The window runs from the closing day, not from the day of the news.

#### Choices that the proposal did not decide (phase 10)

- The store must be open (past its build-out) to move. A second move in the build-out is blocked. A move is blocked while a store item is out at a show.
- A rival that closed at the same place as the store is a takeover too (the space next door).
- The term is 6 or 12 periods, as at the first lease. The new lease has no investor change and no relief.
- The rent that the landlord deferred is due at the move, as it is at a close by choice.
- The $1,500, the key money, and the deposit are `.storeSetup` entries. The first rent is `.storeRent`.
- The customer deposits and the special orders stay with the store.

### Screenshots (phases 9 and 10)

The walker rows are `state-funding-micro-apply`, `state-funding-micro-offer`, `state-funding-sba-gaps`, `state-funding-sba-apply`, `state-funding-sba-offer`, `state-funding-sba-loan`, `state-funding-sba-inbox`,
`state-funding-move-options`, `state-funding-move-takeover`, `state-funding-move-building`, and `state-funding-move-inbox` (`tools/ui-walk/build_checklist.py`, `docs/ui-screens.md`).

## As built: phases 11 to 15 (2026-12-13)

AJ accepted every recommendation on 2026-12-13: secondary wholesaler terms before the store with the seller's permit (3.2), collector consignment of cards and slabs only (3.3), the plug front built last (3.4),
contract buyers both the game shops and out-of-town stores (4.1), and the bulk contract before the store (4.2). Every new saved field is Optional, so an old save loads. Each phase has game tests in the group `funding`
(`Hub/GameTests.swift`): `fundingSecondary` (11), `fundingTab` (12), `fundingCollector` (13), `fundingContracts`, `fundingBulkContract`, and `fundingOverstock` (14), and `fundingPlugFront` (15).
Founders' credit (1E) and every line of credit are not built.

### Phase 11: the secondary wholesaler's terms (`Model/SecondaryTerms.swift`, `Buy/SecondaryTermsViews.swift`)

- The steps are Prepay, Net 15, and Net 30 with 2/10. Net 15 needs the seller's permit, 6 paid orders, and 90 days since the first order. Net 30 needs 6 bills paid on time at net 15. The End Day moves the account up.
  The limit is $2,500 at net 15 and $5,000 at net 30 with a store, and $1,000 and $2,000 with no store. A store that closes keeps the step, and the limit drops to the no-store value.
- A bill has `Payable.source` "secondary". The late rules of phase 3 run on it, with one change: on the 8th day a late secondary bill drops the account one step and sets the paid-order count and the on-time count to 0, so the climb is earned again.
  It never puts the hobby account on credit hold (`onCreditHold` reads the source), and it does not count in the quarterly review (`lateThisQuarter`). Interest starts on the 22nd day. On the 36th day a collection account opens, and
  `secondaryClosedUntil` closes the secondary terms for 84 days. The hobby terms stay open.
- The hobby credit limit reads `hobbyPayablesTotal`, so a secondary bill does not use the hobby room. `payablesTotal`, `billsOwed`, and the net worth count every bill.
- The toggle "Buy on net terms" is the same field as the hobby toggle (`DistributorAccount.useTerms`). The distributor screen has a Trade terms box (the step, the limit, what the next step needs, the bills, and Pay). The Inbox sends a secondary bill to the distributor
  screen. The Wallet names the supplier.

### Phase 12: a tab at a game shop (`Model/ShopTab.swift`)

- A game shop at Trusted gives a tab of $500 due 14 days after the first charge, and at Friend $1,500 due after 30 days. The pay choice "Put it on the tab" (`GameStore.payOnTab`, not saved) is on the shelf screen and the shop screen. It covers the shelf, the case, the buy-ins,
  and the emergency case. The Shop to shop box shows the tab, the rule, and Pay the tab.
- A charge posts the purchase to the business account in its own category, and a `.wholesale` credit posts back, as the hobby terms do. The business account does not move until the tab is paid. The tab is in `billsOwed`, in `businessWorth`, and on the store money card (`WorthParts.tabs`).
- The End Day pays a tab that is due when the business account can pay it. A late tab costs 10 standing and closes the tab for 56 days. At 30 days late the shop takes its store credit first, standing falls 25 more, and the tab is closed for the run. A tab never goes to collections.

### Phase 13: collector consignment (`Model/CollectorLots.swift`)

- A book contact (a private collector, an estate lead, a vintage dealer, or a big buyer) at Trusted can send a lot: 5 to 20 cards and slabs, worth $1,000 to $20,000 by influence. The roll is 6% each day when no offer waits and no lot stands.
  The offer lasts 7 days. The player picks 15%, 20%, or 25%. The collector says yes with 100%, 80%, or 50%. A no ends the offer. The lot needs free card slots and takes them for 60 days. One lot at a time.
- A card of the lot is a `ConsignedCard` with `ownerID`, `floor` (`Money.dealRoundUp` of 90% of market), `returnDay`, and `lotID`. `shelfPrice` never gives less than the floor. `returnOldConsigned` uses `returnDay`.
- **The books.** A sale pays the store its cut as a `.sale` entry. The rest is held as a `.deposit` entry (not income), and a `ConsignPayout` records the debt. The business account pays it 7 days after the sale. A payout that the account cannot pay costs the contact 10 points once, and the store
  pays it when the cash comes. The payouts are in `billsOwed`, in `businessWorth`, and on the store money card (`WorthParts.payouts`). The cut is the player's income, and the held money is not. The close of the store pays every payout first (`payConsignPayoutsAtClose`).
- The contact gains 1 point for each $500 sold and 5 points when the whole lot sells. The next offer then comes 14 days sooner (28 days otherwise).
- **Not the player's asset.** A lot card is not in `data.raw`, so net worth, the worth cards, the keep tags, the floor runner, and every sell path never see it. The lot uses card slots (`storeCardsUsed`), so the runner has less room and never moves a lot card. `keepBlock` says "It is not your card. It belongs to the collector." A test checks net worth before and after a lot, the runner, and the keep tag.

### Phase 14: contracts, the bulk contract, and the overstock buyer

**Supply contracts (`Model/StoreContracts.swift`, `Hub/ContractsView.swift`).**

- Buyers: a game shop at Trusted or more, and (with a hobby account) a store out of town through the distributor rep. The offer rolls 5% each day, one offer at a time, at most 2 contracts. The product is in print and not hot. Units: 6, 12, 18, or 24 each 28 days. The price is 64% to 68% of MSRP for one unit. 3 or 6 deliveries.
- A delivery takes the units from the shelf, the back room, or the stockroom (not a case, not a kept, listed, held, or fake unit). The business account gets the money with a `.sale` entry. A buyer with a resale certificate pays no sales tax. The day record gets the sale and the cost of goods.
- A short delivery pays for the units that went. It costs 10% of the missing value (`.businessCosts`) and 10 points (the shop's standing, or the rep's points for a store out of town). The second short in a row ends the contract and costs 20 points. A close of the store breaks every contract (10 points each).
- **The back-door rule.** A contract product that turns hot raises a must-answer question in the Inbox and on the Business screen. Deliver: the units go and `noteAllocationSold(_:offShelf: true)` counts them as hot product that did not reach customers. Break, or no answer: it is a short delivery with nothing delivered.
  A non-hot delivery never touches the back-door records.

**The bulk contract (`Model/BulkContract.swift`).** After two sales to a one-time bulk buyer, the card club offers a contract. Every 28 days it takes every group marked "For the bulk buyer" (`BulkGroup.forBuyer`), at $35 for each 1,000 cards, when the marked cards are 1,000 or more. The pay is in cents and comes at once into the player's own account.
It runs 6 pickups, and then a new offer comes. The offer and the contract show on the Bulk tab of Inventory and on the Business screen. A group page has the switch.

**The overstock buyer (`Model/Overstock.swift`).** On a month-end day, when the dead stock is worth $1,000 or more at market, a liquidator offers to buy it for 7 days: 70% of market for sealed, 50% for singles and slabs. The player picks All, Sealed only, or Singles only. The pickup is at once. The pay comes 7 days later into the business account as a `.sale` entry with no sales tax.
The store books the sale and the cost of goods on the pickup day. The pay that waits is a receivable on the store money card (`WorthParts.receivable`) and in `owedToPlayer`. Dead stock leaves out an item that is held, in the showcase, listed online, kept, or a known fake. Sealed units from the hobby account count as off-shelf hot product.

### Phase 15: the plug's front (`Model/PlugFront.swift`)

- After 5 clean orders, the plug fronts one order of up to $3,000 (`orderFromPlug(_:cases:front:)`). One front is open at a time. Nothing is paid when the order goes in. The debt starts when the cases come, and it is due 14 days later. A short shipment lowers the debt, and nothing is refunded.
  The End Day pays the debt with the player's own cash when the cash covers it. The plug takes cash only.
- A vanish takes the waiting order, and the player owes nothing. A seizure leaves the debt. A miss ends the plug for the run (`PlugState.goneForRun`), starts a true "Greed" callout with heat 40 (`startCallout`, forced), and leaves the debt with no due day and no interest. The player can pay it at any time.
- The debt is in `billsOwed` and on the personal money card (`WorthParts.plug`). The Wallet and the Inbox show it.

### Differences from the proposal

- **Contract and overstock prices are in cents.** The task says to round face-to-face amounts with `Money.dealRound`. A contract price, the overstock price, and the bulk price are numbers on paper, not a haggle at the table. A round number cannot sit inside the 64% to 68% range of a unit price
  (a $49.99 box at 66% is $33, and the nearest round numbers are $30 and $35). The only round numbers in these phases are the collector floor (`Money.dealRoundUp`, the least that the store takes) and the bulk pay of $35 for each 1,000 cards.
- **The bulk contract is in `GameData` for every player**, with a store or not. The proposal puts it in `BusinessState` with a store.
- **The bulk contract counts each pickup,** also a pickup that took nothing. The proposal does not say.
- **Net 15 and net 30 share the toggle of the hobby terms** (`useTerms`). The step moves with the paid orders in `secondaryPaid`, and the proposal's three fields gain `secondaryFirstDay` and `secondaryClosedUntil`.
- **A late secondary bill resets the counts.** The proposal says only "drops the account one step".
- **The tab does not cover a saved item** (`pickUp`). The proposal lists the shelf, the case, the buy-ins, and the emergency case.
- **The 30-days-late tab keeps the part that the credit did not pay.** The proposal says that the shop takes its store credit and standing falls. It does not say what happens to the rest. The rest stays owed, with no due day, and the player can pay it.
- **Collector offers have no distributor-rep source.** The proposal lists a private collector, an estate lead, a vintage dealer, or a big buyer. These are the contacts of the book, at Trusted.
- **The collector payout** is a new debt of the store (the task asked for a liability). The proposal says only that the contact gets the rest.
- **The plug front debt starts at delivery.** The proposal says "pays 14 days after the cases come". A vanished order then leaves no debt, as the proposal says.
- **Phase 16 (`-fundingsim`) is cancelled: AJ stopped it on 2026-12-13, because one full run took about 2 hours. The balance check in section 5 did not run.** The task did not ask for it.

### Choices that the proposal did not decide

- **Secondary terms:** an order counts as a paid order when it ships (a prepaid order) or when its bill is paid (an order on terms). A missing shipment does not count. The no-store limit follows `data.cardStore`, so the build-out of a moved store counts as a store.
- **Tab:** the tab is not offered below Trusted, and a charge over the room is refused with a notice (the cash does not pay instead). The End Day pays the tab on the due day when the business account can pay it. The standing and the closing apply once, on the first End Day after the due day.
- **Collector:** the lot comes from `VendorFloor` prints. A third of the cards are slabs. The yes roll comes when the player takes the lot. A collector that says no takes the lot away. A lot of a store that moves goes with the store (the consigned cards already do).
- **Contracts:** a game shop and a store out of town have one contract each at a time. The delivery takes the dearest units by cost first. An unanswered hot question breaks the delivery. Two short deliveries mean two in a row.
- **Bulk contract:** the buyer takes the marked groups of the player's own bulk only (`data.bulk`), not the store's bulk box. After a decline or a lapse, a new offer comes with the next sale to a one-time buyer.
- **Overstock:** the offer comes only on a month-end day. The quote reads the dead stock again at the pickup, so a sale during the 7 days changes it. A close of the store brings the pay at once.
- **Plug front:** a front is paid with cash only. A new front needs the first one paid. A miss leaves the debt and does not lower the plug's trust (it is gone).

### Review fixes (2026-12-13)

Two code reviews of phases 11 to 15 found defects. These are the fixes. Test: `fundingReview` in `Hub/GameTests.swift`.

- **The rent comes first.** The month review pays the partners and the lease investor, and the End Day pays the collectors
  and the tabs, before `storeRentDue`. These payments now keep the next rent and overhead in the business account
  (`bizAffordBeforeRent`, `rentHeldAtEndDay` in `Model/BusinessAccount.swift`). A share that the account cannot pay
  beside the rent carries in `owed`. A collector payout that cannot be paid is late, as before. A tab that cannot be paid
  stays open. I chose this over a move of the payments after the rent, because the month review and the order of the End
  Day stay as they are. The rent is held only on the End Day that charges it. The tab runs after the day moves, so it
  passes `dayMoved`. The player can still pay a tab by hand with the whole account.
- **A share that is owed is a bill.** `partnersOwed` (the lease investor and the partners) is in `billsOwed`, in
  `businessWorth`, and in `WorthParts.partners` (the store money card, "Partner shares"). The two money cards add up to
  net worth. `businessWorth` counts the liquidator pay that waits (`liquidatorOwed`) as an asset, so the store value and the
  buyout price do not read low for 7 days after a pickup.
- **The close.** The partners split what is left after the distributor bills, the shop tabs, the store credit, and the
  business sales tax (`payPartnersAtClose`). A share that was owed is still paid first.
- **The holdback.** The pay of a liquidator and of a supply contract is not a card sale. `StoreDay.outsideRevenue`
  (Optional) records it. The holdback base and `storeSales28` (the advance limit) leave it out. The month review, the
  card fees, and the SBA store sales still count it, because it is store income. The holdback never takes more than the
  business account holds. A missed holdback shows at the end of the period as a gap in the minimum.
- **The advance at the close** uses the player's own cash after the business account, before collections (A2).
- **Contracts** deliver store stock only (the shelf and the back room of the store). The player's own stockroom units stay
  theirs.
- **The Inbox** shows the End Day of the due day as the last day for a contract delivery, a bulk pickup, and a collector
  payout. A collector payout row says "could not pay it" only after the End Day tried.
- **Buttons.** "Decline" uses `PillStyle`, as "Sign" and the other buttons of its pair do.
- **The plug.** The vanish line does not count a fronted order as prepaid money. A fronted order that vanishes costs
  nothing and leaves no debt.
- **Not changed: the shop tab and the owner's draw.** The review said that the tab pays for items that go to the player's own
  stock. The tab covers stock buys (the shelf, the case, the buy-ins). In this game, every stock buy by the business
  lands in the player's inventory first, and the player moves it to the store. The distributor, the shop case, and the
  business card work the same way, and docs/71 (A11) books a draw only for a buy of the player's own life. The model has
  no owner flag for an item at home. A draw for every tab buy would be wrong, and a limit to store items would end the tab.
  The question stays open for AJ.

### Seam review fixes (2026-12-13)

Test: `seamFixes` in `Hub/GameTests.swift`.

- **The rent comes before more payments.** The distributor autopay (`ladderEndDay`, after the day moves), the forced buyout of a
  partner who wants out (`partnersEndDay`), and the short-delivery penalty (`contractsEndDay`) now use `bizAffordBeforeRent`.
  The review said that the penalty checks `bizAfford`. It did not: it posted with no check. A penalty that the account
  cannot pay beside the rent now goes to collections, as a buyout does. A late bill only costs a credit hold on day 8, so
  the rent wins.
- **The Inbox follows the End Day order.** A loan payment, the advance gap, a distributor bill, a collector payout, and a
  shop tab read the account less `rentHeldAtEndDay()`. The loans and the advance run after `storeRentDue` (in `debtEndDay`),
  so the rent is out of the account before they run. A row that will miss says so and is a must-answer.
- **Hot product on the delivery day.** The Inbox row and `ContractsView` read `contractHotQuestion`, which reads the market now
  and `hotAsk`. The player answers Deliver or Break before the End Day that delivers.
- **Badges.** A row that the player answers on the Business screen has the area `.business`: the supply contract rows,
  the overstock offer, and the partner rows. It does not badge a store tab. The Business row of the Today tab shows the
  count (`InboxSummary.storeBusiness`), and the Today tab badge adds it.
- **Offers from an End Day.** An End Day runs before the day moves, so an offer that it makes starts tomorrow. The
  collector offer, the contract offer, the overstock offer, and the new bulk offer after the last pickup give their full
  7 days (`startDay` on `makeCollectorOffer` and `makeContractOffer`).
- **The binder.** A kept copy fills a slot only when no other copy can (`binderSpares` sorts it last, and `binderBlock`
  refuses it when another copy exists).
- **A seizure is a sale.** `seizeCollateral` books a sale at the seizure value and a settlement of the same amount, on the
  account that owns the stock (the business account with a store, else the player's account). The cash does not move, as
  in a pawn forfeit. Income tax counts the sale.
- **The Inbox** lists the online listings (`onlineListing`) of items in the store, the back room, and the storage unit that
  end within 2 days, and the keep tags that end within 2 days.

### Screenshots (phases 11 to 15)

The walker rows are `state-funding-secondary-steps`, `state-funding-secondary-terms`, `state-funding-secondary-inbox`, `state-funding-tab-box`, `state-funding-tab-late`, `state-funding-tab-inbox`, `state-funding-collector-offer`, `state-funding-collector-lot`,
`state-funding-collector-inbox`, `state-funding-contract-offer`, `state-funding-contract-active`, `state-funding-contract-inbox`, `state-funding-bulk-offer`, `state-funding-bulk-active`, `state-funding-bulk-group`, `state-funding-overstock-offer`, `state-funding-overstock-pay`,
`state-funding-plug-open`, `state-funding-plug-front`, `state-funding-plug-miss`, and `state-funding-plug-inbox` (`tools/ui-walk/build_checklist.py`, `docs/ui-screens.md`).

## Removed (2026-12-14)

AJ asked on 2026-12-14: "Do we need the whole funding thing?" and then said: "Remove all". The commits of the removal are, in order: the B2B
deals (shop tab, collector lots, supply contracts, bulk contract, overstock buyer, plug front), the supplier terms (the distributor's
late rules and 2/10 discount, the secondary wholesaler's net terms), the landlord deals and the store move, the loans (family, community,
microloan, SBA, revenue advance, loans on the business account), the partners, and the migration with its test.

### Features removed

- The family loan, the community loan, the microloan, the SBA loan (applications, collateral, seizure, the guarantee), and the revenue advance.
- Partners: offers, asks, trust, buyouts, shares, `partnersOwed`, and the close split.
- The store move and the lease takeover.
- The landlord deals: the 24-period renewal, rent relief, and the landlord lead bonus.
- The distributor late rules (day 8, 22, and 36), the 2/10 early-pay discount, and the secondary wholesaler's net terms.
- The game shop tab, collector consignment, supply contracts, the bulk contract, the overstock buyer, and the plug's front.
- Their screens, Inbox rows, badges, walker rows, UI fixtures, and game tests.
- The new files: `Model/RevenueAdvance.swift`, `CommunityLoan.swift`, `StorePartners.swift`, `BigLoans.swift`, `StoreMove.swift`, `ShopTab.swift`,
  `CollectorLots.swift`, `StoreContracts.swift`, `BulkContract.swift`, `Overstock.swift`, `PlugFront.swift`, `SecondaryTerms.swift`, and the views
  `Hub/BigLoansView.swift`, `Hub/StoreMoveView.swift`, `Hub/ContractsView.swift`, and `Buy/SecondaryTermsViews.swift`.

### Behavior that returned to its state before funding

- A loan pays from the player's own cash, and its money goes to the player's own account. The business loan is on the player's own account again.
  The Loans screen, the Wallet, and the two money cards (`WorthParts`) are as they were. The store owes no loan.
- The distributor has net 30 terms with a credit hold on the due day. There is no discount, no late interest, no collection step, and no closed terms.
  The secondary wholesaler takes prepaid orders only.
- The lease renewal is Accept, Negotiate, or Leave. The negotiate chance is 50% plus 10% for each full year. The month review counts the plain rent.
  `StoreLease`, `CardStoreState.location`, `leaseDay`, and `deposit` are fixed again.
- The lease investor is the only investor. It is not in `billsOwed`, and it is not a share that the money cards show.
- The plug takes prepaid orders only. A game shop sells for cash or store credit only. The consignment of a customer has no owner floor.
- A game shop's emergency case is paid by the business account only. The Business screen has no advance, contract, or overstock box.

### What stays

- The business loan, the personal loan, payday loans, the pawn shop, the credit card, the lease renewal, the distributor net-30 terms, the lease
  investor, and the plug's prepaid orders.
- The audit fixes of docs/71 and AJ's decisions in it.
- The Inbox rows for the lease offer, the distributor bills, the loan payments, and the short store rent. They are Inbox coverage (docs/69-ui-audit.md).
- `Loan.reportsToBureau`: a payday loan does not change the credit score. It fixed an existing rule.
- The rent hold (`rentHeldAtEndDay`, `bizAffordBeforeRent`). Three staying features use it: the lease investor's share, the distributor autopay, and the
  Inbox row of a distributor bill.
- The keep-tag, binder, and Inbox listing fixes of the seam review (a kept item stays out of the pawn shop, a binder fill takes the spare copy, and the
  Inbox lists the online listings and keep tags that end soon). Test: `keptItemChecks`.
- Keep tags, the Floor runner, theme binders, round deals, the UI audit, and set sections.

### The save migration (`Model/FundingMigration.swift`)

> History. Phase 0 of the influencer and mystery pack build deleted `Model/FundingMigration.swift`, `FundingLegacy`,
> and `migrateFunding`. A save with an old schema version is deleted at load (`GameData.currentSchema`). The text
> below records the design of that time.

AJ's save was played with funding, so it can hold open funding items. The game types no longer have their fields, and a decoder ignores unknown keys, so the
save loads. `FundingLegacy` reads the old items from the raw JSON, and `migrateFunding` settles each one once at load (`GameStore.adoptSave`). It writes a log
line for each item. The old loan kinds (family, community, microloan, SBA) still decode: they load as a personal loan.

| Open item | What the migration does |
| --- | --- |
| A family, community, microloan, or SBA loan on the business account | It becomes a business loan with the same balance left. Your own cash pays it. No collateral, no guarantee. |
| The same loans on the player's own account | They become a personal loan with the same balance left. |
| A loan with a due day far ahead, or a missed payment (a family loan, a defaulted community loan) | The due day is in 28 days. The missed count and the past-due amount are 0. The balance stays. |
| A regular loan that sat on the business account | It stays a business loan. Your own cash pays it. |
| The revenue advance | It becomes a business loan for what is left of the total (the fee is in it), at 0%, in 12 payments. |
| An open community round, or a loan application | It ends. No money moved for it. A signed SBA loan that did not fund yet is cancelled with no cost. |
| A partner | The business account buys the partner out at what the partner put in (`.startingCapital`). An unpaid share is paid first. |
| A secondary wholesaler bill | It is paid now from the account that owed it (the business account with a store). |
| A distributor bill with late interest | The interest joins the amount of the bill. The discount is gone. |
| A game shop tab | It is paid now from the business account (your own account with no store). |
| A plug front | It is paid now from your own cash. |
| A collector's lot | Its cards go back to the collector. A payout that the store held is paid now from the business account. |
| A supply contract, the bulk contract, a liquidator offer | It ends with no penalty. |
| A liquidator payment that waits | It is paid now into the business account. |
| The rent that the landlord deferred | It is paid now from the business account as a bill. |
| A store move in progress | **The move finishes at once** (the simpler path). The costs were paid at the move already, so no money moves. The store opens today. |

When an account is short, it pays what it holds. A business account that is short takes your own cash next, with a transfer, as audit fix A2 does. The rest becomes a
debt in collections, with its fee and its score cost (`sendToCollections`).

Net worth: every item above is neutral, because each one was a debt or an asset of the old books and it becomes the same cash, the same loan, or the same debt.
The one exception is the capital of a partner. The old books held no debt for it, so net worth falls by the capital when the partner is bought out. Test:
`fundingRemoval` (`Hub/GameTests.swift`) loads a save with one of each open item and checks that the save loads, that net worth changes only by the partner capital,
and that every item is settled. It also checks a second load, a save with no funding items, and a short account.

