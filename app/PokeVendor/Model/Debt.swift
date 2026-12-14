import Foundation

// Credit, loans, payday loans, the pawn shop, and collections (docs/27-debt-and-loans.md). The credit card is in
// Model/CreditCard.swift. The line of credit is gone: an old save moves its line onto the card (`retireLine`).

extension Balance {
    /// The credit score: the range, the start, and the changes.
    static let creditScoreRange = 300...850
    static let startingCreditScore = 650
    static let scoreOnTime = 4
    static let scorePaidOff = 10
    static let scoreFirstMiss = -45
    static let scoreLaterMiss = -25
    static let scoreInquiry = -5
    static let scoreCollections = -100
    /// A credit card that uses more than this share of its limit lowers the score by the amount.
    static let utilizationPenalties: [(share: Double, points: Int)] = [(0.7, 35), (0.3, 15)]
    /// A loan payment comes due every 4 weeks. A payday loan comes due after 2 weeks.
    static let loanCycleDays = 28
    static let paydayTermDays = 14
    static let loanWarningDays = 3
    /// A year of 52 weeks. Interest accrues every day at APR / 364.
    static let interestYearDays = 364.0
    /// The installment payments of all loans must stay under this share of 4 weeks of pay.
    static let loanPaymentShare = 0.20
    /// Personal loans: the lowest score, then (score, APR, the largest amount) from the best tier down.
    static let personalMinScore = 580
    static let personalTiers: [(score: Int, apr: Double, cap: Double)] = [(740, 0.09, 10_000), (670, 0.14, 5_000), (580, 0.24, 2_000)]
    static let personalTerms = [6, 12, 24]
    static let personalFeeRate = 0.03
    /// Business loans: the seller's permit, a history of sales, and a cap of half a year of sales.
    static let businessMinScore = 620
    static let businessTiers: [(score: Int, apr: Double)] = [(700, 0.10), (620, 0.13)]
    static let businessTerms = [12, 24, 36]
    static let businessFeeRate = 0.02
    static let businessHistoryDays = 91
    static let businessMinSales = 1_000.0
    static let businessSalesShare = 0.5
    static let businessCap = 25_000.0
    /// A missed payment adds this fee, or this share of the payment when it is more.
    static let lateFee = 30.0
    static let lateFeeRate = 0.05
    /// Three missed payments in a row send the debt to collections.
    static let missesToCollections = 3
    /// Payday loans: the fee for each $100 for one term, the largest amount, and the most rollovers.
    static let paydayFeePer100 = 15.0
    static let paydayCap = 500.0
    static let paydayMaxRollovers = 4
    /// A bounced payday payment adds this fee before the debt goes to collections.
    static let paydayBounceFee = 30.0
    /// The pawn shop: the share of market it lends, the fee for each 4 weeks, and the smallest item.
    static let pawnLoanShare = 0.40
    static let pawnFeeRate = 0.20
    static let pawnMinMarket = 20.0
    /// Collections add this share of the debt, and take this share of each paycheck.
    static let collectionsFeeRate = 0.20
    static let garnishShare = 0.25
    /// The growth of a debt in collections, every 4 weeks.
    static let collectionsGrowth = 0.02
    /// The family loan: the amounts and the step, the interest (the IRS short-term rate, fixed for the loan), the chance each 4 weeks
    /// that the relative asks for the money back and the days to pay then, the term, and the hours that the ask takes.
    static let familyMin = 500.0
    static let familyMax = 5_000.0
    static let familyStep = 100.0
    static let afrShortTerm = 0.046
    static let familyCallChance = 0.04
    static let familyCallDays = 28
    static let familyTermDays = 336
    static let familyAskHours = 1.0
    static let familyNames = ["Aunt Carol", "Uncle Dave", "Grandma Joan", "Aunt Linda", "Uncle Ray", "Grandpa Walt"]
}

/// A loan with a fixed payment, or a payday loan. Interest accrues every day on the balance.
struct Loan: Codable, Identifiable, Hashable {
    enum Kind: String, Codable {
        case personal = "Personal loan", business = "Business loan", payday = "Payday loan"
        /// A car loan (Model/Cars.swift). A car loan in collections loses the car.
        case auto = "Car loan"
        /// A loan from a relative (docs/proposals/business-funding.md, 1A). It has no fixed payment and no credit report.
        case family = "Family loan"
        /// A 0% loan from a lending platform and the player's network (docs/proposals/business-funding.md, 1D). No credit report, no late fee.
        case community = "Community loan"
        /// A small loan from a nonprofit lender and a bank loan with an SBA guarantee (docs/proposals/business-funding.md, 2B and 2C).
        /// Both come by an application (Model/BigLoans.swift).
        case microloan = "Microloan", sba = "SBA loan"
    }

    var id = UUID()
    let kind: Kind
    let lender: String
    let amount: Double
    let apr: Double
    /// The payment every 4 weeks. For a payday loan, the fee for each term.
    let payment: Double
    let startDay: Int
    var balance: Double
    /// Interest and fees that the player owes and has not paid.
    var accrued = 0.0
    /// The part of an earlier payment that the player missed.
    var pastDue = 0.0
    var nextDueDay: Int
    var paymentsLeft: Int
    /// Missed payments in a row.
    var missed = 0
    var rollovers = 0
    /// The account that the loan pays into and takes its payments from (docs/proposals/business-funding.md, 2A). Nil: the
    /// player's own account. `.business`: the business account, which never uses the card.
    var account: MoneyAccount?
    /// A family loan: the day the relative wants the money back. Nil: no call-back.
    var demandDay: Int?
    /// A community loan: the contacts who lent. A missed payment costs each of them points.
    var lenderIDs: [String]?
    /// An SBA loan: the guaranty fee that the lender took from the money.
    var guarantyFee: Double?
    /// The lender can take stock when the loan defaults (Model/BigLoans.swift, `seizeCollateral`).
    var collateral: Bool?
    /// What the money was for: "Move the store", "Stock", or "Pay off debt". It shows on the offer and in the ledger label. It does not lock the money.
    var use: String?
    /// The partners who guaranteed the loan with the player.
    var guarantors: [String]?

