import Foundation

// The mystery packs of the player (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 9).
//
// A pack has real units. Each unit holds real items of the player. The publish puts each item in escrow
// (`ItemStatus.inMysteryPool`): the item stays in the inventory lists, and no sell, list, shelf, vend, trade, grade,
// giveaway, or theft path takes it. A sale removes the items of the unit. A return, a close, and a pull make the
// items free again. `packBalance` gives the item count that must hold at all times:
//
//     items added == items in the pool + items sold + items returned + items lost
//
// The run of a pack is a `PackRun` of the Odds Engine (Model/PackRun.swift). The engine gives the sequence of the
// slots from the saved seed and the number of units sold, so a relaunch does not change a unit.

// MARK: - Data

/// The numbers of one sales channel.
struct PackChannelSpec: Sendable {
    let label: String
    let icon: String
    let detail: String
    /// The share of shoppers that buy, before the other factors.
    let base: Double
    /// The fee of each sale: a share of the price, and a fixed amount.
    let feeRate: Double
    let feeFixed: Double
    /// The channel holds the money for this number of days.
    let holdDays: Int
    /// A buyer can send a unit back.
    let returns: Bool
    /// The money of this channel goes to the business account of the store.
    let business: Bool
}

extension PackChannel {
    var spec: PackChannelSpec {
        switch self {
        case .online:
            PackChannelSpec(label: "Online listing", icon: "globe", detail: "Steady sales. The platform holds the money for 7 days.",
                            base: 0.04, feeRate: Balance.packOnlineFeeRate, feeFixed: 0, holdDays: 7, returns: true, business: false)
        case .social:
            PackChannelSpec(label: "Social campaign", icon: "megaphone", detail: "A fast burst for 5 days. Bad reviews go to your followers.",
                            base: 0.01, feeRate: 0.029, feeFixed: 0.30, holdDays: 0, returns: true, business: false)
        case .booth:
            PackChannelSpec(label: "Convention booth", icon: "tent", detail: "Cash at a large show. Buyers open the pack at your table.",
                            base: 0.06, feeRate: 0, feeFixed: 0, holdDays: 0, returns: false, business: false)
        case .store:
            PackChannelSpec(label: "Your store", icon: "storefront", detail: "Slow sales to the customers of your store.",
                            base: 0.02, feeRate: 0.03, feeFixed: 0, holdDays: 0, returns: false, business: true)
        }
    }

    /// The key of the channel heat in `data.demand.channels` (Model/Demand.swift).
    var demandKey: String { "pack." + rawValue }
}

extension PackPackaging {
    var label: String {
        switch self {
        case .bag: "Bag"
        case .box: "Box"
        case .premium: "Premium box"
        }
    }

    /// The cost of the packaging of one unit.
    var unitCost: Double {
        switch self {
        case .bag: 0.25
        case .box: 1.50
        case .premium: 5
        }
    }

    /// The stars that the packaging adds to a review.
    var starBonus: Int { self == .premium ? 1 : 0 }
}

/// One option of the pack style. The views read these tables: no view has a list of its own.
struct PackStyleOption: Identifiable, Hashable, Sendable {
    let id: String
    let label: String
    /// An SF Symbol, for a shape and for an emblem.
    var symbol = ""
    /// A color: hue, saturation, brightness.
    var hue = 0.0
    var saturation = 0.0
    var brightness = 0.0
}

extension PackStyle {
    static let shapes: [PackStyleOption] = [
        .init(id: "pouch", label: "Pouch", symbol: "bag.fill"),
        .init(id: "box", label: "Box", symbol: "shippingbox.fill"),
        .init(id: "tin", label: "Tin", symbol: "cylinder.fill"),
        .init(id: "envelope", label: "Envelope", symbol: "envelope.fill"),
    ]
    static let colors: [PackStyleOption] = [
        .init(id: "ember", label: "Ember", hue: 0.03, saturation: 0.80, brightness: 0.85),
        .init(id: "gold", label: "Gold", hue: 0.13, saturation: 0.75, brightness: 0.90),
        .init(id: "moss", label: "Moss", hue: 0.33, saturation: 0.55, brightness: 0.60),
        .init(id: "tide", label: "Tide", hue: 0.55, saturation: 0.70, brightness: 0.75),
        .init(id: "dusk", label: "Dusk", hue: 0.72, saturation: 0.60, brightness: 0.65),
        .init(id: "rose", label: "Rose", hue: 0.92, saturation: 0.55, brightness: 0.85),
        .init(id: "slate", label: "Slate", hue: 0.60, saturation: 0.15, brightness: 0.40),
        .init(id: "chalk", label: "Chalk", hue: 0.10, saturation: 0.05, brightness: 0.95),
    ]
    static let emblems: [PackStyleOption] = [
        .init(id: "star", label: "Star", symbol: "star.fill"),
        .init(id: "bolt", label: "Bolt", symbol: "bolt.fill"),
        .init(id: "flame", label: "Flame", symbol: "flame.fill"),
        .init(id: "leaf", label: "Leaf", symbol: "leaf.fill"),
        .init(id: "drop", label: "Drop", symbol: "drop.fill"),
        .init(id: "crown", label: "Crown", symbol: "crown.fill"),
        .init(id: "question", label: "Question", symbol: "questionmark"),
        .init(id: "sparkles", label: "Sparkles", symbol: "sparkles"),
    ]

    static func option(_ id: String, in list: [PackStyleOption]) -> PackStyleOption { list.first { $0.id == id } ?? list[0] }
}

extension Balance {
    static let packMinSize = 10
    /// The fee of an online pack sale. It is lower than the eBay rate: at 13.25%, an honest run that gives 80% of its
    /// price or more cannot keep a margin of 10%.
    static let packOnlineFeeRate = 0.05
    static let packMaxSize = 500
    /// The runs that the player can have on sale at the same time.
    static let packMaxOpenRuns = 3
    /// The channels that the player can select.
    static let packChannelsOpen: [PackChannel] = [.online, .social, .booth, .store]
    /// The first tiers of a run: the share of the units of each tier above the base tier, lowest first.
    static let packTierShares: [(id: String, name: String, share: Double)] = [
        ("hit", "Hit", 0.20), ("big", "Big hit", 0.08), ("chase", "Chase", 0.02),
    ]
    static let packBaseTier = (id: "base", name: "Base")
    static let packMaxTiers = 6
    /// The online listing: the shoppers of a day are `packShopperBase + rating × packShopperPerStar`.
    static var packShopperBase: Double { HouseRules.value(.packShoppers) }
    static let packShopperPerStar = 10.0
    /// Below this trust, the online listing sells only this number of units of a run.
    static let packOnlineTrustGate = 30.0
    static let packOnlineLowTrustUnits = 10
    /// A channel sells at most this share of a run each day (anti-exploit item 6).
    static let packDailyCapShare = 0.15
    /// A run with no disclosure reaches only this number of shoppers each day: the buyers who try an unknown seller
    /// (anti-exploit item 2).
    static let packTrialPool = 30.0
    /// What a shopper thinks a unit is worth, as a multiple of the price, when the listing shows nothing.
    static let packSeenHiddenBase = 0.55
    static let packSeenHiddenTrust = 0.35
    static let packAppealSlope = 3.0
    static let packAppealCenter = 0.75
    static let packAppealRange = 0.02...2.0
    /// The real mean value of a unit, as a multiple of the price, changes the demand. At `packFairRatio` or more, it
    /// changes nothing. Below it, buyers hear that the pack gives too little. At `packDeadRatio` or less, nobody buys.
    static let packDeadRatio = 0.1
    static let packFairRatio = 0.5
    static let packConvertTrustBase = 0.3
    static func packDisclosureFactor(_ d: Disclosure) -> Double {
        switch d {
        case .none: 0.7
        case .tiers: 0.9
        case .fullOdds: 1.0
        case .fullOddsLive: 1.15
        }
    }
    /// The stars of a review for `got / paid` below each limit, lowest limit first. Above the last limit: 5 stars.
    static let packStarLimits: [(below: Double, stars: Int)] = [(0.35, 1), (0.45, 2), (0.8, 3), (1.3, 4)]
    /// The chance that a buyer sends the unit back, for `got / paid` below each limit. Above the last limit: `packReturnBase`.
    static let packReturnLimits: [(below: Double, chance: Double)] = [(0.25, 0.30), (0.45, 0.10)]
    static var packReturnBase: Double { HouseRules.value(.packReturns) }
    /// An honest run has its true odds on the listing and no lie, and its units give this share of the price or more
    /// on average. A buyer of a small unit of such a run got what the listing said, so the return chance is the base.
    static let packHonestRunValue = 0.8
    /// A return arrives this number of days after the sale.
    static let packReturnDays = 2...4
    /// The chance that a buyer comes back for one more unit, by stars.
    static func packRepeatChance(stars: Int) -> Double { stars >= 4 ? 0.35 : stars == 3 ? 0.10 : 0 }
    /// The platform reads a run each night from this number of reviews (`packIsBadRun`). The share is the 1-star
    /// share of the recent reviews that makes it read all recent runs.
    static let packBadRunShare = 0.4
    /// A run is bad when its sold units give less than this share of the price that the buyers paid for them, in total.
    static let packBadRunValue = 0.5
    static let packBadRunMinReviews = 10
    static var packBanDays: Int { Int(HouseRules.value(.packBan).rounded()) }
    /// A bad run with fewer paid sales than this gets the refunds and the trust cost, but no ban.
    static let packBanMinSales = 5
    /// The daily chance that a lie comes out: `packLieBase + packLiePerUnit × units sold`, at most `packLieMax`.
    static var packLieBase: Double { HouseRules.value(.packLies) }
    static let packLiePerUnit = 0.004
    static let packLieMax = 0.5
    /// A lie that did not come out goes away this number of days after the run closed.
    static let packLieRetireDays = 30
    /// An advertised chase above the real chase by more than this factor is a lie.
    static let packChaseClaimSlack = 1.1
    /// The authenticity that the player loses: for each 1-star review, for a refund of a whole run, and for a lie.
    static let packAuthOneStar = 0.002
    static let packAuthRefund = 0.05
    static let packAuthLie = 0.05
    /// The reviews that `creator.reviews` keeps. The Trust Score keeps the sums of the older reviews.
    static let packReviewKeep = 600
    /// A closed pack stays in the save for this number of days.
    static let packKeepDays = 120
    /// The channel heat that one sale adds (Model/Demand.swift).
    static let packDemandPerUnit = 0.1
    /// Perk 15 (Celeste): a pack at this price or above converts this much better.
    static let perkWealthyPrice = 100.0
    static let perkWealthyFactor = 1.5
    /// The words of a review, by stars.
    static let packReviewTexts: [Int: [String]] = [
        1: ["Nothing in it was worth the price.", "I feel cheated.", "Do not buy this pack."],
        2: ["Not much for the money.", "The pack was a let-down.", "I will not buy again."],
        3: ["About what I expected.", "A fair pack. Nothing special.", "It was fine."],
        4: ["A good pack for the price.", "I got my money's worth.", "Nice cards, fast and fair."],
        5: ["I pulled far more than I paid.", "The best pack I have opened.", "A great hit. I will buy again."],
    ]
}

