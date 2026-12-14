import Foundation

// Collector consignment (docs/proposals/business-funding.md, 3D). A book contact leaves a lot of cards and slabs in the player's
// cases. The store pays the collector only when a card sells. The cards belong to the collector, not to the player: they are not in
// the player's stock, so net worth, the floor runner, the keep tags, and the sell paths never touch them. A sale pays the store its
// cut as income. The rest is held for the collector, so it is a debt of the store until the payout day.

/// One card of a lot that a collector offers.
struct LotCard: Codable, Hashable, Identifiable {
    var id = UUID()
    let name: String
    let setSlug: String
    let market: Double
}

/// A lot that a collector offers. The player picks the cut and takes it, or lets it run out.
struct CollectorOffer: Codable, Hashable, Identifiable {
    var id = UUID()
    let contactID: String
    let name: String
    let cards: [LotCard]
    let lastDay: Int

    var total: Double { cards.reduce(0) { $0 + $1.market } }
}

/// The lot that stands in the cases now. One lot at a time.
struct CollectorLot: Codable, Hashable {
    let id: UUID
    let contactID: String
    let name: String
    let cut: Double
    let cards: Int
    var sold = 0
    var soldValue = 0.0
    /// The sales that did not make a $500 step for the contact yet.
    var pointCarry = 0.0
    let startDay: Int
    let returnDay: Int
}

/// What the store owes a collector for a card that sold. It is paid on `dueDay`.
struct ConsignPayout: Codable, Hashable, Identifiable {
    var id = UUID()
    let ownerID: String
    let ownerName: String
    let cardName: String
    let amount: Double
    let dueDay: Int
    /// The day that the store could not pay it.
    var lateDay: Int?
}

extension Balance {
    /// The lot: from $1,000 to $20,000 by the contact's influence, 5 to 20 cards.
    static let collectorLotValue: [ClosedRange<Double>] = [1_000...3_000, 2_000...5_000, 3_000...9_000, 5_000...14_000, 8_000...20_000]
    static let collectorMinCards = 5
    static let collectorMaxCards = 20
    /// The chance each day that a contact sends a lot, when the store has none and no offer waits.
    static let collectorOfferChance = 0.06
    static let collectorOfferDays = 7
    static let collectorLotDays = 60
    /// The floor of a card, as a share of its market.
    static let collectorFloor = 0.9
    /// The chance that the collector says yes, by the store's cut.
    static let collectorYes: [Double: Double] = [0.15: 1.0, 0.20: 0.8, 0.25: 0.5]
    /// The days from a sale to the payout.
    static let collectorPayoutDays = 7
    /// A contact gets 1 point for each $500 sold, 5 when the whole lot sells, and loses this many when a payout is late.
    static let collectorPointStep = 500.0
    static let collectorLotBonus = 5
    static let collectorLateStanding = 10
    /// The days to the next offer after a lot, and after a lot that sold out.
    static let collectorGapDays = 28
    static let collectorSoldGapDays = 14
}

@MainActor
extension GameStore {
    #if DEBUG
    /// Test tool: replaces the roll that the collector says yes with.
    static var forceCollectorYes: Bool?
    #endif

    var collectorOffer: CollectorOffer? {
        guard let o = data.cardStore?.growth.collectorOffer, data.day <= o.lastDay else { return nil }
        return o
    }

    var collectorLot: CollectorLot? { data.cardStore?.growth.collectorLot }

    var consignPayouts: [ConsignPayout] { data.cardStore?.growth.consignPayouts ?? [] }

    /// What the store owes collectors for cards that sold.
    var consignPayoutsOwed: Double { consignPayouts.reduce(0) { $0 + $1.amount } }

    /// The cards of the lot that are still in the cases.
    var collectorCardsLeft: [ConsignedCard] { ownConsigned.filter { $0.lotID != nil }.sorted { $0.market > $1.market } }

    /// Contacts who can send a lot: book contacts of these kinds, at Trusted or more.
    var collectorCandidates: [Contact] {
        bookContacts.filter {
            [.privateCollector, .estateLead, .vintageDealer, .bigBuyer].contains($0.kind)
                && StandingLevel(points: points(of: $0)).rank >= StandingLevel.trusted.rank
        }
    }

    func collectorYesChance(_ cut: Double) -> Double {
        Balance.collectorYes.min { abs($0.key - cut) < abs($1.key - cut) }?.value ?? 0
    }

    // MARK: - The offer

