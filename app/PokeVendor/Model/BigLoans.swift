import Foundation

// The microloan and the SBA loan (docs/proposals/business-funding.md, 2B and 2C). Both come by an application: the player applies, the lender
// decides after some days, and the offer stays open for 14 days. The player picks the amount and the term when the player signs.
//
// - The microloan: a nonprofit lender ("Main Street Microloan Fund"). $5,000 to $50,000, 24, 48, or 72 payments, no fee. It can fund the lease.
// - The SBA loan: a bank loan with an SBA guarantee ("Summit Community Bank"). Above $25,000 and up to $350,000, at a fixed rate. Three limits
//   cap it: $350,000, half a year of store sales, and the coverage limit (the payments must stay at 80% of an average month's net).
// - Both have collateral and a personal guarantee. The collateral of the microloan is the stock. The collateral of an SBA loan above $50,000
//   is the store stock. A third missed payment sends the loan to default: the lender takes stock at 50% of market, highest first, up to the
//   balance (`seizeCollateral`), and the rest goes to collections. The player guaranteed the loan, so the collector garnishes the player's pay.
// - A partner with 20% or more must guarantee an SBA loan too. A silent partner says no 30% of the time. A no ends the application.

extension Loan.Kind {
    /// The kind in a sentence: "SBA loan" keeps its capitals.
    var phrase: String { self == .sba ? rawValue : rawValue.lowercased() }
}

/// What an SBA loan is for. The use shows on the offer and in the ledger label. It does not lock the money (no second wallet).
enum LoanUse: String, Codable, CaseIterable, Identifiable {
    case moveStore = "Move the store", stock = "Stock", debt = "Pay off debt"
    var id: String { rawValue }
}

extension Balance {
    static let microLender = "Main Street Microloan Fund"
    static let microMin = 5_000.0
    static let microMax = 50_000.0
    static let microStep = 500.0
    static let microMinScore = 600
    /// The rate by score, from the best tier down: 8% at 720+, 10.5% at 650+, 13% at 600+.
    static let microTiers: [(score: Int, apr: Double)] = [(720, 0.08), (650, 0.105), (600, 0.13)]
    static let microTerms = [24, 48, 72]
    static let microDecisionDays = 7

    static let sbaLender = "Summit Community Bank"
    /// The loan is above the cap of the business loan, and at most the cap of the 7(a) Small loan. The amount goes in steps of $1,000.
    static let sbaMin = 25_001.0
    static let sbaMax = 350_000.0
    static let sbaStep = 1_000.0
    static let sbaSalesShare = 0.5
    /// The business loan payments for 4 weeks must stay at this share of the average net of the last 3 month-end reviews.
    static let sbaCoverageShare = 0.8
    static let sbaCoverageReviews = 3
    /// 336 days of store history: 12 month-end reviews.
    static let sbaHistoryReviews = 12
    static let sbaHistoryDays = 336
    static let sbaMinYearSales = 100_000.0
    static let sbaMinScore = 650
    /// The SBA fixed maximum rate by the size of the loan, in December 2026.
    static let sbaRateTiers: [(upTo: Double, rate: Double)] = [(25_000, 0.1525), (50_000, 0.1425), (250_000, 0.1325), (.infinity, 0.1225)]
    /// The cut from the maximum rate by score: 2% at 720+, 1% at 680+.
    static let sbaRateCuts: [(score: Int, cut: Double)] = [(720, 0.02), (680, 0.01)]
    static let sbaTerms = [39, 65, 91]
    /// The guaranty fee: 2% of the 85% guaranteed part up to $150,000, and 3% of the 75% guaranteed part above it.
    static let sbaFeeSplit = 150_000.0
    static let sbaFeeSmall = 0.02 * 0.85
    static let sbaFeeLarge = 0.03 * 0.75
    /// No collateral is required up to $50,000. Above it, the lender takes a lien on the store stock.
    static let sbaCollateralAbove = 50_000.0
    static let sbaDecisionDays = 10
    static let sbaFundDays = 1
    /// An offer stays open this many days from the decision.
    static let loanOfferDays = 14
    /// A partner with this share or more guarantees an SBA loan too. A silent partner says no with this chance.
    static let sbaGuaranteeShare = 0.20
    static let sbaSilentNoChance = 0.30
    /// The lender takes stock at this share of market.
    static let collateralShare = 0.5
}