/// The numbers of a pack before the publish, and of a run on sale.
struct PackStats: Hashable {
    /// The total market value of the items, and the mean value of one unit.
    let itemValue: Double
    let ev: Double
    /// `ev / price`.
    let ratio: Double
    let revenue: Double
    let packaging: Double
    /// The least fee share of the selected channels times the revenue.
    let fees: Double
    /// Revenue less fees, packaging, and the market value of the items.
    var profit: Double { revenue - fees - packaging - itemValue }
    /// The profit as a share of the market value of the items.
    var margin: Double { itemValue > 0 ? profit / itemValue : 0 }
}

/// The item count of a pack. `ok` must be true at all times.
struct PackBalance: Hashable {
    let added: Int
    let inPool: Int
    let sold: Int
    let returned: Int
    let lost: Int
    var ok: Bool { added == inPool + sold + returned + lost }
}

/// One row of the item picker.
struct PackCandidate: Identifiable, Hashable {
    let id: UUID
    let name: String
    let detail: String
    let setSlug: String
    let value: Double
    let paid: Double
    let sealed: Bool
}

// MARK: - Store

@MainActor
extension GameStore {
    var playerPacks: [PlayerPack] { data.creator.playerPacks }
    func playerPack(_ id: UUID) -> PlayerPack? { data.creator.playerPacks.first { $0.id == id } }
    func playerPack(runID: UUID) -> PlayerPack? { data.creator.playerPacks.first { $0.runID == runID } }
    func packRun(_ id: UUID?) -> PackRun? { id.flatMap { id in data.creator.runs.first { $0.id == id } } }

    /// The packs with a run on sale.
    var openPlayerPacks: [PlayerPack] { playerPacks.filter { packRun($0.runID)?.closed == false } }

    @discardableResult
    func updatePack(_ id: UUID, _ change: (inout PlayerPack) -> Void) -> Bool {
        guard let i = data.creator.playerPacks.firstIndex(where: { $0.id == id }) else { return false }
        change(&data.creator.playerPacks[i])
        return true
    }

    // MARK: Item values

    /// The market value of an item for the player.
    func packItemValue(_ id: UUID) -> Double {
        if let c = card(id) { return c.market }
        if let s = sealedItem(id) { return market(of: s) }
        return 0
    }

    /// The value of an item for a buyer. A fake item is worth nothing to the buyer, also when the player does not know.
    func packBuyerValue(_ id: UUID) -> Double {
        if let c = card(id) { return c.fake != nil ? 0 : c.realMarket }
        if let s = sealedItem(id) { return s.fake != nil ? 0 : realMarket(of: s) }
        return 0
    }

    func packUnitValue(_ unit: UnitContents) -> Double { (unit.cardIDs + unit.sealedIDs).reduce(0) { $0 + packItemValue($1) } }

    func packItemName(_ id: UUID) -> String {
        if let c = card(id) { return c.print.name + (c.grade.map { " " + $0.label } ?? "") }
        return sealedItem(id)?.name ?? "Item"
    }

    // MARK: Eligibility

    /// The IDs that cannot go into a pack because another system counts on them.
    private var packBlockedIDs: Set<UUID> {
        var ids = heldItemIDs
        ids.formUnion(sponsorBook.gifts.map(\.id))
        ids.formUnion(data.carry?.ids ?? [])
        ids.formUnion(data.activeStoreRun?.loadIDs ?? [])
        for series in data.shorts.series where series.format == .pnl { ids.formUnion(series.items) }
        return ids
    }

    private func packCardProblem(_ c: OwnedCard, blocked: Set<UUID>) -> String? {
        if c.status != nil { return "It has a status." }
        if c.setAside { return "It is in your collection or kept." }
        if c.isMissing { return "It is missing." }
        if c.isKnownFake { return "It is a fake." }
        if c.fromStore == true { return "It is stock of your store." }
        if c.onlineListing != nil { return "It has an online listing." }
        if blocked.contains(c.id) { return "Another system holds it." }
        return nil
    }

    private func packSealedProblem(_ s: SealedItem, blocked: Set<UUID>) -> String? {
        if s.status != nil { return "It has a status." }
        if s.setAside { return "It is in your collection or kept." }
        if s.isMissing { return "It is missing." }
        if s.isKnownFake { return "It is resealed." }
        if s.fromStore == true { return "It is stock of your store." }
        if s.onlineListing != nil { return "It has an online listing." }
        if s.grayOrder != nil { return "It is from the plug." }
        if blocked.contains(s.id) { return "Another system holds it." }
        if let from = s.brokenFrom, blocked.contains(from) { return "It is from a sponsor." }
        return nil
    }

    /// Nil: the item can go into a pack. If not, the reason.
    func packItemProblem(_ id: UUID) -> String? {
        let blocked = packBlockedIDs
        if let c = card(id) { return packCardProblem(c, blocked: blocked) }
        if let s = sealedItem(id) { return packSealedProblem(s, blocked: blocked) }
        return "You do not have it."
    }

    /// The items that can go into a pack, highest value first.
    var packCandidates: [PackCandidate] {
        let blocked = packBlockedIDs
        var rows: [PackCandidate] = []
        for c in data.raw + data.slabs where packCardProblem(c, blocked: blocked) == nil {
            rows.append(PackCandidate(id: c.id, name: c.print.name, detail: c.grade?.label ?? "Raw", setSlug: c.setSlug,
                                      value: c.market, paid: c.paid ?? 0, sealed: false))
        }
        for s in data.sealed where packSealedProblem(s, blocked: blocked) == nil {
            rows.append(PackCandidate(id: s.id, name: s.name, detail: "Sealed", setSlug: s.setSlug, value: market(of: s),
                                      paid: s.paid, sealed: true))
        }
        return rows.sorted { $0.value == $1.value ? $0.id.uuidString < $1.id.uuidString : $0.value > $1.value }
    }

    // MARK: Drafts

    @discardableResult
    func newPackDraft() -> UUID {
        var pack = PlayerPack()
        pack.name = "Mystery Pack \(data.creator.playerPacks.count + 1)"
        pack.price = 20
        pack.wantSize = min(packRunLimit, 20)
        data.creator.playerPacks.append(pack)
        save()
        return pack.id
    }

    func deletePackDraft(_ id: UUID) {
        data.creator.playerPacks.removeAll { $0.id == id && $0.isDraft }
        save()
    }

