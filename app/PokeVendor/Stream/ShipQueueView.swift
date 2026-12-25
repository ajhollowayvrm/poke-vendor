import SwiftUI

/// The Rip & Ship ship queue: every ripped order that waits for its label (docs/06-social-media.md, Rip & Ship).
struct ShipQueueView: View {
    @Environment(GameStore.self) private var store
    @State private var message: String?

    var body: some View {
        let orders = store.ordersToShip.sorted { store.shipByDay($0) < store.shipByDay($1) }
        let fit = Int((store.hoursLeft * 60 / store.ripShipShipMinutes).rounded(.down))
        ScrollView {
            LazyVStack(spacing: 12) {
                rules
                if let message { Banner(text: message, color: Theme.orange) }
                if orders.isEmpty {
                    Text("Nothing to ship.").font(.subheadline).foregroundStyle(Theme.muted).padding(.top, 20)
                }
                ForEach(orders) { order in card(order) }
                if orders.count > 1 { shipAll(orders) }
                // A break gives many orders: ship the ones that fit in the day.
                if fit > 0, fit < orders.count {
                    Button("Ship the \(fit) that fit today") { message = store.shipRipShipOrders(orders.prefix(fit).map(\.id)) }
                        .buttonStyle(.borderedTap)
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Ship queue")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var rules: some View {
        DetailBox(title: "Rip & Ship") {
            Text("Ship within \(Balance.ripShipDeadlineDays) days. From day \(Balance.ripShipDeadlineDays + 1) the buyer can call you out. On day \(Balance.ripShipCancelDays) Whatnot takes the money back and gives you a strike. 2 strikes in \(Balance.whatnotStrikeBanWindow) days bring a \(Balance.whatnotStrikeBanDays / 7)-week ban. 3 strikes in \(Balance.whatnotStrikeCloseWindow) days end Rip & Ship.")
                .font(.caption).foregroundStyle(Theme.muted)
            Text("Strikes in the last \(Balance.whatnotStrikeCloseWindow) days: \(store.recentStrikes)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(store.recentStrikes > 0 ? Theme.orange : Theme.muted)
            if store.data.ripShip.ripShipClosed {
                Text("Whatnot ended your Rip & Ship access.").font(.caption).foregroundStyle(Theme.orange)
            } else if store.whatnotBanned {
                Text("Whatnot banned you until day \((store.data.ripShip.bannedUntil ?? 0) + 1).").font(.caption).foregroundStyle(Theme.orange)
            }
            Text("\(formatHours(store.hoursLeft)) left today. Each order takes \(Int(store.ripShipShipMinutes)) minutes.")
                .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
        }
    }

    private func card(_ order: RipShipOrder) -> some View {
        let by = store.shipByDay(order)
        let color = store.day > by ? Color.red : store.day == by ? Theme.orange : Theme.green
        let top = order.cards.sorted(byKey: { store.seenPrice(of: $0) }, by: >).prefix(3)
        let bulk = order.bulk.reduce(0) { $0 + $1.cards.count }
        return DetailBox(title: "\(order.buyer) ·\u{00A0}sold day \(order.soldDay + 1)") {
            HStack {
                Text(order.itemName).font(.subheadline).lineLimit(2)
                Spacer()
                Text(money(order.price)).font(.subheadline.monospaced())
            }
            ForEach(Array(top)) { c in
                HStack {
                    Text(c.print.name).font(.caption).lineLimit(1)
                    Spacer()
                    Text(quoteText(store.seenPrice(of: c), spread: c.quoteSpread)).font(.caption.monospaced()).foregroundStyle(Theme.muted)
                }
            }
            if bulk > 0 { Text("and \(bulk) bulk cards").font(.caption).foregroundStyle(Theme.muted) }
            if !order.loose.isEmpty {
                Text("\(order.loose.count) sealed pack\(order.loose.count == 1 ? "" : "s") ship too").font(.caption).foregroundStyle(Theme.muted)
            }
            if order.breakID != nil {
                Text(store.slotOrderSupplies(order.cards).map { "\($0.1) \($0.0.single)" }.joined(separator: " ·\u{00A0}"))
                    .font(.caption2).foregroundStyle(Theme.muted)
            }
            HStack {
                Text(store.day > by ? "Late ·\u{00A0}was due day \(by + 1)" : "Ship by day \(by + 1)")
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundStyle(color)
                Spacer()
                Button("Ship") { message = store.shipRipShipOrders([order.id]) }
                    .buttonStyle(PillStyle())
            }
        }
    }

    private func shipAll(_ orders: [RipShipOrder]) -> some View {
        Button {
            message = store.shipRipShipOrders(orders.map(\.id))
        } label: {
            Text("Ship all ·\u{00A0}\(orders.count * Int(store.ripShipShipMinutes)) min").frame(maxWidth: .infinity)
        }
        .primaryButton()
        .controlSize(.large)
    }
}
