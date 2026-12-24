import Foundation

// The pricing doctrine (docs/WHOLE_GAME_EXPANSION_PLAN.md, section A): one price factor for each pair of category and
// price band, in person and online. The store shelf, the show table, the listing sheet, and the reprice sweep read it.

/// What an item is, for its price.
enum PriceCategory: String, Codable, CaseIterable, Identifiable {
    case raw = "Raw singles", slab = "Slabs", sealed = "Sealed", pack = "Loose packs"
    var id: String { rawValue }
}

/// The market value of an item, in five bands.
enum PriceBand: Int, Codable, CaseIterable, Identifiable {
    case under5, to25, to100, to500, over500
    var id: Int { rawValue }

    static func of(_ market: Double) -> PriceBand {
        PriceBand(rawValue: Balance.priceBandLimits.firstIndex { market < $0 } ?? Balance.priceBandLimits.count) ?? .over500
    }

    var label: String {
        let limits = Balance.priceBandLimits.map { "$\(Int($0))" }
        switch self {
        case .under5: return "Under \(limits[0])"
        case .over500: return "\(limits[3]) and up"
        default: return "\(limits[rawValue - 1]) to \(limits[rawValue])"
        }
    }
}

/// Where the item sells.
enum PriceGroup: String, Codable, CaseIterable, Identifiable {
    /// The store shelf and the show table.
    case inPerson = "In person"
    case online = "Online"
    var id: String { rawValue }
}

extension Balance {
    /// The top of each price band but the last.
    static let priceBandLimits = [5.0, 25, 100, 500]
    static let doctrineRange = 0.5...2.0
    static let doctrineStep = 0.05
    /// A listing starts at 100% of its reference price.
    static let onlineDefaultPrice = 1.0
    /// A sweep changes a listing whose new price differs by this share or more.
    static let sweepMinChange = 0.03
}

/// The factors that the player changed. A pair with no entry has the default.
struct PricingDoctrine: Codable, Hashable {
    var factors: [String: Double] = [:]
    /// The Monday sweep with no confirm (decision 3). It needs the point-of-sale system and a clerk on duty.
    var weeklySweep = false

    private static func key(_ group: PriceGroup, _ category: PriceCategory, _ band: PriceBand) -> String {
        "\(group.rawValue)|\(category.rawValue)|\(band.rawValue)"
    }

    /// The factor that the player set. Nil: the default.
    func own(_ group: PriceGroup, _ category: PriceCategory, _ band: PriceBand) -> Double? { factors[Self.key(group, category, band)] }

    /// Loose packs with no factor use the sealed factor of the same band.
    func factor(_ group: PriceGroup, _ category: PriceCategory, _ band: PriceBand) -> Double {
        if let own = own(group, category, band) { return own }
        if category == .pack { return factor(group, .sealed, band) }
        if group == .online { return Balance.onlineDefaultPrice }
        return category == .sealed ? Balance.storeDefaultSealedPrice : Balance.storeDefaultPrice
    }

    mutating func set(_ group: PriceGroup, _ category: PriceCategory, _ band: PriceBand, _ factor: Double?) {
        factors[Self.key(group, category, band)] = factor.map { min(Balance.doctrineRange.upperBound, max(Balance.doctrineRange.lowerBound, $0)) }
    }

    /// The highest factor over the bands of a category.
    func top(_ group: PriceGroup, _ category: PriceCategory) -> Double { PriceBand.allCases.map { factor(group, category, $0) }.max() ?? 1 }
}

/// One listing that a sweep changes.
struct RepriceRow: Identifiable, Hashable {
    let id: UUID
    let name: String
    let slug: String
    let channel: Listing.Channel
    let old: Double
    let new: Double
}

@MainActor
extension GameStore {
    // MARK: - The factor of an item

    /// The own price factor of an item, which wins over the doctrine. Nil: no lock.
    func priceLock(_ id: UUID) -> Double? {
        switch itemSlot(id) {
        case .raw(let i): data.raw[i].shelfFactor
        case .slab(let i): data.slabs[i].shelfFactor
        case .sealed(let i): data.sealed[i].shelfFactor
        case nil: nil
        }
    }

    /// Locks the price of items at a share of market. Nil gives them the doctrine again.
    func setPriceLock(_ ids: Set<UUID>, _ factor: Double?) {
        for id in ids {
            switch itemSlot(id) {
            case .raw(let i): data.raw[i].shelfFactor = factor
            case .slab(let i): data.slabs[i].shelfFactor = factor
            case .sealed(let i): data.sealed[i].shelfFactor = factor
            case nil: break
            }
        }
        storeShelfGouge()
        save()
    }