    /// The day the loan takes its next payment. A call-back of a family loan can come before the due day.
    var dueDay: Int { demandDay.map { min($0, nextDueDay) } ?? nextDueDay }
    /// What the next due day takes: the whole payoff for a payday loan and a family loan, and a payment for the others.
    var dueAmount: Double {
        switch kind {
        case .payday, .family: payoff
        case .personal, .business, .auto, .community, .microloan, .sba: min(payment + pastDue, payoff)
        }
    }

    /// What the player pays to close the loan today.
    var payoff: Double { balance + accrued }
    /// The loan is on the business account.
    var onBusiness: Bool { account == .business }
    /// The lender tells the credit bureau about the loan. A payday loan does not. The score moves only for a loan that does.
    var reportsToBureau: Bool {
        switch kind {
        case .payday, .family, .community: false
        case .personal, .business, .auto, .microloan, .sba: true
        }
    }
    /// The interest of a business loan, or of a loan that the business account pays, counts against income tax.
    var category: LedgerEntry.Category { kind == .business || kind == .microloan || kind == .sba || onBusiness ? .businessInterest : .interest }
}

/// A revolving line of credit from an old save. The game has no line now: `retireLine` moves it onto the card.
struct CreditLine: Codable, Hashable {
    let apr: Double
    let limit: Double
    let openedDay: Int
    var balance = 0.0
    var accrued = 0.0
    var pastDue = 0.0
    var nextDueDay: Int
    var missed = 0
    /// When the cash is short for home rent, the game draws the gap from the line.
    var overdraft = true

    var available: Double { max(0, limit - balance) }
    var payoff: Double { balance + accrued }
}

/// An item that the pawn shop holds. The item is not in Inventory until the player gets it back.
struct PawnTicket: Codable, Identifiable, Hashable {
    var id = UUID()
    var card: OwnedCard?
    var sealed: SealedItem?
    /// The card is a slab, and goes back to the slabs.
    var slab = false
    let name: String
    let market: Double
    let loan: Double
    let fee: Double
    var dueDay: Int
}

/// A debt that a lender sold to a collector. It has no due day. The collector takes a share of each paycheck.
struct CollectionAccount: Codable, Identifiable, Hashable {
    var id = UUID()
    let creditor: String
    let day: Int
    var balance: Double
    /// The collection fee and the old interest. The player pays them first.
    var fees: Double
    /// The category of the debt before it went to collections. A payment books under it, so a tax bill stays a tax
    /// (docs/71-financial-audit.md, A14). Nil: a loan.
    var category: LedgerEntry.Category?

    var owed: Double { balance + fees }
}

struct DebtState: Codable, Hashable {
    var score = Balance.startingCreditScore
    var loans: [Loan] = []
    /// Only in an old save, until `retireLine` moves it onto the card.
    var line: CreditLine?
    var pawns: [PawnTicket] = []
    var collections: [CollectionAccount] = []
    var interestPaid = 0.0
    /// The credit card (Model/CreditCard.swift). Nil after collections closed it.
    var card: CreditCard?
    /// True after the starter card came, so a closed card does not come back.
    var cardIssued: Bool?
    /// The relative who can lend (docs/proposals/business-funding.md, 1A). Nil until the Loans screen first needs it.
    var family: FamilyState?
    /// The revenue advance of the store (docs/proposals/business-funding.md, 1C). Nil: none open.
    var advance: RevenueAdvance?
    /// A community loan round that is open (docs/proposals/business-funding.md, 1D), and true after a default: no more community loans.
    var communityRound: CommunityRound?
    var communityBlocked: Bool?
    /// An application for a microloan or an SBA loan (Model/BigLoans.swift). Nil: none.
    var application: LoanApplication?
}

/// The relative: the name, whether the player asked already (one family loan in a run), and whether the relative will lend
/// no more because the player missed the due day.
struct FamilyState: Codable, Hashable {
    var name: String
    var used = false
    var closed = false
}

/// A loan that the bank says yes to, before the player picks the amount and the term.
struct LoanOffer: Hashable {
    let kind: Loan.Kind
    let lender: String
    let apr: Double
    let feeRate: Double
    let maxAmount: Double
    let terms: [Int]
    /// `.business`: the money goes into the business account, and the business account pays the loan. Nil: the player's own.
    var account: MoneyAccount?
}

/// A reminder that a debt payment is close.
struct DebtWarning: Hashable {
    let text: String
    let affordable: Bool
}

/// The payment every 4 weeks that pays off `amount` in `periods` payments.
func amortizedPayment(amount: Double, apr: Double, periods: Int) -> Double {
    let rate = apr * Double(Balance.loanCycleDays) / Balance.interestYearDays
    guard rate > 0 else { return amount / Double(periods) }
    return amount * rate / (1 - pow(1 + rate, -Double(periods)))
}

/// The largest amount that a payment of `payment` pays off in `periods` payments.
func amortizedAmount(payment: Double, apr: Double, periods: Int) -> Double {
    let rate = apr * Double(Balance.loanCycleDays) / Balance.interestYearDays
    guard rate > 0 else { return payment * Double(periods) }
    return payment * (1 - pow(1 + rate, -Double(periods))) / rate
}

@MainActor
extension GameStore {
    private func cents(_ value: Double) -> Double { (value * 100).rounded() / 100 }

    // MARK: - The credit score

    /// The score that lenders see: the stored score, less the penalty for a card near its limit.
    var creditScore: Int {
        var score = data.debt.score
        if let card = data.debt.card, card.limit > 0 {
            let share = card.owed / card.limit
            score -= Balance.utilizationPenalties.first { share > $0.share }?.points ?? 0
        }
        return min(Balance.creditScoreRange.upperBound, max(Balance.creditScoreRange.lowerBound, score))
    }

    var creditRating: String {
        switch creditScore {
        case 740...: "Very good"
        case 670..<740: "Good"
        case 580..<670: "Fair"
        default: "Poor"
        }
    }

