import Foundation

// Online mystery products (docs/81-mystery-shop.md). All seller names are made up.
// Each line sells the units of a finite print run (Model/PackRun.swift). When a run sells out, the next run opens.

/// One online mystery product.
struct MysteryLine: Identifiable, Hashable {
    enum Kind: String, Codable, Hashable, CaseIterable {
        /// A digital rip with published odds: one hit, a reveal at once, then keep it or sell it back.
        case vault
        /// Sealed product and loose packs with published odds. It ships.
        case crate
        /// It can hold anything. No odds. It ships.
        case anything

        var seller: String {
            switch self {
            case .vault: "Rip Vault"
            case .crate: "Sealed Crate"
            case .anything: "The Anything Box"
            }
        }

        var blurb: String {
            switch self {
            case .vault: "One hit per pack: a card or a slab. See it now. Keep it, or sell it back."
            case .crate: "Sealed product and packs only. The odds are on the label."
            case .anything: "Bulk, slabs, sealed boxes, supplies, junk. It can hold anything. No odds."
            }
        }

        /// The ladder of each run of this seller.
        var ladder: PackLadder { self == .anything ? Balance.anythingLadder : Balance.mysteryLadder }
        /// The units of one run.
        var runSize: Int { self == .anything ? 1000 : 100 }
        /// The share of a run that other buyers take each day.
        var sellRate: Double {
            switch self {
            case .vault: 0.06
            case .crate: 0.04
            case .anything: 0.03
            }
        }
        var disclosure: Disclosure { self == .anything ? .none : .fullOdds }
    }

    let id: String
    let kind: Kind
    let name: String
    let price: Double
    var deliveryDays: Int { kind == .vault ? 0 : price >= 500 ? 5 : 3 }

    /// The items that fill a unit of this line.
    var pool: PoolFilter {
        switch id {
        case _ where kind == .vault: PoolFilter(kinds: [.raw, .slab])
        case "crate-stack": PoolFilter(kinds: [.packs], preferItems: 3, maxItems: 8)
        case "crate-box": PoolFilter(kinds: [.sealed])
        case "crate-vintage": PoolFilter(sets: Balance.vintageSets + Balance.olderSets, kinds: [.sealed, .packs])
        default: PoolFilter(kinds: [.raw, .slab, .sealed, .packs], maxItems: 5)
        }
    }

    static let catalog: [MysteryLine] = [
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
    /// The share of market that Rip Vault pays to take a pull back.
    static let mysteryBuyback = 0.85
    static let mysteryShipDays = 3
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

    /// Opens a run for each line that has no open run. The shop view and each purchase call it, so the day step does
    /// not build the item pool.
    func ensureShopRuns() {
        for line in MysteryLine.catalog where shopRun(line) == nil { openShopRun(line) }
    }

    @discardableResult
    func openShopRun(_ line: MysteryLine) -> Result<PackRun, PackRunError> {
        guard let tiers = line.kind.ladder.tiers(size: line.kind.runSize) else {
            return .failure(.odds(.fractionalCount(size: line.kind.runSize, multiple: line.kind.ladder.multiple)))
        }
        return openPackRun(seller: .shop(line.id), title: line.name, price: line.price, tiers: tiers, size: line.kind.runSize,
                           disclosure: line.kind.disclosure, limited: false, sellRate: line.kind.sellRate, pool: line.pool)
    }

    /// Buys one unit of the open run of a line. The contents are made now and saved at once.
    /// Nil: the player cannot pay, or the pool cannot fill the unit.
    @discardableResult
    func buyMystery(_ line: MysteryLine) -> PackOrder? {
        ensureShopRuns()
        guard let run = shopRun(line) else { return nil }
        let terms = PackPurchase(sellerName: line.kind.seller, category: line.kind == .vault ? .singles : .sealed,
                                 deliveryDays: line.deliveryDays, buyback: line.kind == .vault ? Balance.mysteryBuyback : nil,
                                 shipDays: line.kind == .vault ? Balance.mysteryShipDays : nil)
        let order = buyPackUnit(runID: run.id, terms: terms, extras: line.kind == .anything ? Self.anythingExtras : nil)
        // The last unit of a run opens the next run.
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

    /// What the seller pays for a pull. A buyback takes the card as it is.
    func mysteryBuybackPrice(_ order: PackOrder) -> Double {
        guard let share = order.buyback else { return 0 }
        let value = order.contents.cards.reduce(0) { $0 + $1.market } + order.contents.sealed.reduce(0) { $0 + market(of: $1) }
        return (value * share * 100).rounded() / 100
    }

    func sellBackMystery(_ id: UUID) {
        guard let i = data.creator.orders.firstIndex(where: { $0.id == id && $0.buyback != nil }) else { return }
        let restore = payAsBuyer()
        defer { restore() }
        let order = data.creator.orders.remove(at: i)
        let price = mysteryBuybackPrice(order)
        addLedger(price, .sale, "Buyback · \(order.name) · \(order.sellerName)")
        log("Sold a \(order.name.lowercased()) pull back to \(order.sellerName) for \(money(price)).", cash: price)
        saveNow()
    }

    /// Moves the unit into the Inventory. A pull with ship days ships to the player. A box that arrived is already here.
    func keepMystery(_ id: UUID) {
        guard let i = data.creator.orders.firstIndex(where: { $0.id == id && $0.arrivalDay <= data.day }) else { return }
        let order = data.creator.orders.remove(at: i)
        let status: ItemStatus? = order.shipDays.map { .arriving(daysLeft: $0, from: order.sellerName) }
        for var card in order.contents.cards {
            card.status = status
            card.acquiredDay = data.day
            if card.grade == nil { data.raw.append(card) } else { data.slabs.append(card) }
        }
        for var item in order.contents.sealed {
            item.status = status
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