    /// Adds an item to a draft, or takes it out. The draft holds the ID only: the item is not in escrow.
    func togglePackPick(_ packID: UUID, item: UUID) {
        guard let pack = playerPack(packID), pack.isDraft else { return }
        if pack.picked.contains(item) {
            updatePack(packID) { $0.picked.removeAll { $0 == item } }
        } else {
            // Perk 3 (Ada): each fake item gets its mark when it goes into a pool.
            packSpotFakes([item])
            guard packItemProblem(item) == nil else { save(); return }
            updatePack(packID) { $0.picked.append(item) }
        }
        refillPack(packID)
    }

    /// Adds each item of the list that can go into a pack.
    func addPackPicks(_ packID: UUID, items: [UUID]) {
        guard let pack = playerPack(packID), pack.isDraft else { return }
        packSpotFakes(items)
        let blocked = packBlockedIDs
        let have = Set(pack.picked)
        let good = items.filter { id in
            guard !have.contains(id) else { return false }
            if let c = card(id) { return packCardProblem(c, blocked: blocked) == nil }
            if let s = sealedItem(id) { return packSealedProblem(s, blocked: blocked) == nil }
            return false
        }
        updatePack(packID) { $0.picked += good }
        refillPack(packID)
    }

    func clearPackPicks(_ packID: UUID) {
        updatePack(packID) { if $0.isDraft { $0.picked = [] } }
        refillPack(packID)
    }

    /// Perk 3 (Ada, `PerkID.spotFakes`).
    private func packSpotFakes(_ ids: [UUID]) {
        guard perkActive(.spotFakes) else { return }
        for id in ids {
            if let c = card(id), c.fake != nil, !c.isKnownFake {
                markFakeKnown(cardID: id)
                log("Ada's tip: \(c.print.name) is a fake. It did not go into the pack.")
            } else if let s = sealedItem(id), s.fake != nil, !s.isKnownFake {
                markFakeKnown(sealedID: id)
                log("Ada's tip: \(s.name) is resealed. It did not go into the pack.")
            }
        }
    }

    func setPackSize(_ packID: UUID, size: Int) {
        updatePack(packID) { if $0.isDraft { $0.wantSize = min(Balance.packMaxSize, max(1, size)) } }
        refillPack(packID)
    }

    /// The first tiers of a run of `n` units, lowest first.
    static func packDefaultTiers(_ n: Int) -> [PlayerTier] {
        guard n > Balance.packTierShares.count else { return [PlayerTier(id: Balance.packBaseTier.id, name: Balance.packBaseTier.name, count: n)] }
        var upper: [PlayerTier] = []
        var used = 0
        for t in Balance.packTierShares {
            let count = max(1, Int((Double(n) * t.share).rounded()))
            upper.append(PlayerTier(id: t.id, name: t.name, count: count))
            used += count
        }
        while used >= n, let i = upper.indices.max(by: { upper[$0].count < upper[$1].count }), upper[i].count > 1 {
            upper[i].count -= 1
            used -= 1
        }
        return [PlayerTier(id: Balance.packBaseTier.id, name: Balance.packBaseTier.name, count: n - used)] + upper
    }

    /// Auto-fill: sorts the selected items by value and makes the units. The best items go one to a unit. The items
    /// that are left are the cheapest ones, and they go on the base units. Each unit has at least one item.
    /// The units are in ascending order of value, so the slots of the base tier come first.
    func refillPack(_ packID: UUID) {
        guard var pack = playerPack(packID), pack.isDraft else { return }
        pack.picked = pack.picked.filter { card($0) != nil || sealedItem($0) != nil }
        let valued: [(id: UUID, value: Double)] = pack.picked.map { ($0, packItemValue($0)) }
        let items = valued.sorted { $0.value == $1.value ? $0.id.uuidString < $1.id.uuidString : $0.value > $1.value }
        let n = min(pack.wantSize, items.count)
        var units = [UnitContents](repeating: UnitContents(), count: n)
        func put(_ id: UUID, _ slot: Int) {
            if card(id) != nil { units[slot].cardIDs.append(id) } else { units[slot].sealedIDs.append(id) }
        }
        for i in 0..<n { put(items[n - 1 - i].id, i) }
        let tierUnits = pack.tiers.reduce(0) { $0 + $1.count }
        let tiers: [PlayerTier] = tierUnits == n && !pack.tiers.isEmpty ? pack.tiers : Self.packDefaultTiers(n)
        let base = max(1, tiers.first?.count ?? n)
        if n > 0 { for (k, item) in items.dropFirst(n).enumerated() { put(item.id, k % base) } }
        pack.units = packSortedUnits(units)
        if pack.tiers != tiers {
            pack.tiers = tiers
            pack.claimedCounts = nil
        }
        updatePack(packID) { $0 = pack }
        save()
    }

    /// Moves an item of a draft to the next unit up or down. The units get their order by value again.
    func movePackItem(_ packID: UUID, item: UUID, up: Bool) {
        guard var pack = playerPack(packID), pack.isDraft,
              let from = pack.units.firstIndex(where: { $0.cardIDs.contains(item) || $0.sealedIDs.contains(item) }) else { return }
        let to = from + (up ? 1 : -1)
        guard pack.units.indices.contains(to), pack.units[from].cardIDs.count + pack.units[from].sealedIDs.count > 1 else { return }
        if pack.units[from].cardIDs.contains(item) {
            pack.units[from].cardIDs.removeAll { $0 == item }
            pack.units[to].cardIDs.append(item)
        } else {
            pack.units[from].sealedIDs.removeAll { $0 == item }
            pack.units[to].sealedIDs.append(item)
        }
        pack.units = packSortedUnits(pack.units)
        updatePack(packID) { $0 = pack }
        save()
    }

    /// The units in ascending order of value. Units of the same value keep their sequence.
    private func packSortedUnits(_ units: [UnitContents]) -> [UnitContents] {
        let valued: [(offset: Int, unit: UnitContents, value: Double)] = units.enumerated().map { ($0.offset, $0.element, packUnitValue($0.element)) }
        let sorted = valued.sorted { $0.value == $1.value ? $0.offset < $1.offset : $0.value < $1.value }
        return sorted.map { $0.unit }
    }

    // MARK: Tier editor

    /// Sets the number of units of a tier above the base tier. The base tier takes the difference.
    func setPackTierCount(_ packID: UUID, tier: Int, count: Int) {
        updatePack(packID) { pack in
            guard pack.isDraft, tier > 0, tier < pack.tiers.count, count >= 1 else { return }
            let base = pack.tiers[0].count - (count - pack.tiers[tier].count)
            guard base >= 1 else { return }
            pack.tiers[0].count = base
            pack.tiers[tier].count = count
            pack.claimedCounts = nil
        }
        save()
    }

    func renamePackTier(_ packID: UUID, tier: Int, name: String) {
        updatePack(packID) { pack in
            guard pack.isDraft, pack.tiers.indices.contains(tier) else { return }
            pack.tiers[tier].name = String(name.prefix(16))
        }
        save()
    }

    /// Adds a tier of one unit directly above the base tier.
    func addPackTier(_ packID: UUID) {
        updatePack(packID) { pack in
            guard pack.isDraft, pack.tiers.count < Balance.packMaxTiers, let base = pack.tiers.first, base.count >= 2 else { return }
            var n = pack.tiers.count
            while pack.tiers.contains(where: { $0.id == "tier\(n)" }) { n += 1 }
            pack.tiers[0].count -= 1
            pack.tiers.insert(PlayerTier(id: "tier\(n)", name: "Tier \(n)", count: 1), at: 1)
            pack.claimedCounts = nil
        }
        save()
    }

    /// Removes a tier above the base tier. Its units go to the base tier.
    func removePackTier(_ packID: UUID, tier: Int) {
        updatePack(packID) { pack in
            guard pack.isDraft, tier > 0, tier < pack.tiers.count else { return }
            pack.tiers[0].count += pack.tiers[tier].count
            pack.tiers.remove(at: tier)
            pack.claimedCounts = nil
        }
        save()
    }

    /// The slots of a tier.
    static func packTierSlots(_ tiers: [PlayerTier], tier: Int) -> Range<Int> {
        let start = tiers.prefix(tier).reduce(0) { $0 + $1.count }
        return start..<(start + tiers[tier].count)
    }

    // MARK: Advertised odds

    /// Sets the count that the listing shows for a tier above the base tier. The base tier takes the difference.
    /// A count that is not the real count is a lie (`HiddenActKind.falseOdds`).
    func setPackClaim(_ packID: UUID, tier: Int, count: Int) {
        updatePack(packID) { pack in
            guard pack.isDraft, tier > 0, tier < pack.tiers.count, count >= 0 else { return }
            var counts = pack.claimedCounts ?? pack.tiers.map(\.count)
            counts[tier] = count
            let base = pack.size - counts.dropFirst().reduce(0, +)
            guard base >= 0 else { return }
            counts[0] = base
            pack.claimedCounts = counts == pack.tiers.map(\.count) ? nil : counts
        }
        save()
    }