/// What the lender offers after the decision: the least, the most for each term, and the rate. The player picks the amount and the term.
struct BigLoanOffer: Codable, Hashable {
    let kind: Loan.Kind
    let lender: String
    let minAmount: Double
    let step: Double
    let terms: [Int]
    /// The most for each term, in the same order as `terms`.
    let maxes: [Double]
    /// A microloan: the rate. An SBA loan: nil, because the rate follows the size of the loan.
    var apr: Double?
    /// An SBA loan: the cut from the maximum rate for the score.
    var rateCut: Double?

    func most(for periods: Int) -> Double { terms.firstIndex(of: periods).map { maxes[$0] } ?? 0 }
}

/// An SBA loan that the player signed. The money comes on `fundDay`, less the guaranty fee.
struct SignedLoan: Codable, Hashable {
    let amount: Double
    let periods: Int
    let apr: Double
    let fundDay: Int
}

/// One application. The steps: waiting for the decision, an offer to sign, a no, and (for an SBA loan) a signed loan that is not paid out yet.
struct LoanApplication: Codable, Hashable {
    let kind: Loan.Kind
    var use: LoanUse?
    let day: Int
    /// The End Day that moves the clock to this day brings the decision.
    var decisionDay: Int
    var offer: BigLoanOffer?
    /// The offer runs out when the clock reaches this day.
    var expiresDay: Int?
    /// The reason for a no. It stays until the player reads it.
    var declined: String?
    var guarantors: [String]?
    var signed: SignedLoan?

    var waiting: Bool { offer == nil && declined == nil && signed == nil }
}

/// A line of the SBA checklist on the Loans screen.
struct LoanRequirement: Identifiable {
    let id: String
    let label: String
    let detail: String
    let met: Bool
}

@MainActor
extension GameStore {
    private func bigCents(_ value: Double) -> Double { (value * 100).rounded() / 100 }

    #if DEBUG
    /// Test tool: sets what a silent partner says to a guarantee. Nil: a roll.
    static var forceGuarantee: Bool?
    #endif

    var application: LoanApplication? { data.debt.application }

    /// The business loans that the business pays now: a business loan, a microloan, an SBA loan, and any loan of the business account.
    private var businessDebtLoans: [Loan] {
        data.debt.loans.filter { $0.onBusiness || $0.kind == .business || $0.kind == .microloan || $0.kind == .sba }
    }

    // MARK: - The limits

    /// The microloan limit: the smaller of $50,000 and half a year of card sales at the pace of the last 91 days, less the business loans and
    /// microloans now. Down to a multiple of $500. Under $5,000 it is 0: the fund lends no less.
    var microloanLimit: Double {
        let yearSales = businessSales * Balance.interestYearDays / Double(Balance.businessHistoryDays)
        let owed = data.debt.loans.filter { $0.kind == .business || $0.kind == .microloan }.reduce(0) { $0 + $1.balance }
        let cap = min(Balance.microMax, yearSales * Balance.businessSalesShare - owed)
        let limit = (cap / Balance.microStep).rounded(.down) * Balance.microStep
        return limit >= Balance.microMin ? limit : 0
    }

    var microloanApr: Double? { Balance.microTiers.first { creditScore >= $0.score }?.apr }

    /// The sales of the store in the last 12 month-end reviews.
    var storeYearSales: Double { business.months.suffix(Balance.sbaHistoryReviews).reduce(0) { $0 + $1.revenue } }

