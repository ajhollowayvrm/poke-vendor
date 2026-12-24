import Foundation

// The Pokédex challenge (docs/52-series-update.md, docs/59-wheel-challenges.md). The player collects one card of each
// Pokémon in a goal (a region or the National Dex) under the challenge rules (Model/ChallengeRules.swift).
// Resources/pokedex.json comes from tools/pokedex/build_dex.py: the rarity ladder, the species, the Pokémon that each
// card name shows, the sets that have a card of each Pokémon, and the number of prints of each Pokémon by rarity.

enum Pokedex {
    static let national = "National Dex"
    static let regions: [(name: String, range: ClosedRange<Int>)] = [
        ("Kanto", 1...151), ("Johto", 152...251), ("Hoenn", 252...386), ("Sinnoh", 387...493), ("Unova", 494...649),
        ("Kalos", 650...721), ("Alola", 722...809), ("Galar", 810...905), ("Paldea", 906...1025),
    ]
    /// The goals the player can pick: each region, then the National Dex.
    static let goals: [String] = regions.map(\.name) + [national]

    /// The shape of Resources/pokedex.json. The "any" key holds every rarity.
    private struct Table: Decodable {
        var ladder: [String] = []
        var species: [String: String] = [:]
        var cards: [String: [Int]] = [:]
        var sets: [String: [String: [String]]] = [:]
        var prints: [String: [String: Int]] = [:]
    }

    private static let table: Table = {
        guard let url = Bundle.main.url(forResource: "pokedex", withExtension: "json"),
              let raw = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(Table.self, from: raw) else { return Table() }
        return decoded
    }()

    /// The rarities of a rarity floor, rarest last. The data file holds the one list.
    static let ladder: [String] = table.ladder

    private static let goalCache = LockedCache<String, [Int]>()

    static func name(_ dex: Int) -> String { table.species[String(dex)] ?? "#\(dex)" }

    /// The Pokémon that a card shows. A TAG TEAM or a LEGEND shows two or three. A trainer or an energy shows none.
    static func dex(for cardName: String) -> [Int] { table.cards[cardName] ?? [] }

    static func range(_ goal: String) -> ClosedRange<Int> { regions.first { $0.name == goal }?.range ?? 1...1025 }

    /// The rarity keys of the data file that a floor counts.
    private static func keys(_ floor: String) -> [String] {
        guard let rank = ladder.firstIndex(of: floor) else { return ["any"] }
        return Array(ladder[rank...])
    }

    /// The sets that have a card of the Pokémon at or above the floor. A product promo is not in a set.
    static func sets(for dex: Int, rules: ChallengeRules) -> [String] {
        guard let entry = table.sets[String(dex)] else { return [] }
        var out: [String] = []
        var seen: Set<String> = []
        for key in keys(rules.floor) {
            for slug in entry[key] ?? [] where seen.insert(slug).inserted { out.append(slug) }
        }
        return out
    }

    /// The prints of the Pokémon in the sets, at or above the floor: one for each number and variant in each set.
    static func setPrintCount(_ dex: Int, floor: String) -> Int {
        guard let entry = table.prints[String(dex)] else { return 0 }
        return keys(floor).reduce(0) { $0 + (entry[$1] ?? 0) }
    }

    /// The slots of the Pokémon master set under the rules: the set prints, and the product promos when promos count.
    static func slotCount(_ dex: Int, rules: ChallengeRules) -> Int {
        setPrintCount(dex, floor: rules.floor) + (rules.promos ? ProductPromos.slots(for: dex).count : 0)
    }

    /// The Pokémon of the goal that have a card under the rules in the game, read one time for each rule.
    static func goalDex(_ goal: String, rules: ChallengeRules) -> [Int] {
        goalCache.value("\(goal)|\(rules.floor)|\(rules.promos)") {
            range(goal).filter { setPrintCount($0, floor: rules.floor) > 0 || (rules.promos && !ProductPromos.slots(for: $0).isEmpty) }
        }
    }

    static func title(goal: String, rules: ChallengeRules) -> String { "\(goal) Pokédex\(rules.suffix)" }
}

@MainActor
extension GameStore {
    /// Starts a Pokédex challenge. A goal with no Pokémon under the rules cannot start.
    func startPokedex(goal: String, rules: ChallengeRules, schedule: SeriesSchedule = SeriesSchedule()) {
        guard Pokedex.goals.contains(goal) else { return }
        let size = Pokedex.goalDex(goal, rules: rules).count
        guard size > 0 else { return }
        var s = ShortSeries(format: .pokedex, name: Pokedex.title(goal: goal, rules: rules), startDay: data.day)
        s.dexGoal = goal
        s.rules = rules
        beginSeries(s, schedule: schedule, log: "Started a series: the \(s.name). \(size) Pokémon to get.")
    }

