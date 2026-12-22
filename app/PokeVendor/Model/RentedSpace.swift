import Foundation

// A rented showcase at a game shop, or a booth at the antique mall (docs/proposals/early-game.md, section 1). The
// player pays a fixed rent for each 4 weeks and sets each price. The host takes a small cut of each sale. Items go in
// and come out at the place. The host changes a price tag by phone.

extension Balance {
    static let showcaseRent = 60.0
    static let boothRent = 120.0
    static let rentalDays = 28
    static let showcaseCut = 0.08
    static let boothCut = 0.10
    static let showcaseRoom = 30
    static let boothRoom = 60
    /// The share of the items stolen in each 4 weeks. The Locked display case upgrade halves it at a showcase.
    static let showcaseTheft = 0.005
    static let boothTheft = 0.01
    /// The daily chance that an item at market sells. A higher price sells less often (the consignment curve).
    static let showcaseSaleChance = 0.035
    static let boothSaleChance = 0.025
    /// The booth gets more buyers on Saturday and Sunday.
    static let boothWeekendFactor = 1.8
    /// Casual buyers at the booth: an item over this price sells at half the chance.
    static let boothCasualTop = 200.0
    /// The days before the rent that the hub warns when the account cannot pay.
    static let rentalWarningDays = 3
}

/// A rented selling space.
enum RentSpot: Codable, Hashable {
    /// A glass case at a game shop.
    case showcase(LocalStore)
    /// A booth at the antique mall.
    case booth

    /// The place where items go in and come out.
    var host: LocalStore {
        switch self {
        case .showcase(let shop): shop
        case .booth: .antiqueMall
        }
    }

    var name: String {
        switch self {
        case .showcase(let shop): "your rented case at \(shop.rawValue)"
        case .booth: "your booth at \(LocalStore.antiqueMall.rawValue)"
        }
    }

    var title: String {
        switch self {
        case .showcase(let shop): "Rented case · \(shop.rawValue)"
        case .booth: "Booth · \(LocalStore.antiqueMall.rawValue)"
        }
    }

    var rent: Double { self == .booth ? Balance.boothRent : Balance.showcaseRent }
    var cut: Double { self == .booth ? Balance.boothCut : Balance.showcaseCut }
    var room: Int { self == .booth ? Balance.boothRoom : Balance.showcaseRoom }
    /// Only the booth holds sealed product.
    var holdsSealed: Bool { self == .booth }

    /// The spaces the player can rent: a showcase at each game shop, and the booth.
    static let all: [RentSpot] = [.showcase(.castle), .showcase(.topDeck), .booth]
}

/// One rental: its rent day and its totals.
struct Rental: Codable, Hashable, Identifiable {
    let spot: RentSpot
    let startDay: Int
    var nextRentDay: Int
    var sold = 0
    var revenue = 0.0
    var id: RentSpot { spot }
}

/// An item in a rented space, with the player's price (`ItemStatus.rented`).
struct RentedItem: Codable, Hashable {
    let spot: RentSpot
    var price: Double
    let since: Int
}

#if DEBUG
extension GameStore {
    /// Tests only: forces the sale roll and the theft roll of each rented item.
    static var forceRentalSale: Bool?
    static var forceRentalTheft: Bool?
}
#endif

@MainActor
extension GameStore {
    func rental(_ spot: RentSpot) -> Rental? { data.rentals.first { $0.spot == spot } }

    /// The items in a space: cards, slabs, and sealed product.
    func rentedCount(_ spot: RentSpot) -> Int {
        func here(_ s: ItemStatus?) -> Bool { if case .rented(let r) = s { return r.spot == spot }; return false }
        return data.raw.filter { here($0.status) }.count + data.slabs.filter { here($0.status) }.count
            + data.sealed.filter { here($0.status) }.count
    }

    /// Why the player cannot rent the space now, or nil.
    /// The player must go to the host to sign up: the space is free to rent, and the player is not at the host.
    func rentNeedsTrip(_ spot: RentSpot) -> Bool {
        if rental(spot) != nil { return false }
        if case .showcase = spot, data.cardStore != nil, !shopTie(spot.host) { return false }
        return location != .store(spot.host)
    }

    func rentBlock(_ spot: RentSpot) -> String? {
        if rental(spot) != nil { return "You rent it already" }
        if case .showcase = spot, data.cardStore != nil, !shopTie(spot.host) {
            return "With your own store, the shop rents a case to you at \(Balance.shopTieLevel.rawValue) standing"
        }
        if rentNeedsTrip(spot) { return "Go to \(spot.host.rawValue) to sign up" }
        if !canAfford(spot.rent) { return "You need \(money(spot.rent)) for the first 4 weeks" }
        return nil
    }

