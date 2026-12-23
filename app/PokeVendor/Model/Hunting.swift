import Foundation

// Thrift stores, the antique mall, and the pawn shop (docs/proposals/early-game.md, section 3). Each place is a store
// on the map and a stop on a store run. Each one has a stock for the week, saved when the player first walks in, so a
// reload shows the same stock. Each place also has a hidden quality for the run. The player learns it over visits.

extension Balance {
    /// The look-around time at a hunting place, in minutes. Each item adds `minutesPerItem`.
    static let lookMinutesHunt = 10.0
    /// The hidden quality of a place, for each run. A higher quality gives more finds.
    static let huntQuality = 0.6...1.4
    /// A place gets its note after this many visits with a find. A place with no luck gets its note after the
    /// junk visits.
    static let huntNoteFinds = 3
    static let huntJunkVisits = 6
    /// A buy is a find when its market is at least this many times the price, and at least `huntFindMargin` over it.
    static let huntFindRatio = 1.3
    static let huntFindMargin = 3.0
    /// A thrift store sells a picked-over binder: each card of $40 or more stays with this chance, times the quality.
    static let thriftHitKeep = 0.3
    /// A thrift store prices a binder at this share of its dealer value, and a bulk box at this share of its market.
    static let thriftBinderShare = 0.15...0.45
    static let thriftBulkShare = 0.2...0.6
    /// A thrift store does not know a pack: it prices a loose pack at this share of its market.
    static let thriftPackShare = 0.4...1.0
    /// The most market of a loose pack at a thrift store.
    static let thriftPackCap = 60.0
    /// The chance of a good old single in the thrift case for a dollar or two, times the quality.
    static let thriftGoodSingle = 0.15
    /// The antique mall prices near market. Some items are under, more at a better mall.
    static let antiqueShare = 0.85...1.15
    static let antiqueStealShare = 0.6...0.8
    static let antiqueStealChance = 0.10
    static let antiqueSealedCap = 800.0
    /// The most market of a pawn shop slab and a pawn shop sealed product.
    static let pawnSlabCap = 1500.0
    static let pawnSealedCap = 600.0
    /// The pawn shop sells what people did not pay back for, at this share of market. A better shop is cheaper.
    static let pawnSaleShare = 0.75...0.92
}

extension LocalStore {
    /// A thrift store, the antique mall, or the pawn shop: a place to hunt for cards.
    var isHunt: Bool { self == .thriftWest || self == .thriftEast || self == .antiqueMall || self == .pawnShop }
    /// A big chain store or the club: a vendor day, limits, and strictness.
    var isChain: Bool { !isGameShop && !isHunt }
    var isThrift: Bool { self == .thriftWest || self == .thriftEast }

    /// The kind of place, for a list row.
    var huntKind: String {
        switch self {
        case .thriftWest, .thriftEast: "Thrift store"
        case .antiqueMall: "Antique mall"
        case .pawnShop: "Pawn shop"
        default: ""
        }
    }

    /// What the place sells and how it prices, for a list row.
    var huntPricing: String {
        switch self {
        case .thriftWest, .thriftEast: "very cheap, mostly junk"
        case .antiqueMall: "vintage near market"
        case .pawnShop: "slabs and sealed under market"
        default: ""
        }
    }
}

/// One thing for sale at a hunting place: a card, a slab, or sealed product, or a whole binder or bulk box.
struct HuntItem: Codable, Identifiable, Hashable {
    let id: String
    /// A single, a slab, or one sealed product.
    var item: VendorItem?
    /// A binder or a box: the player buys all of it.
    var lot: CollectionLot?
    /// The name of a lot, for example "Old binder".
    var lotName: String?
    let price: Double

    var name: String { item?.name ?? lotName ?? "Lot" }
    /// The market of the item. A lot counts its bulk at the dealer share, the same as a collection at a table.
    var market: Double { item?.market ?? lot?.dealValue ?? 0 }
    var isSealed: Bool { item?.isSealed ?? false }
}

/// The stock of a hunting place for one week.
struct HuntStock: Codable, Hashable {
    let week: Int
    var items: [HuntItem]
}

/// What the player learned about a hunting place.
struct HuntPlace: Codable, Hashable {
    var visits = 0
    /// The visits with at least one find.
    var findVisits = 0
    var lastVisitDay = -1
    var lastFindDay = -1
}

