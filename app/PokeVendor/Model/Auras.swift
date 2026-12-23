import Foundation

// The reputation aura (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 6). A collab or a promotion starts an aura. The
// aura loses strength each day, and then it expires. `auraMultiplier(_:)` is the only reader for the game rules. The
// Hub strip and the sheet read `auraParts(_:)` and `auraValue(_:)`, which are the same numbers.

extension Balance {
    /// The scale of an aura for the tier of its influencer today.
    static let auraTierScale: [ReachTier: Double] = [.micro: 0.5, .mid: 0.75, .macro: 1.0, .mega: 1.5]
    static let auraDays = 14
    static let auraExclusiveDays = 30
    /// The share that the strongest, the second, and the third source give on one axis. Each other source gives 0.
    static let auraStack = [1.0, 0.5, 0.25]
    /// No axis goes above this value, or below its negative.
    static let auraClamp = 0.25
    /// A scandal of the source turns each good effect into a bad effect of this share.
    static let auraFlipShare = 0.5
    /// The drama risk that an off-script collab adds to the aura.
    static let auraOffScriptDrama = 0.08
    /// The relationship that divides into the relationship factor: `1 + relationship / 200`.
    static let auraRelationship = 200.0
    /// The price from which the premium axis applies.
    static let auraPremiumPrice = 200.0
}

/// The part of one source in the total of one axis.
struct AuraPart: Identifiable, Hashable {
    let influencerID: String
    let axis: AuraAxis
    /// The value of the source alone: magnitude × strength.
    let value: Double
    /// The share of the stack: 1, 0.5, 0.25, or 0.
    let share: Double
    var id: String { influencerID + axis.rawValue }
    /// What the source adds to the total before the clamp.
    var counted: Double { value * share }
}

@MainActor
extension GameStore {
    // MARK: - The auras that apply

    /// The auras that have days left, the newest first.
    var activeAuras: [ActiveAura] {
        data.creator.auras.filter { $0.endDay > data.day }.sorted { $0.startDay > $1.startDay }
    }

    func auraDaysLeft(_ aura: ActiveAura) -> Int { max(0, aura.endDay - data.day) }

    /// True when the relationship is below the floor of the influencer (`Influencer.auraNeeds`): the aura waits.
    func auraWaits(_ aura: ActiveAura) -> Bool {
        guard let needs = Influencer.id(aura.influencerID)?.auraNeeds else { return false }
        return influencerState(aura.influencerID).relationship < needs
    }

    /// `strength = tierScale × relFactor × daysLeft / duration`. 0 when the aura waits for a relationship.
    func auraStrength(_ aura: ActiveAura) -> Double {
        let duration = max(1, aura.endDay - aura.startDay)
        let left = auraDaysLeft(aura)
        guard left > 0, !auraWaits(aura) else { return 0 }
        let scale = Balance.auraTierScale[influencerTier(aura.influencerID)] ?? 1
        let rel = max(0, 1 + Double(influencerState(aura.influencerID).relationship) / Balance.auraRelationship)
        return scale * rel * Double(min(left, duration)) / Double(duration)
    }

    /// The value of one axis of one aura today: magnitude × strength.
    func auraValue(_ aura: ActiveAura, _ axis: AuraAxis) -> Double {
        (aura.effects[axis] ?? 0) * auraStrength(aura)
    }

    /// The sources of one axis, the strongest first, each with its share of the stack. Positive and negative values
    /// are in one list, in the sequence of their size, so opposite effects add to a net value.
    func auraParts(_ axis: AuraAxis) -> [AuraPart] {
        var values: [(id: String, value: Double)] = []
        for aura in activeAuras {
            let value = auraValue(aura, axis)
            if value != 0 { values.append((id: aura.influencerID, value: value)) }
        }
        values.sort { a, b in
            let x = abs(a.value), y = abs(b.value)
            return x != y ? x > y : a.id < b.id
        }
        return values.enumerated().map { n, x in
            AuraPart(influencerID: x.id, axis: axis, value: x.value, share: n < Balance.auraStack.count ? Balance.auraStack[n] : 0)
        }
    }

    /// The total of one axis: the stack, then the clamp to ±25%.
    func auraValue(_ axis: AuraAxis) -> Double {
        guard !data.creator.auras.isEmpty else { return 0 }
        let sum = auraParts(axis).reduce(0) { $0 + $1.counted }
        return min(Balance.auraClamp, max(-Balance.auraClamp, sum))
    }

