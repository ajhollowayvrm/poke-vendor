import Foundation

// The influencer roster (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 4). The catalog is data
// (Model/InfluencerCatalog.swift) and is not saved. `creator.influencers` holds the state of each influencer.
// This file has the types, the start state, the relationship rules, and the audience vector of the player.

extension Balance {
    /// The relationship moves 1 toward 0 each `relationshipDecayEvery` days, after `relationshipIdleDays` days with no contact.
    static let relationshipIdleDays = 14
    static let relationshipDecayEvery = 7
    static let relationshipRange = -100...100
    /// The memory of an influencer keeps this many lines.
    static let influencerMemory = 12
    /// The audience vector of the player reads this many days.
    static let audienceDays = 60
    /// The weight of the equal start vector, for each segment. One post or one sale has a weight of 1.
    static let audiencePrior = 1.0
}

/// An audience segment. The niche of an influencer and the audience of the player use the same segments.
enum Segment: String, Codable, CaseIterable, Hashable, Sendable {
    case family, vintage, sealed, hype, slab, bargain

    var label: String {
        switch self {
        case .family: "Family"
        case .vintage: "Vintage"
        case .sealed: "Sealed"
        case .hype: "Hype"
        case .slab: "Slabs"
        case .bargain: "Bargain"
        }
    }
}

/// The reach tier. The followers of today set it, so a Micro can become a Mid.
enum ReachTier: String, CaseIterable, Hashable, Sendable {
    case micro, mid, macro, mega

    var label: String {
        switch self {
        case .micro: "Micro"
        case .mid: "Mid"
        case .macro: "Macro"
        case .mega: "Mega"
        }
    }

    /// The followers at which the tier starts.
    var floor: Int {
        switch self {
        case .micro: 0
        case .mid: 50_000
        case .macro: 250_000
        case .mega: 1_000_000
        }
    }

    /// The days from the start of one pack drop to the next (plan section 4A, Pack runs).
    var dropCadence: Int {
        switch self {
        case .micro: 35
        case .mid: 28
        case .macro: 21
        case .mega: 14
        }
    }

    static func of(followers: Int) -> ReachTier { allCases.last { followers >= $0.floor } ?? .micro }
}

/// The values that each influencer of one archetype starts with (plan section 4A, Archetype values).
struct Archetype: Hashable, Sendable {
    let id: String
    let label: String
    /// A post each N days.
    let postEvery: Int
    let volatility: Double
    let startTrust: Int
    /// Where the influencer appears.
    let venues: [String]

    static let megaRipper = Archetype(id: "megaRipper", label: "Mega Ripper", postEvery: 1, volatility: 0.6, startTrust: 60, venues: ["Large shows"])
    static let drama = Archetype(id: "drama", label: "Drama and commentary", postEvery: 2, volatility: 0.8, startTrust: 45, venues: ["Large shows"])
    static let risingStar = Archetype(id: "risingStar", label: "Rising Star", postEvery: 2, volatility: 0.5, startTrust: 65, venues: ["Shows", "Stores"])
    static let comedyDuo = Archetype(id: "comedyDuo", label: "Comedy duo", postEvery: 3, volatility: 0.7, startTrust: 60, venues: ["Large shows"])
    static let family = Archetype(id: "family", label: "Family", postEvery: 3, volatility: 0.15, startTrust: 80, venues: ["Stores", "Family shows"])
    static let bargainHunter = Archetype(id: "bargainHunter", label: "Bargain Hunter", postEvery: 3, volatility: 0.4, startTrust: 70, venues: ["Flea market"])
    static let gradingGuru = Archetype(id: "gradingGuru", label: "Grading Guru", postEvery: 4, volatility: 0.2, startTrust: 75, venues: ["Shows"])
    static let artBinder = Archetype(id: "artBinder", label: "Art and binder creator", postEvery: 4, volatility: 0.2, startTrust: 75, venues: ["Stores", "Shows"])
    static let vintageExpert = Archetype(id: "vintageExpert", label: "Vintage Expert", postEvery: 5, volatility: 0.2, startTrust: 80, venues: ["Shows"])
    static let marketAnalyst = Archetype(id: "marketAnalyst", label: "Market Analyst", postEvery: 7, volatility: 0.25, startTrust: 65, venues: ["Auctions", "Shows"])
    static let sealedInvestor = Archetype(id: "sealedInvestor", label: "Sealed investor", postEvery: 7, volatility: 0.25, startTrust: 65, venues: ["Auctions", "Shows"])
    static let luxury = Archetype(id: "luxury", label: "Luxury and high roller", postEvery: 7, volatility: 0.4, startTrust: 55, venues: ["Auctions"])
    static let oldSchool = Archetype(id: "oldSchool", label: "Old-School Collector", postEvery: 7, volatility: 0.2, startTrust: 80, venues: ["Stores", "Shows"])
    static let watchdog = Archetype(id: "watchdog", label: "Consumer watchdog", postEvery: 7, volatility: 0.15, startTrust: 95, venues: ["Shows"])
}

