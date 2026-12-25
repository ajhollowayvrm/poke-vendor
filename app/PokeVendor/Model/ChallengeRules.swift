import Foundation

// The rules of a challenge series and the Pokémon master set (docs/59-wheel-challenges.md,
// docs/proposals/wheel-challenges.md). The Pokédex challenge, the master set chase, and the Pokémon master set share
// the rules. The player sets them at the start, and they do not change.

/// The rarity floor. The ladder is the list in Resources/pokedex.json (tools/build_dex.py), rarest last. A floor counts
/// its rarity and every rarer one. A new rarity is one line in the Python list.
enum RarityFloor {
    static let any = "Any card"
    /// The rarity that starts the hard factor: this one and every rarer one.
    private static let hardRarity = "Special illustration rare"

    /// The floors the player can pick: any card, then the ladder.
    static var options: [String] { [any] + Pokedex.ladder }

    /// True when a card of this rarity counts for the floor.
    static func counts(_ floor: String, rarity: String) -> Bool {
        guard let rank = Pokedex.ladder.firstIndex(of: floor) else { return true }
        guard let own = Pokedex.ladder.firstIndex(of: rarity) else { return false }
        return own >= rank
    }

    /// The short name, for example "SIR+". Any card has none.
    static func label(_ floor: String) -> String {
        guard floor != any else { return "" }
        return (CardPrint.rarityCodes[floor] ?? floor) + "+"
    }

    /// The size factor of a series (docs/52-series-update.md): a harder floor tires the creator more.
    static func factor(_ floor: String) -> Double {
        guard let rank = Pokedex.ladder.firstIndex(of: floor) else { return 1 }
        let hard = Pokedex.ladder.firstIndex(of: hardRarity) ?? Pokedex.ladder.count
        return rank >= hard ? 1.35 : 1.2
    }
}

/// The rules of one series. Old series have none: `ShortSeries.challengeRules` reads their old fields.
struct ChallengeRules: Codable, Hashable {
    var floor = RarityFloor.any
    /// The promo cards of products count as slots, whatever their rarity. With this off, a promo never counts.
    var promos = false
    /// Only cards that the player pulls on or after the start day count.
    var pullsOnly = false
    /// Wheel mode (Model/WheelChallenge.swift): the pack range of the pack wheel. Nil: no wheel mode. Optional, so a save
    /// from before wheel mode loads.
    var wheel: PackRange?

    /// The rules of a series from before the rules: IR or better, or any card with promos. Nothing else changes.
    static func legacy(irPlus: Bool?) -> ChallengeRules {
        irPlus == true ? ChallengeRules(floor: "Illustration rare", promos: false) : ChallengeRules(promos: true)
    }

    /// True when a card of this print can fill a slot: a product promo counts by the promos rule, a set card by the floor.
    func counts(_ print: CardPrint) -> Bool {
        ProductPromos.isPromo(print) ? promos : RarityFloor.counts(floor, rarity: print.rarity)
    }

    /// The rules for a series name, for example " (SIR+, pulls only)". Empty for the plain rules.
    var suffix: String {
        let parts = [RarityFloor.label(floor), promos ? "promos" : "", pullsOnly ? "pulls only" : "", wheel?.label ?? ""].filter { !$0.isEmpty }
        return parts.isEmpty ? "" : " (\(parts.joined(separator: ", ")))"
    }

    var sizeFactor: Double { RarityFloor.factor(floor) * (pullsOnly ? 1.1 : 1) }
}

extension ShortSeries {
    /// The rules of the series. A series from before the rules reads `dexIRPlus`.
    var challengeRules: ChallengeRules { rules ?? .legacy(irPlus: dexIRPlus) }
}

/// The promo cards of catalog products (`Product.promos`). A promo is a print with no set. The player gets it free when
/// the product opens (GameStore, splitIntoPacks).
enum ProductPromos {
    private static func key(_ name: String, _ num: String, _ variant: String) -> String { "\(name)|\(num)|\(variant)" }

    /// The promos of each product, and the cards of each promo pack.
    private static let cards: [Product.Promo] = SetLibrary.catalog.flatMap { $0.promos + ($0.pool ?? []) }

    private static let keys: Set<String> = Set(cards.map { key($0.name, $0.num, $0.variant) })

    /// One promo print for each name, number, and variant, by the Pokémon that it shows.
    private static let byDex: [Int: [CardPrint]] = {
        var seen: Set<String> = []
        var out: [Int: [CardPrint]] = [:]
        for promo in cards where seen.insert(key(promo.name, promo.num, promo.variant)).inserted {
            for dex in Pokedex.dex(for: promo.name) { out[dex, default: []].append(promo.print) }
        }
        return out
    }()

    /// True when the print is the promo of a product.
    static func isPromo(_ print: CardPrint) -> Bool { print.setSlug == nil && keys.contains(key(print.name, print.num, print.variant)) }

    static func slots(for dex: Int) -> [CardPrint] { byDex[dex] ?? [] }

