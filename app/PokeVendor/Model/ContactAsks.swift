import Foundation

// Contacts expansion, phase 3: ask a contact to find a card (docs/62-contacts.md, part 1b).

/// How well a card matches a contact. The player never sees it: reading the contact is the skill.
enum AskFit: String, Codable {
    case specialty, interest, off
}

/// Where a request came from, and which one it is.
enum AskSource: Codable, Hashable {
    /// A `lookingFor` message.
    case message(UUID)
    /// A special order at the store counter.
    case order(UUID)
}

/// A card that someone asked the player for, and the last day that it still helps.
struct AskRequest: Hashable, Identifiable {
    var id: AskSource { source }
    let print: CardPrint
    let slug: String
    let source: AskSource
    /// The last day that the request is open. The answer can come after it. That is part of the skill.
    let deadline: Int
}

/// One ask. The result is rolled when the player sends it, and stays hidden until `answerDay`.
struct ContactAsk: Codable, Identifiable, Hashable {
    var id = UUID()
    let contactID: String
    let print: CardPrint
    let slug: String
    let source: AskSource
    let sentDay: Int
    let answerDay: Int
    let fit: AskFit
    let found: Bool
    var resolved = false
    /// The day that the player bought the card that the contact found. Nil until then.
    var boughtDay: Int?
    /// True when the player spent an owed favor: a poor fit costs nothing.
    var noPenalty: Bool?
}

extension Contact {
    /// The fit of a card with this contact: the specialty, then the interests, then off.
    func fit(print: CardPrint, slug: String) -> AskFit {
        let vintage = Balance.vintageSets.contains(slug) || Balance.olderSets.contains(slug)
        let inSpecialty: Bool = switch specialtyValue {
        case .vintage: vintage
        case .modern: !vintage
        case .sealed: false
        case .graded: (print.market ?? 0) >= Balance.askGradedMarket
        }
        if inSpecialty { return .specialty }
        let goods = VendorGoods.single(print, slug: slug, condition: .packFresh(print))
        return interests.contains { $0.matches(goods) } ? .interest : .off
    }
}

extension GameStore {
    var asks: [ContactAsk] { data.asks }

    /// The open ask for a request, if the player already sent one.
    func pendingAsk(for source: AskSource) -> ContactAsk? {
        data.asks.first { $0.source == source && !$0.resolved }
    }

    /// False when an ask for the request is open, or one already found the card. The player asks once for a find.
    func canAsk(_ source: AskSource) -> Bool {
        !data.asks.contains { $0.source == source && (!$0.resolved || $0.found) }
    }

    /// Every ask for a request, newest first.
    func asks(for source: AskSource) -> [ContactAsk] {
        data.asks.filter { $0.source == source }.reversed()
    }

    /// The contacts the player can ask: the people in the book.
    var askableContacts: [Contact] { bookContacts.filter { !$0.kind.isSupplier } }

    func chance(fit: AskFit, level: StandingLevel) -> Double {
        let above = Double(max(0, level.rank - StandingLevel.familiar.rank))
        switch fit {
        case .specialty: return Balance.askSpecialtyChance + Balance.askSpecialtyStep * above
        case .interest: return Balance.askInterestChance + Balance.askInterestStep * above
        case .off: return Balance.askOffChance
        }
    }

    private func answerDays(_ fit: AskFit) -> ClosedRange<Int> {
        switch fit {
        case .specialty: Balance.askSpecialtyDays
        case .interest: Balance.askInterestDays
        case .off: Balance.askOffDays
        }
    }

