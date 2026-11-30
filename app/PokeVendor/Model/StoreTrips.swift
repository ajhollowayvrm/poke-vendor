import Foundation

// Trips (docs/proposals/travel.md, sections 4 and 6): the player drives one leg at a time. A store visit costs time from
// what the player buys. This file has the drive itself and the store run, stop by stop.

extension Balance {
    /// The look-around time at a store, in minutes (proposal section 4).
    static let lookMinutesBigStore = 5.0
    static let lookMinutesGameShop = 8.0
    /// Each item the player takes, and the checkout line when the player buys at least one item.
    static let minutesPerItem = 1.5
    static let checkoutMinutes = 3.0
    static let checkoutBusyFactor = 1.5
    static let checkoutRestockFactor = 2.0
}

@MainActor
extension GameStore {
    /// Why the player cannot drive to `place` now, or nil.
    func departureBlock(to place: Place) -> String? {
        if activeEvent != nil || activeStream != nil { return "Finish your visit first" }
        if place == location { return "You are here" }
        let d = drive(from: location, to: place, hour: data.hour)
        let arrive = data.hour + d.hours
        if arrive > Balance.lateNightLimit { return "Too late to get there today" }
        // Phase 3 makes the job a place. Until then, a drive cannot run into the work shift.
        if worksToday, data.hour < Balance.workEnd, arrive > Balance.workStart { return "You work 9 AM – 5 PM" }
        return nil
    }

    /// Drives to `place`: the clock moves by the drive, the gas is paid, and the player is there. A trip that leaves
    /// home rolls the car break-in once. Returns the drive, or nil when the drive is blocked.
    @discardableResult
    func travel(to place: Place) -> Drive? {
        guard departureBlock(to: place) == nil else { return nil }
        let from = location
        let d = drive(from: from, to: place, hour: data.hour)
        if d.gas > 0 { addLedger(-d.gas, .gas, "Gas · \(d.miles) mi to \(placeName(place))") }
        data.hour += d.hours
        data.location = place == .home ? nil : place
        if from == .home, place != .home { rollCarBreakIn(trip: "your trip to \(placeName(place))") }
        if let e = d.event { log("\(e.title): +\(Int(e.delay))m on the drive to \(placeName(place)).") }
        save()
        return d
    }

    /// The name of a place, for a line or a row.
    func placeName(_ place: Place) -> String {
        switch place {
        case .home: "home"
        case .store(let s): s.rawValue
        case .show(let size): size == .small ? "the hotel hall" : "the convention center"
        case .sale(let id): data.sales.first { $0.id == id }?.name ?? "the sale"
        case .meet(let kind): kind == .leagueNight ? leagueShop(day: data.day).rawValue : kind.place
        case .meetup: "the meetup spot"
        case .machine(let m): m.rawValue.replacingOccurrences(of: " card machine", with: "")
        case .vending(let host): "the \(host.rawValue.lowercased())"
        case .storage: "your storage unit"
        case .ownStore: data.cardStore?.name ?? "your store"
        case .job: "work"
        case .opportunity(let id): data.opportunities.first { $0.id == id }?.title ?? "the meeting"
        }
    }

    // MARK: - The visit time

    /// The minutes a store visit takes, from what the player bought (proposal section 4).
    func visitMinutes(at shop: LocalStore, items: Int, arrival: Double) -> Double {
        var minutes = shop.isGameShop ? Balance.lookMinutesGameShop : Balance.lookMinutesBigStore
        minutes += Double(items) * Balance.minutesPerItem
        if items > 0 {
            let h = arrival.truncatingRemainder(dividingBy: 24)
            let busy = weekday == 5 || (h >= 11 && h < 14) || (h >= 16 && h < 19)
            var line = Balance.checkoutMinutes * (busy ? Balance.checkoutBusyFactor : 1)
            let slot = vendorSlot(shop)
            if !shop.isGameShop, slot.weekday == weekday, h >= slot.hour, h < slot.hour + 1 { line *= Balance.checkoutRestockFactor }
            minutes += line
        }
        return minutes.rounded()
    }

    /// The visit minutes at the stop the player is at now, from the run's count of items.
    var currentVisitMinutes: Double {
        guard let run = data.activeStoreRun, run.index < run.stops.count else { return 0 }
        return visitMinutes(at: run.stops[run.index], items: run.itemsHere ?? 0, arrival: run.arrivalHere ?? data.hour)
    }

    // MARK: - The store run, stop by stop

    /// Drives to the first store of a run and opens it. Returns false when the drive is blocked.
    @discardableResult
    func startStoreTrip(to first: LocalStore) -> Bool {
        guard data.activeStoreRun == nil, travel(to: .store(first)) != nil else { return false }
        // Both game shops get their start points now, so the summary counts any game shop the run visits.
        let points = Dictionary(uniqueKeysWithValues: LocalStore.allCases.filter(\.isGameShop).map { ($0.rawValue, shop($0).points) })
        data.activeStoreRun = StoreRunState(stops: [first], startHour: data.hour, startPoints: points, arrivalHere: data.hour, itemsHere: 0)
        arriveOnTrip(at: first)
        save()
        return true
    }

    /// Leaves the stop the player is at: the visit time passes. Then drives to the next store.
    @discardableResult
    func continueStoreTrip(to shop: LocalStore) -> Bool {
        guard var run = data.activeStoreRun, run.index < run.stops.count else { return false }
        let visit = currentVisitMinutes
        data.hour = min(Balance.lateNightLimit, data.hour + visit / 60)
        guard travel(to: .store(shop)) != nil else {
            // The drive did not go. The visit time stays spent: the player stood at the door.
            save()
            return false
        }
        run.stops.append(shop)
        run.index = run.stops.count - 1
        run.arrivalHere = data.hour
        run.itemsHere = 0
        data.activeStoreRun = run
        arriveOnTrip(at: shop)
        save()
        return true
    }

    /// Leaves the stop and drives home. The run stays open for its summary until the player closes it.
    func endStoreTripHome() {
        guard var run = data.activeStoreRun, run.index < run.stops.count else { return }
        let visit = currentVisitMinutes
        data.hour = min(Balance.lateNightLimit, data.hour + visit / 60)
        let d = drive(from: location, to: .home, hour: data.hour)
        // The drive home always goes, even late at night.
        if d.gas > 0 { addLedger(-d.gas, .gas, "Gas · \(d.miles) mi home") }
        data.hour = min(Balance.lateNightLimit, data.hour + d.hours)
        data.location = nil
        if let e = d.event { log("\(e.title): +\(Int(e.delay))m on the drive home.") }
        run.index = run.stops.count
        data.activeStoreRun = run
        log("Store run: \(run.stops.map(\.rawValue).joined(separator: ", ")). Home at \(GameStore.clock(data.hour)).")
        save()
    }

    /// Counts an item bought at the stop, for the visit time.
    func noteTripItem() {
        updateStoreRun { $0.itemsHere = ($0.itemsHere ?? 0) + 1 }
    }

    /// The arrival at a store: a game shop records the visit, and a big store records the vendor and the visit lines.
    private func arriveOnTrip(at shop: LocalStore) {
        if shop.isGameShop {
            var state = self.shop(shop)
            state.lastVisitDay = data.day
            data.shops[shop.rawValue] = state
        } else {
            arrive(at: shop, hour: data.hour)
        }
    }
}
