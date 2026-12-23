import Foundation

// Online mystery products (docs/81-mystery-shop.md). All seller names are made up.

/// One online mystery product.
struct MysteryLine: Identifiable, Hashable {
    enum Kind: String, Codable, Hashable {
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
    }

    let id: String
    let kind: Kind
    let name: String
    let price: Double
    var deliveryDays: Int { kind == .vault ? 0 : price >= 500 ? 5 : 3 }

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
}

/// One row of an odds table: the chance, and the value of the pull as a multiple of the price.
struct PullBand: Hashable {
    let name: String
    let chance: Double
    let low: Double
    let high: Double

    static let published: [PullBand] = [
        PullBand(name: "Floor", chance: 0.60, low: 0.25, high: 0.7),
        PullBand(name: "Solid", chance: 0.28, low: 0.7, high: 1.2),
        PullBand(name: "Big hit", chance: 0.10, low: 1.2, high: 3),
        PullBand(name: "Grail", chance: 0.02, low: 4, high: 10),
    ]

    static func roll(_ bands: [PullBand]) -> PullBand {
        var r = Double.random(in: 0..<1)
        for band in bands {
            if r < band.chance { return band }
            r -= band.chance
        }
        return bands[0]
    }
}

/// What a box holds. A new field must be Optional: the order decodes inside an array.
struct MysteryContents: Codable, Hashable {
    var cards: [OwnedCard] = []
    var sealed: [SealedItem] = []
    var bulk: [CardPrint] = []
    var bulkSlug = ""
    /// Pieces by `SupplyItem.rawValue`.
    var supplies: [String: Int] = [:]
}

struct MysteryOrder: Codable, Identifiable, Hashable {
    var id = UUID()
    let kind: MysteryLine.Kind
    let name: String
    let price: Double
    let arrivalDay: Int
    /// The band that a pull with published odds rolled.
    var band: String?
    /// Rolled at purchase, so a relaunch cannot roll it again.
    var contents: MysteryContents
}

extension Balance {
    /// The share of market that Rip Vault pays to take a pull back.
    static let mysteryBuyback = 0.85
    static let mysteryShipDays = 3
    /// The Anything Box: the chance and the value range (multiple of the price) of each kind of box. Hidden.
    static let anythingBands: [PullBand] = [
        PullBand(name: "Dud", chance: 0.38, low: 0.05, high: 0.3),
        PullBand(name: "Fair", chance: 0.463, low: 0.4, high: 1.1),
        PullBand(name: "Good", chance: 0.13, low: 1.2, high: 3),
        PullBand(name: "Wild", chance: 0.025, low: 3, high: 10),
        PullBand(name: "Legend", chance: 0.002, low: 15, high: 50),
    ]
}

/// Builds the contents of a box near a target value.
@MainActor
private enum MysteryPacker {
    static let sets = Balance.modernSets + Balance.olderSets + Balance.vintageSets

    /// The candidate with the value nearest to the target. The first one within 15% wins at once.
    static func nearest<T>(_ target: Double, tries: Int, _ make: () -> (T, Double)?) -> (T, Double)? {
        var best: (T, Double)?
        for _ in 0..<tries {
            guard let next = make(), next.1 > 0 else { continue }
            if abs(next.1 - target) <= target * 0.15 { return next }
            if best == nil || abs(log(next.1 / target)) < abs(log(best!.1 / target)) { best = next }
        }
        return best
    }

    static func print(near target: Double) -> (CardPrint, String)? {
        nearest(target, tries: 30) {
            guard let slug = sets.randomElement() else { return nil }
            let prints = SetLibrary.set(slug).prints.filter {
                let m = $0.market ?? 0
                return m >= target * 0.8 && m <= target * 1.25
            }
            let pick = prints.randomElement() ?? SetLibrary.set(slug).prints.randomElement()
            return pick.map { (($0, slug), $0.market ?? 0) }
        }?.0
    }

    static func single(near target: Double, day: Int) -> (OwnedCard, Double)? {
        nearest(target, tries: 4) {
            guard let (p, slug) = print(near: target) else { return nil }
            let vintage = Balance.vintageSets.contains(slug)
            let card = OwnedCard(print: p, setSlug: slug, acquired: .now, paid: nil, ripID: nil,
                                 condition: vintage ? .played(p) : .packFresh(p), acquiredDay: day)
            return (card, card.market)
        }
    }

