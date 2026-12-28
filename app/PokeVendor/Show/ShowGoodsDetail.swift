import SwiftUI

/// The grading booth: pick a raw card, pay, and get the slab now (docs/20-card-shows.md, on-site grading).
struct GradingBoothSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let session: ShowSession

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("PSA, one tier: \(money(Balance.onSiteGradingFee)) a card, back in about 20 minutes of show time. A fake comes back flagged, and the fee is gone.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                .listRowBackground(Theme.surface)
                // Value sort by the number on the row, not by the true price.
                let cards = session.gradableCards.sorted { store.seenPrice(of: $0) > store.seenPrice(of: $1) }
                if cards.isEmpty {
                    Section("Your raw cards") { Text("No raw cards to grade.").foregroundStyle(Theme.muted) }
                        .listRowBackground(Theme.surface)
                } else {
                    SetListSections(title: "Your raw cards", items: cards, list: "show.booth", slug: \.setSlug) { card in
                        BoothCardRow(card: card) { session.gradeOnSite(card.id) }
                    }
                }
            }
            .navyForm()
            .navigationTitle("Grading booth")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

/// A raw card at the booth, with all that helps to decide on the fee: the set, the full condition, the raw and PSA 10
/// prices, what the player paid, and the grade estimate. A tap opens the details, with the big picture.
private struct BoothCardRow: View {
    @Environment(GameStore.self) private var store
    let card: OwnedCard
    let grade: () -> Void

    var body: some View {
        let goods = VendorGoods.single(card.print, slug: card.setSlug, condition: card.condition)
        let seen = store.seenPrice(of: card)
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top, spacing: 12) {
                RemoteCardImage(url: card.print.image.flatMap(URL.init(string:)), name: "")
                    .frame(width: 64, height: 89)
                    .clipShape(RoundedRectangle(cornerRadius: 3))
                VStack(alignment: .leading, spacing: 3) {
                    Text(card.print.name).font(.subheadline.weight(.semibold))
                    Text(card.print.listLine(card.setSlug)).font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
                    RawLooks(condition: card.condition)
                    ErrorLine(goods: goods)
                    Text("raw \(quoteText(seen, spread: card.quoteSpread))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    Psa10Line(print: card.print)
                    CostLine(card.id)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 8) {
                    Button("Grade", action: grade)
                        .buttonStyle(PillStyle(prominent: true))
                        .disabled(!store.canAfford(Balance.onSiteGradingFee))
                    GoodsChevron(goods: goods)
                }
            }
            if store.hasUpgrade(.gradeEstimate) {
                GradeForecastLines(condition: card.condition)
            }
        }
        .goodsDetailTap(item: VendorItem(goods: goods, price: 0, market: seen))
    }
}

/// The eyeball check caught something (docs/14-counterfeit-risk.md, Detection).
/// For an item on the player's table: what the player paid, the open EV of sealed product, and the PSA 10 price of a
/// raw card. The open EV needs the expected-value upgrade.
struct OwnedItemLines: View {
    @Environment(GameStore.self) private var store
    let item: ShowItem
    var offer: Double? = nil

    var body: some View {
        CostLine(item.id, offer: offer)
        switch item.kind {
        case .card:
            if let card = store.card(item.id) {
                if card.grade == nil { Psa10Line(print: card.print) }
            }
        case .sealed:
            if let owned = store.data.sealed.first(where: { $0.id == item.id }) {
                if let product = SetLibrary.product(owned.productID, in: owned.setSlug) {
                    OpenEVLine(product: product, market: item.quoted)
                }
            }
        }
    }
}

/// For an item that a visitor sells: the PSA 10 price of a raw card, or the open EV of sealed product.
struct GoodsValueLines: View {
    let goods: VendorGoods
    let market: Double

    var body: some View {
        switch goods {
        case .single(let print, _, _): Psa10Line(print: print)
        case .sealed(let product): OpenEVLine(product: product, market: market)
        case .slab, .mystery: EmptyView()
        }
    }
}

