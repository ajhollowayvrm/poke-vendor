import Foundation

// Shelf prices and online listings for the player's own store (docs/22-own-store.md).

extension Balance {
    /// Sealed product sells near MSRP. Hot product goes above it.
    static let storeDefaultSealedPrice = 1.0
    static let storeSealedPrices = [0.9, 1.0, 1.10, 1.20, 1.35, 1.5]
    /// Loose pack prices, and the levels that refill the pack display (docs/38-loose-packs-and-straight-buys.md).
    static let storePackPrices = [1.0, 1.10, 1.20, 1.30, 1.40, 1.50]
    static let packRefillLevels = [0.25, 0.5, 0.75]
    /// An impulse buyer pays more over market for a pack or two than for a box.
    static let packBuyerLimit = 0.95...1.45
    /// The own price of one slab, as a share of market.
    static let storeSlabPrices = [0.9, 0.95, 1.0, 1.10, 1.20, 1.30, 1.5, 2.0]
    /// Both an online order and a store customer want the same item on the same day.
    static let doubleSaleChance = 0.02
    static let doubleSaleReputation = -2
    /// The store website (docs/22-own-store.md, The store website): card processing on each sale, and hosting every
    /// 28 days with the store overhead.
    static let websiteFeeRate = 0.029
    static let websiteFeeFlat = 0.30
    static let websiteHosting = 40.0
    /// The website's buyers, as a share of eBay's: a start, more for each follower tier (with a social account) and
    /// each reputation tier, and a top.
    static let websiteAudienceStart = 0.5
    static let websiteAudiencePerFollowerTier = 0.075
    static let websiteAudiencePerReputationTier = 0.05
    static let websiteAudienceMax = 1.0
}

extension CardStoreState {
    /// The shelf price of singles, as a share of market. An old save gives its one price.
    var singlesPrice: Double { singlesFactor ?? priceFactor ?? Balance.storeDefaultPrice }
    /// The shelf price of sealed product, as a share of market. An old save gives its one price.
    var sealedPrice: Double { sealedFactor ?? priceFactor ?? Balance.storeDefaultSealedPrice }
    /// The shelf price of a loose pack. Nil until the player sets it: the sealed price.
    var packPrice: Double { packFactor ?? sealedPrice }

    /// Moves the old store-wide price into the two new prices, so a change to one does not move the other.
    fileprivate mutating func splitOldPrice() {
        singlesFactor = singlesPrice
        sealedFactor = sealedPrice
        priceFactor = nil
    }
}

@MainActor
extension GameStore {
    // MARK: - Prices

    func setSinglesPrice(_ factor: Double) {
        guard var s = data.cardStore else { return }
        s.splitOldPrice()
        s.singlesFactor = factor
        data.cardStore = s
        save()
    }

    func setSealedPrice(_ factor: Double) {
        guard var s = data.cardStore else { return }
        s.splitOldPrice()
        s.sealedFactor = factor
        data.cardStore = s
        storeShelfGouge()
        save()
    }

    /// The loose pack price. Nil goes back to the sealed price.
    func setPackPrice(_ factor: Double?) {
        guard var s = data.cardStore else { return }
        s.packFactor = factor
        data.cardStore = s
        storeShelfGouge()
        save()
    }

    func setPackRefill(_ level: Double?) {
        guard var s = data.cardStore else { return }
        s.packRefill = level
        data.cardStore = s
        save()
    }

    /// Sets the own price of a slab in the store. Nil gives the slab the singles price again.
    func setSlabPrice(_ id: UUID, _ factor: Double?) {
        guard let i = data.slabs.firstIndex(where: { $0.id == id }), Self.isInStore(data.slabs[i].status) else { return }
        data.slabs[i].shelfFactor = factor
        save()
    }

    /// The own price of a slab, as a share of market. Nil when it has none.
    func slabPrice(_ id: UUID) -> Double? {
        if case .slab(let i) = itemSlot(id) { return data.slabs[i].shelfFactor }
        return nil
    }

    /// The shelf price of a single with this market value. A slab can have its own price: see `storePrice(item:)`.
    func storePrice(_ market: Double) -> Double {
        ShowSession.round(market * (data.cardStore?.singlesPrice ?? Balance.storeDefaultPrice))
    }

    /// The shelf price of an item on the table at the counter, or in the stock list.
    func storePrice(item: ShowItem) -> Double {
        shelfPrice(market: item.quoted, id: item.id, sealed: item.kind == .sealed, pack: item.isLoosePack,
                   showcase: item.showcase ? item.showcasePrice : nil)
    }

    /// The shelf price of a card in the store.
    func storePrice(card: OwnedCard) -> Double {
        shelfPrice(market: card.seenRealPrice, id: card.id, sealed: false, showcase: card.inShowcase ? showcasePrice(card) : nil)
    }

