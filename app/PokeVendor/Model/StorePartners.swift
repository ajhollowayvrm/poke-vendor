import Foundation

// Partners in the store (docs/proposals/business-funding.md, 1B). A partner is a second kind of investor. It sits next to the lease investor
// (Model/StoreOpening.swift). The lease investor and all partners together hold at most 49% of the profit, so the player keeps control.
//
// The accounting:
// - The money that a partner puts in is capital (`.startingCapital`). It is not income, and income tax does not count it.
// - A partner's share of a month's profit is the partner's part of the profit, not the player's. Under US tax law the profit of a partnership
//   passes through, and each partner reports its own share (https://www.irs.gov/businesses/small-businesses-self-employed/partnerships). So the
//   share is booked as `.businessCosts`: the player pays income tax on the player's own part only. The lease investor's share is booked the same way.
// - A buyout buys back equity. It is `.startingCapital`, so it is not a cost. A share that the business owed is a business cost, as each month.
// - At the close of the store, a partner's part of what is left is equity that goes back. It is `.startingCapital`.
// - A partner's money and share never change net worth by more than the cash that moves. There is no liability for the partner's equity.

enum PartnerKind: String, Codable {
    case silent = "Silent partner", active = "Active partner"
}

/// What an active partner asks of the player at a month-end review.
enum PartnerAskKind: String, Codable {
    case restock, marketing, prices, cash, events

    var text: String {
        switch self {
        case .restock: "Restock the shelves to 60% full"
        case .marketing: "Run one more marketing channel"
        case .prices: "Lower the singles price by 5% for 4 weeks"
        case .cash: "Keep one month of bills in the business account"
        case .events: "Run the league and the tournament this month"
        }
    }

    /// What the player gets for doing it.
    var reward: String {
        switch self {
        case .restock: "Loyalty +3."
        case .marketing: "Marketing awareness +20% for 4 weeks."
        case .prices: "Rating +0.1 each week for 4 weeks, while the price stays low."
        case .cash: "Nothing extra. A full account keeps a bill from failing."
        case .events: "Store XP for one more event."
        }
    }

    /// The days to finish it after the player says yes.
    var days: Int {
        switch self {
        case .restock, .marketing, .prices: 7
        case .cash, .events: Balance.loanCycleDays
        }
    }

    /// Checked on the last day only: the ask is a state that the player must hold, not an act.
    var checkedAtEnd: Bool { self == .cash || self == .events }
}

struct PartnerAsk: Codable, Hashable {
    var kind: PartnerAskKind
    /// The last day to answer.
    var lastDay: Int
    var acceptedDay: Int?
    /// The last day to finish it.
    var dueDay: Int?
    /// The number at the time of the yes: the campaigns that ran, or the singles price.
    var base: Double?
    /// The day the player finished it. The effect runs for 4 weeks from it.
    var doneDay: Int?
    /// The rating bonus of the price ask.
    var bonus: Double?
}

/// An offer from a person who wants to buy a share of the store.
struct PartnerOffer: Codable, Identifiable, Hashable {
    var id = UUID()
    let name: String
    /// The contact in the book, or nil for a person that the game made.
    let contactID: String?
    let kind: PartnerKind
    let money: Double
    let share: Double
    /// The store value at the offer.
    let value: Double
    /// The last day to answer.
    let lastDay: Int
}

