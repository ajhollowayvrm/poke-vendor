import Foundation

// Online mystery products (docs/81-mystery-shop.md). All seller names are made up.
// Each line sells the units of a finite print run (Model/PackRun.swift). Each run is a numbered edition. When an edition
// closes, the next edition opens (Model/PackEditions.swift).

/// One online mystery product.
struct MysteryLine: Identifiable, Hashable {
    enum Kind: String, Codable, Hashable, CaseIterable {
        /// A mystery pack with published odds. It ships sealed.
        case vault
        /// One random booster pack in a mystery bag, with published odds.
        case oneShot
        /// Sealed product and loose packs with published odds. It ships.
        case crate
        /// It can hold anything. No odds. It ships.
        case anything
        /// A bag of 5 sealed booster packs with a published floor and ceiling. Modern to XY.
        case bank
        /// The same bag at a high price, with packs of any era.
        case bankReserve
        /// 3 new booster packs and 1 bonus pack. The color of the bonus pack is the tier.
        case bonus

        var seller: String {
            switch self {
            case .vault: "Rip Vault"
            case .oneShot: "Pack Roulette"
            case .crate: "Sealed Crate"
            case .anything: "The Anything Box"
            case .bank: "Loot Bank"
            case .bankReserve: "Loot Bank Reserve"
            case .bonus: "Bonus Break"
            }
        }

        var blurb: String {
            switch self {
            case .vault: "Cards, slabs, booster packs, or sealed product. It ships sealed. No returns."
            case .oneShot: "One random booster pack in a mystery bag. It can be from any era."
            case .crate: "Sealed product and packs only. The odds are on the label."
            case .anything: "Bulk, slabs, sealed boxes, supplies, junk. It can hold anything. No odds."
            case .bank: "5 sealed booster packs, XY to Mega Evolution. The bag is worth $50 to $750."
            case .bankReserve: "5 sealed booster packs from any era. The bag is worth $1,400 to $6,000."
            case .bonus: "3 new booster packs and 1 bonus pack. Green is Sword & Shield. Red is XY or Sun & Moon. Silver is Black & White. Gold is WOTC, Diamond & Pearl, Platinum, or HeartGold & SoulSilver."
            }
        }

        /// The ladder of each run of this seller.
        var ladder: PackLadder {
            switch self {
            case .anything: Balance.anythingLadder
            case .oneShot: Balance.oneShotLadder
            case .vault, .crate: Balance.mysteryLadder
            case .bank: Balance.bankLadder
            case .bankReserve: Balance.bankReserveLadder
            case .bonus: Balance.bonusLadder
            }
        }
        /// The units of one run.
        var runSize: Int { self == .anything ? 1000 : 100 }
        /// The share of a run that other buyers take each day.
        var sellRate: Double {
            switch self {
            case .vault: 0.06
            case .oneShot: 0.05
            case .crate, .bank, .bonus: 0.04
            case .anything, .bankReserve: 0.03
            }
        }
        /// The unit is a fixed set of booster packs. Its edition has no chase board, because the packs come as a set.
        var isPackSet: Bool { self == .bank || self == .bankReserve || self == .bonus }

        var disclosure: Disclosure { self == .anything ? .none : .fullOdds }
        /// Each run is a numbered edition (Model/PackEditions.swift). Nil: no editions.
        var editions: EditionTerms? { .shop }
    }

    let id: String
    let kind: Kind
    let name: String
    let price: Double
    var deliveryDays: Int { price >= 500 ? 5 : 3 }

    /// The items that fill a unit of this line.
    var pool: PoolFilter {
        switch id {
        case _ where kind == .vault: PoolFilter(kinds: [.raw, .slab, .packs, .sealed], maxItems: 5)
        case _ where kind == .oneShot: PoolFilter(kinds: [.packs], maxItems: 1)
        case _ where kind == .bank:
            PoolFilter(eras: ["xy", "sun-moon", "sword-shield", "scarlet-violet", "mega-evolution"], kinds: [.packs],
                       maxItems: Balance.bagPacks, minItems: Balance.bagPacks)
        case _ where kind == .bankReserve: PoolFilter(kinds: [.packs], maxItems: Balance.bagPacks, minItems: Balance.bagPacks)
        case _ where kind == .bonus: PoolFilter(kinds: [.packs], maxItems: Balance.bonusBasePacks + 1, minItems: Balance.bonusBasePacks + 1)
        case "crate-stack": PoolFilter(kinds: [.packs], preferItems: 3, maxItems: 8)
        case "crate-box": PoolFilter(kinds: [.sealed])
        case "crate-vintage": PoolFilter(sets: Balance.vintageSets + Balance.olderSets, kinds: [.sealed, .packs], maxItems: 6)
        default: PoolFilter(kinds: [.raw, .slab, .sealed, .packs], maxItems: 5)
        }
    }

