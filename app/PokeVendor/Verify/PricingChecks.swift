#if DEBUG
import Foundation

/// The pricing doctrine and the reprice sweep (docs/WHOLE_GAME_EXPANSION_PLAN.md, section A).
extension VerifyCheck {
    static let pricing = VerifyCheck(name: "pricing", covers: "expansion plan, section A") { log in
        VerifyPricing.sweep(log)
        VerifyPricing.factors(log)
        await VerifyPricing.sales(log)
    }
}

@MainActor
enum VerifyPricing {
    /// Prints with a price in each band.
    static func prints(_ band: PriceBand, count: Int) -> [CardPrint] {
        var out: [CardPrint] = []
        for slug in Balance.modernSets + Balance.olderSets + Balance.vintageSets {
            out += SetLibrary.set(slug).prints.filter { PriceBand.of(Quotes.price(of: $0)) == band && ($0.market ?? 0) >= 1 }
            if out.count >= count { break }
        }
        return Array(out.prefix(count))
    }

    private static func listing(_ price: Double, _ channel: Listing.Channel = .ebay) -> Listing {
        Listing(channel: channel, price: price, dayListed: 3, insured: false)
    }

    /// One status of each case. The compiler stops on a new case, so no status stays out of the check.
    static func statuses() -> [ItemStatus?] {
        let id = UUID()
        let all: [ItemStatus] = [
            .onTheWay(daysLeft: 2, store: .ebay), .atGrader(company: .psa, tier: "Regular", daysLeft: 9, ledgerID: id), .heldAtGrader(company: .psa, billID: id),
            .listed(listing(1)), .atAuthenticator(daysLeft: 2, ledgerID: id), .arriving(daysLeft: 2, from: "Verify"),
            .consigned(Consignment(shop: LocalStore.allCases[0], price: 1, cut: 0.2, dayListed: 0, sellDay: nil)), .inStore(since: 0),
            .atAuctionHouse(AuctionConsignment(house: AuctionHouse.allCases[0], consignDay: 0, auctionDay: 60, reserve: nil, sellerFee: 0.1, estimate: 1)), .soldToViewer(orderID: id), .openedAtShop, .inStorage, .stockroom,
            .shipFromStorage(due: 9, refund: 1, channel: .ebay), .inPsaBox, .rented(RentedItem(spot: .booth, price: 1, since: 0)), .onHold(since: 0, market: 1),
            .inGiveaway(endDay: 9), .inGiveawayPile, .inMysteryPool, .inBreak(breakID: id),
        ]
        var kinds = 0
        for s in all {
            switch s {
            case .onTheWay, .atGrader, .heldAtGrader, .listed, .atAuthenticator, .arriving, .consigned, .inStore, .atAuctionHouse, .soldToViewer,
                 .openedAtShop, .inStorage, .stockroom, .shipFromStorage, .inPsaBox, .rented, .onHold, .inGiveaway, .inGiveawayPile, .inMysteryPool, .inBreak: kinds += 1
            }
        }
        return [nil] + (kinds == all.count ? all.map { $0 } : [])
    }