/// The base magnitude of one aura axis (plan section 4, Aura table). Section 6 multiplies it by the strength.
struct AuraEffect: Hashable, Sendable {
    let axis: AuraAxis
    let value: Double
}

extension AuraAxis {
    /// The only labels that the UI shows for the axes.
    var label: String {
        switch self {
        case .storeTrust: "Store trust"
        case .collector: "Collector"
        case .family: "Family"
        case .hypeSales: "Hype sales"
        case .premium: "Premium"
        case .dramaRisk: "Drama risk"
        }
    }

    /// True when a positive value is bad for the player.
    var positiveIsBad: Bool { self == .dramaRisk }
}

/// How an influencer calls a person out. Section 8 uses the label in the text of a callout.
struct CalloutStyle: Hashable, Sendable {
    let label: String
}

enum PerkID: String, CaseIterable, Hashable, Sendable {
    case viralChance, packViews, spotFakes, vintageBuyers, gemChance, gradingFee, extraCall, packEV, familyTraffic
    case kidDefense, buryRumor, rumorWarning, thriftDeals, fleaHaggle, wealthyBuyers, privateBuyer, cheapForever
    case collabGain, fairTrades, storeLoyalty, spotReseals, packArt, softBadPacks, verifiedOdds
}

/// The perk of an influencer. A flavor perk is text only: it has no mechanic, and the UI shows it as a description.
struct Perk: Hashable, Sendable {
    let id: PerkID
    let label: String
    /// What the perk does, in one sentence.
    let detail: String
    var flavor = false
    /// The relationship at which the perk is active. Nil: the standard rule (`Balance.perkRelationship`, or a recent collab).
    var needs: Int? = nil
}

/// The mystery pack of an influencer (plan section 7). `ladder` is the ID of a standard ladder (`PackLadder.named`).
/// `tierNames` go from the base tier to the grail.
struct PackTheme: Hashable, Sendable {
    let title: String
    let ladder: String
    let price: Double
    let runSize: Int
    var limited = false
    let pool: PoolFilter
    let tierNames: [String]
    /// One line about the contents, for the listing.
    let blurb: String

    /// A limited run is a numbered edition (Model/PackEditions.swift). A run that restocks has no editions.
    var editions: EditionTerms? { limited ? .limitedDrop : nil }

    /// The tiers of one run. Nil: the ladder does not exist, or the run size does not fit it.
    var tiers: [PackTier]? { PackLadder.named(ladder)?.tiers(size: runSize, names: tierNames) }
}

