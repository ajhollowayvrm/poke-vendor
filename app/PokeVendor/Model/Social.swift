import Foundation

// Social media (docs/06-social-media.md).

enum PostType: String, Codable, CaseIterable, Hashable {
    case pullReveal = "Pull reveal", collectionFlex = "Collection flex", hotTake = "Hot take"
    case forSale = "For sale", sponsored = "Sponsored post"
    /// A post about a card show the player will be at (docs/20-card-shows.md). It picks a show, not an item.
    case showPromo = "Show promo"
    /// The record of a live stream in the post list. Streams start from the hub, not from this sheet.
    case stream = "Live stream"
    /// A short-form video (docs/32-short-form-video.md). Shorts post from the series, not from this sheet.
    case short = "Short"
    /// A reply to a callout (docs/35-callouts.md). It posts from the reply sheet, not from the new post sheet.
    case response = "Response"
    /// A post about the next event at the player's store (Model/StoreAttention.swift). It needs no item.
    case storeEvent = "Store event"
    /// A giveaway of one item (docs/58-social-giveaway.md). It posts from its own picker, then runs for days.
    case giveaway = "Giveaway"
    /// An opinion on the market (Model/MarketCalls.swift). It posts from Market calls, not from the new post sheet.
    case marketCall = "Market call"

    var needsItem: Bool { self == .pullReveal || self == .collectionFlex || self == .forSale || self == .giveaway }
    var needsShow: Bool { self == .showPromo }
}

struct SocialPost: Codable, Identifiable, Hashable {
    enum SaleResult: Codable, Hashable {
        case open(cardID: UUID, price: Double)
        case sold(Double)
        case noSale
    }

    var id = UUID()
    let day: Int
    let type: PostType
    let subject: String?
    let views: Int
    let followerChange: Int
    let likes: Int
    let quality: Double
    let timing: Double
    let luck: Double
    var sale: SaleResult?
    /// The influencer who was the guest of this video or stream (Model/Collabs.swift). Nil: no guest.
    var guestID: String?
    /// The verdict line of a quick post about an opening (Model/OpeningVerdict.swift). It is text only: the subject stays
    /// the card, which the repeat check and the price boost read.
    var note: String?
}

struct SponsorOffer: Codable, Identifiable, Hashable {
    var id = UUID()
    let brand: String
    let pay: Double
    let posts: Int
    let days: Int
    let dayOffered: Int
    var accepted = false
    var postsDone = 0
    var deadlineDay: Int?
    /// The company, the sealed product, and the mystery packs of the offer (docs/79-sponsors.md). Optional, so old
    /// saves still load.
    var sponsorID: String?
    var giftProductID: String?
    var mysteryPacks: Int?
    /// A deal that sends mystery boxes: the shop line, or the ID of the creator who sells them, and the count.
    var boxLine: String?
    var boxCreator: String?
    var boxCount: Int?
    /// The day a callout paused the deal (Model/InfluencerCallouts.swift). Nil: the deal runs.
    var pausedDay: Int?

    var hasGoods: Bool { giftProductID != nil || mysteryPacks != nil || sendsBoxes }
    var sendsBoxes: Bool { (boxCount ?? 0) > 0 }
}

/// One change of the burnout meter, so the Social screen can say where it came from.
struct BurnoutChange: Codable, Hashable {
    var day: Int
    /// Fraction of the meter: 0.12 is +12%, and a new day is -0.10.
    var amount: Double
    var cause: String
}

struct SocialState: Codable, Hashable {
    var handle: String?
    var followers = 0
    /// 0 is fresh, 1 is burnt out. Hidden without the analytics upgrade.
    var burnout = 0.0
    /// The hidden track record. Burned followers suppress future reach.
    var authenticity = 0.7
    var posts: [SocialPost] = []
    var offers: [SponsorOffer] = []
    var analytics = false
    var lastPostDay = 0
    /// The giveaway that runs now, and the start day of the last one (docs/58-social-giveaway.md). Optional, so old
    /// saves still load.
    var giveaway: SocialGiveaway?
    var lastGiveawayDay: Int?
    /// The episode giveaways that run now (Model/EpisodeGiveaway.swift).
    var episodeGiveaways: [SocialGiveaway]?
    /// The last changes of the burnout meter, oldest first. Optional, so old saves still load.
    var burnoutLog: [BurnoutChange]?
    /// Standing, watched gifts, and sponsor packs (docs/79-sponsors.md). Optional, so old saves still load.
    var sponsorBook: SponsorBook?

