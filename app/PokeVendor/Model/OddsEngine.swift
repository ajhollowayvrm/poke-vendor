import Foundation

// The shared Mystery Pack Odds Engine (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 3).
// This file is pure: it imports only Foundation and uses no app type.

/// A repeatable random generator. The same seed gives the same sequence on each device and in each build.
/// The pack runs and the ambient influencer loop use it. `SeededRandom` (Support/Support.swift) is for art only:
/// its resolution is 1/10,000 and it is not a `RandomNumberGenerator`.
struct SplitMix64: RandomNumberGenerator, Sendable {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// A whole number from 0 to `bound - 1`, with no bias. The engine uses this function and not `Int.random(in:using:)`,
    /// because the method of the standard library can change between Swift versions, and a saved run must not change.
    mutating func below(_ bound: Int) -> Int {
        guard bound > 1 else { return 0 }
        let n = UInt64(bound)
        let limit = UInt64.max - UInt64.max % n
        var value = next()
        while value >= limit { value = next() }
        return Int(value % n)
    }

    /// A number from 0 up to, but not including, 1.
    mutating func unit() -> Double { Double(next() >> 11) / 9_007_199_254_740_992 }

    /// A number in a closed range.
    mutating func double(in range: ClosedRange<Double>) -> Double {
        range.lowerBound + (range.upperBound - range.lowerBound) * unit()
    }

    /// True with the given chance.
    mutating func chance(_ p: Double) -> Bool { unit() < p }

    /// A seed made from parts, for example (run seed, day, influencer). The order of the parts matters.
    static func mix(_ parts: UInt64...) -> UInt64 {
        var h: UInt64 = 0x243F_6A88_85A3_08D3
        for part in parts {
            var g = SplitMix64(seed: h ^ part)
            h = g.next()
        }
        return h
    }

    /// A stable seed part from text. `String.hashValue` changes on each launch, so the engine does not use it.
    static func hash(_ text: String) -> UInt64 {
        var h: UInt64 = 0xCBF2_9CE4_8422_2325
        for byte in text.utf8 { h = (h ^ UInt64(byte)) &* 0x0000_0100_0000_01B3 }
        return h
    }
}

// MARK: - Tiers

/// One tier of a print run: an exact number of units, and the value band of a unit as a multiple of the price.
struct PackTier: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let name: String
    /// The units of this tier in the run.
    let count: Int
    let low: Double
    let high: Double

    /// The mean value of a unit, as a multiple of the price.
    var mean: Double { (low + high) / 2 }
}

/// A ladder as data: the units of each tier for each `multiple` units of a run, and the mean value of the tier.
/// The band of a tier is the mean ±`spread`. The rows go from the base tier to the grail.
struct PackLadder: Hashable, Sendable {
    struct Row: Hashable, Sendable {
        let id: String
        let name: String
        /// The units of this tier in a run of `multiple` units.
        let per: Int
        /// The mean value, as a multiple of the price.
        let mean: Double
        /// The band, when it is not the mean ±`spread`.
        var band: ClosedRange<Double>? = nil

        init(id: String, name: String, per: Int, mean: Double) {
            self.id = id
            self.name = name
            self.per = per
            self.mean = mean
        }

        /// A row with its own band. The mean is the middle of the band.
        init(id: String, name: String, per: Int, low: Double, high: Double) {
            self.id = id
            self.name = name
            self.per = per
            mean = (low + high) / 2
            band = low...high
        }
    }

    let id: String
    let name: String
    /// A run size must be a multiple of this number, so that each tier count is a whole number.
    let multiple: Int
    let rows: [Row]
    var spread = 0.30

    /// The tiers of a run of `size` units. Nil when `size` gives a tier a count that is not a whole number.
    /// `names` replaces the tier names, base tier first (a pack theme has its own names).
    func tiers(size: Int, names: [String]? = nil) -> [PackTier]? {
        guard size > 0, multiple > 0, rows.reduce(0, { $0 + $1.per }) == multiple else { return nil }
        var tiers: [PackTier] = []
        for (i, row) in rows.enumerated() {
            guard (row.per * size) % multiple == 0 else { return nil }
            let name = names.flatMap { i < $0.count ? $0[i] : nil } ?? row.name
            tiers.append(PackTier(id: row.id, name: name, count: row.per * size / multiple,
                                  low: row.band?.lowerBound ?? row.mean * (1 - spread),
                                  high: row.band?.upperBound ?? row.mean * (1 + spread)))
        }
        return tiers
    }

