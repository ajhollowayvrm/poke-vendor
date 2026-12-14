import SwiftUI

// The Finances screen's own boxes (docs/08-ui-direction.md, Finances): what the player is worth, the money coming in,
// and how buyers pay.

/// The value of the items in each place, at the prices that the player sees (docs/68). The collection is apart.
struct PlaceWorth {
    var home = 0.0, unit = 0.0, away = 0.0, backRoomYours = 0.0, floor = 0.0, backRoomStore = 0.0
    var personal: Double { home + unit + away + backRoomYours }
    var store: Double { floor + backRoomStore }
}

/// The parts of the player's own worth, and of the store's worth. They add up to the net worth of the hub, to the cent
/// (docs/71-financial-audit.md, C4). Each card shows these parts.
struct WorthParts {
    var cash = 0.0, savings = 0.0, stock = PlaceWorth(), collection = 0.0, ownedToYou = 0.0, vehicles = 0.0
    var debt = 0.0, incomeTax = 0.0, salesTax = 0.0, psa = 0.0, plug = 0.0
    /// With no business account, the distributor bills and the shop tabs are the player's own debts.
    var ownPayables = 0.0, ownTabs = 0.0
    var personalOwe: Double { debt + incomeTax + salesTax + psa + plug + ownPayables + ownTabs }
    var personal: Double { cash + savings + stock.personal + collection + ownedToYou + vehicles - personalOwe }

    var account = 0.0, leaseDeposit = 0.0, receivable = 0.0
    var payables = 0.0, credit = 0.0, storeSalesTax = 0.0, deposits = 0.0, loans = 0.0, rent = 0.0, tabs = 0.0, payouts = 0.0, partners = 0.0
    var storeOwe: Double { payables + credit + storeSalesTax + deposits + loans + rent + tabs + payouts + partners }
    var store: Double { account + stock.store + leaseDeposit + receivable - storeOwe }
}

@MainActor
extension GameStore {
    /// What every place holds. A set-aside card that sits in the store counts there. A set-aside card at home counts in
    /// the collection. An item that is sold and waits to ship counts nowhere (C1). Bulk, lots, and machine stock count too.
    var placeWorth: PlaceWorth {
        var w = PlaceWorth()
        func add(_ at: ItemPlacement, _ value: Double) {
            switch at.place {
            case .home: w.home += value
            case .unit: w.unit += value
            case .away: w.away += value
            case .store:
                if at.owner == .store {
                    if at.area == .backRoom { w.backRoomStore += value } else { w.floor += value }
                } else { w.backRoomYours += value }
            }
        }
        for c in data.raw + data.slabs where !(c.inCollection && !Self.isInStore(c.status)) && !Self.soldToViewer(c.status) {
            add(placement(of: c), c.seen)
        }
        for s in data.sealed where !s.pc && !Self.soldToViewer(s.status) { add(placement(of: s), seenPrice(of: s)) }
        w.home += data.bulk.reduce(0) { $1.shipOrder != nil ? $0 : $0 + $1.value } + lotsMarketValue
        for m in data.machines {
            let stock = m.stock.reduce(0) { $0 + seenPrice(of: $1.item) }
            if m.host != nil { w.away += stock } else { w.home += stock }
        }
        return w
    }

    var worthParts: WorthParts {
        var p = WorthParts()
        let tax = data.taxes
        let storeTax = min(max(0, tax.businessSalesTaxOwed ?? 0), tax.salesTaxOwed)
        p.cash = personalCash
        p.savings = savingsTotal
        p.stock = placeWorth
        p.collection = seenCollectionValue
        p.ownedToYou = owedToPlayer - liquidatorOwed + shopCreditTotal + pawnedValue
        p.receivable = liquidatorOwed
        p.vehicles = vehiclesWorth
        p.debt = totalDebt - businessLoansOwed
        p.incomeTax = tax.incomeTaxOwed
        p.salesTax = tax.salesTaxOwed - storeTax
        p.psa = unpaidGradingTotal
        p.plug = plugFrontOwed
        p.account = businessCash
        p.leaseDeposit = leaseDepositHeld
        if hasBusinessAccount {
            p.payables = payablesTotal
            p.tabs = shopTabsOwed
        } else {
            p.ownPayables = payablesTotal
            p.ownTabs = shopTabsOwed
        }
        p.credit = storeCreditOwed
        p.storeSalesTax = storeTax
        p.deposits = counterDepositsOwed
        p.loans = businessLoansOwed
        p.rent = deferredRentOwed
        p.payouts = consignPayoutsOwed
        p.partners = partnersOwed
        return p
    }
}

