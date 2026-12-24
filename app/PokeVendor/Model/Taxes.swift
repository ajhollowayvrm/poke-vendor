import Foundation

// Sales tax, the estimated income tax, the seller's permit, and the 1099-K note (docs/26-taxes.md).

/// What the player owes the tax office. A save from an older build has none of it, so every field has a default.
struct TaxState: Codable, Hashable {
    /// The player has a seller's permit.
    var permit = false
    /// Sales tax that the player collected and has not paid yet. It is not the player's money.
    var salesTaxOwed = 0.0
    /// The part of `salesTaxOwed` that the store collected. The business account pays it. Optional, so old saves load.
    var businessSalesTaxOwed: Double?
    /// Income tax from a quarter that the player has not paid yet, with its penalties.
    var incomeTaxOwed = 0.0
    /// The loss of earlier quarters. It lowers the profit of the next quarter.
    var lossCarry = 0.0
    /// The year of `platformSales`, and the gross sales on TCGplayer, eBay, and Whatnot in that year.
    var platformYear = 0
    var platformSales = 0.0
    /// The 1099-K note is in the Activity log for this year.
    var platformNoted = false
    /// The gross of the cash sales that the player did not report, by quarter (`day / 91`). The game keeps 12 quarters.
    /// An audit looks back at all of them. Optional, so old saves load.
    var unreportedByQuarter: [Int: Double]?
}

/// A reminder that a tax payment is close.
struct TaxWarning: Hashable {
    let text: String
    /// The player has enough cash to pay it.
    let affordable: Bool
}

extension Balance {
    /// Sales tax on a sale at the player's store or show table.
    static var salesTaxRate: Double { HouseRules.value(.salesTax) }
    /// The player pays the sales tax every 4 weeks, on the day when `day % 28` is this number.
    static let salesTaxCycleDays = 28
    static let salesTaxDueOffset = 14
    /// The player pays estimated income tax every 13 weeks, on the day when `day % 91` is zero.
    static let incomeTaxCycleDays = 91
    /// The share of the quarter's net profit.
    static var incomeTaxRate: Double { HouseRules.value(.incomeTax) }
    static let taxWarningDays = 3
    /// A missed payment adds this share of the amount owed.
    static let taxPenaltyRate = 0.10
    /// The audit (docs/26-taxes.md, Report cash sales). The chance is the base plus a step for each `auditStepGross` of
    /// unreported gross in the last 4 quarters, up to the cap.
    static var auditBaseChance: Double { HouseRules.value(.audits) }
    static let auditStepChance = 0.01
    static let auditStepGross = 5_000.0
    static let auditMaxChance = 0.20
    static let auditQuarters = 12
    static let auditChanceQuarters = 4
    /// The back tax on the unreported gross, the penalty on the back tax, and the interest for a year.
    static let auditBackTaxRate = 0.20
    static let auditPenaltyRate = 0.75
    static let auditInterestRate = 0.08
    /// An audit with no unreported income costs this many hours of the morning. A bookkeeper takes the time.
    static let auditHours = 4.0
    static let sellerPermitFee = 50.0
    /// A year of 52 weeks. TCGplayer, eBay, and Whatnot report gross sales above this amount in one year.
    static let platformReportYearDays = 364
    static let platformReportThreshold = 2000.0
    /// The ledger entries that count for income tax: sales and other income, less the cost of the business. Card fees at
    /// shows, supplies, and gas are business costs (docs/71-financial-audit.md, A8).
    static let taxableCategories: Set<LedgerEntry.Category> = [
        .sale, .tips, .sponsorship, .creatorPayouts, .refund, .sealed, .singles, .grading, .showFees, .authentication, .wholesale,
        .storeRent, .storeOverhead, .wages, .storeEvents, .businessInterest, .businessCosts, .auctionFees,
        .paymentFees, .supplies, .gas,
        // Interest on savings is taxable income (docs/54-bank-accounts.md).
        .interestEarned,
    ]
}

