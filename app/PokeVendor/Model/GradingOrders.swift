import Foundation

// Grading decisions (docs/WHOLE_GAME_EXPANSION_PLAN.md, section G): the grades post before the cards ship, an order can move
// to a faster tier before the grades post, and each order shows the next show and market call that it can reach.

extension Balance {
    /// Grades post at this share of the tier days.
    static let gradesPostShare = 0.7
    /// A rush costs the fee difference plus this share of the new fee.
    static var rushPremium: Double { HouseRules.value(.rushPremium) }
}

extension CardShow {
    var lastDay: Int { startDay + size.days - 1 }
}

/// An order that is still at a grader.
struct GradingOrder: Identifiable {
    /// The PSA bill or the ledger entry of the order.
    let id: UUID
    let company: GradingCompany
    let tier: String
    let daysLeft: Int
    let cards: [OwnedCard]

    var isReady: Bool { cards.allSatisfy { $0.gradesReady == true } }
}

struct RushOption: Identifiable, Hashable {
    let tier: GradingTier
    let cost: Double
    let days: Int
    var id: String { tier.name }
}

@MainActor
extension GameStore {
    // MARK: - Orders

    var gradingOrders: [GradingOrder] {
        var orders: [UUID: GradingOrder] = [:]
        for card in data.raw + data.slabs {
            guard case .atGrader(let company, let tier, let days, let id) = card.status else { continue }
            orders[id] = GradingOrder(id: id, company: company, tier: tier, daysLeft: days, cards: (orders[id]?.cards ?? []) + [card])
        }
        return orders.values.sorted { ($0.daysLeft, $0.id.uuidString) < ($1.daysLeft, $1.id.uuidString) }
    }

    func gradingOrder(_ id: UUID) -> GradingOrder? { gradingOrders.first { $0.id == id } }

    /// The days from the submit to the day the grades post.
    static func gradesPostDays(_ days: Int) -> Int { min(days, max(1, Int((Double(days) * Balance.gradesPostShare).rounded()))) }

    // MARK: - Grades post

    /// The card as it comes home: with its posted grade and no status. A resubmitted slab keeps its old grade when it does
    /// not take the new one.
    func postedCard(_ card: OwnedCard) -> OwnedCard {
        var out = card
        out.status = nil
        if let new = card.postedGrade, card.grade.map({ $0.accepts(new) }) ?? true { out.grade = new }
        return out
    }

    /// The grades of a card post. The grade rolls here one time, and the return day uses it. The card stays at the grader.
    /// Returns the lines for the report.
    func postGrade(_ card: inout OwnedCard, company: GradingCompany, tier: String, daysLeft: Int, ledgerID: UUID) -> [String] {
        guard card.gradesReady != true else { return [] }
        card.gradesReady = true
        card.gradesDay = data.day
        let back = daysLeft <= 1 ? "" : " It comes home on day \(data.day + daysLeft)."
        let name = card.print.name + (card.grade.map { " " + $0.label } ?? "")
        // A grader catches every fake. The fee stays paid (docs/14, Detection).
        if let fake = card.fake {
            card.fakeKnown = true
            return ["\(company.rawValue) flagged your \(name) as counterfeit (\(fake.label.lowercased())). No new grade, and the fee is not refunded.\(back)"]
        }
        let grade = Self.gradeResult(card.condition, company: company)
        card.postedGrade = grade
        let after = postedCard(card)
        if let old = card.grade, after.grade == old {
            let why = company == old.company ? "\(company.rawValue) kept the grade" : "\(company.rawValue) gave it a \(grade.label), so it does not cross over"
            return ["Your \(name): \(why).\(back)"]
        }
        var lines = ["\(company.rawValue) graded your \(name): \(grade.label), worth \(money(seenPrice(of: after))).\(back)"]
        // PSA upcharges a card that grades into more value than its level allows. It goes on the bill, which the player sees now.
        if data.gradingBills.contains(where: { $0.id == ledgerID }), let up = psaUpcharge(tier: tier, value: after.market) {
            addUpcharge(ledgerID, up.fee)
            card.gradeFee = (card.gradeFee ?? 0) + up.fee
            lines.append("PSA upcharged your \(card.print.name) \(grade.label) (\(money(seenPrice(of: after)))) from \(tier) to \(up.tier.name): \(money(up.fee)) more on the bill.")
        }
        noteGradesPosted(after, lines: lines)
        return lines
    }

    /// Clears the grading fields of a card that is home.
    func clearGrading(_ card: inout OwnedCard) {
        card.postedGrade = nil
        card.gradesReady = nil
        card.gradesDay = nil
        card.gradeDays = nil
    }

    // MARK: - Rush

    /// Why the order cannot move to a faster tier, or nil. The window closes when the grades post, for every order.
    func rushBlock(_ order: GradingOrder) -> String? {
        if order.cards.contains(where: { $0.gradesReady == true }) { return "The grades are in, so \(order.company.rawValue) takes no rush." }
        return rushOptions(order).isEmpty ? "No faster service fits this order." : nil
    }

    /// The faster tiers of the same company: the value cap covers each card, and the order comes back sooner.
    func rushOptions(_ order: GradingOrder) -> [RushOption] {
        guard !order.cards.contains(where: { $0.gradesReady == true }), let tiers = Balance.gradingTiers[order.company],
              let old = tiers.first(where: { $0.name == order.tier }) else { return [] }
        let total = max(order.daysLeft, order.cards.compactMap(\.gradeDays).max() ?? order.daysLeft)
        let share = Double(order.daysLeft) / Double(max(1, total))
        let top = order.cards.map(\.realMarket).max() ?? 0
        let count = Double(order.cards.count)
        return tiers.compactMap { tier in
            guard gradingDays(tier, order.company) < gradingDays(old, order.company), order.cards.count >= tier.minCards, (tier.maxValue ?? .infinity) >= top else { return nil }
            let days = max(1, Int((Double(gradingDays(tier, order.company)) * share).rounded()))
            guard days < order.daysLeft else { return nil }
            let fee = gradingFee(tier, order.company)
            let cost = max(0, (((fee - gradingFee(old, order.company)) + fee * Balance.rushPremium) * count * 100).rounded() / 100)
            return RushOption(tier: tier, cost: cost, days: days)
        }
    }

