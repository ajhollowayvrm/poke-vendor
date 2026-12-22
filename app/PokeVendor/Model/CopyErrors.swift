import Foundation

// Factory errors on one copy of a card (docs/77-gem-rates-plan.md, Error copies). They come only from a box with the
// factory error batch (`PrintBatch`). An error print (Model/ErrorPrints.swift) is a different thing: a known error of a
// whole print run.

/// A factory error on one copy. The price rule is an estimate that AJ approved (2026-12-22): there is almost no sales data.
enum CopyError: String, Codable, CaseIterable, Hashable {
    case crimp, ink, miscut

    var label: String {
        switch self {
        case .crimp: "Crimped"
        case .ink: "Ink error"
        case .miscut: "Miscut"
        }
    }

    /// What the player reads on the card screen.
    var detail: String {
        switch self {
        case .crimp: "The pack seal pressed a ripple into the card."
        case .ink: "The ink has a flaw from the print sheet."
        case .miscut: "The cut shows a part of the next card."
        }
    }

    /// How often this error comes up among the error copies.
    var share: Double {
        switch self {
        case .crimp: 0.5
        case .ink: 0.3
        case .miscut: 0.2
        }
    }

    /// The price of a raw copy from the price of a normal copy in the same condition. A slab gets no premium.
    func price(_ normal: Double) -> Double {
        switch self {
        case .crimp: normal * 1.1 + 5
        case .ink: normal * 1.3 + 8
        case .miscut: normal * 1.67 + 20
        }
    }

    /// The error limits the grade, but it does not count as wear: a pack-fresh error copy still looks Near Mint.
    func applied(to condition: Condition) -> Condition {
        switch self {
        case .crimp, .ink: return Condition(cut: condition.cut, corners: condition.corners, edges: condition.edges, surface: min(condition.surface, 7.5))
        case .miscut:
            var cut = condition.cut
            let off = Int.random(in: 85...95)
            if Bool.random() { cut.frontLR = Bool.random() ? off : 100 - off } else { cut.frontTB = Bool.random() ? off : 100 - off }
            return Condition(cut: cut, corners: condition.corners, edges: condition.edges, surface: condition.surface)
        }
    }

    static func random() -> CopyError {
        var roll = Double.random(in: 0..<1)
        for error in allCases {
            if roll < error.share { return error }
            roll -= error.share
        }
        return .crimp
    }
}

extension Balance {
    /// The chance that a pack of a factory error box has an error copy.
    static let copyErrorChance = 1.0 / 6
}
