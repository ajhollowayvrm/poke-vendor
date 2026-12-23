import Foundation

// Wheel mode of the Pokédex challenge and the master set chase (docs/59-wheel-challenges.md,
// docs/proposals/wheel-challenges.md). At the start, the player turns on wheel mode and picks a pack range. Each episode
// starts with a spin. Wheel 1 picks the target. Wheel 2 picks the pack count. The spin holds until the end of the day.
// The player sources the packs, and records the rip as the episode.

extension Balance {
    /// A pull of the target adds this to the episode quality.
    static let wheelHit = 0.6
    /// Each pack over the wheel takes this off the quality.
    static let wheelOverPack = 0.03
    /// A partial episode has the share of the packs opened, but never less than this.
    static let wheelMinShare = 0.5
    /// The quality never goes below this, so a big box on a small wheel still makes an episode.
    static let wheelQualityFloor = 0.2
    /// The free re-spins of wheel 1 in one episode. A later re-spin costs authenticity: the viewers see it.
    static let wheelFreeRespins = 1
    static let wheelRespinAuthenticity = 0.02
}

/// The pack range of wheel mode. The pack wheel lands on one number in the range. "Rip till you hit" has no pack wheel:
/// the episode opens every counting pack in hand.
enum PackRange: String, Codable, CaseIterable, Hashable {
    case to10 = "1–10"
    case to30 = "10–30"
    case to40 = "20–40"
    case tillHit = "Rip till you hit"

    var bounds: ClosedRange<Int>? {
        switch self {
        case .to10: 1...10
        case .to30: 10...30
        case .to40: 20...40
        case .tillHit: nil
        }
    }

    /// The part of the series name.
    var label: String { self == .tillHit ? "rip till you hit" : "wheel \(rawValue)" }
}

/// The spin of one day, kept on the series. It holds until the end of that day.
struct WheelSpin: Codable, Hashable {
    let day: Int
    /// Pokédex: the Pokémon that wheel 1 picked.
    var dex: Int?
    /// Pokémon master set: the set that wheel 1 picked.
    var slug: String?
    /// The packs that wheel 2 picked. 0 in Rip till you hit.
    var packs = 0
    /// The re-spins of wheel 1 that the player used today.
    var respins = 0
}

/// The packs of a rip and what they gave, in terms of the spin.
struct WheelOutcome: Equatable {
    /// The packs of the wheel. 0 in Rip till you hit.
    var needed = 0
    /// The packs of the rip that count.
    var opened = 0
    var hit = false
    /// The place of the pack with the hit, counting only the packs that count.
    var hitPack: Int?
    var says = ""
    var tail = ""

    /// The packs over the wheel. Rip till you hit has no wheel number.
    var over: Int { needed > 0 ? max(0, opened - needed) : 0 }
    /// Fewer packs than the wheel say: the share of the packs opened, but not less than half.
    var share: Double { needed > 0 && opened < needed ? max(Balance.wheelMinShare, Double(opened) / Double(needed)) : 1 }

    func quality(_ base: Double) -> Double {
        max(Balance.wheelQualityFloor, (base + (hit ? Balance.wheelHit : 0) - Double(over) * Balance.wheelOverPack) * share)
    }
}

/// What the wheel 1 options need, so a background task can read them. Reading the sets of a Pokémon is slow.
struct WheelInput: Sendable {
    let isDex: Bool
    let dex: Int?
    let goal: [Int]
    let rules: ChallengeRules
    let gotDex: Set<Int>
    let gotSlots: Set<String>
}

struct WheelOptions: Sendable {
    var pokemon: [Int] = []
    var sets: [String] = []
}

enum WheelChallenge {
    /// The missing Pokémon of the Pokédex goal, or the sets that have a missing slot of the Pokémon.
    static func options(_ input: WheelInput) -> WheelOptions {
        if input.isDex { return WheelOptions(pokemon: input.goal.filter { !input.gotDex.contains($0) }) }
        guard let dex = input.dex else { return WheelOptions() }
        var sets: [String] = []
        for slot in Pokedex.slots(for: dex, rules: input.rules) {
            guard let slug = slot.slug, !input.gotSlots.contains(slot.key), !sets.contains(slug) else { continue }
            sets.append(slug)
        }
        return WheelOptions(sets: sets)
    }

