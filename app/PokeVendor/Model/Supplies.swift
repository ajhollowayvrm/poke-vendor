import Foundation

// Supplies and store accessories (docs/23-supplies.md).

/// A supply the player uses to pack and protect cards. Each comes in a pack.
enum SupplyItem: String, Codable, CaseIterable, Hashable {
    case pennySleeve, topLoader, teamBag, cardSaver, mailer, magneticCase
    /// Business cards with the business name (Model/BusinessName.swift).
    case businessCard
    /// Holders for a slab (docs/56-card-protection.md).
    case slabSleeve, slabGuard
    /// Boxes for shipped sealed product, price stickers for a show table, and 800-count boxes for bulk
    /// (docs/57-shipping-boxes-table-gear-bulk-boxes.md).
    case smallBox, largeBox, priceSticker, countBox

    var name: String {
        switch self {
        case .pennySleeve: "Penny sleeves"
        case .topLoader: "Top loaders"
        case .teamBag: "Team bags"
        case .cardSaver: "Card savers"
        case .mailer: "Bubble mailers"
        case .magneticCase: "Magnetic one-touch cases"
        case .businessCard: "Business cards"
        case .slabSleeve: "Slab sleeves"
        case .slabGuard: "Slab guards"
        case .smallBox: "Small shipping boxes"
        case .largeBox: "Large shipping boxes"
        case .priceSticker: "Price stickers"
        case .countBox: "800-count boxes"
        }
    }

    /// One piece, for a line of text.
    var single: String {
        switch self {
        case .pennySleeve: "penny sleeve"
        case .topLoader: "top loader"
        case .teamBag: "team bag"
        case .cardSaver: "card saver"
        case .mailer: "bubble mailer"
        case .magneticCase: "magnetic case"
        case .businessCard: "business card"
        case .slabSleeve: "slab sleeve"
        case .slabGuard: "slab guard"
        case .smallBox: "small box"
        case .largeBox: "large box"
        case .priceSticker: "price sticker"
        case .countBox: "800-count box"
        }
    }

    var detail: String {
        switch self {
        case .pennySleeve: "A thin sleeve for every card you ship or put on a table."
        case .topLoader: "A rigid holder for a card you ship or put on a table. A card in one takes less water damage."
        case .teamBag: "A resealable bag for a stack of sleeved cards on a table."
        case .cardSaver: "The holder that a grading company wants. One for each card you send."
        case .mailer: "A padded envelope for each shipped sale."
        case .magneticCase: "A one-touch case. It replaces the top loader for a card that sells for a high price. A card in one takes no water damage, and a buyer sends it back less often."
        case .slabSleeve: "A snug sleeve for a slab. A slab in one comes back from a buyer less often."
        case .slabGuard: "A hard case around a slab. A slab in one comes back from a buyer half as often."
        case .smallBox: "A box with bubble wrap for a shipped booster box or tin. With none in hand, the item ships in a mailer, and more buyers send it back with crushed corners."
        case .largeBox: "A box with bubble wrap for a shipped Elite Trainer Box, a collection box, or a sealed case. With none in hand, the item ships in a mailer, and more buyers send it back with crushed corners."
        case .priceSticker: "A price on each item at a show table. With one for each item, buyers open closer to your price. Without enough, the table has no stickers."
        case .countBox: "Sorts a bulk group into boxes of 800. A shop and the bulk broker pay more for boxed bulk."
        case .businessCard: "One goes to each buyer at a table and into each shipped order. Buyers with your card keep in touch. Name your business in Settings."
        }
    }

    var icon: String {
        switch self {
        case .pennySleeve: "rectangle.portrait"
        case .topLoader: "rectangle.portrait.fill"
        case .teamBag: "bag"
        case .cardSaver: "checkmark.rectangle.portrait"
        case .mailer: "envelope"
        case .magneticCase: "magnet"
        case .businessCard: "person.text.rectangle"
        case .slabSleeve: "square.on.square.dashed"
        case .slabGuard: "shield.lefthalf.filled"
        case .smallBox: "shippingbox"
        case .largeBox: "shippingbox.fill"
        case .priceSticker: "tag"
        case .countBox: "archivebox"
        }
    }

    var packSize: Int { Balance.supplyPackSizes[self] ?? 1 }
    var packPrice: Double { Balance.supplyPackPrices[self] ?? 0 }
    var unitPrice: Double { packPrice / Double(packSize) }
    /// The price of one piece when the player has none and buys it on the spot.
    var rushPrice: Double { unitPrice * Balance.supplyRushFactor }
}