    /// The average net of the last 3 month-end reviews.
    var storeAverageNet: Double {
        let months = business.months.suffix(Balance.sbaCoverageReviews)
        return months.isEmpty ? 0 : months.reduce(0) { $0 + $1.net } / Double(months.count)
    }

    /// What the business loans cost for 4 weeks now.
    var businessLoanPayments: Double { businessDebtLoans.reduce(0) { $0 + $1.payment } }

    /// The SBA fixed rate for a loan of `amount`: the maximum for the size, less the cut for the score.
    func sbaRate(amount: Double, cut: Double) -> Double {
        let tier = Balance.sbaRateTiers.first { amount <= $0.upTo } ?? Balance.sbaRateTiers[Balance.sbaRateTiers.count - 1]
        return max(0, tier.rate - cut)
    }

    var sbaRateCut: Double { Balance.sbaRateCuts.first { creditScore >= $0.score }?.cut ?? 0 }

    /// The guaranty fee: 2% of the 85% guaranteed part up to $150,000, and 3% of the 75% guaranteed part from $150,001.
    func guarantyFee(_ amount: Double) -> Double {
        bigCents(amount * (amount <= Balance.sbaFeeSplit ? Balance.sbaFeeSmall : Balance.sbaFeeLarge))
    }

    /// The most that the 4-week payments allow for `periods`: the room under 80% of the average net, less the loans now. The rate follows
    /// the size, so each size tier gives its own number, and the largest that holds is the answer.
    func sbaCoverageAmount(periods: Int, cut: Double, base: Double) -> Double {
        let room = max(0, Balance.sbaCoverageShare * storeAverageNet - businessLoanPayments)
        var best = 0.0
        var lower = 0.0
        for tier in Balance.sbaRateTiers {
            let a = min(tier.upTo, base, amortizedAmount(payment: room, apr: max(0, tier.rate - cut), periods: periods))
            if a > lower { best = max(best, a) }
            lower = tier.upTo
        }
        return best
    }

    /// The three limits of an SBA loan for a term, before the rounding: the cap, half a year of store sales, and the coverage limit.
    func sbaLimitParts(periods: Int) -> (cap: Double, sales: Double, coverage: Double) {
        let sales = storeYearSales * Balance.sbaSalesShare
        let base = min(Balance.sbaMax, sales)
        return (Balance.sbaMax, sales, sbaCoverageAmount(periods: periods, cut: sbaRateCut, base: base))
    }

    /// The SBA limit for a term: the smallest of the three, down to a multiple of $1,000. It is 0 when it is under the least.
    func sbaLimit(periods: Int) -> Double {
        let parts = sbaLimitParts(periods: periods)
        let limit = (min(parts.cap, parts.sales, parts.coverage) / Balance.sbaStep).rounded(.down) * Balance.sbaStep
        return limit >= Balance.sbaMin ? limit : 0
    }

    /// The most that the lender gives for any term. It is the 91-payment term, which has the smallest payment.
    var sbaBestLimit: Double { Balance.sbaTerms.map { sbaLimit(periods: $0) }.max() ?? 0 }

    // MARK: - What the lender wants

    private var storeOpenForLoan: Bool { data.cardStore.map { data.day >= $0.openDay } ?? false }

