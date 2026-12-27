import Foundation

// Sale receipts (docs/15-selling.md, The sale receipt) and the profit numbers of the sales analytics upgrade
// (docs/09-upgrades.md).

/// One finished sale. The receipt screen shows it, then it goes away. The game does not save it.
struct SaleReceipt: Identifiable, Hashable {
    let id = UUID()
    let name: String
    /// Where it sold, for example "TCGplayer" or "Card Kingdom buylist".
    let venue: String
    /// The price the buyer paid.
    let price: Double
    /// What the player got, after fees and shipping.
    let net: Double
    /// What the player paid for the item. Nil for a card pulled from a pack: the pack holds that cost.
    let paid: Double?
    /// The listing said a better condition than the raw card had (docs/10-grading.md, Condition grades).
    var overstatedCondition = false
    /// A trade, not a sale: `price` is the quote of what the player got, `net` adds the cash to them, and `paid` is the
    /// cost basis of what they gave. The profit is the trade's gain (`TradeValue.gain`).
    var trade = false
    /// The game day the money arrives, when the sale pays later (an auction house payout). Nil: the player got the money.
    var paidOnDay: Int?

    var profit: Double { net - (paid ?? 0) }
}

@MainActor
extension GameStore {
    /// What the player paid for an owned item. Nil for a pulled card, or when the item is gone.
    func paidFor(_ id: UUID) -> Double? {
        if let card = card(id) { return card.paid }
        return data.sealed.first { $0.id == id }?.paid
    }

    /// `ids` are the items that sold. A P&L challenge item puts the net into the challenge sales. `markets` splits a lot.
    /// `offShelf`: the sale went to an outside reseller channel. A hot unit from the distributor that sells so counts
    /// against the shelf share (Model/Distributor.swift). Every other sale counts as a retail sale.
    func addReceipt(name: String, venue: String, price: Double, net: Double, paid: Double?, overstated: Bool = false,
                    ids: [UUID] = [], markets: [UUID: Double]? = nil, offShelf: Bool = false, paidOnDay: Int? = nil, sold: Double? = nil) {
        // "Sales today" counts the price. `sold` replaces it when the price here is not what the buyer paid today.
        noteSale(sold ?? price)
        // The Pokédex records a card before it leaves (Model/Pokedex.swift).
        registerPokedex()
        // The audience of the player follows what the player sells (Model/Influencers.swift).
        noteAudienceSale(ids)
        receipts.append(SaleReceipt(name: name, venue: venue, price: price, net: net, paid: paid, overstatedCondition: overstated,
                                    paidOnDay: paidOnDay))
        creditChallenge(ids, net: net, markets: markets)
        noteAllocationSold(ids, offShelf: offShelf)
        noteCallSale(ids)
    }

    /// A receipt for a trade, so a trade gets the same profit count and money animation as a sale. It only shows: a
    /// trade is not a sale, so it does not touch the challenge or the allocation records.
    func addTradeReceipt(name: String, venue: String, value: TradeValue) {
        receipts.append(SaleReceipt(name: name, venue: venue, price: value.got, net: value.got + value.cash, paid: value.gave,
                                    trade: true))
    }

    func clearReceipts() { receipts.removeAll() }

    var hasSalesAnalytics: Bool { hasUpgrade(.salesAnalytics) }
}