    /// Asks a book contact to find the card of a request. Returns a line for the player, or nil when it could not start.
    @discardableResult
    func askContact(_ id: String, for request: AskRequest, useOwed: Bool = false) -> String? {
        guard let c = contact(id), c.inBook, !c.kind.isSupplier, canAsk(request.source) else { return nil }
        let fit = c.fit(print: request.print, slug: request.slug)
        let found = Double.random(in: 0..<1) < chance(fit: fit, level: level(id))
        let days = Int.random(in: answerDays(fit))
        // Each ask after the second to the same contact in 7 days costs 1, for any fit.
        let recent = data.asks.filter { $0.contactID == id && data.day - $0.sentDay < 7 }.count
        var ask = ContactAsk(contactID: id, print: request.print, slug: request.slug, source: request.source,
                             sentDay: data.day, answerDay: data.day + days, fit: fit, found: found)
        // The owed favor covers a poor choice. It is spent only when the fit is off.
        if useOwed, fit == .off, spendOwedFavor(id) { ask.noPenalty = true }
        data.asks.append(ask)
        var line = "You asked \(c.name) to find a \(request.print.name)."
        if recent >= Balance.askFreePerWeek {
            addPoints(id, -1)
            line += " \(c.name) is tired of your asks."
        }
        log(line)
        save()
        Haptics.tap(.light)
        return line
    }

    /// Answers the asks that are due. A contact that found the card sends a message with a price. An off-fit ask costs
    /// the relationship, because the contact says it was a poor choice. Runs at End Day.
    func asksEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        for i in data.asks.indices where !data.asks[i].resolved && data.asks[i].answerDay <= today {
            let ask = data.asks[i]
            data.asks[i].resolved = true
            guard let c = contact(ask.contactID) else { continue }
            let name = ask.print.name
            if ask.fit == .off {
                let free = ask.noPenalty == true
                if !free { addPoints(c.id, -Balance.askOffPenalty) }
                if !ask.found {
                    lines.append("\(c.name): \"Why would I have a \(name)? I only do \(c.specialtyValue.label.lowercased()).\" \(free ? "They owed you, so it costs nothing." : "That was a poor choice to ask.")")
                    if !free { Haptics.loss() }
                    continue
                }
            }
            guard ask.found else {
                lines.append("\(c.name) had no luck finding a \(name).")
                continue
            }
            let bonus = StandingLevel(points: points(of: c)).priceBonus
            // The market of the card print, so the price does not depend on a random condition.
            let market = ask.print.market ?? 0
            let price = ShowSession.round(market * (1 - bonus))
            var m = DirectMessage(kind: .offersCard, sender: c.name, day: today, expiresDay: today + Balance.askOfferDays,
                                  text: "I found a \(name) from \(SetLibrary.set(ask.slug).name). \(money(price)) shipped. It is yours if you want it.",
                                  price: price, limit: price, print: ask.print, slug: ask.slug)
            m.contactID = c.id
            m.askID = ask.id
            data.messages.append(m)
            lines.append("\(c.name) found a \(name) for you. See Messages.")
            Haptics.celebrate()
        }
        data.asks.removeAll { $0.resolved && today - $0.answerDay > Balance.askKeepDays }
        return lines
    }

    /// The player bought what the contact found. A specialty find raises the relationship, and any buy counts as a deal.
    func askBought(_ id: UUID?) {
        guard let id, let a = data.asks.firstIndex(where: { $0.id == id }), data.asks[a].boughtDay == nil else { return }
        data.asks[a].boughtDay = data.day
        let ask = data.asks[a]
        guard let k = data.contacts.firstIndex(where: { $0.id == ask.contactID }) else { return }
        data.contacts[k].deals += 1
        data.contacts[k].lastDealDay = data.day
        data.contacts[k].memory.insert("\(ask.print.name), found for you, day \(data.day + 1)", at: 0)
        data.contacts[k].memory = Array(data.contacts[k].memory.prefix(3))
        if ask.fit == .specialty { addPoints(ask.contactID, 1) }
    }
}

extension Balance {
    static let askSpecialtyChance = 0.5
    static let askSpecialtyStep = 0.1
    static let askInterestChance = 0.25
    static let askInterestStep = 0.05
    static let askOffChance = 0.05
    static let askSpecialtyDays = 1...3
    static let askInterestDays = 2...5
    static let askOffDays = 3...6
    static let askOffPenalty = 3
    /// Asks to one contact in 7 days before each more ask costs 1.
    static let askFreePerWeek = 2
    /// Days that the contact's offer waits in Messages.
    static let askOfferDays = 4
    static let askKeepDays = 14
    /// A card at this market or higher is a graded contact's specialty.
    static let askGradedMarket = 100.0
}
