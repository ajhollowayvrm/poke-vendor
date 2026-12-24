import Foundation

// The storage unit (docs/37-storage.md). The home holds a set amount of stock. A rented unit holds more, and it is safe
// from home losses. The player must drive to the unit to move items in or out: a visit takes an hour, and then the
// player can move items for the rest of that day. Sealed deliveries can go straight to the unit.

/// The sizes of a rented unit.
enum StorageSize: String, Codable, CaseIterable, Identifiable {
    case small = "5×5"
    case medium = "10×10"
    case large = "10×20"

    var id: String { rawValue }

    /// The spaces the unit holds, in the same spaces as the show tote (docs/29-packing-and-crowds.md).
    var capacity: Int {
        switch self {
        case .small: 60
        case .medium: 240
        case .large: 600
        }
    }

    /// The rent, due on the 1st of each month with the home rent.
    var rent: Double {
        switch self {
        case .small: 70
        case .medium: 160
        case .large: 300
        }
    }
}

/// The player's storage unit.
struct StorageState: Codable, Hashable {
    /// The rented size. Nil: no unit.
    var size: StorageSize?
    /// The day of the last visit. On that day the player can move items in and out.
    var visitDay = -1
    /// Sealed deliveries go to the unit when it has room.
    var deliverHere = false

    init() {}

    /// A save from an older build has no storage state.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        size = try c.decodeIfPresent(StorageSize.self, forKey: .size)
        visitDay = try c.decodeIfPresent(Int.self, forKey: .visitDay) ?? -1
        deliverHere = try c.decodeIfPresent(Bool.self, forKey: .deliverHere) ?? false
    }
}

extension Balance {
    /// The days after an online sale from the unit that the player has to visit and ship it. Later, the buyer cancels.
    static let storageShipDays = 3
    /// The spaces of stock that the home holds, and with the own home upgrade. The warehouse has no limit.
    static let homeSpaces = 150
    static let ownHomeSpaces = 400
    /// A slab and a raw card take a share of a space: a slab box holds 10 slabs, and a box of cards holds 100.
    static let slabSpace = 0.1
    static let rawSpace = 0.01
    /// The clutter fee: each space over the home limit costs this much each night.
    static let clutterFeePerSpace = 1.0
    /// A visit to the unit: the drive and the time to load, in hours.
    static let storageVisitHours = 0.25
    /// The unit's break-in chance each night, and the most sealed items that the thieves take.
    static let storageBreakInChance = 0.0015
    static let storageBreakInMaxItems = 3
    /// A home break-in: the sealed value at home where the risk starts, the chance each night at that value, and the cap.
    static let homeBreakInValue = 15_000.0
    static let homeBreakInChance = 0.002
    static let homeBreakInMax = 0.01
    static let homeBreakInMaxItems = 3
}

@MainActor
extension GameStore {
    // MARK: - Space

    var storageSize: StorageSize? { data.storage.size }

    /// The space of one sealed item: its real size, as at a show.
    func space(of item: SealedItem) -> Int {
        CarryBin.space(ShowItem(id: item.id, kind: .sealed, name: item.name, detail: "Sealed", market: 0, image: nil, condition: nil,
                                graded: false, setSlug: item.setSlug, fake: item.fake, fakeKnown: item.isKnownFake, packs: item.packs,
                                productID: item.productID, isCase: item.isCase, pc: item.pc))
    }

    /// True for an item that takes space at home: in hand, listed, on hold at home, or at home in the PC. Items away (in
    /// transit, at a grader, in the store, in the unit) do not.
    private func atHome(_ status: ItemStatus?) -> Bool {
        guard let status else { return true }
        switch status {
        case .listed, .openedAtShop, .inGiveaway, .inGiveawayPile, .inMysteryPool: return true
        case .onHold(_, _, let stored): return stored != true
        default: return false
        }
    }

    /// True for an item in the storage unit: stored, on hold there, or sold and waiting to ship from there.
    nonisolated static func isStored(_ status: ItemStatus?) -> Bool {
        switch status {
        case .inStorage, .shipFromStorage: return true
        case .onHold(_, _, let stored): return stored == true
        default: return false
        }
    }