    /// The expected value of one unit, as a multiple of the price.
    var ev: Double { rows.reduce(0) { $0 + Double($1.per) / Double(multiple) * $1.mean } }

    static let standard = PackLadder(id: "standard", name: "Standard", multiple: 500, rows: [
        Row(id: "base", name: "Base", per: 369, mean: 0.4),
        Row(id: "t4", name: "Hit", per: 100, mean: 1.1),
        Row(id: "t3", name: "Big hit", per: 25, mean: 2.5),
        Row(id: "t2", name: "Chase", per: 5, mean: 8),
        Row(id: "grail", name: "Grail", per: 1, mean: 50),
    ])
    static let steady = PackLadder(id: "steady", name: "Steady", multiple: 500, rows: [
        Row(id: "base", name: "Base", per: 313, mean: 0.5),
        Row(id: "t4", name: "Hit", per: 125, mean: 1.0),
        Row(id: "t3", name: "Big hit", per: 50, mean: 1.8),
        Row(id: "t2", name: "Chase", per: 10, mean: 4),
        Row(id: "grail", name: "Grail", per: 2, mean: 15),
    ])
    static let jackpot = PackLadder(id: "jackpot", name: "Jackpot", multiple: 1000, rows: [
        Row(id: "base", name: "Base", per: 869, mean: 0.35),
        Row(id: "t4", name: "Hit", per: 100, mean: 1.2),
        Row(id: "t3", name: "Big hit", per: 25, mean: 3),
        Row(id: "t2", name: "Chase", per: 5, mean: 12),
        Row(id: "grail", name: "Grail", per: 1, mean: 150),
    ])
    /// The three standard ladders. A catalog names a ladder by its ID.
    static let standardLadders: [PackLadder] = [standard, steady, jackpot]
    static func named(_ id: String) -> PackLadder? { standardLadders.first { $0.id == id } }
}

// MARK: - Draws

/// One unit of a run, before its contents are made.
struct PackDraw: Hashable, Sendable {
    /// The position of the sale: the value of `sold` when the unit sold.
    let index: Int
    /// The slot of the unit in the tier multiset. The slots of the first tier come first, then the slots of the second
    /// tier. A run with real units (a player pack) keeps the unit of each slot.
    let slot: Int
    /// The index of the tier in the tier list of the run.
    let tierIndex: Int
    /// The position of the unit in its tier, from 0.
    let ordinal: Int
}

enum OddsError: Error, Hashable, Sendable {
    case noTiers
    case badSize
    /// A tier count is zero or less, or a band is not valid.
    case badTier(String)
    /// The tier counts do not add up to the run size.
    case countMismatch(counts: Int, size: Int)
    /// The run size gives a tier a count that is not a whole number.
    case fractionalCount(size: Int, multiple: Int)
    /// Two tiers have the same ID.
    case duplicateTier(String)

    var text: String {
        switch self {
        case .noTiers: "The run has no tiers."
        case .badSize: "The run size must be 1 or more."
        case .badTier(let id): "The tier \(id) is not valid."
        case .countMismatch(let counts, let size): "The tier counts add up to \(counts), but the run size is \(size)."
        case .fractionalCount(let size, let multiple): "A run of \(size) units is not a multiple of \(multiple)."
        case .duplicateTier(let id): "Two tiers have the ID \(id)."
        }
    }
}

/// The rules of a finite print run. Each function is pure: the same input gives the same result.
enum OddsEngine {
    // MARK: Validation

    /// Nil when the run is valid: each tier has a whole count of 1 or more, and the counts add up to the size.
    static func validate(tiers: [PackTier], size: Int) -> OddsError? {
        guard !tiers.isEmpty else { return .noTiers }
        guard size > 0 else { return .badSize }
        var seen = Set<String>()
        for tier in tiers {
            guard tier.count > 0, tier.low >= 0, tier.high >= tier.low, tier.high > 0 else { return .badTier(tier.id) }
            guard seen.insert(tier.id).inserted else { return .duplicateTier(tier.id) }
        }
        let counts = tiers.reduce(0) { $0 + $1.count }
        return counts == size ? nil : .countMismatch(counts: counts, size: size)
    }