    func changeScore(_ points: Int) {
        let range = Balance.creditScoreRange
        data.debt.score = min(range.upperBound, max(range.lowerBound, data.debt.score + points))
    }

    // MARK: - Totals

    var inCollections: Bool { !data.debt.collections.isEmpty }

    /// Everything the player owes to a lender, a collector, or the pawn shop.
    var totalDebt: Double {
        let d = data.debt
        return d.loans.reduce(0) { $0 + $1.payoff } + (d.card.map { $0.owed + $0.accrued } ?? 0)
            + d.pawns.reduce(0) { $0 + $1.loan + $1.fee } + d.collections.reduce(0) { $0 + $1.owed } + advanceOwed
    }

    var pawnedValue: Double { data.debt.pawns.reduce(0) { $0 + $1.market } }

    /// What the loans of the business account, and the revenue advance, still cost to pay off. The store owes it, so the store card shows it.
    var businessLoansOwed: Double { data.debt.loans.filter(\.onBusiness).reduce(0) { $0 + $1.payoff } + advanceOwed }

    /// The account that pays a loan. A loan on the business account falls back to the player's own account when the
    /// business account is gone.
    func loanAccount(_ loan: Loan) -> MoneyAccount { loan.onBusiness && hasBusinessAccount ? .business : .personal }

    /// The account of the loan can pay this amount. A loan payment never uses the card.
    func canPayLoan(_ loan: Loan, _ amount: Double) -> Bool { balance(loanAccount(loan)) >= amount - 0.001 }

    /// Runs `body` with the account of the loan as the active account, so the ledger entries land in it.
    private func onAccount<T>(of loan: Loan, _ body: () -> T) -> T {
        loanAccount(loan) == .business ? asBusiness(body) : body()
    }

    /// Money that is the player's but not cash yet: auction payouts that are due, the cash in vending machines, and the
    /// refunds for missing distributor shipments, which come on their day (docs/71-financial-audit.md, C9).
    var owedToPlayer: Double {
        data.auctionPayouts.reduce(0) { $0 + $1.amount } + data.machines.reduce(0) { $0 + $1.cashBox }
            + data.retail.missingShipments.reduce(0) { $0 + $1.refund } + liquidatorOwed
    }

    /// The vehicles at what they sell for: the car and every other vehicle, at the resale share, less the repair that each
    /// needs. The loan on a vehicle is in `totalDebt` (docs/71-financial-audit.md, C2).
    var vehiclesWorth: Double {
        carSaleValue + data.life.vehicles.reduce(0) { $0 + vehicleSaleValue($1) }
    }

    /// The lease deposit, which the landlord gives back at a close with no buyout. It counts while the lease is in good
    /// standing: the store stands, and its account is not in the red (docs/71-financial-audit.md, C2).
    var leaseDepositHeld: Double {
        guard let s = data.cardStore, businessCash >= 0 else { return 0 }
        return s.deposit
    }

    /// Store credit the player holds at the game shops. It spends like cash there.
    var shopCreditTotal: Double { data.shops.values.reduce(0) { $0 + $1.credit } }

    /// The bills the player owes now, apart from debt and tax: unpaid PSA orders, the distributor's net-30 bills, the
    /// store credit that customers hold at the player's store, the deposits that they paid ahead, and the rent that the landlord deferred.
    var billsOwed: Double { unpaidGradingTotal + payablesTotal + storeCreditOwed + counterDepositsOwed + deferredRentOwed + shopTabsOwed + consignPayoutsOwed + plugFrontOwed + partnersOwed }

    /// Cash and stock, less every debt, bill, and tax that the player owes (docs/08-ui-direction.md, Finances).
    var netWorth: Double { netWorth(stock: marketValue) }

    /// The net worth that the player sees: the stock at its quotes.
    var seenNetWorth: Double { netWorth(stock: seenMarketValue) }

    private func netWorth(stock: Double) -> Double {
        personalCash + savingsTotal + businessCash + stock + pawnedValue + owedToPlayer + shopCreditTotal
            + vehiclesWorth + leaseDepositHeld - totalDebt - billsOwed - data.taxes.salesTaxOwed - data.taxes.incomeTaxOwed
    }

    /// The installment payments of every open loan, for 4 weeks.
    /// A loan that the business account pays is not part of the player's own debt-to-income check.
    private var installmentPayments: Double {
        data.debt.loans.filter { $0.reportsToBureau && !$0.onBusiness }.reduce(0) { $0 + $1.payment }
    }

    // MARK: - Offers

    /// Why the bank says no, or nil when it can say yes.
    func personalLoanBlock() -> String? {
        if inCollections { return "A debt is in collections. Pay it first." }
        guard let job else { return "The bank wants proof of income. Get a job first." }
        if creditScore < Balance.personalMinScore { return "The bank wants a score of \(Balance.personalMinScore) or more." }
        let room = job.weeklyPay * 4 * Balance.loanPaymentShare - installmentPayments
        if room < 25 { return "Your loan payments are already \(Int(Balance.loanPaymentShare * 100))% of your pay." }
        return nil
    }

    var personalLoanOffer: LoanOffer? {
        guard personalLoanBlock() == nil, let job,
              let tier = Balance.personalTiers.first(where: { creditScore >= $0.score }) else { return nil }
        let room = job.weeklyPay * 4 * Balance.loanPaymentShare - installmentPayments
        let longest = Balance.personalTerms.max() ?? 12
        let byPay = amortizedAmount(payment: room, apr: tier.apr, periods: longest)
        let cap = (min(tier.cap, byPay) / 100).rounded(.down) * 100
        guard cap >= 100 else { return nil }
        return LoanOffer(kind: .personal, lender: "First Federal Bank", apr: tier.apr, feeRate: Balance.personalFeeRate,
                         maxAmount: cap, terms: Balance.personalTerms)
    }

