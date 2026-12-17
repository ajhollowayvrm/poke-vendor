import Foundation

// Cases and the pack display (docs/66-inventory-by-place.md, Part 6). A case in the back room opens into three places:
// the sealed shelf, the pack display, and the back room. A sealed unit in the store can break straight onto the pack
// display. The nightly restock and the pack refill (Model/Cases.swift) stay as they are.

@MainActor
extension GameStore {
    /// True for a case that the split can open: in the back room (store stock or the player's), with no online listing.
    func canSplitCase(_ item: SealedItem) -> Bool {
        // A known fake never goes on the floor, the same as every other path to the shelf.
        guard item.isCase, item.onlineListing == nil, !item.inShowcase, hasBackRoom, !item.isMissing, !item.isKnownFake else { return false }
        return item.status == .stockroom || (Self.isInStore(item.status) && item.inBackRoom)
    }

    /// The free room for a split: sealed shelf slots and pack display slots.
    var splitRoom: (shelf: Int, display: Int) {
        let room = sealedRoom(storeStock.sealed)
        return (room.shelf, room.display)
    }

    /// Opens a case in the back room: `shelf` units go on the sealed shelf, `display` units break onto the pack display,
    /// and the rest stay in the back room. Units on the shelf and packs on the display are store stock. Units that stay
    /// keep the case's owner. Returns one line for the player.
    @discardableResult
    func openCaseSplit(_ id: UUID, shelf: Int, display: Int) -> String {
        guard let item = sealedItem(id), canSplitCase(item) else { return "This case cannot open here." }
        guard SetLibrary.product(item.productID) != nil else { return "This case cannot open here." }
        let mine = item.status == .stockroom
        // `openCase` opens a case at home or in the store. The player's own case opens as store stock first.
        if mine, let i = data.sealed.firstIndex(where: { $0.id == id }) { data.sealed[i].status = nil }
        let today = data.day
        let ids = openCase(id, status: .inStore(since: today), save: false)
        guard !ids.isEmpty else { return "The case did not open." }
        let shelfIDs = Set(ids.prefix(max(0, shelf)))
        let displayIDs = Set(ids.dropFirst(max(0, shelf)).prefix(max(0, display)))
        let restIDs = Set(ids).subtracting(shelfIDs).subtracting(displayIDs)
        var room = sealedRoom(storeStock.sealed.filter { !ids.contains($0.id) })
        var onShelf = 0
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) {
            let unitID = data.sealed[i].id
            if shelfIDs.contains(unitID), room.take(data.sealed[i]) {
                data.sealed[i].backRoom = nil
                onShelf += 1
            } else if restIDs.contains(unitID) && mine {
                data.sealed[i].status = .stockroom
                data.sealed[i].backRoom = nil
            } else {
                data.sealed[i].backRoom = true
            }
        }
        addTrail(Set(ids), "Out of the case")
        let packs = breakToDisplay(displayIDs, save: false)
        let left = ids.count - onShelf - displayIDs.count
        save()
        return "Opened the case: \(onShelf) on the shelf, \(packs) packs on the display, \(left) in the back room."
    }

    /// Breaks store units onto the pack display. The packs that fit go on the display, and the rest wait in the back
    /// room. Returns the number of packs on the display.
    @discardableResult
    func breakToDisplay(_ ids: Set<UUID>, save saves: Bool = true) -> Int {
        var placed = 0
        for id in ids {
            guard let i = data.sealed.firstIndex(where: { $0.id == id }), Self.isInStore(data.sealed[i].status),
                  breakRefusal(data.sealed[i]) == nil else { continue }
            // Off the shelf first, so the break puts every pack in the back room. Then the display takes what fits.
            data.sealed[i].backRoom = true
            let before = Set(data.sealed.map(\.id))
            breakIntoPacks(id, save: false)
            var room = sealedRoom(storeStock.sealed)
            for k in data.sealed.indices where !before.contains(data.sealed[k].id) && data.sealed[k].isLoosePack {
                if room.display > 0, room.take(data.sealed[k]) {
                    data.sealed[k].backRoom = nil
                    placed += 1
                } else if !hasBackRoom {
                    // No back room: a pack that fits on the shelf goes there. The rest come back to the player, the same
                    // as a break on the shelf (`breakIntoPacks`).
                    data.sealed[k].backRoom = nil
                    if !room.take(data.sealed[k]) { data.sealed[k].status = nil }
                }
            }
        }
        if saves { save() }
        return placed
    }

    /// True when every item of `ids` is a store unit that can break onto the display.
    func canBreakToDisplay(_ ids: Set<UUID>) -> Bool {
        packDisplaySlots > 0 && !ids.isEmpty && ids.allSatisfy { id in
            guard let s = sealedItem(id) else { return false }
            return Self.isInStore(s.status) && !s.isCase && !s.isLoosePack && breakRefusal(s) == nil
        }
    }
}