/// One influencer of the catalog. To add an influencer, add one entry to `Influencer.catalog`.
struct Influencer: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let handle: String
    let archetype: Archetype
    /// The tier at the start. `GameStore.influencerTier` gives the tier of today.
    let tier: ReachTier
    /// The followers at the start. The hype of a pack run compares the followers of today with this number.
    let reach: Int
    let trust: Int
    let volatility: Double
    /// The share of each segment in the audience. The shares add up to 1.
    let niche: [Segment: Double]
    let aura: [AuraEffect]
    /// The relationship from which the aura applies. Nil: no floor.
    var auraNeeds: Int? = nil
    let startRelationship: Int
    /// The flat collab fee. A range of zero: the influencer takes no fee.
    let priceRange: ClosedRange<Double>
    let pack: PackTheme
    let calloutStyle: CalloutStyle
    let perk: Perk
    var startPhase = CareerPhase.peak
    let circle: [String]
    let rivals: [String]
    let personality: String

    init(id: String, name: String, handle: String, archetype: Archetype, tier: ReachTier, reach: Int, trust: Int? = nil,
         volatility: Double? = nil, niche: [Segment: Double], aura: [AuraEffect], auraNeeds: Int? = nil, startRelationship: Int,
         priceRange: ClosedRange<Double>, pack: PackTheme, calloutStyle: String, perk: Perk, startPhase: CareerPhase = .peak,
         circle: [String], rivals: [String], personality: String) {
        self.id = id
        self.name = name
        self.handle = handle
        self.archetype = archetype
        self.tier = tier
        self.reach = reach
        self.trust = trust ?? archetype.startTrust
        self.volatility = volatility ?? archetype.volatility
        self.niche = niche
        self.aura = aura
        self.auraNeeds = auraNeeds
        self.startRelationship = startRelationship
        self.priceRange = priceRange
        self.pack = pack
        self.calloutStyle = CalloutStyle(label: calloutStyle)
        self.perk = perk
        self.startPhase = startPhase
        self.circle = circle
        self.rivals = rivals
        self.personality = personality
    }

    private static let byID: [String: Influencer] = Dictionary(catalog.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })

    static func id(_ id: String) -> Influencer? { byID[id] }

    /// The segments of the niche, largest first, with a share of 15% or more.
    var mainSegments: [Segment] {
        Segment.allCases.filter { (niche[$0] ?? 0) >= 0.15 }.sorted { (niche[$0] ?? 0) > (niche[$1] ?? 0) }
    }

    var nicheText: String { mainSegments.map(\.label).joined(separator: " · ") }

    var feeText: String {
        priceRange.upperBound <= 0 ? "Takes no fee" : "\(money(priceRange.lowerBound)) to \(money(priceRange.upperBound))"
    }

    /// The state of an influencer who has no saved state.
    var startState: InfluencerState {
        var state = InfluencerState()
        state.relationship = startRelationship
        state.followers = reach
        state.trust = Double(trust)
        state.phase = startPhase
        return state
    }
}

/// One action on the detail screen of an influencer. `reason` says why the action is locked. Nil: the player can do it.
struct InfluencerAction: Identifiable, Hashable {
    enum Kind: Hashable { case follow, unfollow, packDrop, collab, filmCollab, cancelCollab, favors, oddsSeal }

    let kind: Kind
    let title: String
    let icon: String
    var reason: String?

    var id: Kind { kind }
}

@MainActor
extension GameStore {
    // MARK: - State

    /// The state of an influencer. A catalog ID with no saved state gets the start state.
    func influencerState(_ id: String) -> InfluencerState {
        data.creator.influencers[id] ?? Influencer.id(id)?.startState ?? InfluencerState()
    }

    /// Changes the state of an influencer of the catalog. An ID that is not in the catalog changes nothing.
    func updateInfluencer(_ id: String, _ change: (inout InfluencerState) -> Void) {
        guard let person = Influencer.id(id) else { return }
        var state = influencerState(id)
        change(&state)
        // The balance cap (plan section 16): the followers of an influencer stay below a multiple of the catalog reach.
        // The fee tier, the reach of a promotion, and the heat of a callout all read the followers.
        state.followers = min(state.followers, person.reach * Balance.influencerFollowerCeiling)
        data.creator.influencers[id] = state
    }