    /// The spaces of a set of items: sealed by size, slabs and raw cards by share.
    private func spaces(sealed: [SealedItem], slabs: Int, raw: Int) -> Int {
        let s = sealed.reduce(0) { $0 + space(of: $1) }
        return s + Int((Double(slabs) * Balance.slabSpace + Double(raw) * Balance.rawSpace).rounded(.up))
    }

    var homeSpaceUsed: Int {
        spaces(sealed: data.sealed.filter { atHome($0.status) }, slabs: data.slabs.filter { atHome($0.status) }.count,
               raw: data.raw.filter { atHome($0.status) }.count + data.bulk.reduce(0) { $0 + $1.cards.count })
    }

    /// The home's space limit. Nil: no limit (the warehouse).
    var homeSpaceLimit: Int? {
        if hasUpgrade(.warehouse) { return nil }
        return hasUpgrade(.ownHome) ? Balance.ownHomeSpaces : Balance.homeSpaces
    }

    var homeOverflow: Int { homeSpaceLimit.map { max(0, homeSpaceUsed - $0) } ?? 0 }

    var storageUsed: Int {
        spaces(sealed: data.sealed.filter { Self.isStored($0.status) }, slabs: data.slabs.filter { Self.isStored($0.status) }.count,
               raw: data.raw.filter { Self.isStored($0.status) }.count)
    }

    var storageFree: Int { max(0, (storageSize?.capacity ?? 0) - storageUsed) }

    // MARK: - The unit

    /// Rents a unit, or changes its size. A smaller unit must hold what is in it now.
    @discardableResult
    func rentStorage(_ size: StorageSize) -> Bool {
        guard size != storageSize, storageUsed <= size.capacity else { return false }
        let was = storageSize
        // The first month is paid when the unit is rented. A bigger unit pays the difference now. The rest is due on the 1st.
        let due = max(0, size.rent - (was?.rent ?? 0))
        guard canAfford(due) else { return false }
        if due > 0 { addLedger(-due, .businessCosts, "Storage unit · \(size.rawValue)") }
        data.storage.size = size
        log(was == nil ? "Rented a \(size.rawValue) storage unit for \(money(size.rent)) a month. Rent is due on the 1st."
                       : "Moved to a \(size.rawValue) storage unit for \(money(size.rent)) a month.")
        save()
        return true
    }

    /// Ends the rental. The unit must be empty.
    @discardableResult
    func endStorage() -> Bool {
        guard storageSize != nil, storageUsed == 0, !hasItemsInStorage else { return false }
        data.storage.size = nil
        data.storage.deliverHere = false
        log("Ended the storage unit rental.")
        save()
        return true
    }

    var hasItemsInStorage: Bool {
        data.sealed.contains { Self.isStored($0.status) } || data.raw.contains { Self.isStored($0.status) }
            || data.slabs.contains { Self.isStored($0.status) }
    }

    var atStorageToday: Bool { storageSize != nil && data.storage.visitDay == data.day }

    /// Why the player cannot visit now, or nil.
    var visitBlock: String? {
        if storageSize == nil { return "Rent a unit first." }
        if atStorageToday { return nil }
        if slot(for: Balance.storageVisitHours, at: .storage) == nil { return "There is no time left today." }
        return nil
    }

    /// Drives to the unit. For the rest of the day the player can move items in and out.
    @discardableResult
    func visitStorage() -> Bool {
        guard storageSize != nil, !atStorageToday, spendHours(Balance.storageVisitHours, at: .storage) else { return false }
        data.storage.visitDay = data.day
        log("Went to the storage unit (\(Int(Balance.storageVisitHours * 60)) min there).")
        shipStoredOrders()
        save()
        return true
    }

    /// A runner goes to the unit for the player (Model/StaffRunner.swift).
    func runnerStorageVisit() {
        data.storage.visitDay = data.day
        shipStoredOrders()
    }

    /// The orders that sold from the unit and wait for a visit to ship.
    var ordersWaitingInUnit: Int {
        func sold(_ status: ItemStatus?) -> Bool {
            if case .shipFromStorage = status { return true }
            return false
        }
        return data.sealed.filter { sold($0.status) }.count + data.raw.filter { sold($0.status) }.count
            + data.slabs.filter { sold($0.status) }.count
    }

