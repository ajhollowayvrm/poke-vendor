import Foundation

// The Pokédex challenge (docs/52-series-update.md). The player collects one card of each Pokémon in a goal (a region or
// the National Dex), with any card or only IR or better. Resources/pokedex.json comes from tools/pokedex/build_dex.py:
// the species, the Pokémon that each card name shows, and the sets that have a card of each Pokémon.

enum Pokedex {
    static let national = "National Dex"
    static let regions: [(name: String, range: ClosedRange<Int>)] = [
        ("Kanto", 1...151), ("Johto", 152...251), ("Hoenn", 252...386), ("Sinnoh", 387...493), ("Unova", 494...649),
        ("Kalos", 650...721), ("Alola", 722...809), ("Galar", 810...905), ("Paldea", 906...1025),
    ]
    /// The goals the player can pick: each region, then the National Dex.
    static var goals: [String] { regions.map(\.name) + [national] }

    /// The rarities that count as "IR or better". tools/pokedex/build_dex.py keeps the same list.
    static let irPlusRarities: Set<String> = [
        "Illustration rare", "Special illustration rare", "Hyper rare", "Mega Hyper Rare", "Secret Rare", "Shiny Ultra Rare",
    ]

    private struct Data {
        var names: [Int: String] = [:]
        var cards: [String: [Int]] = [:]
        /// For each Pokémon: the sets with any card of it, and the sets with an IR or better card of it.
        var sets: [Int: (any: [String], irPlus: [String])] = [:]
    }

    private static let data: Data = {
        var d = Data()
        guard let url = Bundle.main.url(forResource: "pokedex", withExtension: "json"),
              let raw = try? Foundation.Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: raw) as? [String: Any] else { return d }
        for row in json["species"] as? [[Any]] ?? [] {
            if let dex = row.first as? Int, let name = row.last as? String { d.names[dex] = name }
        }
        d.cards = json["cards"] as? [String: [Int]] ?? [:]
        for (key, value) in json["sets"] as? [String: [[String]]] ?? [:] {
            if let dex = Int(key), value.count == 2 { d.sets[dex] = (value[0], value[1]) }
        }
        return d
    }()

    static func name(_ dex: Int) -> String { data.names[dex] ?? "#\(dex)" }

    /// The Pokémon that a card shows. A TAG TEAM or a LEGEND shows two or three. A trainer or an energy shows none.
    static func dex(for cardName: String) -> [Int] { data.cards[cardName] ?? [] }

    static func range(_ goal: String) -> ClosedRange<Int> { regions.first { $0.name == goal }?.range ?? 1...1025 }

    /// The sets that have a card of the Pokémon under the rule.
    static func sets(for dex: Int, irPlus: Bool) -> [String] {
        guard let entry = data.sets[dex] else { return [] }
        return irPlus ? entry.irPlus : entry.any
    }

    /// The Pokémon of a goal that have a card of the rule in the game. With IR or better, some have none.
    static func goalDex(_ goal: String, irPlus: Bool) -> [Int] {
        range(goal).filter { !sets(for: $0, irPlus: irPlus).isEmpty }
    }

    /// True when the card counts under the rule.
    static func counts(rarity: String, irPlus: Bool) -> Bool { !irPlus || irPlusRarities.contains(rarity) }
}

@MainActor
extension GameStore {
    func startPokedex(goal: String, irPlus: Bool, schedule: SeriesSchedule = SeriesSchedule()) {
        guard seriesBlock(.pokedex) == nil, schedule.isValid, Pokedex.goals.contains(goal) else { return }
        let count = Pokedex.goalDex(goal, irPlus: irPlus).count
        var s = ShortSeries(format: .pokedex, name: "\(goal) Pokédex\(irPlus ? " (IR or better)" : ""): 0 of \(count)", startDay: data.day)
        s.dexGoal = goal
        s.dexIRPlus = irPlus
        s.dexGot = [:]
        s.dexNew = []
        s.schedule = schedule
        data.shorts.series.append(s)
        log("Started a series: the \(goal) Pokédex\(irPlus ? ", IR or better" : ""). \(count) Pokémon to get.")
        save()
    }