    static func packs(_ n: Int) -> String { "\(n) pack\(n == 1 ? "" : "s")" }
}

@MainActor
extension GameStore {
    /// True for a Pokédex challenge or a master set chase in wheel mode.
    func isWheel(_ s: ShortSeries) -> Bool { (s.format == .pokedex || s.format == .masterSet) && s.challengeRules.wheel != nil }

    /// Wheel 1: a Pokédex and a Pokémon master set pick a target. A set master set has no wheel 1.
    func hasTargetWheel(_ s: ShortSeries) -> Bool { s.format == .pokedex || s.dexPokemon != nil }

    /// Wheel 2: every pack range but Rip till you hit.
    func hasPackWheel(_ s: ShortSeries) -> Bool { s.challengeRules.wheel?.bounds != nil }

    /// A set master set in Rip till you hit has no wheel at all: the target is any empty slot.
    func needsSpin(_ s: ShortSeries) -> Bool { isWheel(s) && (hasTargetWheel(s) || hasPackWheel(s)) }

    /// The spin of today. A spin of an earlier day is gone.
    func currentSpin(_ s: ShortSeries) -> WheelSpin? { s.spin.flatMap { $0.day == data.day ? $0 : nil } }

    /// True when the player can record: the spin is done, or the series has no wheel to spin.
    func wheelReady(_ s: ShortSeries) -> Bool { !needsSpin(s) || currentSpin(s) != nil }

    /// The target of the spin has a pull that counts as a hit: a series with a target wheel, or Rip till you hit.
    func hasWheelTarget(_ s: ShortSeries) -> Bool { hasTargetWheel(s) || s.challengeRules.wheel == .tillHit }

    func wheelInput(_ s: ShortSeries) -> WheelInput {
        WheelInput(isDex: s.format == .pokedex, dex: s.dexPokemon, goal: s.format == .pokedex ? pokedexGoal(s) : [], rules: s.challengeRules,
                   gotDex: Set((s.dexGot ?? [:]).keys), gotSlots: Set((s.slotGot ?? [:]).keys))
    }

    /// Spins the wheels, or re-spins wheel 1. The first spin of a day holds: a second call gives the same spin. A
    /// re-spin picks another target. The first re-spin is free. Each later re-spin costs authenticity. Nil: nothing to
    /// spin, or nothing to spin to.
    @discardableResult
    func spinWheel(_ id: UUID, options: WheelOptions? = nil, respin: Bool = false) -> WheelSpin? {
        registerPokedex()
        guard let i = data.shorts.series.firstIndex(where: { $0.id == id }) else { return nil }
        let s = data.shorts.series[i]
        guard needsSpin(s), s.lastEpisodeDay != data.day else { return nil }
        let old = currentSpin(s)
        if respin {
            guard old != nil, hasTargetWheel(s) else { return nil }
        } else if old != nil {
            return old
        }
        let options = options ?? WheelChallenge.options(wheelInput(s))
        var spin = old ?? WheelSpin(day: data.day)
        if hasTargetWheel(s) {
            if s.format == .pokedex {
                let others = options.pokemon.filter { $0 != old?.dex }
                guard let pick = others.randomElement() ?? (old == nil ? options.pokemon.randomElement() : nil) else { return nil }
                spin.dex = pick
            } else {
                let others = options.sets.filter { $0 != old?.slug }
                guard let pick = others.randomElement() ?? (old == nil ? options.sets.randomElement() : nil) else { return nil }
                spin.slug = pick
            }
        }
        if !respin, let bounds = s.challengeRules.wheel?.bounds { spin.packs = Int.random(in: bounds) }
        if respin {
            if spin.respins >= Balance.wheelFreeRespins {
                data.social.authenticity = max(0, data.social.authenticity - Balance.wheelRespinAuthenticity)
            }
            spin.respins += 1
        }
        data.shorts.series[i].spin = spin
        log("The wheel for \(s.name): \(spinText(s, spin)).")
        save()
        return spin
    }

