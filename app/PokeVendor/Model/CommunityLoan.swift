import Foundation

// The community loan (docs/proposals/business-funding.md, 1D). A lending platform ("Neighbor Lend", modeled on Kiva US) lends 0% money that
// many small lenders put up. The player's own network must lend first: a private round, then a public round. A round that does not fill
// ends with no loan and no cost. A missed payment costs the lenders' trust, not money: no late fee, no credit report, no collections.

extension Balance {
    static let communityMin = 1_000.0
    static let communityStep = 100.0
    /// The most with a seller's permit, and the most without one (Kiva US).
    static let communityMax = 15_000.0
    static let communityMaxNoPermit = 3_000.0
    static let communityTerms = [13, 26, 39]
    /// Lenders that the private round needs: 5, and 1 more for each $400 above $1,000, at most 40.
    static let communityBaseLenders = 5
    static let communityLenderStep = 400.0
    static let communityMaxLenders = 40
    static let communityPrivateDays = 15
    static let communityPublicDays = 30
    /// A book contact at Regular or more joins each day with this chance times their rapport (0 to 1). Each 1,000 followers is one more
    /// lender, and each of them joins each day with the second chance.
    static let communityContactJoin = 0.2
    static let communityFollowersPerLender = 1_000
    static let communityFollowerJoin = 0.08
    /// The public round fills each day with the first chance, and with the second more for each reputation tier.
    static let communityPublicChance = 0.03
    static let communityPublicPerTier = 0.015
    /// A missed payment: each contact that lent loses this many points. A default (3 misses in a row): this many more, and reputation.
    static let communityMissPoints = 10
    static let communityDefaultPoints = 25
    static let communityDefaultReputation = 20
    static let communityLender = "Neighbor Lend"
}

/// A round that is open: who joined, and what is still needed.
struct CommunityRound: Codable, Hashable {
    enum Phase: String, Codable { case privateRound, publicRound }
    let amount: Double
    let periods: Int
    var phase: Phase
    /// The End Day that ends the phase with no loan, when it did not fill.
    var endDay: Int
    var contactIDs: [String]
    var followerLenders: Int
    let needed: Int

    var joined: Int { contactIDs.count + followerLenders }
}

extension Loan {
    /// A community loan after three misses in a row. It has no due day. The balance stays until the player pays it.
    var inDefault: Bool { kind == .community && missed >= Balance.missesToCollections }
}

@MainActor
extension GameStore {
    #if DEBUG
    /// Test tools: set the roll of a contact or follower joining, and of the public round filling.
    static var forceCommunityJoin: Bool?
    static var forceCommunityFill: Bool?
    #endif

    var communityLoan: Loan? { data.debt.loans.first { $0.kind == .community } }
    var communityRound: CommunityRound? { data.debt.communityRound }

    var communityCap: Double { hasSellerPermit ? Balance.communityMax : Balance.communityMaxNoPermit }

    /// The lenders that the private round needs for an amount.
    func communityNeeded(_ amount: Double) -> Int {
        let extra = max(0, Int(((amount - Balance.communityMin) / Balance.communityLenderStep).rounded(.up)))
        return min(Balance.communityMaxLenders, Balance.communityBaseLenders + extra)
    }

    /// Book contacts at Regular or more can lend.
    var communityContacts: [Contact] {
        bookContacts.filter { !$0.kind.isSupplier && StandingLevel(points: points(of: $0)).rank >= StandingLevel.regular.rank }
    }
    var communityFollowerSlots: Int { data.social.followers / Balance.communityFollowersPerLender }

    func communityBlock() -> String? {
        if data.debt.communityBlocked == true { return "\(Balance.communityLender) lends you no more. You defaulted on a community loan." }
        if data.debt.communityRound != nil { return "A round is open." }
        if communityLoan != nil { return "You have a community loan. Pay it off first." }
        return nil
    }

    /// The player starts the private round. It costs nothing, and the money comes only when both rounds fill.
    @discardableResult
    func startCommunityRound(amount: Double, periods: Int) -> Bool {
        guard communityBlock() == nil, amount >= Balance.communityMin, amount <= communityCap,
              amount.truncatingRemainder(dividingBy: Balance.communityStep) == 0, Balance.communityTerms.contains(periods) else { return false }
        let needed = communityNeeded(amount)
        data.debt.communityRound = CommunityRound(amount: amount, periods: periods, phase: .privateRound,
                                                  endDay: data.day + Balance.communityPrivateDays, contactIDs: [], followerLenders: 0, needed: needed)
        log("Started a private round on \(Balance.communityLender) for \(money(amount)) at 0%. It needs \(needed) lenders from your own network in \(Balance.communityPrivateDays) days.")
        save()
        return true
    }

