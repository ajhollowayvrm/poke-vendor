import Foundation

// The business funding system is removed (AJ, 2026-12-14; docs/proposals/business-funding.md). A save from the time of funding
// can still hold open funding items. `FundingLegacy` reads those items from the raw JSON of the save, because the game types no
// longer have their fields. `migrateFunding` settles each item once at load, with a log line for each, and it never creates or
// loses money: an item that was a debt of the player stays a debt, and an item that was money for the player becomes cash.
// A partner's capital is the one change in net worth: the old books held no debt for it (docs/proposals/business-funding.md, 1B).

/// The funding items in the JSON of a save. Every field is Optional, so a save with none of them reads as empty.
struct FundingLegacy: Decodable {
    /// An object whose fields do not matter. It shows that a key holds a value.
    struct Present: Decodable {}

    struct LoanRow: Decodable {
        var id: UUID
        var kind: String?
        var account: String?
    }

    struct AdvanceRow: Decodable {
        var total: Double?
        var paid: Double?
    }

    struct DebtRows: Decodable {
        var loans: [LoanRow]?
        var advance: AdvanceRow?
        var application: Present?
        var communityRound: Present?
    }

    struct PartnerRow: Decodable {
        var name: String?
        var invested: Double?
        var owed: Double?
    }

    struct ConsignedRow: Decodable {
        var id: UUID
        var ownerID: String?
    }

    struct PayoutRow: Decodable {
        var ownerName: String?
        var cardName: String?
        var amount: Double?
    }

    struct StoreRows: Decodable {
        struct BusinessRows: Decodable {
            var partners: [PartnerRow]?
            var contracts: [Present]?
            var contractOffers: [Present]?
            var liquidatorOffer: Present?
            var liquidatorPay: Double?
        }

        struct GrowthRows: Decodable {
            var consigned: [ConsignedRow]?
            var consignPayouts: [PayoutRow]?
            var collectorOffer: Present?
            var collectorLot: Present?
        }

        struct LeaseRows: Decodable {
            struct Relief: Decodable { var owed: Double? }
            var relief: Relief?
        }

        var business: BusinessRows?
        /// `CardStoreState.growth` is stored under the key `extras`.
        var extras: GrowthRows?
        var lease: LeaseRows?
        var movedDay: Int?
    }

    struct PayableRow: Decodable {
        var id: UUID
        var source: String?
        var interest: Double?
    }

    struct DistributorRows: Decodable { var payables: [PayableRow]? }
    struct ShopRow: Decodable { var tab: Double? }

    struct PlugRows: Decodable {
        struct Order: Decodable {
            var productName: String?
            var frontOwed: Double?
        }

        var orders: [Order]?
    }

    var debt: DebtRows?
    var cardStore: StoreRows?
    var distributor: DistributorRows?
    var shops: [String: ShopRow]?
    var plug: PlugRows?
    var bulkContract: Present?

    /// Reads the funding items from the JSON of a save. Nil when the JSON does not read.
    static func read(_ json: Data) -> FundingLegacy? { try? JSONDecoder().decode(FundingLegacy.self, from: json) }
}

extension Balance {
    /// The loan kinds that only funding made. The raw values are the old names of `Loan.Kind`.
    static let fundingLoanKinds: Set<String> = ["Family loan", "Community loan", "Microloan", "SBA loan"]
    /// An old loan with a due day this far ahead (a family loan, or a defaulted community loan) gets a normal due day.
    static let fundingLoanFarDays = 1_000
    /// A revenue advance that becomes a business loan pays back in this many payments.
    static let fundingAdvancePayments = 12
}

@MainActor
extension GameStore {
    private func fundingCents(_ value: Double) -> Double { (value * 100).rounded() / 100 }
    private func fundingFloorCents(_ value: Double) -> Double { (value * 100).rounded(.down) / 100 }

    /// Pays an old funding bill now from `account`. The account pays what it holds. A business account that is short takes the
    /// player's own cash next, with a transfer, the same as `coverBusinessDeficit` (docs/71-financial-audit.md, A2). What is still
    /// missing becomes a debt in collections, with the category of the bill. Returns the text for the log.
    private func settleFundingBill(_ amount: Double, account: MoneyAccount, category: LedgerEntry.Category, label: String, creditor: String) -> String {
        let amount = fundingCents(amount)
        guard amount >= 0.01 else { return "" }
        var rest = amount
        let pay = min(rest, fundingFloorCents(max(0, balance(account))))
        if pay >= 0.01 {
            addLedger(-pay, category, label, account: account)
            rest = fundingCents(rest - pay)
        }
        if rest >= 0.01, account == .business {
            let own = fundingFloorCents(min(rest, max(0, data.cash)))
            if own >= 0.01 {
                addLedger(-own, .transfer, "Covers the business account · \(label)", account: .personal)
                addLedger(own, .transfer, "From your own account", account: .business)
                addLedger(-own, category, label, account: .business)
                rest = fundingCents(rest - own)
            }
        }
        if rest >= 0.01 {
            _ = sendToCollections(creditor: creditor, balance: rest, accrued: 0, category: category)
            return "\(money(amount - rest)) was paid now. \(money(rest)) went to collections, because the account was short."
        }
        return "\(money(amount)) was paid now."
    }