    /// The next re-spin is free, or it costs authenticity.
    func respinFree(_ s: ShortSeries) -> Bool { (currentSpin(s)?.respins ?? 0) < Balance.wheelFreeRespins }

    /// The name of the target: the Pokémon or the set. Empty when there is none.
    func wheelTargetName(_ s: ShortSeries, _ spin: WheelSpin?) -> String {
        if s.format == .pokedex { return spin?.dex.map(Pokedex.name) ?? "" }
        return spin?.slug.map { SetLibrary.set($0).name } ?? ""
    }

    /// For example "Gengar and 8 packs" or "8 packs".
    func spinText(_ s: ShortSeries, _ spin: WheelSpin) -> String {
        let target = wheelTargetName(s, spin)
        let packs = spin.packs > 0 ? WheelChallenge.packs(spin.packs) : ""
        if target.isEmpty { return packs }
        return packs.isEmpty ? target : "\(target) and \(packs)"
    }

    // MARK: Sourcing the packs

    /// The sets whose packs count for the spin. A set master set: its set. A Pokémon master set: the set of wheel 1.
    /// A Pokédex: every set with a card of the target Pokémon under the rules.
    func wheelSets(_ s: ShortSeries, _ spin: WheelSpin?) -> Set<String> {
        if s.format == .pokedex {
            guard let dex = spin?.dex else { return [] }
            return Set(Pokedex.sets(for: dex, rules: s.challengeRules))
        }
        if s.dexPokemon != nil { return spin?.slug.map { [$0] } ?? [] }
        return s.setSlug.map { [$0] } ?? []
    }

    /// The packs of a sealed item that count. A closed case counts none: it opens first.
    func wheelPackCount(_ item: SealedItem, sets: Set<String>) -> Int {
        item.isCase ? 0 : packSlugs(of: item).map(SetLibrary.cardSlug).filter(sets.contains).count
    }

    /// The sealed items that the player can rip now: no status, not in the PC.
    private var freeSealed: [SealedItem] { data.sealed.filter { $0.status == nil && !$0.setAside } }

    /// The packs in hand that count for the spin.
    func wheelPacksInHand(_ s: ShortSeries, _ spin: WheelSpin?) -> Int {
        let sets = wheelSets(s, spin)
        return freeSealed.reduce(0) { $0 + wheelPackCount($1, sets: sets) }
    }

    /// The packs that the spin still needs. 0 in Rip till you hit.
    func wheelShortfall(_ s: ShortSeries, _ spin: WheelSpin?) -> Int {
        max(0, (spin?.packs ?? 0) - wheelPacksInHand(s, spin))
    }

    /// True when a rip of these items can be this wheel series' episode today: the spin is done and every item counts. Rip till you
    /// hit also needs every counting product in hand.
    func wheelRecordable(_ s: ShortSeries, _ items: [SealedItem]) -> Bool {
        guard isWheel(s), s.lastEpisodeDay != data.day, wheelReady(s) else { return false }
        let sets = wheelSets(s, currentSpin(s))
        guard items.allSatisfy({ wheelPackCount($0, sets: sets) > 0 }) else { return false }
        // Rip till you hit opens every counting pack in hand, so the rip must hold them all.
        guard s.challengeRules.wheel == .tillHit else { return true }
        let ids = Set(items.map(\.id))
        return freeSealed.allSatisfy { ids.contains($0.id) || wheelPackCount($0, sets: sets) == 0 }
    }

    // MARK: The episode

