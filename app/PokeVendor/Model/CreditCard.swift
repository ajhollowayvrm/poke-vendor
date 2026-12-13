import Foundation

// The credit card (docs/51-credit-card.md). Every run starts with a starter card. The card is a money account
// (`MoneyAccount.card`): a buy that pays from the card adds to the card balance, and the ledger entry keeps its
// category, so income tax counts a card buy as a cost on the day of the buy. A payment moves money from cash to the card
// (category Transfers). A statement comes every 28 days, and the payment is due 21 days later. A statement paid in full
// keeps the grace period: new charges accrue no interest. When the cash is short for a bill, the card pays the gap as a
// cash advance. Good payments unlock better cards, up to the business purchase card.

extension Balance {
    static let cardStatementDays = 28
    static let cardDueDays = 21
    /// The minimum payment: this share of the statement balance plus the interest and fees, not less than the floor.
    static let cardMinShare = 0.01
    static let cardMinPayment = 25.0
    static let cardStarterLimit = 1_000.0
    /// A cash advance costs this share of the advance, not less than the floor.
    static let cardAdvanceFeeRate = 0.05
    static let cardAdvanceMinFee = 10.0
    /// An upgrade needs this many on-time payments in a row.
    static let cardUpgradeStreak = 3
    static let cardAnnualFeeDays = 364
    /// The limit of the cash back card at a score of 740 or more, and below it.
    static let cashBackLimits = (high: 5_000.0, low: 2_500.0)
    /// The business card's limit: two times the card sales of the last 91 days (half of a year of sales), in this range.
    static let businessCardLimits = 5_000.0...25_000.0
}

/// The kinds of card, from the first card up.
enum CardTier: String, Codable, CaseIterable {
    case starter = "Starter card", cashBack = "Cash back card", business = "Business purchase card"

    var rank: Int { Self.allCases.firstIndex(of: self) ?? 0 }
    var issuer: String { self == .business ? "Merchant Trust" : "First Step Bank" }

    var apr: Double {
        switch self {
        case .starter: 0.2799
        case .cashBack: 0.2399
        case .business: 0.2099
        }
    }

    var annualFee: Double { self == .business ? 95 : 0 }
    var minScore: Int {
        switch self {
        case .starter: 0
        case .cashBack: 670
        case .business: 700
        }
    }

    /// The cash back on a buy of this category.
    func reward(_ category: LedgerEntry.Category) -> Double {
        switch self {
        case .starter: return 0
        case .cashBack: return 0.015
        case .business: return [.sealed, .wholesale, .supplies].contains(category) ? 0.03 : 0.02
        }
    }

    var rewardText: String {
        switch self {
        case .starter: "No cash back"
        case .cashBack: "1.5% cash back on every buy"
        case .business: "3% back on sealed product, wholesale, and supplies. 2% on everything else"
        }
    }

    /// Interest and fees of the business card are a business cost.
    var feeCategory: LedgerEntry.Category { self == .business ? .businessInterest : .interest }
}

enum CardAutopay: String, Codable, CaseIterable {
    case statement = "Statement", minimum = "Minimum", off = "Off"
}

struct CreditCard: Codable, Hashable {
    var tier: CardTier
    var limit: Double
    let openedDay: Int
    /// What the player owes now: charges, posted interest, and fees, less payments and credits. Below 0 is a credit.
    var balance = 0.0
    /// Interest since the last statement. The statement adds it to the balance.
    var accrued = 0.0
    /// True while the last statement was paid in full by its due day. Then new charges accrue no interest.
    var grace = true
    var nextStatementDay: Int
    var statementBalance = 0.0
    var minimumDue = 0.0
    /// Nil when no payment is due.
    var dueDay: Int?
    var paidSinceStatement = 0.0
    var autopay = CardAutopay.minimum
    var missed = 0
    var onTimeStreak = 0
    /// Cash back since the last statement. The statement credits it to the balance.
    var rewardsPending = 0.0
    var rewardsEarned = 0.0
    var nextFeeDay: Int?
    /// When the cash is short for a bill, the card pays the gap as a cash advance.
    var coversBills = true
    /// The part of the balance that came from personal buys on the business card: an owner's draw (docs/71-financial-audit.md,
    /// A11). Nil on any other card, and when there is none.
    var drawBalance: Double?