    /// Rents the space: the first 4 weeks are paid now.
    @discardableResult
    func rent(_ spot: RentSpot) -> Bool {
        guard rentBlock(spot) == nil else { return false }
        addLedger(-spot.rent, .rent, "Rent · \(spot.title)")
        data.rentals.append(Rental(spot: spot, startDay: data.day, nextRentDay: data.day + Balance.rentalDays))
        log("You rented \(spot.name) for \(money(spot.rent)) for each 4 weeks. The host takes \(Int(spot.cut * 100))% of each sale.",
            cash: -spot.rent)
        save()
        return true
    }

    /// Ends a rental. Every item in the space comes home.
    func endRental(_ spot: RentSpot) {
        let home = takeAllHome(spot)
        data.rentals.removeAll { $0.spot == spot }
        log("You ended \(spot.name). \(home) item\(home == 1 ? "" : "s") came home.")
        save()
    }

    /// Clears the status of every item in the space. Returns the count.
    private func takeAllHome(_ spot: RentSpot) -> Int {
        var count = 0
        func clear(_ s: inout ItemStatus?) {
            if case .rented(let r) = s, r.spot == spot { s = nil; count += 1 }
        }
        for i in data.raw.indices { clear(&data.raw[i].status) }
        for i in data.slabs.indices { clear(&data.slabs[i].status) }
        for i in data.sealed.indices { clear(&data.sealed[i].status) }
        return count
    }

    /// Why the player cannot move items in or out now, or nil. The player must be at the place.
    func restockBlock(_ spot: RentSpot) -> String? {
        guard rental(spot) != nil else { return "You do not rent it" }
        return location == .store(spot.host) ? nil : "Go to \(spot.host.rawValue) to move items"
    }

    /// The price an item starts at in a space: its quote (docs/55-quotes.md).
    func rentalStartPrice(_ market: Double) -> Double { max(0.5, (market * 100).rounded() / 100) }

    /// Puts items in the space at their market price, while the room lasts. Returns the count placed.
    @discardableResult
    func placeInRental(_ ids: Set<UUID>, spot: RentSpot) -> Int {
        guard restockBlock(spot) == nil else { return 0 }
        var room = spot.room - rentedCount(spot)
        let today = data.day
        var count = 0
        // Each loop works on a copy of the item and writes it back, so nothing reads `data` during the write.
        for i in data.raw.indices where room > 0 && ids.contains(data.raw[i].id) {
            var card = data.raw[i]
            guard card.status.isSellable, !card.setAside else { continue }
            card.status = .rented(RentedItem(spot: spot, price: rentalStartPrice(seenPrice(of: card)), since: today))
            data.raw[i] = card
            room -= 1; count += 1
        }
        for i in data.slabs.indices where room > 0 && ids.contains(data.slabs[i].id) {
            var card = data.slabs[i]
            guard card.status.isSellable, !card.setAside else { continue }
            card.status = .rented(RentedItem(spot: spot, price: rentalStartPrice(seenPrice(of: card)), since: today))
            data.slabs[i] = card
            room -= 1; count += 1
        }
        if spot.holdsSealed {
            for i in data.sealed.indices where room > 0 && ids.contains(data.sealed[i].id) {
                var item = data.sealed[i]
                guard item.status.isSellable, !item.setAside else { continue }
                let price = rentalStartPrice(seenPrice(of: item))
                item.status = .rented(RentedItem(spot: spot, price: price, since: today))
                data.sealed[i] = item
                room -= 1; count += 1
            }
        }
        guard count > 0 else { return 0 }
        noteTripExtra(at: spot.host)
        log("Put \(count) item\(count == 1 ? "" : "s") in \(spot.name).")
        save()
        return count
    }

    /// Takes items out of the space. They come home at once.
    @discardableResult
    func takeFromRental(_ ids: Set<UUID>, spot: RentSpot) -> Int {
        guard restockBlock(spot) == nil else { return 0 }
        var count = 0
        func take(_ s: inout ItemStatus?, _ id: UUID) {
            if ids.contains(id), case .rented(let r) = s, r.spot == spot { s = nil; count += 1 }
        }
        for i in data.raw.indices { let id = data.raw[i].id; take(&data.raw[i].status, id) }
        for i in data.slabs.indices { let id = data.slabs[i].id; take(&data.slabs[i].status, id) }
        for i in data.sealed.indices { let id = data.sealed[i].id; take(&data.sealed[i].status, id) }
        if count > 0 { save() }
        return count
    }

