import Foundation

// The distribution ladder (docs/proposals/store-business.md, part 3). The hobby account has tiers: Store account,
// Preferred, and Premier. A quarterly review scores the account. A better tier buys for less, gets more allocation,
// and can buy on net-30 terms. Official event status sends free league promos and lists the store on the event
// locator. None of it touches the secondary wholesaler or the game before the store.

/// A distributor bill on net-30 terms.
struct Payable: Codable, Hashable, Identifiable {
    var id = UUID()
    let amount: Double
    let label: String
    let dueDay: Int
    /// True after the due day passed with no payment.
    var late = false
    /// The supplier that sent the bill. Nil: the hobby distributor. "secondary": the secondary wholesaler (phase 11). A late
    /// bill of another supplier does not put the hobby account on credit hold.
    var source: String?
    /// The last day to pay with the early-pay discount, and the discount rate ("2/10 net 30"). Nil: no discount.
    var discountDay: Int?
    var discountRate: Double?
    /// The late interest so far. It starts on `Balance.payableInterestDays` days after the due day.
    var interest: Double?

    /// The bill is from the secondary wholesaler (Model/SecondaryTerms.swift).
    var isSecondary: Bool { source == "secondary" }
    /// Who sent the bill, in words.
    var supplier: String { isSecondary ? "secondary wholesaler" : "distributor" }

    /// What the bill costs with the late interest, and with no discount.
    var owed: Double { ((amount + (interest ?? 0)) * 100).rounded() / 100 }

    /// The discount that a payment on `day` earns. Zero after the discount day, and on a bill that carries interest.
    func discount(on day: Int) -> Double {
        guard let last = discountDay, let rate = discountRate, day <= last, (interest ?? 0) < 0.01 else { return 0 }
        return (amount * rate * 100).rounded() / 100
    }
}

enum LadderTier: Int, CaseIterable {
    case store, preferred, premier

    var name: String {
        switch self {
        case .store: "Store account"
        case .preferred: "Preferred"
        case .premier: "Premier"
        }
    }

    /// The share of MSRP the account pays.
    var discount: Double {
        switch self {
        case .store: Balance.storeWholesaleDiscount
        case .preferred: 0.56
        case .premier: 0.54
        }
    }

    /// Extra cases of each product that is not hot, each week.
    var extraCases: Int { rawValue }

    /// The most that the account can owe on terms.
    var creditLimit: Double {
        switch self {
        case .store: 0
        case .preferred: 10_000
        case .premier: 25_000
        }
    }
}

extension Balance {
    static let ladderReviewDays = 84
    static let ladderPreferredScore = 60.0
    static let ladderPremierScore = 80.0
    /// Under this score the account drops one tier.
    static let ladderDropScore = 40.0
    static let termsDays = 30
    /// The distributor's terms of sale (docs/proposals/business-funding.md, 3A). After the due day: credit hold from the 8th day,
    /// 1.5% a month of interest from the 22nd day, and a collection agency from the 36th day. The terms then close for 84 days.
    static let payableHoldDays = 8
    static let payableInterestDays = 22
    static let payableCollectionsDays = 36
    static let payableInterestMonthly = 0.015
    static let termsClosedDays = 84
    /// "2/10 net 30": 2% off for payment in 10 days.
    static let earlyPayDays = 10
    static let earlyPayRate = 0.02
    static let premierHotFill = 0.10
    /// Official event status: tournaments and league days with 8 players or more.
    static let eventStoreTournaments = 8
    static let eventStoreLeagues = 4
    static let eventStoreMinPlayers = 8
    static let eventStoreScore = 10.0
    /// The event locator brings more tournament players.
    static let eventStorePlayers = 1.15
}

@MainActor
extension GameStore {
    #if DEBUG
    /// Test tool: replaces the hot fill rate.
    static var forceHotFill: Double?
    #endif

    var ladderTier: LadderTier {
        guard hasStoreAccount else { return .store }
        return LadderTier(rawValue: data.distributor.ladderTier ?? 0) ?? .store
    }

    var payables: [Payable] { data.distributor.payables ?? [] }
    var payablesTotal: Double { payables.reduce(0) { $0 + $1.owed } }
    /// The bills of the hobby distributor alone. Its credit limit reads this, not `payablesTotal`.
    var hobbyPayablesTotal: Double { payables.reduce(0) { $1.isSecondary ? $0 : $0 + $1.owed } }
    var onCreditHold: Bool { payables.contains { $0.late && $0.source == nil } }
    var isEventStore: Bool { data.distributor.eventStore == true && data.cardStore != nil && data.distributor.approvedDay != nil }

    /// True when the next order goes on net-30 terms.
    var buyingOnTerms: Bool { data.distributor.useTerms == true && ladderTier.creditLimit > 0 && !onCreditHold && termsClosedBlock == nil }