    /// Settles every open funding item of an old save. See the rules in docs/proposals/business-funding.md (the "Removed" section).
    func migrateFunding(_ legacy: FundingLegacy) {
        var changed = false
        func note(_ text: String) {
            log(text)
            changed = true
        }
        let today = data.day
        let storeName = data.cardStore?.name ?? "your store"
        let storeAccount: MoneyAccount = hasBusinessAccount ? .business : .personal

        // 1. Loans. A funding loan becomes a normal loan with the same balance left. It has no collateral and no guarantee now.
        // A loan of the business account becomes a business loan that your own cash pays. Any other funding loan becomes a personal loan.
        let rows = Dictionary((legacy.debt?.loans ?? []).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for i in data.debt.loans.indices {
            let loan = data.debt.loans[i]
            guard let row = rows[loan.id] else { continue }
            let funding = Balance.fundingLoanKinds.contains(row.kind ?? "")
            let onBusiness = row.account == MoneyAccount.business.rawValue
            guard funding || onBusiness else { continue }
            let kind: Loan.Kind = onBusiness ? .business : funding ? .personal : loan.kind
            let reset = loan.nextDueDay > today + Balance.fundingLoanFarDays || (funding && loan.missed > 0)
            let payoff = loan.payoff
            let converted = Loan(id: loan.id, kind: kind, lender: loan.lender, amount: loan.amount, apr: loan.apr,
                                 payment: fundingCents(max(0.01, min(loan.payment, payoff))), startDay: loan.startDay, balance: loan.balance,
                                 accrued: loan.accrued, pastDue: reset ? 0 : loan.pastDue,
                                 nextDueDay: reset ? today + Balance.loanCycleDays : loan.nextDueDay,
                                 paymentsLeft: max(1, loan.paymentsLeft), missed: reset ? 0 : loan.missed, rollovers: loan.rollovers)
            data.debt.loans[i] = converted
            let what = funding ? (row.kind ?? "A loan") : "A loan of the business account"
            note("\(what) from \(loan.lender) is now a \(kind.rawValue.lowercased()) with \(money(payoff)) left. It has no collateral and no guarantee. Your own cash pays it.")
        }

        // 2. The revenue advance becomes a business loan for what is left to pay. The fee is in the total already, so the loan has 0% interest.
        if let advance = legacy.debt?.advance, let total = advance.total {
            let left = fundingCents(total - (advance.paid ?? 0))
            if left >= 0.01 {
                let count = Balance.fundingAdvancePayments
                data.debt.loans.append(Loan(kind: .business, lender: "Register Capital", amount: left, apr: 0,
                                            payment: fundingCents(max(0.01, left / Double(count))), startDay: today, balance: left,
                                            nextDueDay: today + Balance.loanCycleDays, paymentsLeft: count))
                note("The revenue advance of Register Capital is now a business loan with \(money(left)) left, at 0%, in \(count) payments. Your own cash pays it.")
            }
        }

        // 3. A community loan round and a loan application that wait for an answer end. No money moved for them.
        if legacy.debt?.communityRound != nil { note("The open community loan round ended. It had no cost.") }
        if legacy.debt?.application != nil { note("The open loan application ended. It had no cost, and no money was due.") }

        // 4. The partners: each is bought out at what the partner put in, from the business account, and an unpaid share is paid.
        for p in legacy.cardStore?.business?.partners ?? [] {
            let name = p.name ?? "A partner"
            if let owed = p.owed, owed >= 0.01 {
                let result = settleFundingBill(owed, account: storeAccount, category: .businessCosts, label: "Partner profit share · \(name)", creditor: "\(storeName) · \(name)")
                note("The profit share that \(storeName) owed \(name) is settled. \(result)")
            }
            if let invested = p.invested, invested >= 0.01 {
                let result = settleFundingBill(invested, account: storeAccount, category: .startingCapital, label: "Partner buyout · \(name)", creditor: "\(storeName) · \(name)")
                note("\(name) is bought out at what the partner put in. \(result)")
            }
        }

        // 5. The bills of other suppliers are due now from the account that owed them. A bill of the distributor keeps its late interest in its amount.
        let payableRows = Dictionary((legacy.distributor?.payables ?? []).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var kept: [Payable] = []
        for p in data.distributor.payables ?? [] {
            guard let row = payableRows[p.id] else { kept.append(p); continue }
            let owed = fundingCents(p.amount + (row.interest ?? 0))
            if row.source == "secondary" {
                let result = settleFundingBill(owed, account: distributorAccount, category: .wholesale, label: "Secondary wholesaler bill · \(p.label)", creditor: "Secondary wholesaler · \(p.label)")
                note("The secondary wholesaler bill for \(p.label) is due now. \(result)")
            } else if owed > p.amount {
                kept.append(Payable(id: p.id, amount: owed, label: p.label, dueDay: p.dueDay, late: p.late))
                note("The distributor bill for \(p.label) now holds its late interest. It is \(money(owed)).")
            } else {
                kept.append(p)
            }
        }
        if data.distributor.payables != nil { data.distributor.payables = kept }

        // 6. A tab at a game shop is due now.
        for (key, row) in (legacy.shops ?? [:]).sorted(by: { $0.key < $1.key }) {
            guard let tab = row.tab, tab >= 0.01 else { continue }
            let result = settleFundingBill(tab, account: storeAccount, category: .wholesale, label: "Shop tab · \(key)", creditor: "Shop tab · \(key)")
            note("The tab at \(key) is due now. \(result)")
        }

        // 7. A front from the plug is due now from your own cash.
        for order in legacy.plug?.orders ?? [] {
            guard let owed = order.frontOwed, owed >= 0.01 else { continue }
            let result = settleFundingBill(owed, account: .personal, category: .grayMarket, label: "Plug front · \(order.productName ?? "order")", creditor: "The plug")
            note("The front from the plug for \(order.productName ?? "an order") is due now. \(result)")
        }

        // 8. Collector consignment: the cards go back to the collector, and the money that the store held is paid.
        let lotIDs = Set((legacy.cardStore?.extras?.consigned ?? []).filter { $0.ownerID != nil }.map(\.id))
        if !lotIDs.isEmpty, data.cardStore != nil {
            data.cardStore?.growth.consigned.removeAll { lotIDs.contains($0.id) }
            note("\(lotIDs.count) card\(lotIDs.count == 1 ? "" : "s") of a collector's lot went back to the collector.")
        }
        for payout in legacy.cardStore?.extras?.consignPayouts ?? [] {
            guard let amount = payout.amount, amount >= 0.01 else { continue }
            let who = payout.ownerName ?? "the collector"
            let result = settleFundingBill(amount, account: storeAccount, category: .deposit, label: "Collector payout · \(who) · \(payout.cardName ?? "card")", creditor: "\(storeName) · \(who)")
            note("The payout for \(who) is paid now. \(result)")
        }
        if legacy.cardStore?.extras?.collectorOffer != nil || legacy.cardStore?.extras?.collectorLot != nil {
            note("The open collector offer or lot ended with no penalty.")
        }

        // 9. Contracts, the bulk contract, and liquidator offers end with no penalty. A liquidator payment that waits is paid now.
        let business = legacy.cardStore?.business
        if !(business?.contracts ?? []).isEmpty || !(business?.contractOffers ?? []).isEmpty {
            note("The supply contracts and offers ended with no penalty.")
        }
        if legacy.bulkContract != nil { note("The bulk contract ended with no penalty.") }
        if business?.liquidatorOffer != nil { note("The liquidator offer ended with no penalty.") }
        if let pay = business?.liquidatorPay, pay >= 0.01, hasBusinessAccount {
            bizLedger(fundingCents(pay), .sale, "Overstock buyer pay · paid early")
            note("The liquidator paid \(money(pay)) now into the business account of \(storeName).")
        }

        // 10. The rent that the landlord deferred is a bill that is due now.
        if let owed = legacy.cardStore?.lease?.relief?.owed, owed >= 0.01 {
            let result = settleFundingBill(owed, account: storeAccount, category: .storeRent, label: "Deferred rent · \(storeName)", creditor: "\(storeName) rent")
            note("The rent that the landlord deferred for \(storeName) is due now. \(result)")
        }

        // 11. A store move in progress finishes at once. The old lease and the new costs were paid at the move already, so this path moves no money.
        if legacy.cardStore?.movedDay != nil, let s = data.cardStore, today < s.openDay {
            data.cardStore?.openDay = today
            note("The move of \(storeName) is done. The store is open at its new place now.")
        }

        if changed { save() }
    }
}
