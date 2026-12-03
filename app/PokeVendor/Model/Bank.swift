import Foundation

// Bank accounts (docs/54-bank-accounts.md): checking is the cash. Bank savings and a HYSA earn interest, and the
// player moves money between them and checking. The HYSA is at an online bank, so a move takes 1 business day.

extension Balance {
    /// The start rates (APY): the real figures of November 2026.
    static let hysaStartAPY = 0.041
    static let savingsStartAPY = 0.005
    /// The monthly step of each rate, and its floor and ceiling.
    static let hysaStep = -0.0015...0.0010
    static let hysaRange = 0.03...0.05
    static let savingsStep = -0.0005...0.0005
    static let savingsRange = 0.0025...0.008
    /// The checking fee, and what waives it: a paycheck in the month, or a lowest balance at or above the minimum.
    static let checkingFee = 12.0
    static let checkingFeeWaiverBalance = 1_500.0
    /// The fee for an overdraft transfer from bank savings.
    static let overdraftTransferFee = 10.0
}

/// A savings account.
enum SavingsKind: String, Codable, CaseIterable, Hashable, Identifiable {
    case savings, hysa

    var id: String { rawValue }
    var name: String { self == .hysa ? "HYSA" : "Bank savings" }
    var longName: String { self == .hysa ? "High-yield savings (online bank)" : "Bank savings" }
    /// A move to or from the HYSA takes 1 business day.
    var instant: Bool { self == .savings }
}

/// Money on its way between checking and the HYSA.
struct BankTransfer: Codable, Identifiable, Hashable {
    var id = UUID()
    let amount: Double
    /// True: from checking to the HYSA. False: from the HYSA to checking.
    let toSavings: Bool
    let arriveDay: Int
}

struct BankState: Codable, Hashable {
    /// The open savings accounts and their balances.
    var balances: [SavingsKind: Double] = [:]
    /// Interest that accrued this month. The 1st pays it into the account.
    var accrued: [SavingsKind: Double] = [:]
    var transfers: [BankTransfer] = []
    /// The rates now (APY). Nil: the start rate.
    var rates: [SavingsKind: Double] = [:]
    /// The lowest checking balance at an End Day this month, for the fee waiver.
    var monthLow: Double?
    /// The interest that the player earned in all, for the Bank screen.
    var earned = 0.0

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        balances = (try? c.decodeIfPresent([SavingsKind: Double].self, forKey: .balances)) ?? [:]
        accrued = (try? c.decodeIfPresent([SavingsKind: Double].self, forKey: .accrued)) ?? [:]
        transfers = (try? c.decodeIfPresent([BankTransfer].self, forKey: .transfers)) ?? []
        rates = (try? c.decodeIfPresent([SavingsKind: Double].self, forKey: .rates)) ?? [:]
        monthLow = try? c.decodeIfPresent(Double.self, forKey: .monthLow)
        earned = (try? c.decodeIfPresent(Double.self, forKey: .earned)) ?? 0
    }
}

@MainActor
extension GameStore {
    var bank: BankState { data.bank }

    func isOpen(_ kind: SavingsKind) -> Bool { data.bank.balances[kind] != nil }
    func savingsBalance(_ kind: SavingsKind) -> Double { data.bank.balances[kind] ?? 0 }

    /// The money in savings, with the HYSA money on its way. Net worth counts it.
    var savingsTotal: Double {
        SavingsKind.allCases.reduce(0) { $0 + savingsBalance($1) } + data.bank.transfers.reduce(0) { $0 + $1.amount }
    }

    func apy(_ kind: SavingsKind) -> Double {
        data.bank.rates[kind] ?? (kind == .hysa ? Balance.hysaStartAPY : Balance.savingsStartAPY)
    }

    func openSavings(_ kind: SavingsKind) {
        guard !isOpen(kind) else { return }
        data.bank.balances[kind] = 0
        log("Opened \(kind == .hysa ? "a high-yield savings account at an online bank" : "a savings account at your bank") at \(percent(apy(kind))) APY.")
        save()
    }

