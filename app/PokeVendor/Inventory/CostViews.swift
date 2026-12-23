import SwiftUI

/// What the player paid for their own items, on every screen that can sell, trade, or give them away.
/// `offer` is what the player gets for the item or the items at this price. It shows the gain or the loss.
/// A tap opens `OwnedSheet`, with all the data of the item.
struct CostLine: View {
    @Environment(GameStore.self) private var store
    let ids: [UUID]
    var offer: Double?
    @State private var open: OwnedRef?

    init(_ id: UUID, offer: Double? = nil) { (ids, self.offer) = ([id], offer) }
    /// A deal for more than one item: the sum of the costs. A tap opens the list.
    init(ids: [UUID], offer: Double? = nil) { (self.ids, self.offer) = (ids, offer) }

    var body: some View {
        let owned = ids.filter { store.card($0) != nil || store.sealedItem($0) != nil }
        if !owned.isEmpty {
            let paid = owned.reduce(0) { $0 + (store.paidFor($1) ?? 0) }
            HStack(spacing: 4) {
                Text(label(owned, paid: paid)).foregroundStyle(Theme.muted)
                if let offer {
                    Text(signedMoney(offer - paid)).foregroundStyle(offer - paid >= -0.005 ? Theme.green : Theme.orange)
                }
                Image(systemName: "info.circle").foregroundStyle(Theme.cyan)
            }
            .font(.caption.monospacedDigit())
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.vertical, 3)
            .contentShape(Rectangle())
            // A tap gesture, not a button: many rows are buttons themselves, and this tap must not pick the row.
            .onTapGesture { open = OwnedRef(ids: owned) }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .sheet(item: $open) { OwnedSheet(ids: $0.ids, offer: offer) }
        }
    }

    private func label(_ owned: [UUID], paid: Double) -> String {
        if owned.count > 1 { return "\(owned.count) items ·\u{00A0}paid \(money(paid))" }
        if let card = store.card(owned[0]), card.isPulled {
            return card.paid == nil ? "Pulled ·\u{00A0}paid \(money(0))" : "Pulled ·\u{00A0}cost \(money(paid))"
        }
        return "Paid \(money(paid))"
    }
}

extension GameStore {
    /// What a sale at `price` pays the player, after the fees, the postage, and the shipping that the buyer pays.
    func saleNet(_ price: Double, _ channel: Listing.Channel, id: UUID, insured: Bool = false) -> Double {
        let c = saleCosts(price: price, channel: channel, sealed: sealedItem(id) != nil, insured: insured)
        return price + c.shippingPaid - c.fees - c.shipping - c.insurance
    }
}

private struct OwnedRef: Identifiable {
    let ids: [UUID]
    var id: [UUID] { ids }
}

/// All the data of the player's own items. It only reads: a deal can be open behind it.
struct OwnedSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let ids: [UUID]
    var offer: Double?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if ids.count > 1 {
                        DetailBox(title: "All \(ids.count) items") {
                            let paid = ids.reduce(0) { $0 + (store.paidFor($1) ?? 0) }
                            row("YOU PAID", money(paid))
                            if let offer { gain(offer: offer, paid: paid) }
                        }
                    }
                    ForEach(ids, id: \.self) { id in
                        if let card = store.card(id) {
                            cardBody(card, offer: ids.count == 1 ? offer : nil)
                        } else if let item = store.sealedItem(id) {
                            sealedBody(item, offer: ids.count == 1 ? offer : nil)
                        }
                    }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Your item\(ids.count == 1 ? "" : "s")")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }

    private func cardBody(_ card: OwnedCard, offer: Double?) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                CardOrSlab(image: card.print.image, name: card.print.name, grade: card.grade, subgrades: card.slabSubgrades, certID: card.id)
                    .frame(width: 70, height: 98)
                VStack(alignment: .leading, spacing: 3) {
                    Text(card.print.name).font(.headline)
                    Text(card.print.setName(card.setSlug)).font(.caption).foregroundStyle(Theme.muted)
                    Text("\(card.print.rarityName(in: card.setSlug)) ·\u{00A0}\(card.print.num)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    if let grade = card.grade { Text(grade.label).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.cyan) }
                }
                Spacer(minLength: 0)
            }
            DetailBox(title: "Your cost") {
                row(card.isPulled ? "PACK COST SHARE" : "YOU PAID", money(card.paid ?? 0))
                row(card.isPulled ? "PULLED ON" : "BOUGHT ON", "Day \(card.acquiredDay + 1)")
                if let origin = card.packOrigin { row("FROM", "\(origin.product), Edition \(origin.edition)") }
                row("MARKET NOW", quoteText(store.seenPrice(of: card), spread: card.quoteSpread))
                if let change = store.priceChange(of: card) { priceChange(change) }
                gain(offer: offer ?? store.seenPrice(of: card), paid: card.paid ?? 0, atMarket: offer == nil)
                if let trail = card.trail, !trail.isEmpty {
                    ForEach(Array(trail.suffix(4).enumerated()), id: \.offset) { _, line in
                        Text(line).font(.caption).foregroundStyle(Theme.muted)
                    }
                }
            }
            DetailBox(title: "Prices") {
                PriceTrendRow(print: card.print)
                GradedPricesGrid(print: card.print, errorKnown: card.errorKnown)
            }
            ConditionBox(card: card)
        }
    }

    private func sealedBody(_ item: SealedItem, offer: Double?) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                ProductImage(url: SetLibrary.product(item.productID, in: item.setSlug)?.image, setName: item.name)
                    .frame(width: 70, height: 90)
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.name).font(.headline)
                    Text("\(item.packs) pack\(item.packs == 1 ? "" : "s")").font(.caption).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
            }
            DetailBox(title: "Your cost") {
                row("YOU PAID", money(item.paid))
                row("FROM", item.packOrigin.map { "\($0.product), Edition \($0.edition)" } ?? item.source)
                row("ON", "Day \(item.acquiredDay + 1)")
                row("MARKET NOW", quoteText(store.seenPrice(of: item), spread: item.quoteSpread))
                if let change = store.priceChange(of: item) { priceChange(change) }
                gain(offer: offer ?? store.seenPrice(of: item), paid: item.paid, atMarket: offer == nil)
                if store.hasUpgrade(.evReadout), let product = SetLibrary.product(item.productID, in: item.setSlug) {
                    row("OPEN EV", money(store.expectedValue(of: product) * Double(item.caseUnits ?? 1)))
                }
            }
        }
    }

    private func priceChange(_ change: PriceChangeInfo) -> some View {
        row("SINCE DAY \(change.startDay + 1)", abs(change.change) < 0.005 ? "No change" : PriceChange.short(change),
            color: PriceChange.color(change.change))
    }

    private func gain(offer: Double, paid: Double, atMarket: Bool = false) -> some View {
        row(atMarket ? "GAIN AT MARKET" : "GAIN AT THIS PRICE", signedMoney(offer - paid),
            color: offer - paid >= -0.005 ? Theme.green : Theme.orange)
    }

    private func row(_ label: String, _ value: String, color: Color = Theme.text) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
            Spacer()
            Text(value).font(.subheadline.monospaced()).foregroundStyle(color).multilineTextAlignment(.trailing)
        }
    }
}