    /// The shelf price of an item that a customer looks at.
    func shelfPrice(_ item: StoreShelfItem) -> Double {
        let price = shelfPrice(market: item.seen ?? item.market, id: item.id, sealed: !item.isCard, pack: item.isPack, showcase: item.showcasePrice)
        // A collector's card never sells under its floor (Model/CollectorLots.swift).
        if item.consigned, let floor = item.floor { return max(price, floor) }
        return price
    }

    /// `showcase`: the showcase price of a store showcase card. The caller has the card, so no lookup scans the
    /// collection here.
    private func shelfPrice(market: Double, id: UUID, sealed: Bool, pack: Bool = false, showcase: Double? = nil) -> Double {
        guard let s = data.cardStore else { return ShowSession.round(market * Balance.storeDefaultPrice) }
        // A store showcase card has its showcase price (Model/Showcase.swift).
        if let showcase { return showcase }
        // Clearance: dead stock at 80% of market (Model/StoreFloor.swift).
        let factor = pack ? s.packPrice : sealed ? s.sealedPrice : slabPrice(id) ?? s.singlesPrice
        // Clearance never raises a price.
        if isOnClearance(id) { return ShowSession.round(market * min(factor, Balance.clearanceFactor)) }
        return ShowSession.round(market * factor)
    }

    // MARK: - Online listings

    /// The website's buyers, as a share of eBay's.
    var websiteAudience: Double {
        let followers = hasAccount ? Double(followerTier) * Balance.websiteAudiencePerFollowerTier : 0
        return min(Balance.websiteAudienceMax,
                   Balance.websiteAudienceStart + followers + Double(reputationTier) * Balance.websiteAudiencePerReputationTier)
    }

    /// The store website is live: the player owns it and has a store.
    var hasStoreWebsite: Bool { hasUpgrade(.storeWebsite) && data.cardStore != nil }

    /// The website listing of a single or slab in the store with no other online listing. The game makes it each day
    /// at the shelf price. It is not saved, and it never ends.
    func websiteListing(_ card: OwnedCard) -> Listing? {
        // A held card waits for its customer (Model/CounterEvents.swift).
        guard hasStoreWebsite, Self.isInStore(card.status), !card.isMissing, card.onlineListing == nil, !card.inShowcase,
              !heldItemIDs.contains(card.id) else { return nil }
        return Listing(channel: .website, price: storePrice(card: card), dayListed: data.day, insured: false)
    }

    /// The online listing of an item in the store or in the storage unit.
    func onlineListing(of id: UUID) -> Listing? {
        let stock = storeStock
        if let l = (stock.cards.first { $0.id == id }?.onlineListing) ?? stock.sealed.first(where: { $0.id == id })?.onlineListing { return l }
        if let c = card(id), c.status == .inStorage || c.status == .stockroom { return c.onlineListing }
        if let s = sealedItem(id), s.status == .inStorage || s.status == .stockroom { return s.onlineListing }
        return nil
    }

