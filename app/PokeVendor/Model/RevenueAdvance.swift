import Foundation

// The revenue advance (docs/proposals/business-funding.md, 1C). The store's card processor lends against the store's sales. It takes a
// share of each day's store sales until the fixed total is paid. The money and the payments use the business account, and the card never
// takes part. The principal is a loan, so it is not income. The fee part of each payment is business interest.

extension Balance {
    /// The store sales of the last 28 days that the processor wants, and the most that it lends.
    static let advanceMinSales = 10_000.0
    static let advanceCap = 50_000.0
    /// The smallest advance, and the step of the amount.
    static let advanceMin = 1_000.0
    static let advanceStep = 500.0
    /// The total is the amount times a factor. The factor falls from the top with a good rating and with months open.
    static let advanceFactorMax = 1.30
    static let advanceFactorMin = 1.12
    static let advanceFactorRatingCut = 0.10
    static let advanceFactorMonthsCut = 0.08
    static let advanceFactorMonths = 6
    /// The share of each day's store sales that the processor takes.
    static let advanceHoldback = 0.10
    /// The minimum for each 28 days is this part of the total.
    static let advancePeriods = 12
    /// Misses in a row that make a default.
    static let advanceMissesToDefault = 2
    static let advanceProcessor = "Register Capital"
}

/// An open advance. `total` is the whole amount to pay back. Nothing in it changes after the offer.
struct RevenueAdvance: Codable, Hashable {
    let amount: Double
    let total: Double
    var paid = 0.0
    /// The share of each day's store sales that the processor takes.
    let holdback: Double
    let startDay: Int
    /// The first day of the 28 days that the minimum counts, and what the processor took in them.
    var periodStartDay: Int
    var periodPaid = 0.0
    /// Periods in a row that missed the minimum.
    var misses = 0
    /// The day, and the store sales of that day, that the holdback took its share of. The holdback runs twice in one End Day.
    var heldDay: Int?
    var heldRevenue: Double?

    var left: Double { ((total - paid) * 100).rounded() / 100 }
    var fee: Double { ((total - amount) * 100).rounded() / 100 }
    /// The least that the processor must take in each 28 days.
    var minimum: Double { (total / Double(Balance.advancePeriods) * 100).rounded() / 100 }
    /// What this period still lacks of the minimum. Zero when the holdback reached it, or when less than that is left.
    var gap: Double { max(0, min(minimum - periodPaid, left)) }
    /// The last day of the period: the End Day of this day checks the minimum.
    var periodLastDay: Int { periodStartDay + Balance.loanCycleDays - 1 }
}

@MainActor
extension GameStore {
    private func advanceCents(_ value: Double) -> Double { (value * 100).rounded() / 100 }

    var advance: RevenueAdvance? { data.debt.advance }
    /// What the store still owes the processor. It is a store debt, the same as a loan of the business account.
    var advanceOwed: Double { data.debt.advance?.left ?? 0 }

    /// The store sales of the last 28 days. The pay of a liquidator and of a supply contract is not in it.
    var storeSales28: Double {
        guard let s = data.cardStore else { return 0 }
        return storeDays(s, last: Balance.loanCycleDays).reduce(0) { $0 + $1.revenue - ($1.outsideRevenue ?? 0) }
    }

    func advanceBlock() -> String? {
        guard data.cardStore != nil else { return "The processor lends to a store. Open one first." }
        if data.debt.advance != nil { return "You have an advance open. Pay it off first." }
        let sales = storeSales28
        if sales < Balance.advanceMinSales {
            return "The processor wants \(money(Balance.advanceMinSales)) of store sales in the last \(Balance.loanCycleDays) days. You have \(money(sales))."
        }
        return nil
    }

    /// The most that the processor lends: the store sales of the last 28 days, to a cap, in steps.
    var advanceLimit: Double {
        guard advanceBlock() == nil else { return 0 }
        return (min(Balance.advanceCap, storeSales28) / Balance.advanceStep).rounded(.down) * Balance.advanceStep
    }

