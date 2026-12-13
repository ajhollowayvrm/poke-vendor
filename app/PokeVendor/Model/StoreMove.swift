import Foundation

// Move the store, and the lease takeover (docs/proposals/business-funding.md, 2D). The player moves the store to another location with a new
// lease. A rival shop that closes leaves its space as a lease takeover: less rent and half the build-out, for key money.
//
// - The store is one thing, so everything the store owns goes with it: the staff, the rating, the level, the loyalty, the events, the distributor
//   account, the fixtures, the bigger unit, the consigned cards, the vending machine, and every item (the shelves, the cases, the showcase, the
//   back room, the pack display, and the player's own items in the back room). No item changes its status in a move. `placement(of:)` says the same
//   place before and after, and each item gets a line in its trail.
// - The store closes for a 7-day build-out at the new site. The opening tasks start again with the license, the inspection, and the register done.
// - The old lease ends on the day: the buyout of `leaseBuyout(_:)` (zero in the notice window), and the old deposit comes back only with no buyout.

extension Balance {
    /// What the move itself costs: the movers and the new sign.
    static let moveFee = 1_500.0
    /// Customers must find the new site.
    static let moveAwarenessLoss = 10.0
    /// A lease takeover: key money in rents, the share of the build-out that is left to do, the rent against the location's rent, and the days the
    /// offer stays open after the shop closes.
    static let takeoverKeyRents = 3
    static let takeoverBuildoutShare = 0.5
    static let takeoverRentFactor = 0.9
    static let takeoverOfferDays = 14
}

/// What a move costs, in full, before the player picks it.
struct MoveQuote: Hashable {
    let location: StoreLocation
    let term: Int
    let takeover: Bool
    /// The old lease: the buyout, the rent that the landlord deferred, and the deposit that comes back (only with no buyout).
    let buyout: Double
    let deferred: Double
    let depositBack: Double
    /// The new lease: the rent for each period before the space factor, the first rent that the store pays, and the deposit of one rent.
    let rent: Double
    let firstRent: Double
    let deposit: Double
    let buildout: Double
    let fee: Double
    let keyMoney: Double

    /// Everything that leaves the business account.
    var outflow: Double { buyout + deferred + firstRent + deposit + buildout + fee + keyMoney }
    /// The most that the business account must hold: what leaves, less the deposit that comes back.
    var net: Double { outflow - depositBack }
}

/// An open lease takeover: the closed rival, the space, and the last day.
struct TakeoverOffer: Hashable {
    let rival: String
    let location: StoreLocation
    let lastDay: Int
}

@MainActor
extension GameStore {
    /// The takeover that is open now: the space of a rival shop that closed, for 14 days. Nil: none.
    var takeoverOffer: TakeoverOffer? {
        guard data.cardStore != nil else { return nil }
        for m in business.rivals ?? [] where m.takeoverOffered == true {
            guard let closed = m.closedDay, let place = m.location, data.day <= closed + Balance.takeoverOfferDays - 1 else { continue }
            return TakeoverOffer(rival: m.rival, location: place, lastDay: closed + Balance.takeoverOfferDays - 1)
        }
        return nil
    }

    /// The cost of a move to `location` for `term` periods. Nil with no store.
    func moveQuote(to location: StoreLocation, term: Int, takeover: Bool = false) -> MoveQuote? {
        guard let s = data.cardStore else { return nil }
        var rent = location.rent(term: term)
        if takeover { rent = (rent * Balance.takeoverRentFactor).rounded() }
        let buyout = leaseBuyout(s)
        let first = s.paidRent(rent)
        return MoveQuote(location: location, term: term, takeover: takeover, buyout: buyout, deferred: deferredRentOwed,
                         depositBack: buyout == 0 ? s.deposit : 0, rent: rent, firstRent: first, deposit: rent,
                         buildout: takeover ? (location.buildout * Balance.takeoverBuildoutShare).rounded() : location.buildout,
                         fee: Balance.moveFee, keyMoney: takeover ? first * Double(Balance.takeoverKeyRents) : 0)
    }