    /// Changes the price of an item in a space. The host changes the tag, so the player does not need to be there.
    func setRentalPrice(_ id: UUID, _ price: Double) {
        let price = max(0.5, (price * 100).rounded() / 100)
        func set(_ s: inout ItemStatus?) {
            if case .rented(var r) = s { r.price = price; s = .rented(r) }
        }
        if let i = data.raw.firstIndex(where: { $0.id == id }) { set(&data.raw[i].status) }
        if let i = data.slabs.firstIndex(where: { $0.id == id }) { set(&data.slabs[i].status) }
        if let i = data.sealed.firstIndex(where: { $0.id == id }) { set(&data.sealed[i].status) }
        save()
    }

    /// The daily chance that an item sells, from its price against its market.
    func rentalSaleChance(spot: RentSpot, price: Double, market: Double, weekday: Int, sealed: Bool) -> Double {
        guard market > 0 else { return 0 }
        let ratio = min(3, max(0.5, price / market))
        var chance = (spot == .booth ? Balance.boothSaleChance : Balance.showcaseSaleChance) * exp(-(ratio - 1) * 4)
        if spot == .booth {
            if weekday >= 5 { chance *= Balance.boothWeekendFactor }
            if price > Balance.boothCasualTop { chance *= 0.5 }
        }
        return min(0.5, chance * PriceCycle.seasonDemand(sealed: sealed))
    }

    /// The daily chance that one item in the space is stolen.
    func rentalTheftChance(_ spot: RentSpot) -> Double {
        if spot == .booth { return Balance.boothTheft / Double(Balance.rentalDays) }
        return Balance.showcaseTheft / Double(Balance.rentalDays) * (hasUpgrade(.lockedCase) ? 0.5 : 1)
    }

    /// End Day: the rent on its day, the sales of the day that ended, and theft. Runs after the day moves.
    func rentalsEndDay() -> [String] {
        guard !data.rentals.isEmpty else { return [] }
        var lines: [String] = []
        let today = data.day
        // The day that ended sets the traffic.
        let weekday = (today - 1) % 7
        // A store owner below Trusted loses the showcase: the shop rents to another store only at Trusted (Model/ShopTies.swift).
        if data.cardStore != nil {
            for r in data.rentals { if case .showcase = r.spot, !shopTie(r.spot.host) {
                let home = takeAllHome(r.spot)
                data.rentals.removeAll { $0.spot == r.spot }
                lines.append("\(r.spot.host.rawValue) ended \(r.spot.name): the shop rents to another store only at \(Balance.shopTieLevel.rawValue). \(home) item\(home == 1 ? "" : "s") came home.")
            } }
        }
        // The rent on its day. An unpaid rent ends the rental, and the items come home.
        for r in data.rentals where today >= r.nextRentDay {
            if canPay(r.spot.rent, from: .personal) {
                addLedger(-r.spot.rent, .rent, "Rent · \(r.spot.title)")
                if let i = data.rentals.firstIndex(where: { $0.spot == r.spot }) { data.rentals[i].nextRentDay += Balance.rentalDays }
                lines.append("You paid \(money(r.spot.rent)) rent for \(r.spot.name).")
            } else {
                let home = takeAllHome(r.spot)
                data.rentals.removeAll { $0.spot == r.spot }
                lines.append("You could not pay the \(money(r.spot.rent)) rent for \(r.spot.name). The host ended it, and \(home) item\(home == 1 ? "" : "s") came home.")
            }
        }
        let spots = Set(data.rentals.map(\.spot))
        guard !spots.isEmpty else { return lines }
        var sales: [RentSpot: (count: Int, revenue: Double)] = [:]
        // Each sale or theft. Returns true when the item left.
        func roll(name: String, spot: RentSpot, price: Double, market: Double, sealed: Bool, paid: Double?, id: UUID,
                  fake: FakeTier?, known: Bool) -> Bool {
            var stolen = Double.random(in: 0..<1) < rentalTheftChance(spot)
            var sells = Double.random(in: 0..<1) < rentalSaleChance(spot: spot, price: price, market: market, weekday: weekday, sealed: sealed)
            #if DEBUG
            stolen = GameStore.forceRentalTheft ?? stolen
            sells = GameStore.forceRentalSale ?? sells
            #endif
            if stolen {
                lines.append("Someone stole your \(name) from \(spot.name).")
                return true
            }
            guard sells else { return false }
            let net = (price * (1 - spot.cut) * 100).rounded() / 100
            addLedger(net, .sale, "\(name) · \(spot.title) · sold \(money(price))")
            addReceipt(name: name, venue: spot.title, price: price, net: net, paid: paid, ids: [id], offShelf: true)
            if let fake {
                recordBadSale(item: name, channel: spot.title, price: price, fake: fake, known: known, refunds: false,
                              shop: spot.host.isGameShop ? spot.host : nil, sealed: sealed)
            }
            let s = sales[spot] ?? (0, 0)
            sales[spot] = (s.count + 1, s.revenue + price)
            lines.append("Sold from \(spot.name): \(name) for \(money(price)). You got \(money(net)) after the \(Int(spot.cut * 100))% cut.")
            return true
        }
        // Copies of the arrays, so the rolls never read `data` during a write to it.
        var raw: [OwnedCard] = []
        for card in data.raw {
            if case .rented(let r) = card.status, spots.contains(r.spot),
               roll(name: card.print.name, spot: r.spot, price: r.price, market: card.realMarket, sealed: false, paid: card.paid,
                    id: card.id, fake: card.fake, known: card.isKnownFake) { continue }
            raw.append(card)
        }
        var slabs: [OwnedCard] = []
        for card in data.slabs {
            if case .rented(let r) = card.status, spots.contains(r.spot),
               roll(name: "\(card.print.name) \(card.grade?.label ?? "")", spot: r.spot, price: r.price, market: card.realMarket,
                    sealed: false, paid: card.paid, id: card.id, fake: card.fake, known: card.isKnownFake) { continue }
            slabs.append(card)
        }
        var sealed: [SealedItem] = []
        for item in data.sealed {
            if case .rented(let r) = item.status, spots.contains(r.spot),
               roll(name: item.name, spot: r.spot, price: r.price, market: realMarket(of: item), sealed: true, paid: item.paid,
                    id: item.id, fake: item.fake, known: item.isKnownFake) { continue }
            sealed.append(item)
        }
        data.raw = raw
        data.slabs = slabs
        data.sealed = sealed
        for (spot, s) in sales {
            if let i = data.rentals.firstIndex(where: { $0.spot == spot }) {
                data.rentals[i].sold += s.count
                data.rentals[i].revenue += s.revenue
            }
        }
        return lines
    }