    /// Why the terms are closed after a bill went to collections, or nil.
    var termsClosedBlock: String? {
        guard let until = data.distributor.termsClosedUntil, data.day < until else { return nil }
        return "The distributor closed your terms after a bill went to collections. They open again on day \(until + 1)."
    }

    func setUseTerms(_ on: Bool) {
        data.distributor.useTerms = on
        save()
    }

    /// Why an order of this total cannot go on terms now, or nil.
    func termsBlock(_ total: Double) -> String? {
        if let closed = termsClosedBlock { return closed }
        if onCreditHold { return "Your account is on credit hold. Pay the late bill first." }
        let room = ladderTier.creditLimit - hobbyPayablesTotal
        if total > room { return "Your credit limit has \(money(max(0, room))) left." }
        return nil
    }

    /// Puts an order on terms: the cash comes back now as credit, and a bill comes due in 30 days. The order's charge
    /// and any refund stay as they are, so the ledger nets out to the order total when the bill is paid.
    func takeOnTerms(_ total: Double, label: String, secondary: Bool = false) {
        // The secondary wholesaler's net 15 has no discount, and its bill is due in 15 days (Model/SecondaryTerms.swift).
        let days = secondary ? secondaryTermDays : Balance.termsDays
        bizLedger(total, .wholesale, "Net \(days) credit · \(label)")
        var list = payables
        var bill = Payable(amount: total, label: label, dueDay: data.day + days)
        if secondary { bill.source = "secondary" }
        if !secondary || secondaryStep >= 2 {
            bill.discountDay = data.day + Balance.earlyPayDays
            bill.discountRate = Balance.earlyPayRate
        }
        list.append(bill)
        data.distributor.payables = list
    }

    /// Pays a bill now. `from`: the account that pays, chosen in the Wallet. Nil: the business account. A payment by the
    /// discount day takes the early-pay discount off.
    @discardableResult
    func payPayable(_ id: UUID, quiet: Bool = false, from: MoneyAccount? = nil) -> Bool {
        let account = resolve(from ?? .business)
        guard let p = payables.first(where: { $0.id == id }) else { return false }
        let discount = p.discount(on: data.day)
        let due = ((p.owed - discount) * 100).rounded() / 100
        guard balance(account) >= due - 0.001 else { return false }
        let interest = ((p.interest ?? 0) * 100).rounded() / 100
        let who = p.isSecondary ? "Secondary wholesaler" : "Distributor"
        addLedger(-(due - interest), .wholesale, "\(who) bill · \(p.label)" + (discount > 0 ? " · early-pay discount" : ""), account: account)
        if interest >= 0.01 { addLedger(-interest, .businessInterest, "\(who) late interest · \(p.label)", account: account) }
        data.distributor.payables = payables.filter { $0.id != id }
        if p.isSecondary {
            noteSecondaryPaid(p)
        } else if !p.late {
            data.distributor.onTime = (data.distributor.onTime ?? 0) + 1
        }
        if !quiet {
            log("Paid the \(p.supplier) \(money(due)) for \(p.label)." + (discount > 0 ? " The early-pay discount saved \(money(discount))." : ""), cash: -due)
            save()
        }
        return true
    }

    /// Notes an event for the official event status. Called from the store events.
    func noteEventForStatus(_ kind: StoreEventKind, players: Int) {
        guard players >= Balance.eventStoreMinPlayers else { return }
        switch kind {
        case .tournament: data.distributor.bigTournaments = (data.distributor.bigTournaments ?? 0) + 1
        case .league: data.distributor.bigLeagues = (data.distributor.bigLeagues ?? 0) + 1
        }
        data.distributor.quarterEvents = (data.distributor.quarterEvents ?? 0) + 1
    }

    /// The parts of the score now, for the review and the screen. Each part has its most.
    var ladderScoreParts: [(label: String, points: Double, max: Double)] {
        let a = data.distributor
        let spent = a.spent - (a.quarterSpentStart ?? 0)
        let share = hotShelfShare
        return [
            ("Spend this quarter (\(money(spent)))", min(30, spent / 1000 * 3), 30),
            ("Events with \(Balance.eventStoreMinPlayers)+ players (\(a.quarterEvents ?? 0))", min(20, Double(a.quarterEvents ?? 0) * 2), 20),
            ("Hot product on the shelf (\(share.map { "\(Int(($0 * 100).rounded()))%" } ?? "none sold"))", share.map { $0 * 20 } ?? 15, 20),
            ("Bills paid on time (\(a.lateThisQuarter ?? 0) late)", max(0, 20 - Double(a.lateThisQuarter ?? 0) * 10), 20),
            ("Store rating (\(String(format: "%.1f", storeRating))★)", min(10, max(0, (storeRating - 3) * 5)), 10),
        ] + (isEventStore ? [("Official event store", Balance.eventStoreScore, Balance.eventStoreScore)] : [])
    }

    var ladderScoreNow: Double { min(100, ladderScoreParts.reduce(0) { $0 + $1.points }) }

