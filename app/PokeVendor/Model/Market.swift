import Foundation

/// One thing a storefront sells today.
struct StoreOffer: Identifiable, Hashable {
    enum Item: Hashable {
        case product(Product, String)
        case single(CardPrint, String)
    }

    let id: String
    let store: Storefront
    let item: Item
    let price: Double
    let shipping: Double
    let deliveryDays: Int
    var pickup = false
    var sellerRating: Double?
    var sellerSales: Int?
    var note: String?
    /// Hidden: the item is a fake (docs/14-counterfeit-risk.md). No storefront shows it.
    var fake: FakeTier?
    /// For Facebook Marketplace: the seller set the pickup for a later day (docs/12, Facebook Marketplace).
    var pickupDay: Int?
    /// A stranger's sealed case of this many units (Model/Cases.swift). Nil: one unit.
    var caseUnits: Int?

    var title: String {
        switch item {
        case .product(let p, _): caseUnits.map { CaseMath.name(p, units: $0) } ?? p.name
        case .single(let c, _): "\(c.name) · \(c.variant)"
        }
    }

    /// The set the item belongs to: a product's home set, or a single's set.
    var setSlug: String {
        switch item {
        case .product(_, let slug), .single(_, let slug): slug
        }
    }

    var market: Double {
        switch item {
        case .product(let p, _): caseUnits.map { CaseMath.market(p, units: $0) } ?? p.market
        case .single(let c, _): c.market ?? 0
        }
    }

    var imageURL: URL? {
        switch item {
        case .product(let p, _): p.image.flatMap(URL.init(string:))
        case .single(let c, _): c.image.flatMap(URL.init(string:))
        }
    }

    var isSingle: Bool {
        if case .single = item { return true }
        return false
    }

    /// The sealed product of the listing. Nil for a single.
    var product: Product? {
        if case .product(let product, _) = item { return product }
        return nil
    }
}

extension SeededRandom {
    mutating func double(_ range: ClosedRange<Double>) -> Double {
        range.lowerBound + Double(next()) * (range.upperBound - range.lowerBound)
    }

    mutating func int(_ range: ClosedRange<Int>) -> Int {
        min(range.upperBound, range.lowerBound + Int(Double(next()) * Double(range.count)))
    }
}

/// Today's stock and prices for each storefront. The same day always gives the same stock.
@MainActor
enum Market {
    /// The set that the online singles come from on a given day: a new set most days, and an older one on some.
    private static func singlesSlug(_ r: inout SeededRandom) -> String {
        let pool = r.double(0...1) < 0.7 ? Balance.modernSets : Balance.olderSets + Balance.vintageSets
        return pool.isEmpty ? "prismatic-evolutions" : pool[r.int(0...(pool.count - 1))]
    }

    nonisolated static func retail(_ x: Double) -> Double {
        x >= 5 ? x.rounded(.down) + 0.99 : (x * 100).rounded() / 100
    }

    private static func rng(_ store: Storefront, day: Int) -> SeededRandom {
        let salt = UInt64(Storefront.allCases.firstIndex(of: store) ?? 0) + 1
        return SeededRandom(seed: UInt64(day + 1) &* 104_729 &+ salt &* 7_919)
    }

