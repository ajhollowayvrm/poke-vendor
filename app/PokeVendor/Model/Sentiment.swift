import Foundation

// The audience sentiment (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 10, row 3). The save has one value for each
// audience segment, from -100 to +100 (`CreatorEconomy.sentiment`). The reviews of the player packs and the callouts
// move a value. Each value goes back to 0 with time. `sentimentDemand(_:)` is the only reader for the game rules.

extension Balance {
    static let sentimentRange = -100.0...100.0
    /// The change from one pack review, by stars. The segments of the unit share the change.
    static let sentimentReview: [Int: Double] = [1: -2, 2: -1, 3: 0, 4: 0.5, 5: 1]
    /// A callout from an influencer starts. The largest segment of the niche gets this change, times the heat factor
    /// of the tier and the legitimacy factor. The other segments get a share of it.
    static let sentimentCalloutStart = -6.0
    /// The legitimacy factor is `sentimentLegitBase + (1 - sentimentLegitBase) × legit`.
    static let sentimentLegitBase = 0.5
    /// A callout about the player ends. The player won, or the callout stayed: the change at a peak heat of 100.
    static let sentimentCalloutWon = 6.0
    static let sentimentCalloutLost = -8.0
    /// A side in a feud between two influencers: the niche of the side of the player, and the niche of the other side.
    static let sentimentSideFor = 3.0
    static let sentimentSideAgainst = -2.0
    /// The share of each value that goes away each day. A value below the floor becomes 0.
    static let sentimentDecay = 0.04
    static let sentimentFloor = 0.5
    /// The demand change at a sentiment of 100. At -100 the demand goes down by the same share.
    static let sentimentDemand = 0.2
}

@MainActor
extension GameStore {
    /// The sentiment of one segment, -100 to +100.
    func sentiment(_ segment: Segment) -> Double { data.creator.sentiment.values[segment.rawValue] ?? 0 }

    /// The only reader for the game rules: the demand multiplier for a product that speaks to these segments.
    /// The weights do not need to add up to 1. With no weights, the result is 1.
    func sentimentDemand(_ weights: [Segment: Double]) -> Double {
        let sum = weights.values.reduce(0) { $0 + max(0, $1) }
        guard sum > 0 else { return 1 }
        let mood = Segment.allCases.reduce(0.0) { $0 + max(0, weights[$1] ?? 0) / sum * sentiment($1) }
        return 1 + Balance.sentimentDemand * mood / 100
    }

    /// Adds `amount × weight` to each segment. The caller gives weights with the scale that it needs. The caller saves.
    func addSentiment(_ weights: [Segment: Double], amount: Double) {
        guard amount != 0 else { return }
        var values = data.creator.sentiment.values
        // The order of the segments is fixed, so the result does not depend on the order of a dictionary.
        for segment in Segment.allCases {
            guard let weight = weights[segment], weight > 0 else { continue }
            let next = (values[segment.rawValue] ?? 0) + amount * weight
            values[segment.rawValue] = min(Balance.sentimentRange.upperBound, max(Balance.sentimentRange.lowerBound, next))
        }
        data.creator.sentiment.values = values
    }

    /// The weights of a niche for a public event: the largest segment has a weight of 1.
    func sentimentWeights(niche: [Segment: Double]) -> [Segment: Double] {
        guard let top = niche.values.max(), top > 0 else { return [:] }
        return niche.mapValues { max(0, $0) / top }
    }

    /// The segments of the items of one pack unit. The weights add up to 1. Call it before the items leave the Inventory.
    func sentimentSegments(ofItems ids: [UUID]) -> [Segment: Double] {
        var totals: [Segment: Double] = [:]
        for id in ids {
            for (segment, weight) in audienceSegments(ofItem: id) { totals[segment, default: 0] += weight }
        }
        let sum = totals.values.reduce(0, +)
        guard sum > 0 else { return [:] }
        return totals.mapValues { $0 / sum }
    }

    /// A review of a player pack moves the sentiment of the segments of the unit.
    func sentimentReview(stars: Int, segments: [Segment: Double]) {
        addSentiment(segments.isEmpty ? playerAudience : segments, amount: Balance.sentimentReview[stars] ?? 0)
    }

    /// A callout from an influencer about the player starts: the audience of the accuser thinks less of the player.
    func sentimentCalloutStart(influencerID id: String, legit: Double) {
        guard let person = Influencer.id(id) else { return }
        let factor = Balance.calloutTierRule(influencerTier(id)).heatFactor
            * (Balance.sentimentLegitBase + (1 - Balance.sentimentLegitBase) * min(1, max(0, legit)))
        addSentiment(sentimentWeights(niche: person.niche), amount: Balance.sentimentCalloutStart * factor)
    }

    /// A callout about the player ends. An influencer speaks to the niche. Each other accuser speaks to the audience
    /// of the player.
    func sentimentCalloutEnd(_ c: Callout, won: Bool) {
        guard c.target == .player else { return }
        var niche = playerAudience
        if case .influencer(let id) = c.accuser, let person = Influencer.id(id) { niche = person.niche }
        let amount = (won ? Balance.sentimentCalloutWon : Balance.sentimentCalloutLost) * min(100, max(0, c.peak)) / 100
        addSentiment(sentimentWeights(niche: niche), amount: amount)
    }

    /// The daily step: each value goes back to 0. It runs inside End Day, so it never calls `save()`.
    func sentimentEndDay() {
        var values = data.creator.sentiment.values
        for (key, value) in values {
            let next = value * (1 - Balance.sentimentDecay)
            values[key] = abs(next) < Balance.sentimentFloor ? nil : next
        }
        data.creator.sentiment.values = values
    }

    /// The rows for the screen: each segment with a value that is not 0, the largest change first.
    var sentimentRows: [(segment: Segment, value: Double)] {
        Segment.allCases.map { ($0, sentiment($0)) }.filter { abs($0.1) >= Balance.sentimentFloor }
            .sorted { abs($0.1) > abs($1.1) }.map { (segment: $0.0, value: $0.1) }
    }
}