    /// One day of a round. The private round: each contact and follower who can lend joins by chance. When enough have joined, the
    /// public round starts. The public round fills by chance, and the chance grows with reputation. A round that runs out of days ends.
    func communityEndDay() -> [String] {
        guard var r = data.debt.communityRound else { return [] }
        let today = data.day
        var lines: [String] = []
        func roll(_ chance: Double, join: Bool) -> Bool {
            var yes = Double.random(in: 0..<1) < chance
            #if DEBUG
            if join, let forced = Self.forceCommunityJoin { yes = forced }
            if !join, let forced = Self.forceCommunityFill { yes = forced }
            #endif
            return yes
        }
        switch r.phase {
        case .privateRound:
            for c in communityContacts where !r.contactIDs.contains(c.id) && r.joined < r.needed {
                if roll(rapport(c.id) / 100 * Balance.communityContactJoin, join: true) { r.contactIDs.append(c.id) }
            }
            for _ in 0..<max(0, communityFollowerSlots - r.followerLenders) where r.joined < r.needed {
                if roll(Balance.communityFollowerJoin, join: true) { r.followerLenders += 1 }
            }
            if r.joined >= r.needed {
                r.phase = .publicRound
                r.endDay = today + Balance.communityPublicDays
                lines.append("The private round of your community loan is full: \(r.joined) lenders. The public round is open for \(Balance.communityPublicDays) days.")
            } else if today >= r.endDay {
                data.debt.communityRound = nil
                return ["The private round of your community loan ended with \(r.joined) of \(r.needed) lenders. There is no loan, and nothing is owed."]
            }
        case .publicRound:
            if roll(Balance.communityPublicChance + Balance.communityPublicPerTier * Double(reputationTier), join: false) {
                data.debt.communityRound = nil
                return [fundCommunity(r)]
            } else if today >= r.endDay {
                data.debt.communityRound = nil
                return ["The public round of your community loan did not fill in \(Balance.communityPublicDays) days. There is no loan, and nothing is owed."]
            }
        }
        data.debt.communityRound = r
        return lines
    }

    /// Both rounds are full: the money comes into the business account, or into the player's own cash with no store.
    private func fundCommunity(_ r: CommunityRound) -> String {
        let account: MoneyAccount? = hasBusinessAccount ? .business : nil
        let payment = (amortizedPayment(amount: r.amount, apr: 0, periods: r.periods) * 100).rounded() / 100
        var loan = Loan(kind: .community, lender: Balance.communityLender, amount: r.amount, apr: 0, payment: payment, startDay: data.day,
                        balance: r.amount, nextDueDay: data.day + Balance.loanCycleDays, paymentsLeft: r.periods, account: account)
        loan.lenderIDs = r.contactIDs
        addLedger(r.amount, .loan, "Community loan · \(Balance.communityLender)", account: account ?? .personal)
        data.debt.loans.append(loan)
        return "The community loan is funded: \(money(r.amount)) at 0%, \(r.periods) payments of \(money(payment)) every \(Balance.loanCycleDays) days. The money is in \(account == .business ? "the business account, and the business account pays the loan" : "your own account")."
    }

    /// A missed payment of a community loan. There is no late fee and no credit report. Each contact that lent loses points. The third
    /// miss in a row is a default: more points, reputation, no more community loans, and the balance stays with no due day.
    func communityMiss(_ loan: inout Loan, due: Double) -> (line: String, collections: Bool) {
        loan.pastDue = due
        loan.missed += 1
        loan.nextDueDay += Balance.loanCycleDays
        let lenders = loan.lenderIDs ?? []
        for id in lenders { addPoints(id, -Balance.communityMissPoints) }
        let who = lenders.isEmpty ? "" : " The \(lenders.count) contact\(lenders.count == 1 ? "" : "s") who lent lose \(Balance.communityMissPoints) points with you."
        guard loan.missed >= Balance.missesToCollections else {
            return ("You missed a community loan payment of \(money(due)). There is no fee.\(who)", false)
        }
        for id in lenders { addPoints(id, -Balance.communityDefaultPoints) }
        addReputation(-Balance.communityDefaultReputation)
        data.debt.communityBlocked = true
        loan.pastDue = loan.payoff
        loan.nextDueDay = Self.noDueDay
        return ("You missed a third community loan payment. That is a default. \(Balance.communityLender) lends you no more. Reputation −\(Balance.communityDefaultReputation), and the contacts who lent lose \(Balance.communityDefaultPoints) more points. You still owe \(money(loan.payoff)), with no due day.", false)
    }

    /// The due day of a loan in default: so far away that it never comes.
    static let noDueDay = 1_000_000
}