    /// The factor of one axis on its game rule: `1 + value`. This function is the only reader of the auras for the
    /// rules. It is 1 with no aura.
    func auraMultiplier(_ axis: AuraAxis) -> Double { 1 + auraValue(axis) }

    /// The axes that have a total today, in the sequence of the catalog.
    var auraTotals: [(axis: AuraAxis, value: Double)] {
        AuraAxis.allCases.map { (axis: $0, value: auraValue($0)) }.filter { abs($0.value) >= 0.0005 }
    }

    // MARK: - Start, end, flip

    /// Starts the aura of an influencer. An aura of the same influencer is replaced: it refreshes, and it does not add.
    /// `extra` adds to the catalog magnitudes (an off-script collab adds drama risk).
    func startAura(of id: String, source: AuraSource, days: Int = Balance.auraDays, extra: [AuraAxis: Double] = [:]) {
        guard let person = Influencer.id(id) else { return }
        var effects: [AuraAxis: Double] = [:]
        for effect in person.aura { effects[effect.axis, default: 0] += effect.value }
        for (axis, value) in extra { effects[axis, default: 0] += value }
        effects = effects.filter { $0.value != 0 }
        guard !effects.isEmpty else { return }
        data.creator.auras.removeAll { $0.influencerID == id }
        var aura = ActiveAura(influencerID: id, effects: effects, startDay: data.day, endDay: data.day + max(1, days), source: source)
        // A collab with an influencer who is in a scandal starts flipped.
        if influencerState(id).phase == .scandal { aura = flipped(aura) }
        data.creator.auras.append(aura)
    }

    /// The aura of a collab: 14 days, or 30 days with exclusivity.
    func startCollabAura(_ deal: CollabDeal, offScript: Bool) {
        startAura(of: deal.influencerID, source: .collab,
                  days: deal.exclusivityUntil == nil ? Balance.auraDays : Balance.auraExclusiveDays,
                  extra: offScript ? [.dramaRisk: Balance.auraOffScriptDrama] : [:])
    }

    /// Ends the aura of an influencer at once (a break of an exclusive deal).
    func endAura(of id: String) {
        data.creator.auras.removeAll { $0.influencerID == id }
    }

    /// A scandal of the source: each good effect becomes a bad effect at 50% for the days that remain. A bad effect
    /// stays. A second scandal does not flip the aura again.
    func flipAura(of id: String) {
        guard let i = data.creator.auras.firstIndex(where: { $0.influencerID == id && $0.endDay > data.day }) else { return }
        data.creator.auras[i] = flipped(data.creator.auras[i])
    }

    private func flipped(_ aura: ActiveAura) -> ActiveAura {
        guard aura.flipped != true else { return aura }
        var effects: [AuraAxis: Double] = [:]
        for (axis, value) in aura.effects {
            let good = axis.positiveIsBad ? value < 0 : value > 0
            effects[axis] = good ? -value * Balance.auraFlipShare : value
        }
        var out = ActiveAura(influencerID: aura.influencerID, effects: effects, startDay: aura.startDay, endDay: aura.endDay, source: aura.source)
        out.flipped = true
        return out
    }

    /// End Day: removes each aura that has no days left.
    func aurasEndDay() {
        guard !data.creator.auras.isEmpty else { return }
        let today = data.day
        data.creator.auras.removeAll { $0.endDay <= today }
    }
}

extension AuraSource {
    var label: String {
        switch self {
        case .collab: "Collab"
        case .promo: "Promotion"
        case .friendship: "Public friendship"
        }
    }
}

extension AuraAxis {
    /// What the axis changes, in one sentence.
    var detail: String {
        switch self {
        case .storeTrust: "Store loyalty, and the share of store customers who buy."
        case .collector: "What collectors pay at shows and in the store, and what buyers pay for slabs."
        case .family: "The share of kids and parents at shows and in the store."
        case .hypeSales: "Demand for modern sealed items and packs."
        case .premium: "The sale chance of an item of $200 or more."
        case .dramaRisk: "The chance that a hidden act comes out in a callout."
        }
    }

    /// A value with its sign, in percent: "+12%".
    static func percent(_ value: Double) -> String {
        let p = (value * 100).rounded()
        return p == 0 ? "0%" : String(format: "%+.0f%%", p)
    }
}
