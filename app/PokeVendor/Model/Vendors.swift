import Foundation

// The vendor tables on a card show floor (docs/20-card-shows.md, The floor).

enum VendorKind: CaseIterable, Hashable, Codable {
    case vintageDealer, modernDealer, gameShop, collector, mysteryPacks
    /// A table of sealed product only, from new to vintage.
    case sealedDealer
    /// The lot at a garage sale or an estate sale (docs/17-calendar-and-events.md, Posted entries).
    case garageSale, estateSale

    var label: String {
        switch self {
        case .vintageDealer: "Vintage dealer"
        case .modernDealer: "Modern dealer"
        case .gameShop: "Game shop booth"
        case .collector: "Collector clearing out"
        case .mysteryPacks: "Mystery packs"
        case .sealedDealer: "Sealed dealer"
        case .garageSale: "Garage sale"
        case .estateSale: "Estate sale"
        }
    }

    var icon: String {
        switch self {
        case .vintageDealer: "crown"
        case .modernDealer: "sparkles"
        case .gameShop: "storefront"
        case .collector: "person.crop.square"
        case .mysteryPacks: "questionmark.square.dashed"
        case .sealedDealer: "shippingbox"
        case .garageSale: "house"
        case .estateSale: "house.and.flag"
        }
    }

    /// What the vendor charges, as a share of market.
    var priceRange: ClosedRange<Double> {
        switch self {
        case .vintageDealer: 1.0...1.25
        case .modernDealer: 0.95...1.2
        case .gameShop: 0.95...1.12
        case .collector: 0.6...0.95
        case .mysteryPacks: 1.0...1.3
        case .sealedDealer: 1.0...1.2
        case .garageSale: Balance.garagePriceRange
        case .estateSale: Balance.estatePriceRange
        }
    }

    /// The chance that the vendor takes 10% off when asked.
    var dealChance: Double {
        switch self {
        case .vintageDealer: 0.3
        case .modernDealer: 0.45
        case .gameShop: 0.4
        case .collector: 0.7
        case .mysteryPacks: 0.2
        case .sealedDealer: 0.35
        case .garageSale: 0.6
        case .estateSale: 0.35
        }
    }

    /// True when the vendor trades. Mystery packs are never trade goods, and sales take cash only.
    var trades: Bool {
        switch self {
        case .vintageDealer, .modernDealer, .gameShop, .collector, .sealedDealer: true
        case .mysteryPacks, .garageSale, .estateSale: false
        }
    }

    /// The share of market that the vendor credits for a player item in a trade.
    func tradeRate(for item: ShowItem) -> Double {
        switch self {
        case .vintageDealer: isSpecialty(item) ? 0.92 : 0.70
        case .modernDealer: isSpecialty(item) ? 0.90 : 0.70
        case .gameShop: isSpecialty(item) ? 0.85 : 0.75
        case .collector: 0.85
        case .sealedDealer: isSpecialty(item) ? 0.92 : 0.6
        case .mysteryPacks, .garageSale, .estateSale: 0
        }
    }

    /// True when the item is what this vendor specializes in. A specialist has the buyers for it and pays more. For other
    /// items, the vendor pays less, because they take a risk (AJ, 2026-12-22).
    func isSpecialty(_ item: ShowItem) -> Bool {
        switch self {
        case .vintageDealer: item.isVintage
        case .modernDealer: !item.isVintage
        case .gameShop, .sealedDealer: item.kind == .sealed
        case .collector, .mysteryPacks, .garageSale, .estateSale: false
        }
    }

    /// What the vendor pays the most for. Nil when the vendor has no specialty or does not buy.
    var paysMostFor: String? {
        switch self {
        case .vintageDealer: "older sets"
        case .modernDealer: "modern sets"
        case .gameShop, .sealedDealer: "sealed product"
        case .collector, .mysteryPacks, .garageSale, .estateSale: nil
        }
    }

    /// The cash that the vendor brings to one show day, before any deal. Zero: the vendor does not trade or buy.
    var startCashRange: ClosedRange<Double> {
        switch self {
        case .vintageDealer: 8000...18000
        case .modernDealer: 5000...11000
        case .gameShop: 2500...5000
        case .collector: 800...1800
        case .sealedDealer: 6000...15000
        case .mysteryPacks, .garageSale, .estateSale: 0...0
        }
    }

    /// True when the vendor buys the player's items for cash (docs/20-card-shows.md, Selling to vendors). A collector and
    /// mystery packs do not.
    var buysForCash: Bool {
        switch self {
        case .vintageDealer, .modernDealer, .gameShop, .sealedDealer: true
        case .collector, .mysteryPacks, .garageSale, .estateSale: false
        }
    }