/// Where a supply need comes from.
enum SupplySource: CaseIterable, Hashable {
    case sold, grading, table

    var words: String {
        switch self {
        case .sold: "sold, not shipped"
        case .grading: "grading box"
        case .table: "show table"
        }
    }
}

/// One supply that is short.
struct SupplyShortfall: Identifiable {
    let item: SupplyItem
    let need: Int
    let have: Int
    let sources: [SupplySource: Int]

    var id: SupplyItem { item }
    var missing: Int { need - have }
    var packs: Int { (missing + item.packSize - 1) / item.packSize }
    /// "14 grading box · 7 show table".
    var why: String {
        SupplySource.allCases.compactMap { source in sources[source].map { "\($0) \(source.words)" } }.joined(separator: " ·\u{00A0}")
    }
}

/// A holder on one card (docs/56-card-protection.md). A raw card takes a top loader or a magnetic case. A slab takes a
/// slab sleeve or a slab guard. The holder stays on the card until a grader, a crack, or a sale takes it off.
enum CardHolder: String, Codable, Hashable, CaseIterable {
    case topLoader, magneticCase, slabSleeve, slabGuard

    static let raw: [CardHolder] = [.topLoader, .magneticCase]
    static let slab: [CardHolder] = [.slabSleeve, .slabGuard]

    var forSlab: Bool { Self.slab.contains(self) }
    var supply: SupplyItem {
        switch self {
        case .topLoader: .topLoader
        case .magneticCase: .magneticCase
        case .slabSleeve: .slabSleeve
        case .slabGuard: .slabGuard
        }
    }
    var name: String {
        switch self {
        case .topLoader: "Top loader"
        case .magneticCase: "Magnetic case"
        case .slabSleeve: "Slab sleeve"
        case .slabGuard: "Slab guard"
        }
    }
    var tag: String {
        switch self {
        case .topLoader: "TOP LOADER"
        case .magneticCase: "MAG CASE"
        case .slabSleeve: "SLAB SLEEVE"
        case .slabGuard: "SLAB GUARD"
        }
    }
    var icon: String { supply.icon }
    /// The chance of a "not as described" return for a shipped sale, against a card with no holder.
    var returnFactor: Double {
        switch self {
        case .topLoader: 1
        case .magneticCase: Balance.magneticReturnFactor
        case .slabSleeve: Balance.slabSleeveReturnFactor
        case .slabGuard: Balance.slabGuardReturnFactor
        }
    }
}

/// The protection that the player can put on a card. A sleeve alone, or a sleeve and a holder.
enum ProtectChoice: Hashable, CaseIterable {
    case sleeve, topLoader, magneticCase, slabSleeve, slabGuard

    static let raw: [ProtectChoice] = [.sleeve, .topLoader, .magneticCase]
    static let slab: [ProtectChoice] = [.slabSleeve, .slabGuard]

    var holder: CardHolder? {
        switch self {
        case .sleeve: nil
        case .topLoader: .topLoader
        case .magneticCase: .magneticCase
        case .slabSleeve: .slabSleeve
        case .slabGuard: .slabGuard
        }
    }
    var name: String { holder?.name ?? "Penny sleeve" }
    var icon: String { holder?.icon ?? SupplyItem.pennySleeve.icon }
    /// One piece, at the pack price. A top loader also needs a sleeve on a card that has none.
    var unitCost: Double { holder?.supply.unitPrice ?? SupplyItem.pennySleeve.unitPrice }
}

/// Something the player's store sells to customers.
enum StoreAccessory: String, Codable, CaseIterable, Hashable {
    case sleeves, binder, deckBox, playmat
    /// Card protection for customers (docs/56-card-protection.md).
    case topLoaders, magneticCases, slabGuards, storageBox

    var name: String {
        switch self {
        case .sleeves: "Deck sleeves"
        case .binder: "Binders"
        case .deckBox: "Deck boxes"
        case .playmat: "Playmats"
        case .topLoaders: "Top loader packs"
        case .magneticCases: "Magnetic cases"
        case .slabGuards: "Slab guards"
        case .storageBox: "Card storage boxes"
        }
    }

    var icon: String {
        switch self {
        case .sleeves: "rectangle.stack"
        case .binder: "book.closed"
        case .deckBox: "shippingbox"
        case .playmat: "rectangle.dashed"
        case .topLoaders: "rectangle.portrait.fill"
        case .magneticCases: "magnet"
        case .slabGuards: "shield.lefthalf.filled"
        case .storageBox: "archivebox"
        }
    }