    /// The factor of the offer: 1.30 at the top, less up to 0.10 for the store rating (from 3.5 to 4.5 stars) and up to 0.08 for
    /// the months that the store has run (up to 6 months).
    var advanceFactor: Double {
        let rating = min(1, max(0, (business.rating - 3.5) / 1.0))
        let months = Double(min(business.months.count, Balance.advanceFactorMonths)) / Double(Balance.advanceFactorMonths)
        return ((Balance.advanceFactorMax - Balance.advanceFactorRatingCut * rating - Balance.advanceFactorMonthsCut * months) * 100).rounded() / 100
    }

    /// The estimated APR of an advance, at the sales pace of the last 28 days. The fee is fixed, and the balance falls as the processor
    /// takes its share, so the average balance is half of the amount.
    func advanceAPR(amount: Double) -> Double {
        let daily = storeSales28 / Double(Balance.loanCycleDays)
        guard amount > 0, daily > 0 else { return 0 }
        let total = advanceCents(amount * advanceFactor)
        let days = total / (daily * Balance.advanceHoldback)
        return (total - amount) / amount * 2 * Balance.interestYearDays / days
    }

    /// The player takes an advance. The money goes into the business account.
    @discardableResult
    func takeAdvance(_ amount: Double) -> Bool {
        guard advanceBlock() == nil, hasBusinessAccount, amount >= Balance.advanceMin, amount <= advanceLimit,
              amount.truncatingRemainder(dividingBy: Balance.advanceStep) == 0 else { return false }
        let total = advanceCents(amount * advanceFactor)
        let a = RevenueAdvance(amount: amount, total: total, holdback: Balance.advanceHoldback, startDay: data.day, periodStartDay: data.day)
        bizLedger(amount, .loan, "Revenue advance · \(Balance.advanceProcessor)")
        data.debt.advance = a
        log("Took a revenue advance of \(money(amount)) from \(Balance.advanceProcessor). You pay back \(money(total)). The processor takes \(Int(Balance.advanceHoldback * 100))% of each day's store sales, and at least \(money(a.minimum)) every \(Balance.loanCycleDays) days. The money is in the business account.",
            cash: amount)
        save()
        return true
    }

    /// Books a payment to the processor from the business account. The fee part is a business cost. The rest is principal.
    private func bookAdvance(_ a: inout RevenueAdvance, _ amount: Double, label: String) {
        let take = advanceCents(min(amount, a.left))
        guard take >= 0.01 else { return }
        let fee = a.total > 0 ? advanceCents(take * a.fee / a.total) : 0
        let principal = advanceCents(take - fee)
        if principal > 0 { bizLedger(-principal, .loan, "\(label) · principal") }
        if fee > 0 {
            bizLedger(-fee, .businessInterest, "\(label) · fee")
            data.debt.interestPaid += fee
        }
        a.paid = take >= a.left - 0.001 ? a.total : advanceCents(a.paid + take)
        a.periodPaid = advanceCents(a.periodPaid + take)
    }

    /// The player pays the processor early. The total does not change, so a prepayment saves nothing.
    func payAdvance(_ amount: Double) {
        guard var a = data.debt.advance else { return }
        let amount = advanceCents(min(amount, a.left, max(0, businessCash)))
        guard amount >= 0.01 else { return }
        bookAdvance(&a, amount, label: "Revenue advance")
        log("Paid \(money(amount)) to \(Balance.advanceProcessor).\(a.left < 0.01 ? " The advance is paid off." : "")", cash: -amount)
        data.debt.advance = a.left < 0.01 ? nil : a
        save()
    }

