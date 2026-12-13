import SwiftUI

// The Finances screen's own boxes (docs/08-ui-direction.md, Finances): what the player is worth, the money coming in,
// and how buyers pay.

/// The value of the items in each place, at the prices that the player sees (docs/68). The collection is apart.
struct PlaceWorth {
    var home = 0.0, unit = 0.0, away = 0.0, backRoomYours = 0.0, floor = 0.0, backRoomStore = 0.0
    var personal: Double { home + unit + away + backRoomYours }
    var store: Double { floor + backRoomStore }
}

@MainActor
extension GameStore {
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
        for c in data.raw + data.slabs where !c.inCollection && !c.isKnownFake { add(placement(of: c), c.seen) }
        for s in data.sealed where !s.pc && !s.isKnownFake { add(placement(of: s), seenPrice(of: s)) }
        return w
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
        let w = store.placeWorth
        let ownedToYou = store.owedToPlayer + store.shopCreditTotal + store.pawnedValue
        let personalSalesTax = store.data.taxes.salesTaxOwed - (store.data.taxes.businessSalesTaxOwed ?? 0)
        let owe = store.totalDebt + store.data.taxes.incomeTaxOwed + max(0, personalSalesTax) + store.unpaidGradingTotal
        let total = store.personalCash + store.savingsTotal + w.personal + store.seenCollectionValue + ownedToYou - owe
        var stockParts = ["Home \(shortMoney(w.home))"]
        if w.unit >= 0.01 { stockParts.append("Unit \(shortMoney(w.unit))") }
        if w.backRoomYours >= 0.01 { stockParts.append("Back room \(shortMoney(w.backRoomYours))") }
        if w.away >= 0.01 { stockParts.append("Away \(shortMoney(w.away))") }
        var oweParts: [String] = []
        if store.totalDebt >= 0.01 { oweParts.append("Debt \(shortMoney(store.totalDebt))") }
        if store.data.taxes.incomeTaxOwed + max(0, personalSalesTax) >= 0.01 { oweParts.append("Taxes \(shortMoney(store.data.taxes.incomeTaxOwed + max(0, personalSalesTax)))") }
        if store.unpaidGradingTotal >= 0.01 { oweParts.append("PSA \(shortMoney(store.unpaidGradingTotal))") }
        return MoneyCard(title: store.hasBusinessAccount ? "YOUR NET WORTH" : "NET WORTH", total: total,
                         change: store.hasBusinessAccount ? nil : store.data.lastReport?.worthChange, rows: [
            .init(title: "Cash", detail: "Checking", value: store.personalCash, route: .bank),
            .init(title: "Savings", detail: "Bank savings and the HYSA", value: store.savingsTotal, route: .bank),
            .init(title: "Stock at market", detail: stockParts.joined(separator: " ·\u{00A0}"), value: w.personal, route: .inventory(.sealed)),
            .init(title: "Collection", detail: "PC, sets, showcase", value: store.seenCollectionValue, route: .collection),
            .init(title: "Owed to you", detail: "Payouts, machine cash, shop credit, pawns", value: ownedToYou),
            .init(title: "You owe", detail: oweParts.joined(separator: " ·\u{00A0}"), value: -owe, route: .loans),
        ])
    }
}

/// The store's money: the business account, the stock in the store, and what the store owes.
struct StoreMoneyCard: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let w = store.placeWorth
        let salesTax = store.data.taxes.businessSalesTaxOwed ?? 0
        let owe = store.payablesTotal + store.storeCreditOwed + salesTax
        var oweParts: [String] = []
        if store.payablesTotal >= 0.01 { oweParts.append("Distributor \(shortMoney(store.payablesTotal))") }
        if store.storeCreditOwed >= 0.01 { oweParts.append("Customer credit \(shortMoney(store.storeCreditOwed))") }
        if salesTax >= 0.01 { oweParts.append("Sales tax \(shortMoney(salesTax))") }
        return MoneyCard(title: "STORE WORTH", total: store.businessCash + w.store - owe, rows: [
            .init(title: "Business account", detail: store.cardStore?.name ?? "", value: store.businessCash),
            .init(title: "Stock at market", detail: "Floor \(shortMoney(w.floor)) ·\u{00A0}Back room \(shortMoney(w.backRoomStore))",
                  value: w.store, route: .inventory(.sealed)),
            .init(title: "The store owes", detail: oweParts.joined(separator: " ·\u{00A0}"), value: -owe),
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
