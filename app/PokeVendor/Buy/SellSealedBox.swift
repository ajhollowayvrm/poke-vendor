import SwiftUI

/// The sealed sell list at a local place (docs/78-sell-sealed.md): one row for each product, one unit for each tap.
struct SellSealedList: View {
    @Environment(GameStore.self) private var store
    let shop: LocalStore
    @State private var result: String?

    var body: some View {
        let items = store.data.sealed.filter { $0.status.isSellable && !$0.setAside }
        let rows = stacks(items, key: store.stackKey).sorted(byKey: { store.seenPrice(of: $0.items[0]) }, by: >)
        VStack(alignment: .leading, spacing: 8) {
            Text(shop.sealedBuyNote).font(.caption).foregroundStyle(Theme.muted)
            if let want = store.sealedWantText(shop) { Text(want).font(.caption).foregroundStyle(Theme.cyan) }
            if let result { Banner(text: result, color: Theme.cyan) }
            if rows.isEmpty {
                Text("You have no sealed product to sell.").font(.subheadline).foregroundStyle(Theme.muted)
            }
            SetSections(items: rows, list: "shop.sellSealed", slug: { $0.items[0].setSlug }, count: { $0.items.count }) { stack in
                // One blocked copy does not block the others: the row sells the first copy that the shop takes.
                let item = stack.items.first { store.sealedOffer($0, at: shop).block == nil } ?? stack.items[0]
                let offer = store.sealedOffer(item, at: shop)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name + (stack.items.count > 1 ? " ×\(stack.items.count)" : "")).font(.subheadline).lineLimit(2)
                        Text("mkt \(quoteText(store.seenPrice(of: item), spread: item.quoteSpread))" + (offer.wanted ? " ·\u{00A0}wanted" : ""))
                            .font(.caption.monospacedDigit()).foregroundStyle(offer.wanted ? Theme.green : Theme.muted)
                        CostLine(item.id, offer: offer.block == nil ? offer.price : nil)
                        if let note = item.status.listedNote { Text(note).font(.caption2).foregroundStyle(Theme.orange) }
                    }
                    Spacer()
                    Button(offer.block ?? "Sell \(money(offer.price))") {
                        result = store.sellSealed(item.id, at: shop)
                        store.noteTripExtra(at: shop)
                    }
                    .buttonStyle(PillStyle())
                    .disabled(offer.block != nil)
                }
            }
        }
    }
}