    var available: Double { max(0, limit - balance - accrued) }
    /// The share of the balance that is an owner's draw. The statement splits its interest by it.
    var drawShare: Double {
        guard let draw = drawBalance, draw > 0, balance > 0 else { return 0 }
        return min(1, draw / balance)
    }
    var owed: Double { max(0, balance) }
}

/// A better card that the bank offers, or why it does not.
struct CardUpgradeOffer: Hashable {
    let tier: CardTier
    let limit: Double
    let block: String?
}

@MainActor
extension GameStore {
    private func cardCents(_ value: Double) -> Double { (value * 100).rounded() / 100 }

    var card: CreditCard? { data.debt.card }
    var hasCard: Bool { data.debt.card != nil }

    /// A new run, and a save from before the card, get the starter card one time.
    func issueStarterCardIfNeeded() {
        guard data.debt.card == nil, data.debt.cardIssued != true else { return }
        let today = data.day
        data.debt.card = CreditCard(tier: .starter, limit: Balance.cardStarterLimit, openedDay: today,
                                    nextStatementDay: today + Balance.cardStatementDays)
        data.debt.cardIssued = true
        log("You have a starter card from \(CardTier.starter.issuer): \(money(Balance.cardStarterLimit)) limit at \(percent(CardTier.starter.apr)) APR.")
    }

    /// Categories that earn no cash back: money that is not a buy.
    private static let noRewardCategories: Set<LedgerEntry.Category> = [.interest, .businessInterest, .loan, .transfer, .refund, .tax]

    /// The buys of the player's own life. On the business card, such a buy is an owner's draw (A11).
    private static let personalCategories: Set<LedgerEntry.Category> = [.living, .car, .transit, .medical, .rent]

    /// A ledger entry on the card account. A negative amount is a charge, and a positive amount is a payment or a credit.
    /// Returns true when the charge is an owner's draw: a personal buy on the business card.
    @discardableResult
    func postToCard(_ amount: Double, _ category: LedgerEntry.Category) -> Bool {
        guard var c = data.debt.card else { return false }
        let before = c.balance
        c.balance = cardCents(c.balance - amount)
        if amount < 0, !Self.noRewardCategories.contains(category) {
            c.rewardsPending += -amount * c.tier.reward(category)
        }
        var draw = false
        if c.tier == .business {
            if amount < 0, Self.personalCategories.contains(category) {
                c.drawBalance = (c.drawBalance ?? 0) - amount
                draw = true
            } else if amount > 0, let owner = c.drawBalance, before > 0 {
                // A payment or a credit lowers the draw by the draw's share of the balance.
                let left = owner - amount * min(1, owner / before)
                c.drawBalance = left >= 0.005 ? left : nil
            }
        }
        data.debt.card = c
        return draw
    }

    /// The account that pays the card: the business account for the business card, when the player has one.
    var cardPayAccount: MoneyAccount { card?.tier == .business && hasBusinessAccount ? .business : .personal }

    /// What is still due on the current statement: the minimum and the statement balance, less the payments since.
    /// A payment already lowers `owed`, so `owed` only caps the result. It must not count the payment a second time.
    var cardMinimumLeft: Double {
        guard let c = card, c.dueDay != nil else { return 0 }
        return max(0, min(c.minimumDue - c.paidSinceStatement, c.owed))
    }

    var cardStatementLeft: Double {
        guard let c = card, c.dueDay != nil else { return 0 }
        return max(0, min(c.statementBalance - c.paidSinceStatement, c.owed))
    }

    /// Pays the card from the pay account. Returns the amount paid.
    @discardableResult
    func payCard(_ amount: Double, quiet: Bool = false) -> Double {
        guard let c = data.debt.card else { return 0 }
        let from = cardPayAccount
        let amount = cardCents(min(amount, c.owed, balance(from)))
        guard amount > 0 else { return 0 }
        addLedger(-amount, .transfer, "Card payment · \(c.tier.rawValue)", account: from)
        addLedger(amount, .transfer, "Payment, thank you", account: .card)
        data.debt.card?.paidSinceStatement += amount
        if !quiet { log("Paid \(money(amount)) on the \(c.tier.rawValue.lowercased()).", cash: -amount) }
        save()
        return amount
    }

    func setCardAutopay(_ autopay: CardAutopay) {
        data.debt.card?.autopay = autopay
        save()
    }

