import Foundation

// The floor runner (docs/72-floor-runner.md): a store upgrade. While the store sells, a sale that frees a shelf space
// brings the dearest raw card or sealed item from the back room to the shelf. It needs someone at the store: a clerk
// on duty, or the player at the counter. It moves the player's own items in the back room and the store's loose back
// stock. It never moves a kept item, an item with an online listing, a slab, a case, a missing item, or a known fake.

/// What the floor runner refills. The default is both.
enum FloorRunnerKind: String, CaseIterable, Identifiable {
    case both = "Both", singles = "Singles", sealed = "Sealed"
    var id: String { rawValue }
}

/// One day's work of the floor runner: the items that can move, the dearest first, and what it moved so far.
struct FloorRunnerState {
    var cards: [UUID]
    var sealed: [UUID]
    var cardsMoved = 0
    var sealedMoved = 0
}

@MainActor
extension GameStore {
    var floorRunnerKind: FloorRunnerKind {
        data.cardStore?.business?.floorRunner.flatMap(FloorRunnerKind.init(rawValue:)) ?? .both
    }

    func setFloorRunnerKind(_ kind: FloorRunnerKind) {
        updateBusiness { $0.floorRunner = kind == .both ? nil : kind.rawValue }
        save()
    }

    /// The queue for one pass of sales, or nil when the store has no floor runner or the setting leaves both kinds out.
    /// The dearest item is first, by its true market. The caller must have someone at the store.
    func makeFloorRunner() -> FloorRunnerState? {
        guard let s = data.cardStore, s.has(.floorRunner), hasBackRoom else { return nil }
        let kind = floorRunnerKind
        var cards: [(UUID, Double)] = []
        if kind != .sealed {
            for c in data.raw where c.status == .stockroom && !c.isMissing && c.onlineListing == nil && !c.isKnownFake
                && !c.inCollection && !c.isKept { cards.append((c.id, c.realMarket)) }
        }
        var sealed: [(UUID, Double)] = []
        if kind != .singles {
            for i in data.sealed where !i.isCase && !i.isMissing && !i.isKnownFake && !i.pc && !i.isKept && i.onlineListing == nil
                && (i.status == .stockroom || (Self.isInStore(i.status) && i.backRoom == true)) {
                sealed.append((i.id, realMarket(of: i)))
            }
        }
        guard !cards.isEmpty || !sealed.isEmpty else { return nil }
        return FloorRunnerState(cards: cards.sorted { $0.1 > $1.1 }.map(\.0), sealed: sealed.sorted { $0.1 > $1.1 }.map(\.0))
    }

    /// Fills the free spaces on the shelf, the dearest first. Returns the IDs that moved. The player's items go in
    /// through `stockStore`, so the same room rules hold. A loose unit of the store's back stock goes out as the Move
    /// sheet does it.
    @discardableResult
    func floorRunnerRefill(_ runner: inout FloorRunnerState) -> [UUID] {
        guard data.cardStore != nil else { return [] }
        var moved: [UUID] = []
        let cardRoom = storeCardSlots - storeCardsUsed
        if cardRoom > 0, !runner.cards.isEmpty {
            let take = Array(runner.cards.prefix(cardRoom))
            runner.cards.removeFirst(take.count)
            stockStore(Set(take), floorRunner: true)
            let out = Set(data.raw.filter { Self.isInStore($0.status) }.map(\.id))
            let placed = take.filter { out.contains($0) }
            runner.cardsMoved += placed.count
            moved += placed
        }
        var room = sealedRoom(storeStock.sealed)
        if room.total > 0, !runner.sealed.isEmpty {
            var mine = Set<UUID>()
            var back = Set<UUID>()
            var left: [UUID] = []
            for id in runner.sealed {
                guard room.total > 0, let item = sealedItem(id) else { left.append(id); continue }
                // The unit may have changed since the queue was built.
                guard !item.isMissing, !item.isKept, item.onlineListing == nil else { continue }
                if room.take(item) {
                    if item.status == .stockroom { mine.insert(id) } else { back.insert(id) }
                } else { left.append(id) }
            }
            runner.sealed = left
            if !mine.isEmpty { stockStore(mine, floorRunner: true) }
            for i in data.sealed.indices where back.contains(data.sealed[i].id) { data.sealed[i].backRoom = nil }
            let out = Set(data.sealed.filter { Self.isInStore($0.status) && !$0.inBackRoom }.map(\.id))
            let placed = mine.union(back).filter { out.contains($0) }
            runner.sealedMoved += placed.count
            moved += placed
        }
        if !moved.isEmpty { addTrail(Set(moved), "Floor runner put it on the shelf") }
        return moved
    }

    /// "Floor runner put 14 cards and 2 sealed items out."
    func floorRunnerLine(cards: Int, sealed: Int) -> String {
        var parts: [String] = []
        if cards > 0 { parts.append("\(cards) card\(cards == 1 ? "" : "s")") }
        if sealed > 0 { parts.append("\(sealed) sealed item\(sealed == 1 ? "" : "s")") }
        return "Floor runner put \(parts.joined(separator: " and ")) out."
    }

    /// Adds the work of a counter shift to today's store record.
    func recordFloorRunner(_ runner: FloorRunnerState?, to record: inout StoreDay) {
        guard let runner, runner.cardsMoved + runner.sealedMoved > 0 else { return }
        record.runnerCards = (record.runnerCards ?? 0) + runner.cardsMoved
        record.runnerSealed = (record.runnerSealed ?? 0) + runner.sealedMoved
        log(floorRunnerLine(cards: runner.cardsMoved, sealed: runner.sealedMoved))
    }

    #if DEBUG
    /// Screenshot fixtures: the number of customers in the clerk's sales pass.
    static var forceStoreCustomers: Int?
    #endif
}
