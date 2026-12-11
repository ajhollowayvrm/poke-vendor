import Foundation

// The hold (docs/50-hold.md). The player sets items aside to wait for a better price. A item on hold has the status
// `.onHold`, so no sell, list, shelf, show, grade, rip, or trade path offers it. It stays home: it takes home space,
// and the home losses and the collection insurance count it. The Hold section shows the market price on the day the
// hold started, the market price now, and the change.

/// An item on hold, a card or a sealed product, with the prices that the Hold section shows.
struct HoldEntry: Identifiable {
    let id: UUID
    let since: Int
    /// The market price on the day the hold started.
    let start: Double
    /// The market price now.
    let now: Double
    let paid: Double?
    /// The item waits in the storage unit, not at home.
    var stored = false
    var change: Double { now - start }
    var changeShare: Double { start > 0 ? change / start : 0 }
}

@MainActor
extension GameStore {
    /// True for an item at home that a home loss can hit: free, or on hold at home (not in the storage unit).
    nonisolated static func freeOrOnHold(_ status: ItemStatus?) -> Bool {
        guard let status else { return true }
        if case .onHold(_, _, let stored) = status { return stored != true }
        return false
    }

    nonisolated static func isOnHold(_ status: ItemStatus?) -> Bool {
        if case .onHold = status { return true }
        return false
    }

    /// The cards on hold, the dearest first.
    var onHoldCards: [OwnedCard] {
        (data.slabs + data.raw).filter { Self.isOnHold($0.status) }.sorted { $0.market > $1.market }
    }

    /// The sealed products on hold, the dearest first.
    var onHoldSealed: [SealedItem] {
        data.sealed.filter { Self.isOnHold($0.status) }.sorted { market(of: $0) > market(of: $1) }
    }

    /// The prices of a item on hold. Nil when the item is not on hold.
    func holdEntry(_ id: UUID) -> HoldEntry? {
        if let c = card(id), case .onHold(let since, let start, let stored) = c.status {
            return HoldEntry(id: id, since: since, start: start, now: c.market, paid: c.paid, stored: stored == true)
        }
        if let s = data.sealed.first(where: { $0.id == id }), case .onHold(let since, let start, let stored) = s.status {
            return HoldEntry(id: id, since: since, start: start, now: market(of: s), paid: s.paid, stored: stored == true)
        }
        return nil
    }

    /// Every item on hold, with its prices.
    var onHoldItems: [HoldEntry] {
        (onHoldCards.map(\.id) + onHoldSealed.map(\.id)).compactMap { holdEntry($0) }
    }

    /// Why an item cannot go on hold, or nil when it can. Only a free item in the personal inventory can, at home or in
    /// the storage unit: not in the PC, a master set, or the showcase, not listed online, and not a known fake.
    func holdBlock(_ id: UUID) -> String? {
        if let c = card(id) {
            if c.setAside { return "It is in your PC, a master set, or the showcase." }
            if c.isKnownFake { return "It is a known fake." }
            if c.status == .inStorage { return c.onlineListing == nil ? nil : "It is listed online. Remove the listing first." }
            return c.status == nil && c.fromStore != true ? nil : "It has a status."
        }
        if let s = data.sealed.first(where: { $0.id == id }) {
            if s.pc { return "It is in your PC." }
            if s.isKnownFake { return "It is a known fake." }
            if s.status == .inStorage { return s.onlineListing == nil ? nil : "It is listed online. Remove the listing first." }
            return s.status == nil && s.fromStore != true ? nil : "It has a status."
        }
        return "It is not in your inventory."
    }

    func canHold(_ ids: Set<UUID>) -> Bool { ids.contains { holdBlock($0) == nil } }

    /// Puts the items that can go on hold on hold, at today's market price. An item in the storage unit stays there.
    func hold(_ ids: Set<UUID>) {
        var count = 0
        func stored(_ status: ItemStatus?) -> Bool? { status == .inStorage ? true : nil }
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) && holdBlock(data.sealed[i].id) == nil {
            data.sealed[i].status = .onHold(since: day, market: market(of: data.sealed[i]), stored: stored(data.sealed[i].status))
            count += 1
        }
        for i in data.raw.indices where ids.contains(data.raw[i].id) && holdBlock(data.raw[i].id) == nil {
            data.raw[i].status = .onHold(since: day, market: data.raw[i].market, stored: stored(data.raw[i].status))
            count += 1
        }
        for i in data.slabs.indices where ids.contains(data.slabs[i].id) && holdBlock(data.slabs[i].id) == nil {
            data.slabs[i].status = .onHold(since: day, market: data.slabs[i].market, stored: stored(data.slabs[i].status))
            count += 1
        }
        guard count > 0 else { return }
        log("Put \(count) item\(count == 1 ? "" : "s") on hold.")
        save()
    }

    /// Takes the items off hold and back to the regular Inventory. An item in the storage unit stays there.
    func releaseHold(_ ids: Set<UUID>) {
        var count = 0
        func after(_ status: ItemStatus?) -> ItemStatus? {
            if case .onHold(_, _, let stored) = status, stored == true { return .inStorage }
            return nil
        }
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) && Self.isOnHold(data.sealed[i].status) {
            data.sealed[i].status = after(data.sealed[i].status)
            count += 1
        }
        for i in data.raw.indices where ids.contains(data.raw[i].id) && Self.isOnHold(data.raw[i].status) {
            data.raw[i].status = after(data.raw[i].status)
            count += 1
        }
        for i in data.slabs.indices where ids.contains(data.slabs[i].id) && Self.isOnHold(data.slabs[i].status) {
            data.slabs[i].status = after(data.slabs[i].status)
            count += 1
        }
        guard count > 0 else { return }
        log("Took \(count) item\(count == 1 ? "" : "s") off hold.")
        save()
    }
}