    /// Why the player cannot move now, or nil. The business account must cover the whole cost.
    func moveBlock(to location: StoreLocation, term: Int, takeover: Bool = false) -> String? {
        guard let s = data.cardStore, hasBusinessAccount else { return "You have no store to move." }
        guard Balance.leaseTerms.contains(term) else { return "Pick a term." }
        if data.day < s.openDay { return "The store is still in its build-out. Move it after it opens." }
        if takeover {
            guard let offer = takeoverOffer, offer.location == location else { return "That space is not open for a takeover." }
        } else if location == s.location {
            return "The store is here already."
        }
        let atShow = (data.raw + data.slabs).contains { $0.fromStore == true } || data.sealed.contains { $0.fromStore == true }
        if atShow { return "Store items are out at a show. Move the store after they come back." }
        guard let q = moveQuote(to: location, term: term, takeover: takeover) else { return "You have no store to move." }
        if !bizAfford(q.net) { return "The business account needs \(money(q.net)) to move. It has \(money(businessCash))." }
        return nil
    }

    /// Every item that the store holds: store stock on the floor and in the back room, and the player's own items in the back room.
    private var storeItemIDs: Set<UUID> {
        func held(_ status: ItemStatus?) -> Bool {
            if Self.isInStore(status) { return true }
            if case .stockroom? = status { return true }
            return false
        }
        return Set(data.raw.filter { held($0.status) }.map(\.id) + data.slabs.filter { held($0.status) }.map(\.id) + data.sealed.filter { held($0.status) }.map(\.id))
    }

    /// The player moves the store. The business account pays the old lease, the new lease, the build-out, and the move. The store closes for 7 days.
    /// Returns the text for the screen, or nil when the move is refused.
    @discardableResult
    func moveStore(to location: StoreLocation, term: Int, takeover: Bool = false) -> String? {
        guard moveBlock(to: location, term: term, takeover: takeover) == nil, let q = moveQuote(to: location, term: term, takeover: takeover),
              let old = data.cardStore else { return nil }
        let name = old.name
        let from = old.location
        let today = data.day
        let ids = storeItemIDs
        let rivalName = takeoverOffer?.rival ?? "the rival shop"
        if q.deferred >= 0.01 { bizLedger(-q.deferred, .storeRent, "Deferred rent · \(name)") }
        if q.buyout > 0 { bizLedger(-q.buyout, .storeRent, "Lease buyout · \(name)") }
        // The deposit went out as store setup, so it comes back as store setup. It is not income.
        if q.depositBack > 0 { bizLedger(q.depositBack, .storeSetup, "Deposit back · \(name)") }
        bizLedger(-q.firstRent, .storeRent, "First rent · \(name) · \(location.name)")
        bizLedger(-q.deposit, .storeSetup, "Security deposit · \(name) · \(location.name)")
        bizLedger(-q.buildout, .storeSetup, "Build-out · \(name) · \(location.name)")
        bizLedger(-q.fee, .storeSetup, "Moving costs · \(name)")
        if q.keyMoney > 0 { bizLedger(-q.keyMoney, .storeSetup, "Key money · \(name) · \(location.name)") }
        guard var s = data.cardStore else { return nil }
        s.location = location
        s.leaseDay = today
        s.openDay = today + Balance.storeBuildDays
        s.deposit = q.deposit
        s.movedFrom = from
        s.movedDay = today
        var lease = StoreLease(periods: term, endDay: today + term * Balance.rentCycleDays, rent: q.rent)
        lease.rentPaid = q.firstRent
        s.lease = lease
        // The customers must find the new site. The opening starts again: the license, the inspection, and the register are done.
        var b = s.business ?? BusinessState()
        b.awareness = max(0, b.awareness - Balance.moveAwarenessLoss)
        var plan = OpeningPlan()
        plan.licenseReadyDay = today
        plan.inspectionPassed = true
        plan.posDone = true
        b.opening = plan
        if takeover, let i = b.rivals?.firstIndex(where: { $0.takeoverOffered == true }) { b.rivals?[i].takeoverOffered = false }
        s.business = b
        data.cardStore = s
        addTrail(ids, "Moved with the store to \(location.name)")
        let kind = takeover ? "took over the space of \(rivalName) at" : "moved to"
        let text = "You \(kind) \(location.name) with \(name). A \(term)-period lease, rent \(money(s.rent)) a period. The build-out takes \(Balance.storeBuildDays) days: \(name) opens on day \(s.openDay + 1). The move cost \(money(q.net)). \(ids.count) item\(ids.count == 1 ? "" : "s") went with the store. Awareness −\(Int(Balance.moveAwarenessLoss))."
        log(text, cash: -q.net)
        save()
        return text
    }
}