    var retail: Double { Balance.accessoryRetail[self] ?? 0 }
    /// What the distributor charges for one piece.
    var cost: Double { (retail * Balance.accessoryCostShare * 100).rounded() / 100 }
    var caseSize: Int { Balance.accessoryCaseSizes[self] ?? 1 }
    var casePrice: Double { cost * Double(caseSize) }
}

/// What the player holds of each supply, and what is on the accessory shelf of the store.
struct SupplyState: Codable, Hashable {
    /// Pieces in hand, by `SupplyItem.rawValue`.
    var have: [String: Int] = [:]
    /// Pieces on the store shelf, by `StoreAccessory.rawValue`.
    var shelf: [String: Int] = [:]
    /// Everything paid for supplies over the whole run, and the part paid at a rush price.
    var spent = 0.0
    var rushSpent = 0.0
    /// The player ordered accessories at least once. An empty shelf matters only after that.
    var stockedShelf = false
}

extension Balance {
    static let supplyPackSizes: [SupplyItem: Int] = [.pennySleeve: 100, .topLoader: 25, .teamBag: 100, .cardSaver: 50, .mailer: 25,
                                                      .magneticCase: 10, .businessCard: 250, .slabSleeve: 100, .slabGuard: 10,
                                                      .smallBox: 25, .largeBox: 10, .priceSticker: 500, .countBox: 10]
    static let supplyPackPrices: [SupplyItem: Double] = [.pennySleeve: 3.50, .topLoader: 6.00, .teamBag: 5.00, .cardSaver: 14.00,
                                                          .mailer: 13.00, .magneticCase: 18.00, .businessCard: 20.00,
                                                          .slabSleeve: 8.00, .slabGuard: 25.00,
                                                          .smallBox: 20.00, .largeBox: 22.00, .priceSticker: 6.00, .countBox: 9.00]
    /// With no supply in hand, the player buys a piece at once, at this many times the pack price.
    static let supplyRushFactor = 3.0
    /// A single that sells for this much or more ships in a magnetic case, not a top loader.
    static let magneticMinPrice = 100.0
    /// A booked show table uses these when the player sets up. A table at the player's own store does not.
    static let tablePennySleeves = 30
    static let tableTopLoaders = 15
    static let tableTeamBags = 6
    static var tableSupplies: [(SupplyItem, Int)] {
        [(.pennySleeve, tablePennySleeves), (.topLoader, tableTopLoaders), (.teamBag, tableTeamBags)]
    }
    /// Handling wear: a buyer or a trader looks at an unsleeved raw card and does not buy it. Each look has this chance
    /// to take this much off the corners or the edges. No subgrade goes under the floor.
    static let handlingWearChance = 0.03
    static let handlingWearDrop = 0.5
    static let handlingWearFloor = 3.0
    /// Card protection (docs/56-card-protection.md). Water damage skips a card in a top loader at this chance, and
    /// always skips a card in a magnetic case.
    static let topLoaderWaterSkip = 0.5
    /// A holder multiplies the chance of a "not as described" return of a shipped sale by this.
    static let magneticReturnFactor = 0.5
    static let slabSleeveReturnFactor = 0.75
    static let slabGuardReturnFactor = 0.5
    /// Shipping boxes (docs/57). A sealed item of this many carry spaces or more needs a small box, and of the second
    /// number or more, a large box. A sealed case needs a large box. Smaller items ship in a mailer.
    static let smallBoxMinSpace = 3
    static let largeBoxMinSpace = 5
    /// A sealed item that needs a box and ships in a mailer comes back "not as described" at this chance.
    static let unboxedReturnChance = 0.12
    /// Bulk boxes (docs/57): one box holds this many cards. A shop and the bulk broker pay this factor for boxed bulk.
    static let countBoxCards = 800
    static let boxedBulkFactor = 1.15
    /// Price stickers (docs/57): a buyer's opening offer moves this share of the way to the asking price.
    static let stickerOfferPull = 0.35

    static let accessoryRetail: [StoreAccessory: Double] = [.sleeves: 9, .binder: 24, .deckBox: 12, .playmat: 25,
                                                            .topLoaders: 5, .magneticCases: 4, .slabGuards: 5, .storageBox: 6]
    static let accessoryCaseSizes: [StoreAccessory: Int] = [.sleeves: 24, .binder: 6, .deckBox: 12, .playmat: 6,
                                                            .topLoaders: 24, .magneticCases: 25, .slabGuards: 20, .storageBox: 12]
    /// The distributor charges this share of the shelf price.
    static let accessoryCostShare = 0.55
    /// How often each accessory sells, against the others.
    static let accessoryWeights: [StoreAccessory: Double] = [.sleeves: 0.45, .deckBox: 0.25, .binder: 0.15, .playmat: 0.15,
                                                             .topLoaders: 0.30, .magneticCases: 0.20, .slabGuards: 0.08, .storageBox: 0.12]
    /// The share of customers who buy an accessory. A casual customer buys one more often.
    static let accessoryBuyBase = 0.10
    static let accessoryBuyCasual = 0.15
}