    /// True when the vendor buys this item for cash. A sealed dealer buys sealed product only.
    func buys(_ item: ShowItem) -> Bool {
        buysForCash && (self != .sealedDealer || item.kind == .sealed)
    }

    var tagline: String {
        switch self {
        case .vintageDealer: "Knows what vintage is worth. Prices high and rarely deals."
        case .modernDealer: "New singles and sealed at about market."
        case .gameShop: "A local shop's booth. Mostly sealed."
        case .collector: "Selling off a collection. Cheap, mixed, and often worn. Likes to deal."
        case .mysteryPacks: "Repacks: mostly filler, one guaranteed hit."
        case .sealedDealer: "Sealed only: boxes, blisters, tins, and old packs, from new sets back to vintage."
        case .garageSale: "A box of old cards on a folding table. The seller does not know card values."
        case .estateSale: "A collection priced by the estate company. Fair to the market, and lower each day."
        }
    }

    private static let places = ["Kanto", "Johto", "Pallet", "Cerulean", "Vermilion", "Celadon", "Lavender", "Saffron",
                                 "Viridian", "Goldenrod", "Ecruteak", "Mahogany", "Hoenn", "Sinnoh", "Unova", "Kalos", "Galar", "Paldea"]
    private static let people = ["Dave", "Rachel", "Mike", "Sarah", "Tom", "Jess", "Carlos", "Amy", "Kevin", "Laura", "Greg", "Nina"]

    /// A business name for a dealer or a shop, or a person for a collector.
    static func randomName(_ kind: VendorKind) -> String {
        let place = places.randomElement() ?? "Kanto"
        let person = people.randomElement() ?? "Dave"
        switch kind {
        case .vintageDealer:
            return Bool.random() ? (businesses[kind]?.randomElement() ?? "Holo Vault")
                : "\(place) \(["Classics", "Vintage", "Retro Cards", "Holo Vault", "Card Archive"].randomElement() ?? "Classics")"
        case .modernDealer:
            return Bool.random() ? (businesses[kind]?.randomElement() ?? "Top Deck")
                : "\(place) \(["Collectibles", "Card Co.", "Trading", "TCG", "Singles"].randomElement() ?? "Cards")"
        case .gameShop:
            return Bool.random() ? (businesses[kind]?.randomElement() ?? "Critical Hit Games")
                : "\(place) \(["Games", "Hobby", "Game Room", "Comics & Cards"].randomElement() ?? "Games")"
        case .collector:
            return ["\(person)'s childhood binder", "\(person), clearing out", "\(person)'s old collection",
                    "\(person)'s shoebox of cards", "\(person) and family, selling binders"].randomElement() ?? person
        case .mysteryPacks:
            return businesses[kind]?.randomElement() ?? "Repacks"
        case .sealedDealer:
            return Bool.random() ? (businesses[kind]?.randomElement() ?? "The Sealed Vault")
                : "\(place) \(["Sealed", "Box Vault", "Sealed Supply"].randomElement() ?? "Sealed")"
        case .garageSale:
            return "\(person)'s garage sale"
        case .estateSale:
            return "The \(person) estate"
        }
    }

    static let businesses: [VendorKind: [String]] = [
        .vintageDealer: ["Kanto Classics", "Holo Vault", "Pallet Town Vintage", "First Edition Finds", "Slab City", "WOTC Warehouse"],
        .modernDealer: ["Top Deck Collectibles", "Mint Condition Co.", "Chase Card Club", "Tera Trading", "Prism Cards"],
        .gameShop: ["Gym Leader Games", "Dragon's Den Hobby", "The Card Cellar", "Critical Hit Games"],
        .collector: ["Dave's childhood binder", "Rachel, clearing out", "Mike's old collection", "A retired collector",
                     "Two brothers selling their binders", "Grandpa's shoebox"],
        .mysteryPacks: ["Mystery Mike's Repacks", "Lucky Box Repacks", "Hit or Miss Packs"],
        .sealedDealer: ["The Sealed Vault", "Factory Sealed", "Shrink Wrap Collectibles", "Booster Box Bunker"],
    ]
}

/// A mystery pack: filler cards and one guaranteed hit from a pool. The hit is usually worth less than the price.
struct MysteryPack: Codable, Hashable {
    enum Tier: Codable, Hashable { case modern, vintage, slab }

    let tier: Tier
    let price: Double
    /// The edition on the vendor tables (Model/PackEditions.swift). Optional, so a saved visit from an older version still loads.
    var edition: Int?