    /// Every promo print of the catalog, one for each name, number, and variant.
    static let all: [CardPrint] = {
        var seen: Set<String> = []
        return cards.filter { seen.insert(key($0.name, $0.num, $0.variant)).inserted }.map(\.print)
    }()

    /// The slot key of a promo in the Pokémon master set.
    static func slotKey(_ print: CardPrint) -> String { "promo|" + key(print.name, print.num, print.variant) }
}

/// One slot of a Pokémon master set: a print, in its set or as a product promo.
struct PokemonSlot: Identifiable, Hashable {
    let key: String
    let print: CardPrint
    /// The set slug. Nil for a product promo.
    let slug: String?
    var id: String { key }
}

extension Pokedex {
    /// The slot key of a set print.
    static func slotKey(_ print: CardPrint, slug: String) -> String { "\(slug)|\(MasterSet.key(print))" }

    /// Every slot of the Pokémon master set under the rules, in set order. It reads the set files of the Pokémon, so it
    /// is slow for a Pokémon in many sets. A screen calls it once, off the main thread.
    static func slots(for dex: Int, rules: ChallengeRules) -> [PokemonSlot] {
        var out: [PokemonSlot] = []
        for slug in sets(for: dex, rules: rules) {
            for print in MasterSet.slots(slug) where RarityFloor.counts(rules.floor, rarity: print.rarity) && Pokedex.dex(for: print.name).contains(dex) {
                out.append(PokemonSlot(key: slotKey(print, slug: slug), print: print, slug: slug))
            }
        }
        if rules.promos {
            out += ProductPromos.slots(for: dex).map { PokemonSlot(key: ProductPromos.slotKey($0), print: $0, slug: nil) }
        }
        return out
    }
}

@MainActor
extension GameStore {
    /// The running Pokémon master set: the master set chase with a Pokémon as its goal.
    /// The first running Pokémon master set challenge. `masterSetSeries(for:)` finds the one on a binder.
    func pokemonSetSeries() -> ShortSeries? { data.shorts.series.first { $0.format == .masterSet && $0.isSlotSet } }

    /// Starts a challenge on a Pokémon binder that exists. It never makes a binder. The floor and the promos rule come from
    /// the binder, because the binder sets the slots. Pulls only and the wheel come from `rules`.
    func startPokemonMasterSet(_ dex: Int, rules: ChallengeRules, schedule: SeriesSchedule = SeriesSchedule()) {
        guard let binder = pokemonBinder(dex) else { return }
        var rules = rules
        rules.floor = binder.floor
        rules.promos = binder.promos
        let size = Pokedex.slotCount(dex, rules: rules)
        guard size > 0 else { return }
        var s = ShortSeries(format: .masterSet, name: "\(Pokedex.name(dex)) master set\(rules.suffix)", startDay: data.day)
        s.dexPokemon = dex
        s.rules = rules
        beginSeries(s, schedule: schedule, log: "Started a series: the \(s.name). \(size) cards to get.")
    }

    /// Starts a challenge on a theme binder that exists. The theme sets the slots, so the floor is any card and promos count.
    /// A theme challenge has no wheel mode. Pulls only comes from `rules`.
    func startThemeMasterSet(_ key: String, rules: ChallengeRules, schedule: SeriesSchedule = SeriesSchedule()) {
        guard themeBinder(key) != nil, let theme = BinderTheme(rawValue: key) else { return }
        var rules = rules
        rules.floor = RarityFloor.any
        rules.promos = true
        rules.wheel = nil
        var s = ShortSeries(format: .masterSet, name: "\(theme.rawValue) master set\(rules.suffix)", startDay: data.day)
        s.themeBinder = key
        s.rules = rules
        beginSeries(s, schedule: schedule, log: "Started a series: the \(s.name). \(theme.slotCount) cards to get.")
    }

    func pokemonSetSize(_ s: ShortSeries) -> Int {
        s.dexPokemon.map { Pokedex.slotCount($0, rules: s.challengeRules) } ?? s.themeBinder.flatMap(BinderTheme.init(rawValue:))?.slotCount ?? 0
    }

    func pokemonSetFinaleReady(_ s: ShortSeries) -> Bool {
        let size = pokemonSetSize(s)
        return size > 0 && (s.slotGot ?? [:]).count >= size
    }

    /// Records the slots that the cards since the start fill. It runs at the same points as `registerPokedex`, which calls it.
    func registerPokemonSet() {
        for i in data.shorts.series.indices where data.shorts.series[i].format == .masterSet && data.shorts.series[i].isSlotSet {
            registerPokemonSet(at: i)
        }
    }

    /// True when the print is a slot of the Pokémon or the theme of a master set challenge.
    func slotSetFits(_ s: ShortSeries, _ print: CardPrint) -> Bool {
        if let dex = s.dexPokemon { return Pokedex.dex(for: print.name).contains(dex) }
        return s.themeBinder.flatMap(BinderTheme.init(rawValue:))?.fits(print) == true
    }