extension Listing.Channel {
    /// The platform collects and pays the sales tax, and it reports the sales to the tax office.
    var reportsSales: Bool { self == .tcgplayer || self == .ebay || self == .ebayAuction || self == .whatnot }
}

@MainActor
extension GameStore {
    private func cents(_ value: Double) -> Double { (value * 100).rounded() / 100 }

    // MARK: - The seller's permit

    /// A store from an old save has a permit already.
    var hasSellerPermit: Bool { data.taxes.permit || data.cardStore != nil }

    func getSellerPermit() {
        guard !hasSellerPermit, canAffordCash(Balance.sellerPermitFee) else { return }
        addLedger(-Balance.sellerPermitFee, .tax, "Seller's permit")
        data.taxes.permit = true
        log("Got a seller's permit. A landlord wants one before a lease.", cash: -Balance.sellerPermitFee)
        save()
    }

    // MARK: - Sales tax

    var daysUntilSalesTax: Int {
        let cycle = Balance.salesTaxCycleDays
        return (Balance.salesTaxDueOffset - data.day % cycle + cycle - 1) % cycle + 1
    }

    /// The buyer pays the tax on top of the price. The player keeps it for the tax office. All the tax of one day at
    /// one place goes in one ledger entry.
    func collectSalesTax(on price: Double, at venue: String) {
        let tax = cents(price * Balance.salesTaxRate)
        guard tax > 0 else { return }
        let label = "Sales tax collected · \(venue)"
        let today = data.day
        // The store collects into the business account, and the business account pays it (Model/BusinessAccount.swift).
        // Sales tax that the player collects is cash. It never goes on the card.
        let account: MoneyAccount = activeAccount == .business ? .business : .personal
        let business: MoneyAccount? = account == .business ? .business : nil
        var found: Int?
        for i in data.ledger.indices.reversed() {
            let entry = data.ledger[i]
            if entry.day != today { break }
            if entry.category == .tax, entry.label == label, entry.account == business {
                found = i
                break
            }
        }
        if let found {
            data.ledger[found].amount += tax
            if account == .business { data.businessCash = (data.businessCash ?? 0) + tax } else { data.cash += tax }
        } else {
            addLedger(tax, .tax, label, account: account)
        }
        data.taxes.salesTaxOwed += tax
        if account == .business { data.taxes.businessSalesTaxOwed = (data.taxes.businessSalesTaxOwed ?? 0) + tax }
    }

    /// Pays the sales tax. Returns a line for the report, or nil when nothing is owed. When the player cannot pay,
    /// the penalty goes on the amount and the player pays it later.
    func remitSalesTax() -> String? {
        // The business account pays the part that the store collected. With no account, the player pays it all.
        if !hasBusinessAccount { data.taxes.businessSalesTaxOwed = nil }
        let bizPart = min(data.taxes.businessSalesTaxOwed ?? 0, data.taxes.salesTaxOwed)
        let bizPaid = bizPart >= 0.01 && bizAfford(bizPart)
        if bizPaid {
            bizLedger(-bizPart, .tax, "Sales tax paid · the store")
            data.taxes.salesTaxOwed -= bizPart
            data.taxes.businessSalesTaxOwed = nil
        }
        let owed = data.taxes.salesTaxOwed
        let bizLine = bizPaid ? "Sales tax paid: \(money(bizPart)) from the business account." : nil
        guard owed >= 0.01 else { return bizLine }
        // The business has no claim on the player's cash, and the player's own part does not wait for the business (A10).
        // The penalty goes on what is still unpaid.
        let bizLeft = min(data.taxes.businessSalesTaxOwed ?? 0, owed)
        let own = cents(owed - bizLeft)
        var unpaid = bizLeft
        var ownLine: String?
        if own >= 0.01 {
            if cashFor(own, "Sales tax") {
                addLedger(-own, .tax, "Sales tax paid")
                data.taxes.salesTaxOwed -= own
                ownLine = "Sales tax paid: \(money(own))."
            } else {
                unpaid += own
            }
        }
        guard unpaid >= 0.01 else { return [bizLine, ownLine].compactMap { $0 }.joined(separator: " ") }
        let penalty = cents(unpaid * Balance.taxPenaltyRate)
        data.taxes.salesTaxOwed += penalty
        let late = "You could not pay the sales tax of \(money(unpaid)). A penalty of \(money(penalty)) is added. Pay it in Finances."
        return ([bizLine, ownLine].compactMap { $0 } + [late]).joined(separator: " ")
    }