    /// The name with the edition, for a vendor table.
    var title: String { PackEdition.title(name, edition) }

    var name: String {
        switch tier {
        case .modern: "Modern mystery pack"
        case .vintage: "Vintage mystery pack"
        case .slab: "Slab mystery box"
        }
    }

    var detail: String {
        switch tier {
        case .modern: "5 cards · 1 guaranteed hit from new sets"
        case .vintage: "5 cards · 1 guaranteed Base Set rare or better"
        case .slab: "1 graded card, PSA or CGC"
        }
    }

    static let catalog: [MysteryPack] = [
        MysteryPack(tier: .modern, price: 10), MysteryPack(tier: .vintage, price: 35), MysteryPack(tier: .slab, price: 80),
    ]
}

enum VendorGoods: Codable, Hashable {
    case single(CardPrint, slug: String, condition: Condition)
    case slab(CardPrint, slug: String, grade: SlabGrade)
    case sealed(Product)
    case mystery(MysteryPack)
}

struct VendorItem: Identifiable, Hashable, Codable {
    var id = UUID()
    let goods: VendorGoods
    var price: Double
    /// The item's market value, for reference. A mystery pack has none.
    let market: Double?
    var askedForDeal = false
    /// Hidden: the item is a fake (docs/14-counterfeit-risk.md).
    var fake: FakeTier?
    /// The player's look by eye caught something.
    var looksOff = false
    /// A recurring vendor shows it to the player before the public table (docs/04, reputation Trusted).
    var firstLook = false
    /// A sealed case of this many units (Model/Cases.swift). Nil: one unit.
    var caseUnits: Int?

    var slug: String? {
        switch goods {
        case .single(_, let s, _), .slab(_, let s, _): s
        case .sealed(let p): p.homeSlug
        case .mystery: nil
        }
    }

    var isSealed: Bool {
        if case .sealed = goods { return true }
        return false
    }

    /// Rolls whether this item is a fake, from where it is sold. Mystery packs are what they are.
    mutating func rollFake(source: FakeSource, tired: Double) {
        if case .mystery = goods { return }
        fake = Counterfeit.roll(source: source, sealed: isSealed, slug: slug, market: market ?? price)
        if let fake { looksOff = Counterfeit.eyeballCatches(fake, tired: tired) }
    }

    var name: String {
        switch goods {
        case .single(let p, _, _), .slab(let p, _, _): p.name
        case .sealed(let product): caseUnits.map { CaseMath.name(product, units: $0) } ?? product.name
        case .mystery(let pack): pack.title
        }
    }

    var image: String? {
        switch goods {
        case .single(let p, _, _), .slab(let p, _, _): p.image
        case .sealed(let product): product.image
        case .mystery: nil
        }
    }
}

struct Vendor: Identifiable, Hashable, Codable {
    var id = UUID()
    let name: String
    let kind: VendorKind
    var items: [VendorItem]
    var visited = false
    /// A recurring vendor that the game remembers (docs/21-relationships-and-reputation.md).
    var contactID: String?
    /// What "Ask for a better rate" added to the trade rate (docs/20-card-shows.md, Trading with vendors).
    var tradeRateBonus = 0.0
    var askedForRate = false
    /// How many offers to buy the player made to this vendor today. Optional, so a saved visit from an older version still loads.
    var sellOffers: Int? = nil
    /// The cash that is left after the deals with the player. Nil: no deal yet. Optional, so old saves still load.
    var cash: Double? = nil
    /// The size of the show (`CardShow.vendorCashScale`). Nil: not at a card show, so the usual amount.
    var cashScale: Double? = nil
    /// The named rival who runs this table (Model/Rivals.swift). Runtime only.
    var rivalID: UUID? = nil

    /// The cash that the vendor has now. A sale by the player takes it down, and a buy by the player adds to it.
    /// Before the first deal, it is a stable roll from the vendor ID, in steps of $50.
    var cashOnHand: Double {
        if let cash { return cash }
        let u = id.uuid, range = kind.startCashRange
        let roll = Double(Int(u.2) << 8 | Int(u.3)) / 65535
        return ((range.lowerBound + roll * (range.upperBound - range.lowerBound)) * (cashScale ?? 1) / 50).rounded() * 50
    }

    /// A stable roll of -5 to +5 points on the top rate when the vendor buys from the player. The vendor ID sets it.
    var sellRoll: Double {
        let u = id.uuid
        return Double((Int(u.0) << 8 | Int(u.1)) % (2 * Balance.sellRollPoints + 1) - Balance.sellRollPoints) / 100
    }