    /// The next business day after today, when a HYSA move arrives.
    var nextBusinessDay: Int {
        var day = data.day + 1
        while day % 7 >= 5 { day += 1 }
        return day
    }

    /// Why the player cannot move `amount` into or out of savings now, or nil.
    func transferBlock(_ amount: Double, kind: SavingsKind, toSavings: Bool) -> String? {
        guard isOpen(kind) else { return "Open the account first" }
        guard amount >= 0.01 else { return "Pick an amount" }
        if toSavings { return data.cash >= amount - 0.001 ? nil : "Checking has \(money(max(0, data.cash)))" }
        return savingsBalance(kind) >= amount - 0.001 ? nil : "\(kind.name) has \(money(savingsBalance(kind)))"
    }

    /// Moves money between checking and savings. Bank savings moves at once. The HYSA arrives on the next business day.
    func transfer(_ amount: Double, kind: SavingsKind, toSavings: Bool) {
        let amount = cents(amount)
        guard transferBlock(amount, kind: kind, toSavings: toSavings) == nil else { return }
        if toSavings {
            addLedger(-amount, .transfer, "To \(kind.name)", account: .personal)
            if kind.instant {
                data.bank.balances[kind, default: 0] += amount
            } else {
                data.bank.transfers.append(BankTransfer(amount: amount, toSavings: true, arriveDay: nextBusinessDay))
            }
        } else {
            data.bank.balances[kind, default: 0] = cents(savingsBalance(kind) - amount)
            if kind.instant {
                addLedger(amount, .transfer, "From \(kind.name)", account: .personal)
            } else {
                data.bank.transfers.append(BankTransfer(amount: amount, toSavings: false, arriveDay: nextBusinessDay))
            }
        }
        let when = kind.instant ? "" : " It arrives on \(GameCalendar.date(nextBusinessDay).text)."
        log("Moved \(money(amount)) \(toSavings ? "to \(kind.name)" : "from \(kind.name) to checking").\(when)")
        save()
    }

    /// Covers a gap in checking from bank savings, for the transfer fee (overdraft protection). It moves what it can, so
    /// the card covers the rest. The HYSA is at another bank, so it cannot. Returns true when checking now holds `amount`.
    func overdraftFromSavings(_ amount: Double, for what: String) -> Bool {
        let gap = amount - data.cash
        guard gap > 0.001, isOpen(.savings) else { return false }
        // The gap rounds up to the cent, so the move always covers it.
        let need = (gap * 100).rounded(.up) / 100
        let moved = cents(min(need, savingsBalance(.savings) - Balance.overdraftTransferFee))
        guard moved >= 0.01 else { return false }
        data.bank.balances[.savings] = cents(savingsBalance(.savings) - moved - Balance.overdraftTransferFee)
        data.ledger.append(LedgerEntry(day: data.day, amount: -Balance.overdraftTransferFee, category: .bankFees,
                                       label: "Overdraft transfer fee · Bank savings", inSavings: true))
        addLedger(moved, .transfer, "Overdraft transfer from Bank savings · \(what)", account: .personal)
        log("Bank savings covered \(money(moved)) for \(what.lowercased()), for a \(money(Balance.overdraftTransferFee)) fee.")
        return data.cash >= amount - 0.001
    }

    // MARK: - The day

