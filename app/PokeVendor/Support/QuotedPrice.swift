import SwiftUI

// The view side of the quotes (docs/55-quotes.md, "The screens"). A screen shows a quote as `quoteText`: a "~" in front
// when the spread is over 5%. The spread here is the shown spread: 0 with the flag off, 0 after a lookup, and half with
// the comps subscription. A screen that sorts or filters by price uses the quote too, so the order does not show the
// true price.

/// The text of a quoted price. "~$12.00" when the spread is over 5%, and "$12.00" when it is not.
func quoteText(_ value: Double, spread: Double) -> String {
    (spread > Quotes.tildeAbove ? "~" : "") + money(value)
}

/// The spread as a label for a detail screen, for example "±8%". Nil when the price is exact.
func spreadText(_ spread: Double) -> String? {
    spread > 0 ? "±\(Int((spread * 100).rounded()))%" : nil
}

extension Quotes {
    /// A quote with a larger spread than this shows a "~".
    static let tildeAbove = 0.05

    /// The spread that the player sees for an item. 0 with the flag off, and 0 after a lookup of the item (its key).
    static func shown(_ spread: Double, key: String) -> Double {
        guard Balance.quotesOn, !isRevealed(key) else { return 0 }
        return spread * (comps ? Balance.compsSpreadFactor : 1)
    }
}

extension CardPrint {
    /// The shown spread of the raw price in a wear.
    func quoteSpread(wear: Wear = .nearMint) -> Double {
        Balance.quotesOn ? Quotes.shown(Quotes.spread(of: self, wear: wear), key: quoteKey) : 0
    }
}

extension Product {
    /// The shown spread of the sealed price.
    var quoteSpread: Double { Balance.quotesOn ? Quotes.shown(Quotes.spread(of: self), key: id) : 0 }
}

extension OwnedCard {
    /// The shown spread of the card's price.
    var quoteSpread: Double {
        guard Balance.quotesOn else { return 0 }
        guard let grade else { return print.quoteSpread(wear: condition.wear) }
        let key = grade.blackLabel ? "bgs10" : grade.pristine ? "cgc10" : grade.priceKey
        let spread = (print.graded[key] ?? nil) == nil ? Balance.quoteSpreadSlabEstimated : Quotes.spread(of: print, graded: key)
        return Quotes.shown(print.isErrorCard ? Balance.quoteSpreadError : spread, key: print.quoteKey)
    }
}

extension SealedItem {
    /// The shown spread of the item's price.
    var quoteSpread: Double {
        guard Balance.quotesOn else { return 0 }
        if let product = caseUnits.flatMap({ _ in SetLibrary.product(productID) }) ?? SetLibrary.product(productID, in: setSlug) {
            return product.quoteSpread
        }
        return Quotes.shown(Balance.quoteSpreadSealedOut, key: setSlug)
    }
}

extension VendorGoods {
    /// The shown spread of the price of these goods.
    var quoteSpread: Double {
        guard Balance.quotesOn else { return 0 }
        switch self {
        case .single(let print, _, let condition): return print.quoteSpread(wear: condition.wear)
        case .slab(let print, let slug, let grade):
            return OwnedCard(print: print, setSlug: slug, acquired: .now, paid: nil, ripID: nil, grade: grade).quoteSpread
        case .sealed(let product): return product.quoteSpread
        case .mystery: return 0
        }
    }

    /// The quote of a market value that these goods hold. The goods set the quote's share of the true price.
    func seen(_ market: Double, caseUnits: Int? = nil) -> Double { market * Quotes.ratio(of: self, caseUnits: caseUnits) }
}

extension VendorItem {
    /// The quote of the item. Nil for a mystery pack, which has no market.
    var seen: Double? { market.map { goods.seen($0) } }
    var quoteSpread: Double { goods.quoteSpread }
}

extension CollectionPiece {
    var quoteSpread: Double { goods.quoteSpread }
}

extension StoreOffer {
    /// The quote of the offer's market value (a case follows the quote of its unit).
    var seen: Double {
        switch item {
        case .product(let product, _):
            return caseUnits.map { Quotes.price(of: product, units: $0) } ?? Quotes.price(of: product)
        case .single(let print, _):
            return Quotes.price(of: print)
        }
    }

    var quoteSpread: Double {
        switch item {
        case .product(let product, _): return product.quoteSpread
        case .single(let print, _): return print.quoteSpread()
        }
    }
}

@MainActor
extension GameStore {
    /// The shown spread of an item of the player by its ID (a shelf item, a table item, a loan, a rental). 0 for another ID.
    func quoteSpread(ofItem id: UUID) -> Double {
        guard Balance.quotesOn else { return 0 }
        return card(id)?.quoteSpread ?? sealedItem(id)?.quoteSpread ?? 0
    }

    /// The quote of an item of the player by its ID. `market` is the true price that the row holds: it stays when the ID
    /// is not an item of the player.
    func seenPrice(ofItem id: UUID, market: Double) -> Double {
        guard Balance.quotesOn else { return market }
        if let card = card(id) { return seenPrice(of: card) }
        if let item = sealedItem(id) { return seenPrice(of: item) }
        return market
    }
}

extension ShopEncounter {
    /// The quote of the encounter's market value. An encounter with no goods holds a card of the player, so it stays true.
    var seen: Double { goods.map { $0.seen(market) } ?? market }
    var quoteSpread: Double { goods?.quoteSpread ?? 0 }
}

extension AuctionLot {
    /// The quote of the lot's market value.
    var seen: Double { goods.seen(market) }
    var quoteSpread: Double { goods.quoteSpread }
}

extension OwnedCard {
    /// What the card is worth to the player, as the player sees it: the quote. A known fake is worth nothing.
    var seen: Double { isKnownFake ? 0 : seenRealPrice }
}

extension CardPrint {
    /// The shown spread of a graded price by its key.
    func quoteSpread(graded key: String) -> Double {
        Balance.quotesOn ? Quotes.shown(Quotes.spread(of: self, graded: key), key: quoteKey) : 0
    }
}

/// The line under the price on a detail screen: the spread ("±8%") and the "Look up comps" button. It shows only with the
/// quotes on. A lookup costs 10 minutes, and it shows the true price until End Day. Give it a print or a product.
struct CompsLookupRow: View {
    @Environment(GameStore.self) private var store
    let spread: Double
    var print: CardPrint? = nil
    var product: Product? = nil

    private var revealed: Bool {
        print.map(store.compsRevealed) ?? product.map(store.compsRevealed) ?? false
    }

    var body: some View {
        if Balance.quotesOn {
            HStack {
                if revealed {
                    Text("Comps checked: the true price until End Day").font(.caption).foregroundStyle(Theme.green)
                } else {
                    Text(spreadText(spread) ?? "").font(.caption.monospaced()).foregroundStyle(Theme.muted)
                }
                Spacer()
                if !revealed {
                    Button("Look up comps · 10 min") {
                        if let print { store.lookUpComps(print) } else if let product { store.lookUpComps(product) }
                    }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(store.slot(for: Balance.compsLookupHours) == nil)
                }
            }
        }
    }
}

extension CardPrint {
    /// The quote of the Black Label price, from the quotes of the BGS 10 and the PSA 10. Nil with no BGS 10 price.
    var seenBlackLabelPrice: Double? {
        Quotes.price(of: self, graded: "bgs10").map { OwnedCard.blackLabelPrice(bgs10: $0, psa10: Quotes.price(of: self, graded: "psa10")) }
    }
}