    func setCardCoversBills(_ on: Bool) {
        data.debt.card?.coversBills = on
        save()
    }

    /// Pays the gap of a bill with a cash advance. The fee goes on the card, and the card loses its grace period.
    /// Returns true when the cash is now enough.
    func cardAdvance(_ gap: Double, for what: String) -> Bool {
        guard let c = data.debt.card, c.coversBills, gap > 0 else { return false }
        let gap = cardCents(gap + 0.005)
        let fee = cardCents(max(Balance.cardAdvanceMinFee, gap * Balance.cardAdvanceFeeRate))
        guard gap + fee <= c.available else { return false }
        addLedger(-gap, .loan, "Cash advance · \(what)", account: .card)
        addLedger(-fee, c.tier.feeCategory, "Cash advance fee", account: .card)
        addLedger(gap, .loan, "Card cash advance · \(what)", account: .personal)
        data.debt.card?.grace = false
        log("Your card paid \(money(gap)) of the \(what.lowercased()) as a cash advance. The fee is \(money(fee)).", cash: gap)
        return true
    }

    /// Cash for a payment that the card cannot take (a loan, a tax): the cash, or a cash advance for the gap.
    func cashFor(_ amount: Double, _ what: String) -> Bool {
        if canAffordCash(amount) { return true }
        guard activeAccount == .personal else { return false }
        return cardAdvance(amount - data.cash, for: what) && canAffordCash(amount)
    }

    /// An old save's line of credit moves onto the card: its balance and its limit. The line is gone from the game.
    func retireLine() {
        guard let line = data.debt.line else { return }
        if data.debt.card == nil {
            let today = data.day
            data.debt.card = CreditCard(tier: .starter, limit: 0, openedDay: today, nextStatementDay: today + Balance.cardStatementDays)
            data.debt.cardIssued = true
        }
        let owed = cardCents(line.payoff)
        data.debt.card?.limit += line.limit
        if owed >= 0.01 { addLedger(-owed, .loan, "Line of credit moved to the card", account: .card) }
        data.debt.line = nil
        log("The line of credit is now part of your card: \(money(line.limit)) more limit\(owed >= 0.01 ? " and \(money(owed)) of balance" : "").")
    }

    // MARK: - Upgrades

    /// The better cards, with the limit each would have and why the bank says no.
    var cardUpgradeOffers: [CardUpgradeOffer] {
        guard let c = card else { return [] }
        return CardTier.allCases.filter { $0.rank > c.tier.rank }.map { tier in
            CardUpgradeOffer(tier: tier, limit: max(c.limit, cardLimit(tier)), block: cardUpgradeBlock(tier))
        }
    }

    private func cardLimit(_ tier: CardTier) -> Double {
        switch tier {
        case .starter: return Balance.cardStarterLimit
        case .cashBack: return creditScore >= 740 ? Balance.cashBackLimits.high : Balance.cashBackLimits.low
        case .business:
            let range = Balance.businessCardLimits
            return min(range.upperBound, max(range.lowerBound, (businessSales * 2 / 500).rounded(.down) * 500))
        }
    }

    func cardUpgradeBlock(_ tier: CardTier) -> String? {
        guard let c = card else { return "You have no card." }
        if c.missed > 0 { return "Pay the missed minimum first." }
        if tier == .business {
            if !hasSellerPermit { return "The bank wants a seller's permit. Get one in the tax box." }
            if businessSales < Balance.businessMinSales {
                return "The bank wants \(money(Balance.businessMinSales)) of card sales in the last \(Balance.businessHistoryDays) days. You have \(money(businessSales))."
            }
        }
        if creditScore < tier.minScore { return "The bank wants a score of \(tier.minScore) or more. You have \(creditScore)." }
        if c.onTimeStreak < Balance.cardUpgradeStreak {
            let left = Balance.cardUpgradeStreak - c.onTimeStreak
            return "Make \(left) more on-time card payment\(left == 1 ? "" : "s") in a row."
        }
        return nil
    }