    /// Moves an order to a faster tier. PSA adds the cost to its bill. The other companies charge it now. Returns false
    /// when the order cannot move.
    @discardableResult
    func rushOrder(_ id: UUID, to tierName: String) -> Bool {
        guard let order = gradingOrder(id), rushBlock(order) == nil, let option = rushOptions(order).first(where: { $0.tier.name == tierName }) else { return false }
        if let i = data.gradingBills.firstIndex(where: { $0.id == id }) {
            data.gradingBills[i].amount += option.cost
            data.gradingBills[i].tier = tierName
            data.gradingBills[i].dueDay = data.day + option.days
        } else {
            guard canPay(option.cost, from: gradingAccount) else { return false }
            let restore = paying(from: gradingAccount)
            addLedger(-option.cost, .grading, "Rush to \(order.company.rawValue) \(tierName)")
            restore()
        }
        // The share of the wait that is over stays the same, so the grades post at 70% of the new tier days.
        let total = gradingDays(option.tier, order.company)
        let past = 1 - Double(order.daysLeft) / Double(max(1, order.cards.compactMap(\.gradeDays).max() ?? order.daysLeft))
        let post = min(option.days, max(1, Int((Double(total) * max(0, Balance.gradesPostShare - past)).rounded())))
        let gradesDay = data.day + post
        let each = option.cost / Double(order.cards.count)
        let ids = Set(order.cards.map(\.id))
        func move(_ card: OwnedCard) -> OwnedCard {
            var c = card
            c.status = .atGrader(company: order.company, tier: tierName, daysLeft: option.days, ledgerID: id)
            c.gradeFee = (c.gradeFee ?? 0) + each
            c.gradesDay = gradesDay
            c.gradeDays = max(total, option.days)
            return c
        }
        data.raw = data.raw.map { ids.contains($0.id) ? move($0) : $0 }
        data.slabs = data.slabs.map { ids.contains($0.id) ? move($0) : $0 }
        if let i = data.gradingBills.firstIndex(where: { $0.id == id }) { data.gradingBills[i].gradesDay = gradesDay }
        chargeChallengeGrading(order.cards.map(\.id), fee: each)
        log("Rushed \(order.cards.count) card\(order.cards.count == 1 ? "" : "s") at \(order.company.rawValue) to \(tierName): back in \(dayCount(option.days)), \(money(option.cost)) more\(order.company.billsOnReturn ? " on the bill" : "").",
            cash: order.company.billsOnReturn ? nil : -option.cost)
        save()
        return true
    }

    // MARK: - Deadlines

    /// The next show and the next open market call against the day an order comes home.
    func deadlineLines(back: Int) -> [String] {
        var lines: [String] = []
        let shows = data.shows.filter { $0.lastDay >= data.day }.sorted { $0.startDay < $1.startDay }
        func name(_ s: CardShow) -> String { "\(s.name) (\(s.size.rawValue.lowercased()))" }
        if let next = shows.first {
            if back <= next.lastDay {
                lines.append("Back day \(back + 1). \(name(next)) is day \(next.startDay + 1), so it is in time.")
            } else {
                let reach = shows.first { back <= $0.lastDay }
                lines.append("Back day \(back + 1). \(name(next)) is day \(next.startDay + 1), too early." + (reach.map { " The next one in reach is \(name($0)), day \($0.startDay + 1)." } ?? ""))
            }
        } else {
            lines.append("Back day \(back + 1). No show is on the calendar.")
        }
        if let call = data.marketCalls.calls.filter({ $0.result == nil && $0.day + $0.days >= back }).min(by: { $0.day + $0.days < $1.day + $1.days }) {
            lines.append("Your market call on \(call.name) ends on day \(call.day + call.days + 1), after the return.")
        }
        return lines
    }

    // MARK: - Show plans

    /// The shows that a posted card can reach.
    func plannableShows(_ card: OwnedCard) -> [CardShow] {
        guard case .atGrader(_, _, let days, _) = card.status, card.gradesReady == true, !card.isKnownFake, preListing(card.id) == nil else { return [] }
        return data.shows.filter { $0.lastDay >= data.day + days }.sorted { $0.startDay < $1.startDay }
    }

    /// Marks a posted card for a show. It is a reservation only: no listing starts. A pre-listed card cannot have a plan.
    @discardableResult
    func planShow(_ cardID: UUID, _ showID: UUID?) -> Bool {
        guard let card = card(cardID), preListing(cardID) == nil else { return false }
        if let showID, !plannableShows(card).contains(where: { $0.id == showID }) { return false }
        for i in data.raw.indices where data.raw[i].id == cardID { data.raw[i].showPlan = showID }
        for i in data.slabs.indices where data.slabs[i].id == cardID { data.slabs[i].showPlan = showID }
        save()
        return true
    }

    /// A plan ends with its show.
    func endShowPlans() {
        let open = Set(data.shows.filter { $0.lastDay >= data.day }.map(\.id))
        for i in data.raw.indices { if let id = data.raw[i].showPlan, !open.contains(id) { data.raw[i].showPlan = nil } }
        for i in data.slabs.indices { if let id = data.slabs[i].showPlan, !open.contains(id) { data.slabs[i].showPlan = nil } }
    }
}
