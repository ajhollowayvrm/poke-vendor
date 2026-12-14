import Foundation

// The theme master sets (docs/60-master-set-challenges.md, Theme binders). A theme master set is a binder across sets. It has
// one slot for each print that a rule picks, from the set files and from the promos of products. It uses the code of the
// Pokémon binder (Model/PokemonBinders.swift): the slots, the fill, the progress, the value, the tag, and the challenge.

/// A theme of a master set. The rule picks the prints. The rule has no rarity floor and no promos switch: a promo that the
/// rule picks is a slot.
enum BinderTheme: String, CaseIterable, Identifiable {
    case tagTeam = "TAG TEAM GX"
    case megaAttackRare = "Mega Attack Rare"

    var id: String { rawValue }

    /// The key of the theme in `masterSetNeeds`.
    var needsKey: String { "theme:" + rawValue }

    /// What the player reads when they start the binder.
    var rule: String {
        switch self {
        case .tagTeam:
            "Every English TAG TEAM GX card: a card with two or three Pokémon and GX in its name. The set prints and the SM Black Star promos count. A full art and an alternate art are separate slots. The World Championship deck prints do not count."
        case .megaAttackRare:
            "Every English Mega Attack Rare: a full art Mega ex with the Japanese text of its attack on the front. These are Ascended Heroes 265 to 271, and the promos MEP 023, MEP 032, and MEP 033."
        }
    }

    /// The sets that can hold a print of the theme, oldest first. A test reads every set file and checks this list.
    var sets: [String] {
        switch self {
        case .tagTeam: ["team-up", "unbroken-bonds", "hidden-fates", "unified-minds", "cosmic-eclipse", "30th-celebration"]
        case .megaAttackRare: ["ascended-heroes"]
        }
    }

    private static let megaAttackPromos: Set<String> = ["MEP 023", "MEP 032", "MEP 033"]

    /// True when the print is a slot of the theme. The rule reads the rarity or the name. The set files and the catalog hold
    /// the names ("Pikachu & Zekrom GX" in a set, "Pikachu & Zekrom-GX" in a product).
    func fits(_ print: CardPrint) -> Bool {
        switch self {
        case .tagTeam: print.name.contains(" & ") && print.name.hasSuffix("GX")
        case .megaAttackRare: print.rarity == "Mega Attack Rare" || (ProductPromos.isPromo(print) && Self.megaAttackPromos.contains(print.num))
        }
    }

    private static let slotCache = LockedCache<String, [PokemonSlot]>()

    /// Every slot, in set order, then the product promos. One slot for each print.
    var slots: [PokemonSlot] {
        Self.slotCache.value(rawValue) {
            var out: [PokemonSlot] = []
            for slug in sets {
                for print in MasterSet.slots(slug) where fits(print) {
                    out.append(PokemonSlot(key: Pokedex.slotKey(print, slug: slug), print: print, slug: slug))
                }
            }
            out += ProductPromos.all.filter(fits).map { PokemonSlot(key: ProductPromos.slotKey($0), print: $0, slug: nil) }
            return out
        }
    }

    var slotCount: Int { slots.count }
}

/// A started theme master set.
struct ThemeBinder: Codable, Hashable, Identifiable {
    let key: String
    let startDay: Int
    var id: String { key }
}

struct ThemeBinderProgress: Identifiable {
    let key: String
    let have: Int
    let total: Int
    let value: Double
    var id: String { key }
    var complete: Bool { total > 0 && have >= total }
}

@MainActor
extension GameStore {
    var themeBinders: [ThemeBinder] { data.themeBinders ?? [] }

    func themeBinder(_ key: String) -> ThemeBinder? { themeBinders.first { $0.key == key } }

    func themeBinderProgress(_ key: String) -> ThemeBinderProgress? {
        let index = binderIndex
        if let hit = index.themeProgress[key] { return hit }
        guard themeBinder(key) != nil, let theme = BinderTheme(rawValue: key) else { return nil }
        let cards = index.themeCards[key] ?? []
        let progress = ThemeBinderProgress(key: key, have: Set(cards.map(pokemonSlotKey)).count, total: theme.slotCount,
                                           value: cards.reduce(0) { $0 + $1.market })
        index.themeProgress[key] = progress
        return progress
    }

    /// The theme binders. The most complete one comes first.
    var themeBinderProgressList: [ThemeBinderProgress] {
        themeBinders.compactMap { themeBinderProgress($0.key) }.sorted {
            let a = Double($0.have) / Double(max($0.total, 1)), b = Double($1.have) / Double(max($1.total, 1))
            return a != b ? a > b : $0.key < $1.key
        }
    }

    /// Starts an empty theme binder. A started binder does not start again.
    @discardableResult
    func startThemeBinder(_ theme: BinderTheme) -> Bool {
        guard themeBinder(theme.rawValue) == nil else { return false }
        let started = themeBinders + [ThemeBinder(key: theme.rawValue, startDay: data.day)]
        data.themeBinders = started
        log("You started the \(theme.rawValue) master set. \(theme.slotCount) slots.")
        save()
        return true
    }

    func isThemeBinderCompleted(_ key: String) -> Bool { data.completedThemeBinders?[key] != nil }

    /// The slot keys that a started theme binder still needs. Nil when the theme is not started or the binder is full.
    func themeBinderMissing(_ key: String) -> Set<String>? {
        guard themeBinder(key) != nil, let theme = BinderTheme(rawValue: key) else { return nil }
        let have = Set((binderIndex.themeCards[key] ?? []).map(pokemonSlotKey))
        let missing = Set(theme.slots.map(\.key)).subtracting(have)
        return missing.isEmpty ? nil : missing
    }
}

@MainActor
extension GameStore {
    /// True when the binder of a Pokémon or a theme is started.
    func binderIsStarted(_ ref: BinderRef) -> Bool {
        switch ref {
        case .set(let slug): isMasterSetStarted(slug)
        case .pokemon(let dex): pokemonBinder(dex) != nil
        case .theme(let key): themeBinder(key) != nil
        }
    }

    /// The rules that set the slots of a Pokémon binder. A theme binder has fixed slots.
    func pokemonRules(_ ref: BinderRef) -> ChallengeRules {
        if case .pokemon(let dex) = ref { return pokemonBinder(dex)?.rules ?? ChallengeRules() }
        return ChallengeRules()
    }

    /// Changes when the slots of the binder change, for the slot list task.
    func binderRulesKey(_ ref: BinderRef) -> String {
        let rules = pokemonRules(ref)
        return "\(binderName(ref))|\(rules.floor)|\(rules.promos)"
    }
}
