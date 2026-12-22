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
        return Quotes.withErrors(known: errorKnown) {
            guard let grade else {
                if copyError != nil { return Quotes.shown(Balance.quoteSpreadError, key: print.quoteKey) }
                return print.quoteSpread(wear: condition.wear)
            }
            let key = grade.blackLabel ? "bgs10" : grade.pristine ? "cgc10" : grade.priceKey
            let shown = Quotes.seenPrint(print)
            let spread = (shown.graded[key] ?? nil) == nil ? Balance.quoteSpreadSlabEstimated : Quotes.spread(of: shown, graded: key)
            return Quotes.shown(spread, key: print.quoteKey)
        }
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
            return Quotes.asListing { OwnedCard(print: print, setSlug: slug, acquired: .now, paid: nil, ripID: nil, grade: grade).quoteSpread }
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
                    Button("Look up comps ·\u{00A0}10 min") {
                        if let print { store.lookUpComps(print) } else if let product { store.lookUpComps(product) }
                    }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(PillStyle())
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

extension CollectionLot {
    /// The quote of the good pieces, and of the lot as a dealer counts it (the bulk at its share).
    var seenPiecesMarket: Double { pieces.reduce(0) { $0 + $1.seen } }
    var seenDealValue: Double { seenPiecesMarket + bulkValue * Balance.collectionBulkShare }
}

extension ShowSession {
    /// The quote of the whole collection (`picked` nil), or of the picked pieces. The offer slider starts from it.
    func collectionSeen(_ v: Visitor, _ picked: Set<UUID>?) -> Double {
        guard let lot = v.collection else { return 0 }
        guard let picked else { return lot.seenDealValue }
        return lot.pieces.filter { picked.contains($0.id) }.reduce(0) { $0 + $1.seen }
    }
}

extension ShowItem {
    /// The shown spread of the item, set when the item goes on the table. 0 with the flag off.
    var quoteSpread: Double { shownSpread ?? 0 }
    /// The quote of the item as text, with a "~" for a wide spread.
    var quotedText: String { quoteText(quoted, spread: quoteSpread) }
}

extension StreamItem {
    var quoteSpread: Double { shownSpread ?? 0 }
    var quotedText: String { quoteText(quoted, spread: quoteSpread) }
}

extension FloorListing {
    /// The quote of the card in its condition.
    var seen: Double { Quotes.price(of: print, wear: condition.wear) }
    var quoteSpread: Double { print.quoteSpread(wear: condition.wear) }
    var seenText: String { quoteText(seen, spread: quoteSpread) }
    /// What the card counts for in a trade, as the player sees it: the quote, with the PC premium for a PC card.
    var seenDeal: Double { pc ? seen * Balance.pcPremium : seen }
}

extension ShowItem {
    /// What the item counts for in a deal, as the player sees it: the quote, with the PC premium. A showcase item counts at
    /// the higher of its quote and its showcase price. The ratio applies to the market part only, not to a price that the
    /// player set.
    var dealQuoted: Double {
        if showcase, let showcasePrice { return max(quoted, showcasePrice) }
        return dealMarket * (quoteRatio ?? 1)
    }
}

extension Visitor {
    /// The quote of the goods that this visitor sells. The market of a visitor with no goods stays as it is.
    var seenGoodsMarket: Double { goods.map { $0.seen(goodsMarket) } ?? goodsMarket }
}

extension RipCard {
    /// The quote of the card in its condition. An Energy has no price.
    var seen: Double {
        let normal = print.map { Quotes.price(of: $0, wear: condition.wear) } ?? 0
        return copyError?.price(normal) ?? normal
    }
    var quoteSpread: Double {
        guard let print else { return 0 }
        if copyError != nil, Balance.quotesOn { return Quotes.shown(Balance.quoteSpreadError, key: print.quoteKey) }
        return print.quoteSpread(wear: condition.wear)
    }
    var seenText: String { quoteText(seen, spread: quoteSpread) }
}

extension CardPrint {
    /// The "est." mark of a graded price and of the raw price, for a print that the player does not own. An error that the
    /// player cannot see is marked as the normal print.
    func seenGradedEstimated(_ key: String) -> Bool { Quotes.seenPrint(self).isGradedEstimated(key) }
    var seenMarketEstimated: Bool { Quotes.seenPrint(self).marketEstimated == true }

    /// The quote of the CGC Pristine 10 price, from the quotes of the CGC 10 and the PSA 10.
    var seenCgcPristinePrice: Double? {
        Quotes.price(of: self, graded: "cgc10").map { OwnedCard.cgcPristinePrice(cgc10: $0, psa10: Quotes.price(of: self, graded: "psa10")) }
    }

    /// The quote of a graded price as text, or nil with no price for the key.
    func seenGradedText(_ key: String) -> String? {
        Quotes.price(of: self, graded: key).map { quoteText($0, spread: quoteSpread(graded: key)) }
    }
}