    /// The card sales of the last 91 days: the base of a business loan.
    var businessSales: Double {
        // The last 91 days with today: a day after `start` and no later than today.
        let start = data.day - Balance.businessHistoryDays
        return data.ledger.filter { $0.day > start && $0.category == .sale }.reduce(0) { $0 + $1.amount }
    }

    func businessLoanBlock() -> String? {
        if inCollections { return "A debt is in collections. Pay it first." }
        if !hasSellerPermit { return "The bank wants a seller's permit. Get one in the tax box." }
        if data.day < Balance.businessHistoryDays {
            return "The bank wants \(Balance.businessHistoryDays) days of sales history. You have \(data.day)."
        }
        if businessSales < Balance.businessMinSales {
            return "The bank wants \(money(Balance.businessMinSales)) of card sales in the last \(Balance.businessHistoryDays) days. You have \(money(businessSales))."
        }
        if creditScore < Balance.businessMinScore { return "The bank wants a score of \(Balance.businessMinScore) or more." }
        return nil
    }

    var businessLoanOffer: LoanOffer? {
        guard businessLoanBlock() == nil,
              let tier = Balance.businessTiers.first(where: { creditScore >= $0.score }) else { return nil }
        let owed = data.debt.loans.filter { $0.kind == .business }.reduce(0) { $0 + $1.balance }
        let yearSales = businessSales * Balance.interestYearDays / Double(Balance.businessHistoryDays)
        let cap = (min(Balance.businessCap, yearSales * Balance.businessSalesShare) - owed) / 100
        let amount = cap.rounded(.down) * 100
        guard amount >= 500 else { return nil }
        return LoanOffer(kind: .business, lender: "Community Business Bank", apr: tier.apr, feeRate: Balance.businessFeeRate,
                         maxAmount: amount, terms: Balance.businessTerms)
    }

    func paydayBlock() -> String? {
        guard job != nil else { return "A payday lender wants a paycheck. Get a job first." }
        if data.debt.loans.contains(where: { $0.kind == .payday }) { return "You have a payday loan already." }
        return nil
    }

    var paydayCap: Double {
        guard let job else { return 0 }
        return min(Balance.paydayCap, (job.weeklyPay / 2 / 100).rounded(.down) * 100)
    }

    // MARK: - Borrowing

    func takeLoan(_ offer: LoanOffer, amount: Double, periods: Int) {
        let amount = cents(min(amount, offer.maxAmount))
        guard amount > 0, offer.terms.contains(periods) else { return }
        let account: MoneyAccount? = offer.account == .business && hasBusinessAccount ? .business : nil
        let payment = cents(amortizedPayment(amount: amount, apr: offer.apr, periods: periods))
        let fee = cents(amount * offer.feeRate)
        let loan = Loan(kind: offer.kind, lender: offer.lender, amount: amount, apr: offer.apr, payment: payment,
                        startDay: data.day, balance: amount, nextDueDay: data.day + Balance.loanCycleDays, paymentsLeft: periods,
                        account: account)
        if loan.reportsToBureau { changeScore(Balance.scoreInquiry) }
        addLedger(amount, .loan, "\(offer.kind.rawValue) · \(offer.lender)", account: account)
        if fee > 0 {
            addLedger(-fee, loan.category, "Origination fee · \(offer.lender)", account: account)
            data.debt.interestPaid += fee
        }
        data.debt.loans.append(loan)
        log("Took a \(offer.kind.rawValue.lowercased()) of \(money(amount)) at \(percent(offer.apr)) APR. \(periods) payments of \(money(payment)), every 4 weeks."
            + (account == .business ? " The money is in the business account, and the business account pays the loan." : ""),
            cash: amount - fee)
        save()
    }

    func takePayday(_ amount: Double) {
        guard paydayBlock() == nil, amount > 0, amount <= paydayCap else { return }
        let fee = cents(amount / 100 * Balance.paydayFeePer100)
        let loan = Loan(kind: .payday, lender: "QuickCash Advance", amount: amount, apr: 0, payment: fee,
                        startDay: data.day, balance: amount, accrued: fee, nextDueDay: data.day + Balance.paydayTermDays, paymentsLeft: 1)
        addLedger(amount, .loan, "Payday loan · QuickCash Advance")
        data.debt.loans.append(loan)
        log("Took a payday loan of \(money(amount)). \(money(amount + fee)) is due in \(Balance.paydayTermDays) days.", cash: amount)
        save()
    }

    // MARK: - The family loan

    /// The relative who can lend. The first call picks one, and the pick stays for the run.
    func ensureFamily() {
        guard data.debt.family == nil else { return }
        data.debt.family = FamilyState(name: Balance.familyNames.randomElement() ?? "Aunt Carol")
    }

    var familyLoan: Loan? { data.debt.loans.first { $0.kind == .family } }

    /// Why the relative cannot lend now, or nil. One family loan in a run, and none after a missed due day.
    func familyBlock() -> String? {
        guard let f = data.debt.family else { return nil }
        if f.closed { return "\(f.name) will not lend again. You missed the due day." }
        if f.used { return "You asked \(f.name) for a loan already. A family helps once in a run." }
        return nil
    }

    #if DEBUG
    /// Test tool: sets the result of the call-back roll.
    static var forceFamilyCall: Bool?
    #endif

    /// The player asks the relative for `amount`: $500 to $5,000 in steps of $100. It takes an hour. The money goes to the
    /// player's own cash at the IRS rate, with no fee and no credit report. Returns the result text, or nil when the ask is refused.
    @discardableResult
    func askFamily(_ amount: Double) -> String? {
        ensureFamily()
        guard let f = data.debt.family, familyBlock() == nil,
              amount >= Balance.familyMin, amount <= Balance.familyMax,
              amount.truncatingRemainder(dividingBy: Balance.familyStep) == 0 else { return nil }
        guard spendHours(Balance.familyAskHours) else { return "You do not have an hour free today." }
        let loan = Loan(kind: .family, lender: f.name, amount: amount, apr: Balance.afrShortTerm, payment: amount, startDay: data.day,
                        balance: amount, nextDueDay: data.day + Balance.familyTermDays, paymentsLeft: 1)
        addLedger(amount, .loan, "Family loan · \(f.name)", account: .personal)
        data.debt.loans.append(loan)
        data.debt.family?.used = true
        let text = "\(f.name) lent you \(money(amount)) at \(percent(Balance.afrShortTerm)) a year. There is no fixed payment: pay any amount at any time. All of it is due on day \(loan.nextDueDay + 1). \(f.name) can ask for it back sooner."
        log(text, cash: amount)
        save()
        return text
    }