    /// Each requirement of the SBA loan with a check mark or the gap.
    var sbaRequirements: [LoanRequirement] {
        let reviews = business.months.count
        let relief = data.cardStore?.lease?.relief != nil
        return [
            LoanRequirement(id: "store", label: "An open store", detail: storeOpenForLoan ? "Yes." : "Open the store first. The bank lends to a store, not to a plan.", met: storeOpenForLoan),
            LoanRequirement(id: "history", label: "\(Balance.sbaHistoryDays) days of store history",
                            detail: "\(min(reviews, Balance.sbaHistoryReviews)) of \(Balance.sbaHistoryReviews) month-end reviews. Banks want 2 years. The game asks for \(Balance.sbaHistoryDays) days.",
                            met: reviews >= Balance.sbaHistoryReviews),
            LoanRequirement(id: "sales", label: "\(money(Balance.sbaMinYearSales)) of store sales a year",
                            detail: "\(money(storeYearSales)) in the last \(Balance.sbaHistoryReviews) month-end reviews.", met: storeYearSales >= Balance.sbaMinYearSales),
            LoanRequirement(id: "score", label: "A score of \(Balance.sbaMinScore) or more", detail: "Yours is \(creditScore).", met: creditScore >= Balance.sbaMinScore),
            LoanRequirement(id: "collections", label: "No debt in collections", detail: inCollections ? "A debt is in collections. Pay it first." : "Yes.", met: !inCollections),
            LoanRequirement(id: "rent", label: "No late rent", detail: relief ? "The landlord holds rent for you now (relief). That counts as late rent."
                            : "The store pays its rent on the day.", met: !relief),
            LoanRequirement(id: "coverage", label: "A limit of \(money(Balance.sbaMin)) or more",
                            detail: sbaBestLimit > 0 ? "The limit is \(money(sbaBestLimit)). Your payments stay at \(Int(Balance.sbaCoverageShare * 100))% of an average month's net."
                                : "The payments of all business loans must stay at \(Int(Balance.sbaCoverageShare * 100))% of the average net of the last \(Balance.sbaCoverageReviews) month-end reviews. The average is \(money(storeAverageNet)).",
                            met: sbaBestLimit > 0),
        ]
    }

    /// Why the microloan fund says no, or nil. This does not look at an open application.
    private func microloanRequirementBlock() -> String? {
        if inCollections { return "A debt is in collections. Pay it first." }
        if !hasSellerPermit { return "The fund wants a seller's permit. Get one in the tax box." }
        if creditScore < Balance.microMinScore { return "The fund wants a score of \(Balance.microMinScore) or more." }
        if data.cardStore == nil, let gap = storeRequirements.first(where: { !$0.met }) {
            return "Before a store, the fund wants what a landlord wants: \(gap.label.lowercased())."
        }
        if microloanLimit == 0 {
            return "The fund lends \(money(Balance.microMin)) at least. Half a year of your card sales at the pace of the last \(Balance.businessHistoryDays) days is under that."
        }
        return nil
    }

    private func sbaRequirementBlock() -> String? {
        sbaRequirements.first { !$0.met }.map { "\($0.label): \($0.detail)" }
    }

    /// The application in progress, as a reason that blocks a new one. A no that the player has not read does not block.
    private var applicationBlock: String? {
        guard let a = data.debt.application, a.declined == nil else { return nil }
        if a.signed != nil { return "Your SBA loan is signed. The money comes tomorrow." }
        return a.offer == nil ? "Your \(a.kind.phrase) application waits for a decision." : "Your \(a.kind.phrase) offer waits for your answer."
    }

    func microloanBlock() -> String? { applicationBlock ?? microloanRequirementBlock() }
    func sbaBlock() -> String? { applicationBlock ?? sbaRequirementBlock() }

    // MARK: - Applying

    /// The partners who must guarantee an SBA loan: each partner with 20% or more.
    var sbaGuarantors: [Investor] { partners.filter { $0.share >= Balance.sbaGuaranteeShare - 0.0001 } }

    private func partnerSaysYes(_ p: Investor) -> Bool {
        guard p.kind == .silent else { return true }
        var no = Double.random(in: 0..<1) < Balance.sbaSilentNoChance
        #if DEBUG
        if let forced = Self.forceGuarantee { no = !forced }
        #endif
        return !no
    }