    func pokedexGoal(_ s: ShortSeries) -> [Int] { Pokedex.goalDex(s.dexGoal ?? Pokedex.national, irPlus: s.dexIRPlus == true) }

    /// A bigger, longer challenge reaches further and tires the creator more.
    func pokedexSizeFactor(_ s: ShortSeries) -> Double {
        let count = pokedexGoal(s).count
        let size = s.dexGoal == Pokedex.national ? 1.5 : count >= 100 ? 1.1 : 1.0
        return size * (s.dexIRPlus == true ? 1.2 : 1)
    }

    /// Records the Pokémon of the cards that came in since the challenge started. A card that the player sells later
    /// still counts. A pulled card is recorded as pulled. Runs at End Day, at each episode, and after each pack.
    func registerPokedex() {
        guard let i = data.shorts.series.firstIndex(where: { $0.format == .pokedex }) else { return }
        let s = data.shorts.series[i]
        let goal = Set(pokedexGoal(s))
        let irPlus = s.dexIRPlus == true
        var got = s.dexGot ?? [:]
        var new = s.dexNew ?? []
        for card in (data.raw + data.slabs) where card.acquiredDay >= s.startDay && Pokedex.counts(rarity: card.print.rarity, irPlus: irPlus) {
            for dex in Pokedex.dex(for: card.print.name) where goal.contains(dex) {
                let pulled = card.paid == nil
                // A pull replaces a bought card of the same Pokémon: the episode is stronger with a pull.
                if got[dex] == nil {
                    got[dex] = pulled
                    new.append(dex)
                } else if pulled, got[dex] == false {
                    got[dex] = true
                }
            }
        }
        guard got != (s.dexGot ?? [:]) || new != (s.dexNew ?? []) else { return }
        data.shorts.series[i].dexGot = got
        data.shorts.series[i].dexNew = new
    }

    func pokedexFinaleReady(_ s: ShortSeries) -> Bool {
        let goal = pokedexGoal(s)
        return !goal.isEmpty && (s.dexGot ?? [:]).count >= goal.count
    }

    /// Posts the Pokédex episode. A new pulled Pokémon makes a better episode than a bought one, and so does a goal that
    /// is close to complete. The complete goal is the finale: a long video, and the series ends.
    @discardableResult
    func postPokedexEpisode(sponsored: Bool = false) -> SocialPost? {
        registerPokedex()
        guard let s = series(.pokedex), let si = data.shorts.series.firstIndex(where: { $0.id == s.id }) else { return nil }
        let finale = pokedexFinaleReady(s)
        guard shortBlock(s, long: finale) == nil else { return nil }
        let goal = pokedexGoal(s)
        let got = s.dexGot ?? [:]
        let new = s.dexNew ?? []
        let pulled = new.filter { got[$0] == true }
        let bought = new.count - pulled.count
        let share = goal.isEmpty ? 0 : Double(got.count) / Double(goal.count)
        var quality = 0.5 + min(1.0, Double(pulled.count) * 0.2 + Double(bought) * 0.1) + share * 0.4
        if finale { quality += 1.0 }
        let day = data.day - s.startDay + 1
        let title = "\(s.dexGoal ?? Pokedex.national) Pokédex\(s.dexIRPlus == true ? " (IR or better)" : "")"
        let names = new.prefix(3).map { "\(Pokedex.name($0)) \(got[$0] == true ? "pulled" : "bought")" }.joined(separator: ", ")
        let detail = new.isEmpty ? ", no new Pokémon" : ", +\(new.count) (\(names)\(new.count > 3 ? ", and more" : ""))"
        let subject = finale ? "\(title): complete, \(goal.count) of \(goal.count)" : "\(title), day \(day): \(got.count) of \(goal.count)\(detail)"
        let post = postShort(seriesID: s.id, subject: subject, quality: quality, long: finale, finale: finale, sponsored: sponsored)
        guard post != nil else { return nil }
        data.shorts.series[si].dexNew = []
        if finale {
            data.shorts.series.removeAll { $0.id == s.id }
            log("The \(title) is complete: \(goal.count) Pokémon.")
        }
        save()
        return post
    }
}