    /// Moves the burnout meter and records the change that happened (after the 0 and 1 limits). Keeps the last 8.
    mutating func addBurnout(_ amount: Double, day: Int, cause: String) {
        let before = burnout
        burnout = min(1, max(0, burnout + amount))
        let change = burnout - before
        guard abs(change) > 0.0001 else { return }
        var log = burnoutLog ?? []
        log.append(BurnoutChange(day: day, amount: change, cause: cause))
        burnoutLog = Array(log.suffix(8))
    }
}

enum FollowerTier {
    static let thresholds = [0, 1_000, 10_000, 100_000, 1_000_000]
    static let unlocks = [
        "Baseline reach only.",
        "Sponsor offers from small brands. Whatnot. Follower tips.",
        "Better trade deals and free product.",
        "Larger sponsor deals. Reach speeds up sales.",
        "Your posts can move a card's price.",
    ]

    static func tier(_ followers: Int) -> Int {
        thresholds.lastIndex { followers >= $0 } ?? 0
    }
}

extension Balance {
    static let analyticsUpgradeCost = 150.0
    /// A show promo post brings this many more visitors to the table (docs/20-card-shows.md).
    static let showPromoVisitorBonus = 1.25
    /// Follower tier 4: a post moves a card's price this much, for this many days (docs/04).
    static let priceBoostFactor = 1.15
    static let priceBoostDays = 7
    /// Follower tier 2: better deals with strangers, and a free product from a sponsor now and then (docs/04).
    static let followerDealBonus = 0.03
    static let freeProductDays = 28
    /// Follower tier 3: the sponsor deals pay more.
    static let bigSponsorFactor = 2.0
}

extension Balance {
    static let postRepeatDays = 14
    static let postRepeatQuality = 0.35
    static let postsWithGain = 3
    static let postGainFloor = 25.0
    static let postGainShare = 0.015
    static let postViralGain = 4.0
}

@MainActor
extension GameStore {
    var social: SocialState { data.social }
    var hasAccount: Bool { data.social.handle != nil }
    var followerTier: Int { FollowerTier.tier(data.social.followers) }

    /// The market trend today. Posting into a hot moment reaches more people.
    var postTiming: Double {
        var r = SeededRandom(seed: UInt64(data.day + 1) &* 49_979_687 &+ 5)
        return 0.6 + Double(r.next()) * 0.9
    }