    /// The holdback: the processor takes its share of the day's store sales. It runs when the day's sales are known, and again after the
    /// last store hook, so a sale that comes later in the same End Day pays its share too. Call it with the business account active.
    func advanceHoldbackDay() -> [String] {
        guard var a = data.debt.advance, let s = data.cardStore else { return [] }
        let today = data.day
        // The pay of a liquidator and of a supply contract is not a card sale: the processor does not take a share of it.
        let day = s.history.last { $0.day == today }
        let revenue = max(0, (day?.revenue ?? 0) - (day?.outsideRevenue ?? 0))
        let held = a.heldDay == today ? (a.heldRevenue ?? 0) : 0
        a.heldDay = today
        a.heldRevenue = revenue
        // The holdback never takes more than the business account holds. A gap shows at the end of the period, as a minimum miss.
        let take = advanceCents(min(a.left, max(0, revenue - held) * a.holdback, max(0, businessCash)))
        var lines: [String] = []
        if take >= 0.01 {
            bookAdvance(&a, take, label: "Revenue advance")
            if a.left < 0.01 { lines.append("The holdback paid off the advance from \(Balance.advanceProcessor).") }
        }
        data.debt.advance = a.left < 0.01 ? nil : a
        return lines
    }

    /// The end of a 28-day period: the holdback must have reached the minimum. A gap comes out of the business account. When it cannot pay,
    /// that is a miss, and two misses in a row are a default: the balance goes to collections. The player gave a personal guarantee.
    func advanceEndDay() -> [String] {
        guard var a = data.debt.advance, data.day - a.periodStartDay >= Balance.loanCycleDays else { return [] }
        var lines: [String] = []
        let gap = a.gap
        if gap >= 0.01 {
            if bizAfford(gap) {
                bookAdvance(&a, gap, label: "Revenue advance · minimum")
                a.misses = 0
                lines.append("The store's sales did not reach the minimum of the advance. The business account paid the gap of \(money(gap)).")
            } else {
                a.misses += 1
                if a.misses >= Balance.advanceMissesToDefault {
                    lines.append("You missed the minimum of the advance twice. \(Balance.advanceProcessor) sent \(money(a.left)) to collections, and you gave a personal guarantee.")
                    lines.append(sendToCollections(creditor: Balance.advanceProcessor, balance: a.left, accrued: 0))
                    data.debt.advance = nil
                    return lines
                }
                lines.append("The business account could not pay the gap of \(money(gap)) in the advance. That is a miss. A second miss in a row sends the balance to collections.")
            }
        } else {
            a.misses = 0
        }
        a.periodStartDay += Balance.loanCycleDays
        a.periodPaid = 0
        data.debt.advance = a.left < 0.01 ? nil : a
        return lines
    }

    /// The store closes with an advance open. The business account pays what it can, and then the player's own cash. The rest goes to
    /// collections, the same as an unpaid store bill. Runs before the deficit is covered (`closeBusinessAccount`).
    func settleAdvanceAtClose(storeName: String) -> String? {
        guard var a = data.debt.advance else { return nil }
        let owed = a.left
        let pay = advanceCents(min(owed, max(0, businessCash)))
        if pay >= 0.01 { bookAdvance(&a, pay, label: "Revenue advance · close") }
        // The player's own cash covers the gap first, as it does for any short business account (`coverBusinessDeficit`).
        let own = (min(a.left, max(0, data.cash)) * 100).rounded(.down) / 100
        if own >= 0.01 {
            addLedger(-own, .transfer, "Covers the advance · \(storeName)", account: .personal)
            addLedger(own, .transfer, "From your own account", account: .business)
            bookAdvance(&a, own, label: "Revenue advance · close")
        }
        let rest = a.left
        data.debt.advance = nil
        var line = "\(storeName) closed with \(money(owed)) of the advance open."
        if pay >= 0.01 { line += " The business account paid \(money(pay))." }
        if own >= 0.01 { line += " \(money(own)) came from your own account." }
        if rest >= 0.01 { line += " " + sendToCollections(creditor: Balance.advanceProcessor, balance: rest, accrued: 0) }
        return line
    }
}