@MainActor
extension GameStore {
    func supplyCount(_ item: SupplyItem) -> Int { data.supplies.have[item.rawValue] ?? 0 }
    func shelfCount(_ item: StoreAccessory) -> Int { data.supplies.shelf[item.rawValue] ?? 0 }

    /// One line for the Buy screen: how many shipped sales the stock covers.
    var suppliesSummary: String {
        let shipped = min(supplyCount(.mailer), supplyCount(.pennySleeve), supplyCount(.topLoader))
        return "\(supplyCount(.mailer)) mailers · \(supplyCount(.topLoader)) top loaders · \(shipped) shipped sales covered"
    }

    // MARK: - Buying

    /// A pack's price, with the supply wholesale account.
    func supplyPackPrice(_ item: SupplyItem) -> Double {
        hasUpgrade(.supplyAccount) ? (item.packPrice * Balance.supplyAccountFactor * 100).rounded() / 100 : item.packPrice
    }

    /// Buys packs from the online Supplies storefront. The packs arrive at once.
    func buySupply(_ item: SupplyItem, packs: Int) -> String? {
        let restore = payAsBuyer()
        defer { restore() }
        guard packs > 0 else { return nil }
        let total = supplyPackPrice(item) * Double(packs)
        guard canAfford(total) else { return "You need \(money(total)). You can spend \(money(spendable(from: activeAccount)))." }
        let pieces = item.packSize * packs
        addLedger(-total, .supplies, "\(pieces) \(item.name.lowercased()) · Supplies")
        var s = data.supplies
        s.have[item.rawValue, default: 0] += pieces
        s.spent += total
        data.supplies = s
        log("Bought \(pieces) \(item.name.lowercased()) for \(money(total)).", cash: -total)
        save()
        return nil
    }

    /// A store account buys accessories by the case. They go on the shelf at once.
    func buyAccessories(_ item: StoreAccessory, cases: Int) -> String? {
        guard cases > 0 else { return nil }
        guard storeIsBuilt, let name = data.cardStore?.name else { return "You need an open store to stock accessories." }
        let total = item.casePrice * Double(cases)
        guard bizAfford(total) else { return "You need \(money(total)). The business account has \(money(businessCash))." }
        let pieces = item.caseSize * cases
        bizLedger(-total, .wholesale, "\(pieces) \(item.name.lowercased()) · Distributor")
        var s = data.supplies
        s.shelf[item.rawValue, default: 0] += pieces
        s.stockedShelf = true
        data.supplies = s
        log("Stocked \(pieces) \(item.name.lowercased()) on the shelf of \(name) for \(money(total)).", cash: -total)
        save()
        return nil
    }

    // MARK: - What is missing

    /// What the listed stock would use if all of it sold: each listing on a channel that ships, each listed lot, and each
    /// pre-listing with no buyer. It is exposure, not a need: nothing buys it and no alert reads it.
    var listedNeeds: [SupplyItem: Int] {
        var needs: [SupplyItem: Int] = [:]
        func add(_ uses: [(SupplyItem, Int)]) {
            for (item, count) in uses { needs[item, default: 0] += count }
        }
        // The shipping desk packs an online sale of store stock with the store's own supplies (Model/StorePricing.swift).
        let desk = data.cardStore?.has(.shippingDesk) == true
        func listing(_ status: ItemStatus?, _ online: Listing?) -> Listing? {
            if case .listed(let l) = status { return l.channel.ships ? l : nil }
            guard let online, online.channel.ships else { return nil }
            return desk && (status == .stockroom || Self.isInStore(status)) ? nil : online
        }
        for (cards, slab) in [(data.raw, false), (data.slabs, true)] {
            for card in cards {
                guard let l = listing(card.status, card.onlineListing) else { continue }
                add(shippingSupplies(price: l.price, slab: slab, sealed: false, holder: card.holder))
            }
        }
        for item in data.sealed {
            guard let l = listing(item.status, item.onlineListing) else { continue }
            add(shippingSupplies(price: l.price, slab: false, sealed: true, box: Self.shipBox(for: item)))
        }
        for lot in data.lots where lot.channel.ships {
            add(shippingSupplies(price: lot.price, slab: false, sealed: lot.hasSealed))
        }
        // A pre-listed card is graded, so it ships in a mailer.
        for p in data.preListings where p.soldDay == nil {
            add(shippingSupplies(price: p.price, slab: true, sealed: false))
        }
        return needs
    }