    /// One day of a family loan. On the due day (or the call-back day), the game pays the whole balance when the cash is enough.
    /// If it is not enough, the balance stays, with no interest after that day, and the relative lends no more. The loan never goes
    /// to collections and never touches the credit score. Every 4 weeks there is a chance of a call-back: the whole balance is due in 28 days.
    private func familyEndDay(_ loan: inout Loan) -> [String] {
        let today = data.day
        guard loan.missed == 0 else { return [] }
        if today >= loan.dueDay {
            let owed = loan.payoff
            if canAffordCash(owed) {
                book(owed, accrued: &loan.accrued, balance: &loan.balance, category: loan.category, label: loan.kind.rawValue)
                return ["You paid \(loan.lender) back: \(money(owed)). The family loan is paid off."]
            }
            loan.missed = 1
            loan.pastDue = owed
            data.debt.family?.closed = true
            return ["You could not pay \(loan.lender) back \(money(owed)) on the due day. You still owe it, with no more interest, and \(loan.lender) will not lend again."]
        }
        if loan.demandDay == nil, today > loan.startDay, (today - loan.startDay) % Balance.loanCycleDays == 0,
           loan.nextDueDay - today > Balance.familyCallDays {
            var call = Double.random(in: 0..<1) < Balance.familyCallChance
            #if DEBUG
            if let forced = Self.forceFamilyCall { call = forced }
            #endif
            if call {
                loan.demandDay = today + Balance.familyCallDays
                return ["\(loan.lender) needs the money back. Pay \(money(loan.payoff)) by day \(loan.demandDay! + 1)."]
            }
        }
        if loan.dueDay - today == Balance.loanWarningDays {
            return ["Your family loan of \(money(loan.payoff)) from \(loan.lender) is due in \(Balance.loanWarningDays) days."]
        }
        return []
    }

    // MARK: - Paying

    /// Splits a payment into interest and principal, and books each part. Interest and fees go first.
    private func book(_ amount: Double, accrued: inout Double, balance: inout Double,
                      category: LedgerEntry.Category, label: String, principalCategory: LedgerEntry.Category = .loan) {
        let interest = cents(min(accrued, amount))
        let principal = cents(min(balance, amount - interest))
        if interest > 0 { addLedger(-interest, category, "\(label) · interest") }
        if principal > 0 { addLedger(-principal, principalCategory, "\(label) · principal") }
        accrued = max(0, accrued - interest)
        balance = max(0, balance - principal)
        data.debt.interestPaid += interest
    }

    /// The player pays part or all of a loan now. A payment clears the past-due amount first.
    func payLoan(_ id: UUID, amount: Double) {
        guard let i = data.debt.loans.firstIndex(where: { $0.id == id }) else { return }
        var loan = data.debt.loans[i]
        let amount = cents(min(amount, loan.payoff, balance(loanAccount(loan))))
        guard amount > 0 else { return }
        onAccount(of: loan) { book(amount, accrued: &loan.accrued, balance: &loan.balance, category: loan.category, label: loan.kind.rawValue) }
        loan.pastDue = max(0, loan.pastDue - amount)
        if loan.pastDue < 0.01 { loan.missed = 0 }
        log("Paid \(money(amount)) on the \(loan.kind.rawValue.lowercased()).", cash: -amount)
        closeOrKeep(loan, at: i)
        save()
    }

    func payCollection(_ id: UUID, amount: Double) {
        guard let i = data.debt.collections.firstIndex(where: { $0.id == id }) else { return }
        var debt = data.debt.collections[i]
        let amount = cents(min(amount, debt.owed, data.cash))
        guard amount > 0 else { return }
        book(amount, accrued: &debt.fees, balance: &debt.balance, category: debt.category ?? .interest,
             label: "Collections · \(debt.creditor)", principalCategory: debt.category ?? .loan)
        log("Paid \(money(amount)) to the collector for \(debt.creditor).", cash: -amount)
        if debt.owed < 0.01 {
            data.debt.collections.remove(at: i)
            log("The collection account for \(debt.creditor) is paid. It stays on your credit report.")
        } else {
            data.debt.collections[i] = debt
        }
        save()
    }

    /// Writes the loan back, or removes it when it is paid off.
    private func closeOrKeep(_ loan: Loan, at i: Int) {
        if loan.payoff < 0.01 {
            data.debt.loans.remove(at: i)
            if loan.reportsToBureau { changeScore(Balance.scorePaidOff) }
            log("The \(loan.kind.rawValue.lowercased()) from \(loan.lender) is paid off.")
        } else {
            data.debt.loans[i] = loan
        }
    }

    // MARK: - The pawn shop

    /// Items in hand that the pawn shop looks at: in storage, not a known fake, and worth enough.
    var pawnable: [(id: UUID, name: String, market: Double, slug: String)] {
        let cards = (data.raw + data.slabs).filter { $0.status == nil && !$0.setAside && !$0.isKnownFake && $0.market >= Balance.pawnMinMarket }
            .map { (id: $0.id, name: cardName($0), market: $0.market, slug: $0.setSlug) }
        let sealed = data.sealed.filter { $0.status == nil && !$0.setAside && !$0.isKnownFake && market(of: $0) >= Balance.pawnMinMarket }
            .map { (id: $0.id, name: $0.name, market: market(of: $0), slug: $0.setSlug) }
        return (cards + sealed).sorted { $0.market > $1.market }
    }

    private func cardName(_ card: OwnedCard) -> String {
        card.grade.map { "\(card.print.name) · \($0.label)" } ?? card.print.name
    }