    static let catalog: [MysteryLine] = [
        MysteryLine(id: "one-shot", kind: .oneShot, name: "One Shot", price: 20),
        MysteryLine(id: "bonus-pack", kind: .bonus, name: "Mystery pack", price: 130),
        MysteryLine(id: "bank-gold", kind: .bank, name: "Gold bank bag", price: 100),
        MysteryLine(id: "bank-reserve", kind: .bankReserve, name: "Reserve bank bag", price: 2400),
        MysteryLine(id: "vault-bronze", kind: .vault, name: "Bronze pack", price: 15),
        MysteryLine(id: "vault-silver", kind: .vault, name: "Silver pack", price: 40),
        MysteryLine(id: "vault-gold", kind: .vault, name: "Gold pack", price: 100),
        MysteryLine(id: "vault-platinum", kind: .vault, name: "Platinum pack", price: 300),
        MysteryLine(id: "vault-diamond", kind: .vault, name: "Diamond pack", price: 1000),
        MysteryLine(id: "crate-stack", kind: .crate, name: "Pack stack", price: 30),
        MysteryLine(id: "crate-box", kind: .crate, name: "Box crate", price: 150),
        MysteryLine(id: "crate-vintage", kind: .crate, name: "Vintage vault", price: 900),
        MysteryLine(id: "any-small", kind: .anything, name: "Small box", price: 20),
        MysteryLine(id: "any-medium", kind: .anything, name: "Medium box", price: 75),
        MysteryLine(id: "any-huge", kind: .anything, name: "Huge box", price: 300),
    ]

    static func line(_ id: String) -> MysteryLine? { catalog.first { $0.id == id } }
}

extension Balance {
    /// The share of units that the fill tries to make with 2 or 3 items.
    static let mysteryMultiChance = 0.35
    static let bagPacks = 5
    static let bonusBasePacks = 3
    /// The eras of the new packs of a Bonus Break pack.
    static let bonusBaseEras = ["scarlet-violet", "mega-evolution"]
    /// The eras of the bonus pack, by tier ID.
    static let bonusEras: [String: [String]] = [
        "green": ["sword-shield"], "red": ["xy", "sun-moon"], "silver": ["black-white"],
        "gold": ["wizards-of-the-coast", "diamond-pearl-platinum", "heartgold-soulsilver"],
    ]
    /// A $100 bag is worth $50 to $750. The EV is 0.90 of the price.
    static let bankLadder = PackLadder(id: "bank", name: "Bank bag", multiple: 100, rows: [
        .init(id: "floor", name: "Floor", per: 62, low: 0.5, high: 0.77),
        .init(id: "solid", name: "Solid", per: 28, low: 0.75, high: 1.1),
        .init(id: "big", name: "Big hit", per: 8, low: 1.1, high: 2.6),
        .init(id: "grail", name: "Grail", per: 2, low: 2.5, high: 7.5),
    ])
    /// A $2,400 bag is worth $1,400 to $6,000. The EV is 0.90 of the price.
    static let bankReserveLadder = PackLadder(id: "bankreserve", name: "Reserve bag", multiple: 100, rows: [
        .init(id: "floor", name: "Floor", per: 55, low: 1400.0 / 2400, high: 0.82),
        .init(id: "solid", name: "Solid", per: 30, low: 0.85, high: 1.1),
        .init(id: "big", name: "Big hit", per: 12, low: 1.1, high: 1.6),
        .init(id: "grail", name: "Grail", per: 3, low: 1.6, high: 2.5),
    ])
    /// Green, Red 1:5, Silver 1:10, Gold 1:25. The bands are the value of all 4 packs, as multiples of the price.
    static let bonusLadder = PackLadder(id: "bonus", name: "Bonus Break", multiple: 100, rows: [
        .init(id: "green", name: "Green", per: 66, low: 24.0 / 130, high: 63.0 / 130),
        .init(id: "red", name: "Red", per: 20, low: 80.0 / 130, high: 180.0 / 130),
        .init(id: "silver", name: "Silver", per: 10, low: 220.0 / 130, high: 480.0 / 130),
        .init(id: "gold", name: "Gold", per: 4, low: 430.0 / 130, high: 930.0 / 130),
    ])
    /// One booster pack in a mystery bag. 69%, 25%, 5%, and 1% of each run.
    static let oneShotLadder = PackLadder(id: "oneshot", name: "One Shot", multiple: 100, rows: [
        .init(id: "common", name: "Common", per: 69, low: 0.2, high: 0.6),
        .init(id: "rare", name: "Rare", per: 25, low: 0.6, high: 1.5),
        .init(id: "epic", name: "Epic", per: 5, low: 1.5, high: 5),
        .init(id: "legendary", name: "Legendary", per: 1, low: 6, high: 34),
    ])
    /// Rip Vault and Sealed Crate: 60%, 28%, 10%, and 2% of each run. The EV is 0.90 of the price.
    static let mysteryLadder = PackLadder(id: "shop", name: "Shop", multiple: 50, rows: [
        .init(id: "floor", name: "Floor", per: 30, low: 0.25, high: 0.7),
        .init(id: "solid", name: "Solid", per: 14, low: 0.7, high: 1.2),
        .init(id: "big", name: "Big hit", per: 5, low: 1.2, high: 3),
        .init(id: "grail", name: "Grail", per: 1, low: 4, high: 10),
    ])
    /// The Anything Box: the units and the value band (multiple of the price) of each kind of box. Hidden.
    static let anythingLadder = PackLadder(id: "anything", name: "Anything", multiple: 1000, rows: [
        .init(id: "dud", name: "Dud", per: 380, low: 0.05, high: 0.3),
        .init(id: "fair", name: "Fair", per: 463, low: 0.4, high: 1.1),
        .init(id: "good", name: "Good", per: 130, low: 1.2, high: 3),
        .init(id: "wild", name: "Wild", per: 25, low: 3, high: 10),
        .init(id: "legend", name: "Legend", per: 2, low: 15, high: 50),
    ])
}