extension Balance {
    /// All partners and the lease investor together hold at most this share. At most this many partners.
    static let partnerShareCap = 0.49
    static let partnerMax = 2
    /// The store value is the larger of the assets and this multiple of the yearly net of the month-end reviews.
    static let partnerValueMultiple = 2.5
    static let partnerReviewsPerYear = 12
    /// An active partner pays this share of the value for a share (a discount for the work that the partner does).
    static let partnerActiveBase = 0.8
    /// One offer is this share of the store value.
    static let partnerMoneyShare = 0.10...0.40
    static let partnerMinShare = 0.05
    static let partnerMinValue = 1_000.0
    static let partnerBuyoutFactor = 1.1
    static let partnerSearchDays = 7
    static let partnerOfferDays = 7
    static let partnerTrustStart = 50.0
    static let partnerTrustDone = 10.0
    static let partnerTrustDeclined = -15.0
    static let partnerTrustNoAnswer = -20.0
    static let partnerTrustNotDone = -10.0
    static let partnerWantsOutDays = 56
    static let partnerEffectDays = 28
    static let partnerMarketingBoost = 1.2
    static let partnerPriceCut = 0.05
    static let partnerRatingWeek = 0.1
    static let partnerRestockFill = 0.6
    static let partnerMinContactInfluence = 3
    static let partnerNames = ["Dana Whitfield", "Rocco Alvarez", "Mei Tanaka", "Gus Lindqvist", "Priya Nair", "Walt Okafor", "June Castellano", "Theo Bergström"]
}

extension Investor {
    var isPartner: Bool { kind != nil }
    var trustValue: Double { trust ?? Balance.partnerTrustStart }
    var label: String { name ?? "The investor" }
}

@MainActor
extension GameStore {
    private func partnerCents(_ value: Double) -> Double { (value * 100).rounded() / 100 }

    var partners: [Investor] { business.partners ?? [] }
    var partnerOffers: [PartnerOffer] { business.partnerOffers ?? [] }

    /// The profit shares that the lease investor and the partners are owed and the business did not pay yet. It is a bill.
    var partnersOwed: Double { (investor?.owed ?? 0) + partners.reduce(0) { $0 + ($1.owed ?? 0) } }

    /// The share of the profit that the lease investor and all partners hold.
    var partnerShareTotal: Double { (investor?.share ?? 0) + partners.reduce(0) { $0 + $1.share } }
    var partnerShareRoom: Double { max(0, Balance.partnerShareCap - partnerShareTotal) }

    func updatePartners(_ change: (inout [Investor]) -> Void) {
        updateBusiness { b in
            var list = b.partners ?? []
            change(&list)
            b.partners = list
        }
    }

    // MARK: - The store value and the price of a share

    /// What the store is worth for a share: the larger of the assets (`businessWorth`) and 2.5 times the yearly net. The yearly net is the net of
    /// the last 12 month-end reviews, scaled to 12 when there are fewer. A store that lost money has no earnings value.
    var storeValue: Double {
        let nets = business.months.suffix(Balance.partnerReviewsPerYear).map(\.net)
        let earnings = nets.isEmpty ? 0 : nets.reduce(0, +) / Double(nets.count) * Double(Balance.partnerReviewsPerYear) * Balance.partnerValueMultiple
        return max(0, businessWorth, earnings)
    }

    /// The share, to the whole percent, that `money` buys. An active partner pays 80% of the value.
    func partnerShare(money: Double, value: Double, kind: PartnerKind) -> Double {
        let base = kind == .active ? value * Balance.partnerActiveBase : value
        guard base + money > 0 else { return 0 }
        return (money / (base + money) * 100).rounded() / 100
    }

    /// What the business pays to buy a partner out: the share of the store value today, times 1.1, in a round number, and any share that was owed.
    func partnerBuyoutCost(_ p: Investor) -> Double {
        partnerCents(Money.dealRound(p.share * storeValue * Balance.partnerBuyoutFactor) + (p.owed ?? 0))
    }

    // MARK: - Looking for a partner, and the offers

    func partnerBlock() -> String? {
        guard let s = data.cardStore, data.day >= s.openDay else { return "Open the store first." }
        if partners.count >= Balance.partnerMax { return "You have \(Balance.partnerMax) partners. That is the most." }
        if partnerShareRoom < Balance.partnerMinShare - 0.0001 {
            return "The investor and your partners hold \(Int((partnerShareTotal * 100).rounded()))%. They can hold \(Int(Balance.partnerShareCap * 100))% at most, so that you keep control."
        }
        if let day = business.partnerSearchDay { return "Offers come on day \(day + 1)." }
        if !partnerOffers.isEmpty { return "Answer the offers first." }
        if storeValue < Balance.partnerMinValue { return "The store is worth \(money(storeValue)). Nobody wants a share yet." }
        return nil
    }