    func pawnLoan(market: Double) -> Double { cents(market * Balance.pawnLoanShare) }

    /// Pawns an item. The pawnbroker checks it and turns down a fake. Returns a line for the screen.
    @discardableResult
    func pawn(_ id: UUID) -> String {
        var ticket: PawnTicket
        if let i = data.raw.firstIndex(where: { $0.id == id }) ?? data.slabs.firstIndex(where: { $0.id == id }) {
            let slab = data.slabs.contains { $0.id == id }
            let card = slab ? data.slabs[i] : data.raw[i]
            guard card.status == nil, !card.setAside else { return "" }
            if card.fake != nil {
                if slab { data.slabs[i].fakeKnown = true } else { data.raw[i].fakeKnown = true }
                log("The pawnbroker checked \(card.print.name) and says it is fake. It is worth nothing.")
                save()
                return "The pawnbroker says it is fake."
            }
            let loan = pawnLoan(market: card.market)
            ticket = PawnTicket(card: card, slab: slab, name: cardName(card), market: card.market, loan: loan,
                                fee: cents(loan * Balance.pawnFeeRate), dueDay: data.day + Balance.loanCycleDays)
            if slab { data.slabs.remove(at: i) } else { data.raw.remove(at: i) }
        } else if let i = data.sealed.firstIndex(where: { $0.id == id }) {
            let item = data.sealed[i]
            guard item.status == nil, !item.setAside else { return "" }
            if item.fake != nil {
                data.sealed[i].fakeKnown = true
                log("The pawnbroker checked the \(item.name) and says it is resealed. It is worth nothing.")
                save()
                return "The pawnbroker says it is resealed."
            }
            let value = market(of: item)
            let loan = pawnLoan(market: value)
            ticket = PawnTicket(sealed: item, name: item.name, market: value, loan: loan,
                                fee: cents(loan * Balance.pawnFeeRate), dueDay: data.day + Balance.loanCycleDays)
            data.sealed.remove(at: i)
        } else {
            return ""
        }
        addLedger(ticket.loan, .loan, "Pawn loan · \(ticket.name)")
        data.debt.pawns.append(ticket)
        log("Pawned \(ticket.name) for \(money(ticket.loan)). Pay \(money(ticket.loan + ticket.fee)) by day \(ticket.dueDay + 1) to get it back.",
            cash: ticket.loan)
        save()
        return "Pawned for \(money(ticket.loan))."
    }

    /// The player pays the loan and the fee, and the item comes back to Inventory.
    func redeemPawn(_ id: UUID) {
        guard let i = data.debt.pawns.firstIndex(where: { $0.id == id }) else { return }
        let ticket = data.debt.pawns[i]
        guard canAffordCash(ticket.loan + ticket.fee) else { return }
        addLedger(-ticket.loan, .loan, "Pawn redeemed · \(ticket.name)")
        addLedger(-ticket.fee, .interest, "Pawn fee · \(ticket.name)")
        data.debt.interestPaid += ticket.fee
        data.debt.pawns.remove(at: i)
        if let card = ticket.card {
            if ticket.slab { data.slabs.append(card) } else { data.raw.append(card) }
        }
        if let item = ticket.sealed { data.sealed.append(item) }
        log("Got \(ticket.name) back from the pawn shop.", cash: -(ticket.loan + ticket.fee))
        save()
    }

    /// The player pays the fee, and the pawn shop holds the item for 4 more weeks.
    func extendPawn(_ id: UUID) {
        guard let i = data.debt.pawns.firstIndex(where: { $0.id == id }) else { return }
        let ticket = data.debt.pawns[i]
        guard canAffordCash(ticket.fee) else { return }
        addLedger(-ticket.fee, .interest, "Pawn fee · \(ticket.name)")
        data.debt.interestPaid += ticket.fee
        data.debt.pawns[i].dueDay += Balance.loanCycleDays
        log("Paid the pawn fee for \(ticket.name). It is due on day \(ticket.dueDay + Balance.loanCycleDays + 1).", cash: -ticket.fee)
        save()
    }

    // MARK: - Overdraft and garnishment

    /// Pays a bill when the cash is short: with "Pay with card" on, the card pays it; with it off, the card pays the gap
    /// as a cash advance (Model/CreditCard.swift). Returns true when the bill can be paid now.
    func coverBill(_ amount: Double, for what: String) -> Bool {
        if canAfford(amount) { return true }
        // The card never covers a bill of the business account (Model/BusinessAccount.swift).
        guard activeAccount == .personal else { return false }
        // Bank savings covers the gap first, for a fee (overdraft protection, docs/54-bank-accounts.md).
        if overdraftFromSavings(amount, for: what) { return true }
        return cardAdvance(amount - data.cash, for: what) && canAfford(amount)
    }

    /// The collector takes a share of the paycheck. Returns a line for the report.
    func garnishWages(_ pay: Double) -> String? {
        guard pay > 0, let i = data.debt.collections.indices.first else { return nil }
        var debt = data.debt.collections[i]
        let take = cents(min(pay * Balance.garnishShare, debt.owed))
        guard take > 0 else { return nil }
        book(take, accrued: &debt.fees, balance: &debt.balance, category: debt.category ?? .interest,
             label: "Wage garnishment · \(debt.creditor)", principalCategory: debt.category ?? .loan)
        if debt.owed < 0.01 {
            data.debt.collections.remove(at: i)
            return "The collector took \(money(take)) from your paycheck. The debt to \(debt.creditor) is paid."
        }
        data.debt.collections[i] = debt
        return "The collector took \(money(take)) from your paycheck for \(debt.creditor). You still owe \(money(debt.owed))."
    }

    // MARK: - The day

