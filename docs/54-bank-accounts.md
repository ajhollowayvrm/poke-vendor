# Bank accounts

**Status: built (2026-12-03).** Checking, bank savings, and a high-yield savings account (HYSA)
(`Model/Bank.swift`, `Hub/BankView.swift`).

AJ asked for bank accounts with HYSAs on 2026-12-03. AJ chose: a HYSA and bank savings, rates that move slowly, real
checking fees, and interest that counts in the income tax.

## The accounts

| Account | Where | APY at the start | A move to checking | A move in |
| --- | --- | --- | --- | --- |
| Checking | The player's bank | none | — | — |
| Bank savings | The player's bank | 0.50% | instant | instant |
| HYSA | An online bank | 4.10% | 1 business day | 1 business day |

- **Checking** is the cash the player spends. It is the old cash. Every buy, bill, and paycheck uses it.
- The player opens bank savings and the HYSA on the Bank screen, at no cost and with no minimum.
- Savings money is not spendable. The player moves it to checking first.
- A move to or from the HYSA leaves at once and arrives at End Day of the next business day. A move on Friday,
  Saturday, or Sunday arrives on Monday.
- The start rates are the real figures of November 2026: the top no-minimum HYSA paid about 4.10% APY, and the
  national average savings rate was about 0.56% to 0.64%.

## Interest

- Interest accrues each day on the balance at End Day: the balance × the APY ÷ 365.
- On the 1st of each month, the month's interest goes into the account. The ledger shows it as **Interest earned**.
- Interest is taxable income. The quarterly income tax counts it.

## Rates that move

On the 1st of each month, each rate takes one step of a seeded walk, as the gas price does. A reload gives the same
rates.

| Account | Step a month | Floor | Ceiling |
| --- | --- | --- | --- |
| HYSA | −0.15% to +0.10% | 3.00% | 5.00% |
| Bank savings | −0.05% to +0.05% | 0.25% | 0.80% |

The HYSA step leans down a little, because banks cut rates in late 2026.

## Checking fees

- Checking has a **$12 monthly fee** on the 1st. The real average in 2026 was about $14.
- A paycheck in the month before (direct deposit) waives the fee.
- A lowest checking balance of at least **$1,500** at each End Day of the month also waives it.

## Overdraft protection

When the checking cash is short for a bill that the game pays on its own (rent, living costs, a life bill), bank
savings covers the gap first, for a **$10 transfer fee**. Then the card's cash advance covers what is left, as before.
The HYSA is at another bank, so it cannot cover a bill.

## Net worth

Both savings accounts and the HYSA money on its way count in net worth and in the hub's Cash tile detail.