/// One money card: a big number, and a row for each part (docs/68, option A). A tap on a row with a route opens it.
struct MoneyCard: View {
    struct Row: Identifiable {
        let id = UUID()
        let title: String
        var detail = ""
        let value: Double
        var route: AppRoute?
    }

    let title: String
    let total: Double
    var change: Double?
    let rows: [Row]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
            Text(total < 0 ? "−" + money(-total) : money(total))
                .font(.system(size: 28, weight: .semibold, design: .monospaced))
                .foregroundStyle(total >= 0 ? Theme.text : Theme.orange)
                .padding(.top, 2)
            if let change {
                Text("\(signedMoney(change)) since yesterday").font(.caption.monospaced())
                    .foregroundStyle(change >= 0 ? Theme.green : Theme.orange)
            }
            ForEach(rows.filter { abs($0.value) >= 0.01 }) { row in
                Group {
                    if let route = row.route {
                        ZoomLink(to: route) { line(row, chevron: true) }.buttonStyle(RowPressStyle())
                    } else {
                        line(row, chevron: false)
                    }
                }
                .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
            }
            .padding(.top, 8)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface)
        .framed()
    }

    private func line(_ row: Row, chevron: Bool) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(row.title).font(.subheadline).foregroundStyle(Theme.text)
                if !row.detail.isEmpty { Text(row.detail).font(.caption).foregroundStyle(Theme.muted) }
            }
            Spacer()
            Text(row.value < 0 ? "−" + money(-row.value) : money(row.value)).font(.subheadline.monospaced())
                .foregroundStyle(row.value < 0 ? Theme.orange : Theme.text)
            if chevron { Image(systemName: "chevron.right").font(.caption2).foregroundStyle(Theme.muted) }
        }
        .padding(.vertical, 9)
        .contentShape(Rectangle())
    }
}

/// The player's own money: cash, savings, the stock that is theirs, the collection, and what they owe.
struct PersonalMoneyCard: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let p = store.worthParts
        let w = p.stock
        var stockParts = ["Home \(shortMoney(w.home))"]
        if w.unit >= 0.01 { stockParts.append("Unit \(shortMoney(w.unit))") }
        if w.backRoomYours >= 0.01 { stockParts.append("Back room \(shortMoney(w.backRoomYours))") }
        if w.away >= 0.01 { stockParts.append("Away \(shortMoney(w.away))") }
        var oweParts: [String] = []
        if p.debt >= 0.01 { oweParts.append("Debt \(shortMoney(p.debt))") }
        if p.incomeTax + p.salesTax >= 0.01 { oweParts.append("Taxes \(shortMoney(p.incomeTax + p.salesTax))") }
        if p.psa >= 0.01 { oweParts.append("PSA \(shortMoney(p.psa))") }
        if p.plug >= 0.01 { oweParts.append("Plug \(shortMoney(p.plug))") }
        if p.ownPayables >= 0.01 { oweParts.append("Distributor \(shortMoney(p.ownPayables))") }
        if p.ownTabs >= 0.01 { oweParts.append("Shop tabs \(shortMoney(p.ownTabs))") }
        return MoneyCard(title: store.hasBusinessAccount ? "YOUR NET WORTH" : "NET WORTH", total: p.personal,
                         change: store.hasBusinessAccount ? nil : store.data.lastReport?.worthChange, rows: [
            .init(title: "Cash", detail: "Checking", value: p.cash, route: .bank),
            .init(title: "Savings", detail: "Bank savings and the HYSA", value: p.savings, route: .bank),
            .init(title: "Stock at market", detail: stockParts.joined(separator: " ·\u{00A0}"), value: w.personal, route: .inventory(.sealed)),
            .init(title: "Collection", detail: "PC, sets, showcase", value: p.collection, route: .collection),
            .init(title: "Vehicles", detail: "At what they sell for", value: p.vehicles, route: .car),
            .init(title: "Owed to you", detail: "Payouts, refunds, machine cash, shop credit, pawns", value: p.ownedToYou),
            .init(title: "You owe", detail: oweParts.joined(separator: " ·\u{00A0}"), value: -p.personalOwe, route: .loans),
        ])
    }
}