    /// The player looks for a partner. The offers come in 7 days.
    @discardableResult
    func askForPartners() -> Bool {
        guard partnerBlock() == nil else { return false }
        let day = data.day + Balance.partnerSearchDays
        updateBusiness { $0.partnerSearchDay = day }
        log("You are looking for a partner for the store. Offers come on day \(day + 1).")
        save()
        return true
    }

    /// People who can offer: book contacts that are big buyers, private collectors, or vintage dealers, with influence 3 or more, at Regular or more.
    var partnerCandidates: [Contact] {
        let taken = Set(partners.compactMap(\.contactID))
        return bookContacts.filter {
            [.bigBuyer, .privateCollector, .vintageDealer].contains($0.kind) && $0.influenceTier >= Balance.partnerMinContactInfluence
                && StandingLevel(points: points(of: $0)).rank >= StandingLevel.regular.rank && !taken.contains($0.id)
        }
    }

    /// One offer: a random kind, and money that is 10% to 40% of the store value, in a round number. The share must fit in the room that is left.
    private func makeOffer(name: String, contactID: String?, value: Double, room: Double, lastDay: Int) -> PartnerOffer? {
        let kind: PartnerKind = Bool.random() ? .silent : .active
        let base = (kind == .active ? Balance.partnerActiveBase : 1) * value
        // The most money that keeps the share inside the room: share = money / (base + money).
        let most = Money.dealRoundDown(room / (1 - room) * base)
        var money = min(Money.dealRound(value * Double.random(in: Balance.partnerMoneyShare)), most)
        var share = partnerShare(money: money, value: value, kind: kind)
        var tries = 0
        while share > room + 0.0001, money > 0, tries < 200 {
            money = Money.dealDown(money)
            share = partnerShare(money: money, value: value, kind: kind)
            tries += 1
        }
        guard money >= 100, share >= 0.01 else { return nil }
        return PartnerOffer(name: name, contactID: contactID, kind: kind, money: money, share: share, value: value, lastDay: lastDay)
    }

    /// The offers arrive: 1 to 3, from the book first. With no one in the book, the game makes new people.
    private func partnerOffersArrive(searchDay: Int) -> String {
        let value = storeValue
        let room = partnerShareRoom
        let want = Int.random(in: 1...3)
        var people: [(String, String?)] = partnerCandidates.shuffled().prefix(want).map { ($0.name, $0.id) }
        var names = Balance.partnerNames.shuffled()
        let used = Set(partners.compactMap(\.name))
        while people.count < want, let n = names.popLast() { if !used.contains(n) { people.append((n, nil)) } }
        let last = searchDay + Balance.partnerOfferDays - 1
        var offers: [PartnerOffer] = []
        for (name, id) in people {
            if let o = makeOffer(name: name, contactID: id, value: value, room: room, lastDay: last) { offers.append(o) }
        }
        updateBusiness { $0.partnerSearchDay = nil; $0.partnerOffers = offers }
        return offers.isEmpty ? "No one made an offer for a share of the store." : "\(offers.count) offer\(offers.count == 1 ? "" : "s") for a share of the store came in. Answer by day \(last + 1)."
    }