    /// Builds a lot for one contact. The value is set by the contact's influence. Nil when no cards of that value turn up.
    /// `startDay` is the first day of the offer. An End Day passes tomorrow, so the offer lasts the full days.
    func makeCollectorOffer(for c: Contact, startDay: Int? = nil) -> CollectorOffer? {
        let tier = min(5, max(1, c.influenceTier))
        let target = Double.random(in: Balance.collectorLotValue[tier - 1])
        var cards: [LotCard] = []
        var total = 0.0
        var tries = 0
        // A card is worth about a twelfth of the target, from half to double.
        while cards.count < Balance.collectorMaxCards, total < target, tries < 120 {
            tries += 1
            let aim = target / 12
            if Double.random(in: 0..<1) < 0.3, let (p, slug) = VendorFloor.randomPrint(from: Balance.showSets, minMarket: aim * 0.5) {
                let grade = SlabGrade(company: Bool.random() ? .psa : .cgc, grade: [8.0, 9, 9, 10].randomElement() ?? 9)
                let market = OwnedCard(print: p, setSlug: slug, acquired: .now, paid: nil, ripID: nil, grade: grade).market
                if market >= aim * 0.5, market <= aim * 2.5 { cards.append(LotCard(name: "\(p.name) \(grade.label)", setSlug: slug, market: market)); total += market }
            } else if let (p, slug) = VendorFloor.randomPrint(from: Balance.modernSets + Balance.olderSets, minMarket: aim * 0.5, maxMarket: aim * 2.5) {
                let market = (p.market ?? 0) * Condition.packFresh().wear.valueFactor
                if market >= aim * 0.4 { cards.append(LotCard(name: p.name, setSlug: slug, market: market)); total += market }
            }
        }
        guard cards.count >= Balance.collectorMinCards, total >= Balance.collectorLotValue[0].lowerBound else { return nil }
        return CollectorOffer(contactID: c.id, name: c.name, cards: cards, lastDay: (startDay ?? data.day) + Balance.collectorOfferDays - 1)
    }

    /// Puts an offer in the Inbox now, when the store can take a lot. Returns true when it did.
    @discardableResult
    func rollCollectorOffer(startDay: Int? = nil) -> Bool {
        guard var s = data.cardStore, s.growth.collectorOffer == nil, s.growth.collectorLot == nil,
              let c = collectorCandidates.randomElement(), let offer = makeCollectorOffer(for: c, startDay: startDay) else { return false }
        var g = s.growth
        g.collectorOffer = offer
        s.growth = g
        data.cardStore = s
        log("\(c.name) has a lot of \(offer.cards.count) cards worth \(money(offer.total)) for your cases. Answer by day \(offer.lastDay + 1).")
        return true
    }

    func collectorBlock(_ offer: CollectorOffer) -> String? {
        guard data.cardStore != nil else { return "You need a store." }
        if data.day > offer.lastDay { return "The offer ran out." }
        if collectorLot != nil { return "One collector's lot at a time." }
        let room = storeCardSlots - storeCardsUsed
        if offer.cards.count > room { return "The lot needs \(offer.cards.count) free card slots. You have \(max(0, room))." }
        return nil
    }

    /// The player takes the lot at a cut. The collector says yes with a chance that falls as the cut rises. A no ends the offer.
    /// Returns a line for the player: nil when the lot is in the cases.
    @discardableResult
    func takeCollectorLot(cut: Double) -> String? {
        guard var s = data.cardStore, let offer = collectorOffer else { return "No lot waits." }
        if let block = collectorBlock(offer) { return block }
        let roll: Bool
        #if DEBUG
        roll = GameStore.forceCollectorYes ?? (Double.random(in: 0..<1) < collectorYesChance(cut))
        #else
        roll = Double.random(in: 0..<1) < collectorYesChance(cut)
        #endif
        var g = s.growth
        g.collectorOffer = nil
        guard roll else {
            s.growth = g
            data.cardStore = s
            save()
            return "\(offer.name) said no to a \(Int((cut * 100).rounded()))% cut and took the lot away."
        }
        let lotID = UUID()
        let today = data.day
        let back = today + Balance.collectorLotDays
        g.consigned += offer.cards.map {
            var card = ConsignedCard(id: $0.id, name: $0.name, setSlug: $0.setSlug, market: $0.market, cut: cut, dayIn: today)
            card.ownerID = offer.contactID
            card.floor = Money.dealRoundUp($0.market * Balance.collectorFloor)
            card.returnDay = back
            card.lotID = lotID
            return card
        }
        g.collectorLot = CollectorLot(id: lotID, contactID: offer.contactID, name: offer.name, cut: cut, cards: offer.cards.count, startDay: today, returnDay: back)
        s.growth = g
        data.cardStore = s
        log("\(offer.name) left \(offer.cards.count) cards in your cases at a \(Int((cut * 100).rounded()))% cut. The cards that do not sell go back on day \(back + 1).")
        save()
        return nil
    }