@MainActor
extension GameStore {
    /// The hidden quality of a place, from 0.6 to 1.4. The run's seed sets it.
    func huntQuality(_ shop: LocalStore) -> Double {
        var r = SeededRandom(seed: data.marketSeed &+ shop.rawValue.hashValueStable &* 31)
        return r.double(Balance.huntQuality)
    }

    /// The stock of this week, or empty before the first visit of the week.
    func huntStock(_ shop: LocalStore) -> [HuntItem] {
        guard let stock = data.huntStock[shop.rawValue], stock.week == data.day / 7 else { return [] }
        // Perk 13 (Dee): a thrift store has one more item, below market (Model/Perks.swift).
        if shop.isThrift, perkActive(.thriftDeals), let deal = perkThriftDeal(shop, week: stock.week) { return stock.items + [deal] }
        return stock.items
    }

    /// The note that the player learned about a place, or nil while they know too little.
    func huntNote(_ shop: LocalStore) -> String? {
        let place = data.huntPlaces[shop.rawValue] ?? HuntPlace()
        if place.findVisits >= Balance.huntNoteFinds {
            return huntQuality(shop) >= 1 ? "Good finds here" : "Some finds here, but not many"
        }
        if place.visits >= Balance.huntJunkVisits, place.findVisits < 2 { return "Mostly junk here" }
        return nil
    }

    /// The arrival at a hunting place: counts the visit and rolls the stock of the week when it is not there yet.
    func arriveAtHunt(_ shop: LocalStore) {
        guard shop.isHunt else { return }
        var place = data.huntPlaces[shop.rawValue] ?? HuntPlace()
        if place.lastVisitDay != data.day {
            place.visits += 1
            place.lastVisitDay = data.day
        }
        data.huntPlaces[shop.rawValue] = place
        let week = data.day / 7
        if data.huntStock[shop.rawValue]?.week != week {
            data.huntStock[shop.rawValue] = HuntStock(week: week, items: makeHuntStock(shop, week: week))
        }
    }

