import Foundation

// One Move for every place (docs/66-inventory-by-place.md, Part 4). Inventory, the item detail, and select mode open the
// Move sheet, and the sheet calls `moveItems`. A move never moves money. A listing stays up when the item moves. The
// trips are the ones that exist: a stop at the store for the back room (docs/64), and a unit visit (docs/37).

/// Where a Move can put an item.
enum MoveDest: String, CaseIterable, Identifiable, Hashable {
    case home, floor, backRoom, unit
    /// A store unit breaks onto the pack display (docs/66, Part 6).
    case packDisplay

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: "Home"
        case .floor: "Store floor"
        case .backRoom: "Store back room"
        case .unit: "Unit"
        case .packDisplay: "Pack display"
        }
    }
}

/// One choice in the Move sheet.
struct MoveChoice: Identifiable, Hashable {
    let dest: MoveDest
    var id: MoveDest { dest }
    /// What happens to the owner: "Becomes store stock. A sale pays the business account."
    let owner: String
    /// The trip that the move needs: "Stop at the store · 18m drive + 15 min".
    let trip: String
    /// Why the move cannot happen now, or nil.
    let block: String?
}

@MainActor
extension GameStore {
    /// Where an item is, as a Move source. Nil for an item that cannot move now (away, locked, missing, or set aside).
    func moveSource(_ id: UUID) -> MoveDest? {
        let at: ItemPlacement
        if let c = card(id) {
            guard !c.inCollection, !c.isMissing else { return nil }
            at = placement(of: c)
        } else if let s = sealedItem(id) {
            guard !s.inCollection, !s.isMissing else { return nil }
            at = placement(of: s)
        } else { return nil }
        guard at.canMove else { return nil }
        switch at.place {
        case .home: return .home
        case .unit: return .unit
        case .store: return at.area == .backRoom ? .backRoom : .floor
        case .away: return nil
        }
    }

    /// The items of `ids` that can move now.
    func movableIDs(_ ids: Set<UUID>) -> Set<UUID> { ids.filter { moveSource($0) != nil } }

    private func isStoreStock(_ id: UUID) -> Bool {
        Self.isInStore(card(id)?.status ?? sealedItem(id)?.status)
    }

    /// The choices of the Move sheet for `ids`: every place that the player has, less the place where all of them are.
    func moveChoices(_ ids: Set<UUID>) -> [MoveChoice] {
        let ids = movableIDs(ids)
        guard !ids.isEmpty else { return [] }
        let sources = Set(ids.compactMap { moveSource($0) })
        let storeIDs = ids.filter { isStoreStock($0) }
        let storeCards = storeIDs.contains { card($0) != nil }
        let storeSealed = storeIDs.contains { sealedItem($0) != nil }
        var dests: [MoveDest] = [.home]
        if data.cardStore != nil { dests.append(.floor) }
        if hasBackRoom { dests.append(.backRoom) }
        if storageSize != nil { dests.append(.unit) }
        return dests.filter { !(sources == [$0]) }.map { dest in
            let owner: String
            switch dest {
            case .floor:
                owner = storeIDs.count == ids.count ? "Stays store stock." : "Becomes store stock. A sale pays the business account."
            case .backRoom:
                if storeIDs.isEmpty { owner = "Stays yours." }
                else if storeCards && !storeSealed { owner = "Comes back to you. A sale pays you." }
                else { owner = storeCards ? "Store sealed stays store stock, off the floor. Store cards come back to you."
                                          : "Stays store stock, off the floor." }
            case .home, .unit:
                owner = storeIDs.isEmpty ? "Stays yours." : "Comes back to you. A sale pays you."
            case .packDisplay:
                owner = "Becomes loose packs on the display."
            }
            return MoveChoice(dest: dest, owner: owner, trip: moveTrip(sources, to: dest), block: moveBlock(ids, sources: sources, to: dest))
        } + packChoice(ids, sources: sources)
    }