    /// Short tags for the floor list, for example "Vintage · Slabs · Sealed".
    var tags: String {
        var out: [String] = []
        if items.contains(where: { if case .single(_, let s, _) = $0.goods { return Balance.vintageSets.contains(s) }; return false })
            || items.contains(where: { if case .slab(_, let s, _) = $0.goods { return Balance.vintageSets.contains(s) }; return false }) {
            out.append("Vintage")
        }
        if items.contains(where: { if case .single = $0.goods { return true }; return false }) { out.append("Singles") }
        if items.contains(where: { if case .slab = $0.goods { return true }; return false }) { out.append("Slabs") }
        if items.contains(where: { if case .sealed = $0.goods { return true }; return false }) { out.append("Sealed") }
        if items.contains(where: { if case .mystery = $0.goods { return true }; return false }) { out.append("Mystery packs") }
        return out.joined(separator: " · ")
    }
}

extension Balance {
    /// The most market value of one sealed product at a garage sale or an estate sale.
    static let garageSealedCap = 1500.0
    static let estateSealedCap = 6000.0
}

/// Builds the vendor tables for one show day.
@MainActor
enum VendorFloor {
    /// Local shows are small. Regional shows are big, and they are where the vintage is.
    /// Recurring vendors take some of the tables. The rest are strangers.
    /// The floor at a show. `total` is the show's booth count (CardShow.booths). Nil: the usual count for the size.
    static func tables(for size: ShowSize, recurring: [Contact], total: Int? = nil) -> [Vendor] {
        var vendors = recurring.map { Vendor(name: $0.name, kind: $0.kind.vendorKind, items: stock($0.kind.vendorKind), contactID: $0.id) }
        var fill = tables(for: size, total: total)
        // Drop one stranger for each recurring vendor, so the table count stays the same: one of the same kind, else
        // any stranger, when a small show has fewer tables of that kind than the player's contacts.
        for v in vendors {
            if let i = fill.firstIndex(where: { $0.kind == v.kind && $0.contactID == nil }) ?? fill.firstIndex(where: { $0.contactID == nil }) {
                fill.remove(at: i)
            }
        }
        let names = Set(vendors.map(\.name))
        vendors += fill.filter { !names.contains($0.name) }
        return vendors.shuffled()
    }

    /// The usual tables of each kind at a show of the size.
    nonisolated static func plan(_ size: ShowSize) -> [(VendorKind, Int)] {
        switch size {
        case .regional: [(.vintageDealer, 8), (.modernDealer, 8), (.gameShop, 4), (.collector, 7), (.mysteryPacks, 3), (.sealedDealer, 3)]
        case .local: [(.vintageDealer, 2), (.modernDealer, 3), (.gameShop, 2), (.collector, 4), (.mysteryPacks, 1), (.sealedDealer, 1)]
        case .small: [(.vintageDealer, 1), (.modernDealer, 2), (.gameShop, 1), (.collector, 2)]
        }
    }

    nonisolated static func baseCount(_ size: ShowSize) -> Int { plan(size).reduce(0) { $0 + $1.1 } }

    /// The tables of each kind for a show with `total` booths: the usual plan, scaled, with at least one of each kind.
    nonisolated static func plan(_ size: ShowSize, total: Int?) -> [(VendorKind, Int)] {
        let base = plan(size)
        guard let total, total != baseCount(size) else { return base }
        let scale = Double(total) / Double(baseCount(size))
        var counts = base.map { ($0.0, max(1, Int((Double($0.1) * scale).rounded()))) }
        // Rounding can miss the total by a table or two: the biggest kinds take up the difference.
        var diff = total - counts.reduce(0) { $0 + $1.1 }
        var i = 0
        while diff != 0 && i < 50 {
            let k = counts.indices.max { counts[$0].1 < counts[$1].1 } ?? 0
            if diff > 0 { counts[k].1 += 1; diff -= 1 } else if counts[k].1 > 1 { counts[k].1 -= 1; diff += 1 }
            i += 1
        }
        return counts
    }

    static func tables(for size: ShowSize, total: Int? = nil) -> [Vendor] {
        let plan = plan(size, total: total)
        var used: Set<String> = []
        var vendors: [Vendor] = []
        for (kind, count) in plan {
            for _ in 0..<count {
                var name = VendorKind.randomName(kind)
                var tries = 0
                while used.contains(name) && tries < 20 {
                    name = VendorKind.randomName(kind)
                    tries += 1
                }
                used.insert(name)
                vendors.append(Vendor(name: name, kind: kind, items: stock(kind)))
            }
        }
        return vendors.shuffled()
    }