    /// Lists items that are in the store or in the storage unit on a channel too. The items stay where they are.
    func listOnline(_ ids: Set<UUID>, channel: Listing.Channel, price: (UUID) -> Double, auctionDays: Int?, insured: Bool,
                    wear: (UUID) -> Wear? = { _ in nil }, auctionStart: (UUID) -> Double? = { _ in nil }) {
        let day = data.day
        let trueWear = Dictionary(data.raw.map { ($0.id, $0.condition.wear) }, uniquingKeysWith: { a, _ in a })
        func listing(_ id: UUID) -> Listing {
            let listed = wear(id)
            let overstated = listed.map { w in trueWear[id].map { w.rank < $0.rank } ?? false }
            var l = Listing(channel: channel, price: price(id), dayListed: day,
                    auctionEndDay: auctionDays.map { day + $0 }, insured: insured, listedWear: listed,
                    overstatedCondition: overstated)
            if auctionDays != nil { l.auctionStart = auctionStart(id) }
            return auctionListing(l, id: id)
        }
        var count = 0
        var stored = 0
        for i in data.raw.indices where ids.contains(data.raw[i].id) && GameStore.listsAway(data.raw[i].status) && !data.raw[i].isMissing && !data.raw[i].isKept {
            data.raw[i].onlineListing = listing(data.raw[i].id)
            stored += 1
        }
        for i in data.slabs.indices where ids.contains(data.slabs[i].id) && GameStore.listsAway(data.slabs[i].status) && !data.slabs[i].isMissing && !data.slabs[i].isKept {
            data.slabs[i].onlineListing = listing(data.slabs[i].id)
            stored += 1
        }
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) && GameStore.listsAway(data.sealed[i].status) && !data.sealed[i].isMissing && !data.sealed[i].isKept {
            data.sealed[i].onlineListing = listing(data.sealed[i].id)
            stored += 1
        }
        if stored > 0 { log("Listed \(stored) item\(stored == 1 ? "" : "s") from storage on \(channel.rawValue).") }
        // A store showcase card sells at the store only (Model/Showcase.swift).
        for i in data.raw.indices where ids.contains(data.raw[i].id) && Self.isInStore(data.raw[i].status) && !data.raw[i].isMissing && !data.raw[i].inShowcase {
            data.raw[i].onlineListing = listing(data.raw[i].id)
            count += 1
        }
        for i in data.slabs.indices where ids.contains(data.slabs[i].id) && Self.isInStore(data.slabs[i].status) && !data.slabs[i].isMissing && !data.slabs[i].inShowcase {
            data.slabs[i].onlineListing = listing(data.slabs[i].id)
            count += 1
        }
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) && Self.isInStore(data.sealed[i].status) && !data.sealed[i].isMissing {
            data.sealed[i].onlineListing = listing(data.sealed[i].id)
            count += 1
        }
        if count > 0 { log("Listed \(count) item\(count == 1 ? "" : "s") from the store on \(channel.rawValue) too.") }
        if count + stored > 0 { save() }
    }

    func removeOnlineListing(_ id: UUID) {
        if onlineListing(of: id)?.auctionEndDay != nil { return }
        for i in data.raw.indices where data.raw[i].id == id { data.raw[i].onlineListing = nil }
        for i in data.slabs.indices where data.slabs[i].id == id { data.slabs[i].onlineListing = nil }
        for i in data.sealed.indices where data.sealed[i].id == id { data.sealed[i].onlineListing = nil }
        save()
    }

    /// An item in the store sells in the store. Its online listing goes away. On a day when the online listing
    /// would sell too, there is a small chance that the player does not pull the listing in time. The online
    /// order is cancelled, and reputation goes down.
    func settleOnlineListing(_ id: UUID, name: String) {
        var wouldSell = false
        if let card = card(id), Self.isInStore(card.status),
           let listing = card.onlineListing ?? websiteListing(card) {
            wouldSell = rollSale(listing, card: card) != nil
        } else if let item = sealedItem(id), Self.isInStore(item.status),
                  let listing = item.onlineListing {
            wouldSell = rollSale(listing, market: realMarket(of: item), sealed: true, name: item.name) != nil
        }
        guard wouldSell, Double.random(in: 0..<1) < Balance.doubleSaleChance else { return }
        addReputation(Balance.doubleSaleReputation)
        log("Double sale: you sold \(name) in the store, and it also sold online. You cancelled the online order. Reputation \(Balance.doubleSaleReputation).")
    }

    /// End Day: rolls the online listing of a card in the store like a normal listing. A sale takes the card out of
    /// the store. Returns the report line, and true when the card sold.
    func advanceOnlineListing(_ card: inout OwnedCard) -> (line: String, sold: Bool)? {
        guard Self.isInStore(card.status), !card.isMissing, let listing = card.onlineListing ?? websiteListing(card) else { return nil }
        let name = card.print.name + (card.grade.map { " " + $0.label } ?? "")
        // The shipping desk ships store stock from the store (Model/StoreUpgrades.swift).
        shipFromDesk = data.cardStore?.has(.shippingDesk) == true
        defer { shipFromDesk = false }
        if let sale = rollSale(listing, card: card) {
            let line = completeSale(name: name, listing: listing, price: sale, sealed: false, paid: card.paid, fake: card.fake,
                                    known: card.isKnownFake, card: card, slab: card.grade != nil,
                                    overstated: card.overstates(listing))
            return (line, true)
        }
        if listingExpired(listing) {
            card.onlineListing = nil
            return ("Your \(listing.channel.rawValue) listing for \(name) ended with no sale. It stays in the store.", false)
        }
        return nil
    }

    /// The same for a sealed item in the store.
    func advanceOnlineListing(_ item: inout SealedItem) -> (line: String, sold: Bool)? {
        guard Self.isInStore(item.status), !item.isMissing, let listing = item.onlineListing else { return nil }
        shipFromDesk = data.cardStore?.has(.shippingDesk) == true
        defer { shipFromDesk = false }
        if let sale = rollSale(listing, market: realMarket(of: item), sealed: true, name: item.name) {
            let line = completeSale(name: item.name, listing: listing, price: sale, sealed: true, paid: item.paid, fake: item.fake,
                                    known: item.isKnownFake, sealedItem: item)
            return (line, true)
        }
        if listingExpired(listing) {
            item.onlineListing = nil
            return ("Your \(listing.channel.rawValue) listing for \(item.name) ended with no sale. It stays in the store.", false)
        }
        return nil
    }
}
