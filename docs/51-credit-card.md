# The Credit Card

**Status: built** (`Model/CreditCard.swift`, `Hub/CreditCardViews.swift`, hooks in `Model/BusinessAccount.swift`,
`Model/Debt.swift`, and `Model/GameStore.swift`). AJ asked for this on 2026-12-01:

- "Ok, now let's introduce the concept of debt. It comes from a credit card probably."

AJ's choices: every run starts with a card; the card pays for buys and for bills; the statement follows real card
rules; the player can upgrade the card, up to a business purchase card with better rewards.

The other debt (loans, payday loans, the pawn shop, and collections) is in
[27-debt-and-loans.md](27-debt-and-loans.md).

## The cards

| Card | Issuer | APR | Limit | Cash back | Annual fee | To get it |
| --- | --- | --- | --- | --- | --- | --- |
| Starter card | First Step Bank | 27.99% | $1,000 | None | None | Every run starts with it |
| Cash back card | First Step Bank | 23.99% | $2,500, or $5,000 at a score of 740+ | 1.5% on every buy | None | Score 670+, 3 on-time payments in a row |
| Business purchase card | Merchant Trust | 20.99% | 2 × the card sales of the last 91 days, $5,000 to $25,000 | 3% on sealed product, wholesale, and supplies; 2% on the rest | $95 a year | Score 700+, 3 on-time payments in a row, the seller's permit, $1,000 of sales in 91 days |

- An upgrade changes the card. It keeps the balance, the statement, and the payment record. It does not lower the
  score. The limit never goes down.
- A missed payment that is not paid blocks an upgrade.
- The annual fee goes on the card on the day of the upgrade, and then every 364 days.
- The business card is paid from the business account when the player has one. Its interest and fees are a business
  cost, so they lower the income tax.

## Paying with the card

The card is a money account. A buy on the card raises the card balance. The cash does not change.

- **Pay with:** one setting for the whole game, with three choices. It is on the card box, on the store screens, and on
  each vendor at a show. AJ asked for the card everywhere on 2026-12-01, and for the card and cash together in every
  buy on 2026-12-02.
  - **Cash:** cash pays. When the cash is short for a bill, a cash advance can pay the gap.
  - **Card first:** the card pays what its room allows, and cash pays the rest.
  - **Cash first:** cash pays what it can, and the card pays the rest, with no cash advance fee.
- A split cost makes two ledger entries with the same category: "· on card" and "· in cash".
- With Card first or Cash first, a buy is possible when the cash plus the card's room covers it. This covers store
  runs, game shops, shows, flea markets, meets, trades, collections, fees, upgrades, vending machines, auction house
  shipping, rush supplies, and rent. At a show, the header shows "Cash + card". A refund of a sale is a sale
  reversal, so it never goes on the card (docs/71-financial-audit.md, A5).
- **Cash only:** debt payments, pawn payments, taxes, transfers, and the money that comes off a sale (payment fees and
  sale reversals) never go on the card. Their buttons check the cash only.
- **The Buy screen:** the "Pay from" picker has Cash, Business (with a store), and Card. Online stores, case splits,
  supplies, the plug, drawings, and auction bids pay from it. Card pays with the card first, and cash pays the rest.
- **The graders:** "Graders charge the card" on the card box, or the graders picker in Finances.
- **Cash advance:** with "Cash advance" on, when the cash is short for a payment that the card cannot take directly, the
  card pays the gap as cash. This covers loan and payday payments and the tax that comes due, and rent and bills in
  the Cash mode. The fee is 5%, at least $10. A cash advance ends the grace period. The card never pays
  itself, the pawn shop, or collections.
- **No line of credit:** the card replaced it on 2026-12-01 (see
  [27-debt-and-loans.md](27-debt-and-loans.md#the-line-of-credit-removed)).
- The business account never uses the card. Store costs stay on the business account.
- A buy on the card keeps its ledger category, so income tax counts it as a cost on the day of the buy. A payment to
  the card is a transfer: it is not a cost and not income.
- A refund goes back the way the buy paid. The card part goes back to the card, and its cash back comes off. The rest goes
  to the account that paid. This covers cancelled Pokemon Center and Target.com orders, missing distributor shipments,
  and short plug shipments.
- **The graders** follow the card rules of the account they charge. The Card account pays with the card, then cash.
  The player's own account follows the Pay with choice. PSA bills, CGC and BGS fees, and the authenticator all split.
- **The distributor** before a store follows the Pay with choice. With a store, the business account pays it, and the
  card is never used.
- **Business costs** (the license, the buzz, the investor buyout, distributor bills) check the business account only.
- **The lease** is cash only, because the seed money is a transfer into the business account.

## The statement

- A statement comes every 28 days. The first one comes 28 days after the card opens.
- The statement adds the interest of the month, the annual fee, and the cash back (as a credit).
- The minimum payment is 1% of the statement balance, plus the interest and the fees, and not less than $25. A
  statement under $25 has a minimum of the full statement.
- The payment is due 21 days after the statement.

## The grace period and interest

- A new card has the grace period: new buys accrue no interest.
- When the player pays the whole statement by the due day, the card keeps the grace period.
- When the player pays less, the card loses the grace period. Then the whole balance accrues interest every day, at
  APR ÷ 364. The next statement adds it.
- The grace period comes back when the player pays a whole statement by its due day.

## Autopay and missed payments

- Autopay is **Minimum** at the start. The player can pick **Statement** or **Off**.
- On the due day, autopay pays what is left of the minimum or the statement, as much as the cash allows.
- A minimum paid in full by the due day is on time: the score goes up by 4, and the on-time count goes up by 1.
- A minimum not paid adds a late fee: $30, or 5% of the minimum when that is more. The score drops (−45 the first
  time, −25 after). The on-time count goes back to 0.
- The third missed payment in a row closes the card. The balance goes to collections, with the collection fee. The
  run never gets a new starter card.
- The morning report warns 3 days before the due day. The calendar shows the statement days and the due day.

## The credit score

The card balance against the card limit lowers the score that lenders see: more than 30% is −15, more than 70% is −35.

## The Loans screen

The **Credit card** box is under the credit score. It shows the card, the balance, the credit that is available, the
APR, the statement, the due day, and the grace period. It has the payment buttons (the minimum, the statement, and
the whole balance), autopay, the three switches, the cash back so far, the better cards with what each one needs,
and the last 8 card entries.