    /// A new stock for the week. The rolls are random, and the save keeps the result.
    func makeHuntStock(_ shop: LocalStore, week: Int) -> [HuntItem] {
        let q = huntQuality(shop)
        let tired = tiredFactor
        var out: [HuntItem] = []
        func id() -> String { "w\(week)-\(shop.rawValue)-\(out.count)" }
        func add(_ item: VendorItem, price: Double, source: FakeSource) {
            var item = item
            item.price = price
            item.rollFake(source: source, tired: tired)
            out.append(HuntItem(id: id(), item: item, price: price))
        }
        let old = Balance.vintageSets + Balance.olderSets
        // A dealer prices from the quote with its own noise. The noise is rolled once, because the save keeps the stock.
        func noise() -> Double { Balance.quotesOn ? Double.random(in: -1...1) : 0 }
        switch shop {
        case .thriftWest, .thriftEast:
            // An old binder that people picked over: most of the good cards are gone, more so at a poor store.
            for _ in 0..<Int.random(in: 0...1) {
                let theme: CollectionTheme = [.childhoodBinder, .modernBinder, .mixedBox].randomElement() ?? .mixedBox
                var lot = CollectionLot.make(theme, fakes: .thrift, tired: tired)
                lot.pieces = lot.pieces.filter { $0.market < 40 || Double.random(in: 0..<1) < Balance.thriftHitKeep * q }
                guard lot.market > 0 else { continue }
                let price = ShowSession.round(max(3, lot.dealValue * Double.random(in: Balance.thriftBinderShare)))
                out.append(HuntItem(id: id(), lot: lot, lotName: theme == .mixedBox ? "Box of old cards" : "Old binder", price: price))
            }
            // A bulk box: commons and uncommons only.
            if Double.random(in: 0..<1) < 0.7 {
                var lot = CollectionLot.make(.mixedBox, fakes: .none, tired: tired)
                lot.pieces = []
                if lot.bulkCount > 0 {
                    let price = ShowSession.round(max(3, lot.bulkValue * Double.random(in: Balance.thriftBulkShare)))
                    out.append(HuntItem(id: id(), lot: lot, lotName: "Bulk box · \(lot.bulkCount) cards", price: price))
                }
            }
            // Loose packs from a donation bag.
            let packs = SetLibrary.catalog.filter { $0.packs == 1 && $0.market > 0 && $0.market <= Balance.thriftPackCap
                && (old + Balance.modernSets).contains($0.homeSlug) && !$0.isStoreExclusive }
            for _ in 0..<Int.random(in: 1...4) {
                guard let p = packs.randomElement(), !out.contains(where: { $0.item?.name == p.name }) else { continue }
                add(VendorItem(goods: .sealed(p), price: 0, market: p.market),
                    price: ShowSession.round(max(1, p.market * Double.random(in: Balance.thriftPackShare))), source: .thrift)
            }
            // Loose singles in the glass case by the register: mostly cheap cards at a dollar or two.
            for _ in 0..<Int.random(in: 2...5) {
                guard let (print, slug) = VendorFloor.randomPrint(from: Balance.modernSets, minMarket: 0.5, maxMarket: 3) else { continue }
                let condition = Condition.secondHand(print)
                let market = (print.market ?? 0) * condition.wear.valueFactor
                add(VendorItem(goods: .single(print, slug: slug, condition: condition), price: 0, market: market),
                    price: Double([1, 1, 2].randomElement() ?? 1), source: .thrift)
            }
            if Double.random(in: 0..<1) < Balance.thriftGoodSingle * q,
               let (print, slug) = VendorFloor.randomPrint(from: old, minMarket: 15, errors: true) {
                let condition = Condition.played(print)
                // A thrift store, an antique mall, and a pawn shop do not know the errors: they price the normal print.
                let market = (print.naivePrint.market ?? 0) * condition.wear.valueFactor
                add(VendorItem(goods: .single(print, slug: slug, condition: condition), price: 0, market: market),
                    price: Double([2, 3, 5].randomElement() ?? 2), source: .thrift)
            }
        case .antiqueMall:
            func price(_ market: Double) -> Double {
                let steal = Double.random(in: 0..<1) < Balance.antiqueStealChance * q
                return ShowSession.round(max(1, market * Double.random(in: steal ? Balance.antiqueStealShare : Balance.antiqueShare)))
            }
            for _ in 0..<Int.random(in: 4...8) {
                guard let (print, slug) = VendorFloor.randomPrint(from: old, minMarket: 5, errors: true) else { continue }
                let condition = Condition.played(print)
                let market = (print.naivePrint.market ?? 0) * condition.wear.valueFactor
                guard market >= 1 else { continue }
                let ask = Quotes.dealerPrice(market * Quotes.dealerRatio(of: .single(print.naivePrint, slug: slug, condition: condition)), noise: noise())
                add(VendorItem(goods: .single(print, slug: slug, condition: condition), price: 0, market: market), price: price(ask),
                    source: .antique)
            }
            for _ in 0..<Int.random(in: 1...3) {
                let pool = VendorFloor.sealedPool(vintage: 0.6, older: 0.4)
                guard let p = SetLibrary.randomProduct(in: pool, where: { $0.market > 0 && $0.market <= Balance.antiqueSealedCap }),
                      !out.contains(where: { $0.item?.name == p.name }) else { continue }
                add(VendorItem(goods: .sealed(p), price: 0, market: p.market), price: price(Quotes.vendorBase(p.market, goods: .sealed(p))), source: .antique)
            }
            if Double.random(in: 0..<1) < 0.5 {
                let lot = CollectionLot.make(.childhoodBinder, fakes: .antique, tired: tired)
                if lot.market > 0 {
                    out.append(HuntItem(id: id(), lot: lot, lotName: "Old collection", price: price(Quotes.dealerPrice(Quotes.asDealer { lot.seenDealValue }, noise: noise()))))
                }
            }
        case .pawnShop:
            // A better shop asks less. The pawnbroker checks a slab, so a fake slab is rare.
            let top = Balance.pawnSaleShare.upperBound - (q - Balance.huntQuality.lowerBound) / 0.8 * 0.1
            let share = Balance.pawnSaleShare.lowerBound...max(Balance.pawnSaleShare.lowerBound + 0.05, top)
            for _ in 0..<Int.random(in: 3...6) {
                guard let (print, slug) = VendorFloor.randomPrint(from: old + Balance.modernSets, minMarket: 30, maxMarket: Balance.pawnSlabCap / 3, errors: true) else { continue }
                let grade = SlabGrade(company: Double.random(in: 0..<1) < 0.7 ? .psa : .cgc, grade: [7.0, 8, 9, 9, 10].randomElement() ?? 9)
                let market = OwnedCard(print: print.naivePrint, setSlug: slug, acquired: .now, paid: nil, ripID: nil, grade: grade).market
                guard market > 0, market <= Balance.pawnSlabCap else { continue }
                let ask = Quotes.dealerPrice(market * Quotes.dealerRatio(of: .slab(print.naivePrint, slug: slug, grade: grade)), noise: noise())
                add(VendorItem(goods: .slab(print, slug: slug, grade: grade), price: 0, market: market),
                    price: ShowSession.round(max(1, ask * Double.random(in: share))), source: .shopCase)
            }
            for _ in 0..<Int.random(in: 2...4) {
                let pool = VendorFloor.sealedPool(vintage: 0.05, older: 0.35)
                guard let p = SetLibrary.randomProduct(in: pool, where: { !$0.isStoreExclusive && $0.market >= 20 && $0.market <= Balance.pawnSealedCap }),
                      !out.contains(where: { $0.item?.name == p.name }) else { continue }
                add(VendorItem(goods: .sealed(p), price: 0, market: p.market),
                    price: ShowSession.round(max(1, Quotes.vendorBase(p.market, goods: .sealed(p)) * Double.random(in: share))), source: .pawn)
            }
        default:
            break
        }
        return out.sorted(byKey: { $0.item?.seen ?? $0.lot?.seenDealValue ?? 0 }, by: >)
    }