    /// True when a booked show table is not yet set up, today or later.
    private var tableWaits: Bool {
        data.shows.contains { show in
            show.booked && (day...(day + 400)).contains { show.covers($0) && !show.attended.contains($0 - show.startDay) }
        }
    }

    /// Needed now: each supply that is short against what is sold, staged for grading, and booked. The buy button and
    /// the Home alert read this only. It is computed on each call and never stored.
    var supplyShortfall: [SupplyShortfall] {
        var needs: [SupplyItem: [SupplySource: Int]] = [:]
        // A sold pre-listing waits for its card. Each other sale took its supplies when it sold (`completeSaleNow`).
        for p in data.preListings where p.soldDay != nil {
            for (item, count) in shippingSupplies(price: p.price, slab: true, sealed: false) { needs[item, default: [:]][.sold, default: 0] += count }
        }
        // A break slot order takes its supplies when it ships. Before the rip, the hits of a slot are not known.
        var slotUses: [(SupplyItem, Int)] = ordersToShip.filter { $0.breakID != nil }.flatMap { slotOrderSupplies($0.cards) }
        for b in liveBreaks { for _ in 0..<b.soldCount { slotUses += slotOrderSupplies([]) } }
        for (item, count) in slotUses { needs[item, default: [:]][.sold, default: 0] += count }
        // The card savers of a packed box are in already (`packGradingBox`).
        let packed = Set(data.packedBox?.cardIDs ?? [])
        let unpacked = psaBox.filter { !packed.contains($0.id) }.count
        if unpacked > 0 { needs[.cardSaver, default: [:]][.grading] = unpacked }
        if tableWaits {
            for (item, count) in Balance.tableSupplies { needs[item, default: [:]][.table] = count }
        }
        return SupplyItem.allCases.compactMap { item in
            let sources = needs[item] ?? [:]
            let need = sources.values.reduce(0, +)
            let have = supplyCount(item)
            return need > have ? SupplyShortfall(item: item, need: need, have: have, sources: sources) : nil
        }
    }

    /// Listed, if it sells: "42 bubble mailers · 38 top loaders — you have 25 / 12." Nil when nothing listed ships.
    var listedExposure: String? {
        let needs = listedNeeds
        let items = SupplyItem.allCases.filter { (needs[$0] ?? 0) > 0 }
        guard !items.isEmpty else { return nil }
        let uses = items.map { item in
            let n = needs[item] ?? 0
            let plural = item == .smallBox || item == .largeBox ? "es" : "s"
            return "\(n) \(item.single)\(n == 1 ? "" : plural)"
        }
        let have = items.map { "\(supplyCount($0))" }
        return "Listed, if it all sells: \(uses.joined(separator: " ·\u{00A0}")) — you have \(have.joined(separator: " / "))."
    }

    /// The price of the whole packs that cover the shortfall.
    func shortfallCost(_ short: [SupplyShortfall]) -> Double {
        short.reduce(0) { $0 + supplyPackPrice($1.item) * Double($1.packs) }
    }

    /// Buys the shortfall in whole packs, as one purchase. Returns a message when it cannot.
    func buyShortfall() -> String? {
        buy(supplyShortfall)
    }

    /// What is missing to ship `uses` on top of the stock that is listed now.
    func listingShortfall(_ uses: [(SupplyItem, Int)]) -> [SupplyShortfall] {
        var new: [SupplyItem: Int] = [:]
        for (item, count) in uses { new[item, default: 0] += count }
        let listed = listedNeeds
        return SupplyItem.allCases.compactMap { item in
            guard let added = new[item] else { return nil }
            let need = added + (listed[item] ?? 0)
            let have = supplyCount(item)
            return need > have ? SupplyShortfall(item: item, need: need, have: have, sources: [:]) : nil
        }
    }

    /// Buys `short` in whole packs, as one purchase.
    func buy(_ short: [SupplyShortfall]) -> String? {
        let restore = payAsBuyer()
        defer { restore() }
        guard !short.isEmpty else { return nil }
        let total = shortfallCost(short)
        guard canAfford(total) else { return "You need \(money(total)). You can spend \(money(spendable(from: activeAccount)))." }
        let list = short.map { "\($0.packs * $0.item.packSize) \($0.item.name.lowercased())" }.joined(separator: ", ")
        addLedger(-total, .supplies, "\(list) · Supplies")
        var s = data.supplies
        for row in short { s.have[row.item.rawValue, default: 0] += row.packs * row.item.packSize }
        s.spent += total
        data.supplies = s
        log("Bought \(list) for \(money(total)).", cash: -total)
        save()
        return nil
    }

