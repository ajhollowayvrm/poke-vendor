import Foundation

// Rumors about a crowd, and trade bait (docs/28-messages-and-encounters.md, Rumors; docs/29-packing-and-crowds.md, Trade bait).

extension Balance {
    /// The chance that a rumor comes for an event 1 to 2 days ahead. Notoriety adds a step for each level, up to the cap.
    static let rumorChance = 0.25
    static let rumorNotorietyStep = 0.03
    static let rumorMaxChance = 0.5
    /// The share of rumors that are true.
    static let rumorTrueShare = 0.75
    /// A true rumor multiplies the weight of one visitor type at its event.
    static let rumorBoost = 1.6
    /// A trader picks an item that matches the venue's want this many times as often, and gives this much more value for it.
    static let baitWeight = 3.0
    static let baitValueFactor = 1.1
}

/// What the traders at a venue want on one day: an era, a set, or a Pokémon.
struct TradeWant: Hashable, Codable {
    enum Kind: String, Codable { case era, set, pokemon }

    let kind: Kind
    /// An era key (`vintage`, `older`, or `modern`), a set slug, or a Pokémon name.
    let value: String

    static let eras = ["vintage", "older", "modern"]
    static let pokemon = ["Charizard", "Pikachu", "Mewtwo", "Eevee", "Gengar", "Blastoise", "Venusaur", "Lugia", "Umbreon", "Mew",
                          "Gyarados", "Dragonite", "Snorlax", "Rayquaza"]

    /// What a trader says in the setup screen and on the show card.
    var label: String {
        switch kind {
        case .era:
            switch value {
            case "vintage": "vintage cards and sealed (Wizards of the Coast era)"
            case "older": "older cards and sealed (EX to Sword & Shield)"
            default: "new cards and sealed (Scarlet & Violet and Mega Evolution)"
            }
        case .set: "cards and sealed from \(SetLibrary.info(value)?.name ?? value)"
        case .pokemon: "\(value) cards"
        }
    }

    func matches(_ item: ShowItem) -> Bool {
        switch kind {
        case .era:
            guard let era = SetLibrary.info(item.setSlug)?.era else { return false }
            switch value {
            case "vintage": return Balance.vintageEras.contains(era)
            case "older": return Balance.olderEras.contains(era)
            default: return Balance.modernEras.contains(era)
            }
        case .set: return item.setSlug == value
        case .pokemon:
            // A whole word: "Mew" does not match "Mewtwo".
            let word = "\\b" + NSRegularExpression.escapedPattern(for: value) + "\\b"
            return item.kind == .card && item.name.range(of: word, options: [.regularExpression, .caseInsensitive]) != nil
        }
    }

    /// A hash that stays the same between launches. `String.hashValue` does not.
    private static func stableHash(_ text: String) -> UInt64 {
        text.unicodeScalars.reduce(5381) { $0 &* 33 &+ UInt64($1.value) }
    }

    /// The want of a venue on a day. The same venue and day always give the same want.
    static func today(venue: String, day: Int) -> TradeWant {
        var rng = SeededRandom(seed: stableHash(venue) &* 2_654_435_761 &+ UInt64(max(0, day)) &* 40_503 &+ 17)
        _ = rng.next()
        func index(_ count: Int) -> Int { min(count - 1, Int(rng.next() * CGFloat(count))) }
        let roll = rng.next()
        if roll < 0.3 { return TradeWant(kind: .era, value: eras[index(eras.count)]) }
        if roll < 0.65 {
            let sets = Balance.showSets
            return TradeWant(kind: .set, value: sets.isEmpty ? "" : sets[index(sets.count)])
        }
        return TradeWant(kind: .pokemon, value: pokemon[index(pokemon.count)])
    }
}

extension VisitorType {
    /// The crowd in a rumor: "a lot of ..."
    var rumorWords: String {
        switch self {
        case .collector: "collectors"
        case .flipper: "flippers"
        case .kid: "families with kids"
        case .gradeHunter: "grading hunters"
        case .vintageFan: "vintage collectors"
        case .sealedCollector: "sealed collectors"
        case .player: "players"
        default: "buyers"
        }
    }
}

/// An event that a rumor can be about.
struct RumorEvent: Hashable {
    let key: String
    let day: Int
    /// "the Riverside Card Show", or "the trade night".
    let name: String
    let crowd: Crowd
}

@MainActor
extension GameStore {
    static func showKey(_ show: CardShow) -> String { "show:\(show.id.uuidString)" }
    static func meetKey(_ kind: MeetKind, day: Int) -> String { "meet:\(kind.rawValue):\(day)" }

    /// The shows and the meets in the next 2 days that the player can go to. Today is not in the list.
    func rumorEvents() -> [RumorEvent] {
        let today = data.day
        var events: [RumorEvent] = []
        for day in (today + 1)...(today + 2) {
            for show in data.shows where show.startDay == day {
                events.append(RumorEvent(key: Self.showKey(show), day: day, name: "the \(show.name)",
                                         crowd: show.size == .regional ? .regionalShow : .localShow))
            }
            for kind in MeetKind.allCases where kind.weekday == day % 7 && meetUnlocked(kind) && kind != .cardAuction && !kind.browseOnly {
                events.append(RumorEvent(key: Self.meetKey(kind, day: day), day: day, name: "the \(kind.label.lowercased())", crowd: kind.crowd))
            }
        }
        return events
    }

    /// One rumor about an event. 75% are true, unless `isTrue` says otherwise.
    func makeRumor(_ event: RumorEvent, isTrue truth: Bool? = nil, type forcedType: VisitorType? = nil) -> DirectMessage? {
        guard let type = forcedType ?? event.crowd.weights.map(\.0).randomElement() else { return nil }
        let names = ["Marcus", "Jen", "Tyler", "Priya", "Dev", "Sam", "Alyssa", "Chris", "Nate", "Olivia", "Kai", "Mia"]
        let sender = "@" + (names.randomElement() ?? "collector").lowercased() + String(Int.random(in: 10...99))
        let weekday = Self.weekdays[event.day % 7]
        var m = DirectMessage(kind: .rumor, sender: sender, day: data.day, expiresDay: event.day,
                              text: "Heard \(event.name) on \(weekday) will have a lot of \(type.rumorWords).", price: 0, limit: 0)
        m.eventDay = event.day
        m.venueKey = event.key
        m.visitorType = type
        m.isTrue = truth ?? (Double.random(in: 0..<1) < Balance.rumorTrueShare)
        return m
    }

    /// New rumors at End Day: each event 1 to 2 days ahead gets one with a chance that notoriety raises.
    func rumorsEndDay() -> [String] {
        let chance = min(Balance.rumorMaxChance, Balance.rumorChance + Balance.rumorNotorietyStep * Double(notoriety))
        var made = 0
        for event in rumorEvents() where !data.messages.contains(where: { $0.venueKey == event.key }) {
            guard Double.random(in: 0..<1) < chance, let m = makeRumor(event) else { continue }
            data.messages.append(m)
            made += 1
        }
        guard made > 0 else { return [] }
        return [made == 1 ? "You heard a rumor about a crowd." : "You heard \(made) rumors about crowds."]
    }

    /// The visitor type that a true rumor lifts at this event. Nil: no true rumor.
    func rumorType(forKey key: String) -> VisitorType? {
        data.messages.first { $0.kind == .rumor && $0.venueKey == key && $0.isTrue == true }?.visitorType
    }
}