    /// One item in each status, and one in each protected state. Each listing asks $1, so the doctrine wants to move it.
    static func sweep(_ log: VerifyLog) {
        log.step("sweep")
        let store = Verify.world()
        store.testOpenCardStore()
        var cards = prints(.to100, count: 60).makeIterator()
        var protected: [UUID: String] = [:]
        var free: Set<UUID> = []
        @MainActor func add(_ name: String?, _ edit: (inout OwnedCard) -> Void) {
            guard let print = cards.next() else { log.fail("not enough prints"); return }
            store.addTestCard(print, slug: print.setSlug ?? "")
            let i = store.data.raw.count - 1
            edit(&store.data.raw[i])
            if let name { protected[store.data.raw[i].id] = name } else { free.insert(store.data.raw[i].id) }
        }
        for status in statuses() {
            // An online listing on each item: only the item states that can have one may use it.
            let sweeps: Bool = switch status { case .listed, .inStore, .inStorage, .stockroom: true; default: false }
            add(sweeps ? nil : status?.tag ?? "no status") { $0.status = status; $0.onlineListing = listing(1) }
        }
        let on = ItemStatus.listed(listing(1))
        add("in the PC") { $0.status = on; $0.pc = true }
        add("in a master set") { $0.status = on; $0.masterSet = true }
        add("in a Pokémon binder") { $0.status = on; $0.dexBinder = 25 }
        add("in a theme binder") { $0.status = on; $0.themeBinder = "tagTeam" }
        add("in the showcase") { $0.status = .inStore(since: 0); $0.showcase = true; $0.onlineListing = listing(1) }
        add("kept for a contact") { $0.status = on; $0.savedFor = "verify" }
        add("a locked item") { $0.status = on; $0.shelfFactor = 1.5 }
        add("a typed price") { var l = listing(1); l.locked = true; $0.status = .listed(l) }
        add("an eBay auction") { var l = listing(1, .ebayAuction); l.auctionEndDay = 9; $0.status = .listed(l) }
        add("an open Best Offer") { $0.status = on }
        if let id = store.data.raw.last?.id {
            store.data.bestOffers = [BestOffer(itemID: id, itemName: "Verify", buyer: "Verify", amount: 1, listPrice: 1, day: 0, ceiling: 1)]
        }
        add("a counter hold") { $0.status = .inStore(since: 0); $0.onlineListing = listing(1) }
        if let id = store.data.raw.last?.id { VerifyPricing.hold(id, store: store) }
        log.expect(store.heldItemIDs.count == 1, "the counter hold of the check did not start")

        let before = Dictionary(uniqueKeysWithValues: store.data.raw.map { ($0.id, $0) })
        let rows = store.repriceRows()
        store.applyReprice(rows)
        for card in store.data.raw {
            guard let old = before[card.id] else { log.fail("a sweep added a card"); continue }
            if let name = protected[card.id] {
                log.expect(card == old, "the sweep changed a protected item: \(name)")
            } else {
                let l: Listing? = if case .listed(let x) = card.status { x } else { card.onlineListing }
                log.expect(l?.price == store.onlinePrice(card, channel: .ebay), "a free listing has \(l?.price ?? 0), not the doctrine price")
                log.expect(l?.dayListed == 3, "the sweep moved the listing day")
            }
        }
        log.expect(store.data.raw.count == before.count && Set(rows.map(\.id)) == free, "the sweep listed \(rows.count) items, not \(free.count)")
        log.note("\(protected.count) protected items stay, \(rows.count) listings change")
    }

    static func hold(_ id: UUID, store: GameStore) {
        store.updateBusiness { $0.holds = ($0.holds ?? []) + [StoreHold(itemID: id, name: "Verify", customer: "Verify", price: 1, deposit: 0, dueDay: 100_000, backDay: nil)] }
    }

