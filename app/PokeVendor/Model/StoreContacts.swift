import Foundation

// A store adds to the contact system. It never takes from it (docs/63-store-ties.md, part 2). A want on the shelf
// brings its contact in. Book contacts drop by on a day with no counter. A contact at the counter counts as a check-in.
// The store adds to the weekly introduction luck.

extension Balance {
    /// The days after a shelf alert until the contact comes in for the item.
    static let shelfWantDays = 1...3
    /// A contact pays the shelf price for a want up to this share of market. Above it, they pass.
    static let shelfWantTop = 1.3
    /// The weekly introduction chance from a store: this much with a store, and this much again for each store level.
    static let storeIntroStep = 0.01
}

@MainActor
extension GameStore {
    /// The store's part of the weekly introduction chance: 1% at New store, 2% at Local favorite, 3% at Destination.
    var storeIntroBonus: Double {
        guard data.cardStore != nil else { return 0 }
        return Balance.storeIntroStep * Double(1 + storeLevel.rawValue)
    }

    /// A contact came into the store. It counts as a check-in: the quiet clock starts again. It is not a deal.
    func touchContact(_ id: String) {
        guard let k = data.contacts.firstIndex(where: { $0.id == id }) else { return }
        data.contacts[k].lastTouchDay = data.day
    }

    /// The people in the book who can come into the store: no vendor, game shop, or supplier.
    private var storeVisitors: [Contact] {
        bookContacts.filter { !$0.kind.isVendor && $0.kind != .gameShop && !$0.kind.isSupplier }
    }

    /// End Day at the store, in the business account, after the store day. A want on the shelf gets an alert, and the
    /// contact comes in for it a few days later. On a day with no counter, book contacts at Regular and up drop by.
    func storeContactsDayEnd() -> [String] {
        guard let s = data.cardStore else { return [] }
        let today = data.day
        guard storeSells(on: today), s.openDays.contains(today % 7), plannedClosure(on: today) == nil else { return [] }
        let record = s.history.last { $0.day == today }
        let counter = s.counterDay == today
        // Nobody worked, so the store stayed closed.
        guard counter || (record?.customers ?? 0) > 0 else { return [] }
        var lines: [String] = []
        lines += shelfWants(storeName: s.name)
        // The counter brought the regulars in person (startCounter). On a clerk day, they drop by.
        if !counter {
            var r = SeededRandom(seed: UInt64(today + 1) &* 69_621 &+ 11)
            var came: [String] = []
            for c in storeVisitors {
                let roll = r.next()
                guard let chance = visitChance(c), roll < chance else { continue }
                touchContact(c.id)
                noteReturnVisit()
                came.append(c.name)
            }
            if !came.isEmpty {
                let names = came.count <= 3 ? came.joined(separator: ", ") : came.prefix(3).joined(separator: ", ") + ", and \(came.count - 3) more"
                lines.append("\(names) dropped by \(s.name) while you were out.")
            }
        }
        return lines
    }

    /// Shelf alerts and the visits for them. Each want takes one shelf item. Two wants never share one item.
    private func shelfWants(storeName: String) -> [String] {
        let today = data.day
        let held = heldItemIDs
        let stock = storeStock
        let items = showItems((stock.cards.filter { !held.contains($0.id) }, stock.sealed.filter { !held.contains($0.id) && !$0.isCase }))
        let byID = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var lines: [String] = []
        var claimed = Set(data.contacts.flatMap { $0.openWants.compactMap(\.shelfItem) }.filter { byID[$0] != nil })
        for c in storeVisitors {
            for want in c.openWants {
                if let itemID = want.shelfItem {
                    guard let item = byID[itemID] else {
                        // The item left the shelf. A new item can get a new alert.
                        updateWant(c.id, want.id) { $0.shelfItem = nil; $0.comeDay = nil }
                        continue
                    }
                    guard today >= (want.comeDay ?? today) else { continue }
                    // The item stays claimed: it sold, or the contact passed today. No second alert names it today.
                    lines.append(comeInForWant(c, want, item, storeName: storeName))
                } else if want.shelfPassed != true, let item = items.first(where: { !claimed.contains($0.id) && want.matches($0) }) {
                    claimed.insert(item.id)
                    let day = today + Int.random(in: Balance.shelfWantDays)
                    updateWant(c.id, want.id) { $0.shelfItem = item.id; $0.comeDay = day }
                    lines.append("The \(item.name) on your shelf is what \(c.name) wants. They will come in for it.")
                }
            }
        }
        return lines
    }

    /// The contact comes in for the shelf item: they buy it at the shelf price up to the top, or they pass.
    private func comeInForWant(_ c: Contact, _ want: ContactWant, _ item: ShowItem, storeName: String) -> String {
        touchContact(c.id)
        guard let shelf = storeShelf().first(where: { $0.id == item.id }) else { return "\(c.name) came in, but the \(item.name) was gone." }
        let price = shelfPrice(shelf)
        // The contact knows the true price (the quote is the player's view, Model/Quotes.swift).
        let market = shelf.market
        guard price <= market * Balance.shelfWantTop + 0.001 else {
            updateWant(c.id, want.id) { $0.shelfItem = nil; $0.comeDay = nil; $0.shelfPassed = true }
            return "\(c.name) came into \(storeName) for the \(item.name), but \(money(price)) was more than they pay."
        }
        let cogsBefore = storeCogsMeter
        _ = sellFromStore(shelf, price: price, storeName: storeName)
        let cogs = storeCogsMeter - cogsBefore
        if var s = data.cardStore, var record = s.history.last, record.day == data.day {
            record.sold += 1
            record.customers += 1
            record.revenue += price
            record.cogs = (record.cogs ?? 0) + cogs
            s.history[s.history.count - 1] = record
            data.cardStore = s
        }
        recordDeal(c.id, what: "Bought the \(item.name) at your store", price: price, market: market, slug: item.setSlug, playerSells: true)
        let filled = fillWants(contactID: c.id, items: [item], price: price, market: market)
        noteStaffSale(to: c.id)
        return "\(c.name) came into \(storeName) and bought the \(item.name) for \(money(price)).\(filled.map { " " + $0 } ?? "")"
    }

    private func updateWant(_ contactID: String, _ wantID: UUID, _ change: (inout ContactWant) -> Void) {
        guard let k = data.contacts.firstIndex(where: { $0.id == contactID }),
              var wants = data.contacts[k].wants, let w = wants.firstIndex(where: { $0.id == wantID }) else { return }
        change(&wants[w])
        data.contacts[k].wants = wants
    }
}
