import Foundation

// The back room as a stockroom (docs/64-store-back-room-and-upgrades.md, part 1). It holds the store's cases and back
// stock, and the player's own items, by space: the same spaces as the storage unit. Four tiers grow it. A day at the
// store (the counter, a visit, or being there) moves the player's items in and out.

extension Balance {
    /// The spaces of the back room tiers: the back room, the shelving, the racking, and the annex.
    static let backRoomSpaces = [120, 300, 600, 1_200]
    /// The annex adds this share of the lease rent.
    static let annexRentStep = 0.10
    /// A stop at the store for the back room: the drive and the loading, in hours.
    static let backRoomVisitHours = 0.25
}

@MainActor
extension GameStore {
    // MARK: - Space

    /// The back room's spaces by its highest tier. 0 with no back room.
    var backRoomSpaceCapacity: Int {
        guard hasBackRoom, let s = data.cardStore else { return 0 }
        let tiers: [StoreFixture] = [.backRoom, .backRoomShelving, .backRoomRacking, .backRoomAnnex]
        let top = tiers.lastIndex { s.has($0) } ?? 0
        return Balance.backRoomSpaces[top]
    }

    nonisolated static func isStockroom(_ status: ItemStatus?) -> Bool { status == .stockroom }

    /// An item away from home that can list online and stay where it is: in the storage unit or the back room.
    nonisolated static func listsAway(_ status: ItemStatus?) -> Bool { status == .inStorage || status == .stockroom }

    func isStockroomItem(_ id: UUID) -> Bool { (card(id)?.status ?? sealedItem(id)?.status) == .stockroom }

    /// The player's own items in the back room.
    var stockroomItems: (cards: [OwnedCard], sealed: [SealedItem]) {
        ((data.raw + data.slabs).filter { $0.status == .stockroom }, data.sealed.filter { $0.status == .stockroom })
    }

    /// The spaces in use: the store's cases and loose back stock, and the player's own items.
    var backRoomSpaceUsed: Int {
        let mine = stockroomItems
        let sealed = mine.sealed + data.sealed.filter { $0.inBackRoom && !$0.isMissing }
        let s = sealed.reduce(0) { $0 + space(of: $1) }
        return s + Int((Double(mine.cards.filter { $0.grade != nil }.count) * Balance.slabSpace
                        + Double(mine.cards.filter { $0.grade == nil }.count) * Balance.rawSpace).rounded(.up))
    }

    var backRoomSpaceFree: Int { max(0, backRoomSpaceCapacity - backRoomSpaceUsed) }

    // MARK: - A day at the store

    /// True on a day the player is at the store: there now, at the counter today, or after a stop for the back room.
    var atStoreToday: Bool {
        guard let s = data.cardStore else { return false }
        return location == .ownStore || s.counterDay == data.day || s.business?.backRoomVisitDay == data.day
    }

    /// Why the player cannot stop at the store now, or nil.
    var backRoomVisitBlock: String? {
        if !hasBackRoom { return "Buy the back room first." }
        if atStoreToday { return nil }
        if slot(for: Balance.backRoomVisitHours, at: .ownStore) == nil { return "There is no time left today." }
        return nil
    }

    /// Drives to the store for the back room. For the rest of the day the player can move items in and out.
    @discardableResult
    func visitBackRoom() -> Bool {
        guard hasBackRoom else { return false }
        if atStoreToday { return true }
        guard spendHours(Balance.backRoomVisitHours, at: .ownStore) else { return false }
        let today = data.day
        updateBusiness { $0.backRoomVisitDay = today }
        log("Stopped at \(data.cardStore?.name ?? "the store") for the back room (\(Int(Balance.backRoomVisitHours * 60)) min there).")
        save()
        return true
    }

    // MARK: - Moving items

    /// Moves the player's own items into the back room: free items at home, and items in the storage unit on a unit
    /// visit day. It needs a day at the store, and room. Returns the number moved.
    @discardableResult
    func moveToBackRoom(_ ids: Set<UUID>) -> Int {
        guard hasBackRoom, atStoreToday else { return 0 }
        let plan = backRoomPlan(ids)
        for i in data.sealed.indices where plan.contains(data.sealed[i].id) { data.sealed[i].status = .stockroom }
        for i in data.slabs.indices where plan.contains(data.slabs[i].id) { data.slabs[i].status = .stockroom }
        for i in data.raw.indices where plan.contains(data.raw[i].id) { data.raw[i].status = .stockroom }
        let moved = plan.count
        if moved > 0 { log("Moved \(moved) item\(moved == 1 ? "" : "s") into the back room of \(data.cardStore?.name ?? "the store").") }
        save()
        return moved
    }

