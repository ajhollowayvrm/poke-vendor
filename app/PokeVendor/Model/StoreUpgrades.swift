import Foundation

// Upgrades for the store itself (docs/64-store-back-room-and-upgrades.md, part 2): the vault safe, the shipping desk,
// the grading drop-off desk, the stream corner, climate control, the snack bar and lounge, the trade-in kiosk, and the
// prize wall. Each one is a store fixture, bought with the business account.

extension Balance {
    /// The vault: items of this market or more are safe from thieves and the staff. The store stock rider costs less.
    static let vaultMinValue = 500.0
    static let vaultRiderFactor = 0.8
    /// The shipping desk: the shipping cost of an online sale of store stock, as a share.
    static let shippingDeskFactor = 0.8
    /// The grading desk: the fee to the business for each customer card, the share of customers who leave cards, the
    /// cards each one leaves, and the player's own grading fee factor.
    static let gradingDeskFee = 6.0
    static let gradingDeskShare = 0.04
    static let gradingDeskCards = 1...5
    static let gradingDeskDiscount = 0.9
    /// The stream corner: extra store customers for each 100 peak viewers of a stream at the store, and the most.
    static let streamWalkInsPer100 = 2.0
    static let streamWalkInsMax = 10.0
    /// The snack bar: loyalty each open day, more event players, and the snack money for each customer.
    static let snackLoyalty = 0.1
    static let snackEventPlayers = 1.1
    static let snackShare = 0.15
    static let snackMargin = 2.0
    /// The trade-in kiosk: more sellers at the counter, and on a clerk day, small singles for store credit.
    static let kioskSellerShare = 0.08
    static let kioskCardsPerDay = 0...4
    static let kioskCardMarket = 1.0...8.0
    static let kioskCreditRate = 0.5
    /// The prize wall: the event standing moves this much faster.
    static let prizeWallStanding = 1.5
    /// The store credit that the prize wall gives in place of one prize pack.
    static let prizeWallCreditPerPack = 4.0
}

@MainActor
extension GameStore {
    /// End Day at the store, in the business account, after the store day: the grading drop-offs, the snack bar, and
    /// the trade-in kiosk on a clerk day. Nothing happens on a day the store stayed closed.
    func storeUpgradesDayEnd() -> [String] {
        guard let s = data.cardStore else { return [] }
        let today = data.day
        guard storeSells(on: today), s.openDays.contains(today % 7), plannedClosure(on: today) == nil else { return [] }
        let customers = s.history.last { $0.day == today }?.customers ?? 0
        let counter = s.counterDay == today
        guard customers > 0 || counter else { return [] }
        var lines: [String] = []
        // The grading desk: some customers leave cards to send to grading. The fee is the business's.
        if s.has(.gradingDesk) {
            var cards = 0
            for _ in 0..<customers where Double.random(in: 0..<1) < Balance.gradingDeskShare { cards += Int.random(in: Balance.gradingDeskCards) }
            if cards > 0 {
                let fee = Double(cards) * Balance.gradingDeskFee
                bizLedger(fee, .sale, "Grading drop-offs · \(cards) card\(cards == 1 ? "" : "s") · \(s.name)")
                addTodayRevenue(fee)
                lines.append("Customers left \(cards) card\(cards == 1 ? "" : "s") at the grading desk: \(money(fee)) in fees.")
            }
        }
        // The snack bar: loyalty grows, and snacks bring a little money.
        if s.has(.snackBar) {
            nudgeLoyalty(Balance.snackLoyalty)
            let snacks = Int((Double(customers) * Balance.snackShare).rounded())
            if snacks > 0 {
                let money = Double(snacks) * Balance.snackMargin
                bizLedger(money, .sale, "Snack bar · \(s.name)")
                noteSale(money)
                addTodayRevenue(money)
            }
        }
        // The kiosk buys small singles for store credit on a clerk day. They go on the shelf.
        if s.has(.tradeKiosk), !counter, let line = kioskDay(storeName: s.name) { lines.append(line) }
        return lines
    }

    /// A stream from the store corner on an open day: viewers come in later that day.
    func noteStreamWalkIns(peak: Int) {
        guard data.cardStore?.has(.streamCorner) == true, location == .ownStore, storeOpenToday else { return }
        let walkIns = min(Balance.streamWalkInsMax, Double(peak) / 100 * Balance.streamWalkInsPer100)
        guard walkIns > 0 else { return }
        let today = data.day
        updateBusiness { b in
            b.streamDay = today
            b.streamWalkIns = walkIns
        }
        log("Viewers from your stream will come into the store today: about \(Int(walkIns.rounded())) more customers.")
    }

    /// Adds money to today's store record.
    func addTodayRevenue(_ amount: Double) {
        guard var s = data.cardStore, var record = s.history.last, record.day == data.day else { return }
        record.revenue += amount
        s.history[s.history.count - 1] = record
        data.cardStore = s
    }

    /// The trade-in kiosk: 0 to 4 small singles, at half of market in store credit, while the cases have room.
    private func kioskDay(storeName: String) -> String? {
        let room = storeCardSlots - storeCardsUsed
        let count = min(room, Int.random(in: Balance.kioskCardsPerDay))
        guard count > 0 else { return nil }
        var credit = 0.0
        var took = 0
        let today = data.day
        for _ in 0..<count {
            guard let slug = Balance.modernSets.randomElement() else { continue }
            let prints = SetLibrary.set(slug).prints.filter { Balance.kioskCardMarket.contains($0.market ?? 0) }
            guard let print = prints.randomElement() else { continue }
            let paid = ShowSession.round((print.market ?? 0) * Balance.kioskCreditRate)
            var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: paid, ripID: nil, acquiredDay: today)
            card.condition = Condition.played(print)
            card.status = .inStore(since: today)
            data.raw.append(card)
            credit += paid
            took += 1
        }
        guard took > 0 else { return nil }
        addStoreCredit(credit)
        return "The trade-in kiosk took \(took) single\(took == 1 ? "" : "s") for \(money(credit)) of store credit. They are on the shelf."
    }
}