    /// Drives to the unit and ships every order that waits there (the "Drive and ship now" button). Returns how many
    /// orders shipped. A visit that cannot start ships nothing.
    @discardableResult
    func driveAndShip() -> Int {
        let waiting = ordersWaitingInUnit
        return visitStorage() ? waiting : 0
    }

    /// A visit ships every order that sold from the unit. The items leave the inventory.
    private func shipStoredOrders() {
        func sold(_ status: ItemStatus?) -> Bool {
            if case .shipFromStorage = status { return true }
            return false
        }
        let count = ordersWaitingInUnit
        guard count > 0 else { return }
        data.sealed.removeAll { sold($0.status) }
        data.raw.removeAll { sold($0.status) }
        data.slabs.removeAll { sold($0.status) }
        log("Shipped \(count) order\(count == 1 ? "" : "s") from the storage unit.")
    }

    func setDeliverToStorage(_ on: Bool) {
        data.storage.deliverHere = on && storageSize != nil
        save()
    }

    /// The status of an item that goes into the unit: stored, or still on hold there. Nil: it cannot go in (it has
    /// another status).
    private func storedStatus(_ status: ItemStatus?) -> ItemStatus? {
        guard let status else { return .inStorage }
        if case .onHold(let since, let market, let stored) = status, stored != true { return .onHold(since: since, market: market, stored: true) }
        return nil
    }

    /// The status of an item that comes home from the unit. A stored item with an online listing comes home listed.
    private func homeStatus(_ status: ItemStatus?, listing: Listing?) -> ItemStatus? {
        if case .onHold(let since, let market, let stored) = status, stored == true { return .onHold(since: since, market: market) }
        return listing.map { .listed($0) }
    }