    /// The pack display choice: only for sealed store units that can break.
    private func packChoice(_ ids: Set<UUID>, sources: Set<MoveDest>) -> [MoveChoice] {
        guard canBreakToDisplay(ids) else { return [] }
        let packs = ids.compactMap { sealedItem($0)?.packs }.reduce(0, +)
        let free = splitRoom.display
        let block: String? = free == 0 ? "The pack display is full." : nil
        return [MoveChoice(dest: .packDisplay, owner: "Breaks into \(packs) loose pack\(packs == 1 ? "" : "s"). \(free) free on the display; the rest wait in the back room.",
                           trip: moveTrip(sources, to: .packDisplay), block: block)]
    }

    private func needsStoreStop(_ sources: Set<MoveDest>, to dest: MoveDest) -> Bool {
        !atStoreToday && (dest == .backRoom || sources.contains(.backRoom))
    }

    private func needsUnitVisit(_ sources: Set<MoveDest>, to dest: MoveDest) -> Bool {
        !atStorageToday && (dest == .unit || sources.contains(.unit))
    }

    /// The trip that a move needs, as one line.
    func moveTrip(_ sources: Set<MoveDest>, to dest: MoveDest) -> String {
        var parts: [String] = []
        if needsUnitVisit(sources, to: dest) {
            let drive = driveNote(to: .storage)
            parts.append("Unit visit · \(drive.isEmpty ? "" : "\(drive), then ")\(Int(Balance.storageVisitHours * 60)) min at the unit")
        }
        if needsStoreStop(sources, to: dest) {
            let drive = driveNote(to: .ownStore)
            parts.append("Stop at the store · \(drive.isEmpty ? "" : "\(drive), then ")\(Int(Balance.backRoomVisitHours * 60)) min at the store")
        }
        if !parts.isEmpty { return parts.joined(separator: ", then ") }
        if atStoreToday, dest == .backRoom || sources.contains(.backRoom) { return "You are at the store today, so no trip." }
        if atStorageToday, dest == .unit || sources.contains(.unit) { return "You visited the unit today, so no trip." }
        return "No trip."
    }

    private func moveBlock(_ ids: Set<UUID>, sources: Set<MoveDest>, to dest: MoveDest) -> String? {
        if needsUnitVisit(sources, to: dest), let block = visitBlock { return block }
        if needsStoreStop(sources, to: dest), let block = backRoomVisitBlock { return block }
        switch dest {
        case .floor:
            if ids.contains(where: { card($0)?.isKept ?? sealedItem($0)?.isKept ?? false }) { return "An item kept for a contact cannot go on the floor." }
            if ids.allSatisfy({ sealedItem($0)?.isCase == true }) { return "A case stays in the back room. Open it to put the units out." }
            if ids.allSatisfy({ card($0)?.isKnownFake ?? sealedItem($0)?.isKnownFake ?? false }) { return "A known fake cannot go in the store." }
            let incoming = ids.filter { !isStoreStock($0) }
            let backUnits = ids.filter { isStoreStock($0) && sealedItem($0)?.inBackRoom == true && sealedItem($0)?.isCase != true }
            var room = sealedRoom(storeStock.sealed)
            let unitsFit = backUnits.filter { id in sealedItem(id).map { room.take($0) } ?? false }
            // The room for items that come in: a card needs a case slot, a unit a shelf slot. A case needs the back room.
            let cardsFit = incoming.contains { card($0) != nil } && storeCardSlots - storeCardsUsed > 0
            let sealedFit = incoming.contains { id in
                guard let item = sealedItem(id) else { return false }
                return item.isCase ? hasBackRoom : room.take(item)
            }
            if !cardsFit, !sealedFit, unitsFit.isEmpty { return incoming.isEmpty ? "The shelf has no room." : "The store has no room." }
            return nil
        case .backRoom:
            if !hasBackRoom { return "Your store needs a back room." }
            // Every item that is not in the back room yet needs room there, store sealed from the floor too.
            let need = moveSpace(ids.filter { moveSource($0) != .backRoom })
            return need > backRoomSpaceFree ? "The back room has room for \(backRoomSpaceFree) space\(backRoomSpaceFree == 1 ? "" : "s"). These need \(need)." : nil
        case .unit:
            let need = moveSpace(ids.filter { moveSource($0) != .unit })
            return need > storageFree ? "The unit has room for \(storageFree) space\(storageFree == 1 ? "" : "s"). These need \(need)." : nil
        case .home:
            return nil
        case .packDisplay:
            return canBreakToDisplay(ids) ? (splitRoom.display == 0 ? "The pack display is full." : nil) : "Only a sealed unit in the store can break onto the display."
        }
    }