    /// Nil when a run of `size` units on this ladder is valid. A run of 250 units on a ladder of 1:500 gives half a
    /// grail, and this function refuses it.
    static func validate(ladder: PackLadder, size: Int) -> OddsError? {
        guard size > 0 else { return .badSize }
        guard let tiers = ladder.tiers(size: size) else { return .fractionalCount(size: size, multiple: ladder.multiple) }
        return validate(tiers: tiers, size: size)
    }

    // MARK: The shuffle

    /// The first `count` slots of the shuffled run. Entry k is the slot of the unit that sells at position k.
    /// The shuffle is a Fisher-Yates shuffle from the front, so the first k entries do not change when `count` grows.
    static func order(size: Int, seed: UInt64, count: Int? = nil) -> [Int] {
        guard size > 0 else { return [] }
        let wanted = min(size, max(0, count ?? size))
        var slots = Array(0..<size)
        var rng = SplitMix64(seed: seed)
        for i in 0..<wanted where i < size - 1 {
            let j = i + rng.below(size - i)
            if j != i { slots.swapAt(i, j) }
        }
        return Array(slots.prefix(wanted))
    }

    /// The tier and the position in the tier of a slot.
    static func tier(ofSlot slot: Int, tiers: [PackTier]) -> (tierIndex: Int, ordinal: Int)? {
        var start = 0
        for (i, tier) in tiers.enumerated() {
            if slot < start + tier.count { return slot >= start ? (i, slot - start) : nil }
            start += tier.count
        }
        return nil
    }

    /// The unit that sells at position `index`. Nil when the run has no such unit.
    static func draw(tiers: [PackTier], size: Int, seed: UInt64, index: Int) -> PackDraw? {
        guard index >= 0, index < size else { return nil }
        return draws(tiers: tiers, size: size, seed: seed, from: index, count: 1).first
    }

    /// `count` units from position `from`, in the order of sale. It stops at the end of the run.
    static func draws(tiers: [PackTier], size: Int, seed: UInt64, from: Int, count: Int) -> [PackDraw] {
        guard from >= 0, from < size, count > 0 else { return [] }
        let end = min(size, from + count)
        let slots = order(size: size, seed: seed, count: end)
        return (from..<end).compactMap { k in
            tier(ofSlot: slots[k], tiers: tiers).map { PackDraw(index: k, slot: slots[k], tierIndex: $0.tierIndex, ordinal: $0.ordinal) }
        }
    }

    // MARK: Odds

    /// The units of each tier that are not sold yet, in the order of the tier list.
    static func remaining(tiers: [PackTier], size: Int, seed: UInt64, sold: Int) -> [Int] {
        var left = tiers.map(\.count)
        for draw in draws(tiers: tiers, size: size, seed: seed, from: 0, count: min(sold, size)) { left[draw.tierIndex] -= 1 }
        return left
    }

    /// The printed chance of a tier: its count over the run size.
    static func publishedOdds(_ tier: PackTier, size: Int) -> Double {
        size > 0 ? Double(tier.count) / Double(size) : 0
    }

    /// The N of "1:N" for a tier: the run size over the count, rounded.
    static func oneIn(_ tier: PackTier, size: Int) -> Int {
        tier.count > 0 ? max(1, Int((Double(size) / Double(tier.count)).rounded())) : 0
    }

    /// The chance of each tier for the next unit: the units that are left over the unsold units.
    static func liveOdds(tiers: [PackTier], size: Int, seed: UInt64, sold: Int) -> [Double] {
        let unsold = size - sold
        guard unsold > 0 else { return tiers.map { _ in 0 } }
        return remaining(tiers: tiers, size: size, seed: seed, sold: sold).map { Double($0) / Double(unsold) }
    }

    /// The expected value of one unit of a full run, as a multiple of the price.
    static func ev(tiers: [PackTier], size: Int) -> Double {
        guard size > 0 else { return 0 }
        return tiers.reduce(0) { $0 + Double($1.count) / Double(size) * $1.mean }
    }

    /// The expected value of one of the unsold units, as a multiple of the price.
    static func evUnsold(tiers: [PackTier], size: Int, seed: UInt64, sold: Int) -> Double {
        let odds = liveOdds(tiers: tiers, size: size, seed: seed, sold: sold)
        return zip(tiers, odds).reduce(0) { $0 + $1.1 * $1.0.mean }
    }