    /// Gives each influencer of the catalog a state. It changes no state that exists, so each launch can call it.
    /// The first pack drop of each influencer starts on a day in the first drop cadence, from the seed of the run.
    func seedInfluencers() {
        for person in Influencer.catalog where data.creator.influencers[person.id] == nil {
            var state = person.startState
            var rng = SplitMix64(seed: SplitMix64.mix(data.marketSeed, SplitMix64.hash(person.id), 0x5EED))
            state.phaseDay = data.day
            // The idle time of the relationship decay starts at the day of the seed.
            state.lastContactDay = data.day
            state.nextRunDay = data.day + 2 + rng.below(person.tier.dropCadence)
            data.creator.influencers[person.id] = state
        }
    }

    /// The reach tier of an influencer today.
    func influencerTier(_ id: String) -> ReachTier { ReachTier.of(followers: influencerState(id).followers) }

    var followedInfluencers: [Influencer] { Influencer.catalog.filter { influencerState($0.id).followed } }

    // MARK: - Relationship

    /// Adds a line to the memory of an influencer. The detail screen shows the memory as the history.
    func rememberInfluencer(_ id: String, _ text: String) {
        updateInfluencer(id) { state in
            state.memory.append("\(GameCalendar.date(data.day).shortText): \(text)")
            if state.memory.count > Balance.influencerMemory { state.memory.removeFirst(state.memory.count - Balance.influencerMemory) }
        }
    }

    /// Records a contact with an influencer today. A contact stops the decay of the relationship for 14 days.
    func touchInfluencer(_ id: String) {
        updateInfluencer(id) { state in
            state.lastContactDay = data.day
            state.met = true
        }
    }

    /// Changes the relationship with an influencer. The result stays in -100 to +100. It counts as a contact.
    /// `note` goes into the history of the influencer.
    func changeRelationship(_ id: String, by amount: Int, note: String? = nil) {
        guard Influencer.id(id) != nil else { return }
        updateInfluencer(id) { state in
            state.relationship = min(Balance.relationshipRange.upperBound, max(Balance.relationshipRange.lowerBound, state.relationship + amount))
            state.lastContactDay = data.day
            state.met = true
        }
        if let note { rememberInfluencer(id, "\(note) (\(amount >= 0 ? "+" : "")\(amount))") }
    }

    /// Why the player cannot follow an influencer, or nil.
    func followBlock(_ id: String) -> String? {
        if !hasAccount { return "Start a social account first." }
        if influencerState(id).phase == .retired { return "This creator retired." }
        return nil
    }

    func followInfluencer(_ id: String) {
        guard followBlock(id) == nil, !influencerState(id).followed else { return }
        updateInfluencer(id) { state in
            state.followed = true
            state.met = true
        }
        save()
    }

    func unfollowInfluencer(_ id: String) {
        guard influencerState(id).followed else { return }
        updateInfluencer(id) { $0.followed = false }
        save()
    }

    /// The daily step of the relationships: 1 toward 0 each 7 days, after 14 days with no contact.
    func influencerRelationshipsEndDay() {
        let today = data.day
        for person in Influencer.catalog {
            let state = influencerState(person.id)
            guard state.relationship != 0 else { continue }
            let idle = today - (state.lastContactDay ?? 0)
            guard idle > Balance.relationshipIdleDays, (idle - Balance.relationshipIdleDays) % Balance.relationshipDecayEvery == 0 else { continue }
            updateInfluencer(person.id) { $0.relationship += $0.relationship > 0 ? -1 : 1 }
        }
    }