    /// A debt in collections grows every 4 weeks. With no paycheck to garnish, the collector levies the bank account
    /// each week. Quitting the job does not stop the collector.
    func collectionsEndDay() -> [String] {
        var lines: [String] = []
        for i in data.debt.collections.indices {
            var debt = data.debt.collections[i]
            let age = data.day - debt.day
            if age > 0, age % Balance.rentCycleDays == 0 {
                debt.fees = cents(debt.fees + debt.balance * Balance.collectionsGrowth)
            }
            if job == nil, age > 0, age % 7 == 0, data.cash > 0, debt.owed >= 0.01 {
                let take = cents(min(data.cash * Balance.garnishShare, debt.owed))
                if take > 0 {
                    book(take, accrued: &debt.fees, balance: &debt.balance, category: debt.category ?? .interest,
                         label: "Bank levy · \(debt.creditor)", principalCategory: debt.category ?? .loan)
                    lines.append("The collector took \(money(take)) from your bank account for \(debt.creditor). You still owe \(money(debt.owed)).")
                }
            }
            data.debt.collections[i] = debt
        }
        data.debt.collections.removeAll { $0.owed < 0.01 }
        return lines
    }

    /// Moves a debt to collections, with the collection fee.
    func sendToCollections(creditor: String, balance: Double, accrued: Double, category: LedgerEntry.Category? = nil) -> String {
        let fees = cents(accrued + balance * Balance.collectionsFeeRate)
        data.debt.collections.append(CollectionAccount(creditor: creditor, day: data.day, balance: cents(balance), fees: fees, category: category))
        changeScore(Balance.scoreCollections)
        return "\(creditor) sent your debt of \(money(balance + fees)) to collections. The collector takes \(Int(Balance.garnishShare * 100))% of each paycheck until it is paid."
    }

    func lateFee(on payment: Double) -> Double { cents(max(Balance.lateFee, payment * Balance.lateFeeRate)) }

    func missScore(_ missed: Int) {
        changeScore(missed == 1 ? Balance.scoreFirstMiss : Balance.scoreLaterMiss)
    }

    /// One loan on its due day. Autopay takes the payment when the cash is enough.
    private func settle(_ loan: inout Loan) -> (line: String, collections: Bool) {
        if loan.kind == .payday {
            let due = loan.payoff
            if cashFor(due, "Payday loan") {
                book(due, accrued: &loan.accrued, balance: &loan.balance, category: .interest, label: "Payday loan")
                return ("Payday loan paid: \(money(due)).", false)
            }
            if loan.rollovers < Balance.paydayMaxRollovers, canAffordCash(loan.accrued) {
                let fee = loan.accrued
                book(fee, accrued: &loan.accrued, balance: &loan.balance, category: .interest, label: "Payday loan rollover")
                loan.rollovers += 1
                loan.accrued = loan.payment
                loan.nextDueDay += Balance.paydayTermDays
                return ("You could not pay the payday loan. The lender took the \(money(fee)) fee and rolled it over. \(money(loan.payoff)) is due in \(Balance.paydayTermDays) days.", false)
            }
            loan.accrued += Balance.paydayBounceFee
            return ("The payday loan payment bounced.", true)
        }
        let due = cents(min(loan.payment + loan.pastDue, loan.payoff))
        if cashFor(due, loan.kind.rawValue) {
            book(due, accrued: &loan.accrued, balance: &loan.balance, category: loan.category, label: loan.kind.rawValue)
            loan.pastDue = 0
            loan.missed = 0
            loan.paymentsLeft = max(0, loan.paymentsLeft - 1)
            loan.nextDueDay += Balance.loanCycleDays
            if loan.reportsToBureau { changeScore(Balance.scoreOnTime) }
            // The last payment clears what the rounding left.
            if loan.paymentsLeft == 0, loan.payoff > 0, canAffordCash(loan.payoff) {
                book(loan.payoff, accrued: &loan.accrued, balance: &loan.balance, category: loan.category, label: loan.kind.rawValue)
            }
            return ("\(loan.kind.rawValue) payment: \(money(due)).", false)
        }
        if loan.kind == .community { return communityMiss(&loan, due: due) }
        let fee = lateFee(on: loan.payment)
        loan.accrued += fee
        loan.pastDue = due
        loan.missed += 1
        loan.nextDueDay += Balance.loanCycleDays
        if loan.reportsToBureau { missScore(loan.missed) }
        if loan.missed >= Balance.missesToCollections { return ("You missed a third \(loan.kind.rawValue.lowercased()) payment.", true) }
        return ("You missed a \(loan.kind.rawValue.lowercased()) payment of \(money(due)). A late fee of \(money(fee)) is added\(loan.reportsToBureau ? ", and your credit score dropped" : "").", false)
    }

