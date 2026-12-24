import Foundation

// Pre-listing a graded card (docs/WHOLE_GAME_EXPANSION_PLAN.md, section G). After the grades post, the player can offer a card
// that is still at the grader on eBay: "ships on day N". It is a separate record. The card keeps its grading status.

struct PreListing: Codable, Identifiable, Hashable {
    let cardID: UUID
    let price: Double
    /// The return day of the order when the pre-listing started. It never changes.
    let shipsOnDay: Int
    /// The day the grades posted.
    let dayListed: Int
    /// The day a buyer took it. The sale is pending until the card is home. Nil: not sold.
    var soldDay: Int?

    var id: UUID { cardID }
    var channel: Listing.Channel { .ebay }
}

@MainActor
extension GameStore {
    func preListing(_ cardID: UUID) -> PreListing? { data.preListings.first { $0.cardID == cardID } }

    /// Why the player cannot pre-list a card, or nil.
    func preListBlock(_ card: OwnedCard) -> String? {
        guard case .atGrader = card.status else { return "The card is not at a grader." }
        if card.gradesReady != true { return "The grades are not in yet." }
        if card.isKnownFake { return "The card is a counterfeit." }
        if preListing(card.id) != nil { return "The card has a pre-listing." }
        if card.showPlan != nil { return "The card has a show plan. Clear it first." }
        return nil
    }

    /// The price of a pre-listing: the lock of the card, or the online pricing rule, on the graded card.
    func preListPrice(_ card: OwnedCard) -> Double { onlinePrice(postedCard(card), channel: .ebay) }

    @discardableResult
    func preList(_ cardID: UUID) -> Bool {
        guard let card = card(cardID), preListBlock(card) == nil, case .atGrader(_, _, let days, _) = card.status else { return false }
        let new = PreListing(cardID: cardID, price: preListPrice(card), shipsOnDay: data.day + days, dayListed: card.gradesDay ?? data.day)
        data.preListings.append(new)
        let after = postedCard(card)
        log("Pre-listed \(card.print.name) \(after.grade?.label ?? "") on eBay for \(money(new.price)). It ships on day \(new.shipsOnDay + 1).")
        save()
        return true
    }

    /// Ends a pre-listing that has no buyer. It costs nothing, and the card does not change.
    @discardableResult
    func cancelPreListing(_ cardID: UUID) -> Bool {
        guard let p = preListing(cardID), p.soldDay == nil else { return false }
        data.preListings.removeAll { $0.cardID == cardID }
        save()
        return true
    }

    /// End Day, after the cards came back and the PSA bills settled: a buyer can take a pre-listing before the return day.
    /// A card that is home completes its sale, or its pre-listing becomes a normal eBay listing.
    func preListingsEndDay() -> [String] {
        var lines: [String] = []
        for p in data.preListings where p.soldDay == nil && data.day < p.shipsOnDay {
            guard let card = card(p.cardID), rollSale(ebayListing(p), card: postedCard(card)) != nil else { continue }
            sellPreListing(p.cardID)
            lines.append("A buyer took your pre-listed \(card.print.name) \(postedCard(card).grade?.label ?? "") at \(money(p.price)). The sale completes when the card is home, on day \(p.shipsOnDay + 1).")
        }
        return lines + settlePreListings()
    }

    /// A buyer takes the pre-listing. No money moves before the card is home.
    func sellPreListing(_ cardID: UUID) {
        guard let i = data.preListings.firstIndex(where: { $0.cardID == cardID }), data.preListings[i].soldDay == nil else { return }
        data.preListings[i].soldDay = data.day
    }

    private func ebayListing(_ p: PreListing) -> Listing { Listing(channel: p.channel, price: p.price, dayListed: p.dayListed, insured: false) }

    /// Each pre-listed card that is home, and that no unpaid bill holds. It runs again when the player pays a held bill.
    func settlePreListings() -> [String] {
        var lines: [String] = []
        for p in data.preListings where data.day >= p.shipsOnDay {
            guard let card = card(p.cardID) else {
                data.preListings.removeAll { $0.cardID == p.cardID }
                continue
            }
            guard card.status == nil else { continue }
            data.preListings.removeAll { $0.cardID == p.cardID }
            if p.soldDay != nil {
                let line = completeSale(name: "\(card.print.name) \(card.grade?.label ?? "")", listing: ebayListing(p), price: p.price, sealed: false,
                                        paid: card.paid, fake: card.fake, known: card.isKnownFake, card: card, slab: card.grade != nil)
                data.raw.removeAll { $0.id == p.cardID }
                data.slabs.removeAll { $0.id == p.cardID }
                lines.append(line)
            } else {
                let status = ItemStatus.listed(ebayListing(p))
                for i in data.slabs.indices where data.slabs[i].id == p.cardID { data.slabs[i].status = status }
                for i in data.raw.indices where data.raw[i].id == p.cardID { data.raw[i].status = status }
                lines.append("Your pre-listed \(card.print.name) \(card.grade?.label ?? "") is home. Its eBay listing stays up at \(money(p.price)).")
            }
        }
        return lines
    }
}