    func createAccount(_ handle: String) {
        let clean = handle.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "@", with: "")
        guard !clean.isEmpty, !hasAccount else { return }
        data.social.handle = "@" + clean
        data.social.lastPostDay = data.day
        log("You started the account \(data.social.handle!).")
        save()
    }

    func buyAnalytics() {
        guard !data.social.analytics, canAfford(Balance.analyticsUpgradeCost) else { return }
        addLedger(-Balance.analyticsUpgradeCost, .upgrade, "Analytics upgrade")
        data.social.analytics = true
        log("Bought the analytics upgrade.", cash: -Balance.analyticsUpgradeCost)
        save()
    }

    /// Content quality from what the post shows: a big pull posts better than a bulk pull.
    static func contentQuality(type: PostType, value: Double) -> Double {
        switch type {
        case .pullReveal: 0.5 + min(2.6, log10(value + 1) * 1.1)
        case .collectionFlex: 0.4 + min(2.2, log10(value + 1) * 0.9)
        case .hotTake: Double.random(in: 0.4...1.5)
        case .forSale: 0.5 + min(1.2, log10(value + 1) * 0.5)
        // A video of a rip gives a value: the best pull.
        case .sponsored: value > 0 ? 0.5 + min(2.0, log10(value + 1) * 0.9) : 0.8
        case .showPromo, .storeEvent: 0.9
        case .stream, .short, .response: 1.0
        // `value` is the trust in the player's calls, from 0 to about 1.4.
        case .marketCall: 0.7 + min(1.4, value) * 0.7
        // People want a free item: a bigger prize draws more (docs/58-social-giveaway.md).
        case .giveaway: 1.2 + min(2.0, log10(value + 1) * 0.8)
        }
    }

    /// A quick post: a free action (docs/06-social-media.md, Quick posts). `reachFactor` and `gainFactor` change the
    /// reach and the follower limit (a giveaway).
    @discardableResult
    func post(_ type: PostType, subject: String?, value: Double, saleCardID: UUID? = nil, salePrice: Double? = nil,
              showID: UUID? = nil, reachFactor: Double = 1, gainFactor: Double = 1, sponsorVideo: Bool = false,
              note: String? = nil) -> SocialPost? {
        guard hasAccount else { return nil }
        // A creator's feature lifts the next post (Model/Introductions.swift). A store adds reach (Model/StoreAttention.swift).
        let storeFactor = storeSocialFactor
        let reachFactor = reachFactor * (data.perks.creatorBoost ?? 1) * storeFactor
        if data.perks.creatorBoost != nil {
            data.perks.creatorBoost = nil
            log("A creator featured your post.")
        }
        var s = data.social
        let today = data.day
        // A post about the same subject again is old news (docs/06-social-media.md, Limits on growth).
        let repeated = subject != nil && s.posts.contains { $0.subject == subject && today - $0.day < Balance.postRepeatDays }
        let quality = Self.contentQuality(type: type, value: value) * (repeated ? Balance.postRepeatQuality : 1)
        let timing = postTiming
        var luck = exp((Double.random(in: -1...1) + Double.random(in: -1...1)) / 2 * 0.5)
        if Double.random(in: 0..<1) < 0.02 { luck *= Double.random(in: 8...20) }
        let base = 40 + Double(s.followers) * 0.35
        let reach = base * quality * timing * luck * (1 - s.burnout * 0.7) * (0.4 + s.authenticity) * productionQuality * reachFactor
        let views = max(1, Int(reach))
        let gainRate = 0.02 * (quality - 0.7) * (0.5 + s.authenticity)
        // Only the first posts of a day gain followers, and one post gains a small share of the audience. A viral post gains more.
        let postsToday = s.posts.filter { $0.day == today }.count
        let gainLimit = max(Balance.postGainFloor, Double(s.followers) * Balance.postGainShare) * (luck >= 5 ? Balance.postViralGain : 1)
            * gainFactor * storeFactor
        let gain = postsToday >= Balance.postsWithGain ? 0 : min(gainLimit, Double(views) * gainRate)
        let change = Int(gain.rounded()) - (s.burnout > 0.8 ? Int(Double(s.followers) * 0.01) : 0)
        let likes = Int(Double(views) * Double.random(in: 0.04...0.12) * min(2, quality))
        s.followers = max(0, s.followers + change)
        s.addBurnout(quality < 0.9 ? 0.2 : 0.12, day: today, cause: "New post")
        if type == .pullReveal && value >= 50 { s.authenticity = min(1, s.authenticity + 0.02) }
        s.lastPostDay = data.day
        var post = SocialPost(day: data.day, type: type, subject: subject, views: views, followerChange: change,
                              likes: likes, quality: quality, timing: timing, luck: luck)
        if let saleCardID, let salePrice { post.sale = .open(cardID: saleCardID, price: salePrice) }
        post.note = note
        s.posts.append(post)
        data.social = s
        noteAudiencePost(type, cardID: saleCardID)
        if type == .sponsored { fillSponsorDeal(video: sponsorVideo, views: views) }
        if let saleCardID, let salePrice {
            setStatus(saleCardID, .listed(Listing(channel: .social, price: salePrice, dayListed: data.day, insured: false)))
        }
        // A show promo: more people come to the table at that show (docs/20-card-shows.md).
        if type == .showPromo, let showID, let i = data.shows.firstIndex(where: { $0.id == showID }) {
            data.shows[i].promoted = true
        }
        // A store event post: more players at that event (Model/StoreAttention.swift).
        if type == .storeEvent { promoteStoreEvent() }
        // Follower tier 4: a post about a card moves its price for a week (docs/04).
        if followerTier >= 4, type == .pullReveal || type == .collectionFlex, let subject, value > 0 {
            data.priceBoosts[subject] = data.day + Balance.priceBoostDays
            syncMarket()
        }
        log("Posted a \(type.rawValue.lowercased())\(subject.map { ": \($0)" } ?? ""). \(views) views, \(change >= 0 ? "+" : "")\(change) followers.")
        save()
        return post
    }

    private func setStatus(_ id: UUID, _ status: ItemStatus?) {
        for i in data.raw.indices where data.raw[i].id == id { data.raw[i].status = status }
        for i in data.slabs.indices where data.slabs[i].id == id { data.slabs[i].status = status }
    }

    func acceptOffer(_ id: UUID) {
        guard let i = data.social.offers.firstIndex(where: { $0.id == id }),
              !data.social.offers.contains(where: { $0.accepted }) else { return }
        data.social.offers[i].accepted = true
        let offer = data.social.offers[i]
        // The deadline of a deal with goods starts when they arrive.
        data.social.offers[i].deadlineDay = data.day + offer.days + (offer.hasGoods ? Balance.sponsorShipDays : 0)
        sendSponsorGoods(offer)
        log("Accepted a deal with \(offer.brand).")
        save()
    }

    func declineOffer(_ id: UUID) {
        data.social.offers.removeAll { $0.id == id }
        save()
    }

    /// The deal that the player can work on now. A deal that a callout paused is not active.
    var activeDeal: SponsorOffer? { data.social.offers.first { $0.accepted && $0.pausedDay == nil } }

    /// The active deal that a video of a rip can fill. A box deal fills only from its boxes.
    var ripDeal: SponsorOffer? { activeDeal.flatMap { $0.sendsBoxes ? nil : $0 } }

    /// Runs at End Day: burnout recovery, follower decay, sponsor offers, and deadlines.
    func advanceSocial() -> [String] {
        guard hasAccount else { return [] }
        var lines: [String] = []
        let hot = hottestCallout     // read before the copy of `data.social`
        let block = sponsorBlockHeat
        let candidates = sponsorsForOffers
        var missed: [SponsorOffer] = []
        var s = data.social
        s.addBurnout(-0.1, day: data.day, cause: "New day")
        let idle = data.day - s.lastPostDay
        var decay = Double(s.followers) * (idle >= 3 ? 0.01 : 0.003)
        if Double.random(in: 0..<1) < 0.05 {
            decay += Double(s.followers) * 0.02
            if s.followers > 100 { lines.append("An algorithm shift cost you some reach and followers.") }
        }
        s.followers = max(0, s.followers - Int(decay.rounded()))
        for i in s.offers.indices.reversed() {
            let o = s.offers[i]
            if o.accepted, o.pausedDay == nil, let end = o.deadlineDay, data.day > end {
                s.offers.remove(at: i)
                s.authenticity = max(0, s.authenticity - 0.15)
                missed.append(o)
                lines.append("You missed the deadline for the \(o.brand) deal. The deal is off, and it cost you authenticity.")
            } else if !o.accepted, data.day - o.dayOffered > 5 {
                s.offers.remove(at: i)
            }
        }
        let tier = FollowerTier.tier(s.followers)
        // A running series brings sponsors more often (docs/32-short-form-video.md).
        let sponsorChance = 0.12 * (data.shorts.series.isEmpty ? 1 : Balance.seriesSponsorFactor)
        // A pitch that waits holds a place in the inbox.
        if tier >= 1, s.offers.count + sponsorPitches.count < Balance.sponsorOfferLimit, hot < block, Double.random(in: 0..<1) < sponsorChance,
           let sponsor = candidates.randomElement() {
            let offer = makeSponsorOffer(sponsor)
            s.offers.append(offer)
            lines.append("A sponsor offer from \(sponsor.name) is in your inbox: \(sponsorOfferText(offer)) for \(offer.posts) post\(offer.posts == 1 ? "" : "s").")
        }
        data.social = s
        for offer in missed { noteSponsorDeadlineMissed(offer) }
        lines += answerSponsorPitches()
        if let line = sponsorFreeProduct() { lines.append(line) }
        return lines
    }

    /// A for-sale post sells when the followers want it. With a small audience, nothing sells.
    func socialSaleChance(price: Double, market: Double) -> Double {
        let audience = min(1, Double(data.social.followers) / 5_000)
        return min(0.3, audience * 0.3 * exp(-(price / max(market, 0.01) - 1) * 6))
    }

    func markPostSale(cardID: UUID, result: SocialPost.SaleResult) {
        for i in data.social.posts.indices {
            if case .open(let id, _) = data.social.posts[i].sale, id == cardID {
                data.social.posts[i].sale = result
            }
        }
    }
}