    /// The player applies. The application costs 5 score points. A partner with 20% or more must guarantee an SBA loan: a silent partner says no
    /// with a 30% chance, and a no ends the application at once. The decision comes in 7 days (microloan) or 10 days (SBA loan).
    /// Returns the text for the screen.
    @discardableResult
    func applyForLoan(_ kind: Loan.Kind, use: LoanUse? = nil) -> String? {
        guard kind == .microloan || kind == .sba else { return nil }
        if let block = kind == .microloan ? microloanBlock() : sbaBlock() { return block }
        changeScore(Balance.scoreInquiry)
        let days = kind == .microloan ? Balance.microDecisionDays : Balance.sbaDecisionDays
        var a = LoanApplication(kind: kind, use: kind == .sba ? (use ?? .stock) : nil, day: data.day, decisionDay: data.day + days)
        let lender = kind == .microloan ? Balance.microLender : Balance.sbaLender
        if kind == .sba {
            let guarantors = sbaGuarantors
            for p in guarantors where !partnerSaysYes(p) {
                a.decisionDay = data.day
                a.declined = "\(p.label) will not guarantee the loan. A partner with \(Int(Balance.sbaGuaranteeShare * 100))% or more must. The application ended."
                data.debt.application = a
                log(a.declined ?? "")
                save()
                return a.declined
            }
            a.guarantors = guarantors.map(\.label)
        }
        data.debt.application = a
        let who = (a.guarantors ?? []).isEmpty ? "" : " \((a.guarantors ?? []).joined(separator: " and ")) guarantee\((a.guarantors ?? []).count == 1 ? "s" : "") it with you."
        let text = "You applied to \(lender) for \(kind == .sba ? "an" : "a") \(kind.phrase)\(a.use.map { " (\($0.rawValue.lowercased()))" } ?? ""). The application lowers your score by \(-Balance.scoreInquiry). The decision comes on day \(a.decisionDay + 1).\(who)"
        log(text)
        save()
        return text
    }

    /// The player reads a no. The application goes away.
    func dismissApplication() {
        guard data.debt.application?.declined != nil else { return }
        data.debt.application = nil
        save()
    }

    /// The player turns an offer down. Nothing is owed.
    func declineBigOffer() {
        guard let a = data.debt.application, a.offer != nil, a.signed == nil else { return }
        data.debt.application = nil
        log("You turned down the \(a.kind.phrase) offer.")
        save()
    }

    // MARK: - The decision, the offer, and the money

    private func makeOffer(_ a: LoanApplication) -> BigLoanOffer? {
        if a.kind == .microloan {
            guard let apr = microloanApr, microloanLimit > 0 else { return nil }
            let limit = microloanLimit
            return BigLoanOffer(kind: .microloan, lender: Balance.microLender, minAmount: Balance.microMin, step: Balance.microStep,
                                terms: Balance.microTerms, maxes: Balance.microTerms.map { _ in limit }, apr: apr)
        }
        let maxes = Balance.sbaTerms.map { sbaLimit(periods: $0) }
        guard maxes.contains(where: { $0 > 0 }) else { return nil }
        return BigLoanOffer(kind: .sba, lender: Balance.sbaLender, minAmount: Balance.sbaMin, step: Balance.sbaStep,
                            terms: Balance.sbaTerms, maxes: maxes, rateCut: sbaRateCut)
    }

