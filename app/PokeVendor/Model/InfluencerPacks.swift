import Foundation

// Influencer mystery packs (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 7, and "Pack runs" of section 4A).
// A drop is a print run of the Odds Engine (Model/PackRun.swift) with `PackSeller.influencer`. The theme of the run
// is data in the catalog (`Influencer.pack`). The odds that the player sees, the draws, and the expected value all
// come from the tiers of the run.

extension Balance {
    /// The days from the order to the delivery.
    static let dropDeliveryDays = 3
    /// The units of one run that the player can buy in one day.
    static let dropDailyLimit = 5
    /// The share of market that the influencer pays to take a pull back.
    static var dropBuyback: Double { Balance.mysteryBuyback }
    /// The share of a run that NPC buyers take each day at a hype of 1. The game draws it when the run starts.
    static let dropSellRate = 0.02...0.10
    /// The limits of the hype of a run.
    static let dropHype = 0.2...2.5
    /// The days from a sell-out to the next run.
    static let dropRestockDays = 7...21
    /// A flop: less than this share sold after this many days. A flop closes the run.
    static let dropFlopDays = 21
    static let dropFlopShare = 0.4
    /// The days to the next try after a flop, or after a run that could not open.
    static let dropRetryDays = 7
    /// The directory shows a coming drop this many days before it starts.
    static let dropAnnounceDays = 14

    /// The reach of the influencer counts for one opening video each this many days.
    static let packVideoEvery = 3
    static let packVideoReachCap = 3.0
    /// The view multiplier of each tier, from the base tier to the grail.
    static let packTierViews = [0.8, 1.0, 1.4, 2.5, 6.0]
    /// From this tier position (0 is the base tier), an opening video gives more followers.
    static let packBigTier = 2
    static let packBigTierGain = 1.3
    /// The content quality of an opening video.
    static let packVideoQuality = 1.0
    /// A bad pack: the value is less than this share of the price.
    static let badPackShare = 0.5
    static let complainRelationship = -6
    static let complainViews = 1.2
    static let laughRelationship = 2
}

/// The reply of the player to a bad pack, on video.
enum BadPackReply: String, Hashable, Sendable {
    case complain, laughItOff

    var label: String { self == .complain ? "Complain" : "Laugh it off" }
}

/// What an opening video did.
struct PackVideoResult: Hashable {
    let views: Int
    let followerChange: Int
    let reachMult: Double
    let tierMult: Double
    /// False: the reach of the influencer was used in the last days, so it did not count.
    let usedReach: Bool
    let reply: BadPackReply?
}

@MainActor
extension GameStore {
    // MARK: - Reads

    func influencerRun(_ id: String) -> PackRun? { openPackRun(of: .influencer(id)) }

    /// The influencer of a run or an order.
    func dropSeller(_ seller: PackSeller) -> Influencer? {
        if case .influencer(let id) = seller { return Influencer.id(id) }
        return nil
    }

    /// The open runs of the influencers, in catalog order.
    var openDrops: [PackRun] { Influencer.catalog.compactMap { influencerRun($0.id) } }

    /// The drops that start soon: the influencer and the day.
    var comingDrops: [(person: Influencer, day: Int)] {
        Influencer.catalog.compactMap { person in
            let state = influencerState(person.id)
            guard influencerRun(person.id) == nil, state.phase != .retired, state.phase != .scandal,
                  nextDropDay(person.id) - data.day <= Balance.dropAnnounceDays else { return nil }
            return (person, max(nextDropDay(person.id), data.day + 1))
        }
        .sorted { $0.day < $1.day }
    }

    /// The next run of an influencer, for a list. The trust on the opening day changes the price of a new edition, so
    /// the list gives the last price.
    func comingDropTitle(_ person: Influencer) -> String {
        let seller = PackSeller.influencer(person.id)
        guard EditionTerms.of(seller) != nil else { return "\(person.pack.title) ·\u{00A0}\(money(person.pack.price))" }
        let title = PackEdition.title(person.pack.title, nextEditionNumber(seller))
        return "\(title) ·\u{00A0}\(editionState(seller).last.map { "about \(money($0.price))" } ?? money(person.pack.price))"
    }

    /// The first day of the next run of an influencer. A limited run also waits for the days between two editions.
    func nextDropDay(_ id: String) -> Int {
        max(influencerState(id).nextRunDay, editionOpenDay(.influencer(id)) ?? 0)
    }

    /// The units of influencer packs that the player has not opened yet.
    var dropOrders: [PackOrder] {
        data.creator.orders.filter { if case .influencer = $0.seller { return true }; return false }
    }
    var dropReadyCount: Int { dropOrders.filter { $0.arrivalDay <= data.day }.count }