    static func slab(near target: Double, day: Int) -> (OwnedCard, Double)? {
        nearest(target, tries: 24) {
            // A grade lifts the price over raw, so the raw card sits under the target.
            guard let (p, slug) = print(near: max(1, target / Double.random(in: 1...6))) else { return nil }
            let company: GradingCompany = Double.random(in: 0..<1) < 0.7 ? .psa : .cgc
            let grade = SlabGrade(company: company, grade: [7.0, 8, 9, 9, 10].randomElement() ?? 9)
            let card = OwnedCard(print: p, setSlug: slug, acquired: .now, paid: nil, ripID: nil, grade: grade, acquiredDay: day)
            return (card, card.market)
        }
    }

    static func product(near target: Double, in slugs: [String], packsOnly: Bool = false) -> (Product, Double)? {
        var pool = slugs.flatMap { SetLibrary.products(homeSlug: $0) }
        if packsOnly { pool = pool.filter { $0.kind == "Booster pack" && $0.packs == 1 } }
        pool.shuffle()
        var next = pool.makeIterator()
        // The market of a product is slow to compute, so the search stops after 60.
        return nearest(target, tries: min(60, pool.count)) { next.next().map { ($0, $0.market) } }
    }

    static func item(_ p: Product, day: Int, source: String) -> SealedItem {
        SealedItem(setSlug: p.homeSlug, name: p.name, packs: p.packs, paid: 0, acquired: .now, source: source,
                   productID: p.id, acquiredDay: day)
    }
}

@MainActor
extension GameStore {
    var mysteryOrders: [MysteryOrder] { data.mysteryOrders }
    var mysteryReadyCount: Int { data.mysteryOrders.filter { $0.arrivalDay <= data.day }.count }

    /// Buys one box. The contents are rolled now. Nil: the player cannot pay, or nothing could be packed.
    @discardableResult
    func buyMystery(_ line: MysteryLine) -> MysteryOrder? {
        let restore = payAsBuyer()
        defer { restore() }
        guard canAfford(line.price) else { return nil }
        let band = PullBand.roll(line.kind == .anything ? Balance.anythingBands : PullBand.published)
        let target = line.price * Double.random(in: band.low...band.high)
        let contents = packMystery(line, target: target)
        guard !contents.cards.isEmpty || !contents.sealed.isEmpty || !contents.bulk.isEmpty else { return nil }
        addLedger(-line.price, line.kind == .vault ? .singles : .sealed, "\(line.name) · \(line.kind.seller)")
        let order = MysteryOrder(kind: line.kind, name: line.name, price: line.price, arrivalDay: data.day + line.deliveryDays,
                                 band: line.kind == .anything ? nil : band.name, contents: contents)
        data.mysteryOrders.append(order)
        log("Ordered a \(line.name.lowercased()) from \(line.kind.seller) for \(money(line.price)).", cash: -line.price)
        save()
        return order
    }

