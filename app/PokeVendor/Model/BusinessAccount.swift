import Foundation

// The business account (docs/22-own-store.md, The business account). The store has its own bank account, apart from the
// player's own cash. The store's sales, the counter, rent, wages, overhead, marketing, fixtures, staff, events, the
// buylist, and the hobby distributor use it. Everything else uses the player's own account. A bill that the business
// account cannot pay fails: the business has no claim on the player's own cash. The player moves money between the
// two accounts. The account opens with the lease and closes with the store. Before the lease, nothing changes.

enum MoneyAccount: String, Codable {
    /// `card` is the credit card (Model/CreditCard.swift). Its balance is the credit that is available.
    case personal, business, card
}

extension Balance {
    /// The money the player can put in the business account at the lease, on top of the cost to sign.
    static let accountSeeds: [Double] = [0, 1000, 2500, 5000]
    /// The quick amounts on the transfer buttons.
    static let accountTransferSteps: [Double] = [100, 500, 1000, 5000]
    /// A store from an older save gets its account with this many days of wages, on top of the next rent and overhead.
    static let accountLegacyWageDays = 14
}

@MainActor
extension GameStore {
    var hasBusinessAccount: Bool { data.businessCash != nil && data.cardStore != nil }
    var businessCash: Double { data.businessCash ?? 0 }
    var personalCash: Double { data.cash }

    func balance(_ account: MoneyAccount) -> Double {
        switch account {
        case .business: hasBusinessAccount ? businessCash : data.cash
        case .card: data.debt.card?.available ?? data.cash
        case .personal: data.cash
        }
    }

    /// The account that money uses now: a call that sets it (`asBusiness`), then the counter session, then the
    /// player's own account. With no business account, it is always the player's own account.
    var activeAccount: MoneyAccount { resolve(nil) }

    func resolve(_ account: MoneyAccount?) -> MoneyAccount {
        let wanted = account ?? accountOverride
        if wanted == .card { return hasCard ? .card : .personal }
        guard hasBusinessAccount else { return .personal }
        return wanted ?? (counterSession != nil ? .business : .personal)
    }

    /// Runs `body` with the business account as the active account.
    func asBusiness<T>(_ body: () -> T) -> T {
        let before = accountOverride
        accountOverride = .business
        defer { accountOverride = before }
        return body()
    }

    /// The account that buying on the Buy screen pays from: the player's choice there. Without a business account, it is
    /// always the player's own. The distributor always uses the business account (Model/Wholesale.swift).
    var buyAccount: MoneyAccount { usable(data.settings.buyAccount) }

    /// A chosen account that the player has now: the card while there is one, the business account while there is one.
    private func usable(_ account: MoneyAccount?) -> MoneyAccount {
        switch account {
        case .card: hasCard ? .card : .personal
        case .business: hasBusinessAccount ? .business : .personal
        default: .personal
        }
    }

    func setBuyAccount(_ account: MoneyAccount) {
        data.settings.buyAccount = account
        save()
    }

    /// The account the graders charge, the player's card on file (Finances, Bills). Without a business account, the
    /// player's own.
    var gradingAccount: MoneyAccount { usable(data.settings.gradingAccount) }

    func setGradingAccount(_ account: MoneyAccount) {
        data.settings.gradingAccount = account
        save()
    }

    /// The buy account's balance and label, for the Buy screens. A screen checks a buy with `canAffordBuy`, because
    /// `canAfford` reads the active account, which is the player's own outside a buy.
    var buyCash: Double { balance(buyAccount) }
    var buyCashLabel: String {
        switch buyAccount {
        case .business: "Business \(money(buyCash))"
        case .card: "Card \(money(buyCash)) left + cash \(money(data.cash))"
        case .personal: payWithCard ? "Cash \(money(buyCash)) + card \(money(card?.available ?? 0))" : "Cash \(money(buyCash))"
        }
    }
    func canAffordBuy(_ amount: Double) -> Bool {
        let restore = payAsBuyer()
        defer { restore() }
        return canAfford(amount)
    }