    // MARK: - Income tax

    var daysUntilIncomeTax: Int { Balance.incomeTaxCycleDays - data.day % Balance.incomeTaxCycleDays }

    /// The net profit of the days from `start` up to, but not including, `end`.
    func taxableProfit(from start: Int, to end: Int) -> Double {
        var profit = 0.0
        for entry in data.ledger where entry.day >= start && entry.day < end && entry.unreported != true
            && Balance.taxableCategories.contains(entry.category) {
            profit += entry.amount
        }
        return profit
    }

    /// The tax on a profit, after the loss of earlier quarters. Also the loss that goes to the next quarter.
    private func incomeTax(profit: Double) -> (tax: Double, carry: Double) {
        let taxable = profit - data.taxes.lossCarry
        return taxable > 0 ? (cents(taxable * Balance.incomeTaxRate), 0) : (0, -taxable)
    }

    /// The tax for the quarter that is running now, if it ended today.
    var incomeTaxEstimate: Double {
        let start = data.day / Balance.incomeTaxCycleDays * Balance.incomeTaxCycleDays
        return incomeTax(profit: taxableProfit(from: start, to: data.day + 1)).tax
    }

    /// Adds the tax of the quarter that just ended to what the player owes, then pays it. A missed payment adds a
    /// penalty, and the player owes the amount until they pay it.
    private func settleIncomeTax() -> [String] {
        let end = data.day
        let result = incomeTax(profit: taxableProfit(from: end - Balance.incomeTaxCycleDays, to: end))
        data.taxes.lossCarry = result.carry
        data.taxes.incomeTaxOwed += result.tax
        let owed = data.taxes.incomeTaxOwed
        var lines: [String]
        if owed < 0.01 {
            lines = ["No income tax was due for this quarter."]
        } else if cashFor(owed, "Income tax") {
            addLedger(-owed, .tax, "Estimated income tax")
            data.taxes.incomeTaxOwed = 0
            lines = ["Estimated income tax paid: \(money(owed))."]
        } else {
            let penalty = cents(owed * Balance.taxPenaltyRate)
            data.taxes.incomeTaxOwed = owed + penalty
            lines = ["You could not pay the income tax of \(money(owed)). A penalty of \(money(penalty)) is added. Pay it in Finances."]
        }
        if Double.random(in: 0..<1) < auditChance { lines += runAudit() }
        return lines
    }

    // MARK: - Report cash sales

    /// The player reports cash sales for income tax. This is the default.
    var reportsCashSales: Bool { data.settings.reportCashSales ?? true }

    func setReportCashSales(_ report: Bool) {
        data.settings.reportCashSales = report
        save()
    }

    /// The tax quarter of a day. A quarter is one income tax cycle.
    private func taxQuarter(_ day: Int) -> Int { day / Balance.incomeTaxCycleDays }

    /// Adds the gross of a cash sale that the player did not report. Keeps the last 12 quarters.
    /// `saleDay` is the day of the sale that a reversal takes back. A sale from a quarter that is gone changes nothing.
    func noteUnreported(_ gross: Double, saleDay: Int? = nil) {
        let quarter = taxQuarter(data.day)
        let target = taxQuarter(saleDay ?? data.day)
        var byQuarter = data.taxes.unreportedByQuarter ?? [:]
        if gross < 0, byQuarter[target] == nil { return }
        byQuarter[target, default: 0] = max(0, byQuarter[target, default: 0] + gross)
        byQuarter = byQuarter.filter { $0.key > quarter - Balance.auditQuarters }
        data.taxes.unreportedByQuarter = byQuarter
    }

    /// The unreported gross of the 12 quarters that an audit checks, up to the quarter that just ended.
    var unreportedTotal: Double { (data.taxes.unreportedByQuarter ?? [:]).values.reduce(0, +) }

