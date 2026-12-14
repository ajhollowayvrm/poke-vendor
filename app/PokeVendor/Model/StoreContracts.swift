import Foundation

// Supply contracts with other stores (docs/proposals/business-funding.md, 4A). A game shop at Trusted or more, or a store out of town
// that the distributor rep knows, buys a fixed number of units of one sealed product from the player each 28 days. On each delivery day
// the game takes the units from the store stock or the back room, and the business account gets the money. A buyer with a resale
// certificate pays no sales tax. A short delivery costs money and standing. The back-door rule of the distributor holds: hot product
// that goes to a reseller counts as hot product that did not reach customers (Model/Distributor.swift).

/// One supply contract, or an offer for one. An offer has a last day and no deliveries yet.
struct SupplyContract: Codable, Hashable, Identifiable {
    var id = UUID()
    /// The buyer: a game shop (`shop` holds its raw value) or a store out of town.
    let buyer: String
    let shop: String?
    /// The contact whose points move: the shop's contact, or the distributor rep for a store out of town.
    let contactID: String?
    let productID: String
    let productName: String
    let units: Int
    /// The price of one unit.
    let price: Double
    let deliveries: Int
    var deliveriesLeft: Int
    var nextDay: Int
    /// Short deliveries in a row.
    var shorts: Int?
    /// The last day to answer an offer. Nil on a signed contract.
    var lastDay: Int?
    /// The product turned hot: the player must pick Deliver or Break. `hotDeliver` holds the answer.
    var hotAsk: Bool?
    var hotDeliver: Bool?

    var value: Double { price * Double(units) }
}

extension Balance {
    static let contractUnits = [6, 12, 18, 24]
    /// The price of a unit, as a share of MSRP. The store pays 54% to 58%. The secondary wholesaler charges 72%.
    static let contractPrice = 0.64...0.68
    static let contractLengths = [3, 6]
    static let contractGapDays = 28
    static let contractOfferDays = 7
    static let contractMax = 2
    /// The chance each day that a buyer offers a contract, when none waits and the store has room for one.
    static let contractOfferChance = 0.05
    /// A short delivery: this share of the missing value, and these points. The second short in a row ends the contract.
    static let contractShortPenalty = 0.10
    static let contractShortPoints = 10
    static let contractEndPoints = 20
    static let contractBrokenAtClosePoints = 10
    static let contractOutOfTown = ["Harbor Cards & Games", "Ridgeview Hobby", "Lakeside Collectibles", "North Pine Cards"]
}

@MainActor
extension GameStore {
    var contracts: [SupplyContract] { data.cardStore?.business?.contracts ?? [] }
    var contractOffers: [SupplyContract] { (data.cardStore?.business?.contractOffers ?? []).filter { ($0.lastDay ?? 0) >= data.day } }

    private func updateContracts(_ change: (inout [SupplyContract]) -> Void) {
        updateBusiness { b in
            var list = b.contracts ?? []
            change(&list)
            b.contracts = list.isEmpty ? nil : list
        }
    }

    /// The units that a delivery can take: sealed units of the product on the shelf or in the back room of the store. The player's own
    /// units in the stockroom stay theirs. A kept, missing, listed, held, or fake unit stays. A case stays too.
    func contractStock(_ productID: String) -> [SealedItem] {
        let held = heldItemIDs
        return data.sealed.filter {
            $0.productID == productID && !$0.isCase && Self.isInStore($0.status) && !$0.isKept && !$0.isMissing
                && $0.onlineListing == nil && !$0.isKnownFake && !$0.pc && !held.contains($0.id)
        }
    }

    // MARK: - Offers

    /// Builds an offer from a buyer. The product is in print and not hot today.
    func makeContractOffer(buyer: String, shop: LocalStore?, contactID: String?, startDay: Int? = nil) -> SupplyContract? {
        let taken = Set(contracts.map(\.productID))
        let options = SetLibrary.catalog.filter {
            $0.isInPrint && Balance.wholesaleKinds.contains($0.kind) && $0.msrp != nil && !$0.isStoreExclusive && !$0.isHot() && $0.market > 0
                && !taken.contains($0.id)
        }
        guard let p = options.randomElement(), let msrp = p.retailMSRP() ?? p.msrp else { return nil }
        let units = Balance.contractUnits.randomElement() ?? 12
        let length = Balance.contractLengths.randomElement() ?? 3
        // A price on paper, in cents: it is not a haggle at the table.
        let price = (msrp * Double.random(in: Balance.contractPrice) * 100).rounded() / 100
        let today = data.day
        return SupplyContract(buyer: buyer, shop: shop?.rawValue, contactID: contactID, productID: p.id, productName: p.name, units: units,
                              price: price, deliveries: length, deliveriesLeft: length, nextDay: today + Balance.contractGapDays,
                              lastDay: (startDay ?? today) + Balance.contractOfferDays - 1)
    }