    static func offers(for store: Storefront, day: Int) -> [StoreOffer] {
        // Retail sells only in-print product. The reseller, eBay, and Facebook Marketplace also sell older sets.
        let retailOnly = [Storefront.amazon, .pokemonCenter].contains(store)
        let products = SetLibrary.catalog.filter { !retailOnly || $0.isInPrint }
        var r = rng(store, day: day)
        let delivery = Balance.deliveryDays[store] ?? 3
        var out: [StoreOffer] = []
        func id(_ i: Int) -> String { "\(day)-\(store.rawValue)-\(i)" }

        switch store {
        case .amazon:
            // A store shows a day's pick of the catalog, not every product at once.
            for (i, p) in pickOf(products.filter { !$0.isStoreExclusive }, Balance.storeListingCap, &r).enumerated()
            where r.double(0...1) < Balance.amazonStockChance {
                // Usually a little over market, and on some days far over it.
                let markup = r.double(0...1) < Balance.amazonSpikeChance ? r.double(1.4...1.9) : r.double(1.0...1.25)
                out.append(StoreOffer(id: id(i), store: store, item: .product(p, p.homeSlug),
                                      price: retail(Quotes.dealerPrice(Quotes.dealerQuote(of: p), dealer: store.rawValue, id: id(i)) * markup),
                                      shipping: 0, deliveryDays: delivery))
            }
        case .reseller:
            for (i, p) in pickOf(products, Balance.storeListingCap, &r).enumerated() {
                var offer = StoreOffer(id: id(i), store: store, item: .product(p, p.homeSlug),
                                       price: retail(Quotes.dealerPrice(Quotes.dealerQuote(of: p), dealer: store.rawValue, id: id(i)) * r.double(2.0...2.6)),
                                       shipping: 0, deliveryDays: delivery)
                offer.fake = Counterfeit.roll(source: .reseller, sealed: true, slug: p.homeSlug, market: p.market, msrp: p.msrp, &r)
                out.append(offer)
            }
        case .pokemonCenter:
            let dropKinds = products.filter { ["Booster bundle", "Elite Trainer Box", "Collection", "Tin"].contains($0.kind) && !$0.isClubExclusive }
            if let p = dropKinds.isEmpty ? nil : dropKinds[r.int(0...(dropKinds.count - 1))], let msrp = p.retailMSRP(day: day) {
                out.append(StoreOffer(id: id(0), store: store, item: .product(p, p.homeSlug), price: msrp, shipping: 0,
                                      deliveryDays: delivery, note: "Drop · one attempt"))
            }
        case .ebay:
            let singlesSet = singlesSlug(&r)
            let singles = SetLibrary.set(singlesSet).prints.filter { ($0.market ?? 0) >= 3 }
            for i in 0..<8 {
                let international = r.double(0...1) < 0.2
                var rating = (r.double(95...100) * 10).rounded() / 10
                let sales = r.int(3...4000)
                if i < 4, !products.isEmpty {
                    let p = products[r.int(0...(products.count - 1))]
                    let cut = r.double(0.8...1.05) * (international ? 0.88 : 1)
                    let fake = Counterfeit.roll(source: .ebay, sealed: true, slug: p.homeSlug, market: p.market, msrp: p.msrp, &r)
                    // The seller rating is the only signal (docs/14, Risk is hidden at purchase).
                    if fake != nil { rating = (r.double(90...97.5) * 10).rounded() / 10 }
                    var offer = StoreOffer(id: id(i), store: store, item: .product(p, p.homeSlug), price: retail(Quotes.dealerPrice(Quotes.dealerQuote(of: p), dealer: store.rawValue, id: id(i)) * cut),
                                           shipping: p.packs <= 2 ? 1.99 : 7.99, deliveryDays: international ? 10 : delivery,
                                           sellerRating: rating, sellerSales: sales,
                                           note: international ? "From another country" : nil)
                    offer.fake = fake
                    out.append(offer)
                } else if !singles.isEmpty {
                    var c = singles[r.int(0...(singles.count - 1))]
                    // An online store is a dealer: it prices an error print at the error price. The extra roll runs
                    // only for a print that has an error print, so the other listings of the day stay the same.
                    if !ErrorPrints.candidates(for: c, slug: singlesSet).isEmpty {
                        c = ErrorPrints.swapped(c, slug: singlesSet, roll: r.double(0...1))
                    }
                    let price = retail(Quotes.dealerPrice(Quotes.dealerQuote(of: c), dealer: store.rawValue, id: id(i)) * r.double(0.75...1.05))
                    let fake = Counterfeit.roll(source: .ebay, sealed: false, slug: singlesSet, market: c.market ?? 0, &r)
                    if fake != nil { rating = (r.double(90...97.5) * 10).rounded() / 10 }
                    var offer = StoreOffer(id: id(i), store: store, item: .single(c, singlesSet), price: price,
                                           shipping: price < 20 ? 1.25 : 4.99, deliveryDays: international ? 10 : delivery,
                                           sellerRating: rating, sellerSales: sales,
                                           note: international ? "From another country" : nil)
                    offer.fake = fake
                    out.append(offer)
                }
            }
        case .facebook:
            for i in 0..<5 where !products.isEmpty {
                let p = products[r.int(0...(products.count - 1))]
                let pickup = r.double(0...1) < 0.5
                // Half of the pickups are set for a later day (docs/12, Facebook Marketplace).
                let laterDay: Int? = pickup && r.double(0...1) < Balance.fbLaterPickupChance ? day + r.int(1...3) : nil
                var offer = StoreOffer(id: id(i), store: store, item: .product(p, p.homeSlug),
                                       price: retail(Quotes.dealerPrice(Quotes.dealerQuote(of: p), dealer: store.rawValue, id: id(i)) * r.double(0.55...0.95)),
                                       shipping: pickup ? 0 : 7.99,
                                       deliveryDays: pickup ? 0 : delivery, pickup: pickup,
                                       note: pickup ? (laterDay.map { "Pickup in \($0 - day) day\($0 - day == 1 ? "" : "s") · 1 hour" } ?? "Pickup today · 1 hour")
                                                    : "Ships · \(delivery) days")
                offer.pickupDay = laterDay
                offer.fake = Counterfeit.roll(source: .facebook, sealed: true, slug: p.homeSlug, market: p.market, msrp: p.msrp, &r)
                out.append(offer)
            }
        }
        if store == .ebay || store == .facebook, let offer = caseOffer(for: store, day: day) { out.append(offer) }
        return out
    }