@MainActor
extension GameStore {
    /// The units of the mystery shop that the player has not opened yet.
    var mysteryOrders: [PackOrder] {
        data.creator.orders.filter { if case .shop = $0.seller { return true }; return false }
    }
    var mysteryReadyCount: Int { mysteryOrders.filter { $0.arrivalDay <= data.day }.count }

    /// The open run of a line. Nil until `ensureShopRuns` opens it.
    func shopRun(_ line: MysteryLine) -> PackRun? { openPackRun(of: .shop(line.id)) }

    /// Opens the next edition of each line that has no open run, and makes the item lists of a run that has none. The
    /// shop view and each purchase call it. End Day opens the editions of the lines that the player bought from
    /// (`editionsEndDay`).
    func ensureShopRuns() {
        for line in MysteryLine.catalog {
            if let run = shopRun(line) { ensureEditionItems(run.id) } else { openEdition(.shop(line.id)) }
        }
    }

    /// Buys one unit of the open run of a line. The contents are made now and saved at once.
    /// Nil: the player cannot pay, or the pool cannot fill the unit.
    @discardableResult
    func buyMystery(_ line: MysteryLine) -> PackOrder? {
        ensureShopRuns()
        guard let run = shopRun(line) else { return nil }
        let terms = PackPurchase(sellerName: line.kind.seller, category: line.kind == .vault ? .singles : .sealed,
                                 deliveryDays: line.deliveryDays)
        let order = buyPackUnit(runID: run.id, terms: terms, extras: line.kind == .anything ? Self.anythingExtras : nil)
        // The last unit of an edition opens the next edition.
        ensureShopRuns()
        return order
    }

    /// The Anything Box: supplies and bulk that do not count for the value, and a fake roll on each item.
    private static let anythingExtras: (inout MysteryContents, inout SplitMix64) -> Void = { box, rng in
        if rng.chance(0.25) {
            let items = [SupplyItem.pennySleeve, .topLoader, .teamBag, .cardSaver, .magneticCase]
            box.supplies[items[rng.below(items.count)].rawValue, default: 0] += 2 + rng.below(39)
        }
        // Filler junk.
        if rng.chance(0.5) {
            let sets = Balance.showSets
            box.bulkSlug = sets.isEmpty ? "base-set" : sets[rng.below(sets.count)]
            let commons = SetLibrary.set(box.bulkSlug).prints.filter { ["Common", "Uncommon"].contains($0.rarity) }
            if !commons.isEmpty { box.bulk = (0..<(5 + rng.below(56))).map { _ in commons[rng.below(commons.count)] } }
        }
        // A stranger packed it: some of it can be fake (docs/14-counterfeit-risk.md).
        for i in box.cards.indices {
            box.cards[i].fake = Counterfeit.roll(source: .ebay, sealed: false, slug: box.cards[i].setSlug, market: box.cards[i].market)
        }
        for i in box.sealed.indices {
            let market = SetLibrary.product(box.sealed[i].productID, in: box.sealed[i].setSlug)?.market ?? 0
            box.sealed[i].fake = Counterfeit.roll(source: .ebay, sealed: true, slug: box.sealed[i].setSlug, market: market)
        }
    }

    /// Moves the unit into the Inventory. The unit arrived, so the items are here already.
    func keepMystery(_ id: UUID) {
        guard let i = data.creator.orders.firstIndex(where: { $0.id == id && $0.arrivalDay <= data.day }) else { return }
        let order = data.creator.orders.remove(at: i)
        for var card in order.contents.cards {
            card.acquiredDay = data.day
            if card.grade == nil { data.raw.append(card) } else { data.slabs.append(card) }
        }
        for var item in order.contents.sealed {
            item.acquiredDay = data.day
            data.sealed.append(item)
        }
        if !order.contents.bulk.isEmpty {
            data.bulk.append(BulkGroup(ripID: UUID(), setSlug: order.contents.bulkSlug, date: .now, cards: order.contents.bulk,
                                       day: data.day, pulled: false))
        }
        for (key, count) in order.contents.supplies { data.supplies.have[key, default: 0] += count }
        log("Opened a \(order.name.lowercased()) from \(order.sellerName).")
        saveNow()
    }
}
