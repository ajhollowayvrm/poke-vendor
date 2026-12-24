import Foundation

// The weekly rhythm (docs/WHOLE_GAME_EXPANSION_PLAN.md, section F): what each day is for, and the scenes that fit a weekday,
// a season, and the state of the player's world.

extension Balance {
    /// The identity of each weekday, Monday first.
    static let dayNames = ["Stock day", "Auction night", "Trade night", "Locals night", "Tournament and payday", "Market day", "Slow day"]
    /// The scenes that a weekday brings more often. 1 is the usual weight.
    static let weekdayScenes: [Int: [DailySceneKind: Double]] = [
        0: [.wrongTag: 2, .wrongPackage: 2, .coworkerCheck: 2],
        1: [.typoListing: 2, .priceBet: 2],
        2: [.kidTrade: 2, .extraCard: 2],
        3: [.library: 2, .oldFriend: 2, .whichFirst: 2, .regularWrites: 2],
        4: [.lineSpot: 2, .raffle: 2],
        5: [.lemonade: 3, .kidTrade: 3, .exBinder: 2, .twoPiles: 2, .giftAdvice: 2],
        6: [.shoebox: 2, .attic: 2, .curbBoxes: 2],
    ]
    /// The kid scenes of the counter come more often on Saturday, and the locals on Thursday. A tournament rush happens on
    /// Friday only.
    static let weekdayCounter: [Int: [CounterScene: Double]] = [
        3: [.loyalDeal: 3, .twoItems: 2],
        5: [.parentKid: 3, .newPlayer: 2, .lineForms: 2],
    ]
    static let tournamentWeekday = 4
    /// A scene that reads the player's world comes this much more often while its context is true.
    static let reactiveWeight = 3.0
}

@MainActor
extension GameStore {
    /// A random order in which a heavier entry tends to come first. An entry of weight 0 is out.
    static func weighted<T>(_ list: [T], _ weight: (T) -> Double) -> [T] {
        list.compactMap { item -> (T, Double)? in
            let w = weight(item)
            return w > 0 ? (item, pow(Double.random(in: 0.0001..<1), 1 / w)) : nil
        }
        .sorted { $0.1 > $1.1 }.map(\.0)
    }

    /// The season moves a weight from 1 at its edge to its own size at its center.
    private func seasonWeight(_ size: (SeasonDef) -> Double?, day: Int) -> Double {
        let week = PriceCycle.weekOfYear(day: day)
        return Balance.seasons.reduce(1) { out, s in out * (1 + ((size(s) ?? 1) - 1) * s.strength(week: week)) }
    }

    func sceneWeight(_ kind: DailySceneKind, day: Int) -> Double {
        (Balance.weekdayScenes[day % 7]?[kind] ?? 1) * seasonWeight({ $0.scenes[kind] }, day: day) * (kind.context == nil ? 1 : Balance.reactiveWeight)
    }

    func sceneWeight(_ scene: CounterScene) -> Double {
        if scene == .tournamentRush, weekday != Balance.tournamentWeekday { return 0 }
        return (Balance.weekdayCounter[weekday]?[scene] ?? 1) * seasonWeight({ $0.counter[scene] }, day: data.day)
    }

    // MARK: - The day header

    /// The landmarks of a day: the meets, the shows, the season, and the store. Not the deliveries and the bills.
    private func landmarks(day: Int) -> [String] {
        var out: [String] = []
        // An open store is a row of each day, so it is not a landmark. Its events are.
        for e in calendarEntries(day: day) where e.kind != .store || e.title != data.cardStore?.name {
            switch e.kind {
            case .show, .meet, .league, .season, .paycheck, .store, .sale: if !out.contains(e.title) { out.append(e.title) }
            default: break
            }
        }
        return out
    }

    /// The line of the hub: what today is for, and what tomorrow has.
    var dayHeaderLine: (name: String, today: String, tomorrow: String) {
        func text(_ day: Int) -> String {
            let list = landmarks(day: day)
            return list.isEmpty ? "nothing on the calendar" : list.prefix(3).joined(separator: ", ") + (list.count > 3 ? " and \(list.count - 3) more" : "")
        }
        return (Balance.dayNames[weekday], text(data.day), text(data.day + 1))
    }
}