    // MARK: - Using

    /// Takes supplies from the stock. A piece the player does not have costs the rush price, paid now. The player
    /// pays what the cash allows, and the action goes on. Returns the rush cost paid.
    @discardableResult
    func useSupplies(_ needs: [(SupplyItem, Int)], for reason: String) -> Double {
        var s = data.supplies
        var rush = 0.0
        var missing: [String] = []
        for (item, count) in needs where count > 0 {
            let held = s.have[item.rawValue] ?? 0
            let taken = min(held, count)
            s.have[item.rawValue] = held - taken
            let short = count - taken
            if short > 0 {
                rush += item.rushPrice * Double(short)
                missing.append("\(short) \(item.single)\(short == 1 ? "" : "s")")
            }
        }
        guard rush > 0 else {
            data.supplies = s
            return 0
        }
        let due = (rush * 100).rounded() / 100
        // The cash, plus the card's room when a pay mode uses the card (Model/CreditCard.swift).
        let paid = max(0, min(due, (spendable * 100).rounded(.down) / 100))
        s.spent += paid
        s.rushSpent += paid
        data.supplies = s
        if paid > 0 { addLedger(-paid, .supplies, "Rush supplies · \(reason)") }
        let list = missing.joined(separator: ", ")
        if paid >= due {
            log("You had no supplies for \(reason). You bought \(list) at a rush price.", cash: -paid)
        } else {
            log("You had no supplies for \(reason), and not enough cash for \(list). You made do and paid \(money(paid)).", cash: -paid)
        }
        return paid
    }

    /// What one shipped sale uses. A slab or a sealed product needs only a mailer. A raw card that is already in a
    /// top loader or a magnetic case needs only a mailer too: its holder ships with it (docs/56-card-protection.md).
    /// A sealed item in `box` ships in the box, not in a mailer (docs/57).
    func shippingSupplies(price: Double, slab: Bool, sealed: Bool, holder: CardHolder? = nil, box: SupplyItem? = nil) -> [(SupplyItem, Int)] {
        if sealed, let box { return [(box, 1)] }
        if slab || sealed || (holder.map { !$0.forSlab } ?? false) { return [(.mailer, 1)] }
        return [(.mailer, 1), (.pennySleeve, 1), (price >= Balance.magneticMinPrice ? .magneticCase : .topLoader, 1)]
    }

    /// The supplies of one shipped sale, at pack prices.
    func shippingSupplyCost(price: Double, slab: Bool, sealed: Bool) -> Double {
        shippingSupplies(price: price, slab: slab, sealed: sealed).reduce(0) { $0 + $1.0.unitPrice * Double($1.1) }
    }

    @discardableResult
    func useShippingSupplies(name: String, price: Double, slab: Bool, sealed: Bool, holder: CardHolder? = nil,
                             box: SupplyItem? = nil) -> Double {
        useSupplies(shippingSupplies(price: price, slab: slab, sealed: sealed, holder: holder, box: box), for: "shipping \(name)")
    }

    // MARK: - Shipping boxes (docs/57)

    /// The box that a shipped sealed item needs. Nil: a mailer is enough (a pack, a blister, a bundle, a mini tin).
    static func shipBox(for item: SealedItem) -> SupplyItem? {
        if item.isCase { return .largeBox }
        let product = SetLibrary.product(item.productID)
        let space = Balance.sealedSpace(name: product?.name ?? item.name, kind: product?.kind, packs: product?.packs ?? item.packs,
                                        setSlug: product?.homeSlug ?? item.setSlug)
        if space >= Balance.largeBoxMinSpace { return .largeBox }
        if space >= Balance.smallBoxMinSpace { return .smallBox }
        return nil
    }

    /// The box for a sealed sale now. `unboxed`: the item needs a box, the stock has none, and it ships in a mailer.
    /// A box has no rush price: a shop does not sell one on the spot.
    func boxPlan(_ item: SealedItem?) -> (box: SupplyItem?, unboxed: Bool) {
        guard let item, let box = Self.shipBox(for: item) else { return (nil, false) }
        return supplyCount(box) > 0 ? (box, false) : (nil, true)
    }

    // MARK: - Bulk boxes (docs/57)