    /// The spaces that `ids` take in the back room or the unit: sealed by size, slabs and raw cards by share.
    func moveSpace(_ ids: Set<UUID>) -> Int {
        let sealed = ids.compactMap { sealedItem($0) }.reduce(0) { $0 + space(of: $1) }
        let cards = ids.compactMap { card($0) }
        let share = Double(cards.filter { $0.grade != nil }.count) * Balance.slabSpace + Double(cards.filter { $0.grade == nil }.count) * Balance.rawSpace
        return sealed + Int(share.rounded(.up))
    }

    /// Each listing of `ids` waits in `stash` during the move: a listing at home leaves the status, and an online
    /// listing in the store, the back room, or the unit leaves its field. `restoreListings` puts each one back.
    private func stashListings(_ ids: Set<UUID>, into stash: inout [UUID: Listing]) {
        func take(_ status: ItemStatus?, _ listing: Listing?, _ id: UUID) -> (ItemStatus?, Listing?) {
            var status = status
            if case .listed(let l) = status { stash[id] = l; status = nil }
            if let l = listing { stash[id] = l }
            return (status, nil)
        }
        for i in data.raw.indices where ids.contains(data.raw[i].id) {
            let c = data.raw[i]
            (data.raw[i].status, data.raw[i].onlineListing) = take(c.status, c.onlineListing, c.id)
        }
        for i in data.slabs.indices where ids.contains(data.slabs[i].id) {
            let c = data.slabs[i]
            (data.slabs[i].status, data.slabs[i].onlineListing) = take(c.status, c.onlineListing, c.id)
        }
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) {
            let c = data.sealed[i]
            (data.sealed[i].status, data.sealed[i].onlineListing) = take(c.status, c.onlineListing, c.id)
        }
    }

    /// Puts each stashed listing back: as the status at home, or as the online listing in the store, the back room,
    /// or the unit.
    private func restoreListings(_ stash: [UUID: Listing]) {
        func put(_ status: ItemStatus?, _ l: Listing) -> (ItemStatus?, Listing?)? {
            switch status {
            case nil: return (.listed(l), nil)
            case .inStore, .inStorage, .stockroom: return (status, l)
            default: return nil
            }
        }
        for i in data.raw.indices {
            if let l = stash[data.raw[i].id], let r = put(data.raw[i].status, l) { (data.raw[i].status, data.raw[i].onlineListing) = r }
        }
        for i in data.slabs.indices {
            if let l = stash[data.slabs[i].id], let r = put(data.slabs[i].status, l) { (data.slabs[i].status, data.slabs[i].onlineListing) = r }
        }
        for i in data.sealed.indices {
            if let l = stash[data.sealed[i].id], let r = put(data.sealed[i].status, l) { (data.sealed[i].status, data.sealed[i].onlineListing) = r }
        }
    }

    /// Adds a line to the trail of each item: "Day 44 · Moved to the back room". It keeps the last 10.
    func addTrail(_ ids: Set<UUID>, _ text: String) {
        let line = "Day \(data.day + 1) · \(text)"
        func add(_ trail: inout [String]?) { trail = Array(((trail ?? []) + [line]).suffix(Balance.trailLines)) }
        for i in data.raw.indices where ids.contains(data.raw[i].id) { add(&data.raw[i].trail) }
        for i in data.slabs.indices where ids.contains(data.slabs[i].id) { add(&data.slabs[i].trail) }
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) { add(&data.sealed[i].trail) }
    }

    /// Moves `ids` to `dest`. Returns one line for the player. Items that cannot move stay where they are.
    @discardableResult
    func moveItems(_ ids: Set<UUID>, to dest: MoveDest) -> String {
        let ids = movableIDs(ids)
        guard !ids.isEmpty else { return "Nothing can move now." }
        var before: [UUID: MoveDest] = [:]
        for id in ids { before[id] = moveSource(id) }
        let sources = Set(before.values)
        if let block = moveBlock(ids, sources: sources, to: dest) { return block }
        if dest == .packDisplay {
            if needsStoreStop(sources, to: dest), !visitBackRoom() { return "There is no time for a stop at the store today." }
            let packs = breakToDisplay(ids)
            addTrail(ids, "Broke onto the pack display")
            return "\(packs) pack\(packs == 1 ? "" : "s") went on the pack display."
        }
        // The trips first: a failed trip moves nothing.
        if needsUnitVisit(sources, to: dest), !visitStorage() { return "There is no time for a unit visit today." }
        if needsStoreStop(sources, to: dest), !visitBackRoom() { return "There is no time for a stop at the store today." }

        let going = ids.filter { before[$0] != dest }
        var stash: [UUID: Listing] = [:]
        stashListings(going, into: &stash)
        let fromFloor = going.filter { before[$0] == .floor }
        let fromBack = going.filter { before[$0] == .backRoom }
        let storeBack = fromBack.filter { isStoreStock($0) }
        let mineBack = fromBack.subtracting(storeBack)
        let fromUnit = going.filter { before[$0] == .unit }

        switch dest {
        case .floor:
            // Store units in the back room go out to the shelf, as many as fit.
            var room = sealedRoom(storeStock.sealed)
            for i in data.sealed.indices where storeBack.contains(data.sealed[i].id) && !data.sealed[i].isCase {
                if room.take(data.sealed[i]) { data.sealed[i].backRoom = nil }
            }
            // A case stays in the back room (docs/66). Open it to put the units out.
            stockStore(going.subtracting(storeBack).filter { sealedItem($0)?.isCase != true })
        case .backRoom:
            // Store sealed on the floor stays store stock, off the floor. Store cards come back to the player first.
            // A customer hold ends when the item leaves the floor (Model/CounterEvents.swift).
            cancelHolds(fromFloor)
            for i in data.sealed.indices where fromFloor.contains(data.sealed[i].id) { data.sealed[i].backRoom = true }
            let floorCards = fromFloor.filter { card($0) != nil }
            if !floorCards.isEmpty { takeBackFromStore(floorCards) }
            moveToBackRoom(going.subtracting(fromFloor.subtracting(floorCards)))
        case .packDisplay:
            break
        case .home, .unit:
            if !fromFloor.isEmpty || !storeBack.isEmpty { takeBackFromStore(fromFloor.union(storeBack)) }
            if !mineBack.isEmpty { takeFromBackRoom(mineBack) }
            if dest == .home {
                if !fromUnit.isEmpty { takeFromStorage(fromUnit) }
            } else {
                moveToStorage(going.subtracting(fromUnit))
            }
        }
        restoreListings(stash)

        // Count what reached the place, and what came home on the way because it did not fit.
        let arrived = going.filter { moveSource($0) == dest }
        let stuckHome: Set<UUID> = dest == .home ? [] : going.filter { moveSource($0) == .home && before[$0] != .home }
        if !arrived.isEmpty { addTrail(arrived, "Moved to \(dest == .home ? "home" : dest.title.lowercased())") }
        if !stuckHome.isEmpty { addTrail(stuckHome, "Moved home") }
        save()
        var line = arrived.isEmpty ? "Nothing moved: there is no room." : "Moved \(arrived.count) item\(arrived.count == 1 ? "" : "s") to \(dest == .home ? "home" : "the \(dest.title.lowercased())")."
        if !stuckHome.isEmpty { line += " \(stuckHome.count) did not fit and \(stuckHome.count == 1 ? "is" : "are") at home now." }
        // The sheet closes at once, so the log keeps the line that says where the rest went.
        if !stuckHome.isEmpty || arrived.isEmpty { log(line) }
        return line
    }
}

extension Balance {
    /// The lines that the trail of an item keeps (docs/66, Part 3).
    static let trailLines = 10
}