    /// The player says yes. The money goes into the business account as capital. The share must fit in the 49%.
    @discardableResult
    func acceptPartner(_ id: UUID) -> Bool {
        guard let o = partnerOffers.first(where: { $0.id == id }), data.day <= o.lastDay, partners.count < Balance.partnerMax,
              partnerShareTotal + o.share <= Balance.partnerShareCap + 0.0001, hasBusinessAccount else { return false }
        bizLedger(o.money, .startingCapital, "Partner money · \(o.name)")
        let p = Investor(invested: o.money, share: o.share, id: UUID(), name: o.name, kind: o.kind, contactID: o.contactID, value: o.value,
                         trust: o.kind == .active ? Balance.partnerTrustStart : nil, signedDay: data.day)
        updateBusiness { b in
            b.partners = (b.partners ?? []) + [p]
            b.partnerOffers = (b.partnerOffers ?? []).filter { $0.id != id }
        }
        log("\(o.name) is your \(o.kind == .active ? "active" : "silent") partner now: \(money(o.money)) for \(Int((o.share * 100).rounded()))% of each profitable month.", cash: o.money)
        save()
        return true
    }

    func declinePartner(_ id: UUID) {
        updateBusiness { $0.partnerOffers = ($0.partnerOffers ?? []).filter { $0.id != id } }
        save()
    }

    // MARK: - The month-end share

    /// The partners' shares of a month's profit. Called from the month-end review, after the lease investor. A loss pays nothing. A share that the
    /// business account cannot pay carries to the next month.
    func payPartners(net: Double) -> [String] {
        var lines: [String] = []
        for p in partners {
            let share = net > 0 ? partnerCents(net * p.share) : 0
            let carried = p.owed ?? 0
            let due = partnerCents(share + carried)
            guard due >= 0.01, let id = p.id else { continue }
            if !bizAffordBeforeRent(due) {
                updatePartners { list in if let i = list.firstIndex(where: { $0.id == id }) { list[i].owed = due } }
                lines.append("The business account could not pay \(p.label) \(money(due)). It carries to next month.")
                continue
            }
            bizLedger(-due, .businessCosts, "Partner profit share · \(p.label)")
            updatePartners { list in
                if let i = list.firstIndex(where: { $0.id == id }) { list[i].paidOut += due; list[i].owed = nil }
            }
            lines.append("\(p.label) took \(money(due)) of profit shares.")
        }
        return lines
    }

    // MARK: - A buyout

    /// The business account buys a partner out: the equity at the buyout price is capital back, and a share that was owed is a business cost.
    @discardableResult
    func buyOutPartner(_ id: UUID) -> Bool {
        guard let p = partners.first(where: { $0.id == id }) else { return false }
        let cost = partnerBuyoutCost(p)
        guard bizAfford(cost) else { return false }
        payBuyout(p, cost: cost)
        log("Bought out \(p.label) for \(money(cost)). \(p.label) had \(money(p.paidOut)) in profit shares.", cash: -cost)
        save()
        return true
    }

    private func payBuyout(_ p: Investor, cost: Double) {
        let owed = p.owed ?? 0
        bizLedger(-(cost - owed), .startingCapital, "Partner buyout · \(p.label)")
        if owed >= 0.01 { bizLedger(-owed, .businessCosts, "Partner profit share · \(p.label)") }
        updatePartners { list in list.removeAll { $0.id == p.id } }
    }

    // MARK: - The close of the store

    /// The store closes. Each partner gets its share of what is left in the business account, after the deficit is covered, the lease buyout and the
    /// deposits are paid, and a share that was owed is paid. The lease investor gets nothing at the close. Called from `closeBusinessAccount`.
    func payPartnersAtClose(storeName: String) -> String? {
        var left = max(0, businessCash)
        guard !partners.isEmpty, left >= 0.01 else { return nil }
        var parts: [String] = []
        for p in partners {
            let owed = min(left, p.owed ?? 0)
            if owed >= 0.01 {
                bizLedger(-owed, .businessCosts, "Partner profit share · \(p.label)")
                left -= owed
            }
        }
        // The shares split only what is free: the store still owes the distributor, the game shops, its customers, and the tax office.
        let storeOwes = payablesTotal + shopTabsOwed + storeCreditOwed + (data.taxes.businessSalesTaxOwed ?? 0)
        let base = max(0, left - storeOwes)
        for p in partners {
            let pay = partnerCents(min(left, base * p.share))
            guard pay >= 0.01 else { continue }
            bizLedger(-pay, .startingCapital, "Partner share at the close · \(p.label)")
            left -= pay
            parts.append("\(p.label) \(money(pay))")
        }
        return parts.isEmpty ? nil : "Each partner got its share of what was left in the account of \(storeName): \(parts.joined(separator: ", "))."
    }
}