    /// The buyers who can offer now: a game shop at Trusted or more, and (with a hobby account) a store out of town through the rep.
    private var contractBuyers: [(buyer: String, shop: LocalStore?, contactID: String?)] {
        guard data.cardStore != nil else { return [] }
        let taken = Set(contracts.map(\.buyer))
        var out: [(String, LocalStore?, String?)] = gameShops.filter { standing($0).rank >= StandingLevel.trusted.rank && !taken.contains($0.rawValue) }
            .map { ($0.rawValue, $0, shopContactID($0)) }
        if hasStoreAccount, let rep = data.distributor.repContactID {
            out += Balance.contractOutOfTown.filter { !taken.contains($0) }.map { ($0, nil, rep) }
        }
        return out.map { (buyer: $0.0, shop: $0.1, contactID: $0.2) }
    }

    /// Puts an offer on the Business screen now, when a buyer can make one. Returns true when it did.
    @discardableResult
    func rollContractOffer(startDay: Int? = nil) -> Bool {
        guard data.cardStore != nil, contracts.count < Balance.contractMax, contractOffers.isEmpty,
              let b = contractBuyers.randomElement(), let offer = makeContractOffer(buyer: b.buyer, shop: b.shop, contactID: b.contactID, startDay: startDay) else { return false }
        updateBusiness { $0.contractOffers = [offer] }
        log("\(offer.buyer) offers a supply contract: \(offer.units) \(offer.productName) each \(Balance.contractGapDays) days at \(money(offer.price)) each, \(offer.deliveries) deliveries. Answer by day \((offer.lastDay ?? 0) + 1).")
        return true
    }

    func contractBlock(_ offer: SupplyContract) -> String? {
        guard data.cardStore != nil else { return "You need a store." }
        if data.day > (offer.lastDay ?? -1) { return "The offer ran out." }
        if contracts.count >= Balance.contractMax { return "You have \(Balance.contractMax) contracts. That is the most." }
        if let p = SetLibrary.product(offer.productID), p.isHot() { return "\(offer.productName) is hot now. \(offer.buyer) withdrew the offer." }
        return nil
    }

    @discardableResult
    func signContract(_ id: UUID) -> String? {
        guard let offer = contractOffers.first(where: { $0.id == id }) else { return "The offer is gone." }
        if let block = contractBlock(offer) { return block }
        var c = offer
        c.lastDay = nil
        c.nextDay = data.day + Balance.contractGapDays
        updateBusiness { b in
            b.contractOffers = nil
            b.contracts = (b.contracts ?? []) + [c]
        }
        log("Signed a supply contract with \(c.buyer): \(c.units) \(c.productName) each \(Balance.contractGapDays) days at \(money(c.price)) each. The first delivery is on day \(c.nextDay + 1).")
        save()
        return nil
    }

    func declineContract(_ id: UUID) {
        updateBusiness { $0.contractOffers = ($0.contractOffers ?? []).filter { $0.id != id }.nilIfEmpty }
        save()
    }

    /// The question about a hot product is open. The Inbox and the contracts list read the market now, so the question shows on the
    /// delivery day, before the End Day that delivers. `hotAsk` keeps a question that an End Day raised.
    func contractHotQuestion(_ c: SupplyContract) -> Bool {
        c.hotAsk == true || (SetLibrary.product(c.productID)?.isHot() ?? false)
    }

    /// The player answers the question about a contract product that turned hot.
    func answerContractHot(_ id: UUID, deliver: Bool) {
        updateContracts { list in
            if let i = list.firstIndex(where: { $0.id == id }) { list[i].hotDeliver = deliver }
        }
        save()
    }

    // MARK: - Deliveries

    /// Money and a record for the sales of a delivery. A buyer with a resale certificate pays no sales tax.
    func bookContractSale(units: Int, revenue: Double, cogs: Double) {
        guard var s = data.cardStore else { return }
        let today = data.day
        if var record = s.history.last, record.day == today {
            record.sold += units
            record.revenue += revenue
            record.outsideRevenue = (record.outsideRevenue ?? 0) + revenue
            record.cogs = (record.cogs ?? 0) + cogs
            s.history[s.history.count - 1] = record
        } else {
            var record = StoreDay(day: today)
            record.sold = units
            record.revenue = revenue
            record.outsideRevenue = revenue
            record.cogs = cogs
            s.history.append(record)
        }
        data.cardStore = s
    }

    private func contactPoints(_ c: SupplyContract, _ delta: Int) { addPoints(c.contactID, delta) }

