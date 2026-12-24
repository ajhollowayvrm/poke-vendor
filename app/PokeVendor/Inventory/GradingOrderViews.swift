import SwiftUI

/// The decisions of one card at a grader: its grade, the rush, the deadline help, the pre-listing, and the show plan
/// (docs/WHOLE_GAME_EXPANSION_PLAN.md, section G). It sits in the Status box of the card.
struct GradingCardBox: View {
    @Environment(GameStore.self) private var store
    let card: OwnedCard
    let orderID: UUID

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let order = store.gradingOrder(orderID) { GradingOrderBody(order: order) }
            if card.gradesReady == true {
                if card.isKnownFake {
                    Text("Flagged as counterfeit. It comes back with no new grade.").font(.subheadline).foregroundStyle(Theme.orange)
                } else {
                    let after = store.postedCard(card)
                    Text("Graded \(after.grade?.label ?? "") ·\u{00A0}worth \(money(store.seenPrice(of: after)))").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.cyan)
                    preListing(after)
                    plan
                }
            }
        }
    }

    @ViewBuilder private func preListing(_ after: OwnedCard) -> some View {
        if let p = store.preListing(card.id) {
            Text("\(p.soldDay == nil ? "Pre-listed" : "Sold") on eBay for \(money(p.price)) ·\u{00A0}ships on day \(p.shipsOnDay + 1)").font(.subheadline)
            CostLine(card.id, offer: store.saleNet(p.price, .ebay, id: card.id) - (card.gradeFee ?? 0))
            if p.soldDay == nil {
                Button("Cancel the pre-listing") { store.cancelPreListing(card.id) }.buttonStyle(.borderedTap)
            } else {
                Text("The money comes when the card is home and ships.").font(.caption).foregroundStyle(Theme.muted)
            }
        } else {
            let price = store.preListPrice(card)
            Button("Pre-list on eBay ·\u{00A0}\(money(price))") { store.preList(card.id) }
                .buttonStyle(.borderedTap)
                .disabledWhy(store.preListBlock(card))
            // The bill is known now, so the profit counts the grading fee and the upcharge.
            CostLine(card.id, offer: store.saleNet(price, .ebay, id: card.id) - (card.gradeFee ?? 0))
            if let fee = card.gradeFee, fee > 0 {
                Text("The profit counts \(money(fee)) of grading cost.").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
        }
    }

    @ViewBuilder private var plan: some View {
        if store.preListing(card.id) == nil {
            let shows = store.plannableShows(card)
            if let id = card.showPlan, let show = store.show(id) {
                HStack {
                    Text("Planned for \(show.name), day \(show.startDay + 1)").font(.subheadline)
                    Spacer()
                    Button("Clear") { store.planShow(card.id, nil) }.font(.caption)
                }
            } else if !shows.isEmpty {
                Menu("Plan it for a show") {
                    ForEach(shows) { show in Button("\(show.name) ·\u{00A0}day \(show.startDay + 1)") { store.planShow(card.id, show.id) } }
                }
                .font(.subheadline)
            }
        }
    }
}

/// The grades day, the deadline help, and the rush of one order.
struct GradingOrderBody: View {
    @Environment(GameStore.self) private var store
    let order: GradingOrder
    @State private var rush: RushOption?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            let post = order.cards.compactMap(\.gradesDay).max()
            if order.isReady {
                Text("The grades are in.").font(.subheadline)
            } else if let post {
                Text("Grades post on day \(post + 1), in \(dayCount(max(1, post - store.day)))").font(.subheadline)
            }
            ForEach(store.deadlineLines(back: store.day + order.daysLeft), id: \.self) { Text($0).font(.caption).foregroundStyle(Theme.muted) }
            if let block = store.rushBlock(order) {
                if !order.isReady { Text(block).font(.caption).foregroundStyle(Theme.muted) }
            } else {
                Menu("Rush the order") {
                    ForEach(store.rushOptions(order)) { o in
                        Button("\(o.tier.name) ·\u{00A0}+\(money(o.cost)) ·\u{00A0}back in \(dayCount(o.days))") { rush = o }
                    }
                }
                .font(.subheadline)
                Text("The rush closes when the grades post.").font(.caption).foregroundStyle(Theme.muted)
            }
        }
        .confirmationDialog("Rush \(order.cards.count) card\(order.cards.count == 1 ? "" : "s")?", isPresented: Binding(get: { rush != nil }, set: { if !$0 { rush = nil } }),
                            titleVisibility: .visible, presenting: rush) { o in
            Button("Rush to \(o.tier.name) for \(money(o.cost))") { store.rushOrder(order.id, to: o.tier.name) }
                .disabled(!order.company.billsOnReturn && !store.canPay(o.cost, from: store.gradingAccount))
            Button("Cancel", role: .cancel) {}
        } message: { o in
            Text(order.company.billsOnReturn ? "The cost goes on the bill. The cards come back in \(dayCount(o.days))."
                 : "You pay now. The cards come back in \(dayCount(o.days)).")
        }
    }
}

/// Every order at a grader, soonest first.
struct GradingOrdersView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let orders = store.gradingOrders
        List {
            if orders.isEmpty {
                Text("No cards are at a grader.").foregroundStyle(Theme.muted).listRowBackground(Theme.surface)
            }
            ForEach(orders) { order in
                Section("\(order.company.rawValue) \(order.tier) ·\u{00A0}back in \(dayCount(order.daysLeft))") {
                    if let bill = store.gradingBills.first(where: { $0.id == order.id }) {
                        Text("Bill \(money(bill.amount))\(bill.upcharge.map { ", with \(money($0)) of upcharges" } ?? "")").font(.subheadline.monospacedDigit())
                    }
                    GradingOrderBody(order: order)
                    ForEach(order.cards) { card in
                        ZoomLink(to: .card(card.id)) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(card.print.name).font(.subheadline)
                                    if store.preListing(card.id) != nil { Text("Pre-listed").font(.caption).foregroundStyle(Theme.cyan) }
                                    if card.showPlan != nil { Text("Planned for a show").font(.caption).foregroundStyle(Theme.cyan) }
                                }
                                Spacer()
                                if card.gradesReady == true {
                                    let after = store.postedCard(card)
                                    Text(card.isKnownFake ? "Counterfeit" : after.grade?.label ?? "").font(.subheadline.monospacedDigit())
                                }
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                }
                .listRowBackground(Theme.surface)
            }
        }
        .navyForm()
        .navigationTitle("At the graders")
        .navigationBarTitleDisplayMode(.inline)
    }
}