    /// Buys an item at a hunting place. A lot goes in whole, the same as a collection. Returns false when the player
    /// cannot pay or bought it already.
    @discardableResult
    func buyHuntItem(_ hunt: HuntItem, at shop: LocalStore) -> Bool {
        guard shop.isHunt, !data.weekBought.contains(hunt.id), canAfford(hunt.price) else { return false }
        let name = placeName(.store(shop))
        if let lot = hunt.lot {
            receiveCollection(lot, pieces: nil, price: hunt.price, payment: .cash, from: hunt.name.lowercased(), at: name)
        } else if let item = hunt.item {
            addLedger(-hunt.price, item.isSealed ? .sealed : .singles, "\(item.name) · \(name)")
            addBoughtGoods(item.goods, price: hunt.price, fake: item.fake, known: item.looksOff && item.fake != nil, key: hunt.id,
                           source: "Bought at \(name)")
            log("Bought \(item.name) at \(name) for \(money(hunt.price)).", cash: -hunt.price)
        } else {
            return false
        }
        data.weekBought.append(hunt.id)
        noteTripItem()
        // A find: the market is well over the price. The first find of a day counts toward the place's note.
        if hunt.market >= hunt.price * Balance.huntFindRatio, hunt.market - hunt.price >= Balance.huntFindMargin {
            var place = data.huntPlaces[shop.rawValue] ?? HuntPlace()
            if place.lastFindDay != data.day {
                place.findVisits += 1
                place.lastFindDay = data.day
            }
            data.huntPlaces[shop.rawValue] = place
        }
        save()
        return true
    }

    /// Adds one bought card, slab, or sealed product to Inventory at the price. `key` seeds the contents of a box.
    func addBoughtGoods(_ goods: VendorGoods, price: Double, fake: FakeTier?, known: Bool, key: String, source: String) {
        let known: Bool? = known ? true : nil
        switch goods {
        case .single(let print, let slug, let condition):
            var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: price, ripID: nil, condition: condition,
                                 acquiredDay: data.day)
            card.fake = fake
            card.fakeKnown = known
            data.raw.append(card)
        case .slab(let print, let slug, let grade):
            var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: price, ripID: nil, grade: grade,
                                 acquiredDay: data.day)
            card.fake = fake
            card.fakeKnown = known
            data.slabs.append(card)
        case .sealed(let product):
            var sealed = SealedItem(setSlug: product.homeSlug, name: product.name, packs: product.packs, paid: price,
                                    acquired: .now, source: source, productID: product.id, acquiredDay: data.day)
            sealed.fake = fake
            sealed.contents = BoxContents.draw(product, key: key)
            sealed.fakeKnown = known
            data.sealed.append(sealed)
        case .mystery:
            break
        }
    }
}