private struct InfoLine: View {
    let text: String
    var color = Theme.muted

    var body: some View {
        Text(text).font(.caption.monospacedDigit()).foregroundStyle(color)
    }
}

private struct Psa10Line: View {
    let print: CardPrint

    var body: some View {
        InfoLine(text: "PSA 10 \(Quotes.price(of: print, graded: "psa10").map { quoteText($0, spread: print.quoteSpread(graded: "psa10")) } ?? "—")\(print.seenGradedEstimated("psa10") ? " est." : "")")
    }
}

/// The open EV, green when it beats the market price of the sealed product. Hidden without the upgrade.
private struct OpenEVLine: View {
    @Environment(GameStore.self) private var store
    let product: Product
    let market: Double

    var body: some View {
        if store.hasUpgrade(.evReadout) {
            let ev = store.expectedValue(of: product)
            InfoLine(text: "Open EV \(money(ev))", color: ev >= market ? Theme.green : Theme.orange)
        }
    }
}

struct LooksOffLine: View {
    let sealed: Bool

    var body: some View {
        Label(sealed ? "Looks off ·\u{00A0}the wrap seam is wrong" : "Looks off ·\u{00A0}soft cardstock, flat colors", systemImage: "eye.trianglebadge.exclamationmark")
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.orange)
    }
}

/// The image of something for sale: a card, a slab, sealed product, or a mystery pack.
struct GoodsThumb: View {
    let goods: VendorGoods
    var contentsKey: String? = nil

    var body: some View {
        GoodsImage(item: VendorItem(goods: goods, price: 0, market: nil), contentsKey: contentsKey)
    }
}

/// A card that the other side gives in a trade: all that the player can read of it, the same as a card in their
/// binder. A tap opens the details, with the big picture and the full condition.
struct TraderCardRow: View {
    @Environment(GameStore.self) private var store
    let card: FloorListing

    var body: some View {
        let goods = VendorGoods.single(card.print, slug: card.setSlug, condition: card.condition)
        HStack(alignment: .top, spacing: 12) {
            RemoteCardImage(url: card.print.image.flatMap(URL.init(string:)), name: "")
                .frame(width: 64, height: 89)
                .clipShape(RoundedRectangle(cornerRadius: 3))
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(card.print.name).font(.subheadline.weight(.semibold))
                    if card.pc { Tag(text: "PC", color: Theme.green) }
                }
                GoodsDetail(goods: goods, tool: store.data.centeringTool)
                Text("worth \(quoteText(card.seenDeal, spread: card.quoteSpread))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                GoodsValueLines(goods: goods, market: card.seenDeal)
                if card.looksOff { LooksOffLine(sealed: false) }
            }
            Spacer(minLength: 0)
            GoodsChevron(goods: goods)
        }
        .goodsDetailTap(item: VendorItem(goods: goods, price: 0, market: card.market, looksOff: card.looksOff))
    }
}

/// One line under the name of something for sale: the set and condition, the grade, or the product kind.
struct GoodsDetail: View {
    let goods: VendorGoods
    let tool: Int

    var body: some View {
        switch goods {
        case .single(let print, let slug, let condition):
            Text(print.listLine(slug)).font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
            ConditionLine(condition: condition, tool: tool)
            ErrorLine(goods: goods)
            MasterHitLine(goods: goods)
        case .slab(_, let slug, let grade):
            Text("\(SetLibrary.set(slug).name) ·\u{00A0}\(grade.label)").font(.caption.weight(.semibold)).foregroundStyle(Theme.cyan)
            ErrorLine(goods: goods)
        case .sealed(let product):
            Text("Sealed ·\u{00A0}\(product.kind)").font(.caption).foregroundStyle(Theme.muted)
        case .mystery(let pack):
            Text(pack.detail).font(.caption).foregroundStyle(Theme.muted)
        }
    }
}