    /// The chance of an audit roll on this day: 1%, plus 1% for each $5,000 of unreported gross in the last
    /// 4 quarters, up to 20%.
    var auditChance: Double { auditChance(through: taxQuarter(data.day) - 1) }

    /// The chance at the next tax date, for the screen. It counts the current quarter too, because the next roll (at the end
    /// of this quarter) uses the quarters up to the current one.
    var auditChanceAtNextDate: Double { auditChance(through: taxQuarter(data.day)) }

    private func auditChance(through last: Int) -> Double {
        let recent = (data.taxes.unreportedByQuarter ?? [:]).filter { $0.key > last - Balance.auditChanceQuarters && $0.key <= last }
            .values.reduce(0, +)
        let steps = (recent / Balance.auditStepGross).rounded(.down)
        return min(Balance.auditMaxChance, Balance.auditBaseChance + Balance.auditStepChance * steps)
    }

    /// An audit, now. It looks back 12 quarters. The back tax is 20% of the unreported gross, the penalty is 75% of the
    /// back tax, and the interest is 8% a year on both, from the end of each quarter. The player pays from cash. With
    /// not enough cash, the bill goes to collections. The audit clears the quarters, so the game never bills one twice.
    /// With no unreported gross, the audit costs hours, and a bookkeeper takes that time.
    func runAudit() -> [String] {
        let byQuarter = data.taxes.unreportedByQuarter ?? [:]
        let gross = byQuarter.values.reduce(0, +)
        guard gross >= 0.01 else {
            if hasBookkeeper { return ["The tax office audited you. Your bookkeeper answered it, and it cost you no time."] }
            data.hour = min(Balance.dayEnd, data.hour + Balance.auditHours)
            return ["The tax office audited you. You found no unreported income. The audit took \(Int(Balance.auditHours)) hours of your morning."]
        }
        var tax = 0.0, penalty = 0.0, interest = 0.0
        for (quarter, amount) in byQuarter {
            let due = amount * Balance.auditBackTaxRate
            let fine = due * Balance.auditPenaltyRate
            let years = Double(max(0, data.day - (quarter + 1) * Balance.incomeTaxCycleDays)) / 365
            tax += due
            penalty += fine
            interest += (due + fine) * Balance.auditInterestRate * years
        }
        tax = cents(tax)
        penalty = cents(penalty)
        interest = cents(interest)
        let total = cents(tax + penalty + interest)
        data.taxes.unreportedByQuarter = nil
        let head = "The tax office audited you and found \(money(gross)) of cash sales that you did not report. Back tax \(money(tax)), penalty \(money(penalty)), interest \(money(interest))."
        if canAffordCash(total) {
            addLedger(-tax, .tax, "Audit back tax")
            addLedger(-penalty, .tax, "Audit penalty")
            if interest >= 0.01 { addLedger(-interest, .tax, "Audit interest") }
            log("Paid \(money(total)) after a tax audit.", cash: -total)
            return [head + " You paid \(money(total))."]
        }
        let line = sendToCollections(creditor: "IRS", balance: cents(tax + penalty), accrued: interest, category: .tax)
        return [head + " You could not pay. " + line]
    }

    /// The player pays what they owe now: the sales tax, or the income tax that came due and is unpaid.
    /// `from`: the account that pays, chosen in the Wallet. Nil: the active account.
    func payTaxes(income: Bool, from: MoneyAccount? = nil) {
        let restore = paying(from: from ?? activeAccount)
        defer { restore() }
        let owed = income ? data.taxes.incomeTaxOwed : data.taxes.salesTaxOwed
        guard owed >= 0.01, canAffordCash(owed) else { return }
        addLedger(-owed, .tax, income ? "Income tax paid" : "Sales tax paid")
        if income { data.taxes.incomeTaxOwed = 0 } else {
            data.taxes.salesTaxOwed = 0
            data.taxes.businessSalesTaxOwed = nil
        }
        log("Paid \(money(owed)) of \(income ? "income" : "sales") tax.", cash: -owed)
        save()
    }