    func declineCollectorLot() {
        updateGrowth { $0.collectorOffer = nil }
        save()
    }

    private func updateGrowth(_ change: (inout StoreExtras) -> Void) {
        guard var s = data.cardStore else { return }
        var g = s.growth
        change(&g)
        s.growth = g
        data.cardStore = s
    }

    // MARK: - A sale

    /// A card of the lot sold for `price`. The store's cut is booked. The rest is held for the collector, and the store pays it
    /// on the payout day. The contact earns 1 point for each $500 sold.
    func noteCollectorSale(_ card: ConsignedCard, price: Double, cut: Double, storeName: String) {
        guard let owner = card.ownerID else { return }
        let payout = ((price - cut) * 100).rounded() / 100
        if payout >= 0.005 {
            // Money that the store holds for the collector is not income. It leaves with the payout.
            bizLedger(payout, .deposit, "Held for \(contact(owner)?.name ?? "the collector") · \(card.name)")
            let item = ConsignPayout(ownerID: owner, ownerName: contact(owner)?.name ?? "The collector", cardName: card.name, amount: payout,
                                     dueDay: data.day + Balance.collectorPayoutDays)
            updateGrowth { $0.consignPayouts = ($0.consignPayouts ?? []) + [item] }
        }
        var steps = 0
        updateGrowth { g in
            guard var lot = g.collectorLot, lot.id == card.lotID else { return }
            lot.sold += 1
            lot.soldValue += price
            lot.pointCarry += price
            steps = Int(lot.pointCarry / Balance.collectorPointStep)
            lot.pointCarry -= Double(steps) * Balance.collectorPointStep
            g.collectorLot = lot
        }
        if steps > 0 { addPoints(owner, steps) }
    }

    // MARK: - End Day

    /// Payouts that come due, an offer that runs out, a lot that ends, and a new offer.
    func collectorEndDay() -> [String] {
        guard let s = data.cardStore else { return [] }
        var lines: [String] = []
        let today = data.day
        // The payouts.
        for p in s.growth.consignPayouts ?? [] where p.dueDay <= today {
            if bizAffordBeforeRent(p.amount) {
                bizLedger(-p.amount, .deposit, "Consignment payout · \(p.ownerName) · \(p.cardName)")
                updateGrowth { $0.consignPayouts = ($0.consignPayouts ?? []).filter { $0.id != p.id } }
                lines.append("Paid \(p.ownerName) \(money(p.amount)) for \(p.cardName).")
            } else if p.lateDay == nil {
                updateGrowth { g in
                    g.consignPayouts = (g.consignPayouts ?? []).map { var q = $0; if q.id == p.id { q.lateDay = today }; return q }
                }
                addPoints(p.ownerID, -Balance.collectorLateStanding)
                lines.append("The business account could not pay \(p.ownerName) \(money(p.amount)). \(p.ownerName) trusts you \(Balance.collectorLateStanding) points less. The store pays it when the cash comes.")
            }
        }
        // An offer that ran out.
        if let o = s.growth.collectorOffer, today > o.lastDay {
            updateGrowth { $0.collectorOffer = nil }
        }
        // The lot ends when no card of it is left in the cases.
        if let lot = collectorLot, collectorCardsLeft.isEmpty {
            let all = lot.sold >= lot.cards
            if all {
                addPoints(lot.contactID, Balance.collectorLotBonus)
                lines.append("The whole lot of \(lot.name) sold. \(lot.name) trusts you \(Balance.collectorLotBonus) points more, and sends the next lot sooner.")
            }
            updateGrowth {
                $0.collectorLot = nil
                $0.collectorNextDay = today + (all ? Balance.collectorSoldGapDays : Balance.collectorGapDays)
            }
        }
        // A new offer.
        let next = data.cardStore?.growth.collectorNextDay ?? 0
        if storeIsBuilt, today >= next, Double.random(in: 0..<1) < Balance.collectorOfferChance, rollCollectorOffer(startDay: today + 1) {
            lines.append("A collector sent you a lot. Open the Buying tab of the store.")
        }
        return lines
    }

    /// The store closes: it pays every collector what it owes. A short business account goes through the deficit rules of the close.
    func payConsignPayoutsAtClose(storeName: String) -> String? {
        let list = consignPayouts
        guard !list.isEmpty else { return nil }
        for p in list { bizLedger(-p.amount, .deposit, "Consignment payout at the close · \(p.ownerName) · \(p.cardName)") }
        updateGrowth { $0.consignPayouts = nil }
        return "\(storeName) paid \(money(list.reduce(0) { $0 + $1.amount })) to collectors at the close."
    }
}