    /// The rentals whose rent comes soon while the personal account cannot pay it, for a hub alert.
    var rentalsAtRisk: [Rental] {
        let today = data.day
        // The same check as the rent day: the cash, plus the card when a pay mode uses it.
        return data.rentals.filter { $0.nextRentDay - today <= Balance.rentalWarningDays && !canPay($0.spot.rent, from: .personal) }
    }
}

/// One item in a rented space, for a list.
struct RentedRow: Identifiable, Hashable {
    let id: UUID
    let name: String
    let market: Double
    let item: RentedItem
}

@MainActor
extension GameStore {
    /// The items in a space, the most valuable first. One pass over each array.
    func rentedRows(_ spot: RentSpot) -> [RentedRow] {
        var out: [RentedRow] = []
        for c in data.raw { if case .rented(let r) = c.status, r.spot == spot { out.append(RentedRow(id: c.id, name: c.print.name, market: c.market, item: r)) } }
        for c in data.slabs {
            if case .rented(let r) = c.status, r.spot == spot {
                out.append(RentedRow(id: c.id, name: "\(c.print.name) \(c.grade?.label ?? "")", market: c.market, item: r))
            }
        }
        for s in data.sealed { if case .rented(let r) = s.status, r.spot == spot { out.append(RentedRow(id: s.id, name: s.name, market: market(of: s), item: r)) } }
        return out.sorted { $0.market > $1.market }
    }

    /// The items in hand that can go in a space, the most valuable first.
    func rentableRows(_ spot: RentSpot) -> [(id: UUID, name: String, market: Double)] {
        var out: [(id: UUID, name: String, market: Double)] = []
        for c in data.raw where c.status.isSellable && !c.setAside { out.append((c.id, c.print.name, c.market)) }
        for c in data.slabs where c.status.isSellable && !c.setAside { out.append((c.id, "\(c.print.name) \(c.grade?.label ?? "")", c.market)) }
        if spot.holdsSealed {
            for s in data.sealed where s.status.isSellable && !s.setAside { out.append((s.id, s.name, market(of: s))) }
        }
        return out.sorted { $0.market > $1.market }
    }
}