    /// The 800-count boxes that a bulk group needs.
    static func countBoxesNeeded(_ group: BulkGroup) -> Int {
        (group.cards.count + Balance.countBoxCards - 1) / Balance.countBoxCards
    }

    /// Sorts a bulk group into 800-count boxes. A group that has some boxes takes only the boxes it still needs. A
    /// shortfall buys boxes at the rush price. Returns the boxes used.
    @discardableResult
    func boxBulk(_ id: UUID) -> Int {
        guard let i = data.bulk.firstIndex(where: { $0.id == id }), data.bulk[i].shipOrder == nil else { return 0 }
        let need = Self.countBoxesNeeded(data.bulk[i]) - (data.bulk[i].boxes ?? 0)
        guard need > 0 else { return 0 }
        let count = data.bulk[i].cards.count
        useSupplies([(.countBox, need)], for: "boxing \(count) bulk cards")
        // Find the group again after the purchase, so no index is held across another write to `data`.
        guard let j = data.bulk.firstIndex(where: { $0.id == id }) else { return 0 }
        data.bulk[j].boxes = (data.bulk[j].boxes ?? 0) + need
        log("Sorted \(count) bulk cards into \(need) 800-count box\(need == 1 ? "" : "es").")
        save()
        return need
    }

    /// A grading submission uses one card saver for each card.
    func useGradingSupplies(cards: Int) {
        useSupplies([(.cardSaver, cards)], for: "a grading submission")
    }

    /// A booked show table uses sleeves, top loaders, and team bags.
    func useTableSupplies() {
        useSupplies(Balance.tableSupplies, for: "your show table")
    }

    /// Puts a penny sleeve on each raw card in `ids` that has none, one sleeve for each card. A shortfall buys sleeves at the
    /// rush price, as the other uses do. The sleeve stays on the card. Returns the number of cards sleeved.
    @discardableResult
    func sleeveCards(_ ids: Set<UUID>) -> Int {
        let todo = data.raw.indices.filter { ids.contains(data.raw[$0].id) && !data.raw[$0].isProtected && Self.canProtect(data.raw[$0]) }
        guard !todo.isEmpty else { return 0 }
        useSupplies([(.pennySleeve, todo.count)], for: "sleeving \(todo.count) card\(todo.count == 1 ? "" : "s")")
        for i in todo { data.raw[i].sleeved = true }
        save()
        return todo.count
    }

    // MARK: - Holders (docs/56-card-protection.md)

    /// The player has the card in hand: at home, listed, in the store, on hold, or in the grading box.
    static func canProtect(_ card: OwnedCard) -> Bool {
        guard !card.isMissing else { return false }
        switch card.status {
        case nil, .listed, .inStore, .onHold, .inPsaBox, .inGiveaway, .inGiveawayPile: return true
        default: return false
        }
    }

    /// The cards in `ids` that `choice` would change: a raw card for a raw choice, a slab for a slab choice, in hand,
    /// and not already in that protection.
    func protectTargets(_ ids: Set<UUID>, _ choice: ProtectChoice) -> [OwnedCard] {
        let pool = choice.holder?.forSlab == true ? data.slabs : data.raw
        return pool.filter { card in
            guard ids.contains(card.id), Self.canProtect(card) else { return false }
            guard let holder = choice.holder else { return !card.isProtected }
            return card.holder != holder
        }
    }

    /// What `choice` costs for the cards in `ids`, at pack prices.
    func protectCost(_ ids: Set<UUID>, _ choice: ProtectChoice) -> Double {
        let cards = protectTargets(ids, choice)
        let sleeves = choice == .topLoader ? cards.filter { $0.sleeved != true }.count : 0
        return choice.unitCost * Double(cards.count) + SupplyItem.pennySleeve.unitPrice * Double(sleeves)
    }

    /// Puts `choice` on each card in `ids` that can take it. A top loader also puts a penny sleeve on a card with none.
    /// A card that had another holder gets it off, and that holder goes back to the stock. A shortfall buys pieces at the
    /// rush price, as the other uses do. Returns the number of cards that changed.
    @discardableResult
    func protectCards(_ ids: Set<UUID>, with choice: ProtectChoice) -> Int {
        guard let holder = choice.holder else { return sleeveCards(ids) }
        let todo = Set(protectTargets(ids, choice).map(\.id))
        guard !todo.isEmpty else { return 0 }
        let slab = holder.forSlab
        let cards = slab ? data.slabs : data.raw
        let needSleeves = holder == .topLoader ? cards.filter { todo.contains($0.id) && $0.sleeved != true }.count : 0
        let returned = cards.compactMap { todo.contains($0.id) ? $0.holder : nil }
        let n = todo.count
        useSupplies([(holder.supply, n), (.pennySleeve, needSleeves)],
                    for: "\(n) \(holder.supply.single)\(n == 1 ? "" : "s")")
        var s = data.supplies
        for old in returned { s.have[old.supply.rawValue, default: 0] += 1 }
        data.supplies = s
        if slab {
            for i in data.slabs.indices where todo.contains(data.slabs[i].id) { data.slabs[i].holder = holder }
        } else {
            for i in data.raw.indices where todo.contains(data.raw[i].id) {
                data.raw[i].holder = holder
                if holder == .topLoader { data.raw[i].sleeved = true }
            }
        }
        save()
        return n
    }