    private func packMystery(_ line: MysteryLine, target: Double) -> MysteryContents {
        var box = MysteryContents()
        let day = data.day
        let source = line.kind.seller
        var values: (cards: [Double], sealed: [Double]) = ([], [])

        func addCard(_ pick: (OwnedCard, Double)?) {
            guard let pick else { return }
            box.cards.append(pick.0)
            values.cards.append(pick.1)
        }
        func addSealed(_ pick: (Product, Double)?) {
            guard let pick else { return }
            box.sealed.append(MysteryPacker.item(pick.0, day: day, source: source))
            values.sealed.append(pick.1)
        }
        func addPacks(worth total: Double, from slugs: [String]) {
            // A cheap box holds fewer packs: no pack costs almost nothing.
            let count = min(Int.random(in: 3...5), max(1, Int(total / 8)))
            for _ in 0..<count { addSealed(MysteryPacker.product(near: total / Double(count), in: slugs, packsOnly: true)) }
        }

        switch line.id {
        case _ where line.kind == .vault:
            let slab = Bool.random() ? MysteryPacker.slab(near: target, day: day) : nil
            addCard(slab ?? MysteryPacker.single(near: target, day: day))
        case "crate-stack":
            addPacks(worth: target, from: MysteryPacker.sets)
        case "crate-box":
            addSealed(MysteryPacker.product(near: target, in: MysteryPacker.sets))
        case "crate-vintage":
            addSealed(MysteryPacker.product(near: target, in: Balance.vintageSets + Balance.olderSets))
        default:
            let parts = Int.random(in: 1...5)
            let each = target / Double(parts)
            for _ in 0..<parts {
                switch Int.random(in: 0..<10) {
                case 0...2: addCard(MysteryPacker.single(near: each, day: day))
                case 3, 4:
                    // No slab is nearly free, so a small share is a raw card.
                    addCard(each >= 20 ? MysteryPacker.slab(near: each, day: day) : MysteryPacker.single(near: each, day: day))
                case 5, 6: addSealed(MysteryPacker.product(near: each, in: MysteryPacker.sets))
                case 7: addPacks(worth: each, from: MysteryPacker.sets)
                case 8:
                    let item = [SupplyItem.pennySleeve, .topLoader, .teamBag, .cardSaver, .magneticCase].randomElement()!
                    box.supplies[item.rawValue, default: 0] += Int.random(in: 2...40)
                default: break
                }
            }
            // Filler junk. A box with nothing else is a box of bulk.
            if Bool.random() || (box.cards.isEmpty && box.sealed.isEmpty) {
                box.bulkSlug = MysteryPacker.sets.randomElement() ?? "base-set"
                let commons = SetLibrary.set(box.bulkSlug).prints.filter { ["Common", "Uncommon"].contains($0.rarity) }
                box.bulk = (0..<Int.random(in: 5...60)).compactMap { _ in commons.randomElement() }
            }
            // A stranger packed it: some of it can be fake (docs/14-counterfeit-risk.md).
            for i in box.cards.indices {
                box.cards[i].fake = Counterfeit.roll(source: .ebay, sealed: false, slug: box.cards[i].setSlug, market: values.cards[i])
            }
            for i in box.sealed.indices {
                box.sealed[i].fake = Counterfeit.roll(source: .ebay, sealed: true, slug: box.sealed[i].setSlug, market: values.sealed[i])
            }
        }

        // The price splits over the hits by market value. It is their cost basis.
        let total = values.cards.reduce(0, +) + values.sealed.reduce(0, +)
        guard total > 0 else { return box }
        for i in box.cards.indices { box.cards[i].paid = line.price * values.cards[i] / total }
        for i in box.sealed.indices {
            let old = box.sealed[i]
            var item = SealedItem(setSlug: old.setSlug, name: old.name, packs: old.packs, paid: line.price * values.sealed[i] / total,
                                  acquired: old.acquired, source: old.source, productID: old.productID, acquiredDay: day)
            item.fake = old.fake
            box.sealed[i] = item
        }
        return box
    }

    /// What Rip Vault pays for a pull. A buyback takes the card as it is.
    func mysteryBuybackPrice(_ order: MysteryOrder) -> Double {
        let value = order.contents.cards.reduce(0) { $0 + $1.market }
        return (value * Balance.mysteryBuyback * 100).rounded() / 100
    }

    func sellBackMystery(_ id: UUID) {
        guard let i = data.mysteryOrders.firstIndex(where: { $0.id == id && $0.kind == .vault }) else { return }
        let restore = payAsBuyer()
        defer { restore() }
        let order = data.mysteryOrders.remove(at: i)
        let price = mysteryBuybackPrice(order)
        addLedger(price, .sale, "Buyback · \(order.name) · \(order.kind.seller)")
        log("Sold a \(order.name.lowercased()) pull back to \(order.kind.seller) for \(money(price)).", cash: price)
        save()
    }

    /// Moves the box into the Inventory. A vault pull ships to the player. A box that arrived is already here.
    func keepMystery(_ id: UUID) {
        guard let i = data.mysteryOrders.firstIndex(where: { $0.id == id && $0.arrivalDay <= data.day }) else { return }
        let order = data.mysteryOrders.remove(at: i)
        let status: ItemStatus? = order.kind == .vault ? .arriving(daysLeft: Balance.mysteryShipDays, from: order.kind.seller) : nil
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
        log("Opened a \(order.name.lowercased()) from \(order.kind.seller).")
        save()
    }
}
