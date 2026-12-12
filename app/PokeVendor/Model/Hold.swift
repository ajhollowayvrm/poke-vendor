import Foundation

// The price change (docs/66-inventory-by-place.md, Part 5). It replaced the Hold (docs/50-hold.md). Each item keeps the
// market price on the day it arrived (`startMarket`, `startDay`), and every row and detail shows the change since then.
// The player holds an item by keeping it at home, in the unit, or in the store.

/// The change of an item's market price since its start day.
struct PriceChangeInfo {
    let startDay: Int
    let start: Double
    let now: Double
    var change: Double { now - start }
    var share: Double { start > 0 ? change / start : 0 }
}

@MainActor
extension GameStore {
    /// True for an item at home that a home loss can hit: free, or on hold at home in an old save.
    nonisolated static func freeOrOnHold(_ status: ItemStatus?) -> Bool {
        guard let status else { return true }
        if case .onHold(_, _, let stored) = status { return stored != true }
        return false
    }

    /// True for the status of an old hold. A save from before docs/66 can still hold it until `migrateHolds` runs.
    nonisolated static func isOnHold(_ status: ItemStatus?) -> Bool {
        if case .onHold = status { return true }
        return false
    }

    /// The price change of a card, or nil before its start price is set.
    func priceChange(of card: OwnedCard) -> PriceChangeInfo? {
        guard let start = card.startMarket else { return nil }
        return PriceChangeInfo(startDay: card.startDay ?? card.acquiredDay, start: start, now: card.market)
    }

    /// The price change of a sealed product, or nil before its start price is set.
    func priceChange(of item: SealedItem) -> PriceChangeInfo? {
        guard let start = item.startMarket else { return nil }
        return PriceChangeInfo(startDay: item.startDay ?? item.acquiredDay, start: start, now: market(of: item))
    }

    /// Sets the start price of each item that has none: the market price today. It runs before each save, so a new item
    /// gets its start price on the day it arrives, and an old save gets today's price.
    func fillStartPrices() {
        let today = data.day
        for i in data.raw.indices where data.raw[i].startMarket == nil {
            let m = data.raw[i].market
            data.raw[i].startMarket = m
            data.raw[i].startDay = today
        }
        for i in data.slabs.indices where data.slabs[i].startMarket == nil {
            let m = data.slabs[i].market
            data.slabs[i].startMarket = m
            data.slabs[i].startDay = today
        }
        for i in data.sealed.indices where data.sealed[i].startMarket == nil {
            let m = market(of: data.sealed[i])
            data.sealed[i].startMarket = m
            data.sealed[i].startDay = today
        }
    }

    /// The item repairs that the load runs for docs/66. The test calls this, so a load that loses the call fails a test.
    func migrateItemsOnLoad() {
        migrateHolds()
    }

    /// An old hold leaves its status (docs/66, Part 5). The item stays where it was: at home, or in the unit. Its hold
    /// start price becomes its start price.
    func migrateHolds() {
        func free(_ status: ItemStatus?) -> (status: ItemStatus?, since: Int, market: Double)? {
            guard case .onHold(let since, let market, let stored) = status else { return nil }
            return (stored == true ? .inStorage : nil, since, market)
        }
        for i in data.raw.indices {
            if let h = free(data.raw[i].status) { data.raw[i].status = h.status; data.raw[i].startMarket = h.market; data.raw[i].startDay = h.since }
        }
        for i in data.slabs.indices {
            if let h = free(data.slabs[i].status) { data.slabs[i].status = h.status; data.slabs[i].startMarket = h.market; data.slabs[i].startDay = h.since }
        }
        for i in data.sealed.indices {
            if let h = free(data.sealed[i].status) { data.sealed[i].status = h.status; data.sealed[i].startMarket = h.market; data.sealed[i].startDay = h.since }
        }
    }
}