    /// The NPC sales of one day: the run size times the sell rate times the hype, rounded.
    static func npcSales(size: Int, sellRate: Double, hype: Double) -> Int {
        max(0, Int((Double(size) * sellRate * hype).rounded()))
    }

    // MARK: The band fill

    /// Selects candidates whose total value is in the band from `low` to `high`.
    ///
    /// `values` are the values of the candidates, in ascending order. The result is a list of indexes into `values`.
    /// One candidate can be in the result more than one time: a candidate is a kind of item, not one copy.
    ///
    /// 1. When `minItems` is 1 and a candidate is in the band, the result is one such candidate, selected at random.
    /// 2. If not, the function combines candidates. Each step selects a candidate that fits under `high` and that lets
    ///    the remaining steps get to `low`. It tries again with new random selections when a combination fails.
    /// 3. Nil: the pool cannot fill the band. A run with such a band fails validation at creation.
    static func fill(low: Double, high: Double, values: [Double], rng: inout SplitMix64,
                     minItems: Int = 1, maxItems: Int = 6, attempts: Int = 24) -> [Int]? {
        guard !values.isEmpty, high >= low, high > 0, maxItems >= 1, minItems <= maxItems else { return nil }
        if minItems <= 1 {
            let range = indexRange(values, from: low, through: high)
            if !range.isEmpty { return [range.lowerBound + rng.below(range.count)] }
        }
        guard maxItems >= 2 else { return nil }
        for _ in 0..<attempts {
            if let picks = combine(low: low, high: high, values: values, rng: &rng, minItems: max(1, minItems), maxItems: maxItems) {
                return picks
            }
        }
        return nil
    }

    /// True when the pool can fill the band. It is the check of a run at creation: it uses the same fill as a sale.
    static func canFill(low: Double, high: Double, values: [Double], minItems: Int = 1, maxItems: Int = 6) -> Bool {
        var rng = SplitMix64(seed: 0x5EED)
        return fill(low: low, high: high, values: values, rng: &rng, minItems: minItems, maxItems: maxItems, attempts: 64) != nil
    }

    /// One try to combine candidates into the band.
    private static func combine(low: Double, high: Double, values: [Double], rng: inout SplitMix64,
                                minItems: Int, maxItems: Int) -> [Int]? {
        // The number of items of this try. A different number in each try gives different combinations.
        let wanted = minItems + rng.below(maxItems - minItems + 1)
        var picks: [Int] = []
        var total = 0.0
        while picks.count < maxItems {
            let slotsLeft = max(1, wanted - picks.count)
            let room = high - total
            let need = low - total
            // The item must leave room for the items that the minimum still needs, and it must let the remaining slots
            // get to the low end of the band.
            let mustFollow = max(0, minItems - picks.count - 1)
            let ceiling = mustFollow > 0 ? room - Double(mustFollow) * values[0] : room
            let floor = max(0, need / Double(slotsLeft))
            var range = indexRange(values, from: floor, through: ceiling)
            if range.isEmpty {
                // No item of this size fits. Take the largest item that fits, and go on with more items.
                let under = indexRange(values, from: 0, through: ceiling)
                guard !under.isEmpty else { return nil }
                range = (under.upperBound - 1)..<under.upperBound
            } else if slotsLeft == 1, picks.count + 1 >= minItems {
                // The last item must end in the band.
                let exact = indexRange(values, from: max(0, need), through: room)
                if !exact.isEmpty { range = exact }
            }
            let pick = range.lowerBound + rng.below(range.count)
            picks.append(pick)
            total += values[pick]
            if total >= low, total <= high, picks.count >= minItems { return picks }
            if total > high { return nil }
        }
        return nil
    }

    /// The indexes of the values from `from` through `through` in an ascending list.
    static func indexRange(_ values: [Double], from: Double, through: Double) -> Range<Int> {
        guard through >= from else { return 0..<0 }
        let start = partition(values) { $0 >= from }
        let end = partition(values) { $0 > through }
        return start < end ? start..<end : 0..<0
    }

    /// The first index whose value makes `test` true, in a list where the false values come first.
    private static func partition(_ values: [Double], _ test: (Double) -> Bool) -> Int {
        var low = 0
        var high = values.count
        while low < high {
            let mid = (low + high) / 2
            if test(values[mid]) { high = mid } else { low = mid + 1 }
        }
        return low
    }
}