    /// The lock, or the factor of the band of this market value. The market value is the quote that the player sees.
    func priceFactor(_ group: PriceGroup, id: UUID, market: Double, sealed: Bool = false, pack: Bool = false, slab: Bool = false) -> Double {
        var category: PriceCategory = pack ? .pack : sealed ? .sealed : slab ? .slab : .raw
        let lock: Double?
        switch itemSlot(id) {
        case .raw(let i): lock = data.raw[i].shelfFactor
        case .slab(let i): (lock, category) = (data.slabs[i].shelfFactor, .slab)
        case .sealed(let i): lock = data.sealed[i].shelfFactor
        case nil: lock = nil
        }
        return lock ?? data.pricing.factor(group, category, PriceBand.of(market))
    }

    // MARK: - The editor

    func setPriceFactor(_ group: PriceGroup, _ category: PriceCategory, _ band: PriceBand, _ factor: Double?) {
        data.pricing.set(group, category, band, factor)
        if group == .inPerson, category == .sealed || category == .pack { storeShelfGouge() }
        save()
    }

    /// Sets each band of a category.
    func setPriceFactors(_ group: PriceGroup, _ category: PriceCategory, _ factor: Double?) {
        for band in PriceBand.allCases { data.pricing.set(group, category, band, factor) }
        if group == .inPerson, category == .sealed || category == .pack { storeShelfGouge() }
        save()
    }

    func setWeeklySweep(_ on: Bool) {
        data.pricing.weeklySweep = on
        save()
    }

    /// The share of customers who accept a factor, when the most that a customer pays is uniform on `limit`.
    static func acceptShare(_ factor: Double, limit: ClosedRange<Double>) -> Double {
        min(1, max(0, (limit.upperBound - factor) / (limit.upperBound - limit.lowerBound)))
    }

    /// The text next to a factor in the editor: the share of customers in person, or the chance of a sale each day online.
    func acceptText(_ group: PriceGroup, _ category: PriceCategory, factor: Double) -> String {
        func percent(_ x: Double) -> String { x > 0 && x < 0.01 ? "<1%" : "\(Int((x * 100).rounded()))%" }
        switch group {
        case .inPerson:
            let seen = priceSeen(sealed: category == .sealed || category == .pack, price: factor)
            let share = percent(Self.acceptShare(seen, limit: category == .pack ? Balance.packBuyerLimit : Balance.storeBuyerLimit))
            // Investors buy sealed product only (`rollStoreSales`).
            guard category == .sealed else { return "\(share) accept" }
            return "\(share) accept ·\u{00A0}investors \(percent(Self.acceptShare(seen, limit: Balance.investorBuyerLimit)))"
        case .online:
            let ebay = "eBay \(percent(Self.listingChance(.ebay, ratio: factor, slab: category == .slab, sealed: category == .sealed || category == .pack))) a day"
            guard category == .raw else { return ebay }
            // The TCGplayer factor counts from the lowest listing, which is 90% to 99% of market.
            return "TCGplayer \(percent(Self.listingChance(.tcgplayer, ratio: factor * 0.945, slab: false, sealed: false))) ·\u{00A0}\(ebay)"
        }
    }

    // MARK: - Listing prices

    /// The reference price of an item on a channel, as a quote: the lowest listing for a raw card on TCGplayer, or market.
    func listingReference(_ card: OwnedCard, channel: Listing.Channel, wear: Wear) -> Double {
        guard card.grade == nil else { return card.seenRealPrice }
        if channel == .tcgplayer { return card.tcgLowest(wear: wear, seen: true) }
        return card.scoped { card.copyError?.price(Quotes.price(of: $0, wear: wear)) ?? Quotes.price(of: $0, wear: wear) }
    }

    /// The price of a reference and a factor, to the cent.
    static func listingPrice(_ reference: Double, _ factor: Double) -> Double { max(0.05, (reference * factor * 100).rounded() / 100) }

    /// The price that the doctrine or the lock gives a card on a channel.
    func onlinePrice(_ card: OwnedCard, channel: Listing.Channel, wear: Wear? = nil) -> Double {
        Self.listingPrice(listingReference(card, channel: channel, wear: wear ?? card.condition.wear),
                          priceFactor(.online, id: card.id, market: card.seenRealPrice, slab: card.grade != nil))
    }

    func onlinePrice(_ item: SealedItem) -> Double {
        let market = seenRealPrice(of: item)
        return Self.listingPrice(market, priceFactor(.online, id: item.id, market: market, sealed: true, pack: item.isLoosePack))
    }

    // MARK: - The reprice sweep

    /// The items that a sweep never changes for a reason outside the item: an open offer, a meetup, or a counter hold.
    private var sweepBlocked: Set<UUID> {
        heldItemIDs.union(data.bestOffers.map(\.itemID)).union(data.fbOffers.map(\.itemID)).union(data.meetups.compactMap(\.itemID))
    }

