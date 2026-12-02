import Foundation

// The Pokédex challenge (docs/52-series-update.md). The player collects one card of each Pokémon in a goal (a region or
// the National Dex), with any card or only IR or better. Resources/pokedex.json comes from tools/pokedex/build_dex.py:
// the IR or better rarities, the species, the Pokémon that each card name shows, and the sets that have a card of each
// Pokémon.

enum Pokedex {
    static let national = "National Dex"
    static let regions: [(name: String, range: ClosedRange<Int>)] = [
        ("Kanto", 1...151), ("Johto", 152...251), ("Hoenn", 252...386), ("Sinnoh", 387...493), ("Unova", 494...649),
        ("Kalos", 650...721), ("Alola", 722...809), ("Galar", 810...905), ("Paldea", 906...1025),
    ]
    /// The goals the player can pick: each region, then the National Dex.
    static let goals: [String] = regions.map(\.name) + [national]

    private struct SetLists: Decodable {
        let any: [String]
        let irPlus: [String]
    }

    /// The shape of Resources/pokedex.json.
    private struct Table: Decodable {
        var irPlus: [String] = []
        var species: [String: String] = [:]
        var cards: [String: [Int]] = [:]
        var sets: [String: SetLists] = [:]
    }

    private static let table: Table = {
        guard let url = Bundle.main.url(forResource: "pokedex", withExtension: "json"),
              let raw = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(Table.self, from: raw) else { return Table() }
        return decoded
    }()

    /// The rarities that count as "IR or better". The data file holds the one list.
    static let irPlusRarities = Set(table.irPlus)

    /// The Pokémon of each goal that have a card of the rule in the game, read one time. With IR or better, some have
    /// none. The key is "goal|irPlus".
    private static let goalTable: [String: [Int]] = {
        var out: [String: [Int]] = [:]
        for goal in goals {
            for irPlus in [false, true] {
                out["\(goal)|\(irPlus)"] = range(goal).filter { !sets(for: $0, irPlus: irPlus).isEmpty }
            }
        }
        return out
    }()

    static func name(_ dex: Int) -> String { table.species[String(dex)] ?? "#\(dex)" }

    /// The Pokémon that a card shows. A TAG TEAM or a LEGEND shows two or three. A trainer or an energy shows none.
    static func dex(for cardName: String) -> [Int] { table.cards[cardName] ?? [] }

    static func range(_ goal: String) -> ClosedRange<Int> { regions.first { $0.name == goal }?.range ?? 1...1025 }

    /// The sets that have a card of the Pokémon under the rule.
    static func sets(for dex: Int, irPlus: Bool) -> [String] {
        guard let entry = table.sets[String(dex)] else { return [] }
        return irPlus ? entry.irPlus : entry.any
    }

    static func goalDex(_ goal: String, irPlus: Bool) -> [Int] { goalTable["\(goal)|\(irPlus)"] ?? [] }

    /// True when a card of this rarity counts under the rule.
    static func counts(rarity: String, irPlus: Bool) -> Bool { !irPlus || irPlusRarities.contains(rarity) }

    static func title(goal: String, irPlus: Bool) -> String { "\(goal) Pokédex\(irPlus ? " (IR or better)" : "")" }
}

@MainActor
extension GameStore {
    func startPokedex(goal: String, irPlus: Bool, schedule: SeriesSchedule = SeriesSchedule()) {
        guard Pokedex.goals.contains(goal) else { return }
        var s = ShortSeries(format: .pokedex, name: Pokedex.title(goal: goal, irPlus: irPlus), startDay: data.day)
        s.dexGoal = goal
        s.dexIRPlus = irPlus
        beginSeries(s, schedule: schedule, log: "Started a series: the \(s.name). \(Pokedex.goalDex(goal, irPlus: irPlus).count) Pokémon to get.")
    }

    func pokedexGoal(_ s: ShortSeries) -> [Int] { Pokedex.goalDex(s.dexGoal ?? Pokedex.national, irPlus: s.dexIRPlus == true) }