    /// Sets the chase value that the listing shows. Nil: the real value.
    func setPackClaimedChase(_ packID: UUID, value: Double?) {
        updatePack(packID) { if $0.isDraft { $0.claimedChase = value.flatMap { $0 > 0 ? $0 : nil } } }
        save()
    }

    // MARK: Numbers of a draft

    /// The value of each unit of a pack. A draft and a run on sale use the prices of today. `values` holds the prices
    /// at the publish.
    func packUnitValues(_ pack: PlayerPack) -> [Double] { pack.units.map { packUnitValue($0) } }

    func packStats(_ pack: PlayerPack) -> PackStats {
        let values = pack.isDraft ? packUnitValues(pack) : pack.values
        let total = values.reduce(0, +)
        let n = Double(max(1, values.count))
        let revenue = pack.price * Double(values.count)
        let fee = pack.channels.map { $0.spec.feeRate * pack.price + $0.spec.feeFixed }.min() ?? 0
        return PackStats(itemValue: total, ev: total / n, ratio: pack.price > 0 ? total / n / pack.price : 0, revenue: revenue,
                         packaging: pack.packaging.unitCost * Double(values.count), fees: fee * Double(values.count))
    }

    /// The real tiers of a pack as engine tiers. The band of a tier is the least value and the largest value of its
    /// units, as multiples of the price.
    func packEngineTiers(_ pack: PlayerPack, values: [Double]) -> [PackTier] {
        guard pack.price > 0 else { return [] }
        return pack.tiers.indices.map { k in
            let slots = Self.packTierSlots(pack.tiers, tier: k)
            let part = slots.clamped(to: 0..<values.count).map { values[$0] }
            let low = (part.min() ?? 0) / pack.price
            let high = max((part.max() ?? 0) / pack.price, 0.01)
            return PackTier(id: pack.tiers[k].id, name: pack.tiers[k].name, count: pack.tiers[k].count, low: min(low, high), high: high)
        }
    }

    /// The tiers that the listing shows, and the expected value that the listing implies as a multiple of the price.
    /// Nil: the listing shows the real tiers.
    func packClaim(_ pack: PlayerPack, tiers: [PackTier], values: [Double]) -> (tiers: [PackTier], ev: Double, odds: Bool, chase: Bool)? {
        guard pack.disclosure != .none, pack.price > 0, !tiers.isEmpty, !values.isEmpty else { return nil }
        let counts = pack.claimedCounts ?? tiers.map(\.count)
        let falseOdds = counts != tiers.map(\.count)
        let realChase = values.last ?? 0
        let falseChase = (pack.claimedChase ?? 0) > realChase * Balance.packChaseClaimSlack
        guard falseOdds || falseChase, counts.count == tiers.count else { return nil }
        var claimed: [PackTier] = []
        var total = 0.0
        for (k, tier) in tiers.enumerated() {
            let slots = Self.packTierSlots(pack.tiers, tier: k).clamped(to: 0..<values.count)
            let mean = slots.isEmpty ? 0 : slots.reduce(0) { $0 + values[$1] } / Double(slots.count)
            total += mean * Double(counts[k])
            let top = k == tiers.count - 1 && falseChase
            claimed.append(PackTier(id: tier.id, name: tier.name, count: counts[k], low: tier.low,
                                    high: top ? (pack.claimedChase ?? 0) / pack.price : tier.high))
        }
        if falseChase, let chase = pack.claimedChase { total += chase - realChase }
        return (claimed, total / Double(values.count) / pack.price, falseOdds, falseChase)
    }

    // MARK: Channels

    var packBanUntil: Int? {
        guard let day = data.sellerRecords[SellerPlatform.ebay.rawValue]?.packBanUntil, day > data.day else { return nil }
        return day
    }

    /// Nil: the player can sell packs on the channel. If not, the reason.
    func packChannelLock(_ channel: PackChannel) -> String? {
        guard Balance.packChannelsOpen.contains(channel) else { return "Not available." }
        switch channel {
        case .online:
            if let day = packBanUntil { return "The platform banned your packs until \(GameCalendar.date(day).shortText)." }
            return nil
        case .social, .booth, .store:
            return packOtherChannelLock(channel)
        }
    }

    /// The problems that stop the publish of a draft.
    func packPublishProblems(_ pack: PlayerPack) -> [String] {
        var out: [String] = []
        if pack.name.trimmingCharacters(in: .whitespaces).isEmpty { out.append("Give the pack a name.") }
        if pack.price < 1 { out.append("Set a price of $1 or more.") }
        let limit = packRunLimit
        if pack.size < Balance.packMinSize { out.append("A run needs \(Balance.packMinSize) units or more. This run has \(pack.size).") }
        if pack.size > limit { out.append("Your trust permits a run of \(limit) units at most.") }
        if pack.units.contains(where: { $0.cardIDs.isEmpty && $0.sealedIDs.isEmpty }) { out.append("Each unit needs one item or more.") }
        if pack.tiers.reduce(0, { $0 + $1.count }) != pack.size || pack.tiers.contains(where: { $0.count < 1 }) {
            out.append("The tiers do not match the units. Use Auto-fill.")
        }
        let ids = pack.units.flatMap { $0.cardIDs + $0.sealedIDs }
        if Set(ids).count != ids.count { out.append("An item is in two units. Use Auto-fill.") }
        let bad = ids.filter { packItemProblem($0) != nil }
        if !bad.isEmpty { out.append("\(bad.count) \(bad.count == 1 ? "item is" : "items are") not free now, for example \(packItemName(bad[0])). Take \(bad.count == 1 ? "it" : "them") out.") }
        if pack.channels.isEmpty { out.append("Select a channel.") }
        for channel in Balance.packChannelsOpen where pack.channels.contains(channel) {
            if let lock = packChannelLock(channel) { out.append("\(channel.spec.label): \(lock)") }
        }
        if let id = pack.partner, let block = partnerBlock(id) { out.append("\(Influencer.id(id)?.name ?? "The partner"): \(block).") }
        if openPlayerPacks.count >= Balance.packMaxOpenRuns { out.append("You have \(Balance.packMaxOpenRuns) runs on sale. Close one first.") }
        if activeEvent != nil || activeStream != nil || counterSession != nil || data.liveAuction != nil {
            out.append("Finish the show, the stream, or the auction first.")
        }
        let cost = pack.packaging.unitCost * Double(pack.size)
        if !canAfford(cost) { out.append("The packaging costs \(money(cost)). You do not have it.") }
        return out
    }

    /// Notes for the player before the publish. They do not stop it.
    func packPublishWarnings(_ pack: PlayerPack) -> [String] {
        var out: [String] = []
        let stats = packStats(pack)
        let values = packUnitValues(pack)
        let tiers = packEngineTiers(pack, values: values)
        if stats.ratio < 0.5 { out.append("The mean unit is worth \(Int((stats.ratio * 100).rounded()))% of the price. Most buyers will leave a bad review.") }
        if stats.ratio > 1.0 { out.append("The mean unit is worth more than the price. You lose money on each sale.") }
        if let claim = packClaim(pack, tiers: tiers, values: values) {
            if claim.odds { out.append("The advertised odds are not the real odds. That is a lie, and buyers can find it.") }
            if claim.chase { out.append("The advertised chase is not in the run. That is a lie, and buyers can find it.") }
        }
        if pack.disclosure == .none { out.append("With no odds on the listing, only buyers who try unknown sellers see the pack.") }
        if pack.channels.contains(.online), packTrust < Balance.packOnlineTrustGate {
            out.append("Your trust is below \(Int(Balance.packOnlineTrustGate)). The online listing sells \(Balance.packOnlineLowTrustUnits) units at most.")
        }
        return out
    }

    // MARK: Publish