    /// What the series had before a rip, for the hit check. Wheel mode only: the keys of the Pokémon, the slots, or the
    /// binder cards that are filled.
    func wheelKnown(for formats: [SeriesFormat], challengeID: UUID? = nil) -> Set<String> {
        registerPokedex()
        var out: Set<String> = []
        if formats.contains(.pokedex), let s = series(.pokedex), isWheel(s) {
            out.formUnion((s.dexGot ?? [:]).keys.map { "d:\($0)" })
        }
        if formats.contains(.masterSet), let s = challengeID.flatMap(series(id:)) ?? masterSetChallenges.first, isWheel(s) {
            if s.dexPokemon != nil {
                out.formUnion((s.slotGot ?? [:]).keys.map { "s:\($0)" })
            } else if let slug = s.setSlug {
                out.formUnion(chaseCards(s, slug: slug).map { "c:\($0.masterKey)" })
            }
        }
        return out
    }

    /// True when the print is a pull of the target that fills an empty slot. The Pokédex target is the Pokémon of the
    /// spin. The Pokémon master set target is a missing slot of the set of the spin. A set master set in Rip till you
    /// hit has any empty slot.
    private func wheelMatches(_ s: ShortSeries, _ spin: WheelSpin?, slug: String?, print: CardPrint, known: Set<String>) -> Bool {
        guard s.challengeRules.counts(print) else { return false }
        let dexes = Pokedex.dex(for: print.name)
        if s.format == .pokedex {
            guard let dex = spin?.dex else { return false }
            return dexes.contains(dex) && !known.contains("d:\(dex)")
        }
        guard let slug else { return false }
        if let target = s.dexPokemon {
            return slug == spin?.slug && dexes.contains(target) && !known.contains("s:" + Pokedex.slotKey(print, slug: slug))
        }
        return slug == s.setSlug && !known.contains("c:" + MasterSet.key(print))
    }

    /// The result of a rip for the spin of today: the counting packs opened, the pack of the first hit, the line of the
    /// episode, and the quality change. Nil for a series with no wheel mode.
    func wheelOutcome(_ s: ShortSeries, rip: RipEpisode) -> WheelOutcome? {
        guard isWheel(s) else { return nil }
        let spin = currentSpin(s)
        let rules = s.challengeRules
        let till = rules.wheel == .tillHit
        var out = WheelOutcome(needed: till ? 0 : spin?.packs ?? 0)
        let target = hasWheelTarget(s)
        if target, rip.extras.contains(where: { wheelMatches(s, spin, slug: nil, print: $0, known: rip.known) }) {
            out.hit = true
            out.hitPack = 1
        }
        let sets = wheelSets(s, spin)
        for pack in rip.pulls where sets.contains(pack.slug) {
            out.opened += 1
            if target, !out.hit, pack.prints.contains(where: { wheelMatches(s, spin, slug: pack.slug, print: $0, known: rip.known) }) {
                out.hit = true
                out.hitPack = out.opened
            }
        }
        let name = wheelTargetName(s, spin)
        let hitText: String
        let missText: String
        if s.format == .pokedex {
            hitText = "Got \(name)"
            missText = "No \(name)"
        } else if let dex = s.dexPokemon {
            hitText = "Got a new \(Pokedex.name(dex))"
            missText = "No new \(Pokedex.name(dex))"
        } else {
            hitText = "Got a new card"
            missText = "No new card"
        }
        if till {
            out.says = name.isEmpty ? "rip till you hit" : "the wheel says \(name)"
        } else {
            out.says = "the wheel says \(spin.map { spinText(s, $0) } ?? WheelChallenge.packs(out.needed))"
        }
        if !target {
            out.tail = "\(WheelChallenge.packs(out.opened)) opened."
        } else if till {
            out.tail = out.hit ? "\(hitText) on pack \(out.hitPack ?? out.opened) of \(out.opened)." : "\(missText) in \(WheelChallenge.packs(out.opened))."
        } else {
            out.tail = out.hit ? "\(hitText)." : "\(missText)."
        }
        if out.needed > 0, out.opened < out.needed { out.tail += " I only found \(out.opened) of the \(out.needed) packs." }
        return out
    }
}
