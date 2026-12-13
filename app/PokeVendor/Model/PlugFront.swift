import Foundation

// The plug's front (docs/proposals/business-funding.md, 3E). After 5 clean orders, the plug fronts one order of up to $3,000: nothing is
// paid when the order goes in. The player pays 14 days after the cases come. When the order vanishes, the player owes nothing. When
// the police seize the cases, the player still owes the plug. An unpaid front ends the plug for the run, and the plug makes a callout
// with heat 40. The debt stays, with no interest, and the player can still pay it. The plug is not a bank: the front is cash only.

extension Balance {
    static let plugFrontMinClean = 5
    static let plugFrontMax = 3_000.0
    static let plugFrontDays = 14
    static let plugFrontHeat = 40.0
}

@MainActor
extension GameStore {
    /// The fronted orders that are open: waiting for the cases, or delivered and not paid.
    var plugFrontOrders: [PlugOrder] {
        data.plug.orders.filter { $0.fronted == true && ($0.state == .waiting || ($0.frontOwed ?? 0) >= 0.005) }
    }

    /// What the player owes the plug for fronted orders.
    var plugFrontOwed: Double { data.plug.orders.reduce(0) { $0 + ($1.frontOwed ?? 0) } }

    /// Why the plug does not front this total, or nil.
    func plugFrontBlock(_ total: Double = 0) -> String? {
        guard plugOpen else { return "The plug is not there." }
        if data.plug.cleanOrders < Balance.plugFrontMinClean {
            return "The plug fronts an order after \(Balance.plugFrontMinClean) clean orders. You have \(data.plug.cleanOrders)."
        }
        if !plugFrontOrders.isEmpty { return "Pay your first front before the plug fronts another." }
        if total > Balance.plugFrontMax + 0.005 { return "The plug fronts up to \(money(Balance.plugFrontMax))." }
        return nil
    }

    /// Pays a fronted order with cash. The plug takes cash only, so a card never pays it.
    @discardableResult
    func payPlugFront(_ id: UUID, quiet: Bool = false) -> Bool {
        guard let i = data.plug.orders.firstIndex(where: { $0.id == id }), let owed = data.plug.orders[i].frontOwed, owed >= 0.005,
              data.cash >= owed - 0.001 else { return false }
        let name = data.plug.name ?? "The plug"
        let product = data.plug.orders[i].productName
        addLedger(-owed, .grayMarket, "Plug front paid · \(product) · \(name)", account: .personal)
        data.plug.orders[i].frontOwed = nil
        data.plug.orders[i].frontDueDay = nil
        if !quiet {
            log("Paid \(name) \(money(owed)) for the front on \(product).", cash: -owed)
            save()
        }
        return true
    }

    /// Each End Day: a front that is due is paid when the cash covers it. A front that is not paid ends the plug for the run, and the
    /// plug makes a callout.
    func plugFrontEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        for o in data.plug.orders where o.fronted == true && (o.frontOwed ?? 0) >= 0.005 {
            guard let due = o.frontDueDay, today >= due else { continue }
            let owed = o.frontOwed ?? 0
            let name = data.plug.name ?? "The plug"
            if payPlugFront(o.id, quiet: true) {
                lines.append("Paid \(name) \(money(owed)) for the front on \(o.productName).")
                continue
            }
            // A miss: no more due day, the plug is gone for the run, and it posts about it.
            if let i = data.plug.orders.firstIndex(where: { $0.id == o.id }) { data.plug.orders[i].frontDueDay = nil }
            data.plug.goneDay = today
            data.plug.goneForRun = true
            lines.append("You did not pay \(name) \(money(owed)) for the front on \(o.productName). \(name) is gone for good. You still owe it.")
            if let line = startCallout(.greed, truth: true, receipts: false, heat: Balance.plugFrontHeat, accuser: .person(name),
                                       text: "\(name) says you took a front on sealed cases and never paid.", force: true, contactID: "plug") {
                lines.append(line)
            }
        }
        return lines
    }
}