    /// Takes the sleeve and the holder off a card that a grader opens or a crack breaks. The holder goes back to the stock.
    /// Call it on a card that is out of `data`, so the stock write does not overlap a write to the card.
    func releaseProtection(_ card: inout OwnedCard) {
        if let old = card.holder {
            var s = data.supplies
            s.have[old.supply.rawValue, default: 0] += 1
            data.supplies = s
        }
        card.holder = nil
        card.sleeved = nil
    }

    /// A buyer handled an unsleeved raw card and gave it back. The card loses `handlingWearDrop` on its corners or its
    /// edges (the subgrades are hidden). Returns the card as it is now, and a summary line. Nil when the card has a sleeve,
    /// is not a raw card, or has both subgrades at the floor.
    func wearCard(_ id: UUID) -> (card: OwnedCard, line: String)? {
        guard case .raw(let i) = itemSlot(id), !data.raw[i].isProtected else { return nil }
        var condition = data.raw[i].condition
        let drop = Balance.handlingWearDrop
        let floor = Balance.handlingWearFloor
        guard let corners = [true, false].shuffled().first(where: { ($0 ? condition.corners : condition.edges) - drop >= floor }) else { return nil }
        let before = condition.wear
        if corners { condition.corners -= drop } else { condition.edges -= drop }
        data.raw[i].condition = condition
        let card = data.raw[i]
        let line = "\(card.print.name) lost condition. " + (condition.wear == before ? "It is still \(before.short), but it is less likely to grade high."
                                                           : "It went from \(before.short) to \(condition.wear.short).")
        return (card, line)
    }

    // MARK: - The store shelf

    /// An open day at the store: customers buy accessories off the shelf. The clerk, or the player at the counter,
    /// covers the day. Returns the sales, for the store's day record, and the report lines.
    func storeAccessoryDay(coverage: Double, storeName: String, casualShare: Double)
        -> (sold: Int, revenue: Double, cogs: Double, lines: [String]) {
        guard coverage > 0 else { return (0, 0, 0, []) }
        let mean = expectedCustomers(day: data.day) * coverage * (Balance.accessoryBuyBase + Balance.accessoryBuyCasual * casualShare)
        let wanted = max(0, Int((mean + Double.random(in: -1...1)).rounded()))
        var s = data.supplies
        var sold: [StoreAccessory: Int] = [:]
        var revenue = 0.0
        var cogs = 0.0
        var empty = false
        for _ in 0..<wanted {
            let options = StoreAccessory.allCases.filter { (s.shelf[$0.rawValue] ?? 0) > 0 }
            guard !options.isEmpty else {
                empty = true
                break
            }
            let weights = options.map { Balance.accessoryWeights[$0] ?? 0.1 }
            var roll = Double.random(in: 0..<weights.reduce(0, +))
            var pick = options[options.count - 1]
            for (item, w) in zip(options, weights) {
                if roll < w {
                    pick = item
                    break
                }
                roll -= w
            }
            s.shelf[pick.rawValue, default: 0] -= 1
            sold[pick, default: 0] += 1
            revenue += pick.retail
            cogs += pick.cost
        }
        data.supplies = s
        var lines: [String] = []
        let count = sold.values.reduce(0, +)
        if count > 0 {
            let parts = StoreAccessory.allCases.compactMap { item in sold[item].map { "\($0) \(item.name.lowercased())" } }
            addLedger(revenue, .sale, "Accessories · \(storeName) · \(parts.joined(separator: ", "))")
            noteSale(revenue)
            collectSalesTax(on: revenue, at: storeName)
            lines.append("\(storeName) sold \(count) accessor\(count == 1 ? "y" : "ies") for \(money(revenue)): \(parts.joined(separator: ", ")).")
        }
        if empty, s.stockedShelf {
            lines.append("Customers asked for accessories at \(storeName), and the shelf was empty.")
        }
        return (count, revenue, cogs, lines)
    }
}