    /// An item that can go in the back room: at home with no status, or in the storage unit on a unit visit day.
    private func movableToBackRoom(_ status: ItemStatus?) -> Bool { status == nil || (status == .inStorage && atStorageToday) }

    /// The items of `ids` that fit in the back room now: sealed items one at a time, then the cards as one block (a card
    /// takes a share of a space). The move and the tile use the same plan, so a stop never moves nothing.
    func backRoomPlan(_ ids: Set<UUID>) -> Set<UUID> {
        var free = backRoomSpaceFree
        var plan = Set<UUID>()
        for item in data.sealed where ids.contains(item.id) && !item.inCollection && movableToBackRoom(item.status) && item.onlineListing == nil {
            let need = space(of: item)
            guard need <= free else { continue }
            plan.insert(item.id)
            free -= need
        }
        let cards = (data.slabs + data.raw).filter { ids.contains($0.id) && movableToBackRoom($0.status) && $0.onlineListing == nil && !$0.inCollection }
        let cardSpace = Int((Double(cards.filter { $0.grade != nil }.count) * Balance.slabSpace
                             + Double(cards.filter { $0.grade == nil }.count) * Balance.rawSpace).rounded(.up))
        if !cards.isEmpty, cardSpace <= free { plan.formUnion(cards.map(\.id)) }
        return plan
    }

    /// Moves items into the back room from anywhere: without a day at the store, it makes the stop first. Returns the
    /// number moved.
    @discardableResult
    func moveToBackRoomWithStop(_ ids: Set<UUID>) -> Int {
        // No stop when nothing would move: the stop costs time.
        guard hasBackRoom, backRoomMoveBlock(ids) == nil else { return 0 }
        if !atStoreToday, !visitBackRoom() { return 0 }
        return moveToBackRoom(ids)
    }

    /// Takes items home from the back room from anywhere: without a day at the store, it makes the stop first.
    @discardableResult
    func takeFromBackRoomWithStop(_ ids: Set<UUID>) -> Int {
        guard hasBackRoom else { return 0 }
        if !atStoreToday, !visitBackRoom() { return 0 }
        return takeFromBackRoom(ids)
    }

    /// Why the selected items cannot move into the back room now, or nil.
    func backRoomMoveBlock(_ ids: Set<UUID>) -> String? {
        if !hasBackRoom { return "Your store needs a back room." }
        if !atStoreToday, let block = backRoomVisitBlock { return block }
        let movable = ids.filter { id in
            if let c = card(id) { return movableToBackRoom(c.status) && !c.inCollection && c.onlineListing == nil }
            if let s = sealedItem(id) { return movableToBackRoom(s.status) && !s.inCollection && s.onlineListing == nil }
            return false
        }
        if movable.isEmpty { return "Only items at home with no status can go in." }
        if backRoomPlan(ids).isEmpty { return "There is no room in the back room." }
        return nil
    }