    private func registerPokemonSet(at i: Int) {
        let s = data.shorts.series[i]
        guard s.isSlotSet else { return }
        let rules = s.challengeRules
        var got = s.slotGot ?? [:]
        var new = s.slotNew ?? []
        forNewCards(since: s.startDay) { print, slug, pulled in
            guard rules.counts(print), pulled || !rules.pullsOnly, slotSetFits(s, print) else { return }
            let key = ProductPromos.isPromo(print) ? ProductPromos.slotKey(print) : Pokedex.slotKey(print, slug: print.setSlug ?? slug)
            if got[key] == nil {
                got[key] = pulled
                new.append(key)
            } else if pulled, got[key] == false {
                got[key] = true
            }
        }
        guard got != (s.slotGot ?? [:]) || new != (s.slotNew ?? []) else { return }
        data.shorts.series[i].slotGot = got
        data.shorts.series[i].slotNew = new
    }

    /// Posts the Pokémon master set episode, with the quality rules of the master set chase. A new pulled slot makes a
    /// better episode than a bought one, and so does a goal that is close to complete. The complete goal is the finale.
    @discardableResult
    func postPokemonSetEpisode(seriesID: UUID? = nil, sponsored: Bool = false, rip: RipEpisode? = nil) -> SocialPost? {
        registerPokedex()
        guard let s = seriesID.flatMap(series(id:)) ?? pokemonSetSeries(), s.isSlotSet, let si = data.shorts.series.firstIndex(where: { $0.id == s.id }), finaleWait(s) == nil else { return nil }
        let size = pokemonSetSize(s)
        let finale = pokemonSetFinaleReady(s)
        let got = s.slotGot ?? [:]
        let new = s.slotNew ?? []
        let pulledNew = new.filter { got[$0] == true }.count
        let share = size > 0 ? Double(got.count) / Double(size) : 0
        var quality = 0.5 + min(1.0, Double(pulledNew) * Balance.chaseCardStep + Double(new.count - pulledNew) * Balance.chaseBoughtStep)
            + share * Balance.chaseNearDone
        if finale { quality += Balance.chaseFinaleBonus }
        let day = data.day - s.startDay + 1
        let detail = new.isEmpty ? ", no new cards" : ", +\(new.count) card\(new.count == 1 ? "" : "s") (\(pulledNew) pulled)"
        var subject = finale ? "\(s.name): complete, \(size) of \(size)" : "\(s.name), day \(day): \(got.count) of \(size)\(detail)"
        if let wheel = rip.flatMap({ wheelOutcome(s, rip: $0) }) {
            quality = wheel.quality(quality)
            if !finale { subject = "\(s.name), day \(day): \(wheel.says). \(got.count) of \(size)\(detail). \(wheel.tail)" }
        }
        if let line = episodeOpenings(s, rip: rip)?.line { subject += " · \(line)" }
        let post = postShort(seriesID: s.id, subject: subject, quality: quality, long: finale, finale: finale, sponsored: sponsored)
        guard post != nil else { return nil }
        data.shorts.series[si].slotNew = []
        data.shorts.series[si].opened = nil
        if finale {
            data.shorts.series.removeAll { $0.id == s.id }
            log("The \(s.name) is complete: \(size) cards.")
        }
        save()
        return post
    }

    // MARK: The master set chase under the rules

    /// The binder cards of the chased set that count under the rules: at or above the floor, and pulled since the start
    /// when pulls only is on.
    func chaseCards(_ s: ShortSeries, slug: String) -> [OwnedCard] {
        let rules = s.challengeRules
        return masterSetCards(slug: slug).filter {
            RarityFloor.counts(rules.floor, rarity: $0.print.rarity)
                && (!rules.pullsOnly || ($0.isPulled && $0.acquiredDay >= s.startDay))
        }
    }

    /// The slots of the set at or above the floor.
    func chaseSlotCount(_ slug: String, floor: String) -> Int {
        MasterSet.slots(slug).filter { RarityFloor.counts(floor, rarity: $0.rarity) }.count
    }

    /// The progress of the chased set under the rules. With the plain rules it equals `masterSetProgress`.
    func chaseProgress(_ s: ShortSeries, slug: String) -> MasterSetProgress {
        let cards = chaseCards(s, slug: slug)
        return MasterSetProgress(slug: slug, have: Set(cards.map(\.masterKey)).count, total: chaseSlotCount(slug, floor: s.challengeRules.floor),
                                 value: cards.reduce(0) { $0 + $1.market })
    }
}

extension Pokedex {
    /// The Pokémon that match a search, for the picker: names that start with the text first, then names that hold it.
    /// A Pokémon with no slot under the rules is not listed. At most `limit` come back.
    static func search(_ text: String, rules: ChallengeRules, limit: Int = 8) -> [Int] {
        let query = text.trimmingCharacters(in: .whitespaces).folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        guard !query.isEmpty else { return [] }
        var starts: [Int] = []
        var holds: [Int] = []
        for dex in 1...1025 {
            let name = Pokedex.name(dex).folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            guard name.contains(query), slotCount(dex, rules: rules) > 0 else { continue }
            if name.hasPrefix(query) { starts.append(dex) } else { holds.append(dex) }
        }
        return Array((starts + holds).prefix(limit))
    }
}
