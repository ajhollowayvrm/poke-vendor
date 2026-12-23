import Foundation

// Influencer perks (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 4, Perk specifications). The perk of each
// influencer is data in the catalog (Model/InfluencerCatalog.swift). This file holds the one reader, `perkActive(_:)`.
// Each hook calls the reader at the place that the plan names. A perk with `flavor: true` has no hook.
//
// Hooks in this phase: 1 `postShort` (Model/Shorts.swift), 2 the video formula (Model/InfluencerPacks.swift),
// 5 the raw card detail (Inventory/DetailViews.swift), 6 `gradingFee` (Model/Upgrades.swift), 7 `callBlock`
// (Model/MarketCalls.swift), 8 `OddsSheet` (Buy/OddsSheet.swift), 13 `huntStock` (Model/Hunting.swift),
// 14 `ShowSession.counter` (Model/Shows.swift), 21 `applyFakeReadings` (Model/Counterfeits.swift).
// Phase 4: 1 also on a collab video with that guest (`runCollab`), 17 `collabFee` and `finishCollab`, 18 `collabGain`
// (all in Model/Collabs.swift). Perks 17 and 18 apply to each collab with their influencer, with no relationship rule.
// Phase 8: 10 `calloutCrowdRolls`, 11 `buryRumor`, 12 `rumorWarningDays` (all in Model/InfluencerCallouts.swift),
// 24 `requestOddsSeal` (Model/PackTrust.swift).

extension Balance {
    /// A perk is active at this relationship or more.
    static let perkRelationship = 40
    /// A perk is also active for this many days after a collab with the influencer.
    static let perkCollabDays = 14
    /// Perk 1 (Maxx): the multiplier of the viral chance.
    static let perkViralFactor = 2.0
    /// Perk 2 (Ripley): the multiplier of the views of a pack opening video.
    static let perkPackViews = 1.25
    /// Perk 4 (Orrin): the multiplier of the store customers.
    static let perkVintageBuyers = 1.08
    /// Perk 9 (Bramble): the multiplier of the weight of families at a show.
    static let perkFamilyTraffic = 1.15
    /// Perk 20 (Hattie): the loyalty that the store gains each week, on the scale of 0 to 100.
    static let perkStoreLoyalty = 1.0
    /// Perk 6 (Juno): the multiplier of a grading fee.
    static let perkGradingFee = 0.9
    /// Perk 7 (Sterling): the added open market calls.
    static let perkExtraCalls = 1
    /// Perk 13 (Dee): the price of the added thrift item, as a share of market.
    static let perkThriftShare = 0.5...0.7
    /// Perk 14 (Frank): a flea seller accepts a counter down to this share of the limit.
    static let perkFleaHaggle = 0.95
    /// Perk 21 (Vik): an item that the player got in the last days counts as "when you buy it". The days cover a delivery.
    static let perkResealDays = 7
}

@MainActor
extension GameStore {
    /// The one reader of the perks. A perk is active while the relationship with its influencer is 40 or more, or for
    /// 14 days after a collab with that influencer. A perk with its own level (`Perk.needs`, row 24) uses only that level.
    /// A flavor perk is never active.
    func perkActive(_ id: PerkID) -> Bool {
        guard let person = Influencer.catalog.first(where: { $0.perk.id == id }), !person.perk.flavor else { return false }
        return perkActive(of: person)
    }

    func perkActive(of person: Influencer) -> Bool {
        guard !person.perk.flavor, let state = data.creator.influencers[person.id] else { return false }
        if let needs = person.perk.needs { return state.relationship >= needs }
        if state.relationship >= Balance.perkRelationship { return true }
        if let day = state.lastCollabDay, day <= data.day, data.day - day <= Balance.perkCollabDays { return true }
        return false
    }

    /// One line for the detail screen: the perk is active, or what makes it active.
    func perkStatusText(_ person: Influencer) -> String {
        if perkActive(of: person) { return "Active now." }
        if let needs = person.perk.needs { return "Active at a relationship of \(needs) or more." }
        return "Active at a relationship of \(Balance.perkRelationship) or more, or for \(Balance.perkCollabDays) days after a collab."
    }

    // MARK: - Perk 13 (Dee): one more item at a thrift store

    /// The added item of a thrift store for a week: one loose pack at 50% to 70% of market. The save seed, the store and
    /// the week fix the item, so the same week shows the same item. `data.weekBought` records the purchase by the ID.
    func perkThriftDeal(_ shop: LocalStore, week: Int) -> HuntItem? {
        let sets = Set(Balance.vintageSets + Balance.olderSets + Balance.modernSets)
        let packs = SetLibrary.catalog.filter { $0.packs == 1 && $0.market > 0 && $0.market <= Balance.thriftPackCap
            && sets.contains($0.homeSlug) && !$0.isStoreExclusive }
            .sorted { $0.id < $1.id }
        guard !packs.isEmpty else { return nil }
        var rng = SplitMix64(seed: SplitMix64.mix(data.marketSeed, SplitMix64.hash(shop.rawValue), UInt64(max(0, week)), 0xDEE))
        let pack = packs[rng.below(packs.count)]
        let price = ShowSession.round(max(1, pack.market * rng.double(in: Balance.perkThriftShare)))
        var item = VendorItem(goods: .sealed(pack), price: 0, market: pack.market)
        item.price = price
        return HuntItem(id: "w\(week)-\(shop.rawValue)-perk13", item: item, price: price)
    }

    // MARK: - Perk 21 (Vik): resealed product

    /// True if the perk marks this sealed item: the item is resealed, and the player got it a short time ago.
    func perkSpotsReseal(_ item: SealedItem) -> Bool {
        item.fake != nil && item.acquiredDay >= data.day - Balance.perkResealDays && perkActive(.spotReseals)
    }
}