    /// One day of the application: the decision, an offer that ran out, and the money of a signed SBA loan.
    func loanApplicationEndDay() -> [String] {
        guard var a = data.debt.application else { return [] }
        let today = data.day
        if let s = a.signed {
            guard today >= s.fundDay else { return [] }
            data.debt.application = nil
            return [fundBigLoan(a, s)]
        }
        if let expires = a.expiresDay, a.offer != nil {
            guard today >= expires else { return [] }
            data.debt.application = nil
            return ["The \(a.kind.phrase) offer ran out with no answer. There is no loan, and nothing is owed."]
        }
        guard a.waiting, today >= a.decisionDay else { return [] }
        let block = a.kind == .microloan ? microloanRequirementBlock() : sbaRequirementBlock()
        if let block {
            a.declined = "The lender said no. \(block)"
            data.debt.application = a
            return ["Your \(a.kind.phrase) application was turned down. \(block)"]
        }
        guard let offer = makeOffer(a) else {
            a.declined = "The lender said no. The limit is under the least."
            data.debt.application = a
            return ["Your \(a.kind.phrase) application was turned down. The limit is under the least."]
        }
        a.offer = offer
        a.expiresDay = today + Balance.loanOfferDays
        data.debt.application = a
        let most = offer.maxes.max() ?? 0
        return ["\(offer.lender) made an offer: a \(a.kind.phrase) of \(money(offer.minAmount)) to \(money(most)). Pick the amount and the term on the Loans screen by day \(today + Balance.loanOfferDays)."]
    }

    /// The rate for an amount. A microloan has one rate. An SBA loan follows the size.
    func bigLoanRate(_ offer: BigLoanOffer, amount: Double) -> Double {
        offer.kind == .microloan ? (offer.apr ?? 0) : sbaRate(amount: amount, cut: offer.rateCut ?? 0)
    }

    /// The player signs for `amount` over `periods` payments. A microloan pays out at once. An SBA loan pays out the next day, less the guaranty fee.
    /// Returns the text for the screen, or nil when the choice is refused.
    @discardableResult
    func signBigLoan(amount: Double, periods: Int) -> String? {
        guard let a = data.debt.application, let offer = a.offer, a.signed == nil, let expires = a.expiresDay, data.day < expires,
              offer.terms.contains(periods), amount >= offer.minAmount, amount <= offer.most(for: periods) + 0.001,
              (amount / offer.step).rounded() * offer.step == amount || amount == offer.minAmount, !inCollections else { return nil }
        if offer.kind == .sba, data.cardStore == nil { return nil }
        let apr = bigLoanRate(offer, amount: amount)
        if offer.kind == .microloan {
            data.debt.application = nil
            let text = makeBigLoan(a, amount: amount, periods: periods, apr: apr)
            save()
            return text
        }
        var signed = a
        signed.signed = SignedLoan(amount: amount, periods: periods, apr: apr, fundDay: data.day + Balance.sbaFundDays)
        data.debt.application = signed
        let fee = guarantyFee(amount)
        let text = "You signed for \(money(amount)) at \(preciseRate(apr)) over \(periods) payments. The money comes tomorrow, less the \(money(fee)) guaranty fee."
        log(text)
        save()
        return text
    }

    private func fundBigLoan(_ a: LoanApplication, _ s: SignedLoan) -> String {
        makeBigLoan(a, amount: s.amount, periods: s.periods, apr: s.apr)
    }

    /// Makes the loan and books the money: into the business account with a store, and into the player's own account with none.
    private func makeBigLoan(_ a: LoanApplication, amount: Double, periods: Int, apr: Double) -> String {
        let micro = a.kind == .microloan
        let account: MoneyAccount? = hasBusinessAccount ? .business : nil
        let lender = micro ? Balance.microLender : Balance.sbaLender
        let payment = bigCents(amortizedPayment(amount: amount, apr: apr, periods: periods))
        var loan = Loan(kind: a.kind, lender: lender, amount: amount, apr: apr, payment: payment, startDay: data.day, balance: amount,
                        nextDueDay: data.day + Balance.loanCycleDays, paymentsLeft: periods, account: account)
        loan.collateral = micro || amount > Balance.sbaCollateralAbove
        loan.use = a.use?.rawValue
        loan.guarantors = a.guarantors
        let fee = micro ? 0 : guarantyFee(amount)
        if fee > 0 { loan.guarantyFee = fee }
        let label = "\(a.kind.rawValue) · \(lender)" + (a.use.map { " · \($0.rawValue)" } ?? "")
        addLedger(amount, .loan, label, account: account)
        if fee > 0 {
            addLedger(-fee, loan.category, "Guaranty fee · \(lender)", account: account)
            data.debt.interestPaid += fee
        }
        data.debt.loans.append(loan)
        let collateral = loan.collateral == true ? " The lender holds a lien on \(data.cardStore != nil ? "the store stock" : "your stock")." : ""
        let text = "\(a.kind.rawValue) of \(money(amount)) at \(preciseRate(apr)): \(periods) payments of \(money(payment)) every 4 weeks. The money\(fee > 0 ? ", less the \(money(fee)) guaranty fee," : "") is in \(account == .business ? "the business account, and the business account pays the loan" : "your own account").\(collateral) You guaranteed it with your own money."
        log(text, cash: amount - fee)
        return text
    }

