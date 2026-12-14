import SwiftUI

/// Supply contracts with other stores (Model/StoreContracts.swift): the offer, the contracts that run, and the question about a
/// product that turned hot.
struct ContractsBox: View {
    @Environment(GameStore.self) private var store
    @State private var message: String?

    var body: some View {
        let offers = store.contractOffers
        let list = store.contracts
        DetailBox(title: "Contracts") {
            if let message { Text(message).font(.caption).foregroundStyle(Theme.orange) }
            if offers.isEmpty, list.isEmpty {
                Text("A game shop at Trusted, or a store out of town that your distributor rep knows, can offer to buy sealed product from you each \(Balance.contractGapDays) days. The price is \(Int(Balance.contractPrice.lowerBound * 100))% to \(Int(Balance.contractPrice.upperBound * 100))% of MSRP. A short delivery costs money and points. Hot product that goes to a buyer counts as hot product that did not reach your customers.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            ForEach(offers) { o in
                Text("\(o.buyer) offers a contract").font(.subheadline.weight(.semibold))
                Text("\(o.units) \(o.productName) each \(Balance.contractGapDays) days at \(money(o.price)) each (\(money(o.value)) a delivery), \(o.deliveries) deliveries. The first delivery is on day \(store.day + Balance.contractGapDays + 1). Answer by day \((o.lastDay ?? 0) + 1).")
                    .font(.caption).foregroundStyle(Theme.muted)
                if let block = store.contractBlock(o) { Text(block).font(.caption).foregroundStyle(Theme.orange) }
                HStack {
                    Button("Sign") { message = store.signContract(o.id) }
                        .buttonStyle(PillStyle(prominent: true)).disabled(store.contractBlock(o) != nil)
                    Button("Decline") { store.declineContract(o.id) }.buttonStyle(PillStyle())
                }
            }
            ForEach(list) { c in
                let have = store.contractStock(c.productID).count
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(c.buyer) · \(c.units) \(c.productName)").font(.subheadline.weight(.semibold))
                    Text("\(money(c.price)) each ·\u{00A0}\(c.deliveriesLeft) of \(c.deliveries) deliveries left ·\u{00A0}next on day \(c.nextDay + 1)")
                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    Text("In the store: \(have) of \(c.units) units").font(.caption.monospacedDigit())
                        .foregroundStyle(have >= c.units ? Theme.green : Theme.orange)
                    if (c.shorts ?? 0) > 0 { Text("A short delivery last time. The next one ends the contract.").font(.caption).foregroundStyle(Theme.orange) }
                    if store.contractHotQuestion(c) {
                        Text("\(c.productName) is hot now. Deliver: the units count as hot product that did not reach customers, and your rep can notice. Break: you pay \(Int(Balance.contractShortPenalty * 100))% of the value and lose \(Balance.contractShortPoints) points.")
                            .font(.caption).foregroundStyle(Theme.orange)
                        HStack {
                            Button("Deliver") { store.answerContractHot(c.id, deliver: true) }
                                .buttonStyle(PillStyle(prominent: c.hotDeliver == true))
                            Button("Break") { store.answerContractHot(c.id, deliver: false) }
                                .buttonStyle(PillStyle(prominent: c.hotDeliver == false))
                        }
                        Text(c.hotDeliver == true ? "You picked Deliver." : c.hotDeliver == false ? "You picked Break." : "No answer yet. With no answer, it breaks.")
                            .font(.caption2).foregroundStyle(Theme.muted)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }
}

/// The bulk contract (Model/BulkContract.swift): the offer, the pickup day, and the groups marked for the buyer. It shows on the Bulk
/// tab of Inventory, and on the Business screen.
struct BulkContractBox: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let offer = store.bulkContractOffer
        let active = store.bulkContractActive
        if offer != nil || active != nil || (store.data.bulkBuyerSales ?? 0) > 0 {
            DetailBox(title: "Bulk contract") {
                if let o = offer {
                    Text("\(o.buyer) offers a bulk contract").font(.subheadline.weight(.semibold))
                    Text("Every \(Balance.bulkContractGapDays) days the buyer takes all the bulk groups that you mark, at $\(Int(Balance.bulkContractPer1000)) for each 1,000 cards, for \(Balance.bulkContractPickups) pickups. Under \(Balance.bulkContractMinCards) cards it takes nothing that time. A store sells bulk at $0.10 a card, but slowly. Answer by day \((o.offerLastDay ?? 0) + 1).")
                        .font(.caption).foregroundStyle(Theme.muted)
                    HStack {
                        Button("Sign") { store.signBulkContract() }.buttonStyle(PillStyle(prominent: true))
                        Button("Decline") { store.declineBulkContract() }.buttonStyle(PillStyle())
                    }
                } else if let c = active {
                    let cards = store.bulkMarkedCards
                    Text("Next pickup on day \(c.nextDay + 1) ·\u{00A0}\(c.pickupsLeft) of \(Balance.bulkContractPickups) left").font(.subheadline.weight(.semibold))
                    Text("\(cards) of \(Balance.bulkContractMinCards) cards marked ·\u{00A0}pays \(money(store.bulkContractPay(cards: cards)))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(cards >= Balance.bulkContractMinCards ? Theme.green : Theme.orange)
                    if let last = c.lastCards { Text(last > 0 ? "Last pickup: \(last) cards for \(money(c.lastPaid ?? 0))." : "The last pickup took nothing.").font(.caption).foregroundStyle(Theme.muted) }
                    HStack {
                        Button("Mark all bulk") { store.markAllBulk(true) }.buttonStyle(.borderedTap)
                        Button("Clear marks") { store.markAllBulk(false) }.buttonStyle(.borderedTap)
                    }
                    Text("A group that you mark shows a switch on its page. The buyer does not check for fakes.").font(.caption2).foregroundStyle(Theme.muted)
                } else {
                    Text("Sell bulk to a bulk buyer \(Balance.bulkContractSales) times, and the buyer offers a contract: $\(Int(Balance.bulkContractPer1000)) for each 1,000 cards every \(Balance.bulkContractGapDays) days. You have sold \(store.data.bulkBuyerSales ?? 0).")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
            }
        }
    }
}

/// The overstock buyer (Model/Overstock.swift): the offer for dead stock, the three choices, and the pay that is on its way.
struct LiquidatorBox: View {
    @Environment(GameStore.self) private var store
    @State private var message: String?

    var body: some View {
        let offer = store.liquidatorOffer
        let owed = store.liquidatorOwed
        if offer != nil || owed >= 0.01 {
            DetailBox(title: "Overstock buyer") {
                if let message { Text(message).font(.caption).foregroundStyle(Theme.orange) }
                if let o = offer {
                    let all = store.liquidatorQuote(.all)
                    Text("A liquidator wants your dead stock").font(.subheadline.weight(.semibold))
                    Text("Items in the store for \(Balance.deadStockDays) days or more: \(all.items) items worth \(money(all.market)) at market. It pays \(Int(Balance.liquidatorSealedShare * 100))% for sealed product and \(Int(Balance.liquidatorSinglesShare * 100))% for singles and slabs. The pickup is at once, and the pay comes \(Balance.liquidatorPayDays) days later. Answer by day \(o.lastDay + 1).")
                        .font(.caption).foregroundStyle(Theme.muted)
                    ForEach(LiquidatorScope.allCases) { scope in
                        let q = store.liquidatorQuote(scope)
                        Button("\(scope.rawValue) ·\u{00A0}\(q.items) item\(q.items == 1 ? "" : "s") ·\u{00A0}\(money(q.pay))") { message = store.acceptLiquidator(scope) }
                            .buttonStyle(PillStyle(prominent: scope == .all))
                            .disabled(q.items == 0)
                    }
                    Button("Decline") { store.declineLiquidator() }.buttonStyle(PillStyle())
                }
                if owed >= 0.01, let day = store.data.cardStore?.business?.liquidatorPayDay {
                    Text("The liquidator pays \(money(owed)) on day \(day + 1).").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
            }
        }
    }
}