    /// The account that pays the distributor: the business account when the player has one (Model/Wholesale.swift).
    var distributorAccount: MoneyAccount { hasBusinessAccount ? .business : .personal }

    /// Makes `account` the active account until the returned function runs.
    func paying(from account: MoneyAccount) -> () -> Void {
        let before = accountOverride
        accountOverride = account
        return { self.accountOverride = before }
    }

    /// Makes the buy account the active account until the returned function runs, so `canAfford`, `cash`, and
    /// `addLedger` use it. Each buy on the Buy screen starts with `let restore = payAsBuyer(); defer { restore() }`.
    func payAsBuyer() -> () -> Void {
        let before = accountOverride
        accountOverride = buyAccount
        return { self.accountOverride = before }
    }

    /// A ledger entry on the business account. Store code uses it for every store cost and sale.
    @discardableResult
    func bizLedger(_ amount: Double, _ category: LedgerEntry.Category, _ label: String, pending: Bool = false,
                   cash: Bool = false) -> UUID {
        addLedger(amount, category, label, pending: pending, account: .business, cash: cash)
    }

    /// The business account can pay this amount.
    func bizAfford(_ amount: Double) -> Bool { balance(.business) >= amount - 0.001 }

    /// The rent and overhead that the End Day charges after the payouts of the partners, the collectors, and the shop tabs
    /// (`storeRentDue` runs last). Zero when no rent falls due in that End Day. `dayMoved`: the day counter moved already.
    func rentHeldAtEndDay(dayMoved: Bool = false) -> Double {
        guard let s = data.cardStore else { return 0 }
        let since = data.day - s.leaseDay + (dayMoved ? 0 : 1)
        guard since > 0, since % Balance.rentCycleDays == 0 else { return 0 }
        let free = (s.lease?.freePeriods ?? 0) > 0
        return (free ? 0 : nextRentDue(s)) + storeOverhead(s).total
    }

    /// `bizAfford` for a payout that runs before the store rent in the End Day: the rent stays in the account, so a payout
    /// cannot leave too little for it and get the store evicted.
    func bizAffordBeforeRent(_ amount: Double, dayMoved: Bool = false) -> Bool {
        balance(.business) - rentHeldAtEndDay(dayMoved: dayMoved) >= amount - 0.001
    }

    /// What the business is worth now: the business account and the store's stock at market (the shelves and the back
    /// room), less what the business owes (distributor bills, customers' store credit, the business sales tax, and the
    /// loans that the business account pays, the shops' tabs, the collectors' payouts, and the profit shares that the partners are owed). The pay
    /// that the liquidator owes the business counts as an asset.
    var businessWorth: Double {
        businessCash + storeStockWorth - payablesTotal - storeCreditOwed - (data.taxes.businessSalesTaxOwed ?? 0) - businessLoansOwed - deferredRentOwed - shopTabsOwed - consignPayoutsOwed - partnersOwed + liquidatorOwed
    }

    /// The store's stock at the prices that the player sees, with the known fakes at $0. The Stock tile of the hub shows it
    /// (docs/71-financial-audit.md, C7). `storeStockWorth` is the true price, for the model checks.
    var seenStoreStockWorth: Double {
        memoized("seenStoreStockWorth") {
            data.raw.reduce(0) { Self.isInStore($1.status) ? $0 + $1.seen : $0 }
                + data.slabs.reduce(0) { Self.isInStore($1.status) ? $0 + $1.seen : $0 }
                + data.sealed.reduce(0) { Self.isInStore($1.status) ? $0 + seenPrice(of: $1) : $0 }
        }
    }