    /// A bigger, longer challenge reaches further and tires the creator more. The size comes from the region, not from
    /// the Pokémon that the rule leaves in it.
    func pokedexSizeFactor(_ s: ShortSeries) -> Double {
        let goal = s.dexGoal ?? Pokedex.national
        let regionSize = Pokedex.range(goal).count
        let size = goal == Pokedex.national ? 1.5 : regionSize >= 100 ? 1.1 : 1.0
        return size * (s.dexIRPlus == true ? 1.2 : 1)
    }

    /// Records the Pokémon of the cards that came in since the challenge started: raw cards, slabs, and the bulk of each
    /// rip (pulled) and bought bulk (bought). A card that the player sells later still counts. Runs after each pack (once
    /// for a Hits only rip), before each sale, at each episode, and at End Day.
    func registerPokedex() {
        guard let i = data.shorts.series.firstIndex(where: { $0.format == .pokedex }) else { return }
        let s = data.shorts.series[i]
        let goal = Set(pokedexGoal(s))
        let irPlus = s.dexIRPlus == true
        var got = s.dexGot ?? [:]
        var new = s.dexNew ?? []
        func note(_ print: CardPrint, pulled: Bool) {
            guard Pokedex.counts(rarity: print.rarity, irPlus: irPlus) else { return }
            for dex in Pokedex.dex(for: print.name) where goal.contains(dex) {
                if got[dex] == nil {
                    got[dex] = pulled
                    new.append(dex)
                } else if pulled, got[dex] == false {
                    // A pull replaces a bought card of the same Pokémon: the episode is stronger with a pull.
                    got[dex] = true
                }
            }
        }
        for card in data.raw + data.slabs where card.acquiredDay >= s.startDay { note(card.print, pulled: card.paid == nil) }
        for group in data.bulk where group.day >= s.startDay {
            let pulled = group.pulled ?? !group.moved
            for print in group.cards { note(print, pulled: pulled) }
        }
        guard got != (s.dexGot ?? [:]) || new != (s.dexNew ?? []) else { return }
        data.shorts.series[i].dexGot = got
        data.shorts.series[i].dexNew = new
    }

    func pokedexFinaleReady(_ s: ShortSeries, goalCount: Int? = nil) -> Bool {
        let count = goalCount ?? pokedexGoal(s).count
        return count > 0 && (s.dexGot ?? [:]).count >= count
    }

    /// Posts the Pokédex episode. A new pulled Pokémon makes a better episode than a bought one, and so does a goal that
    /// is close to complete. The complete goal is the finale: a long video, and the series ends.
    @discardableResult
    func postPokedexEpisode(sponsored: Bool = false) -> SocialPost? {
        registerPokedex()
        guard let s = series(.pokedex), let si = seriesIndex(.pokedex) else { return nil }
        let goal = pokedexGoal(s)
        let finale = pokedexFinaleReady(s, goalCount: goal.count)
        let got = s.dexGot ?? [:]
        let new = s.dexNew ?? []
        let pulled = new.filter { got[$0] == true }.count
        let share = goal.isEmpty ? 0 : Double(got.count) / Double(goal.count)
        var quality = 0.5 + min(1.0, Double(pulled) * 0.2 + Double(new.count - pulled) * 0.1) + share * 0.4
        if finale { quality += 1.0 }
        let day = data.day - s.startDay + 1
        let names = new.prefix(3).map { "\(Pokedex.name($0)) \(got[$0] == true ? "pulled" : "bought")" }.joined(separator: ", ")
        let detail = new.isEmpty ? ", no new Pokémon" : ", +\(new.count) (\(names)\(new.count > 3 ? ", and more" : ""))"
        let subject = finale ? "\(s.name): complete, \(goal.count) of \(goal.count)" : "\(s.name), day \(day): \(got.count) of \(goal.count)\(detail)"
        let post = postShort(seriesID: s.id, subject: subject, quality: quality, long: finale, finale: finale, sponsored: sponsored)
        guard post != nil else { return nil }
        data.shorts.series[si].dexNew = []
        if finale {
            data.shorts.series.removeAll { $0.id == s.id }
            log("The \(s.name) is complete: \(goal.count) Pokémon.")
        }
        save()
        return post
    }
}