    /// Changes the card to a better one. The balance, the statement, and the payment record stay.
    func upgradeCard(_ tier: CardTier) {
        guard let c = card, tier.rank > c.tier.rank, cardUpgradeBlock(tier) == nil else { return }
        // Read every value first: a write through `data.debt.card?` must not read `data` (the exclusivity trap).
        let limit = max(c.limit, cardLimit(tier))
        let feeDay = data.day + Balance.cardAnnualFeeDays
        data.debt.card?.tier = tier
        data.debt.card?.limit = limit
        if tier.annualFee > 0 {
            addLedger(-tier.annualFee, tier.feeCategory, "Annual fee · \(tier.rawValue)", account: .card)
            data.debt.card?.nextFeeDay = feeDay
        }
        log("Your card is now the \(tier.rawValue.lowercased()) from \(tier.issuer): \(money(limit)) limit at \(percent(tier.apr)) APR.")
        save()
    }

    // MARK: - End Day

    /// Interest for the day, the due day, and the statement. Returns the lines for the report.
    func cardEndDay() -> [String] {
        guard let c = data.debt.card else { return [] }
        var lines: [String] = []
        let today = data.day
        if !c.grace, c.balance > 0 {
            data.debt.card?.accrued += c.balance * c.tier.apr / Balance.interestYearDays
        }
        if let due = c.dueDay {
            if due == today {
                lines += settleCard()
                if data.debt.card == nil { return lines }
            } else if due - today == Balance.loanWarningDays, cardMinimumLeft > 0.005 {
                lines.append("Your card payment is due in \(Balance.loanWarningDays) days: \(money(cardMinimumLeft)) minimum, \(money(cardStatementLeft)) to keep the grace period.")
            }
        }
        if data.debt.card?.nextStatementDay == today { lines += cardStatement() }
        return lines
    }

    private func cardStatement() -> [String] {
        guard let c = data.debt.card else { return [] }
        let today = data.day
        let interest = cardCents(c.accrued)
        data.debt.card?.accrued = 0
        if interest > 0 {
            // The interest on an owner's draw is personal interest. Only the rest is a business cost (A11).
            let personal = cardCents(interest * c.drawShare)
            if interest - personal >= 0.005 { addLedger(-(interest - personal), c.tier.feeCategory, "Card interest", account: .card) }
            if personal >= 0.005 { addLedger(-personal, .interest, "Card interest · owner's draw", account: .card) }
            data.debt.interestPaid += interest
        }
        var fee = 0.0
        if let feeDay = c.nextFeeDay, today >= feeDay, c.tier.annualFee > 0 {
            fee = c.tier.annualFee
            addLedger(-fee, c.tier.feeCategory, "Annual fee · \(c.tier.rawValue)", account: .card)
            data.debt.card?.nextFeeDay = feeDay + Balance.cardAnnualFeeDays
        }
        let reward = cardCents(c.rewardsPending)
        if reward > 0 {
            addLedger(reward, .refund, "Cash back", account: .card)
            data.debt.card?.rewardsEarned += reward
        }
        data.debt.card?.rewardsPending = 0
        guard var card = data.debt.card else { return [] }
        card.nextStatementDay += Balance.cardStatementDays
        card.paidSinceStatement = 0
        let statement = card.owed
        card.statementBalance = statement
        guard statement >= 0.01 else {
            card.minimumDue = 0
            card.dueDay = nil
            card.grace = true
            data.debt.card = card
            return reward > 0 ? ["Your card statement is $0.00, with \(money(reward)) of cash back."] : []
        }
        card.minimumDue = min(statement, max(Balance.cardMinPayment, cardCents(statement * Balance.cardMinShare + interest + fee)))
        card.dueDay = today + Balance.cardDueDays
        data.debt.card = card
        var line = "Your card statement is \(money(statement)). The minimum of \(money(card.minimumDue)) is due in \(Balance.cardDueDays) days."
        if interest > 0 { line += " It has \(money(interest)) of interest." }
        if reward > 0 { line += " Cash back: \(money(reward))." }
        return [line]
    }