    /// The daily step of the influencers. It runs after `rivalsEndDay`. The ambient loop
    /// (Model/InfluencerAmbient.swift) gives the posts, the heat, the scandals, and the weekly steps.
    func influencersEndDay() -> [String] {
        influencerRelationshipsEndDay()
        sentimentEndDay()
        // The collabs: a missed deal, and a scandal after a collab (Model/Collabs.swift). Then the old favors.
        var lines = collabsEndDay()
        influencerFavorsEndDay()
        aurasEndDay()
        // The ambient loop. The drop step (pause, flop, and the start of a run, Model/InfluencerPacks.swift) runs
        // after it, so a scandal of this night pauses the run on the same night.
        var events: [AmbientEvent] = []
        ambientEndDay(&events)
        lines += dropsEndDay(&events)
        // The rival events share the news and its daily caps (Model/RivalArcs.swift).
        lines += publishAmbient(events + takeRivalEvents())
        lines += dropInsEndDay()
        return lines
    }

    /// The actions on the detail screen of an influencer, each with the reason when it is locked.
    /// A later phase adds its actions here (a collab, a favor), so the screen has one list.
    func influencerActions(_ id: String) -> [InfluencerAction] {
        guard Influencer.id(id) != nil else { return [] }
        let state = influencerState(id)
        var actions: [InfluencerAction] = []
        if state.followed {
            actions.append(InfluencerAction(kind: .unfollow, title: "Unfollow", icon: "person.badge.minus"))
        } else {
            actions.append(InfluencerAction(kind: .follow, title: "Follow", icon: "person.badge.plus", reason: followBlock(id)))
        }
        if let run = influencerRun(id) {
            actions.append(InfluencerAction(kind: .packDrop, title: "See the pack drop ·\u{00A0}\(money(run.price))", icon: "shippingbox"))
        }
        // Collabs and favors (Model/Collabs.swift, Model/FavorLedger.swift).
        if let deal = scheduledCollab(id) {
            if deal.day <= data.day {
                actions.append(InfluencerAction(kind: .filmCollab, title: "Make the \(deal.format.label.lowercased())", icon: deal.format.icon,
                                                reason: collabRunBlock(deal)))
            } else {
                actions.append(InfluencerAction(kind: .cancelCollab, title: "Call off the collab", icon: "xmark.circle"))
            }
        } else {
            actions.append(InfluencerAction(kind: .collab, title: "Pitch a collab", icon: "person.2.wave.2", reason: collabLock(id)))
        }
        actions.append(InfluencerAction(kind: .favors, title: "Do a favor", icon: "hand.raised"))
        // Perk 24: the owner of the perk tests the packs of the player (Model/PackTrust.swift).
        if oddsSealOwner?.id == id {
            actions.append(InfluencerAction(kind: .oddsSeal, title: "Ask for the Verified Odds seal", icon: "checkmark.seal",
                                            reason: oddsSealBlock))
        }
        return actions
    }

    // MARK: - The audience of the player

    /// Records what the player posted or sold today. `weights` gives the weight of each segment. One post or one sale
    /// has a total weight of 1.
    func noteAudience(_ weights: [Segment: Double]) {
        guard !weights.isEmpty else { return }
        let today = data.day
        var log = data.creator.audience
        if log.last?.day != today { log.append(AudienceDay(day: today)) }
        for (segment, weight) in weights where weight > 0 {
            log[log.count - 1].weights[segment.rawValue, default: 0] += weight
        }
        log.removeAll { $0.day <= today - Balance.audienceDays }
        data.creator.audience = log
    }

    /// The segments of an owned item: a slab, a vintage card, a sealed product, a cheap card, or a new card.
    func audienceSegments(of card: OwnedCard) -> [Segment: Double] {
        let vintage = Balance.vintageSets.contains(card.setSlug)
        if card.grade != nil { return vintage ? [.slab: 0.6, .vintage: 0.4] : [.slab: 1] }
        if vintage { return [.vintage: 1] }
        return card.market < Balance.audienceBargainPrice ? [.bargain: 1] : [.hype: 1]
    }

