import SwiftUI

/// The gray market: the plug sells full hot cases for full prepayment (docs/12-acquiring-product.md, The plug). It shows
/// inside the distributor screen, and it is the only supplier screen for a player with no wholesale yet.
struct PlugSection: View {
    @Environment(GameStore.self) private var store
    @State private var cases: [String: Int] = [:]
    @State private var confirm: WholesaleOffer?
    @State private var message: String?

    var body: some View {
        let plug = store.data.plug
        let name = plug.name ?? "The plug"
        VStack(spacing: 12) {
            DetailBox(title: "Gray market ·\u{00A0}\(name)") {
                Text("Prepaid. No invoice. Full cases only. The plug can vanish with your money, ship short, ship resealed boxes, or ship stolen stock.")
                    .font(.caption).foregroundStyle(Theme.muted)
                if store.plugOpen {
                    Text("Clean orders: \(plug.cleanOrders). Risk on a \(money(2000)) order: about \(Int((store.plugVanishChance(total: 2000) * 100).rounded()))%.")
                        .font(.caption.monospacedDigit())
                } else {
                    Text("The plug stopped answering. A new plug can message you later.").font(.caption).foregroundStyle(Theme.orange)
                }
                if store.plugOpen {
                    Text(store.plugFrontBlock() ?? "Front: take one order of up to \(money(Balance.plugFrontMax)) with nothing paid now. You pay \(Balance.plugFrontDays) days after the cases come, in cash. If the order vanishes, you owe nothing. If the police seize it, you still owe. An unpaid front ends the plug for the run, and the plug posts about you.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                if let message { Banner(text: message, color: Theme.cyan, icon: "info.circle.fill") }
            }
            .overlay(Rectangle().stroke(Theme.orange.opacity(0.5)))
            if store.plugOpen {
                let offers = store.plugOffers
                if offers.isEmpty {
                    EmptyTab(text: "Nothing hot right now.")
                }
                ForEach(offers) { offer in offerRow(offer) }
            }
            if !plug.orders.isEmpty {
                DetailBox(title: "Your plug orders") {
                    ForEach(plug.orders.reversed()) { order in
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text("\(order.cases) × \(order.productName)").font(.subheadline).lineLimit(2)
                                Spacer()
                                Text(money(order.total)).font(.subheadline.monospaced())
                            }
                            Text("Risk taken \(Int((order.vanishChance * 100).rounded()))% ·\u{00A0}\(state(order))")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(order.state == .vanished || order.state == .seized ? Theme.orange : Theme.muted)
                            if order.fronted == true, let owed = order.frontOwed, owed >= 0.005 {
                                HStack {
                                    Text(order.frontDueDay.map { "Fronted ·\u{00A0}you owe \(money(owed)) ·\u{00A0}pay by day \($0 + 1)" } ?? "You owe \(money(owed)). The plug is gone.")
                                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.orange)
                                    Spacer()
                                    Button("Pay \(money(owed))") { store.payPlugFront(order.id) }
                                        .buttonStyle(PillStyle()).disabled(store.data.cash < owed - 0.001)
                                }
                            } else if order.fronted == true, order.state == .waiting {
                                Text("Fronted ·\u{00A0}nothing paid yet").font(.caption).foregroundStyle(Theme.muted)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .confirmationDialog("Prepay the plug?", isPresented: Binding(isPresent: $confirm), titleVisibility: .visible, presenting: confirm) { offer in
            let n = min(cases[offer.id] ?? 1, Balance.plugMaxCases)
            Button("Send \(money(offer.casePrice * Double(n))) to \(name)", role: .destructive) {
                message = store.orderFromPlug(offer, cases: n) ?? "Paid. \(name) says it comes in \(Balance.plugDeliveryDays.lowerBound) to \(Balance.plugDeliveryDays.upperBound) days."
            }
            Button("Cancel") {}
        } message: { offer in
            let n = min(cases[offer.id] ?? 1, Balance.plugMaxCases)
            Text("Send \(money(offer.casePrice * Double(n))) to \(name) now? You get nothing back if the plug vanishes.")
        }
    }

    private func offerRow(_ offer: WholesaleOffer) -> some View {
        let n = min(cases[offer.id] ?? 1, Balance.plugMaxCases)
        let total = offer.casePrice * Double(n)
        return HStack(alignment: .top, spacing: 12) {
            ProductImage(url: offer.product.image, setName: offer.product.name).frame(width: 50, height: 64)
            VStack(alignment: .leading, spacing: 4) {
                Text(offer.product.name).font(.subheadline.weight(.medium)).lineLimit(2)
                Text("Case of \(offer.caseSize) ·\u{00A0}\(money(offer.unitPrice)) each ·\u{00A0}case mkt \(money(offer.caseMarket))")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                Stepper("\(n) case\(n == 1 ? "" : "s") ·\u{00A0}\(money(total))", value: Binding(get: { n }, set: { cases[offer.id] = $0 }), in: 1...Balance.plugMaxCases)
                    .font(.caption)
                Text("Vanish risk on this order: \(Int((store.plugVanishChance(total: total) * 100).rounded()))%")
                    .font(.caption2.monospacedDigit()).foregroundStyle(Theme.orange)
                Button("Prepay") { confirm = offer }
                    .buttonStyle(PillStyle(prominent: true))
                    .accessibilityIdentifier("plugPrepay")
                    .tint(Theme.orange)
                    .disabled(!store.canAffordBuy(total) || total > Balance.plugMaxOrder)
                if store.plugFrontBlock() == nil {
                    Button("Take it on a front ·\u{00A0}pay in \(Balance.plugFrontDays) days") {
                        message = store.orderFromPlug(offer, cases: n, front: true) ?? "\(store.data.plug.name ?? "The plug") fronted it. Nothing paid now. Pay \(Balance.plugFrontDays) days after the cases come."
                    }
                    .buttonStyle(PillStyle())
                    .disabledWhy(total > Balance.plugFrontMax + 0.005 ? "The plug fronts up to \(money(Balance.plugFrontMax))." : nil)
                }
            }
        }
        .padding(12)
        .background(Theme.surface)
        .framed()
    }

    private func state(_ o: PlugOrder) -> String {
        switch o.state {
        case .waiting: "Due day \(o.arrivesDay + 1)"
        case .delivered: "Delivered: \(o.shippedUnits ?? 0) of \(o.cases * o.caseUnits) units"
        case .vanished: "Vanished: \(money(o.total)) lost"
        case .seized: "Seized by police"
        }
    }
}