    /// A stranger's case on about 1 day in 10 (docs/12, Cases). Its own seed keeps the day's other listings the same.
    private static func caseOffer(for store: Storefront, day: Int) -> StoreOffer? {
        let salt: UInt64 = store == .ebay ? 31 : 37
        var r = SeededRandom(seed: UInt64(day + 1) &* 15_485_863 &+ salt)
        guard r.double(0...1) < Balance.onlineCaseListingChance else { return nil }
        // Modern and older eras only, and a price cap: no case of WOTC boxes, no five-figure case.
        let eras = Set(Balance.modernSets + Balance.olderSets)
        let pool = SetLibrary.catalog.filter { p in
            guard Balance.wholesaleKinds.contains(p.kind), !p.isStoreExclusive, eras.contains(p.homeSlug),
                  let units = CaseMath.units(p) else { return false }
            return CaseMath.market(p, units: units) <= Balance.strangerCaseMax
        }
        guard !pool.isEmpty else { return nil }
        let p = pool[r.int(0...(pool.count - 1))]
        guard let units = CaseMath.units(p) else { return nil }
        let market = CaseMath.market(p, units: units)
        let asking = Quotes.dealerPrice(Quotes.dealerQuote(of: p, units: units), dealer: store.rawValue, id: "\(day)-\(store.rawValue)-case")
        let share = store == .ebay ? r.double(Balance.ebayCaseShare) : r.double(Balance.facebookCaseShare)
        let pickup = store == .facebook && r.double(0...1) < 0.5
        let source: FakeSource = store == .ebay ? .ebay : .facebook
        let rumor = r.double(0...1) < Balance.caseRumorChance
        let rating = store == .ebay ? (r.double(96...100) * 10).rounded() / 10 : nil
        let sales = store == .ebay ? r.int(5...2000) : nil
        var offer = StoreOffer(id: "\(day)-\(store.rawValue)-case", store: store, item: .product(p, p.homeSlug),
                               price: retail(asking * share), shipping: pickup ? 0 : 24.99,
                               deliveryDays: pickup ? 0 : (Balance.deliveryDays[store] ?? 4), pickup: pickup,
                               sellerRating: rating, sellerSales: sales,
                               note: rumor ? "Seller says: \"case fresh, and this case is loaded\"" : "Seller says: \"case fresh, never searched\"")
        offer.caseUnits = units
        offer.fake = Counterfeit.roll(source: source, sealed: true, slug: p.homeSlug, market: market,
                                      msrp: (p.msrp ?? 0) * Double(units), &r)
        return offer
    }

    /// A stable pick of up to `count` products for the day.
    private static func pickOf(_ products: [Product], _ count: Int, _ r: inout SeededRandom) -> [Product] {
        guard products.count > count else { return products }
        var pool = products
        var out: [Product] = []
        while out.count < count, !pool.isEmpty {
            out.append(pool.remove(at: r.int(0...(pool.count - 1))))
        }
        return out
    }
}
