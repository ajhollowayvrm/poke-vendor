import SwiftUI

/// Everything that waits for the player, in sections, each item with its deadline and its button
/// (docs/69-ui-audit.md, problem 1). The list comes from `GameStore.inboxItems()`.
struct InboxView: View {
    @Environment(GameStore.self) private var store
    @State private var favorResult: String?
    @State private var billResult: String?

    var body: some View {
        let items = store.inboxItems()
        let must = items.filter(\.mustAnswer).count
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                Text(items.isEmpty ? "Nothing waits for you."
                     : "\(items.count) item\(items.count == 1 ? "" : "s") wait\(items.count == 1 ? "s" : "")"
                        + (must > 0 ? ". \(must) need\(must == 1 ? "s" : "") an answer before End Day." : "."))
                    .font(.subheadline)
                    .foregroundStyle(items.isEmpty ? Theme.muted : Theme.text)
                ForEach(InboxItem.Section.allCases, id: \.self) { section in
                    let rows = items.filter { $0.section == section }
                    if !rows.isEmpty { sectionView(section, rows) }
                }
                waitingOnBuyers
                ZoomLink(to: .messages) {
                    HStack {
                        Text("All messages and your reputation").font(.subheadline)
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption)
                    }
                    .foregroundStyle(Theme.cyan)
                    .tapTarget()
                }
                .buttonStyle(RowPressStyle())
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Inbox")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { for m in store.openMessages { store.markRead(m.id) } }
        .walkerMarker("route:inbox")
    }

    @ViewBuilder private func sectionView(_ section: InboxItem.Section, _ rows: [InboxItem]) -> some View {
        if section == .messages {
            VStack(alignment: .leading, spacing: 10) {
                GroupHeader(title: "\(section.title.uppercased()) · \(rows.count)")
                ForEach(rows) { item in
                    if case .message(let id) = item.kind, let m = store.message(id) { MessageCard(message: m) }
                }
            }
        } else {
            DetailBox(title: "\(section.title) · \(rows.count)") {
                ForEach(rows) { item in
                    row(item)
                    if item.id != rows.last?.id { Divider().overlay(Theme.line) }
                }
                if section == .favors, let favorResult, !favorResult.isEmpty {
                    Text(favorResult).font(.caption).foregroundStyle(Theme.cyan)
                }
                if section == .bills, let billResult, !billResult.isEmpty {
                    Text(billResult).font(.caption).foregroundStyle(Theme.cyan)
                }
            }
        }
    }

    private func row(_ item: InboxItem) -> some View {
        let late = item.lastDay.map { $0 <= store.day } ?? false
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(item.title).font(.subheadline.weight(.semibold)).lineLimit(2)
                Spacer()
                if !item.when.isEmpty {
                    Text(item.when).font(.caption.monospacedDigit()).foregroundStyle(late && item.mustAnswer ? Theme.orange : Theme.muted)
                }
            }
            if !isFavor(item) {
                Text(item.detail).font(.caption).foregroundStyle(Theme.muted)
            }
            actions(item)
        }
        .padding(.vertical, 4)
    }

    private func isFavor(_ item: InboxItem) -> Bool {
        if case .favor = item.kind { return true }
        return false
    }

    @ViewBuilder private func actions(_ item: InboxItem) -> some View {
        switch item.kind {
        case .bestOffer(let id):
            if let o = store.data.bestOffers.first(where: { $0.id == id }) { BestOfferRow(offer: o) }
        case .fbOffer(let id):
            if let o = store.data.fbOffers.first(where: { $0.id == id }) {
                Text("Meetup \(o.meetupDay == store.day ? "today" : "on day \(o.meetupDay + 1)") ·\u{00A0}1 hour ·\u{00A0}cash.")
                    .font(.caption).foregroundStyle(Theme.muted)
                AdaptiveRow(spacing: 8) {
                    Button("Accept \(money(o.offer))") { store.acceptFBOffer(o.id) }.buttonStyle(PillStyle(prominent: true)).tint(Theme.green)
                    Button("Decline") { store.declineFBOffer(o.id) }.buttonStyle(PillStyle())
                }
            }
        case .message:
            EmptyView()
        case .favor(let id):
            if let f = store.favor(id) { FavorRow(favor: f, result: $favorResult) }
        case .gradingBill(let id):
            if let bill = store.gradingBills.first(where: { $0.id == id }) {
                let ok = store.canPay(bill.amount, from: store.gradingAccount)
                Button("Pay \(money(bill.amount))") {
                    billResult = store.payGradingBill(id) ? nil : "You cannot pay it now."
                }
                .buttonStyle(PillStyle(prominent: true))
                .disabled(!ok)
                if !ok { Text("You have \(money(store.cash)).").font(.caption).foregroundStyle(Theme.orange) }
            }
        case .show(let id):
            if let show = store.show(id) {
                AdaptiveRow(spacing: 8) {
                    if store.data.vendorKit {
                        Button("Book ·\u{00A0}\(money(show.tableFee))") { store.bookTable(id) }
                            .buttonStyle(PillStyle(prominent: true))
                            .disabled(!store.canBook(show))
                    }
                    ZoomLink(to: .show(id)) { Text(store.data.vendorKit ? "Details" : "Open") }
                        .buttonStyle(PillStyle())
                }
                if !store.data.vendorKit {
                    Text("You need a vendor kit to book a table.").font(.caption).foregroundStyle(Theme.orange)
                } else if !store.canAfford(show.tableFee) {
                    Text("\(store.payWithCard ? "You can spend" : "You have") \(money(store.spendable)).").font(.caption).foregroundStyle(Theme.orange)
                }
            }
        case .lot(let id):
            Button("Take down") { store.removeLot(id) }.buttonStyle(PillStyle())
        case .open(let route, let button):
            ZoomLink(to: route) { Text(button) }
                .buttonStyle(PillStyle(prominent: true))
        }
    }

    /// Counters that wait for a buyer. They need no answer, so they are not in the count.
    @ViewBuilder private var waitingOnBuyers: some View {
        let countered = store.counteredBestOffers
        if !countered.isEmpty {
            DetailBox(title: "Waiting on buyers · \(countered.count)") {
                ForEach(countered) { o in
                    HStack {
                        Text(o.itemName).font(.subheadline).lineLimit(1)
                        Spacer()
                        Text("Counter \(money(o.counter ?? 0)) ·\u{00A0}answers at End Day")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Theme.muted)
                    }
                }
            }
        }
    }
}
