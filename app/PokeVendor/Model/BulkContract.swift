import Foundation

// The bulk contract (docs/proposals/business-funding.md, 4B). After the player sells bulk to a one-time bulk buyer twice, the buyer
// offers a contract: every 28 days it takes all the bulk groups that the player marks "For the bulk buyer", at $35 for each 1,000
// cards. Under 1,000 cards the buyer takes nothing that time. The contract runs 6 pickups, then a new offer comes. It works with no
// store, so the contract is in `GameData`, not in the business state.

struct BulkContract: Codable, Hashable {
    var buyer = "The card club"
    /// An offer has a last day. A signed contract has a pickup day and the pickups that are left.
    var signed = false
    var offerLastDay: Int?
    var nextDay = 0
    var pickupsLeft = 0
    /// The cards and the pay of the last pickup, for the screen. Nil: no pickup yet.
    var lastCards: Int?
    var lastPaid: Double?
}

extension Balance {
    /// The pay for each 1,000 cards ($0.035 a card), the fewest cards for a pickup, and the length.
    static let bulkContractPer1000 = 35.0
    static let bulkContractMinCards = 1_000
    static let bulkContractPickups = 6
    static let bulkContractGapDays = 28
    static let bulkContractOfferDays = 7
    /// The sales to a one-time bulk buyer before the contract offer.
    static let bulkContractSales = 2
}

@MainActor
extension GameStore {
    var bulkContract: BulkContract? { data.bulkContract }

    /// An offer that waits for an answer.
    var bulkContractOffer: BulkContract? {
        guard let c = data.bulkContract, !c.signed, let last = c.offerLastDay, data.day <= last else { return nil }
        return c
    }

    /// The signed contract.
    var bulkContractActive: BulkContract? { data.bulkContract.flatMap { $0.signed ? $0 : nil } }

    /// The bulk groups that the player marked for the buyer. A group of a Rip & Ship order is not the player's to sell.
    var bulkMarked: [BulkGroup] { data.bulk.filter { $0.forBuyer == true && $0.shipOrder == nil } }
    var bulkMarkedCards: Int { bulkMarked.reduce(0) { $0 + $1.cards.count } }

    /// What the buyer pays for these cards: $35 for each 1,000, in cents.
    func bulkContractPay(cards: Int) -> Double { (Double(cards) * Balance.bulkContractPer1000 / 1_000 * 100).rounded() / 100 }

    /// A sale to a one-time bulk buyer. The second one brings the offer, when no contract or offer is open.
    func noteBulkBuyerSale() {
        let sales = (data.bulkBuyerSales ?? 0) + 1
        data.bulkBuyerSales = sales
        guard sales >= Balance.bulkContractSales, bulkContractActive == nil, bulkContractOffer == nil else { return }
        data.bulkContract = BulkContract(offerLastDay: data.day + Balance.bulkContractOfferDays - 1)
        log("The card club offers a bulk contract: $\(Int(Balance.bulkContractPer1000)) for each 1,000 cards, every \(Balance.bulkContractGapDays) days. Answer by day \(data.day + Balance.bulkContractOfferDays).")
    }

    func signBulkContract() {
        guard bulkContractOffer != nil else { return }
        data.bulkContract = BulkContract(signed: true, nextDay: data.day + Balance.bulkContractGapDays, pickupsLeft: Balance.bulkContractPickups)
        log("Signed the bulk contract. The first pickup is on day \(data.day + Balance.bulkContractGapDays + 1). Mark the bulk groups for the buyer.")
        save()
    }

    func declineBulkContract() {
        guard bulkContractActive == nil else { return }
        data.bulkContract = nil
        save()
    }

    func setBulkMark(_ id: UUID, on: Bool) {
        guard let i = data.bulk.firstIndex(where: { $0.id == id && $0.shipOrder == nil }) else { return }
        data.bulk[i].forBuyer = on ? true : nil
    }

    func markAllBulk(_ on: Bool) {
        for i in data.bulk.indices where data.bulk[i].shipOrder == nil { data.bulk[i].forBuyer = on ? true : nil }
        save()
    }

    /// Each End Day: an offer that ran out, and the pickup. The buyer takes every marked group when they hold 1,000 cards or more,
    /// and pays at once. A pickup under the minimum takes nothing, and it still counts as one of the 6.
    func bulkContractEndDay() -> [String] {
        guard var c = data.bulkContract else { return [] }
        let today = data.day
        if !c.signed {
            if let last = c.offerLastDay, today > last { data.bulkContract = nil }
            return []
        }
        guard today >= c.nextDay else { return [] }
        var lines: [String] = []
        let marked = bulkMarked
        let cards = marked.reduce(0) { $0 + $1.cards.count }
        if cards >= Balance.bulkContractMinCards {
            let pay = bulkContractPay(cards: cards)
            let ids = Set(marked.map(\.id))
            registerPokedex()   // before the bulk leaves (Model/Pokedex.swift)
            data.bulk.removeAll { ids.contains($0.id) }
            addLedger(pay, .sale, "\(cards) bulk cards · bulk contract", account: .personal)
            c.lastCards = cards
            c.lastPaid = pay
            lines.append("The card club took \(cards) bulk cards and paid \(money(pay)).")
        } else {
            c.lastCards = 0
            c.lastPaid = 0
            lines.append("The card club came for the bulk and found \(cards) marked cards. It takes \(Balance.bulkContractMinCards) or more, so it took nothing.")
        }
        c.pickupsLeft -= 1
        c.nextDay += Balance.bulkContractGapDays
        if c.pickupsLeft <= 0 {
            data.bulkContract = BulkContract(offerLastDay: today + Balance.bulkContractOfferDays - 1)
            lines.append("The bulk contract is done. The card club offers a new one. Answer by day \(today + Balance.bulkContractOfferDays).")
        } else {
            data.bulkContract = c
        }
        return lines
    }
}
