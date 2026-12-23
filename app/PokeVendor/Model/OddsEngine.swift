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