    static func stock(_ kind: VendorKind) -> [VendorItem] {
        var items: [VendorItem] = []
        func add(_ count: ClosedRange<Int>, _ make: () -> VendorItem?) {
            items += (0..<Int.random(in: count)).compactMap { _ in make() }
        }
        switch kind {
        case .vintageDealer:
            add(10...16) { single(from: Balance.vintageSets, minMarket: 5, kind: kind, vintage: true) }
            add(3...6) { single(from: Balance.olderSets, minMarket: 8, kind: kind, vintage: true) }
            add(3...6) { slab(from: Balance.vintageSets, kind: kind) }
            // Vintage sealed first. Out-of-print modern sealed fills in.
            add(4...7) { sealed(from: sealedPool(vintage: 0.65, older: 0.35), kind: kind) }
        case .modernDealer:
            add(12...20) { single(from: Balance.modernSets, minMarket: 3, kind: kind) }
            add(1...3) { slab(from: Balance.modernSets + Balance.olderSets, kind: kind) }
            add(4...8) { sealed(from: sealedPool(vintage: 0, older: 0.25), kind: kind) }
        case .gameShop:
            add(8...14) { sealed(from: Balance.modernSets + Balance.olderSets, kind: kind) }
            // A shop keeps one or two old packs in the case.
            add(0...2) { sealed(from: Balance.vintageSets, kind: kind) }
            add(4...8) { single(from: Balance.modernSets, minMarket: 2, kind: kind) }
        case .collector:
            // A collection can hold anything, and old cards show their age.
            let pool = Bool.random() ? Balance.vintageSets + Balance.olderSets : Balance.modernSets + Balance.olderSets
            add(10...18) { single(from: pool, minMarket: 1.5, kind: kind, vintage: true) }
            add(0...2) { slab(from: pool, kind: kind) }
            add(2...4) { sealed(from: pool, kind: kind) }
        case .sealedDealer:
            add(12...18) { sealed(from: sealedPool(vintage: 0.3, older: 0.35), kind: kind) }
            // One case 20% of the time (docs/12, Cases). The show start rolls its fake, like every item.
            if Double.random(in: 0..<1) < Balance.dealerCaseChance,
               let p = casePool.randomElement(),
               let units = CaseMath.units(p) {
                let market = CaseMath.market(p, units: units)
                var item = VendorItem(goods: .sealed(p), price: price(market, kind, quote: Quotes.dealerQuote(of: p, units: units)), market: market)
                item.caseUnits = units
                items.append(item)
            }
        case .mysteryPacks:
            items += MysteryPack.catalog.map { VendorItem(goods: .mystery($0), price: $0.price, market: nil) }
            add(3...6) { single(from: Balance.modernSets + Balance.vintageSets, minMarket: 5, kind: kind) }
        case .garageSale, .estateSale:
            // `lot(kind:count:priceFactor:)` builds a sale. This is the plain fallback.
            return lot(kind: kind, count: 10, priceFactor: 1)
        }
        // The same product can show up twice. A table shows each product once.
        var seen: Set<String> = []
        items = items.filter { item in
            guard case .sealed(let p) = item.goods else { return true }
            return seen.insert("\(p.id)-\(item.caseUnits ?? 1)").inserted
        }
        return items.sorted(byKey: { $0.seen ?? $0.price }, by: >)
    }

    /// The asking price. With the quotes on, a vendor starts from the quote of the item with its own noise (±5%), not
    /// from the true price (docs/55-quotes.md). The item holds its price, so the noise is rolled once.
    private static func price(_ market: Double, _ kind: VendorKind, quote: Double? = nil) -> Double {
        var base = market
        if Balance.quotesOn, let quote { base = Quotes.dealerPrice(quote, noise: Double.random(in: -1...1)) }
        return Money.dealRound(max(0.5, base * Double.random(in: kind.priceRange)))
    }