    /// Takes the player's items from the back room home. It needs a day at the store. Returns the number taken.
    @discardableResult
    func takeFromBackRoom(_ ids: Set<UUID>) -> Int {
        guard atStoreToday else { return 0 }
        var taken = 0
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) && data.sealed[i].status == .stockroom {
            // A listed item comes home listed.
            data.sealed[i].status = data.sealed[i].onlineListing.map { .listed($0) }
            data.sealed[i].onlineListing = nil
            taken += 1
        }
        for i in data.slabs.indices where ids.contains(data.slabs[i].id) && data.slabs[i].status == .stockroom {
            // A listed item comes home listed.
            data.slabs[i].status = data.slabs[i].onlineListing.map { .listed($0) }
            data.slabs[i].onlineListing = nil
            taken += 1
        }
        for i in data.raw.indices where ids.contains(data.raw[i].id) && data.raw[i].status == .stockroom {
            // A listed item comes home listed.
            data.raw[i].status = data.raw[i].onlineListing.map { .listed($0) }
            data.raw[i].onlineListing = nil
            taken += 1
        }
        if taken > 0 { log("Took \(taken) item\(taken == 1 ? "" : "s") home from the back room.") }
        save()
        return taken
    }

    /// The items in the back room that can go to a show or on the shelf: no known fake, not in the PC.
    /// A listed item stays for its listing.
    var backRoomLoanable: (cards: [OwnedCard], sealed: [SealedItem]) {
        guard data.cardStore != nil else { return ([], []) }
        let mine = stockroomItems
        return (mine.cards.filter { !$0.isMissing && $0.onlineListing == nil }, mine.sealed.filter { !$0.isMissing && $0.onlineListing == nil })
    }

    // MARK: - Online listings from the back room

    /// End Day: the online listing of a card in the back room. The store ships a sale at once, with the shipping desk
    /// rules when the store has it. Returns the line, and true when the card sold.
    func advanceBackRoomListing(_ card: inout OwnedCard) -> (line: String, sold: Bool)? {
        guard card.status == .stockroom, !card.isMissing, let listing = card.onlineListing else { return nil }
        let name = card.print.name + (card.grade.map { " " + $0.label } ?? "")
        if let sale = rollSale(listing, card: card) {
            shipFromDesk = data.cardStore?.has(.shippingDesk) == true
            defer { shipFromDesk = false }
            let line = completeSale(name: name, listing: listing, price: sale, sealed: false, paid: card.paid, fake: card.fake,
                                    known: card.isKnownFake, card: card, slab: card.grade != nil, overstated: card.overstates(listing))
            return (line + " The store shipped it from the back room.", true)
        }
        if listingExpired(listing) {
            card.onlineListing = nil
            return ("Your \(listing.channel.rawValue) listing for \(name) ended with no sale. It stays in the back room.", false)
        }
        return nil
    }

    /// The same for a sealed item in the back room.
    func advanceBackRoomListing(_ item: inout SealedItem) -> (line: String, sold: Bool)? {
        guard item.status == .stockroom, !item.isMissing, let listing = item.onlineListing else { return nil }
        if let sale = rollSale(listing, market: realMarket(of: item), sealed: true, name: item.name) {
            shipFromDesk = data.cardStore?.has(.shippingDesk) == true
            defer { shipFromDesk = false }
            let line = completeSale(name: item.name, listing: listing, price: sale, sealed: true, paid: item.paid, fake: item.fake,
                                    known: item.isKnownFake, sealedItem: item)
            return (line + " The store shipped it from the back room.", true)
        }
        if listingExpired(listing) {
            item.onlineListing = nil
            return ("Your \(listing.channel.rawValue) listing for \(item.name) ended with no sale. It stays in the back room.", false)
        }
        return nil
    }

    /// The stop at the store on the way to a show: the items come out of the back room. The player goes on to the show,
    /// so the stop does not open the back room for the rest of the day.
    func takeOutOfBackRoomForShow(_ ids: Set<UUID>) {
        var count = 0
        for i in data.raw.indices where ids.contains(data.raw[i].id) && data.raw[i].status == .stockroom { data.raw[i].status = nil; count += 1 }
        for i in data.slabs.indices where ids.contains(data.slabs[i].id) && data.slabs[i].status == .stockroom { data.slabs[i].status = nil; count += 1 }
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) && data.sealed[i].status == .stockroom { data.sealed[i].status = nil; count += 1 }
        guard count > 0 else { return }
        log("Stopped at \(data.cardStore?.name ?? "the store") on the way and took \(count) item\(count == 1 ? "" : "s") from the back room.")
        save()
    }

    /// When the store closes, the player's items in the back room come home the next day. A listed item comes home
    /// listed at once, so its listing stays the one listing it has.
    func emptyBackRoom() -> Int {
        var count = 0
        let back = ItemStatus.arriving(daysLeft: 1, from: "the back room")
        for i in data.raw.indices where data.raw[i].status == .stockroom {
            data.raw[i].status = data.raw[i].onlineListing.map { .listed($0) } ?? back
            data.raw[i].onlineListing = nil
            count += 1
        }
        for i in data.slabs.indices where data.slabs[i].status == .stockroom {
            data.slabs[i].status = data.slabs[i].onlineListing.map { .listed($0) } ?? back
            data.slabs[i].onlineListing = nil
            count += 1
        }
        for i in data.sealed.indices where data.sealed[i].status == .stockroom {
            data.sealed[i].status = data.sealed[i].onlineListing.map { .listed($0) } ?? back
            data.sealed[i].onlineListing = nil
            count += 1
        }
        return count
    }
}
