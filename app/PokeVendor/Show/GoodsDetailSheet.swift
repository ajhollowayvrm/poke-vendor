import SwiftUI

/// The full details of a card or a slab for sale: the big image, the prices, every graded price, the condition that
/// the player can read, and what the player already owns. A tap on a card row at a vendor's table opens it (GoodsRow).
struct GoodsDetailSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let item: VendorItem
    let canAfford: Bool
    /// Nil: the player cannot buy this one piece (a piece of a lot, an auction lot), so the sheet shows no "Buy" button.
    var buy: (() -> Void)?
    /// Nil: the seller does not take offers, so the sheet shows no "Ask for a deal" button.
    var ask: (() -> Void)?
    /// The price of the buy button, when the seller's price is not the item's price (a hunting place).
    var price: Double?
    /// Why the spotter marked the item (Model/Spotter.swift). Nil: no mark.
    var spotter: String? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                if case .sealed(let product) = item.goods {
                    sealedBody(product)
                } else if let card = Card(item.goods) {
                    VStack(spacing: 14) {
                        picture(card).shadow(color: .black.opacity(0.5), radius: 10, y: 6)
                        header(card)
                        if item.looksOff { LooksOffLine(sealed: false) }
                        ErrorLine(goods: item.goods)
                        SpotterLine(reason: spotter)
                        prices(card)
                        if let condition = card.condition {
                            ConditionBox(condition: condition, toolOffer: false)
                        } else if let grade = card.grade {
                            DetailBox(title: "Grade") {
                                Text("\(grade.label). The label shows the overall grade. A crack and a regrade can come back higher or lower.")
                                    .font(.subheadline).foregroundStyle(Theme.muted)
                            }
                        }
                        owned(card)
                    }
                    .padding(16)
                }
            }
            .background(Theme.background.ignoresSafeArea())
            // A pinned footer must not cover the last control: the scroll ends 24 pt above it.
            .contentMargins(.bottom, 24, for: .scrollContent)
            .safeAreaInset(edge: .bottom) { if buy != nil || ask != nil { actions } }
            .navigationTitle(Card(item.goods)?.print.name ?? item.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }

    /// A sealed product: the picture, the prices, and how many the player owns.
    private func sealedBody(_ product: Product) -> some View {
        VStack(spacing: 14) {
            ProductImage(url: item.image, setName: item.name)
                .frame(width: 180, height: 180)
                .shadow(color: .black.opacity(0.5), radius: 10, y: 6)
            VStack(spacing: 4) {
                Text(item.name).font(.title2.bold()).multilineTextAlignment(.center)
                if let slug = item.slug { Text(SetLibrary.set(slug).name).font(.subheadline).foregroundStyle(Theme.muted) }
            }
            if item.looksOff { LooksOffLine(sealed: true) }
            DetailBox(title: "Prices") {
                row("THEIR PRICE", money(item.price), big: true, color: (item.market ?? .infinity) > item.price ? Theme.green : Theme.text)
                if let market = item.market { row("MARKET", money(market)) }
            }
            let owned = store.data.sealed.filter { $0.productID == product.id }.count
            DetailBox(title: "Your collection") {
                Text(owned == 0 ? "You own none of this product." : "You own \(owned) sealed.").font(.subheadline)
            }
        }
        .padding(16)
    }

    /// A single or a slab, in one shape for the sheet.
    private struct Card {
        let print: CardPrint
        let slug: String
        let condition: Condition?
        let grade: SlabGrade?

        init?(_ goods: VendorGoods) {
            switch goods {
            case .single(let p, let s, let c): (print, slug, condition, grade) = (p, s, c, nil)
            case .slab(let p, let s, let g): (print, slug, condition, grade) = (p, s, nil, g)
            case .sealed, .mystery: return nil
            }
        }
    }

    @ViewBuilder private func picture(_ card: Card) -> some View {
        if let grade = card.grade {
            SlabView(image: card.print.image, name: card.print.name, grade: grade).frame(width: 200)
        } else {
            RemoteCardImage(url: card.print.image.flatMap(URL.init(string:)), name: card.print.name)
                .aspectRatio(63.0 / 88.0, contentMode: .fit)
                .frame(width: 220)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func header(_ card: Card) -> some View {
        VStack(spacing: 4) {
            Text(card.print.name).font(.title2.bold())
            Text(card.print.setName(card.slug)).font(.subheadline).foregroundStyle(Theme.muted)
            Text("\(card.print.rarityName(in: card.slug)) ·\u{00A0}\(card.print.shownVariant) ·\u{00A0}\(card.print.num)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(Theme.muted)
            if let grade = card.grade {
                Text(grade.label).font(.headline).foregroundStyle(Theme.cyan)
            }
        }
    }

    private func prices(_ card: Card) -> some View {
        DetailBox(title: "Prices") {
            // A card with no price (a trader's card, a piece of a collection) shows no price row.
            if item.price > 0 {
                row("THEIR PRICE", money(item.price), big: true,
                    color: (item.seen ?? .infinity) > item.price ? Theme.green : Theme.text)
            }
            if let seen = item.seen {
                row(card.grade == nil ? "THIS COPY" : "THIS SLAB", quoteText(seen, spread: item.quoteSpread),
                    note: card.grade == nil && card.print.seenMarketEstimated ? "est." : nil)
            }
            // The worn copy's market is a share of the Near Mint price.
            if let condition = card.condition, condition.wear != .nearMint, card.print.market != nil {
                row("NEAR MINT", quoteText(Quotes.price(of: card.print), spread: card.print.quoteSpread()))
            }
            if card.grade != nil, card.print.market != nil {
                row("RAW", quoteText(Quotes.price(of: card.print), spread: card.print.quoteSpread()))
            }
            GradedPricesGrid(print: card.print)
        }
    }

    /// The copies the player owns, and the master set.
    private func owned(_ card: Card) -> some View {
        let same = { (c: OwnedCard) in
            c.print.num == card.print.num && c.print.name == card.print.name && c.print.variant == card.print.variant && c.setSlug == card.slug
        }
        let raw = store.data.raw.filter(same).count
        let slabs = store.data.slabs.filter(same).count
        let needed = GameStore.needed(store.masterSetNeeds([card.slug]), card.print, slug: card.slug)
        return DetailBox(title: "Your collection") {
            Text(raw + slabs == 0 ? "You own no copy of this card."
                 : "You own \(raw) raw and \(slabs) graded cop\(raw + slabs == 1 ? "y" : "ies").")
                .font(.subheadline)
            if needed {
                HStack(spacing: 6) {
                    MasterSetTag()
                    Text("Your master set needs this card.").font(.caption).foregroundStyle(Theme.muted)
                }
            }
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            if let buy {
                Button {
                    dismiss()
                    buy()
                } label: { Text("Buy ·\u{00A0}\(money(price ?? item.price))").frame(maxWidth: .infinity) }
                    .primaryButton()
                    .disabled(!canAfford)
            }
            if let ask {
                Button(item.askedForDeal ? "Asked" : "Ask for a deal", action: ask)
                    .buttonStyle(.borderedTap)
                    .disabled(item.askedForDeal)
            }
        }
        .controlSize(.large)
        .padding(16)
        .pinnedFooter()
    }

    private func row(_ label: String, _ value: String, big: Bool = false, color: Color = Theme.text, note: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
            Spacer()
            if let note { Text(note).font(.caption).foregroundStyle(Theme.muted) }
            Text(value)
                .font(big ? .title3.monospaced().weight(.semibold) : .subheadline.monospaced())
                .foregroundStyle(color)
        }
    }
}

extension VendorGoods {
    /// A card, a slab, or a sealed product has details to open. A mystery pack has none.
    var hasCardDetails: Bool {
        switch self {
        case .single, .slab, .sealed: true
        case .mystery: false
        }
    }
}

/// The small arrow at the end of a row that opens the details of a card, a slab, or a sealed product.
struct GoodsChevron: View {
    let goods: VendorGoods

    var body: some View {
        // A row with no details keeps the chevron width, so the prices line up down the list.
        Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted).padding(.top, 4)
            .opacity(goods.hasCardDetails ? 1 : 0)
    }
}

private struct GoodsDetailTap: ViewModifier {
    let item: VendorItem
    let price: Double?
    let canAfford: Bool
    let buy: (() -> Void)?
    let ask: (() -> Void)?
    @State private var open = false

    func body(content: Content) -> some View {
        // A tap on a card or a slab opens its details. A button in the row keeps its own tap.
        content
            .contentShape(Rectangle())
            .onTapGesture { if item.goods.hasCardDetails { open = true } }
            .sheet(isPresented: $open) {
                GoodsDetailSheet(item: item, canAfford: canAfford, buy: buy, ask: ask, price: price)
            }
    }
}

extension View {
    /// A tap on the row opens the details of a card or a slab, with the full condition. Pass `buy: nil` when the player
    /// cannot buy this one piece. Add `GoodsChevron` at the end of the row.
    func goodsDetailTap(item: VendorItem, price: Double? = nil, canAfford: Bool = false,
                        buy: (() -> Void)? = nil, ask: (() -> Void)? = nil) -> some View {
        modifier(GoodsDetailTap(item: item, price: price, canAfford: canAfford, buy: buy, ask: ask))
    }
}