    /// The lot at a garage sale or an estate sale: mostly old singles, some worn, and now and then old sealed
    /// product. `count` is how many good cards are left when the player arrives. `priceFactor` is the estate
    /// sale's markdown for the day.
    static func lot(kind: VendorKind, count: Int, priceFactor: Double) -> [VendorItem] {
        var items: [VendorItem] = []
        let old = Balance.vintageSets + Balance.olderSets
        for _ in 0..<count {
            let pool = Double.random(in: 0..<1) < 0.7 ? old : Balance.modernSets
            if var item = single(from: pool, minMarket: kind == .estateSale ? 2 : 1, kind: kind, vintage: true) {
                item.price = Money.dealRound(max(0.5, item.price * priceFactor))
                items.append(item)
            }
        }
        let sealedCount = kind == .estateSale ? Int.random(in: 1...4) : Int.random(in: 1...3)
        for _ in 0..<sealedCount where Double.random(in: 0..<1) < 0.75 {
            // A garage sale does not hold a vintage booster box. The cap keeps the finds believable.
            let cap = kind == .estateSale ? Balance.estateSealedCap : Balance.garageSealedCap
            if var item = sealed(from: sealedPool(vintage: 0.5, older: 0.5), kind: kind, maxMarket: cap) {
                item.price = Money.dealRound(max(1, item.price * priceFactor))
                items.append(item)
            }
        }
        var seen: Set<String> = []
        items = items.filter { item in
            guard case .sealed(let p) = item.goods else { return true }
            return seen.insert(p.id).inserted
        }
        return items.sorted(byKey: { $0.seen ?? $0.price }, by: >)
    }

    static func single(from sets: [String], minMarket: Double, kind: VendorKind, vintage: Bool = false) -> VendorItem? {
        guard let (print, slug) = randomPrint(from: sets, minMarket: minMarket, errors: true) else { return nil }
        let old = vintage && (Balance.vintageSets.contains(slug) || Balance.olderSets.contains(slug))
        let condition = old ? Condition.played(print) : (Double.random(in: 0..<1) < 0.25 ? .secondHand(print) : .packFresh(print))
        // A naive seller prices an error print as its normal print. A dealer prices it at the error price.
        let priced = kind.isNaiveSeller ? print.naivePrint : print
        let market = (priced.market ?? 0) * condition.wear.valueFactor
        return VendorItem(goods: .single(print, slug: slug, condition: condition),
                          price: price(market, kind, quote: Quotes.dealerQuote(of: priced, wear: condition.wear)), market: market)
    }

    private static func slab(from sets: [String], kind: VendorKind) -> VendorItem? {
        guard let (print, slug) = randomPrint(from: sets, minMarket: 10, errors: true) else { return nil }
        let company: GradingCompany = Double.random(in: 0..<1) < 0.7 ? .psa : .cgc
        let grade: Double = [6.0, 7, 8, 8, 9, 9, 10].randomElement() ?? 8
        let slabGrade = SlabGrade(company: company, grade: grade)
        let card = OwnedCard(print: kind.isNaiveSeller ? print.naivePrint : print, setSlug: slug, acquired: .now, paid: nil, ripID: nil, grade: slabGrade)
        return VendorItem(goods: .slab(print, slug: slug, grade: slabGrade), price: price(card.market, kind, quote: Quotes.asDealer { card.seenRealPrice }), market: card.market)
    }

    /// The sets for one sealed pick: vintage, older, or modern, by these shares. The rest is modern.
    static func sealedPool(vintage: Double, older: Double) -> [String] {
        let roll = Double.random(in: 0..<1)
        return roll < vintage ? Balance.vintageSets : roll < vintage + older ? Balance.olderSets : Balance.modernSets
    }

    /// The products a sealed dealer can bring as a case. The list does not change, so it is built once.
    private static let casePool = SetLibrary.catalog.filter {
        Balance.wholesaleKinds.contains($0.kind) && Balance.modernSets.contains($0.homeSlug) && !$0.isStoreExclusive && CaseMath.units($0) != nil
    }

    /// One random product of the sets, with a market in range. The market is slow to compute, so the pick shuffles the
    /// products first and computes the market only until one fits. Each product that fits has the same chance.
    private static func sealed(from sets: [String], kind: VendorKind, maxMarket: Double = .infinity) -> VendorItem? {
        guard let product = SetLibrary.randomProduct(in: sets, where: { $0.market > 0 && $0.market <= maxMarket }) else { return nil }
        let market = product.market
        return VendorItem(goods: .sealed(product), price: price(market, kind, quote: Quotes.dealerQuote(of: product)), market: market)
    }

    /// A hit from the sets. Cheaper cards are more common, so a big card is a real find.
    /// `errors` lets an error print take the place of the pick at its pull share (ErrorPrints). The caller prices it:
    /// a naive seller uses `naivePrint`, and a dealer uses the print.
    static func randomPrint(from sets: [String], minMarket: Double, maxMarket: Double = .infinity, errors: Bool = false) -> (CardPrint, String)? {
        guard let (print, slug) = pickPrint(from: sets, minMarket: minMarket, maxMarket: maxMarket) else { return nil }
        return errors ? (ErrorPrints.swapped(print, slug: slug), slug) : (print, slug)
    }