    /// The listing that a sweep can change. Nil: the item has none, or the plan protects it (section A).
    private func sweepListing(status: ItemStatus?, online: Listing?, lock: Double?) -> Listing? {
        let listing: Listing?
        switch status {
        case .listed(let l): listing = l
        case .inStore, .inStorage, .stockroom: listing = online
        default: listing = nil
        }
        guard let listing, listing.auctionEndDay == nil, listing.locked != true, lock == nil else { return nil }
        return listing
    }

    /// Each standing listing whose price the doctrine moves by 3% or more.
    func repriceRows() -> [RepriceRow] {
        let blocked = sweepBlocked
        var rows: [RepriceRow] = []
        func add(_ id: UUID, _ name: String, _ slug: String, _ listing: Listing, _ new: Double) {
            guard listing.price > 0, abs(new - listing.price) / listing.price >= Balance.sweepMinChange - 1e-9, abs(new - listing.price) > 0.004 else { return }
            rows.append(RepriceRow(id: id, name: name, slug: slug, channel: listing.channel, old: listing.price, new: new))
        }
        for c in data.raw + data.slabs where !c.setAside && !c.isMissing && !blocked.contains(c.id) {
            guard let l = sweepListing(status: c.status, online: c.onlineListing, lock: c.shelfFactor) else { continue }
            add(c.id, c.print.name + (c.grade.map { " " + $0.label } ?? ""), c.setSlug, l, onlinePrice(c, channel: l.channel, wear: c.listedWear(in: l)))
        }
        for s in data.sealed where !s.setAside && !s.isMissing && !blocked.contains(s.id) {
            guard let l = sweepListing(status: s.status, online: s.onlineListing, lock: s.shelfFactor) else { continue }
            add(s.id, s.name, s.setSlug, l, onlinePrice(s))
        }
        return rows
    }

    /// Changes the prices of the rows. A sweep keeps the listing day, so it is not a free relist.
    @discardableResult
    func applyReprice(_ rows: [RepriceRow]) -> Int {
        // The listings can change while the sheet is open, so only a row that still applies counts.
        let now = Dictionary(repriceRows().map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let prices = rows.reduce(into: [UUID: Double]()) { out, row in if let fresh = now[row.id] { out[row.id] = fresh.new } }
        guard !prices.isEmpty else { return 0 }
        func change(_ status: ItemStatus?, _ online: Listing?, _ price: Double) -> (ItemStatus?, Listing?) {
            if case .listed(var l) = status {
                (l.price, l.startPrice) = (price, nil)
                return (.listed(l), online)
            }
            var l = online
            l?.price = price
            l?.startPrice = nil
            return (status, l)
        }
        var raw = data.raw, slabs = data.slabs, sealed = data.sealed
        for i in raw.indices { if let p = prices[raw[i].id] { (raw[i].status, raw[i].onlineListing) = change(raw[i].status, raw[i].onlineListing, p) } }
        for i in slabs.indices { if let p = prices[slabs[i].id] { (slabs[i].status, slabs[i].onlineListing) = change(slabs[i].status, slabs[i].onlineListing, p) } }
        for i in sealed.indices { if let p = prices[sealed[i].id] { (sealed[i].status, sealed[i].onlineListing) = change(sealed[i].status, sealed[i].onlineListing, p) } }
        data.raw = raw
        data.slabs = slabs
        data.sealed = sealed
        // A post for sale shows the price of its card.
        for i in data.social.posts.indices {
            if case .open(let id, _) = data.social.posts[i].sale, let p = prices[id] { data.social.posts[i].sale = .open(cardID: id, price: p) }
        }
        log("Repriced \(prices.count) listing\(prices.count == 1 ? "" : "s").")
        save()
        return prices.count
    }

    /// Why the weekly sweep cannot run, or nil.
    var weeklySweepBlock: String? {
        guard data.cardStore?.has(.pos) == true else { return "It needs the point-of-sale system in your store." }
        guard staff.contains(where: { $0.role == .clerk }) else { return "It needs a clerk." }
        return nil
    }

    /// The Monday sweep: the only reprice with no confirm. It is off by default.
    func pricingEndDay() -> [String] {
        guard data.pricing.weeklySweep, weekday == 0, data.cardStore?.has(.pos) == true,
              let clerk = staffOnToday.first(where: { $0.role == .clerk }) else { return [] }
        let rows = repriceRows()
        let change = rows.reduce(0) { $0 + $1.new - $1.old }
        let count = applyReprice(rows)
        guard count > 0 else { return [] }
        return ["\(clerk.name) ran the weekly sweep: \(count) listing\(count == 1 ? "" : "s") repriced, \(signedMoney(change)) in total."]
    }
}