    func audienceSegments(ofItem id: UUID) -> [Segment: Double] {
        if let card = card(id) { return audienceSegments(of: card) }
        if let item = data.sealed.first(where: { $0.id == id }) {
            return Balance.vintageSets.contains(item.setSlug) ? [.sealed: 0.6, .vintage: 0.4] : [.sealed: 1]
        }
        return [:]
    }

    /// Records a sale of owned items for the audience vector. Call it before the items leave the Inventory.
    func noteAudienceSale(_ ids: [UUID]) {
        for id in ids { noteAudience(audienceSegments(ofItem: id)) }
    }

    /// Records a post for the audience vector. A post about a card for sale uses the segments of the card.
    func noteAudiencePost(_ type: PostType, cardID: UUID? = nil) {
        if let cardID {
            let segments = audienceSegments(ofItem: cardID)
            if !segments.isEmpty { return noteAudience(segments) }
        }
        noteAudience(Balance.audienceOfPost[type] ?? [:])
    }

    /// Records an episode of a series for the audience vector.
    func noteAudienceEpisode(_ series: ShortSeries) {
        if series.format == .masterSet, let slug = series.setSlug, Balance.vintageSets.contains(slug) {
            return noteAudience([.vintage: 1])
        }
        noteAudience(Balance.audienceOfSeries[series.format] ?? [:])
    }

    /// The audience of the player: the share of each segment, from the last 60 days of posts, shorts and sales.
    /// With no record, all segments are equal. The shares add up to 1.
    var playerAudience: [Segment: Double] {
        var totals: [Segment: Double] = [:]
        for segment in Segment.allCases { totals[segment] = Balance.audiencePrior }
        for entry in data.creator.audience where entry.day > data.day - Balance.audienceDays {
            for (key, weight) in entry.weights {
                if let segment = Segment(rawValue: key) { totals[segment, default: 0] += weight }
            }
        }
        let sum = totals.values.reduce(0, +)
        guard sum > 0 else { return totals }
        return totals.mapValues { $0 / sum }
    }

    /// The audience overlap with an influencer: `Σ min(player[s], influencer[s])`, 0 to 1.
    func audienceOverlap(_ id: String) -> Double {
        guard let person = Influencer.id(id) else { return 0 }
        let mine = playerAudience
        return Segment.allCases.reduce(0) { $0 + min(mine[$1] ?? 0, person.niche[$1] ?? 0) }
    }
}

extension Balance {
    /// The followers of an influencer cannot go above this multiple of the catalog reach.
    static let influencerFollowerCeiling = 5
    /// A raw card under this market price counts as a bargain sale for the audience vector.
    static let audienceBargainPrice = 5.0

    /// The segments that each type of post speaks to. A type that is not in the table adds nothing.
    static let audienceOfPost: [PostType: [Segment: Double]] = [
        .pullReveal: [.hype: 1],
        .collectionFlex: [.vintage: 0.5, .slab: 0.5],
        .hotTake: [.hype: 0.5, .bargain: 0.5],
        .forSale: [.bargain: 1],
        .sponsored: [.sealed: 0.5, .hype: 0.5],
        .showPromo: [.family: 0.5, .bargain: 0.5],
        .stream: [.hype: 0.6, .sealed: 0.4],
        .storeEvent: [.family: 1],
        .giveaway: [.family: 0.6, .bargain: 0.4],
        .marketCall: [.sealed: 0.5, .slab: 0.5],
    ]

    /// The segments that each series format speaks to.
    static let audienceOfSeries: [SeriesFormat: [Segment: Double]] = [
        .ripUntil: [.hype: 0.6, .sealed: 0.4],
        .pnl: [.bargain: 1],
        .vlog: [.bargain: 0.5, .vintage: 0.5],
        .reveal: [.slab: 1],
        .masterSet: [.hype: 0.5, .family: 0.5],
        .pokedex: [.family: 1],
        .coolStuff: [.sealed: 1],
        .chase: [.hype: 0.7, .sealed: 0.3],
    ]
}
