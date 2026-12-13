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
                    Button("Decline") { store.declineContract(o.id) }.buttonStyle(.borderedTap)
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
                    if c.hotAsk == true {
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