    private static func pickPrint(from sets: [String], minMarket: Double, maxMarket: Double) -> (CardPrint, String)? {
        // A 1st Edition set file does not count as its own set: its set can turn up as 1st Edition now and then.
        let base = sets.filter { !SetLibrary.isFirstEdition($0) }
        var slug = (base.isEmpty ? sets : base).randomElement() ?? "prismatic-evolutions"
        if let first = SetLibrary.firstEdition(of: slug), sets.contains(first), Double.random(in: 0..<1) < Balance.firstEditionShare {
            slug = first
        }
        let prints = SetLibrary.set(slug).prints.filter {
            let m = $0.market ?? 0
            return m >= minMarket && m <= maxMarket && !["Common", "Uncommon"].contains($0.rarity)
        }
        let weights = prints.map { 1 / pow(max($0.market ?? 1, 1), 0.8) }
        let total = weights.reduce(0, +)
        guard total > 0 else { return prints.randomElement().map { ($0, slug) } }
        var roll = Double.random(in: 0..<total)
        for (p, w) in zip(prints, weights) {
            if roll < w { return (p, slug) }
            roll -= w
        }
        return prints.last.map { ($0, slug) }
    }

    /// What is inside a mystery pack: the filler first, the hit last.
    static func open(_ pack: MysteryPack) -> (filler: [CardPrint], fillerSlug: String, hit: OwnedCard) {
        let fillerSlug: String
        let hit: OwnedCard
        switch pack.tier {
        case .modern:
            fillerSlug = Balance.modernSets.randomElement() ?? "prismatic-evolutions"
            let (p, s) = randomPrint(from: Balance.modernSets, minMarket: 2) ?? (SetLibrary.set(fillerSlug).prints[0], fillerSlug)
            hit = OwnedCard(print: p, setSlug: s, acquired: .now, paid: pack.price, ripID: nil, condition: .packFresh(p))
        case .vintage:
            fillerSlug = "base-set"
            let (p, s) = randomPrint(from: Balance.vintageSets, minMarket: 3) ?? (SetLibrary.set(fillerSlug).prints[0], fillerSlug)
            hit = OwnedCard(print: p, setSlug: s, acquired: .now, paid: pack.price, ripID: nil, condition: .played(p))
        case .slab:
            fillerSlug = ""
            let (p, s) = randomPrint(from: Balance.modernSets + Balance.vintageSets, minMarket: 8)
                ?? (SetLibrary.set("prismatic-evolutions").prints[0], "prismatic-evolutions")
            let grade = SlabGrade(company: Double.random(in: 0..<1) < 0.6 ? .psa : .cgc, grade: [8.0, 9, 9, 10].randomElement() ?? 9)
            hit = OwnedCard(print: p, setSlug: s, acquired: .now, paid: pack.price, ripID: nil, grade: grade)
        }
        let filler: [CardPrint] = pack.tier == .slab ? [] : (0..<4).compactMap { _ in
            SetLibrary.set(fillerSlug).prints.filter { ["Common", "Uncommon"].contains($0.rarity) }.randomElement()
        }
        return (filler, fillerSlug, hit)
    }
}

extension Condition {
    /// An old card, with the loose centering of old print runs. 40% of old cards were kept well. The rest were handled
    /// for years and carry heavy wear. Fitted to the real 1999 Base Set populations (docs/10-grading.md, Measured grade rates).
    static func played(_ print: CardPrint? = nil) -> Condition {
        var c = Condition.packFresh(print)
        let cut = Cut(frontLR: Int.random(in: 36...64), frontTB: Int.random(in: 38...62),
                      backLR: Int.random(in: 30...70), backTB: Int.random(in: 30...70))
        c = Condition(cut: cut, corners: c.corners, edges: c.edges, surface: c.surface)
        guard Double.random(in: 0..<1) >= 0.4 else { return c }
        c.corners = max(1.5, c.corners - Double(Int.random(in: 0...12)) * 0.5)
        c.edges = max(1.5, c.edges - Double(Int.random(in: 0...12)) * 0.5)
        c.surface = max(1.5, c.surface - Double(Int.random(in: 0...3)) * 0.5)
        return c
    }
}

// MARK: - Repacks on the Odds Engine

extension Balance {
    /// The units of one repack run of the show vendors.
    static let repackRunSize = 500
    /// The ladders of a repack run (`PackLadder.named`). The first ladder that the pool can fill is used.
    static let repackLadders = ["steady", "standard"]
    /// The share of a repack edition that other visitors buy each day, at all shows together: about 0.35 to 3.25 units.
    static let repackSellRate = 0.0007...0.0065
    /// The filler cards of a raw repack.
    static let repackFiller = 4
}

