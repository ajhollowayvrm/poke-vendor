import Foundation

// The numbers for the top of the hub (docs/08-ui-direction.md): the Yesterday line, the In progress chips, and the
// market pulse. Each one scans the items at most once.

/// The last morning report, saved, so the hub can open it again after a relaunch. A new field must be Optional.
struct SavedReport: Codable, Hashable {
    /// The day of the morning that the report opened.
    let day: Int
    let lines: [String]
    /// The sum of the sale prices of the day that ended, before fees and shipping (`DayTally`).
    let sales: Double
    /// The change in net worth between the two End Days. Nil for the first End Day of an older save.
    let worthChange: Double?
}

/// The sum of the sale prices by the game day on which each sale completed, on every channel: what the buyers paid,
/// before fees, shipping, and supplies. `noteSale` adds to it. End Day saves the day that ended in the report and drops
/// it. A sale that completes overnight belongs to the new day, as its ledger line does.
struct DayTally: Codable, Hashable {
    var byDay: [Int: Double] = [:]
}

/// The items that are not in hand and not sold: listed, at a grader, on the way, consigned, and in the vending machines.
struct HubPipeline {
    /// An Inventory tab and a filter on it.
    struct Target: Hashable {
        let tab: InventoryTab
        let filter: InventoryFilter
    }

    struct Group {
        var count = 0
        var value = 0.0
        /// The items of the group by tab and filter. The chip opens the pair that holds the most, so the list it
        /// opens is never empty.
        var targets: [Target: Int] = [:]
        var best: Target { targets.max { $0.value < $1.value }?.key ?? Target(tab: .sealed, filter: .all) }

        mutating func add(_ value: Double, tab: InventoryTab, filter: InventoryFilter) {
            count += 1
            self.value += value
            targets[Target(tab: tab, filter: filter), default: 0] += 1
        }
    }

    var listed = Group()
    var grading = Group()
    var coming = Group()
    var consigned = Group()
    var vending = Group()
    var isEmpty: Bool { listed.count + grading.count + coming.count + consigned.count + vending.count == 0 }
}

/// One card in the player's stock that moved the most in money over the last 4 weeks.
struct HubMover {
    let name: String
    let value: Double
    let change: Double
}

@MainActor
extension GameStore {
    /// One pass over the sealed items, the raw cards, and the slabs. The value is the market value.
    var hubPipeline: HubPipeline {
        var p = HubPipeline()
        func note(_ status: ItemStatus?, tab: InventoryTab, value: () -> Double) {
            guard let status else { return }
            switch status {
            case .listed: p.listed.add(value(), tab: tab, filter: .listed)
            case .atGrader, .heldAtGrader: p.grading.add(value(), tab: .grading, filter: .atGrader)
            case .atAuthenticator: p.grading.add(value(), tab: tab, filter: .authenticating)
            case .onTheWay: p.coming.add(value(), tab: tab, filter: .onTheWay)
            case .arriving: p.coming.add(value(), tab: tab, filter: .arriving)
            case .consigned: p.consigned.add(value(), tab: tab, filter: .consigned)
            case .atAuctionHouse: p.consigned.add(value(), tab: tab, filter: .atAuction)
            default: break
            }
        }
        for item in data.sealed { note(item.status, tab: .sealed) { realMarket(of: item) } }
        for card in data.raw { note(card.status, tab: .raw) { card.realMarket } }
        for card in data.slabs { note(card.status, tab: .slabs) { card.realMarket } }
        for machine in data.machines where machine.host != nil {
            for v in machine.stock { p.vending.add(realMarket(of: v.item), tab: .sealed, filter: .all) }
        }
        return p
    }

    /// The card that moved the most in money over the last 4 weeks, at $5 or more. Nil: nothing moved. The trend moves
    /// only at End Day, so the result is cached until the day, the card counts, or the ledger change.
    var hubMover: HubMover? {
        // A sale, a buy, and an authentication fee each add a ledger entry, so the key changes with each of them.
        let key = [data.day, data.raw.count, data.slabs.count, data.ledger.count]
        if let cache = hubMoverCache, cache.key == key { return cache.mover }
        var best: (score: Double, mover: HubMover)?
        for list in [data.raw, data.slabs] {
            // The value is the quote that the player sees (docs/55-quotes.md, docs/71-financial-audit.md, C8).
            for card in list where card.seen >= 5 {
                let change = card.print.trend()
                let score = abs(change) * card.seen
                if score > (best?.score ?? 0) { best = (score, HubMover(name: card.print.name, value: card.seen, change: change)) }
            }
        }
        hubMoverCache = (key, best?.mover)
        return best?.mover
    }

    /// The change in net worth on each of the last 7 End Days, oldest first. A day with no record is nil.
    var weekWorthChanges: [Double?] {
        let h = data.worthHistory ?? []
        let changes: [Double?] = h.count < 2 ? [] : (1..<h.count).map { h[$0] - h[$0 - 1] }
        return Array(repeating: nil, count: max(0, 7 - changes.count)) + changes.suffix(7)
    }

    /// The next bill of an account: the one with the fewest days left, or nil when nothing is due.
    func nextBill(_ account: MoneyAccount? = nil) -> WalletBill? {
        walletBills.filter { account == nil || $0.account == account }
            .min { ($0.dueIn ?? 0) < ($1.dueIn ?? 0) }
    }

    /// Everything that the player owes: debt, bills, and taxes. The net worth takes it off.
    var owedTotal: Double { totalDebt + billsOwed + data.taxes.salesTaxOwed + data.taxes.incomeTaxOwed }

    /// The hub's "Sales today".
    var soldToday: Double { data.dayTally.byDay[data.day] ?? 0 }

    /// Adds a completed sale to today. `addReceipt` calls it, so call it only for a sale that makes no receipt. A service
    /// fee, a tip, a kept deposit, a pawn forfeit, and the cash part of a trade are not sales.
    func noteSale(_ price: Double) {
        let day = data.day
        data.dayTally.byDay[day, default: 0] += price
    }

    /// Saves the report and the day's numbers. The sales of the new day stay. End Day calls it last, after the day moved.
    func saveDayReport(lines: [String]) {
        let worth = seenNetWorth
        data.lastReport = SavedReport(day: data.day, lines: lines, sales: data.dayTally.byDay[data.day - 1] ?? 0,
                                      worthChange: data.morningWorth.map { worth - $0 })
        let today = data.day
        data.dayTally.byDay = data.dayTally.byDay.filter { $0.key >= today }
        data.morningWorth = worth
        data.worthHistory = Array(((data.worthHistory ?? []) + [worth]).suffix(28))
    }

    /// Opens the last morning report again, from the hub.
    func reopenLastReport() {
        guard let saved = data.lastReport else { return }
        report = DayReport(day: saved.day, lines: saved.lines)
    }
}