    private func setPoolStatus(_ ids: Set<UUID>, from: ItemStatus?, to: ItemStatus?) -> Int {
        var n = 0
        for i in data.raw.indices where ids.contains(data.raw[i].id) && data.raw[i].status == from { data.raw[i].status = to; n += 1 }
        for i in data.slabs.indices where ids.contains(data.slabs[i].id) && data.slabs[i].status == from { data.slabs[i].status = to; n += 1 }
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) && data.sealed[i].status == from { data.sealed[i].status = to; n += 1 }
        return n
    }

    /// Publishes a draft: opens the run, pays the packaging, and puts each item in escrow.
    /// Returns nil when the run is on sale. If not, the reason.
    func publishPack(_ packID: UUID) -> String? {
        guard var pack = playerPack(packID), pack.isDraft else { return "The pack is on sale already." }
        packSpotFakes(pack.units.flatMap { $0.cardIDs + $0.sealedIDs })
        if let problem = packPublishProblems(pack).first { return problem }
        let values = packUnitValues(pack)
        let tiers = packEngineTiers(pack, values: values)
        let claim = packClaim(pack, tiers: tiers, values: values)
        let size = pack.size
        let result = openPackRun(seller: .player, title: pack.name, price: pack.price, tiers: tiers, size: size,
                                 disclosure: pack.disclosure, limited: true, sellRate: 0, pool: nil, claimed: claim?.tiers)
        guard case .success(let run) = result else { return "The tiers of the run are not valid. Use Auto-fill." }
        let ids = Set(pack.units.flatMap { $0.cardIDs + $0.sealedIDs })
        let escrowed = setPoolStatus(ids, from: nil, to: .inMysteryPool)
        guard escrowed == ids.count else {
            // An item changed between the check and the escrow. Undo all of it.
            _ = setPoolStatus(ids, from: .inMysteryPool, to: nil)
            data.creator.runs.removeAll { $0.id == run.id }
            save()
            return "An item is not free now. Use Auto-fill."
        }
        if let k = data.creator.runs.firstIndex(where: { $0.id == run.id }) {
            data.creator.runs[k].realEV = values.reduce(0, +) / Double(size) / pack.price
            data.creator.runs[k].claimedEV = claim?.ev
        }
        let cost = pack.packaging.unitCost * Double(size)
        if cost > 0 { addLedger(-cost, .supplies, "Packaging · \(pack.name) · \(size) units") }
        pack.runID = run.id
        pack.picked = []
        pack.states = [PackUnitState](repeating: .pool, count: size)
        pack.values = values
        pack.itemsAdded = ids.count
        pack.publishedDay = data.day
        pack.packagingCost = cost
        if pack.channels.contains(.social) { pack.socialStart = data.day }
        if let claim {
            let weight = min(3, max(0.5, pack.price * Double(size) / 1_000))
            if claim.odds {
                let act = recordHiddenAct(.falseOdds, weight: weight, note: "The listing of \(pack.name) shows odds that are not real.", sourceID: pack.id)
                pack.lies.append(PackLie(actID: act, kind: .falseOdds, day: data.day))
            }
            if claim.chase {
                let act = recordHiddenAct(.falseChase, weight: weight, note: "The listing of \(pack.name) shows a chase that is not in the run.", sourceID: pack.id)
                pack.lies.append(PackLie(actID: act, kind: .falseChase, day: data.day))
            }
        }
        data.creator.packSeller.disclosures.append(pack.disclosure)
        data.creator.packSeller.disclosures = Array(data.creator.packSeller.disclosures.suffix(Balance.trustOpenRuns * 2))
        updatePack(packID) { $0 = pack }
        startPartner(pack)
        log("You put \(pack.name) on sale: \(size) units at \(money(pack.price)).\(cost > 0 ? " The packaging cost \(money(cost))." : "")", cash: cost > 0 ? -cost : nil)
        saveNow()
        return nil
    }

    // MARK: Balance

    /// The item count of a pack (rule: items added == in the pool + sold + returned + lost). A later guardrail calls
    /// this function for each pack.
    func packBalance(_ pack: PlayerPack) -> PackBalance {
        var held = Set<UUID>()
        for (slot, state) in pack.states.enumerated() where state == .pool || state == .returning {
            held.formUnion(pack.units[slot].cardIDs)
            held.formUnion(pack.units[slot].sealedIDs)
        }
        var inPool = 0
        for c in data.raw + data.slabs where c.status == .inMysteryPool && held.contains(c.id) { inPool += 1 }
        for s in data.sealed where s.status == .inMysteryPool && held.contains(s.id) { inPool += 1 }
        return PackBalance(added: pack.itemsAdded, inPool: inPool, sold: pack.itemsSold, returned: pack.itemsReturned, lost: pack.itemsLost)
    }

    /// The first pack whose item count is wrong. Nil: all packs balance.
    var packBalanceFault: PlayerPack? { playerPacks.first { !$0.isDraft && !packBalance($0).ok } }

    /// Makes the items of a slot free again. Returns the number of items.
    private func freeUnit(_ unit: UnitContents) -> Int {
        setPoolStatus(Set(unit.cardIDs + unit.sealedIDs), from: .inMysteryPool, to: nil)
    }

    /// An item in a pool left the inventory or lost its escrow status: a theft, a loss, damage. The unit fails. The
    /// other items of the unit are free again. A buyer of that slot gets the money back.
    /// Call this function BEFORE the items leave the inventory lists.
    func poolItemsLost(_ ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        for p in data.creator.playerPacks.indices where !data.creator.playerPacks[p].isDraft {
            var pack = data.creator.playerPacks[p]
            var changed = false
            for slot in pack.states.indices where pack.states[slot] == .pool || pack.states[slot] == .returning {
                let unit = pack.units[slot]
                let all = unit.cardIDs + unit.sealedIDs
                let gone = all.filter { ids.contains($0) }
                guard !gone.isEmpty else { continue }
                // Only an item that is in escrow now counts. The caller removes the lost items after this call.
                let lost = setPoolStatus(Set(gone), from: .inMysteryPool, to: .inMysteryPool)
                pack.itemsLost += lost
                pack.itemsReturned += setPoolStatus(Set(all).subtracting(gone), from: .inMysteryPool, to: nil)
                if pack.states[slot] == .returning, let s = pack.sales.firstIndex(where: { $0.slot == slot && !$0.returned }) {
                    pack.sales[s].returned = true
                    refund(&pack, sale: s)
                }
                pack.states[slot] = .failed
                changed = true
                log("An item of a unit of \(pack.name) is gone. The unit is out of the run.")
            }
            if changed { data.creator.playerPacks[p] = pack }
        }
    }

    /// Finds the pool items that left the inventory with no call to `poolItemsLost`, and fails their units. It keeps
    /// the item count exact when a new loss path forgets the call.
    private func reconcilePackPools() {
        var escrow = Set<UUID>()
        for c in data.raw + data.slabs where c.status == .inMysteryPool { escrow.insert(c.id) }
        for s in data.sealed where s.status == .inMysteryPool { escrow.insert(s.id) }
        for p in data.creator.playerPacks.indices where !data.creator.playerPacks[p].isDraft {
            var pack = data.creator.playerPacks[p]
            var changed = false
            for slot in pack.states.indices where pack.states[slot] == .pool || pack.states[slot] == .returning {
                let all = pack.units[slot].cardIDs + pack.units[slot].sealedIDs
                let gone = all.filter { !escrow.contains($0) }
                guard !gone.isEmpty else { continue }
                pack.itemsLost += gone.count
                pack.itemsReturned += setPoolStatus(Set(all).subtracting(gone), from: .inMysteryPool, to: nil)
                if pack.states[slot] == .returning, let s = pack.sales.firstIndex(where: { $0.slot == slot && !$0.returned }) {
                    pack.sales[s].returned = true
                    refund(&pack, sale: s)
                }
                pack.states[slot] = .failed
                changed = true
                log("An item of a unit of \(pack.name) is gone. The unit is out of the run.")
            }
            if changed { data.creator.playerPacks[p] = pack }
        }
    }

    // MARK: Money

    /// Gives the buyer of a sale the money back. The money comes out of the held payment of that day if the channel
    /// did not pay it yet. If not, it comes out of the account. The fee of the sale stays with the channel.
    private func refund(_ pack: inout PlayerPack, sale s: Int) {
        guard !pack.sales[s].refunded else { return }
        let sale = pack.sales[s]
        pack.sales[s].refunded = true
        pack.refunds += sale.paid
        if let h = pack.held.firstIndex(where: { $0.saleDay == sale.day && $0.channel == sale.channel && $0.gross - $0.refunded >= sale.paid - 0.005 }) {
            pack.held[h].refunded += sale.paid
            return
        }
        let label = "Refund · \(pack.name) · \(sale.channel.spec.label)"
        if sale.channel.spec.business, data.cardStore != nil {
            asBusiness { _ = bizLedger(-sale.paid, .refund, label) }
        } else {
            addLedger(-sale.paid, .refund, label, account: .personal)
        }
        pack.netIn = (pack.netIn ?? 0) - sale.paid
        settlePartner(&pack, business: sale.channel.spec.business)
    }

    /// Gives the buyer of one sale the money back (a booth buyer with a bad pack). The items do not come back.
    func refundPackSale(_ packID: UUID, index: Int) {
        guard var pack = playerPack(packID), let s = pack.sales.firstIndex(where: { $0.index == index }) else { return }
        refund(&pack, sale: s)
        updatePack(packID) { $0 = pack }
    }

    /// Books the money of a sale. A channel that is not the booth pays through a held payment of the day.
    private func bookSale(_ pack: inout PlayerPack, channel: PackChannel, cash: Bool) {
        let spec = channel.spec
        let fee = ((pack.price * spec.feeRate + spec.feeFixed) * 100).rounded() / 100
        pack.gross += pack.price
        pack.fees += fee
        // The sale completes now. A held payment can reach the ledger on a later day.
        noteSale(pack.price)
        if cash {
            addLedger(pack.price, .sale, "\(pack.name) · \(spec.label)", account: .personal, cash: true)
            pack.netIn = (pack.netIn ?? 0) + pack.price
            settlePartner(&pack, business: false)
            return
        }
        let today = data.day
        if let h = pack.held.firstIndex(where: { $0.saleDay == today && $0.channel == channel }) {
            pack.held[h].gross += pack.price
            pack.held[h].fee += fee
        } else {
            pack.held.append(HeldPayment(saleDay: today, channel: channel, releaseDay: today + spec.holdDays, gross: pack.price, fee: fee))
        }
    }

    /// Pays the held payments whose day came. The fee is charged also when the buyers got all the money back.
    /// Returns the net amount from the channels that hold money for one day or more.
    private func releasePackHolds(_ pack: inout PlayerPack) -> Double {
        let today = data.day
        var paid = 0.0
        for h in pack.held where h.releaseDay <= today {
            let net = max(0, h.gross - h.refunded)
            let spec = h.channel.spec
            let label = "\(pack.name) · \(spec.label)"
            if spec.business, data.cardStore != nil {
                asBusiness {
                    if net > 0.005 { _ = bizLedger(net, .sale, label) }
                    if h.fee > 0.005 { _ = bizLedger(-h.fee, .paymentFees, "Fees · " + label) }
                }
            } else {
                if net > 0.005 { addLedger(net, .sale, label, account: .personal) }
                if h.fee > 0.005 { addLedger(-h.fee, .paymentFees, "Fees · " + label, account: .personal) }
            }
            pack.netIn = (pack.netIn ?? 0) + net - h.fee
            settlePartner(&pack, business: spec.business)
            if spec.holdDays > 0 { paid += net - h.fee }
        }
        pack.held.removeAll { $0.releaseDay <= today }
        return paid
    }

    // MARK: Demand

    /// The share of the shoppers that the channel still has today. Many pack sales on a channel use up its buyers
    /// (Model/Demand.swift).
    func packChannelDemand(_ channel: PackChannel) -> Double {
        let heat = data.demand.channels[channel.demandKey] ?? 0
        let room = Balance.demandChannelRoom + Double(followerTier) * Balance.demandRoomPerFollowerTier
        return 1 / (1 + heat / room)
    }

    // MARK: Sales

    /// What a shopper thinks a unit is worth, as a multiple of the price.
    func packSeen(_ run: PackRun, trust: Double) -> Double {
        run.disclosure == .none ? Balance.packSeenHiddenBase + Balance.packSeenHiddenTrust * trust / 100 : run.shownEV
    }

    /// `seen`: what a shopper thinks a unit is worth, and `real`: what a unit of the run is worth, each as a multiple
    /// of the price. The listing can change `seen`. It cannot change `real`, so a pack that is far too expensive for its
    /// contents does not sell, with no regard to the listing.
    static func packAppeal(seen: Double, real: Double) -> Double {
        let curve = min(Balance.packAppealRange.upperBound,
                        max(Balance.packAppealRange.lowerBound, exp(Balance.packAppealSlope * (seen - Balance.packAppealCenter))))
        let worth = (real - Balance.packDeadRatio) / (Balance.packFairRatio - Balance.packDeadRatio)
        return curve * min(1, max(0, worth))
    }

    /// The share of the shoppers of a channel that buy a unit.
    func packConvert(_ pack: PlayerPack, run: PackRun, channel: PackChannel) -> Double {
        let trust = packTrust
        var convert = channel.spec.base * Self.packAppeal(seen: packSeen(run, trust: trust), real: run.ev)
            * (Balance.packConvertTrustBase + trust / 100) * Balance.packDisclosureFactor(run.disclosure) * packHype(run)
        // Perk 15 (Celeste, `PerkID.wealthyBuyers`).
        if pack.price >= Balance.perkWealthyPrice, perkActive(.wealthyBuyers) { convert *= Balance.perkWealthyFactor }
        // An open callout from an influencer takes a share of the buyers (Model/InfluencerCallouts.swift).
        convert *= 1 - packCalloutPenalty
        // The audience sentiment (Model/Sentiment.swift). The pack sells to the audience of the player.
        convert *= sentimentDemand(playerAudience)
        // The opening "Audience without a home": the buyers of a paused run look for a pack (Model/InfluencerAmbient.swift).
        for o in openings where o.kind == .scandalAudience {
            convert *= 1 + Balance.openingScandalConvert * audienceOverlap(o.influencerID)
        }
        return convert
    }

    /// The shoppers that see the pack on a channel today.
    func packShoppers(_ pack: PlayerPack, run: PackRun, channel: PackChannel) -> Double {
        var shoppers: Double
        switch channel {
        case .online: shoppers = Balance.packShopperBase + packRating * Balance.packShopperPerStar + (pack.runID.map { packPromoShoppers($0) } ?? 0)
        case .social, .booth, .store: shoppers = packOtherShoppers(pack, channel: channel)
        }
        if run.disclosure == .none { shoppers = min(shoppers, Balance.packTrialPool) }
        return shoppers
    }

    /// The units that a channel can still sell today: the daily cap, and the low-trust limit of the online listing.
    func packDailyRoom(_ pack: PlayerPack, channel: PackChannel) -> Int {
        let today = data.day
        let cap = Int((Double(pack.size) * Balance.packDailyCapShare).rounded(.up))
        var room = cap - pack.sales.filter { $0.day == today && $0.channel == channel }.count
        if channel == .online, packTrust < Balance.packOnlineTrustGate {
            room = min(room, Balance.packOnlineLowTrustUnits - (pack.soldBy[channel.rawValue] ?? 0))
        }
        return max(0, room)
    }

    static func packStars(paid: Double, got: Double, packaging: PackPackaging, lied: Bool) -> Int {
        let v = paid > 0 ? got / paid : 0
        var stars = Balance.packStarLimits.first { v < $0.below }?.stars ?? 5
        stars = min(5, stars + packaging.starBonus)
        if lied { stars -= 1 }
        return max(1, stars)
    }

    /// `honestRun`: see `Balance.packHonestRunValue`.
    static func packReturnChance(paid: Double, got: Double, honestRun: Bool) -> Double {
        if honestRun { return Balance.packReturnBase }
        let v = paid > 0 ? got / paid : 0
        return Balance.packReturnLimits.first { v < $0.below }?.chance ?? Balance.packReturnBase
    }

    /// Sells the next unit of the run on a channel. The engine gives the slot. Each roll of the sale uses a seed from
    /// the run seed and the position of the sale, so a relaunch gives the same buyer.
    /// Nil: no unit sold. A slot whose unit failed or was pulled is used up with no money.
    @discardableResult
    func sellPackUnit(_ packID: UUID, channel: PackChannel, cash: Bool = false, gift: Bool = false) -> PackSale? {
        guard var pack = playerPack(packID), let run = packRun(pack.runID), !run.closed, let draw = run.nextDraw,
              pack.states.indices.contains(draw.slot) else { return nil }
        let slot = draw.slot
        guard pack.states[slot] == .pool else {
            // The unit is not there. The buyer gets the money back at once, so no money moves.
            // A buyer who draws the slot of a chase that the player took out finds that lie.
            if pack.states[slot] == .pulled, let l = pack.lies.firstIndex(where: { $0.kind == .pulledChase && $0.discoveredDay == nil }) {
                pack.lies[l].discoveredDay = data.day
                data.creator.packSeller.discoveredLies.append(data.day)
                removeOddsSeal()
                data.social.authenticity = max(0, data.social.authenticity - Balance.packAuthLie)
                exposeHiddenAct(pack.lies[l].actID, inDays: 0)
                updatePack(packID) { $0 = pack }
                log("A buyer of \(pack.name) drew the unit of the chase that you took out. The lie is out.")
            }
            takePackUnit(runID: run.id, byPlayer: false)
            return nil
        }
        var rng = SplitMix64(seed: SplitMix64.mix(run.seed, UInt64(draw.index), 0x5A1E))
        let unit = pack.units[slot]
        let ids = unit.cardIDs + unit.sealedIDs
        let got = ids.reduce(0) { $0 + packBuyerValue($1) }
        // The segments of the unit, for the sentiment of the review. The items can leave the Inventory below.
        let segments = sentimentSegments(ofItems: ids)
        let paid = gift ? 0 : pack.price
        let lied = run.claimed != nil && run.shownEV > run.ev + 0.000_001
        let stars = Self.packStars(paid: pack.price, got: got, packaging: pack.packaging, lied: lied)
        var sale = PackSale(index: draw.index, slot: slot, day: data.day, channel: channel, paid: paid, got: got, stars: stars)
        let spec = channel.spec
        let comesBack = !gift && spec.returns
            && rng.chance(Self.packReturnChance(paid: pack.price, got: got, honestRun: Self.packIsHonestRun(pack, run: run)))
        if comesBack {
            // The items stay in escrow until the unit is back.
            pack.states[slot] = .returning
            sale.returnDay = data.day + Balance.packReturnDays.lowerBound
                + rng.below(Balance.packReturnDays.upperBound - Balance.packReturnDays.lowerBound + 1)
        } else {
            registerPokedex()
            noteAudienceSale(ids)
            noteAllocationSold(ids, offShelf: channel == .online || channel == .social)
            let set = Set(ids)
            var removed = 0
            data.raw.removeAll { let hit = set.contains($0.id) && $0.status == .inMysteryPool; removed += hit ? 1 : 0; return hit }
            data.slabs.removeAll { let hit = set.contains($0.id) && $0.status == .inMysteryPool; removed += hit ? 1 : 0; return hit }
            data.sealed.removeAll { let hit = set.contains($0.id) && $0.status == .inMysteryPool; removed += hit ? 1 : 0; return hit }
            pack.itemsSold += removed
            // An item that was not there is lost. `reconcilePackPools` finds this case first, so this count is 0.
            pack.itemsLost += ids.count - removed
            pack.states[slot] = gift ? .gifted : .sold
            if !gift { data.creator.packSeller.unitsSold += 1 }
        }
        if !gift {
            pack.soldBy[channel.rawValue, default: 0] += 1
            bookSale(&pack, channel: channel, cash: cash)
            // The review.
            let texts = Balance.packReviewTexts[stars] ?? [""]
            addPackReview(PackReview(day: data.day, stars: stars, paid: pack.price, got: got, text: texts[rng.below(texts.count)], runID: run.id))
            pack.reviewCount += 1
            sentimentReview(stars: stars, segments: segments)
            if stars == 1 {
                pack.oneStars += 1
                blamePartner(&pack, refund: false)
                data.social.authenticity = max(0, data.social.authenticity - Balance.packAuthOneStar)
            }
            if !comesBack, rng.chance(Balance.packRepeatChance(stars: stars)) { data.creator.packSeller.repeatBuyers += 1 }
            data.demand.channels[channel.demandKey, default: 0] += Balance.packDemandPerUnit
        }
        pack.sales.append(sale)
        // The pack must have the state of the slot before the engine takes the unit: the last unit closes the run.
        updatePack(packID) { $0 = pack }
        takePackUnit(runID: run.id, byPlayer: false)
        return sale
    }

    private func addPackReview(_ review: PackReview) {
        data.creator.reviews.append(review)
        let extra = data.creator.reviews.count - Balance.packReviewKeep
        guard extra > 0 else { return }
        for old in data.creator.reviews.prefix(extra) {
            data.creator.packSeller.oldReviews += 1
            data.creator.packSeller.oldStars += old.stars
            data.creator.packSeller.oldValue += Self.cappedValue(paid: old.paid, got: old.got)
        }
        data.creator.reviews.removeFirst(extra)
    }

    func packReviews(runID: UUID) -> [PackReview] { data.creator.reviews.filter { $0.runID == runID } }

    /// The sales of one day on a channel that sells at End Day.
    private func packDaySales(_ packID: UUID, channel: PackChannel, repeats: inout Int) -> Int {
        guard let pack = playerPack(packID), let run = packRun(pack.runID), !run.closed, packChannelLock(channel) == nil,
              packChannelActive(pack, channel: channel) else { return 0 }
        let expected = packShoppers(pack, run: run, channel: channel) * packConvert(pack, run: run, channel: channel)
            * packChannelDemand(channel)
        var rng = SplitMix64(seed: SplitMix64.mix(run.seed, UInt64(data.day), SplitMix64.hash(channel.rawValue)))
        var want = Int(expected) + (rng.chance(expected - expected.rounded(.down)) ? 1 : 0)
        // A buyer who liked a pack comes back for one unit.
        let back = min(repeats, max(0, packDailyRoom(pack, channel: channel) - want))
        want += back
        repeats -= back
        var sold = 0
        for _ in 0..<min(want, packDailyRoom(pack, channel: channel)) {
            guard packRun(pack.runID)?.closed == false else { break }
            if sellPackUnit(packID, channel: channel) != nil { sold += 1 }
        }
        return sold
    }

    // MARK: Returns, refunds, lies

    /// The units that come back today.
    private func packReturns(_ pack: inout PlayerPack) -> Int {
        let today = data.day
        var n = 0
        for s in pack.sales.indices {
            guard let day = pack.sales[s].returnDay, day <= today, !pack.sales[s].returned else { continue }
            let slot = pack.sales[s].slot
            pack.sales[s].returned = true
            guard pack.states[slot] == .returning else { continue }
            pack.itemsReturned += freeUnit(pack.units[slot])
            pack.states[slot] = .returned
            refund(&pack, sale: s)
            n += 1
        }
        return n
    }

    /// Anti-exploit item 3: the buyers of the whole run get the money back, the channels keep the fees, the run
    /// closes, and the platform bans the packs of the player when the run had `packBanMinSales` paid sales. The items of the sold units do not come back.
    private func refundWholeRun(_ packID: UUID) -> String? {
        guard var pack = playerPack(packID), !pack.refunded else { return nil }
        pack.refunded = true
        blamePartner(&pack, refund: true)
        var total = 0.0
        // A booth sale is cash at the table: the venue settles an angry buyer there (Model/PackChannels.swift).
        for s in pack.sales.indices where !pack.sales[s].refunded && pack.sales[s].paid > 0 && pack.sales[s].channel != .booth {
            total += pack.sales[s].paid
            refund(&pack, sale: s)
        }
        updatePack(packID) { $0 = pack }
        if let runID = pack.runID { closePackRun(runID) }
        // The ban needs a sample. The refunds above and the trust cost apply from the first sale.
        let ban = pack.sales.filter { $0.paid > 0 }.count >= Balance.packBanMinSales
        var record = data.sellerRecords[SellerPlatform.ebay.rawValue] ?? SellerRecord()
        if ban { record.packBanUntil = data.day + Balance.packBanDays }
        record.problems.append(data.day)
        data.sellerRecords[SellerPlatform.ebay.rawValue] = record
        data.social.authenticity = max(0, data.social.authenticity - Balance.packAuthRefund)
        let line = "The buyers of \(pack.name) got less than half of what they paid. All buyers got their money back (\(money(total))). The fees stay with the channels\(ban ? ", and the platform banned your packs for \(Balance.packBanDays) days" : "")."
        log(line)
        return line
    }

    func packLieChance(_ pack: PlayerPack) -> Double {
        min(Balance.packLieMax, Balance.packLieBase + Balance.packLiePerUnit * Double(pack.unitsSold))
    }

    /// The daily roll for each lie of a pack. A lie that comes out opens a callout (Model/Callouts.swift).
    private func packLieRolls(_ pack: inout PlayerPack, seed: UInt64) -> [String] {
        var lines: [String] = []
        let today = data.day
        let chance = packLieChance(pack)
        for l in pack.lies.indices where pack.lies[l].discoveredDay == nil {
            if let closed = pack.closedDay, today - closed >= Balance.packLieRetireDays {
                retireHiddenAct(pack.lies[l].actID)
                continue
            }
            var rng = SplitMix64(seed: SplitMix64.mix(seed, UInt64(today), UInt64(l), 0x11E))
            guard rng.chance(chance) else { continue }
            pack.lies[l].discoveredDay = today
            data.creator.packSeller.discoveredLies.append(today)
            removeOddsSeal()
            data.social.authenticity = max(0, data.social.authenticity - Balance.packAuthLie)
            exposeHiddenAct(pack.lies[l].actID, inDays: 0)
            lines.append("Buyers found a lie on the listing of \(pack.name). Your trust fell.")
        }
        if let closed = pack.closedDay, today - closed >= Balance.packLieRetireDays { pack.lies.removeAll { $0.discoveredDay == nil } }
        return lines
    }

    /// Takes the best unsold unit of the top tier out of an open run. The items are free again. It is a lie
    /// (`HiddenActKind.pulledChase`): the listing still counts the unit. A buyer who draws the slot gets the money back.
    @discardableResult
    func pullPackChase(_ packID: UUID) -> Bool {
        guard var pack = playerPack(packID), let run = packRun(pack.runID), !run.closed, !pack.tiers.isEmpty else { return false }
        let top = Self.packTierSlots(pack.tiers, tier: pack.tiers.count - 1)
        guard let slot = top.reversed().first(where: { pack.states.indices.contains($0) && pack.states[$0] == .pool }) else { return false }
        pack.itemsReturned += freeUnit(pack.units[slot])
        pack.states[slot] = .pulled
        let weight = min(3, max(0.5, pack.values[slot] / 200))
        let act = recordHiddenAct(.pulledChase, weight: weight, note: "You took the chase out of \(pack.name) while it was on sale.", sourceID: pack.id)
        pack.lies.append(PackLie(actID: act, kind: .pulledChase, day: data.day))
        updatePack(packID) { $0 = pack }
        log("You took the chase out of \(pack.name). The listing still shows it.")
        saveNow()
        return true
    }

    // MARK: Close

    /// The player closes the run. The unsold items are free again. The held payments stay until their day.
    func closePlayerPack(_ packID: UUID) {
        guard let pack = playerPack(packID), let runID = pack.runID else { return }
        closePackRun(runID)
        saveNow()
    }

    /// The engine closed the run: the last unit sold, or the player or the platform closed it (Model/PackRun.swift).
    func playerRunClosed(_ run: PackRun) {
        guard let p = data.creator.playerPacks.firstIndex(where: { $0.runID == run.id }) else { return }
        var pack = data.creator.playerPacks[p]
        guard pack.closedDay == nil else { return }
        var back = 0
        for slot in pack.states.indices where pack.states[slot] == .pool {
            back += freeUnit(pack.units[slot])
            pack.states[slot] = .released
        }
        pack.itemsReturned += back
        pack.closedDay = data.day
        data.creator.playerPacks[p] = pack
        log(back > 0 ? "\(pack.name) closed. \(back) unsold \(back == 1 ? "item is" : "items are") back in your inventory."
            : "\(pack.name) sold out.")
        resolveClosedRun(pack.id, early: run.sold < run.size)
    }

    /// The buyer got a 1-star value, before the packaging bonus (`packStarLimits`).
    static func packIsBadSale(_ sale: PackSale) -> Bool {
        sale.paid > 0 && sale.got < sale.paid * Balance.packStarLimits[0].below
    }

    /// The platform rule: the sold units give, in total, less than `packBadRunValue` of the price paid for them.
    /// It reads the value that each buyer got and not the stars, so premium packaging does not change it. It reads the
    /// total and not the number of bad sales, so an honest run of many small units and a few large ones is not bad.
    /// Unsold units do not count.
    static func packIsBadRun(_ pack: PlayerPack) -> Bool {
        let paid = pack.sales.filter { $0.paid > 0 }
        let price = paid.reduce(0) { $0 + $1.paid }
        return price > 0 && paid.reduce(0) { $0 + $1.got } < price * Balance.packBadRunValue
    }

    /// Half of the units of the run have a paid sale. The nightly rule waits for this: in a run of many small units and a
    /// few large ones, the large units often sell late. The close rule does not wait.
    static func packHalfSold(_ pack: PlayerPack) -> Bool {
        pack.sales.filter { $0.paid > 0 }.count * 2 >= pack.size
    }

    /// An honest run: true odds on the listing, no lie, and units that give `packHonestRunValue` of the price or more
    /// on average, by the composition of the pool. Its buyers get what the listing said.
    static func packIsHonestRun(_ pack: PlayerPack, run: PackRun) -> Bool {
        run.disclosure.showsOdds && run.claimed == nil && pack.lies.isEmpty && run.ev >= Balance.packHonestRunValue
    }

    /// The nightly platform rule reads the run total of this pack. It does not read an honest run: a part of such a run
    /// can give little, because the large units are not sold yet. The close and the sell-out read each run.
    private func packNightlyBadRun(_ pack: PlayerPack) -> Bool {
        if let run = packRun(pack.runID), Self.packIsHonestRun(pack, run: run) { return false }
        return Self.packHalfSold(pack) && Self.packIsBadRun(pack)
    }

    /// A run closed. The buyers of the sold units get the platform rule now, with no minimum number of reviews, so a
    /// close before `packBadRunMinReviews` reviews does not keep the money of a bad run. The rule reads the value that
    /// each buyer got, not the stars, so premium packaging does not change it. Unsold units have no consequence.
    ///
    /// `early`: the run closed with unsold units. A false listing comes out then, and each buyer who got less than
    /// the price gets the money back. A run that sold out keeps the daily roll of the lie (`packLieRolls`).
    private func resolveClosedRun(_ packID: UUID, early: Bool) {
        guard var pack = playerPack(packID), !pack.refunded else { return }
        let paid = pack.sales.filter { $0.paid > 0 }
        guard !paid.isEmpty else { return }
        let today = data.day
        if early, pack.lies.contains(where: { $0.discoveredDay == nil }), paid.contains(where: { $0.got < $0.paid }) {
            for l in pack.lies.indices where pack.lies[l].discoveredDay == nil {
                pack.lies[l].discoveredDay = today
                data.creator.packSeller.discoveredLies.append(today)
                data.social.authenticity = max(0, data.social.authenticity - Balance.packAuthLie)
                exposeHiddenAct(pack.lies[l].actID, inDays: 0)
            }
            removeOddsSeal()
            for s in pack.sales.indices where pack.sales[s].paid > 0 && pack.sales[s].got < pack.sales[s].paid { refund(&pack, sale: s) }
            updatePack(packID) { $0 = pack }
            log("You closed \(pack.name) early, and the listing was not true. Each buyer who got less than the price has the money back.")
        }
        guard Self.packIsBadRun(pack) else { return }
        _ = refundWholeRun(packID)
        // A booth sale with premium packaging got no refund at the table. It gets one now.
        guard var done = playerPack(packID) else { return }
        for s in done.sales.indices where done.sales[s].channel == .booth && Self.packIsBadSale(done.sales[s]) { refund(&done, sale: s) }
        updatePack(packID) { $0 = done }
    }

    /// The multiplier of the sales of a player run: the post of the player, and the promotions (phase 7).
    func playerPackHype(_ runID: UUID) -> Double {
        guard let pack = playerPack(runID: runID) else { return 1 }
        var hype = 1.0
        if let until = pack.hypeUntil, until >= data.day { hype *= Balance.packPostHype }
        hype *= packPromoHype(runID)
        return hype
    }

    // MARK: End Day

    /// The pack step of End Day. It runs directly before `calloutsEndDay`, so a lie that comes out today opens its
    /// callout today.
    func packsEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        reconcilePackPools()
        var repeats = data.creator.packSeller.repeatBuyers
        data.creator.packSeller.repeatBuyers = 0
        for id in data.creator.playerPacks.filter({ !$0.isDraft }).map(\.id) {
            // Sales.
            var sold: [String] = []
            for channel in PackChannel.allCases where channel != .booth && playerPack(id)?.channels.contains(channel) == true {
                let n = packDaySales(id, channel: channel, repeats: &repeats)
                if n > 0 { sold.append("\(n) \(channel.spec.label.lowercased())") }
            }
            guard var pack = playerPack(id) else { continue }
            if !sold.isEmpty { lines.append("\(pack.name): sold \(sold.joined(separator: ", ")).") }
            // Returns and payments.
            let back = packReturns(&pack)
            if back > 0 { lines.append("\(pack.name): \(back) \(back == 1 ? "unit came" : "units came") back. The \(back == 1 ? "buyer" : "buyers") got the money back.") }
            let paid = releasePackHolds(&pack)
            if paid > 0.005 {
                let waits = pack.heldTotal
                lines.append("\(pack.name): the platform paid \(money(paid)).\(waits > 0.005 ? " \(money(waits)) waits." : "")")
            }
            lines += packLieRolls(&pack, seed: packRun(pack.runID)?.seed ?? 0)
            updatePack(id) { $0 = pack }
            // The platform rule.
            if pack.reviewCount >= Balance.packBadRunMinReviews, packNightlyBadRun(pack),
               let line = refundWholeRun(id) {
                lines.append(line)
            }
        }
        // The platform rule counts also the reviews of all runs of the last days, so many small runs or an early
        // close do not get past it.
        let recent = data.creator.reviews.filter { $0.day > today - Balance.packBanDays }
        if recent.count >= Balance.packBadRunMinReviews,
           Double(recent.filter { $0.stars == 1 }.count) / Double(recent.count) > Balance.packBadRunShare {
            let runs = Set(recent.map(\.runID))
            for pack in data.creator.playerPacks where !pack.isDraft && !pack.refunded && pack.reviewCount > 0 {
                guard let runID = pack.runID, runs.contains(runID), packNightlyBadRun(pack) else { continue }
                if let line = refundWholeRun(pack.id) { lines.append(line) }
            }
        }
        lines += packMarketingEndDay()
        // Old packs leave the save. A pack with money or a unit on its way stays.
        data.creator.playerPacks.removeAll { pack in
            guard let closed = pack.closedDay, today - closed > Balance.packKeepDays else { return false }
            return pack.held.isEmpty && !pack.states.contains(.returning) && pack.lies.allSatisfy { $0.discoveredDay != nil }
        }
        return lines
    }
}