    /// The price is the factor times the quote, a lock wins, and clearance never raises a price.
    static func factors(_ log: VerifyLog) {
        log.step("factors")
        let store = Verify.world()
        store.testOpenCardStore()
        var checked = 0
        for band in PriceBand.allCases {
            guard let print = prints(band, count: 1).first else { log.fail("no print in band \(band.label)"); continue }
            for category in PriceCategory.allCases {
                let factor = 0.7 + 0.05 * Double(band.rawValue) + 0.2 * Double(PriceCategory.allCases.firstIndex(of: category) ?? 0)
                for group in PriceGroup.allCases { store.setPriceFactor(group, category, band, factor) }
                let id: UUID, quote: Double
                switch category {
                case .raw, .slab:
                    if category == .raw {
                        store.addTestCard(print, slug: print.setSlug ?? "")
                        id = store.data.raw[store.data.raw.count - 1].id
                        store.data.raw[store.data.raw.count - 1].status = .inStore(since: 0)
                    } else {
                        // A slab of any print whose slab price is in the band.
                        let all = SetLibrary.set("prismatic-evolutions").prints + SetLibrary.set("base-set").prints
                        let slab = all.lazy.map { OwnedCard(print: $0, setSlug: $0.setSlug ?? "", acquired: .now, paid: nil, ripID: nil, grade: SlabGrade(company: .psa, grade: 8)) }
                            .first { PriceBand.of($0.seenRealPrice) == band }
                        // The lowest slab price is above $5, so the first band has no slab.
                        guard let slab else { log.expect(band == .under5, "no slab in band \(band.label)"); continue }
                        id = store.addTestSlab(slab.print, grade: SlabGrade(company: .psa, grade: 8), slug: slab.setSlug)
                        store.data.slabs[store.data.slabs.count - 1].status = .inStore(since: 0)
                    }
                    guard let card = store.card(id) else { continue }
                    quote = card.seenRealPrice
                    log.expect(store.onlinePrice(card, channel: .ebay) == GameStore.listingPrice(quote, factor), "online \(category.rawValue), \(band.label): the price is not the factor times the quote")
                case .sealed, .pack:
                    let wants = category == .pack
                    guard let product = SetLibrary.catalog.first(where: { p in
                        (p.kind == "Booster pack" && p.packs == 1 && p.promos.isEmpty) == wants && PriceBand.of(Quotes.price(of: p)) == band
                    }), let item = store.addTestProduct(product.id) else {
                        log.note("no \(category.rawValue) product in band \(band.label)")
                        continue
                    }
                    id = item.id
                    guard item.isLoosePack == wants else { log.fail("\(product.name): wrong category"); continue }
                    store.data.sealed[store.data.sealed.count - 1].status = .inStore(since: 0)
                    quote = store.seenRealPrice(of: item)
                    log.expect(store.onlinePrice(item) == GameStore.listingPrice(quote, factor), "online \(category.rawValue), \(band.label): the price is not the factor times the quote")
                }
                func shelf() -> Double {
                    store.storeShelf().first { $0.id == id }.map { store.shelfPrice($0) } ?? 0
                }
                let name = "\(category.rawValue), \(band.label)"
                log.expect(shelf() == ShowSession.round(quote * factor), "\(name): the shelf price is \(shelf()), not \(factor) of \(quote)")
                store.setPriceLock([id], 1.3)
                log.expect(shelf() == ShowSession.round(quote * 1.3), "\(name): the lock does not win")
                store.markDown([id])
                log.expect(shelf() == ShowSession.round(quote * Balance.clearanceFactor), "\(name): clearance is not \(Balance.clearanceFactor) of the quote")
                store.setPriceLock([id], 0.6)
                log.expect(shelf() == ShowSession.round(quote * 0.6), "\(name): clearance raised a price")
                checked += 1
            }
        }
        log.note("\(checked) pairs of category and band on the shelf")
    }

    /// 1,000 days of sales at each factor, from the same shelf.
    static func sales(_ log: VerifyLog) async {
        let store = Verify.world()
        store.testOpenCardStore()
        for print in prints(.to25, count: 12) {
            store.addTestCard(print, slug: print.setSlug ?? "")
            store.data.raw[store.data.raw.count - 1].status = .inStore(since: 0)
        }
        var last = Int.max
        var text: [String] = []
        GameStore.forceStoreCustomers = 4
        defer { GameStore.forceStoreCustomers = nil }
        for factor in Balance.storePrices {
            store.setSinglesPrice(factor)
            let saved = store.data
            var sold = 0
            for n in 0..<1_000 {
                if n % 100 == 0 { log.step("sales at \(factor), \(n)"); await Task.yield() }
                sold += store.rollStoreSales(share: 1, storeName: "Verify", casualShare: 0.25).sold
                store.data = saved
                store.receipts = []
            }
            text.append("\(Int((factor * 100).rounded()))%: \(sold)")
            log.expect(sold < last, "sales do not fall at \(factor): \(sold) after \(last)")
            last = sold
        }
        log.note("sales of 1,000 days with 4 customers: " + text.joined(separator: ", "))
    }
}
#endif
