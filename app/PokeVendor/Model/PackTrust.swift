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
    /// Perk 24 (Inez, `PerkID.verifiedOdds`): the days between two requests, the units that she buys, the days in
    /// which no lie came out, the least `ev / price`, the trust that the seal adds, and the days that the seal lasts.
    static let oddsSealRequestDays = 60
    static let oddsSealUnits = 3
    static let oddsSealLieDays = 90
    static let oddsSealRatio = 0.7
    static let oddsSealTrust = 10.0
    static let oddsSealDays = 60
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

    /// The Trust Score, 0 to 100. A new seller has about 57. The Verified Odds seal adds to it, up to 100.
    var packTrust: Double { min(100, packTrustParts.score + (hasOddsSeal ? Balance.oddsSealTrust : 0)) }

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

// MARK: - Perk 24: the Verified Odds seal

@MainActor
extension GameStore {
    /// The player has the seal now.
    var hasOddsSeal: Bool { (data.creator.packSeller.sealUntil ?? -1) >= data.day }

    /// The influencer who gives the seal. The catalog names the owner of the perk.
    var oddsSealOwner: Influencer? { Influencer.catalog.first { $0.perk.id == .verifiedOdds && !$0.perk.flavor } }

    /// A lie that came out takes the seal away.
    func removeOddsSeal() {
        guard data.creator.packSeller.sealUntil != nil else { return }
        data.creator.packSeller.sealUntil = nil
    }

    /// The run that the owner of the perk tests: the open run with the most units left.
    private var oddsSealPack: PlayerPack? {
        openPlayerPacks.filter { pack in
            guard let run = packRun(pack.runID) else { return false }
            return run.size - run.sold >= Balance.oddsSealUnits
        }.max { a, b in
            (packRun(a.runID).map { $0.size - $0.sold } ?? 0) < (packRun(b.runID).map { $0.size - $0.sold } ?? 0)
        }
    }

    /// Why the player cannot ask for the seal now. Nil: the player can.
    var oddsSealBlock: String? {
        guard let owner = oddsSealOwner else { return "Nobody gives this seal." }
        if !perkActive(.verifiedOdds) {
            return "\(owner.name) tests your packs at a relationship of \(owner.perk.needs ?? Balance.perkRelationship) or more."
        }
        if hasOddsSeal { return "You have the seal until \(GameCalendar.date(data.creator.packSeller.sealUntil ?? data.day).shortText)." }
        if let last = data.creator.packSeller.sealRequestDay, data.day - last < Balance.oddsSealRequestDays {
            return "\(owner.name) tests your packs one time each \(Balance.oddsSealRequestDays) days. \(Balance.oddsSealRequestDays - (data.day - last)) days left."
        }
        if oddsSealPack == nil { return "You need a run on sale with \(Balance.oddsSealUnits) units or more." }
        return nil
    }

    /// The owner of the perk buys 3 units of an open run at the price, as a sale. The test passes when the listing
    /// has no lie, no lie came out in the last 90 days, and the pack gives 70% of its price or more.
    /// Returns one line for the screen.
    @discardableResult
    func requestOddsSeal() -> String {
        if let block = oddsSealBlock { return block }
        guard let owner = oddsSealOwner, let pack = oddsSealPack else { return "" }
        let today = data.day
        // The numbers of the listing, before the test units leave the run.
        let honest = pack.lies.isEmpty && pack.disclosure != .none
        let recentLie = data.creator.packSeller.discoveredLies.contains { $0 > today - Balance.oddsSealLieDays }
        let ratio = packStats(pack).ratio
        var bought = 0
        var paid = 0.0
        for _ in 0..<Balance.oddsSealUnits {
            guard let sale = sellPackUnit(pack.id, channel: .online) else { break }
            bought += 1
            paid += sale.paid
        }
        data.creator.packSeller.sealRequestDay = today
        touchInfluencer(owner.id)
        let pass = bought == Balance.oddsSealUnits && honest && !recentLie && ratio >= Balance.oddsSealRatio
        var out = "\(owner.name) bought \(bought) \(bought == 1 ? "unit" : "units") of \(pack.name) for \(money(paid)) and counted the run. "
        if pass {
            data.creator.packSeller.sealUntil = today + Balance.oddsSealDays
            rememberInfluencer(owner.id, "They gave your packs the Verified Odds seal.")
            out += "The odds are real. You have the Verified Odds seal for \(Balance.oddsSealDays) days: trust +\(Int(Balance.oddsSealTrust))."
        } else {
            let why = !honest ? (pack.disclosure == .none ? "The listing shows no odds." : "The listing does not show the real odds.")
                : recentLie ? "A false claim on your listings came out in the last \(Balance.oddsSealLieDays) days."
                : bought < Balance.oddsSealUnits ? "The run had too few units."
                : "The pack gives less than \(Int(Balance.oddsSealRatio * 100))% of its price."
            rememberInfluencer(owner.id, "They tested your packs. No seal.")
            out += "No seal. \(why)"
        }
        log(out)
        saveNow()
        return out
    }
}