    /// Each End Day: a product that turned hot raises the question, and a contract with a delivery today delivers. A short delivery
    /// costs 10% of the missing value and 10 points. The second short in a row ends the contract and costs 20 points.
    func contractsEndDay() -> [String] {
        guard data.cardStore != nil else { return [] }
        var lines: [String] = []
        let today = data.day
        // An offer that ran out.
        if let offers = data.cardStore?.business?.contractOffers, offers.contains(where: { ($0.lastDay ?? 0) < today }) {
            updateBusiness { $0.contractOffers = ($0.contractOffers ?? []).filter { ($0.lastDay ?? 0) >= today }.nilIfEmpty }
        }
        for c in contracts {
            guard var cur = contracts.first(where: { $0.id == c.id }) else { continue }
            let hot = SetLibrary.product(cur.productID)?.isHot() ?? false
            // The question: ask once while the product is hot. It resets after the delivery.
            if hot, cur.hotAsk != true {
                updateContracts { list in if let i = list.firstIndex(where: { $0.id == c.id }) { list[i].hotAsk = true } }
                lines.append("\(cur.productName) is hot now. Your contract with \(cur.buyer) delivers it on day \(cur.nextDay + 1). Pick Deliver or Break on the Business screen.")
            }
            guard today >= cur.nextDay else { continue }
            cur = contracts.first(where: { $0.id == c.id }) ?? cur
            // A hot product with no "Deliver" does not go. No answer is a break.
            let blocked = hot && cur.hotDeliver != true
            let stock = blocked ? [] : contractStock(cur.productID)
            let sending = Array(stock.sorted { $0.paid > $1.paid }.prefix(cur.units))
            let missing = cur.units - sending.count
            if !sending.isEmpty {
                let ids = Set(sending.map(\.id))
                let revenue = ((Double(sending.count) * cur.price) * 100).rounded() / 100
                let cogs = sending.reduce(0) { $0 + $1.paid }
                data.sealed.removeAll { ids.contains($0.id) }
                bizLedger(revenue, .sale, "Supply contract · \(cur.buyer) · \(sending.count) \(cur.productName)")
                bookContractSale(units: sending.count, revenue: revenue, cogs: cogs)
                if hot { noteAllocationSold(Array(ids), offShelf: true) }
            }
            var ended = false
            if missing <= 0 {
                lines.append("Delivered \(sending.count) \(cur.productName) to \(cur.buyer) for \(money(Double(sending.count) * cur.price)).")
                cur.shorts = nil
            } else {
                let penalty = ((Double(missing) * cur.price * Balance.contractShortPenalty) * 100).rounded() / 100
                var penaltyLine: String?
                if penalty >= 0.005 {
                    if bizAffordBeforeRent(penalty) {
                        bizLedger(-penalty, .businessCosts, "Short delivery penalty · \(cur.buyer)")
                    } else {
                        penaltyLine = "The business account could not pay the penalty with the rent held back. " + sendToCollections(creditor: "Short delivery penalty · \(cur.buyer)", balance: penalty, accrued: 0)
                    }
                }
                let second = (cur.shorts ?? 0) >= 1
                cur.shorts = (cur.shorts ?? 0) + 1
                contactPoints(cur, -(second ? Balance.contractEndPoints : Balance.contractShortPoints))
                let reason = blocked ? "The product is hot, and you did not pick Deliver." : "The store had \(sending.count) of \(cur.units) units."
                lines.append("Short delivery to \(cur.buyer): \(reason) The penalty is \(money(penalty)). \(cur.buyer) trusts you \(second ? Balance.contractEndPoints : Balance.contractShortPoints) points less.\(second ? " The contract ended." : "")")
                if let penaltyLine { lines.append(penaltyLine) }
                if second { ended = true }
            }
            cur.deliveriesLeft -= 1
            cur.nextDay += Balance.contractGapDays
            cur.hotAsk = nil
            cur.hotDeliver = nil
            if cur.deliveriesLeft <= 0 && !ended {
                ended = true
                lines.append("The supply contract with \(cur.buyer) is done.")
            }
            let snapshot = cur
            updateContracts { list in
                if ended { list.removeAll { $0.id == snapshot.id } } else if let i = list.firstIndex(where: { $0.id == snapshot.id }) { list[i] = snapshot }
            }
        }
        if storeIsBuilt, Double.random(in: 0..<1) < Balance.contractOfferChance, rollContractOffer(startDay: data.day + 1) {
            lines.append("A store offered you a supply contract. Open the Business screen.")
        }
        return lines
    }

    /// The store closes: each contract breaks, and the buyer trusts the player less.
    func contractsAtClose() -> String? {
        let list = contracts
        guard !list.isEmpty else { return nil }
        for c in list { contactPoints(c, -Balance.contractBrokenAtClosePoints) }
        return "\(list.count) supply contract\(list.count == 1 ? "" : "s") ended with the store. \(list.map(\.buyer).joined(separator: " and ")) trust\(list.count == 1 ? "s" : "") you \(Balance.contractBrokenAtClosePoints) points less."
    }
}


extension Array {
    /// Nil for an empty array, so an Optional field of an old save stays out of the file.
    var nilIfEmpty: [Element]? { isEmpty ? nil : self }
}