    /// Interest, due payments, pawn deadlines, and warnings, after the clock moves. Debt never ends the run.
    func debtEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        lines += communityEndDay()
        var debt = data.debt
        // Interest accrues for the day that just ended. The payday fee is fixed for the term.
        for i in debt.loans.indices where debt.loans[i].kind != .payday && !(debt.loans[i].kind == .family && debt.loans[i].missed > 0) {
            debt.loans[i].accrued += debt.loans[i].balance * debt.loans[i].apr / Balance.interestYearDays
        }
        // The loans pay one at a time, so each payment sees the cash that the one before it left.
        var kept: [Loan] = []
        var sent: [(String, Double, Double, Loan)] = []
        for var loan in debt.loans {
            if loan.kind == .family {
                lines += familyEndDay(&loan)
                if loan.payoff >= 0.01 { kept.append(loan) }
                continue
            }
            if loan.nextDueDay == today {
                let result = loan.onBusiness ? asBusiness { settle(&loan) } : settle(&loan)
                lines.append(result.line)
                if result.collections {
                    sent.append((loan.lender, loan.balance, loan.accrued, loan))
                    continue
                }
                if loan.payoff < 0.01 {
                    if loan.reportsToBureau { changeScore(Balance.scorePaidOff) }
                    lines.append("The \(loan.kind.rawValue.lowercased()) from \(loan.lender) is paid off.")
                    continue
                }
            } else if loan.nextDueDay - today == Balance.loanWarningDays {
                let due = loan.dueAmount
                lines.append("A \(loan.kind.rawValue.lowercased()) payment of \(money(due)) is due in \(Balance.loanWarningDays) days.")
            }
            kept.append(loan)
        }
        debt.loans = kept
        data.debt.loans = kept
        for (creditor, balance, accrued, loan) in sent {
            // A car loan in collections loses the car. The sale pays part of the balance (Model/Cars.swift).
            // A loan with collateral loses store stock at half of market (Model/BigLoans.swift).
            var taken: (balance: Double, accrued: Double, line: String?) = loan.kind == .auto ? repossess(loan: loan) : (balance, accrued, nil)
            if loan.collateral == true { taken = seizeCollateral(for: loan) }
            if let line = taken.line { lines.append(line) }
            // A repossession that paid the whole debt opens no collections account.
            if taken.balance + taken.accrued >= 0.01 {
                lines.append(sendToCollections(creditor: creditor, balance: taken.balance, accrued: taken.accrued))
            }
        }
        lines += advanceEndDay()
        lines += loanApplicationEndDay()
        lines += cardEndDay()
        // The pawn shop keeps an item on the day after its due day.
        let pawns = data.debt.pawns
        var keptPawns: [PawnTicket] = []
        for ticket in pawns {
            if today > ticket.dueDay {
                // The item pays the loan. That is a sale for the amount of the loan, and income tax counts it.
                addLedger(ticket.loan, .sale, "Pawn forfeit · \(ticket.name)")
                addLedger(-ticket.loan, .loan, "Pawn loan settled · \(ticket.name)")
                lines.append("The pawn shop kept \(ticket.name). The \(money(ticket.loan)) loan is closed.")
            } else {
                if ticket.dueDay - today == Balance.loanWarningDays - 1 {
                    lines.append("The pawn ticket for \(ticket.name) ends in \(Balance.loanWarningDays) days. Pay \(money(ticket.loan + ticket.fee)) or the \(money(ticket.fee)) fee.")
                }
                keptPawns.append(ticket)
            }
        }
        data.debt.pawns = keptPawns
        return lines
    }

    // MARK: - Warnings and the calendar

    var debtWarnings: [DebtWarning] {
        var out: [DebtWarning] = []
        let today = data.day
        for loan in data.debt.loans where !(loan.kind == .family && loan.missed > 0) {
            let days = loan.dueDay - today
            guard days <= Balance.loanWarningDays else { continue }
            let due = loan.dueAmount
            out.append(DebtWarning(text: "\(loan.kind.rawValue) payment of \(money(due)) is due in \(days) day\(days == 1 ? "" : "s").",
                                   affordable: canPayLoan(loan, due)))
        }
        if let c = data.debt.card, let due = c.dueDay, cardMinimumLeft > 0.005 {
            let days = due - today
            if days <= Balance.loanWarningDays {
                out.append(DebtWarning(text: "Card payment of \(money(cardMinimumLeft)) minimum is due in \(days) day\(days == 1 ? "" : "s").",
                                       affordable: balance(cardPayAccount) >= cardMinimumLeft - 0.001))
            }
        }
        for ticket in data.debt.pawns {
            let days = ticket.dueDay - today + 1
            if days <= Balance.loanWarningDays {
                out.append(DebtWarning(text: "The pawn shop keeps \(ticket.name) in \(days) day\(days == 1 ? "" : "s"). Pay \(money(ticket.loan + ticket.fee)) to get it back.",
                                       affordable: canAffordCash(ticket.loan + ticket.fee)))
            }
        }
        if let first = data.debt.collections.first {
            out.append(DebtWarning(text: "\(money(data.debt.collections.reduce(0) { $0 + $1.owed })) is in collections. The collector takes \(Int(Balance.garnishShare * 100))% of each paycheck. Debt from \(first.creditor).",
                                   affordable: false))
        }
        return out
    }

    func debtEntries(day: Int) -> [CalendarEntry] {
        var out: [CalendarEntry] = []
        func repeats(_ due: Int, every cycle: Int) -> Bool { day >= due && (day - due) % cycle == 0 }
        for loan in data.debt.loans {
            if loan.kind == .payday {
                if day == loan.nextDueDay {
                    out.append(CalendarEntry(kind: .rent, title: "Payday loan due", detail: money(loan.payoff)))
                }
            } else if loan.kind == .family {
                if day == loan.dueDay, loan.missed == 0 {
                    out.append(CalendarEntry(kind: .rent, title: "Family loan due", detail: "\(loan.lender) · \(money(loan.payoff))"))
                }
            } else if repeats(loan.nextDueDay, every: Balance.loanCycleDays),
                      (day - loan.nextDueDay) / Balance.loanCycleDays < max(loan.paymentsLeft, 1) {
                out.append(CalendarEntry(kind: .rent, title: "\(loan.kind.rawValue) payment", detail: money(loan.payment)))
            }
        }
        if let c = data.debt.card {
            if day == c.dueDay { out.append(CalendarEntry(kind: .rent, title: "Card payment due", detail: money(c.minimumDue))) }
            if repeats(c.nextStatementDay, every: Balance.cardStatementDays) {
                out.append(CalendarEntry(kind: .rent, title: "Card statement", detail: c.tier.rawValue))
            }
        }
        for ticket in data.debt.pawns where day == ticket.dueDay {
            out.append(CalendarEntry(kind: .rent, title: "Pawn ticket ends", detail: ticket.name))
        }
        return out
    }

    #if DEBUG
    // MARK: - Test tools

    func testSetCreditScore(_ score: Int) {
        data.debt.score = score
        save()
    }
    #endif
}

func percent(_ rate: Double) -> String {
    let value = (rate * 1000).rounded() / 10
    return value == value.rounded() ? "\(Int(value))%" : String(format: "%.1f%%", value)
}

/// A rate with two decimals when it needs them: 12.25%, not 12.3%. The SBA rates use it.
func preciseRate(_ rate: Double) -> String {
    var text = String(format: "%.2f", rate * 100)
    while text.hasSuffix("0") { text.removeLast() }
    if text.hasSuffix(".") { text.removeLast() }
    return text + "%"
}