extension MysteryPack {
    /// The key of the repack line. One line for each tier: the show vendors sell from the same run.
    var lineKey: String {
        switch tier {
        case .modern: "repack-modern"
        case .vintage: "repack-vintage"
        case .slab: "repack-slab"
        }
    }

    /// The repack line of a key.
    static func line(_ key: String) -> MysteryPack? { catalog.first { $0.lineKey == key } }

    /// Each run is a numbered edition: the line key lives in the save between the shows. Nil: no editions.
    var editions: EditionTerms? { .repack }

    /// The items that the hit of this repack comes from.
    var pool: PoolFilter {
        switch tier {
        case .modern: PoolFilter(sets: Balance.modernSets, kinds: [.raw], preferItems: 1, maxItems: 1)
        case .vintage: PoolFilter(sets: Balance.vintageSets, kinds: [.raw], preferItems: 1, maxItems: 1)
        case .slab: PoolFilter(sets: Balance.modernSets + Balance.vintageSets, kinds: [.slab], preferItems: 1, maxItems: 1)
        }
    }
}

@MainActor
extension GameStore {
    /// The open edition of a repack line (Model/PackEditions.swift). It opens the next edition when its day is here.
    /// Nil: the last edition closed and the next one is not open yet, or the pool cannot fill a ladder.
    func repackRun(_ pack: MysteryPack) -> PackRun? {
        let seller = PackSeller.vendor(pack.lineKey)
        guard let run = openPackRun(of: seller) else { return openEdition(seller) }
        ensureEditionItems(run.id)
        return packRun(run.id)
    }

    /// The repack that the show vendors sell now, with its edition and its price. Nil: no edition is on sale.
    func repackOnSale(_ pack: MysteryPack) -> MysteryPack? {
        if let run = repackRun(pack) { return MysteryPack(tier: pack.tier, price: run.price, edition: run.editionNumber) }
        // The wait between two editions takes the repack off the tables. A pool that cannot fill an edition does not.
        if let day = editionOpenDay(.vendor(pack.lineKey)), data.day < day { return nil }
        return pack
    }

    /// Puts the edition of today on each repack of a vendor table. An ask that changed before (a bonus, a closeout)
    /// keeps its share of the edition price. A repack that is not on sale leaves the table, and a single takes its place.
    func setRepackEditions(_ vendors: inout [Vendor]) {
        for v in vendors.indices {
            vendors[v].items = vendors[v].items.compactMap { item in
                guard case .mystery(let pack) = item.goods else { return item }
                guard let now = repackOnSale(pack) else {
                    return VendorFloor.single(from: Balance.modernSets + Balance.vintageSets, minMarket: 5, kind: vendors[v].kind)
                }
                if now == pack { return item }
                let price = item.price == pack.price ? now.price : Money.dealRound(item.price * now.price / pack.price)
                return VendorItem(id: item.id, goods: .mystery(now), price: price, market: nil)
            }
        }
    }

    /// What is inside a repack of a show vendor or of a sponsor: the filler first, the hit last. The tier of the unit
    /// comes from the run of the repack line, so the Odds Engine sets the value. The unit is taken from the run at
    /// once. If the engine cannot make the unit, the old open (`VendorFloor.open`) makes it.
    func openRepack(_ pack: MysteryPack) -> (filler: [CardPrint], fillerSlug: String, hit: OwnedCard) {
        guard let run = repackRun(pack), let draw = takePackUnit(runID: run.id, byPlayer: true),
              let made = makePackContents(run: run, draw: draw, source: pack.name),
              var hit = made.contents.cards.max(by: { $0.market < $1.market }) else { return VendorFloor.open(pack) }
        hit.paid = pack.price
        hit.packOrigin = packOrigin(run)
        guard pack.tier != .slab else { return ([], "", hit) }
        var rng = SplitMix64(seed: SplitMix64.mix(run.seed, UInt64(draw.index), 0xF111E2))
        let sets = pack.tier == .vintage ? ["base-set"] : Balance.modernSets
        let slug = sets.isEmpty ? hit.setSlug : sets[rng.below(sets.count)]
        let commons = SetLibrary.set(slug).prints.filter { ["Common", "Uncommon"].contains($0.rarity) }
        let filler = commons.isEmpty ? [] : (0..<Balance.repackFiller).map { _ in commons[rng.below(commons.count)] }
        return (filler, slug, hit)
    }
}