// MARK: - The active partner's asks, trust, and the demand to be bought out

extension Balance {
    static let partnerEventXP = 5.0
}

@MainActor
extension GameStore {
    /// An active partner has this ask open or running.
    func partnerWithAsk(_ id: UUID) -> Investor? { partners.first { $0.id == id } }

    /// The marketing effect that an active partner's finished ask adds. It runs for 4 weeks.
    var partnerMarketingBoost: Double {
        partners.contains { $0.ask?.kind == .marketing && $0.ask?.doneDay != nil } ? Balance.partnerMarketingBoost : 1
    }

    /// The ask that comes at a month-end review: the store's weakest number, in this order.
    func pickPartnerAsk() -> PartnerAskKind {
        if stockFill < 0.4 { return .restock }
        if business.awareness < 30 { return .marketing }
        if business.rating < 3.8 { return .prices }
        if businessCash < businessBillsDue(within: Balance.loanCycleDays) { return .cash }
        return .events
    }

    /// The month-end review: each active partner with no ask and no demand sends one ask. The ask waits 7 days for an answer.
    func partnersMonthEnd() -> [String] {
        var lines: [String] = []
        let last = data.day + Balance.partnerOfferDays
        for p in partners where p.kind == .active && p.ask == nil && p.putDueDay == nil {
            guard let id = p.id else { continue }
            let kind = pickPartnerAsk()
            updatePartners { list in if let i = list.firstIndex(where: { $0.id == id }) { list[i].ask = PartnerAsk(kind: kind, lastDay: last) } }
            lines.append("\(p.label) asks: \(kind.text). Answer by day \(last + 1).")
        }
        return lines
    }

    /// Trust moves in 0 to 100. At 0 the partner wants out: the buyout price is due in 56 days.
    private func moveTrust(_ p: inout Investor, _ delta: Double) -> String? {
        p.trust = min(100, max(0, p.trustValue + delta))
        guard p.trustValue <= 0, p.putDueDay == nil else { return nil }
        p.putDueDay = data.day + Balance.partnerWantsOutDays
        p.ask = nil
        return "\(p.label) does not trust you now, and wants out. Pay the buyout of \(money(partnerBuyoutCost(p))) by day \(p.putDueDay! + 1), or it goes to collections."
    }

    /// The player answers the ask. A no costs 15 trust. A yes starts the work: it must be done by the due day.
    @discardableResult
    func answerPartnerAsk(_ id: UUID, accept: Bool) -> Bool {
        guard var p = partners.first(where: { $0.id == id }), var a = p.ask, a.acceptedDay == nil, data.day <= a.lastDay else { return false }
        var line: String
        if accept {
            a.acceptedDay = data.day
            a.dueDay = data.day + a.kind.days - 1
            a.base = a.kind == .marketing ? Double(marketing.campaigns.count) : (data.cardStore?.singlesPrice ?? 1)
            p.ask = a
            line = "You said yes to \(p.label): \(a.kind.text). Finish it by day \(a.dueDay! + 1)."
        } else {
            p.ask = nil
            line = "You said no to \(p.label). Trust −\(Int(-Balance.partnerTrustDeclined))."
            if let out = moveTrust(&p, Balance.partnerTrustDeclined) { line += " " + out }
        }
        let saved = p
        updatePartners { list in if let i = list.firstIndex(where: { $0.id == id }) { list[i] = saved } }
        log(line)
        save()
        return true
    }

