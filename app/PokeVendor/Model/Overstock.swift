import Foundation

// The overstock buyer (docs/proposals/business-funding.md, 4C). At a month-end review, when the store holds $1,000 or more of dead
// stock at market (items in the store for 60 days or more), a liquidator offers to buy it: 70% of market for sealed product, 50% for
// singles and slabs. The player picks all of it, only the sealed, or only the singles. The pickup is at once and the pay comes 7 days
// later into the business account. The player sells at a loss to market, and gets cash and shelf room. A liquidator resells, so sealed
// units that came from the hobby account count as hot product that did not reach customers (Model/Distributor.swift).

struct LiquidatorOffer: Codable, Hashable {
    let lastDay: Int
    /// What the dead stock was worth when the offer came, for the Inbox. The screen reads the dead stock again.
    let marketAtOffer: Double
}

enum LiquidatorScope: String, CaseIterable, Identifiable {
    case all = "All", sealed = "Sealed only", singles = "Singles only"
    var id: String { rawValue }
}

extension Balance {
    static let liquidatorMinMarket = 1_000.0
    static let liquidatorSealedShare = 0.70
    static let liquidatorSinglesShare = 0.50
    static let liquidatorOfferDays = 7
    static let liquidatorPayDays = 7
}

@MainActor
extension GameStore {
    var liquidatorOffer: LiquidatorOffer? {
        guard let o = data.cardStore?.business?.liquidatorOffer, data.day <= o.lastDay else { return nil }
        return o
    }

    /// The pay that waits for the day, in the business account.
    var liquidatorOwed: Double { data.cardStore?.business?.liquidatorPay ?? 0 }

    /// The dead stock that the liquidator takes: in the store for 60 days or more, not held, not in the showcase, not listed online, and
    /// not a known fake.
    var liquidatorStock: (cards: [OwnedCard], sealed: [SealedItem]) {
        let dead = Set(deadStock.map(\.id))
        let held = heldItemIDs
        let cards = (data.raw + data.slabs).filter { dead.contains($0.id) && !held.contains($0.id) && !$0.inShowcase && $0.onlineListing == nil && !$0.isKnownFake && !$0.isKept }
        let sealed = data.sealed.filter { dead.contains($0.id) && !held.contains($0.id) && $0.onlineListing == nil && !$0.isKnownFake && !$0.isKept && !$0.pc }
        return (cards, sealed)
    }

    /// What the dead stock is worth at market, and what the liquidator pays for each scope.
    func liquidatorQuote(_ scope: LiquidatorScope) -> (pay: Double, items: Int, market: Double) {
        let stock = liquidatorStock
        let sealedMarket = stock.sealed.reduce(0) { $0 + market(of: $1) }
        let singlesMarket = stock.cards.reduce(0) { $0 + $1.market }
        let useSealed = scope != .singles, useSingles = scope != .sealed
        let pay = (useSealed ? sealedMarket * Balance.liquidatorSealedShare : 0) + (useSingles ? singlesMarket * Balance.liquidatorSinglesShare : 0)
        return (((pay) * 100).rounded() / 100, (useSealed ? stock.sealed.count : 0) + (useSingles ? stock.cards.count : 0),
                (useSealed ? sealedMarket : 0) + (useSingles ? singlesMarket : 0))
    }

    @discardableResult
    func acceptLiquidator(_ scope: LiquidatorScope) -> String? {
        guard liquidatorOffer != nil else { return "The offer ran out." }
        let stock = liquidatorStock
        let cards = scope == .sealed ? [] : stock.cards
        let sealed = scope == .singles ? [] : stock.sealed
        let quote = liquidatorQuote(scope)
        guard quote.items > 0, quote.pay >= 0.01 else { return "Nothing of that kind is dead stock now." }
        let cogs = cards.reduce(0) { $0 + ($1.paid ?? 0) } + sealed.reduce(0) { $0 + $1.paid }
        let cardIDs = Set(cards.map(\.id)), sealedIDs = Set(sealed.map(\.id))
        data.raw.removeAll { cardIDs.contains($0.id) }
        data.slabs.removeAll { cardIDs.contains($0.id) }
        data.sealed.removeAll { sealedIDs.contains($0.id) }
        noteAllocationSold(Array(sealedIDs), offShelf: true)
        bookContractSale(units: quote.items, revenue: quote.pay, cogs: cogs)
        let payDay = data.day + Balance.liquidatorPayDays
        updateBusiness { b in
            b.liquidatorOffer = nil
            b.liquidatorPay = quote.pay
            b.liquidatorPayDay = payDay
        }
        log("The liquidator took \(quote.items) item\(quote.items == 1 ? "" : "s") of dead stock worth \(money(quote.market)) at market. It pays \(money(quote.pay)) on day \(payDay + 1).")
        save()
        return nil
    }

    func declineLiquidator() {
        updateBusiness { $0.liquidatorOffer = nil }
        save()
    }

    /// The pay comes into the business account. The liquidator is a business: the sale collects no sales tax.
    func liquidatorEndDay() -> [String] {
        guard let s = data.cardStore else { return [] }
        let today = data.day
        var lines: [String] = []
        // The pay.
        if let pay = s.business?.liquidatorPay, let day = s.business?.liquidatorPayDay, today >= day {
            bizLedger(pay, .sale, "Overstock buyer · dead stock")
            updateBusiness { $0.liquidatorPay = nil; $0.liquidatorPayDay = nil }
            lines.append("The liquidator paid \(money(pay)) for the dead stock.")
        }
        // The offer: at the month-end review, with $1,000 or more of dead stock, when none waits and no pay is due.
        if let o = s.business?.liquidatorOffer, today > o.lastDay { updateBusiness { $0.liquidatorOffer = nil } }
        if (today - s.leaseDay) % Balance.rentCycleDays == Balance.rentCycleDays - 1, today > s.openDay,
           data.cardStore?.business?.liquidatorOffer == nil, data.cardStore?.business?.liquidatorPay == nil {
            let quote = liquidatorQuote(.all)
            if quote.market >= Balance.liquidatorMinMarket {
                let offer = LiquidatorOffer(lastDay: today + Balance.liquidatorOfferDays - 1, marketAtOffer: quote.market)
                updateBusiness { $0.liquidatorOffer = offer }
                lines.append("A liquidator offers to buy your dead stock, worth \(money(quote.market)) at market. Answer by day \(offer.lastDay + 1).")
            }
        }
        return lines
    }

    /// The store closes with a pay that waits: it comes now, so the business account can close with it.
    func settleLiquidatorAtClose() {
        guard let pay = data.cardStore?.business?.liquidatorPay else { return }
        bizLedger(pay, .sale, "Overstock buyer · dead stock")
        updateBusiness { $0.liquidatorPay = nil; $0.liquidatorPayDay = nil }
    }
}