    /// The store's stock at market, for the Business tile.
    var storeStockWorth: Double {
        memoized("storeStockWorth") {
            data.raw.reduce(0) { Self.isInStore($1.status) ? $0 + $1.realMarket : $0 }
                + data.slabs.reduce(0) { Self.isInStore($1.status) ? $0 + $1.realMarket : $0 }
                + data.sealed.reduce(0) { Self.isInStore($1.status) ? $0 + realMarket(of: $1) : $0 }
        }
    }

    // MARK: - Transfers

    /// Moves money from the player's own account into the business account.
    func moveToBusiness(_ amount: Double) {
        let amount = floorCents(min(amount, data.cash))
        guard hasBusinessAccount, amount >= 0.01, let s = data.cardStore else { return }
        addLedger(-amount, .transfer, "Into the business account · \(s.name)", account: .personal)
        addLedger(amount, .transfer, "From your own account", account: .business)
        log("Moved \(money(amount)) into the business account of \(s.name).")
        save()
    }

    /// What the business account lacks for today's staff wages, in whole cents. Zero when the wages are paid or no staff come.
    var wagesShortfall: Double {
        guard data.cardStore != nil, storeOpenToday, !staffOnToday.isEmpty, !bizAfford(staffDailyWage) else { return 0 }
        return (max(0, staffDailyWage - businessCash) * 100).rounded(.up) / 100
    }

    /// Moves the wage shortfall from the player's own account into the business account (docs/69-ui-audit.md, phase 3).
    /// The player's own cash limits the move. Returns the amount moved.
    @discardableResult
    func moveWagesToBusiness() -> Double {
        let need = min(wagesShortfall, personalCash)
        guard need >= 0.01 else { return 0 }
        // The small extra keeps the floor to whole cents from losing a cent to float error.
        moveToBusiness(need + 0.001)
        return need
    }

    /// Pays the player from the business account (an owner's draw).
    func payYourself(_ amount: Double) {
        let amount = floorCents(min(amount, businessCash))
        guard hasBusinessAccount, amount >= 0.01, let s = data.cardStore else { return }
        addLedger(-amount, .transfer, "Owner's draw", account: .business)
        addLedger(amount, .transfer, "Owner's draw · \(s.name)", account: .personal)
        log("Paid yourself \(money(amount)) from the business account of \(s.name).")
        save()
    }

    /// Money in and out of the business account over the last `days` days, transfers apart.
    func businessFlow(days: Int) -> (moneyIn: Double, moneyOut: Double, putIn: Double, drawn: Double) {
        let today = data.day
        var result = (moneyIn: 0.0, moneyOut: 0.0, putIn: 0.0, drawn: 0.0)
        for e in data.ledger where e.account == .business && today - e.day < days {
            if e.category == .transfer {
                if e.amount > 0 { result.putIn += e.amount } else { result.drawn -= e.amount }
            } else if e.amount > 0 {
                result.moneyIn += e.amount
            } else {
                result.moneyOut -= e.amount
            }
        }
        return result
    }

    /// The bills that the business account pays in the next `days` days: rent with overhead, distributor bills, and the
    /// staff's wages.
    func businessBillsDue(within days: Int) -> Double {
        guard let s = data.cardStore else { return 0 }
        var total = 0.0
        if let left = daysUntilStoreRent, left <= days { total += s.rent + storeOverhead(s).total }
        total += payables.filter { $0.dueDay - data.day <= days }.reduce(0) { $0 + $1.owed }
        // The staff are paid each open day, at today's schedule and hours.
        total += staffDailyWage * Double(days) * Double(s.openDays.count) / 7
        return total
    }

    // MARK: - Open and close

    /// Opens the account at the lease. The player pays the cost to sign and the seed money into it from their own
    /// account. The investor's money goes in too. The business then pays the first rent, the deposit, and the build-out.
    func openBusinessAccount(storeName: String, contribution: Double) {
        data.businessCash = 0
        addLedger(-contribution, .transfer, "Into the business account · \(storeName)", account: .personal)
        addLedger(contribution, .transfer, "From your own account", account: .business)
    }