    /// Runs at End Day, after the day moves. The HYSA moves arrive, and the day's interest accrues. Each day records the
    /// lowest checking balance. On the 1st, the interest pays out, the rates move, and the fee comes. Returns the lines.
    func bankEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        // Read the moves first. A move writes `data`.
        let arriving = data.bank.transfers.filter { $0.arriveDay <= today }
        for t in arriving {
            data.bank.transfers.removeAll { $0.id == t.id }
            if t.toSavings {
                data.bank.balances[.hysa, default: 0] += t.amount
                lines.append("\(money(t.amount)) arrived in your HYSA.")
            } else {
                addLedger(t.amount, .transfer, "From HYSA", account: .personal)
                lines.append("\(money(t.amount)) from your HYSA arrived in checking.")
            }
        }
        // The day's interest on each balance.
        for kind in SavingsKind.allCases where savingsBalance(kind) > 0 {
            data.bank.accrued[kind, default: 0] += savingsBalance(kind) * apy(kind) / 365
        }
        guard GameCalendar.isFirstOfMonth(today) else {
            data.bank.monthLow = min(data.bank.monthLow ?? data.cash, data.cash)
            return lines
        }
        // The month's interest goes into each account. It is income, and the income tax counts it.
        for kind in SavingsKind.allCases {
            let interest = cents(data.bank.accrued[kind] ?? 0)
            data.bank.accrued[kind] = 0
            guard interest >= 0.01 else { continue }
            data.bank.balances[kind, default: 0] += interest
            data.bank.earned += interest
            data.ledger.append(LedgerEntry(day: today, amount: interest, category: .interestEarned, label: "Interest earned · \(kind.name)",
                                           inSavings: true))
            lines.append("\(kind.name) paid \(money(interest)) in interest.")
        }
        lines += stepRates()
        lines += checkingFee()
        return lines
    }

    /// One step of each rate's seeded walk, on the 1st of the month.
    private func stepRates() -> [String] {
        var lines: [String] = []
        let month = GameCalendar.yearsSinceStart(data.day) * 12 + GameCalendar.date(data.day).month
        for kind in SavingsKind.allCases {
            var rng = SeededRandom(seed: data.marketSeed &+ UInt64(month) &* 2_654_435_761 &+ (kind == .hysa ? 17 : 29))
            let step = kind == .hysa ? Balance.hysaStep : Balance.savingsStep
            let range = kind == .hysa ? Balance.hysaRange : Balance.savingsRange
            let old = apy(kind)
            let new = min(range.upperBound, max(range.lowerBound, old + step.lowerBound + Double(rng.next()) * (step.upperBound - step.lowerBound)))
            let rounded = (new * 10_000).rounded() / 10_000
            data.bank.rates[kind] = rounded
            if isOpen(kind), abs(rounded - old) >= 0.0005 {
                lines.append("\(kind.name) rate: \(percent(old)) → \(percent(rounded)) APY.")
            }
        }
        return lines
    }

    /// The checking fee on the 1st, unless a paycheck came last month or checking never fell below the minimum.
    private func checkingFee() -> [String] {
        // The last End Day of the month counts: its balance joins the low before the fee check.
        let low = min(data.bank.monthLow ?? data.cash, data.cash)
        data.bank.monthLow = nil
        let today = data.day
        let month = 1...GameCalendar.daysInPreviousMonth(today)
        let paycheck = data.ledger.contains { month.contains(today - $0.day) && $0.category == .paycheck }
        guard !paycheck, low < Balance.checkingFeeWaiverBalance - 0.001 else { return [] }
        // The fee takes only what checking holds. The game never takes checking below zero.
        let fee = min(Balance.checkingFee, max(0, data.cash))
        guard fee >= 0.01 else { return [] }
        addLedger(-fee, .bankFees, "Checking monthly fee", account: .personal)
        return ["Checking fee: \(money(fee)). A paycheck in direct deposit, or \(money(Balance.checkingFeeWaiverBalance)) in checking all month, waives it."]
    }

    /// The fee waiver for this month so far, for the Bank screen.
    var checkingFeeStatus: String {
        let today = data.day
        let start = today - GameCalendar.date(today).day + 1
        if data.ledger.contains(where: { $0.day >= start && $0.category == .paycheck }) { return "Waived this month: your paycheck is a direct deposit." }
        let low = min(data.bank.monthLow ?? data.cash, data.cash)
        if low >= Balance.checkingFeeWaiverBalance { return "Waived so far: checking has stayed at \(money(Balance.checkingFeeWaiverBalance)) or more." }
        return "\(money(Balance.checkingFee)) on the 1st, unless a paycheck comes this month. Checking fell to \(money(low))."
    }
}

private func cents(_ value: Double) -> Double { (value * 100).rounded() / 100 }