    /// The ask is met now.
    private func partnerAskMet(_ a: PartnerAsk) -> Bool {
        switch a.kind {
        case .restock: return stockFill >= Balance.partnerRestockFill
        case .marketing: return Double(marketing.campaigns.count) > (a.base ?? 0)
        case .prices: return (data.cardStore?.singlesPrice ?? 1) <= (a.base ?? 1) - Balance.partnerPriceCut + 0.0001
        case .cash: return businessCash >= businessBillsDue(within: Balance.loanCycleDays)
        case .events:
            let plan = data.cardStore?.eventPlan
            return plan?.tournamentOn == true && plan?.leagueOn == true
        }
    }

    /// One day of the partners: the offers arrive and run out, the asks are checked, and a partner who wants out is paid or sent to collections.
    /// Runs in `businessDayEnd`'s place in the End Day, with the business account active.
    func partnersEndDay() -> [String] {
        guard data.cardStore != nil else { return [] }
        let today = data.day
        var lines: [String] = []
        if let day = business.partnerSearchDay, today + 1 >= day { lines.append(partnerOffersArrive(searchDay: day)) }
        if partnerOffers.contains(where: { today >= $0.lastDay }) {
            updateBusiness { $0.partnerOffers = ($0.partnerOffers ?? []).filter { today < $0.lastDay } }
            lines.append("An offer for a share of the store ran out with no answer.")
        }
        for p0 in partners {
            var p = p0
            guard p.kind == .active, let id = p.id else { continue }
            if let due = p.putDueDay {
                guard today >= due else { continue }
                let cost = partnerBuyoutCost(p)
                if bizAffordBeforeRent(cost) {
                    payBuyout(p, cost: cost)
                    lines.append("\(p.label) left. The business account paid the buyout of \(money(cost)).")
                } else {
                    updatePartners { list in list.removeAll { $0.id == id } }
                    lines.append("The business account could not pay \(p.label) the buyout of \(money(cost)). \(p.label) left. " + sendToCollections(creditor: p.label, balance: cost, accrued: 0))
                }
                continue
            }
            var change: String?
            if var a = p.ask {
                if a.acceptedDay == nil {
                    if today >= a.lastDay {
                        p.ask = nil
                        change = "You did not answer \(p.label). Trust −\(Int(-Balance.partnerTrustNoAnswer))." + (moveTrust(&p, Balance.partnerTrustNoAnswer).map { " " + $0 } ?? "")
                    }
                } else if a.doneDay == nil {
                    let due = a.dueDay ?? today
                    if partnerAskMet(a), !a.kind.checkedAtEnd || today >= due {
                        a.doneDay = today
                        p.ask = a
                        var text = "You did what \(p.label) asked: \(a.kind.text). Trust +\(Int(Balance.partnerTrustDone)). \(a.kind.reward)"
                        if let out = moveTrust(&p, Balance.partnerTrustDone) { text += " " + out }
                        change = text
                        switch a.kind {
                        case .restock: nudgeLoyalty(3)
                        case .events: updateBusiness { $0.xp += Balance.partnerEventXP }
                        case .prices: p.ask?.bonus = 0
                        default: break
                        }
                    } else if today >= due {
                        p.ask = nil
                        change = "You did not do what \(p.label) asked: \(a.kind.text). Trust −\(Int(-Balance.partnerTrustNotDone))." + (moveTrust(&p, Balance.partnerTrustNotDone).map { " " + $0 } ?? "")
                    }
                } else if let done = a.doneDay {
                    // The effect runs for 4 weeks. The price ask ends early when the price goes up again.
                    if today - done >= Balance.partnerEffectDays || (a.kind == .prices && !partnerAskMet(a)) {
                        p.ask = nil
                    } else if a.kind == .prices {
                        p.ask?.bonus = Balance.partnerRatingWeek * Double((today - done) / 7)
                    }
                }
            }
            let saved = p
            if saved != p0 { updatePartners { list in if let i = list.firstIndex(where: { $0.id == id }) { list[i] = saved } } }
            if let change { lines.append(change) }
        }
        return lines
    }
}