    /// A store from before the business account: the account opens with the next rent, the overhead, and two weeks of
    /// wages from the player's own cash, or all of it when that is less.
    func openLegacyBusinessAccount() {
        guard let s = data.cardStore, data.businessCash == nil else { return }
        data.businessCash = 0
        let need = s.rent + storeOverhead(s).total + Double(Balance.accountLegacyWageDays) * staffDailyWage
        let amount = floorCents(max(0, min(need, data.cash)))
        if amount >= 0.01 {
            addLedger(-amount, .transfer, "Into the business account · \(s.name)", account: .personal)
            addLedger(amount, .transfer, "From your own account", account: .business)
        }
        log("\(s.name) has its own business account now. Store sales go into it, and store bills come out of it. You moved \(money(amount)) into it to start. A bill that it cannot pay fails, so keep money in it.")
    }

    /// Brings a business account that is below zero back to zero (docs/71-financial-audit.md, A2). The player's own cash
    /// moves in with a transfer. A debt that the own cash cannot cover goes to collections, the same as an unpaid bill
    /// (`sendToCollections`, Model/Debt.swift). Returns a line, or nil when the account is not below zero.
    @discardableResult
    func coverBusinessDeficit(storeName: String) -> String? {
        let short = -(data.businessCash ?? 0)
        guard hasBusinessAccount, short >= 0.01 else { return nil }
        let own = floorCents(min(short, max(0, data.cash)))
        var line = "The business account of \(storeName) was \(money(short)) short."
        if own >= 0.01 {
            addLedger(-own, .transfer, "Covers the business account · \(storeName)", account: .personal)
            addLedger(own, .transfer, "From your own account", account: .business)
            line += " \(money(own)) came from your own account."
        }
        let rest = ((short - own) * 100).rounded() / 100
        if rest >= 0.01 {
            addLedger(rest, .loan, "Unpaid store bills · \(storeName)", account: .business)
            line += " " + sendToCollections(creditor: "\(storeName) bills", balance: rest, accrued: 0)
        }
        return line
    }

    /// Closes the account with the store. What is left goes to the player's own account. A deficit is covered first
    /// (`coverBusinessDeficit`). A loan of the business account moves to the player's own account: the player still owes
    /// it (docs/proposals/business-funding.md, 2A). Returns a line, or nil.
    func closeBusinessAccount(storeName: String) -> String? {
        guard data.businessCash != nil else { return nil }
        var moved = 0.0
        for i in data.debt.loans.indices where data.debt.loans[i].onBusiness {
            moved += data.debt.loans[i].payoff
            data.debt.loans[i].account = nil
        }
        settleLiquidatorAtClose()
        let advanceLine = settleAdvanceAtClose(storeName: storeName)
        let payoutLine = payConsignPayoutsAtClose(storeName: storeName)
        let cover = coverBusinessDeficit(storeName: storeName)
        if let advanceLine { log(advanceLine) }
        if let payoutLine { log(payoutLine) }
        if moved >= 0.01 {
            log("\(storeName) is closed, so the business loans moved to your own account. You still owe \(money(moved)). The payments come from your own cash now.")
        }
        let partnerLine = payPartnersAtClose(storeName: storeName)
        if let partnerLine { log(partnerLine) }
        let left = data.businessCash ?? 0
        var line: String? = cover
        if left >= 0.01 {
            addLedger(-left, .transfer, "Account closed", account: .business)
            addLedger(left, .transfer, "Business account closed · \(storeName)", account: .personal)
            line = (cover.map { $0 + " " } ?? "") + "The business account of \(storeName) closed. The \(money(left)) in it went to your own account."
        }
        data.businessCash = nil
        return line
    }

    private func floorCents(_ x: Double) -> Double { (x * 100).rounded(.down) / 100 }
}