    var nextLadderReview: Int? {
        guard hasStoreAccount, let approved = data.distributor.approvedDay else { return nil }
        let last = data.distributor.lastReviewDay ?? approved
        return last + Balance.ladderReviewDays
    }

    // MARK: - End Day

    /// Bills that come due, official event status, and the quarterly review.
    func ladderEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        // Bills: paid when due if the cash covers them. After the due day the terms of sale run: credit hold from the 8th day,
        // interest from the 22nd, and a collection agency from the 36th (docs/proposals/business-funding.md, 3A).
        for p in payables where p.dueDay <= today {
            var bill = p
            let past = today - bill.dueDay
            if past >= Balance.payableInterestDays {
                bill.interest = (bill.interest ?? 0) + bill.amount * Balance.payableInterestMonthly / Double(Balance.rentCycleDays)
                data.distributor.payables = payables.map { $0.id == bill.id ? bill : $0 }
            }
            let who = bill.isSecondary ? "secondary wholesaler" : "distributor"
            if bizAffordBeforeRent(bill.owed, dayMoved: true) {
                payPayable(bill.id, quiet: true)
                lines.append("Paid the \(who) bill of \(money(bill.owed)) for \(bill.label).")
            } else if past >= Balance.payableCollectionsDays {
                lines.append(sendToCollections(creditor: "\(bill.isSecondary ? "Secondary wholesaler" : "Distributor") · \(bill.label)", balance: bill.amount, accrued: bill.interest ?? 0, category: .wholesale))
                data.distributor.payables = payables.filter { $0.id != bill.id }
                if bill.isSecondary {
                    data.distributor.secondaryClosedUntil = today + Balance.termsClosedDays
                } else {
                    data.distributor.termsClosedUntil = today + Balance.termsClosedDays
                }
                lines.append("The \(who) closed your terms for \(Balance.termsClosedDays) days.")
            } else if past >= Balance.payableHoldDays, !bill.late {
                bill.late = true
                data.distributor.payables = payables.map { $0.id == bill.id ? bill : $0 }
                if bill.isSecondary {
                    lines.append("The secondary wholesaler bill of \(money(bill.amount)) for \(bill.label) is \(past) days late. \(dropSecondaryStep()) Interest starts in \(Balance.payableInterestDays - past) days.")
                } else {
                    data.distributor.lateThisQuarter = (data.distributor.lateThisQuarter ?? 0) + 1
                    lines.append("The distributor bill of \(money(bill.amount)) for \(bill.label) is \(past) days late. Your account is on credit hold until you pay it. Interest starts in \(Balance.payableInterestDays - past) days.")
                }
            } else if past == Balance.payableInterestDays {
                lines.append("The \(who) bill for \(bill.label) is \(past) days late. It earns \(percent(Balance.payableInterestMonthly)) interest a month now. A collection agency takes it in \(Balance.payableCollectionsDays - past) days.")
            }
        }
        lines += secondaryEndDay()
        // Official event status.
        if data.cardStore != nil, data.distributor.eventStore != true,
           (data.distributor.bigTournaments ?? 0) >= Balance.eventStoreTournaments, (data.distributor.bigLeagues ?? 0) >= Balance.eventStoreLeagues {
            data.distributor.eventStore = true
            lines.append("Your store is an official event store now. The distributor sends the league promos free, and the event locator lists your tournaments.")
        }
        // An account from an older save starts its first quarter now, so the review does not count the whole run.
        if hasStoreAccount, data.distributor.quarterSpentStart == nil {
            data.distributor.quarterSpentStart = data.distributor.spent
            data.distributor.lastReviewDay = today
        }
        // The quarterly review.
        if let due = nextLadderReview, today >= due {
            let score = ladderScoreNow
            let before = ladderTier
            // Premier needs 80 and the Destination level. Preferred needs 60. From 40 to 59 an account keeps at most
            // Preferred. Under 40 it drops one tier.
            var tier = before.rawValue
            if score >= Balance.ladderPremierScore, storeLevel == .destination {
                tier = 2
            } else if score >= Balance.ladderPreferredScore {
                tier = 1
            } else if score >= Balance.ladderDropScore {
                tier = min(tier, 1)
            } else {
                tier = max(0, tier - 1)
            }
            data.distributor.ladderTier = tier
            data.distributor.score = score
            data.distributor.lastReviewDay = today
            data.distributor.quarterSpentStart = data.distributor.spent
            data.distributor.quarterEvents = 0
            data.distributor.lateThisQuarter = 0
            let now = LadderTier(rawValue: tier) ?? .store
            let move = now.rawValue > before.rawValue ? "You move up to \(now.name)." : now.rawValue < before.rawValue ? "You drop to \(now.name)." : "You stay at \(now.name)."
            lines.append("The distributor's quarterly review scored your account \(Int(score.rounded())) of 100. \(move)")
        }
        return lines
    }
}