    // MARK: - Runs

    /// The hype of the runs of an influencer: the followers against the catalog reach, the trust, and the momentum.
    func influencerHype(_ id: String) -> Double {
        guard let person = Influencer.id(id) else { return 1 }
        let state = influencerState(id)
        let size = sqrt(Double(max(0, state.followers)) / Double(max(1, person.reach)))
        let hype = size * (0.5 + state.trust / 100) * (1 + 0.5 * state.momentum)
        return min(Balance.dropHype.upperBound, max(Balance.dropHype.lowerBound, hype))
    }

    /// The tiers of a theme: its own tiers, or the tiers of its ladder with the tier names of the theme.
    func dropTiers(_ theme: PackTheme) -> [PackTier]? {
        theme.tiers ?? PackLadder.named(theme.ladder)?.tiers(size: theme.runSize, names: theme.tierNames)
    }

    /// The pools to try for a theme, in order: the pool of the theme, then the same kinds from each set of the shows,
    /// then each kind. A run opens only with a pool that can fill each tier (`openPackRun`), so a theme whose own pool
    /// has a gap at this price still gets an honest run.
    func dropPools(_ theme: PackTheme) -> [PoolFilter] {
        var wide = theme.pool
        wide.sets = nil
        wide.eras = nil
        wide.minWear = nil
        var all = wide
        all.kinds = [.raw, .slab, .sealed, .packs]
        all.maxItems = nil
        var out: [PoolFilter] = []
        for pool in [theme.pool, wide, all] where !out.contains(pool) { out.append(pool) }
        return out
    }

    /// Starts the next run of an influencer. The engine checks the tiers, the size, and the pool.
    /// Nil: the theme is not valid, or no pool can fill each tier.
    @discardableResult
    func startDrop(_ person: Influencer) -> PackRun? {
        let theme = person.pack
        let seller = PackSeller.influencer(person.id)
        // A limited run is an edition: the shared rules make its pool, its price, and its odds.
        if theme.editions != nil { return openEdition(seller) }
        guard openPackRun(of: seller) == nil, let tiers = dropTiers(theme) else { return nil }
        let serial = (packRuns(of: seller).map(\.serial).max() ?? 0) + 1
        var rng = SplitMix64(seed: SplitMix64.mix(data.marketSeed, SplitMix64.hash(seller.key), UInt64(serial), 0xD509))
        let sellRate = rng.double(in: Balance.dropSellRate)
        for pool in dropPools(theme) {
            if case .success(let run) = openPackRun(seller: seller, title: theme.title, price: theme.price, tiers: tiers,
                                                    size: theme.runSize, disclosure: .fullOddsLive, limited: theme.limited,
                                                    sellRate: sellRate, pool: pool) {
                return run
            }
        }
        return nil
    }

    /// A run of an influencer closed (`packRunClosed`, Model/PackRun.swift). It sets the day of the next drop: not
    /// before the cadence day, and not before the restock delay after a sell-out. A limited edition does not restock.
    /// The caller saves.
    func influencerRunClosed(_ run: PackRun, influencerID id: String) {
        if run.limited {
            // No restock after a sell-out, and no second try after a flop. The next edition is a new run
            // (Model/PackEditions.swift).
            let next = data.day + (EditionTerms.of(run.seller)?.gapDays ?? Balance.editionDays)
            updateInfluencer(id) { $0.nextRunDay = next }
            return
        }
        let cadence = influencerTier(id).dropCadence
        var rng = SplitMix64(seed: SplitMix64.mix(run.seed, 0x2E570C))
        let restock = Balance.dropRestockDays.lowerBound + rng.below(Balance.dropRestockDays.count)
        let wait = run.isSoldOut ? restock : Balance.dropRetryDays
        updateInfluencer(id) { $0.nextRunDay = max(run.startDay + cadence, data.day + wait) }
    }