    /// The due day: autopay, then the result. A minimum not paid adds a late fee. The third miss in a row sends the
    /// balance to collections and closes the card.
    private func settleCard() -> [String] {
        guard let c = data.debt.card else { return [] }
        var lines: [String] = []
        let want: Double = switch c.autopay {
        case .statement: cardStatementLeft
        case .minimum: cardMinimumLeft
        case .off: 0
        }
        if want > 0.005 {
            let paid = payCard(want, quiet: true)
            if paid > 0 { lines.append("Card autopay paid \(money(paid)).") }
        }
        guard var card = data.debt.card else { return lines }
        let minimumMet = cardMinimumLeft < 0.005
        let paidInFull = cardStatementLeft < 0.005
        card.dueDay = nil
        card.grace = paidInFull
        if minimumMet {
            card.missed = 0
            card.onTimeStreak += 1
            data.debt.card = card
            changeScore(Balance.scoreOnTime)
            if !paidInFull { lines.append("You paid less than the card statement, so the card balance accrues interest at \(percent(card.tier.apr)) APR.") }
            return lines
        }
        let fee = lateFee(on: card.minimumDue)
        card.missed += 1
        card.onTimeStreak = 0
        data.debt.card = card
        addLedger(-fee, card.tier.feeCategory, "Card late fee", account: .card)
        missScore(card.missed)
        if card.missed >= Balance.missesToCollections, let closed = data.debt.card {
            data.debt.card = nil
            lines.append("You missed a third card payment. \(closed.tier.issuer) closed the card.")
            lines.append(sendToCollections(creditor: closed.tier.issuer, balance: closed.owed, accrued: closed.accrued))
            return lines
        }
        lines.append("You missed the card minimum of \(money(card.minimumDue)). A late fee of \(money(fee)) is added, and your credit score dropped.")
        return lines
    }

    #if DEBUG
    /// Test tool: sets the card's day of the next statement.
    func testSetCardStatementDay(_ day: Int) {
        data.debt.card?.nextStatementDay = day
    }
    #endif
}

@MainActor
extension GameStore {
    /// How a personal cost pays (Settings.payWithCard and Settings.cashFirst). Without a card, it is always cash.
    var cardPayMode: CardPayMode {
        guard hasCard, data.settings.payWithCard == true else { return .cash }
        return data.settings.cashFirst == true ? .cashFirst : .cardFirst
    }

    var payWithCard: Bool { cardPayMode != .cash }

    func setCardPayMode(_ mode: CardPayMode) {
        data.settings.payWithCard = mode != .cash
        data.settings.cashFirst = mode == .cashFirst
        save()
    }

    /// Money that is not a cost of a buy or a bill. It never goes on the card: debt payments, taxes, transfers, and the
    /// money that comes off a sale (the payment fees and a sale reversal, which is `.refund`). A reversal comes out of the
    /// account that took the sale (docs/71-financial-audit.md, A5).
    private static let cashOnlyCategories: Set<LedgerEntry.Category> = [
        .loan, .interest, .businessInterest, .transfer, .tax, .startingCapital, .sale, .refund, .paymentFees, .bankFees, .interestEarned,
    ]

    func isCashOnly(_ category: LedgerEntry.Category) -> Bool { Self.cashOnlyCategories.contains(category) }

    /// True when a cost from `account` can be paid now, with the card rules of that account (`canAfford`).
    func canPay(_ amount: Double, from account: MoneyAccount) -> Bool {
        let restore = paying(from: account)
        defer { restore() }
        return canAfford(amount)
    }

    /// What a buy from `account` can spend now: the cash, plus the card's room when the card pays there.
    func spendable(from account: MoneyAccount) -> Double {
        switch resolve(account) {
        case .card: (card?.available ?? 0) + max(0, data.cash)
        case .personal: spendable
        case .business: balance(.business)
        }
    }

    /// Refunds a buy. The card part goes back to the card, and the cash back of that part comes off. The rest goes to
    /// `account` (the account that paid; the player's own when the card account paid).
    func refundPurchase(_ amount: Double, cardPart: Double?, category: LedgerEntry.Category, label: String, account: MoneyAccount?) {
        let onCard = hasCard ? cardCents(min(amount, max(0, cardPart ?? 0))) : 0
        if onCard >= 0.005, let c = card {
            addLedger(onCard, category, label + " · to card", account: .card)
            let reward = onCard * c.tier.reward(category)
            // The cash back that is still pending comes off. A statement may have paid the rest out already. That part
            // comes back as a charge on the card (docs/71-financial-audit.md, A12).
            let pending = min(c.rewardsPending, reward)
            data.debt.card?.rewardsPending = max(0, c.rewardsPending - pending)
            let paidOut = cardCents(reward - pending)
            if paidOut >= 0.005 {
                addLedger(-paidOut, .refund, "Cash back returned · " + label, account: .card)
                data.debt.card?.rewardsEarned = max(0, c.rewardsEarned - paidOut)
            }
        }
        let rest = cardCents(amount - onCard)
        guard rest >= 0.005 else { return }
        let to: MoneyAccount = account == .business ? .business : .personal
        addLedger(rest, category, label, account: to)
    }

