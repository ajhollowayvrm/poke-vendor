import Foundation

// The secondary wholesaler's trade terms (docs/proposals/business-funding.md, 3B). The player buys from the secondary wholesaler
// until the hobby distributor approves an account. Its terms have steps: prepay, net 15, and net 30 with 2/10. The late rules
// of the distributor apply (Model/DistributionLadder.swift): a late bill drops the account one step. A late secondary bill never
// puts the hobby account on credit hold.

extension Balance {
    /// Net 15 needs the seller's permit, this many paid orders, and this many days since the first order.
    static let secondaryNet15Orders = 6
    static let secondaryNet15Days = 90
    /// Net 30 needs this many bills paid on time at net 15.
    static let secondaryNet30OnTime = 6
    static let secondaryNet15TermDays = 15
    /// The credit limit of each step, with a store and with no store.
    static let secondaryNet15Limit = 2_500.0
    static let secondaryNet15LimitNoStore = 1_000.0
    static let secondaryNet30Limit = 5_000.0
    static let secondaryNet30LimitNoStore = 2_000.0
}

@MainActor
extension GameStore {
    /// 0: prepay. 1: net 15. 2: net 30.
    var secondaryStep: Int { min(2, max(0, data.distributor.secondaryStep ?? 0)) }

    var secondaryStepName: String { ["Prepay", "Net 15", "Net 30"][secondaryStep] }

    /// The days until a bill on terms is due.
    var secondaryTermDays: Int { secondaryStep >= 2 ? Balance.termsDays : Balance.secondaryNet15TermDays }

    /// The most that the account can owe on terms. A store that closed keeps the step and drops to the no-store limit.
    var secondaryLimit: Double {
        let store = data.cardStore != nil
        switch secondaryStep {
        case 0: return 0
        case 1: return store ? Balance.secondaryNet15Limit : Balance.secondaryNet15LimitNoStore
        default: return store ? Balance.secondaryNet30Limit : Balance.secondaryNet30LimitNoStore
        }
    }

    /// What the player owes the secondary wholesaler now, with the late interest.
    var secondaryOwed: Double { payables.reduce(0) { $1.isSecondary ? $0 + $1.owed : $0 } }

    var secondaryHold: Bool { payables.contains { $0.isSecondary && $0.late } }

    /// Why the secondary terms are closed after a bill went to collections, or nil.
    var secondaryClosedBlock: String? {
        guard let until = data.distributor.secondaryClosedUntil, data.day < until else { return nil }
        return "The secondary wholesaler closed your terms after a bill went to collections. They open again on day \(until + 1)."
    }

    /// True when the next order goes on the secondary wholesaler's terms.
    var buyingOnSecondaryTerms: Bool {
        !hasStoreAccount && wholesaleOpen && data.distributor.useTerms == true && secondaryStep >= 1 && !secondaryHold && secondaryClosedBlock == nil
    }

    /// Why an order of this total cannot go on the secondary terms now, or nil.
    func secondaryTermsBlock(_ total: Double) -> String? {
        if let closed = secondaryClosedBlock { return closed }
        if secondaryHold { return "Pay the late bill first." }
        let room = secondaryLimit - secondaryOwed
        if total > room { return "Your credit limit has \(money(max(0, room))) left." }
        return nil
    }

    /// What the player needs for the next step. Empty at net 30.
    var secondaryRequirements: [(label: String, met: Bool, detail: String)] {
        let a = data.distributor
        switch secondaryStep {
        case 0:
            let orders = a.secondaryPaid ?? 0
            let days = a.secondaryFirstDay.map { data.day - $0 } ?? 0
            return [("A seller's permit", hasSellerPermit, hasSellerPermit ? "You have one." : "Get one in the tax box."),
                    ("\(Balance.secondaryNet15Orders) paid orders", orders >= Balance.secondaryNet15Orders, "\(min(orders, Balance.secondaryNet15Orders)) of \(Balance.secondaryNet15Orders) paid."),
                    ("\(Balance.secondaryNet15Days) days since the first order", a.secondaryFirstDay != nil && days >= Balance.secondaryNet15Days,
                     a.secondaryFirstDay == nil ? "Place a first order." : "\(min(days, Balance.secondaryNet15Days)) of \(Balance.secondaryNet15Days) days.")]
        case 1:
            let ok = a.secondaryOnTime ?? 0
            return [("\(Balance.secondaryNet30OnTime) bills paid on time at net 15", ok >= Balance.secondaryNet30OnTime,
                     "\(min(ok, Balance.secondaryNet30OnTime)) of \(Balance.secondaryNet30OnTime) paid on time.")]
        default: return []
        }
    }

    /// An order from the secondary wholesaler that the player paid now. It counts toward net 15 after it ships.
    func noteSecondaryOrder(paidNow: Bool) {
        guard !hasStoreAccount else { return }
        if data.distributor.secondaryFirstDay == nil { data.distributor.secondaryFirstDay = data.day }
        if paidNow { data.distributor.secondaryPaid = (data.distributor.secondaryPaid ?? 0) + 1 }
    }

    /// A secondary bill that the player paid counts as a paid order. On time at net 15, it counts toward net 30 too.
    func noteSecondaryPaid(_ bill: Payable) {
        data.distributor.secondaryPaid = (data.distributor.secondaryPaid ?? 0) + 1
        if !bill.late, bill.discountRate == nil, secondaryStep == 1 {
            data.distributor.secondaryOnTime = (data.distributor.secondaryOnTime ?? 0) + 1
        }
    }

    /// A late bill drops the account one step. The counts start again, so the climb is earned again.
    func dropSecondaryStep() -> String {
        let step = secondaryStep
        guard step > 0 else { return "Your account has no terms to lose." }
        data.distributor.secondaryStep = step - 1
        data.distributor.secondaryOnTime = 0
        data.distributor.secondaryPaid = 0
        return "Your terms drop to \(secondaryStepName). The next order is not on terms until you pay it."
    }

    /// The climb to net 15 and to net 30. It runs each End Day.
    func secondaryEndDay() -> [String] {
        guard !hasStoreAccount, !secondaryHold, secondaryClosedBlock == nil, wholesaleOpen else { return [] }
        let a = data.distributor
        switch secondaryStep {
        case 0 where secondaryRequirements.allSatisfy(\.met) && a.secondaryFirstDay != nil:
            data.distributor.secondaryStep = 1
            data.distributor.secondaryOnTime = 0
            return ["The secondary wholesaler offers you net 15 terms: pay 15 days after the order, up to \(money(secondaryLimit)). Turn on \"Buy on net terms\" on the distributor screen."]
        case 1 where secondaryRequirements.allSatisfy(\.met):
            data.distributor.secondaryStep = 2
            return ["The secondary wholesaler offers you net 30 terms with 2/10: pay 30 days after the order, or 10 days for 2% off. The limit is \(money(secondaryLimit))."]
        default:
            return []
        }
    }
}