    /// The daily step of the drops. It runs before `packRunsEndDay`, which makes the NPC sales.
    /// A scandal pauses the run. A retired influencer closes the run. A flop closes the run. A drop starts when no run
    /// is open and the day of the next drop is here. Phase 9 adds the trust change of a sell-out and of a flop.
    func dropsEndDay(_ events: inout [AmbientEvent]) -> [String] {
        var lines: [String] = []
        let today = data.day
        for person in Influencer.catalog {
            let state = influencerState(person.id)
            if let run = influencerRun(person.id) {
                if state.phase == .retired {
                    closePackRun(run.id)
                    continue
                }
                let pause = state.phase == .scandal
                if (run.paused == true) != pause, let i = data.creator.runs.firstIndex(where: { $0.id == run.id }) {
                    data.creator.runs[i].paused = pause ? true : nil
                }
                if !pause, today - run.startDay >= Balance.dropFlopDays, Double(run.sold) < Double(run.size) * Balance.dropFlopShare {
                    closePackRun(run.id)
                    // The trust change, the news line, and the collab window (Model/InfluencerAmbient.swift).
                    ambientFlop(person, run: run, events: &events)
                    if state.followed { lines.append("\(person.name) ended the \(run.editionTitle) run early. It did not sell.") }
                }
                continue
            }
            guard state.phase != .retired, state.phase != .scandal, today >= nextDropDay(person.id) else { continue }
            if let run = startDrop(person) {
                if state.followed {
                    lines.append("\(person.name) started a pack drop: \(run.editionTitle), \(money(run.price)) a unit, \(run.size.formatted()) units.")
                }
            } else {
                updateInfluencer(person.id) { $0.nextRunDay = today + Balance.dropRetryDays }
            }
        }
        return lines
    }

    // MARK: - Purchase

    /// The units of a run that the player bought today.
    func dropBoughtToday(_ run: PackRun) -> Int { run.boughtDay == data.day ? run.boughtToday ?? 0 : 0 }

    /// Why the player cannot buy a unit of this run now, or nil.
    func dropBlock(_ runID: UUID) -> String? {
        guard let run = packRun(runID) else { return "This run is not on sale now." }
        if run.closed { return run.isSoldOut ? "This run is sold out." : "This run is closed." }
        if run.paused == true { return "The sales of this run are paused." }
        if dropBoughtToday(run) >= Balance.dropDailyLimit {
            return "You bought \(Balance.dropDailyLimit) units of this run today. That is the limit for one day."
        }
        if !canAffordBuy(run.price) { return "You cannot pay \(money(run.price))." }
        return nil
    }

    /// A warning before a purchase when the home has no free space. The limit of the home is soft: items above it cost
    /// a fee each night (Model/Storage.swift). Nil: the home has space.
    var dropStorageWarning: String? {
        guard let limit = homeSpaceLimit, homeSpaceUsed >= limit else { return nil }
        return "Your home is full. Each space above the limit costs \(money(Balance.clutterFeePerSpace)) each night."
    }

    /// Buys one unit of a run. The engine makes the contents, takes the unit and the money, and saves at once.
    /// The function reads the run again, so a run that sold out after the player opened the screen sells nothing.
    /// `atEvent`: the player buys from the influencer at an event, and takes the unit home on the same day.
    func buyDrop(runID: UUID, atEvent: Bool = false) -> (order: PackOrder?, message: String) {
        if let block = dropBlock(runID) { return (nil, block + " You paid nothing.") }
        ensureEditionItems(runID)
        guard let run = packRun(runID), let person = dropSeller(run.seller) else { return (nil, "This run is not on sale now.") }
        let terms = PackPurchase(sellerName: person.name, category: .singles, deliveryDays: atEvent ? 0 : Balance.dropDeliveryDays,
                                 buyback: Balance.dropBuyback)
        guard let order = buyPackUnit(runID: runID, terms: terms) else {
            return (nil, "This unit is not available today. You paid nothing.")
        }
        if let i = data.creator.runs.firstIndex(where: { $0.id == runID }) {
            data.creator.runs[i].boughtToday = dropBoughtToday(data.creator.runs[i]) + 1
            data.creator.runs[i].boughtDay = data.day
        }
        let first = !influencerState(person.id).memory.contains { $0.hasSuffix("You bought a unit of \(run.displayName).") }
        updateInfluencer(person.id) { $0.met = true }
        touchInfluencer(person.id)
        if first { rememberInfluencer(person.id, "You bought a unit of \(run.displayName).") }
        saveNow()
        return (order, atEvent ? "Bought. You have the unit now." : "Ordered. It arrives in \(Balance.dropDeliveryDays) days.")
    }

    // MARK: - Opening video

    /// The position of the tier of an order, from 0 (the base tier). It uses the run of the order. If the run is gone,
    /// it uses the tier IDs of the ladders.
    func dropTierIndex(_ order: PackOrder) -> Int {
        if let i = packRun(order.runID)?.tiers.firstIndex(where: { $0.id == order.tierID }) { return i }
        return ["base", "t4", "t3", "t2", "grail"].firstIndex(of: order.tierID) ?? 0
    }

    /// A bad pack: the value on the draw day is less than half of the price.
    func isBadPack(_ order: PackOrder) -> Bool { order.value < Balance.badPackShare * order.price }

