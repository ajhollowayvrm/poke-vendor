import Foundation

// Customers as people (docs/WHOLE_GAME_EXPANSION_PLAN.md, section D): each type of visitor haggles in its own way, a regular
// remembers how the player treated them, and a stranger from a good deal can come back.

/// How one type of visitor haggles.
struct VisitorStyle: Hashable {
    /// The counters outside the fair band that a buyer takes before they walk.
    let patience: Int
    /// The first offer, as a share of the most they pay.
    let opening: ClosedRange<Double>
    /// How far each counter moves them toward their limit.
    let concession: ClosedRange<Double>
}

extension Balance {
    static func visitorStyle(_ type: VisitorType) -> VisitorStyle {
        switch type {
        case .flipper: VisitorStyle(patience: 1, opening: 0.65...0.75, concession: 0.3...0.5)
        case .kid: VisitorStyle(patience: 2, opening: 0.85...0.95, concession: 0.7...0.9)
        case .gradeHunter: VisitorStyle(patience: 2, opening: 0.72...0.85, concession: 0.5...0.7)
        case .vintageFan: VisitorStyle(patience: 3, opening: 0.80...0.90, concession: 0.5...0.8)
        case .sealedCollector: VisitorStyle(patience: 2, opening: 0.75...0.88, concession: 0.5...0.8)
        case .player: VisitorStyle(patience: 2, opening: 0.80...0.92, concession: 0.6...0.9)
        case .collector, .trader, .closetCleaner, .dealer: VisitorStyle(patience: 2, opening: 0.72...0.90, concession: 0.5...0.9)
        }
    }

    /// A contact keeps this many treatment events.
    static let treatmentKept = 3
    /// A stranger from a generous deal or a good scene comes back with this chance, after this many days.
    static let strangerReturnChance = 0.20
    static let strangerReturnDays = 7...21
    /// A stranger who does not find the player by this many days after their return day is gone.
    static let strangerReturnGrace = 14
    /// A sale by the staff to a contact gives a good treatment event with this chance.
    static let staffTreatmentChance = 0.25
    /// The same with a talker or an expert on the floor.
    static let staffTreatmentTag = 0.40
}

/// How the player treated a contact, one time.
struct Treatment: Codable, Hashable, Identifiable {
    enum Kind: String, Codable, CaseIterable {
        case lowball, generous, kept, nothing, lockedDoor

        var isGood: Bool { self == .generous || self == .kept }
        var icon: String { isGood ? "hand.thumbsup" : "hand.thumbsdown" }

        /// The first line of the next visit.
        var line: String {
            switch self {
            case .lowball: "Last time you offered me next to nothing. Let's see today."
            case .generous: "You treated me right last time, so I came back."
            case .kept: "Thanks again for keeping that one for me."
            case .nothing: "You had nothing for me last time. I'll look again."
            case .lockedDoor: "I came by the other day and the door was locked."
            }
        }

        var label: String {
            switch self {
            case .lowball: "You gave them a low offer"
            case .generous: "You gave them a generous deal"
            case .kept: "You kept an item for them"
            case .nothing: "You had nothing for them"
            case .lockedDoor: "They found your door locked"
            }
        }
    }

    var id = UUID()
    let kind: Kind
    let day: Int
    /// The contact spoke about it on a visit. It moves one visit only.
    var told = false
}

/// A stranger who comes back under the same name.
struct ReturningStranger: Codable, Hashable {
    let name: String
    let dueDay: Int
}

@MainActor
extension GameStore {
    // MARK: - Treatment memory

    /// Newest first.
    func treatment(_ id: String?) -> [Treatment] { contact(id)?.treatment ?? [] }

    func addTreatment(_ id: String?, _ kind: Treatment.Kind) {
        guard let id, let i = data.contacts.firstIndex(where: { $0.id == id }) else { return }
        let new = Treatment(kind: kind, day: data.day)
        data.contacts[i].treatment = Array(([new] + (data.contacts[i].treatment ?? [])).prefix(Balance.treatmentKept))
    }

    /// The newest event, when the contact did not speak about it yet. It counts as told after this.
    func tellTreatment(_ id: String) -> Treatment.Kind? {
        guard let i = data.contacts.firstIndex(where: { $0.id == id }), let newest = data.contacts[i].treatment?.first, !newest.told else { return nil }
        data.contacts[i].treatment?[0].told = true
        return newest.kind
    }

    /// The staff sold something to a contact while the player was out.
    func noteStaffSale(to id: String) {
        guard let s = data.cardStore, s.counterDay != data.day, !floorStaffToday.isEmpty,
              Double.random(in: 0..<1) < (floorStaffToday.contains { $0.tag == .talker || $0.tag == .expert } ? Balance.staffTreatmentTag : Balance.staffTreatmentChance) else { return }
        addTreatment(id, .generous)
    }

    // MARK: - Strangers who return

    /// A stranger had a generous deal or a good scene. The first time, they can come back later. The second time, they
    /// become a contact.
    func noteGoodStranger(name: String, returned: Bool, kind: ContactKind, interest: Interest?) {
        if returned {
            _ = promote(name: name, kind: kind, interest: interest, points: 12)
            return
        }
        guard !data.returning.contains(where: { $0.name == name }), !data.contacts.contains(where: { $0.name == name }),
              Double.random(in: 0..<1) < Balance.strangerReturnChance else { return }
        let due = data.day + Int.random(in: Balance.strangerReturnDays)
        data.returning.append(ReturningStranger(name: name, dueDay: due))
    }

    /// The name of a stranger who comes back today. They leave the list.
    func takeReturningStranger() -> String? {
        let today = data.day
        let known = Set(data.contacts.map(\.name))
        data.returning.removeAll { $0.dueDay + Balance.strangerReturnGrace < today || known.contains($0.name) }
        guard let i = data.returning.firstIndex(where: { $0.dueDay <= today }) else { return nil }
        return data.returning.remove(at: i).name
    }
}

@MainActor
extension ShowSession {
    /// The newest treatment event sets the first line of a regular, and moves their patience by 1.
    func applyTreatment(_ v: inout Visitor, _ id: String) {
        guard let kind = store.tellTreatment(id) else { return }
        v.line = kind.line + " " + v.line
        v.patience = max(0, v.patience + (kind.isGood ? 1 : -1))
    }

    /// A stranger from an earlier good deal takes the place of a new stranger.
    func bringBackStranger(_ v: inout Visitor) {
        guard v.contactID == nil, v.event == nil, let name = store.takeReturningStranger() else { return }
        v.name = name
        v.returned = true
        store.noteReturnVisit()
        v.line = "Hi again. " + v.line
    }

    /// A generous deal, or a scene that raised the loyalty: a contact remembers it, and a stranger can come back.
    func noteGoodTreatment(_ v: Visitor) {
        if let id = v.contactID {
            store.addTreatment(id, .generous)
        } else {
            let slug = v.item?.setSlug ?? v.goods.flatMap(goodsSlug)
            let kind: ContactKind = v.intent == .buy ? .buyer : v.intent == .trade ? .trader : .collector
            store.noteGoodStranger(name: v.name, returned: v.returned == true, kind: kind, interest: slug.map { .set($0) })
        }
    }
}