    // MARK: - Warnings and the day

    /// The payments that come due in the next few days.
    var taxWarnings: [TaxWarning] {
        var out: [TaxWarning] = []
        let sales = data.taxes.salesTaxOwed
        if sales >= 0.01, daysUntilSalesTax <= Balance.taxWarningDays {
            out.append(TaxWarning(text: "Sales tax of \(money(sales)) is due in \(daysUntilSalesTax) day\(daysUntilSalesTax == 1 ? "" : "s"). You have \(money(cash)).",
                                  affordable: canAffordCash(sales)))
        }
        let income = data.taxes.incomeTaxOwed + incomeTaxEstimate
        if income >= 0.01, daysUntilIncomeTax <= Balance.taxWarningDays {
            out.append(TaxWarning(text: "Estimated income tax of about \(money(income)) is due in \(daysUntilIncomeTax) day\(daysUntilIncomeTax == 1 ? "" : "s"). You have \(money(cash)).",
                                  affordable: canAffordCash(income)))
        }
        return out
    }

    /// Tax payments and warnings, after the clock moves. A missed payment adds a penalty. The run goes on.
    func taxesEndDay() -> [String] {
        var lines: [String] = []
        if data.day % Balance.salesTaxCycleDays == Balance.salesTaxDueOffset {
            if let line = remitSalesTax() { lines.append(line) }
        } else if daysUntilSalesTax == Balance.taxWarningDays, data.taxes.salesTaxOwed >= 0.01 {
            lines.append("Sales tax of \(money(data.taxes.salesTaxOwed)) is due in \(Balance.taxWarningDays) days.")
        }
        if data.day > 0, data.day % Balance.incomeTaxCycleDays == 0 {
            lines += settleIncomeTax()
        } else if daysUntilIncomeTax == Balance.taxWarningDays {
            let estimate = data.taxes.incomeTaxOwed + incomeTaxEstimate
            if estimate >= 0.01 {
                lines.append("Estimated income tax of about \(money(estimate)) is due in \(Balance.taxWarningDays) days.")
            }
        }
        return lines
    }

    // MARK: - The 1099-K note

    /// An online platform pays the sales tax itself. When its sales for the year pass the limit, the platform
    /// reports them, and the Activity log says so.
    func notePlatformSale(channel: Listing.Channel, price: Double) {
        guard channel.reportsSales else { return }
        var taxes = data.taxes
        let year = data.day / Balance.platformReportYearDays
        if taxes.platformYear != year {
            taxes.platformYear = year
            taxes.platformSales = 0
            taxes.platformNoted = false
        }
        taxes.platformSales += price
        let report = !taxes.platformNoted && taxes.platformSales >= Balance.platformReportThreshold
        if report { taxes.platformNoted = true }
        data.taxes = taxes
        if report {
            log("Your online sales passed \(money(Balance.platformReportThreshold)) this year. TCGplayer, eBay, and Whatnot send a 1099-K to the tax office. Your income tax counts these sales.")
        }
    }

    // MARK: - The calendar

    func taxEntries(day: Int) -> [CalendarEntry] {
        var out: [CalendarEntry] = []
        let salesDue = day == data.day || day == data.day + daysUntilSalesTax
        if day % Balance.salesTaxCycleDays == Balance.salesTaxDueOffset,
           data.taxes.salesTaxOwed >= 0.01 || data.cardStore != nil || data.vendorKit {
            out.append(CalendarEntry(kind: .rent, title: "Sales tax due",
                                     detail: salesDue ? "\(money(data.taxes.salesTaxOwed)) set aside" : "Every 4 weeks"))
        }
        if day > 0, day % Balance.incomeTaxCycleDays == 0 {
            let incomeDue = day == data.day || day == data.day + daysUntilIncomeTax
            out.append(CalendarEntry(kind: .rent, title: "Estimated income tax due",
                                     detail: incomeDue ? "About \(money(data.taxes.incomeTaxOwed + incomeTaxEstimate))" : "Every 13 weeks"))
        }
        return out
    }
}