    /// Moves items from home into the unit: free items, and items on hold. It needs a visit today, and room. Returns
    /// the number moved.
    @discardableResult
    func moveToStorage(_ ids: Set<UUID>) -> Int {
        guard atStorageToday else { return 0 }
        var moved = 0
        var free = storageFree
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) && !data.sealed[i].inCollection {
            guard let next = storedStatus(data.sealed[i].status) else { continue }
            let need = space(of: data.sealed[i])
            guard need <= free else { continue }
            data.sealed[i].status = next
            free -= need
            moved += 1
        }
        // Cards take a share of a space. Count them against the room once at the end.
        let cards = (data.slabs + data.raw).filter { ids.contains($0.id) && storedStatus($0.status) != nil }
        let cardSpace = Int((Double(cards.filter { $0.grade != nil }.count) * Balance.slabSpace
                             + Double(cards.filter { $0.grade == nil }.count) * Balance.rawSpace).rounded(.up))
        if !cards.isEmpty, cardSpace <= free {
            for i in data.slabs.indices where ids.contains(data.slabs[i].id) {
                if let next = storedStatus(data.slabs[i].status) { data.slabs[i].status = next }
            }
            for i in data.raw.indices where ids.contains(data.raw[i].id) {
                if let next = storedStatus(data.raw[i].status) { data.raw[i].status = next }
            }
            moved += cards.count
        }
        if moved > 0 { log("Moved \(moved) item\(moved == 1 ? "" : "s") into the storage unit.") }
        save()
        return moved
    }

    /// Takes items from the unit home. It needs a visit today. Returns the number taken.
    @discardableResult
    func takeFromStorage(_ ids: Set<UUID>) -> Int {
        guard atStorageToday else { return 0 }
        var taken = 0
        // A sold order ships from the unit: it does not come home.
        func canTake(_ status: ItemStatus?) -> Bool {
            if case .shipFromStorage = status { return false }
            return Self.isStored(status)
        }
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) && canTake(data.sealed[i].status) {
            data.sealed[i].status = homeStatus(data.sealed[i].status, listing: data.sealed[i].onlineListing)
            data.sealed[i].onlineListing = nil
            taken += 1
        }
        for i in data.slabs.indices where ids.contains(data.slabs[i].id) && canTake(data.slabs[i].status) {
            data.slabs[i].status = homeStatus(data.slabs[i].status, listing: data.slabs[i].onlineListing)
            data.slabs[i].onlineListing = nil
            taken += 1
        }
        for i in data.raw.indices where ids.contains(data.raw[i].id) && canTake(data.raw[i].status) {
            data.raw[i].status = homeStatus(data.raw[i].status, listing: data.raw[i].onlineListing)
            data.raw[i].onlineListing = nil
            taken += 1
        }
        if taken > 0 { log("Took \(taken) item\(taken == 1 ? "" : "s") home from the storage unit.") }
        save()
        return taken
    }

    /// A sealed delivery that arrives today: to the unit when the player chose that and it has room, or home.
    /// `free` is the room left tonight. Each delivery that goes in uses it up.
    func deliveryStatus(for item: SealedItem, free: inout Int) -> ItemStatus? {
        let need = space(of: item)
        guard data.storage.deliverHere, storageSize != nil, need <= free else { return nil }
        free -= need
        return .inStorage
    }

    // MARK: - A stop at the unit on the way to a show

    /// The items in the unit that can go to a show: stored, with no online listing. A hold or a sold order stays.
    var storageLoanable: (cards: [OwnedCard], sealed: [SealedItem]) {
        guard storageSize != nil else { return ([], []) }
        return ((data.raw + data.slabs).filter { $0.status == .inStorage && $0.onlineListing == nil && !$0.isMissing },
                data.sealed.filter { $0.status == .inStorage && $0.onlineListing == nil && !$0.isMissing })
    }

    /// The stop at the unit on the way to a show: the items come out and go with the player. Unsold, they go home.
    /// The show session moves its own clock by `minutes`. A stop counts as the day's visit, so sold orders ship too.
    func takeOutForShow(_ ids: Set<UUID>, minutes: Double) {
        var count = 0
        for i in data.raw.indices where ids.contains(data.raw[i].id) && data.raw[i].status == .inStorage { data.raw[i].status = nil; count += 1 }
        for i in data.slabs.indices where ids.contains(data.slabs[i].id) && data.slabs[i].status == .inStorage { data.slabs[i].status = nil; count += 1 }
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) && data.sealed[i].status == .inStorage { data.sealed[i].status = nil; count += 1 }
        guard count > 0 else { return }
        data.storage.visitDay = data.day
        shipStoredOrders()
        log("Stopped at the storage unit on the way (\(Int(minutes)) min) and took \(count) item\(count == 1 ? "" : "s") to the show.")
        save()
    }

    // MARK: - Online listings from the unit

    nonisolated static func isSoldFromStorage(_ status: ItemStatus?) -> Bool {
        if case .shipFromStorage = status { return true }
        return false
    }

    /// The money that a sale from the unit booked: the price less the fees, the shipping, and the insurance. A cancel
    /// pays it back.
    private func storedRefund(_ listing: Listing, price: Double, sealed: Bool) -> Double {
        let costs = saleCosts(price: price, channel: listing.channel, sealed: sealed, insured: listing.insured)
        return ((price + costs.shippingPaid - costs.fees - costs.shipping - costs.insurance) * 100).rounded() / 100
    }

    /// End Day: the online listing of a card in the unit. A sale books now, and the card waits in the unit for the
    /// next visit to ship it. Returns the report line.
    func advanceStoredListing(_ card: inout OwnedCard) -> String? {
        guard card.status == .inStorage, !card.isMissing, let listing = card.onlineListing else { return nil }
        let name = card.print.name + (card.grade.map { " " + $0.label } ?? "")
        if let sale = rollSale(listing, card: card) {
            let line = completeSale(name: name, listing: listing, price: sale, sealed: false, paid: card.paid, fake: card.fake,
                                    known: card.isKnownFake, card: card, slab: card.grade != nil, overstated: card.overstates(listing))
            let due = data.day + Balance.storageShipDays
            card.onlineListing = nil
            card.status = .shipFromStorage(due: due, refund: storedRefund(listing, price: sale, sealed: false), channel: listing.channel)
            return line + " It is in your storage unit: visit by day \(due + 1) to ship it."
        }
        if listingExpired(listing) {
            card.onlineListing = nil
            return "Your \(listing.channel.rawValue) listing for \(name) ended with no sale. It stays in the storage unit."
        }
        return nil
    }

    /// The same for a sealed item in the unit.
    func advanceStoredListing(_ item: inout SealedItem) -> String? {
        guard item.status == .inStorage, !item.isMissing, let listing = item.onlineListing else { return nil }
        if let sale = rollSale(listing, market: realMarket(of: item), sealed: true, name: item.name) {
            let line = completeSale(name: item.name, listing: listing, price: sale, sealed: true, paid: item.paid, fake: item.fake,
                                    known: item.isKnownFake, sealedItem: item)
            let due = data.day + Balance.storageShipDays
            item.onlineListing = nil
            item.status = .shipFromStorage(due: due, refund: storedRefund(listing, price: sale, sealed: true), channel: listing.channel)
            return line + " It is in your storage unit: visit by day \(due + 1) to ship it."
        }
        if listingExpired(listing) {
            item.onlineListing = nil
            return "Your \(listing.channel.rawValue) listing for \(item.name) ended with no sale. It stays in the storage unit."
        }
        return nil
    }

    /// End Day: a sold order that the player did not ship in time. The buyer cancels, the player pays the money back,
    /// and the seller rating takes a hit. The item stays in the unit. Returns the new status and the report line.
    func lateStoredOrder(_ status: ItemStatus?, name: String) -> (status: ItemStatus, line: String)? {
        guard case .shipFromStorage(let due, let refund, let channel) = status, data.day > due else { return nil }
        addLedger(-refund, .refund, "Refund · not shipped · \(name)")
        noteSellerProblem(channel)
        return (.inStorage, "You did not ship the \(name) from your storage unit in time. The buyer cancelled, and \(channel.rawValue) took back \(money(refund)). Your seller rating took a hit.")
    }

    // MARK: - End Day

    /// The clutter fee, a break-in at the unit, and a break-in at home. Returns the lines for the report.
    func storageEndDay() -> [String] {
        var lines: [String] = []
        let over = homeOverflow
        if over > 0 {
            let fee = Double(over) * Balance.clutterFeePerSpace
            addLedger(-fee, .businessCosts, "Clutter fee · \(over) spaces over")
            lines.append("Your home is \(over) space\(over == 1 ? "" : "s") over its limit. Boxes in the hall and the car cost \(money(fee)). Rent a storage unit, or sell some stock.")
        }
        if let line = storageBreakIn() { lines.append(line) }
        if let line = homeBreakIn() { lines.append(line) }
        return lines
    }

    private func storageBreakIn() -> String? {
        // A sold order waits to ship in a marked box. The thieves leave it.
        let stored = data.sealed.filter { Self.isStored($0.status) && !Self.isSoldFromStorage($0.status) }
        guard !stored.isEmpty, Double.random(in: 0..<1) < Balance.storageBreakInChance else { return nil }
        let taken = Set(stored.shuffled().prefix(Int.random(in: 1...Balance.storageBreakInMaxItems)).map(\.id))
        return loseItems(taken, event: "Someone cut the lock on your storage unit and took")
    }

    /// The more sealed value at home, the more a break-in is worth to a thief.
    private func homeBreakIn() -> String? {
        let home = data.sealed.filter { Self.freeOrOnHold($0.status) && !$0.inCollection }
        let value = home.reduce(0) { $0 + realMarket(of: $1) }
        guard value >= Balance.homeBreakInValue else { return nil }
        let chance = min(Balance.homeBreakInMax, Balance.homeBreakInChance * value / Balance.homeBreakInValue)
        guard Double.random(in: 0..<1) < chance else { return nil }
        let taken = Set(home.sorted { realMarket(of: $0) > realMarket(of: $1) }.prefix(8).shuffled()
            .prefix(Int.random(in: 1...Balance.homeBreakInMaxItems)).map(\.id))
        return loseItems(taken, event: "Someone broke into your home and took")
    }
}

@MainActor
extension GameStore {
    /// The home space and the storage unit in one line, for the Storage row. `over`: more items than the home holds.
    var storageSummary: (text: String, over: Bool) {
        let used = homeSpaceUsed
        let home = homeSpaceLimit.map { "home \(used)/\($0)" } ?? "home \(used)"
        let over = homeSpaceLimit.map { used > $0 } ?? false
        guard let size = storageSize else { return (home, over) }
        return ("\(home) · unit \(storageUsed)/\(size.capacity)", over)
    }
}
