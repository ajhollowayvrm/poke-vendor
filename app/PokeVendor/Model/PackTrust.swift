import Foundation

// The Trust Score of the player as a pack seller (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 9, Transparency and
// Trust Score). The score is derived from the reviews, the lies that came out, the disclosure of the last runs, and
// the units sold. No field holds the score.

extension Balance {
    /// The weights of the five parts. They add up to 1.
    static let trustWeightValue = 0.30
    static let trustWeightReviews = 0.25
    static let trustWeightHonesty = 0.25
    static let trustWeightOpen = 0.10
    static let trustWeightHistory = 0.10
    /// The value part: a review counts `got / paid` up to this cap.
    static let trustValueCap = 1.5
    /// The value part starts with this number of reviews at this value, and a full score needs this mean.
    static let trustValuePriorCount = 10.0
    static let trustValuePrior = 0.5
    static let trustValueFull = 0.9
    /// The review part starts with this number of reviews at this number of stars.
    static let trustReviewPriorCount = 5.0
    static let trustReviewPrior = 3.0
    /// Each lie that came out in this number of days takes this much from the honesty part.
    static let trustLieDays = 90
    static let trustLieCost = 0.35
    /// The open part: the score of each disclosure, and the number of runs that count.
    static let trustOpenRuns = 5
    static func trustOpenScore(_ d: Disclosure) -> Double {
        switch d {
        case .none: 0
        case .tiers: 0.5
        case .fullOdds: 0.9
        case .fullOddsLive: 1.0
        }
    }
    /// The history part is full at this number of units sold.
    static let trustHistoryUnits = 300.0
    /// The largest run for a trust below each limit, lowest limit first. Above the last limit: `packMaxSize`.
    static let packRunLimits: [(below: Double, units: Int)] = [(40, 20), (60, 50), (75, 150)]
}

/// The five parts of the score, each from 0 to 1.
struct PackTrustParts: Hashable {
    let value: Double
    let reviews: Double
    let honesty: Double
    let open: Double
    let history: Double

    /// 0 to 100.
    var score: Double {
        100 * (Balance.trustWeightValue * value + Balance.trustWeightReviews * reviews + Balance.trustWeightHonesty * honesty
               + Balance.trustWeightOpen * open + Balance.trustWeightHistory * history)
    }
}

@MainActor
extension GameStore {
    /// The number of reviews, the sum of their stars, and the sum of their capped values. It includes the reviews that
    /// left the list.
    private var packReviewSums: (n: Double, stars: Double, value: Double) {
        let seller = data.creator.packSeller
        var n = Double(seller.oldReviews)
        var stars = Double(seller.oldStars)
        var value = seller.oldValue
        for r in data.creator.reviews {
            n += 1
            stars += Double(r.stars)
            value += Self.cappedValue(paid: r.paid, got: r.got)
        }
        return (n, stars, value)
    }

    static func cappedValue(paid: Double, got: Double) -> Double {
        paid > 0 ? min(Balance.trustValueCap, max(0, got / paid)) : 0
    }

    var packTrustParts: PackTrustParts {
        let sums = packReviewSums
        let seller = data.creator.packSeller
        let value = (sums.value + Balance.trustValuePriorCount * Balance.trustValuePrior)
            / (sums.n + Balance.trustValuePriorCount) / Balance.trustValueFull
        let reviews = (sums.stars + Balance.trustReviewPriorCount * Balance.trustReviewPrior) / (sums.n + Balance.trustReviewPriorCount) / 5
        let from = data.day - Balance.trustLieDays
        let lies = seller.discoveredLies.filter { $0 > from }.count
        let last = seller.disclosures.suffix(Balance.trustOpenRuns)
        let open = last.isEmpty ? 0 : last.reduce(0) { $0 + Balance.trustOpenScore($1) } / Double(last.count)
        return PackTrustParts(value: min(1, max(0, value)), reviews: min(1, max(0, reviews)),
                              honesty: min(1, max(0, 1 - Balance.trustLieCost * Double(lies))), open: open,
                              history: min(1, Double(seller.unitsSold) / Balance.trustHistoryUnits))
    }

    /// The Trust Score, 0 to 100. A new seller has about 57.
    var packTrust: Double { packTrustParts.score }

    /// The mean stars of the pack reviews, with the prior of the review part. A new seller has 3.0.
    var packRating: Double {
        let sums = packReviewSums
        return (sums.stars + Balance.trustReviewPriorCount * Balance.trustReviewPrior) / (sums.n + Balance.trustReviewPriorCount)
    }

    /// The largest run that the player can publish now.
    var packRunLimit: Int {
        let trust = packTrust
        for limit in Balance.packRunLimits where trust < limit.below { return limit.units }
        return Balance.packMaxSize
    }

    /// The trust that the next run limit needs. Nil: the player has the largest limit.
    var packNextLimit: (trust: Double, units: Int)? {
        let trust = packTrust
        let limits = Balance.packRunLimits
        guard let i = limits.firstIndex(where: { trust < $0.below }) else { return nil }
        return (limits[i].below, i + 1 < limits.count ? limits[i + 1].units : Balance.packMaxSize)
    }
}