    /// The card part and the cash part of a cost, or nil when the cost does not touch the card. `account` is the account
    /// that the cost resolved to. The card account (a buy screen set to Card) pays what the card can, then cash. The
    /// player's own account splits by the pay mode. A cost bigger than both puts the rest in cash, below zero.
    func cardParts(cost: Double, category: LedgerEntry.Category, account: MoneyAccount) -> (card: Double, cash: Double)? {
        guard cost >= 0.005, let card = data.debt.card, !Self.cashOnlyCategories.contains(category) else { return nil }
        let room = card.available
        let onCard: Double
        switch (account, cardPayMode) {
        case (.card, _), (.personal, .cardFirst):
            onCard = min(cost, room)
        case (.personal, .cashFirst):
            onCard = min(cost - min(cost, max(0, data.cash)), room)
        default:
            return nil
        }
        let cardPart = cardCents(onCard)
        guard cardPart >= 0.005 else { return account == .card ? (0, cost) : nil }
        return (cardPart, cardCents(cost - cardPart))
    }

    /// What the player can spend on a personal cost now: the cash, plus the card's room when a pay mode uses the card.
    var spendable: Double {
        let cash = max(0, data.cash)
        return payWithCard ? cash + (card?.available ?? 0) : cash
    }
}

/// How a personal cost pays: cash only, the card then cash, or cash then the card.
enum CardPayMode: String, CaseIterable {
    case cash = "Cash", cardFirst = "Card first", cashFirst = "Cash first"

    var detail: String {
        switch self {
        case .cash: "Cash pays. When the cash is short for a bill, a cash advance can pay the gap."
        case .cardFirst: "The card pays what it can. Cash pays the rest."
        case .cashFirst: "Cash pays what it can. The card pays the rest, with no cash advance fee."
        }
    }
}

/// What a "Pay from" control decides. Each scope keeps its own save field (docs/69-ui-audit.md, phase 6):
/// `spend` is `Settings.payWithCard` and `Settings.cashFirst`, `buy` is `Settings.buyAccount`, and `graders` is
/// `Settings.gradingAccount`.
enum PayFromScope { case spend, buy, graders }

/// One word for each way to pay, in every "Pay from" control.
enum PayFromChoice: String, CaseIterable {
    case cash = "Cash", business = "Business", card = "Card", cardWhenShort = "Card if short"
}

@MainActor
extension GameStore {
    /// The choices of a "Pay from" control. The spend scope has no choices before the player has a card.
    func payFromChoices(_ scope: PayFromScope) -> [PayFromChoice] {
        switch scope {
        case .spend: hasCard ? [.cash, .card, .cardWhenShort] : []
        case .buy, .graders: [.cash] + (hasBusinessAccount ? [.business] : []) + (hasCard ? [.card] : [])
        }
    }

    func payFrom(_ scope: PayFromScope) -> PayFromChoice {
        switch scope {
        case .spend:
            switch cardPayMode {
            case .cash: return .cash
            case .cardFirst: return .card
            case .cashFirst: return .cardWhenShort
            }
        case .buy: return Self.payFromChoice(of: buyAccount)
        case .graders: return Self.payFromChoice(of: gradingAccount)
        }
    }

    func setPayFrom(_ scope: PayFromScope, _ choice: PayFromChoice) {
        switch scope {
        case .spend:
            setCardPayMode(choice == .card ? .cardFirst : choice == .cardWhenShort ? .cashFirst : .cash)
        case .buy: setBuyAccount(Self.account(of: choice))
        case .graders: setGradingAccount(Self.account(of: choice))
        }
    }

    private static func payFromChoice(of account: MoneyAccount) -> PayFromChoice {
        switch account {
        case .personal: .cash
        case .business: .business
        case .card: .card
        }
    }

    private static func account(of choice: PayFromChoice) -> MoneyAccount {
        switch choice {
        case .business: .business
        case .card: .card
        case .cash, .cardWhenShort: .personal
        }
    }
}