    // MARK: - Collateral

    /// The stock that a lender can take: the store stock with a store, or the player's own stock at home with none. A fake, a missing item, an item
    /// kept for a contact, an item in the collection, and an item at a show are not in it.
    private func collateralPool() -> [(id: UUID, name: String, market: Double)] {
        let inStore = data.cardStore != nil
        func ok(_ status: ItemStatus?, _ fromStore: Bool?) -> Bool { inStore ? Self.isInStore(status) && fromStore != true : status == nil }
        var out: [(id: UUID, name: String, market: Double)] = []
        for c in data.raw + data.slabs where ok(c.status, c.fromStore) && !c.isMissing && !c.isKept && !c.inCollection && c.fake == nil {
            out.append((c.id, c.print.name, c.market))
        }
        for s in data.sealed where ok(s.status, s.fromStore) && !s.isMissing && !s.isKept && !s.inCollection && s.fake == nil {
            out.append((s.id, s.name, market(of: s)))
        }
        return out.filter { $0.market > 0 }.sorted { $0.market > $1.market }
    }

    /// A loan with collateral went to default. The lender takes items at 50% of market, the highest first, while the next item fits in the balance
    /// that is left. The value pays the balance first and then the interest. Returns what is left for collections and a line for the report.
    func seizeCollateral(for loan: Loan) -> (balance: Double, accrued: Double, line: String?) {
        var remaining = loan.balance + loan.accrued
        var taken: [(id: UUID, name: String)] = []
        var credit = 0.0
        for item in collateralPool() {
            let value = bigCents(item.market * Balance.collateralShare)
            guard value <= remaining + 0.005 else { continue }
            taken.append((item.id, item.name))
            credit += value
            remaining -= value
        }
        guard !taken.isEmpty else { return (loan.balance, loan.accrued, nil) }
        let ids = Set(taken.map(\.id))
        cancelHolds(ids)
        data.raw.removeAll { ids.contains($0.id) }
        data.slabs.removeAll { ids.contains($0.id) }
        data.sealed.removeAll { ids.contains($0.id) }
        // The seized stock is a sale at the seizure value, and the sale pays the loan. The cash does not move, as with a pawn
        // forfeit. The account that owns the stock books it: the business account for store stock, else the player's account.
        let owner: MoneyAccount = data.cardStore != nil && hasBusinessAccount ? .business : .personal
        addLedger(credit, .sale, "Loan collateral seized · \(loan.lender)", account: owner)
        addLedger(-credit, .loan, "Loan settled by collateral · \(loan.lender)", account: owner)
        let balance = max(0, loan.balance - credit)
        let accrued = max(0, loan.accrued - max(0, credit - loan.balance))
        let names = taken.count <= 3 ? taken.map(\.name).joined(separator: ", ") : taken.prefix(3).map(\.name).joined(separator: ", ") + " and \(taken.count - 3) more"
        let line = "\(loan.lender) took \(taken.count) item\(taken.count == 1 ? "" : "s") of \(data.cardStore != nil ? "store stock" : "your stock") (\(names)) at \(Int(Balance.collateralShare * 100))% of market: \(money(credit)) off the loan."
        return (balance, accrued, line)
    }
}