/// The store's money: the business account, the stock in the store, the lease deposit, and what the store owes.
struct StoreMoneyCard: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let p = store.worthParts
        let w = p.stock
        var oweParts: [String] = []
        if p.payables >= 0.01 { oweParts.append("Distributor \(shortMoney(p.payables))") }
        if p.credit >= 0.01 { oweParts.append("Customer credit \(shortMoney(p.credit))") }
        if p.deposits >= 0.01 { oweParts.append("Deposits \(shortMoney(p.deposits))") }
        if p.loans >= 0.01 { oweParts.append("Loans \(shortMoney(p.loans))") }
        if p.rent >= 0.01 { oweParts.append("Deferred rent \(shortMoney(p.rent))") }
        if p.tabs >= 0.01 { oweParts.append("Shop tabs \(shortMoney(p.tabs))") }
        if p.payouts >= 0.01 { oweParts.append("Collector payouts \(shortMoney(p.payouts))") }
        if p.partners >= 0.01 { oweParts.append("Partner shares \(shortMoney(p.partners))") }
        if p.storeSalesTax >= 0.01 { oweParts.append("Sales tax \(shortMoney(p.storeSalesTax))") }
        return MoneyCard(title: "STORE WORTH", total: p.store, rows: [
            .init(title: "Business account", detail: store.cardStore?.name ?? "", value: p.account),
            .init(title: "Stock at market", detail: "Floor \(shortMoney(w.floor)) ·\u{00A0}Back room \(shortMoney(w.backRoomStore))",
                  value: w.store, route: .inventory(.sealed)),
            .init(title: "Lease deposit", detail: "The landlord gives it back at a close", value: p.leaseDeposit),
            .init(title: "The store owes", detail: oweParts.joined(separator: " ·\u{00A0}"), value: -p.storeOwe),
        ])
    }
}

/// Money that is on its way to the player: payouts, refunds, machine cash, credit, and items out for sale.
struct ComingInBox: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let payouts = store.data.auctionPayouts.sorted { $0.day < $1.day }
        let refunds = store.data.retail.missingShipments
        let machineCash = store.data.machines.reduce(0) { $0 + $1.cashBox }
        let shopCredit = store.data.shops.filter { $0.value.credit >= 0.01 }.sorted { $0.key < $1.key }
        let items = store.data.raw + store.data.slabs
        let listed = items.compactMap { c -> Double? in if case .listed(let l) = c.status { return l.price }; return nil }
            + store.data.sealed.compactMap { s -> Double? in if case .listed(let l) = s.status { return l.price }; return nil }
        let consigned = items.compactMap { c -> Double? in if case .consigned(let x) = c.status { return x.price * (1 - x.cut) }; return nil }
        let atHouse = items.compactMap { c -> Double? in if case .atAuctionHouse(let a) = c.status { return a.estimate }; return nil }
            + store.data.sealed.compactMap { s -> Double? in if case .atAuctionHouse(let a) = s.status { return a.estimate }; return nil }
        let empty = payouts.isEmpty && refunds.isEmpty && machineCash < 0.01 && shopCredit.isEmpty && listed.isEmpty && consigned.isEmpty && atHouse.isEmpty
        if !empty {
            DetailBox(title: "Coming in") {
                ForEach(payouts) { p in
                    row(p.name, "\(p.house.rawValue) pays \(GameCalendar.date(p.day).text)", p.amount)
                }
                ForEach(refunds) { s in
                    row(s.name, "refund on \(GameCalendar.date(s.refundDay).text)", s.refund)
                }
                if machineCash >= 0.01 { row("Vending machine cash", "visit a machine to collect it", machineCash) }
                ForEach(shopCredit, id: \.key) { shop, state in
                    row("Store credit at \(shop)", "spend it at the shop", state.credit)
                }
                if !listed.isEmpty { row("\(listed.count) item\(listed.count == 1 ? "" : "s") listed online", "at your prices, before fees", listed.reduce(0, +)) }
                if !consigned.isEmpty { row("\(consigned.count) card\(consigned.count == 1 ? "" : "s") on consignment", "your share if they sell", consigned.reduce(0, +)) }
                if !atHouse.isEmpty { row("\(atHouse.count) item\(atHouse.count == 1 ? "" : "s") at an auction house", "the house's estimate", atHouse.reduce(0, +)) }
            }
        }
    }

    private func row(_ title: String, _ detail: String, _ amount: Double) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline).lineLimit(2)
                Text(detail).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            Spacer()
            Text(money(amount)).font(.subheadline.monospaced())
        }
    }
}

/// How buyers pay at face-to-face sales, and what the payment fees cost (Model/Payments.swift).
struct PaymentsBox: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let today = store.day
        let fees = store.data.ledger.filter { today - $0.day < 28 && $0.category == .paymentFees }.reduce(0) { $0 - $1.amount }
        DetailBox(title: "Payments") {
            Picker("Accept", selection: Binding(get: { store.paymentPolicy }, set: { store.setPaymentPolicy($0) })) {
                ForEach(PaymentPolicy.allCases, id: \.self) { Text($0.label).tag($0) }
            }
            .pickerStyle(.menu)
            Text(store.paymentPolicy.detail).font(.caption).foregroundStyle(Theme.muted)
            Text("It applies to every face-to-face sale: card shows, meets, your store counter, and Facebook Marketplace meetups. Payment fees in the last 28 days: \(money(max(0, fees))).")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }
}