    /// The reach multiplier of an influencer for an opening video, with no regard to the 3-day rule.
    func packReachMult(_ id: String) -> Double {
        let state = influencerState(id)
        let reach = log10(1 + Double(max(0, state.followers)) / 10_000) * 0.5 * (1 + Double(max(state.relationship, 0)) / 100)
        return min(Balance.packVideoReachCap, 1 + reach)
    }

    /// True if the reach of the influencer counts for a video today: one video each 3 days for each influencer.
    func packReachReady(_ id: String) -> Bool {
        guard let last = influencerState(id).packVideoDay else { return true }
        return data.day - last >= Balance.packVideoEvery
    }

    /// Why the player cannot make the opening video of this unit now, or nil.
    func packVideoBlock(_ order: PackOrder) -> String? {
        if order.filmed == true { return "You made the video of this unit." }
        return shortBlock(nil, long: false)
    }

    /// Posts the opening video of a unit (section 7, Video formulas). The video is a short outside a series:
    /// `postShort` makes the views and the follower gain, and this function gives it the multipliers.
    ///
    ///     views     = short views × reachMult × tierMult        (× 1.25 with perk 2, × 1.2 for `complain`)
    ///     followers = normal gain × reachMult × (tier ≥ T3 ? 1.3 : 1.0)
    ///
    /// `reply` applies to a bad pack only. Nil: the video cannot go up (`packVideoBlock`), or the order is not here yet.
    @discardableResult
    func postPackVideo(orderID: UUID, reply: BadPackReply? = nil) -> PackVideoResult? {
        guard let order = data.creator.orders.first(where: { $0.id == orderID }) else { return nil }
        return postPackVideo(order: order, reply: reply)
    }

    /// The same for a unit that is open already. A unit of the mystery shop or of a show vendor has no influencer: no
    /// reach, no perk, and no reply.
    @discardableResult
    func postPackVideo(order: PackOrder, reply: BadPackReply? = nil) -> PackVideoResult? {
        guard order.arrivalDay <= data.day, packVideoBlock(order) == nil else { return nil }
        let person = dropSeller(order.seller)
        let tier = dropTierIndex(order)
        let usedReach = person.map { packReachReady($0.id) } ?? false
        let reachMult = usedReach ? person.map { packReachMult($0.id) } ?? 1 : 1
        let tierMult = Balance.packTierViews.indices.contains(tier) ? Balance.packTierViews[tier] : 1
        let reply = person != nil && isBadPack(order) ? reply : nil
        // Perk 2 (Ripley): each pack opening video gets 25% more views (Model/Perks.swift).
        let perkViews = perkActive(.packViews) ? Balance.perkPackViews : 1
        // `gainReach: 1` takes the view multipliers out of the follower gain. `gainFactor` then gives the gain its own multiplier.
        let gainMult = reachMult * (tier >= Balance.packBigTier ? Balance.packBigTierGain : 1)
        let views = reachMult * tierMult * perkViews * (reply == .complain ? Balance.complainViews : 1)
        // Perk 1 (Maxx): two times the viral chance on an opening of the pack of the influencer with that perk.
        let viral = person?.perk.id == .viralChance && perkActive(.viralChance) ? Balance.perkViralFactor : 1
        let subject = person.map { "Opened \(order.name) by \($0.name)" } ?? "Opened \(order.name) from \(order.sellerName)"
        guard let post = postShort(seriesID: nil, subject: subject, quality: Balance.packVideoQuality,
                                   long: false, finale: false, gainFactor: gainMult, reachFactor: views, viralFactor: viral,
                                   gainReach: 1) else { return nil }
        noteAudience([.hype: 1])
        if let i = data.creator.orders.firstIndex(where: { $0.id == order.id }) { data.creator.orders[i].filmed = true }
        guard let person else {
            saveNow()
            return PackVideoResult(views: post.views, followerChange: post.followerChange, reachMult: 1, tierMult: tierMult,
                                   usedReach: false, reply: nil)
        }
        if usedReach { updateInfluencer(person.id) { $0.packVideoDay = data.day } }
        switch reply {
        case .complain:
            // The complaint starts a rumor. Phase 8 reads `complaintDay` and makes the rumor (Model/Callouts.swift).
            updateInfluencer(person.id) { $0.complaintDay = data.day }
            changeRelationship(person.id, by: Balance.complainRelationship, note: "You complained about a bad \(order.name) on video.")
        case .laughItOff:
            changeRelationship(person.id, by: Balance.laughRelationship, note: "You laughed off a bad \(order.name) on video.")
        case nil:
            touchInfluencer(person.id)
        }
        saveNow()
        return PackVideoResult(views: post.views, followerChange: post.followerChange, reachMult: reachMult, tierMult: tierMult,
                               usedReach: usedReach, reply: reply)
    }
}