    func pokedexGoal(_ s: ShortSeries) -> [Int] { Pokedex.goalDex(s.dexGoal ?? Pokedex.national, rules: s.challengeRules) }

    /// A bigger, longer challenge reaches further and tires the creator more. The size comes from the region, not from
    /// the Pokémon that the rules leave in it. A harder rarity floor and pulls only add to it.
    func pokedexSizeFactor(_ s: ShortSeries) -> Double {
        let goal = s.dexGoal ?? Pokedex.national
        let regionSize = Pokedex.range(goal).count
        let size = goal == Pokedex.national ? 1.5 : regionSize >= 100 ? 1.1 : 1.0
        return size * s.challengeRules.sizeFactor
    }

    /// Records the Pokémon of the cards that came in since the challenge started: raw cards, slabs, and the bulk of each
    /// rip (pulled) and bought bulk (bought). A card that the player sells later still counts. Runs after each pack (once
    /// for a Hits only rip), before each sale, at each episode, and at End Day. It records the Pokémon master set too.
    func registerPokedex() {
        // The new pulls go to the pile before they fill a slot, so a duplicate still reads as a duplicate.
        sortPulls()
        registerPokemonSet()
        registerChase()
        guard let i = data.shorts.series.firstIndex(where: { $0.format == .pokedex }) else { return }
        let s = data.shorts.series[i]
        let goal = Set(pokedexGoal(s))
        let rules = s.challengeRules
        var got = s.dexGot ?? [:]
        var new = s.dexNew ?? []
        forNewCards(since: s.startDay) { print, _, pulled in
            guard rules.counts(print), pulled || !rules.pullsOnly else { return }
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
        guard got != (s.dexGot ?? [:]) || new != (s.dexNew ?? []) else { return }
        data.shorts.series[i].dexGot = got
        data.shorts.series[i].dexNew = new
    }

    /// Runs `body` for each card that came in on or after `day`: the print, the set slug, and true when the player pulled
    /// it. Raw cards and slabs with no price paid are pulled. A bulk group is pulled when it came from a rip.
    func forNewCards(since day: Int, _ body: (CardPrint, String, Bool) -> Void) {
        for card in data.raw + data.slabs where card.acquiredDay >= day { body(card.print, card.setSlug, card.isPulled) }
        for group in data.bulk where group.day >= day {
            let pulled = group.pulled ?? !group.moved
            for print in group.cards { body(print, group.setSlug, pulled) }
        }
    }

    func pokedexFinaleReady(_ s: ShortSeries, goalCount: Int? = nil) -> Bool {
        let count = goalCount ?? pokedexGoal(s).count
        return count > 0 && (s.dexGot ?? [:]).count >= count
    }

    /// Posts the Pokédex episode. A new pulled Pokémon makes a better episode than a bought one, and so does a goal that
    /// is close to complete. The complete goal is the finale: a long video, and the series ends.
    @discardableResult
    func postPokedexEpisode(sponsored: Bool = false, rip: RipEpisode? = nil) -> SocialPost? {
        registerPokedex()
        guard let s = series(.pokedex), let si = seriesIndex(.pokedex), finaleWait(s) == nil else { return nil }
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
        var subject = finale ? "\(s.name): complete, \(goal.count) of \(goal.count)" : "\(s.name), day \(day): \(got.count) of \(goal.count)\(detail)"
        if let wheel = rip.flatMap({ wheelOutcome(s, rip: $0) }) {
            quality = wheel.quality(quality)
            if !finale { subject = "\(s.name), day \(day): \(wheel.says). \(got.count) of \(goal.count)\(detail). \(wheel.tail)" }
        }
        if let line = episodeOpenings(s, rip: rip)?.line { subject += " · \(line)" }
        let post = postShort(seriesID: s.id, subject: subject, quality: quality, long: finale, finale: finale, sponsored: sponsored)
        guard post != nil else { return nil }
        data.shorts.series[si].dexNew = []
        data.shorts.series[si].opened = nil
        if finale {
            data.shorts.series.removeAll { $0.id == s.id }
            log("The \(s.name) is complete: \(goal.count) Pokémon.")
        }
        save()
        return post
    }
}
