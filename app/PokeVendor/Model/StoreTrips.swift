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
    /// A sale to a game shop, a buy-in, a consignment, or a pickup of a held item.
    static let minutesPerShopDeal = 5.0
}

@MainActor
extension GameStore {
    /// Why the player cannot drive to `place` when they leave at `leaving` (now when nil), or nil.
    func departureBlock(to place: Place, leaving: Double? = nil) -> String? {
        if activeEvent != nil || activeStream != nil { return "Finish your visit first" }
        if place == location { return "You are here" }
        let leave = leaving ?? data.hour
        let d = drive(from: location, to: place, hour: leave)
        let arrive = leave + d.hours
        if arrive > Balance.lateNightLimit { return "Too late to get there today" }
        // A store run cannot drive into the work shift.
        if worksToday, leave < Balance.workEnd, arrive > Balance.workStart { return "You work 9 AM – 5 PM" }
        return nil
    }

    /// Drives to `place`: the clock moves by the drive, the gas is paid, and the player is there. A trip that leaves
    /// home rolls the car break-in once. Returns the drive, or nil when the drive is blocked.
    @discardableResult
    func travel(to place: Place) -> Drive? {
        guard departureBlock(to: place) == nil else { return nil }
        // A parked vehicle can be gone when the player comes back to it (Model/Vehicles.swift).
        rollVehicleTheft()
        let from = location
        let d = drive(from: from, to: place, hour: data.hour)
        payForTrip(d, to: "to \(placeName(place))")
        data.hour += d.hours
        data.location = place == .home ? nil : place
        // A break-in needs a car. The bus and a rideshare leave nothing in a parked car.
        if from == .home, place != .home, case .car = d.mode { rollCarBreakIn(trip: "your trip to \(placeName(place))") }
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
        case .meetup, .pickup: "the meetup spot"
        case .machine(let m): m.rawValue.replacingOccurrences(of: " card machine", with: "")
        case .vending(let host): "the \(host.rawValue.lowercased())"
        case .storage: "your storage unit"
        case .ownStore: data.cardStore?.name ?? "your store"
        case .job: "work"
        case .fleaMarket: "the fairgrounds"
        case .lastDrop: "your last delivery"
        case .dmv: "the DMV"
        case .opportunity(let id): data.opportunities.first { $0.id == id }?.title ?? "the meeting"
        }
    }

    // MARK: - Getting to a visit

    /// The hour the player can be at `place` if they leave now. A drive that runs into the work shift comes after it,
    /// from the job.
    func arrivalHour(at place: Place) -> Double {
        let d = drive(from: location, to: place, hour: data.hour)
        let arrive = data.hour + d.hours
        if worksToday, data.hour < Balance.workEnd, arrive > Balance.workStart {
            return Balance.workEnd + drive(from: .job, to: place, hour: Balance.workEnd).hours
        }
        return arrive
    }

    /// The drive time to `place` as a short note for a row, for example "18m drive". Empty when the player is there.
    func driveNote(to place: Place) -> String {
        guard place != location else { return "" }
        let d = drive(from: location, to: place, hour: data.hour, knowsEvents: hasUpgrade(.routePlanner))
        return "\(formatHours(d.hours)) \(d.mode.note)"
    }

    /// The drive note with its separator, for the middle of a detail line: " · 18m drive", or empty when here.
    func driveTag(to place: Place) -> String {
        let note = driveNote(to: place)
        return note.isEmpty ? "" : " · \(note)"
    }

    /// Gets the player to `place` for a block that starts at `start`: the work shift first when the block comes after
    /// it, then the drive. With no place, only the work shift.
    func goTo(_ place: Place?, startingAt start: Double) {
        if worksToday, data.hour < Balance.workEnd, start >= Balance.workEnd { runWorkShift() }
        if let place, place != location {
            if travel(to: place) == nil {
                // The drive is blocked only by the clock. The block was checked, so drive anyway and keep the clock.
                let d = drive(from: location, to: place, hour: data.hour)
                payForTrip(d, to: "to \(placeName(place))")
                data.hour = min(Balance.lateNightLimit, data.hour + d.hours)
                data.location = place == .home ? nil : place
            }
        }
    }

    /// The work shift: the player drives to the job, works until 5 PM, and is at the job after it. A late arrival is
    /// unpaid, and 3 late days in a week count as one skipped day (docs/proposals/travel.md, section 4).
    func runWorkShift() {
        guard worksToday, data.hour < Balance.workEnd, location != .job || data.hour < Balance.workStart else { return }
        if location != .job {
            let d = drive(from: location, to: .job, hour: max(data.hour, Balance.workStart - 1))
            // The player leaves just in time, or now when it is already late.
            let leave = max(data.hour, Balance.workStart - d.hours)
            let arrive = leave + d.hours
            payForTrip(d, to: "to work")
            if let e = d.event { log("\(e.title): +\(Int(e.delay))m on the drive to work.") }
            let late = max(0, arrive - Balance.workStart)
            if late >= 1.0 / 60 { noteLateToWork(minutes: (late * 60).rounded()) }
        }
        data.hour = Balance.workEnd
        data.location = .job
        save()
    }

    /// Records a late arrival at the job. The third late day since the last payday counts as one skipped day.
    private func noteLateToWork(minutes: Double) {
        // A shift is 8 hours. A later arrival cannot lose more than the shift.
        let minutes = min(minutes, (Balance.workEnd - Balance.workStart) * 60)
        var job = data.jobState
        job.lateMinutes = (job.lateMinutes ?? 0) + minutes
        var days = job.lateDays ?? []
        if !days.contains(data.day) { days.append(data.day) }
        var line = "You were \(Int(minutes))m late to work. The late time is unpaid."
        if days.count >= Balance.lateDaysForSkip {
            job.unpaidDays += 1
            days = []
            line += " That is \(Balance.lateDaysForSkip) late days this week, so it counts as one skipped day."
        }
        job.lateDays = days
        data.jobState = job
        log(line)
    }

    /// The warning for the morning choice: sleeping in on a work day can make the player late, and the late time is unpaid.
    var sleepInWarning: String? {
        guard data.lateHours > 0, worksToday else { return nil }
        let wake = min(Balance.dayEnd, Balance.dayStart + data.lateHours)
        let arrive = wake + drive(from: .home, to: .job, hour: wake).hours
        let late = Int(((arrive - Balance.workStart) * 60).rounded())
        return late > 0 ? "Sleeping in makes you \(late)m late to work. The late time is unpaid." : nil
    }

    /// End Day away from home: the work shift if it has not run, then the drive home. The drive counts toward a late
    /// night (docs/proposals/travel.md, section 3).
    func driveHomeForNight() {
        // The day's shift runs even when the player did nothing before End Day: they went to work.
        if worksToday, data.hour < Balance.workEnd { runWorkShift() }
        guard location != .home else { return }
        let d = drive(from: location, to: .home, hour: data.hour)
        payForTrip(d, to: "home")
        data.hour = min(Balance.lateNightLimit, data.hour + d.hours)
        data.location = nil
    }

    // MARK: - The visit time

    /// The minutes a store visit takes, from what the player bought (proposal section 4).
    func visitMinutes(at shop: LocalStore, items: Int, extras: Int = 0, arrival: Double) -> Double {
        var minutes = shop.isHunt ? Balance.lookMinutesHunt : shop.isGameShop ? Balance.lookMinutesGameShop : Balance.lookMinutesBigStore
        minutes += Double(items) * Balance.minutesPerItem + Double(extras) * Balance.minutesPerShopDeal
        if items > 0 {
            let h = arrival.truncatingRemainder(dividingBy: 24)
            let busy = weekday == 5 || (h >= 11 && h < 14) || (h >= 16 && h < 19)
            var line = Balance.checkoutMinutes * (busy ? Balance.checkoutBusyFactor : 1)
            let slot = vendorSlot(shop)
            if shop.isChain, slot.weekday == weekday, h >= slot.hour, h < slot.hour + 1 { line *= Balance.checkoutRestockFactor }
            minutes += line
        }
        return minutes.rounded()
    }

    /// The visit minutes at the stop the player is at now, from the run's count of items.
    var currentVisitMinutes: Double {
        guard let run = data.activeStoreRun, run.index < run.stops.count else { return 0 }
        return visitMinutes(at: run.stops[run.index], items: run.itemsHere ?? 0, extras: run.extrasHere ?? 0, arrival: run.arrivalHere ?? data.hour)
    }

    // MARK: - The store run, stop by stop

    /// Drives to the first store of a run and opens it. Returns false when the drive is blocked.
    @discardableResult
    func startStoreTrip(to first: LocalStore) -> Bool {
        guard data.activeStoreRun == nil, activeEvent == nil, activeStream == nil else { return false }
        // After a camp, the player is at the store already, so the run starts there with no drive.
        if location != .store(first) {
            guard travel(to: .store(first)) != nil else { return false }
        } else {
        }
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
        let leave = min(Balance.lateNightLimit, data.hour + currentVisitMinutes / 60)
        // A blocked drive changes nothing: the player stays in the store, and the visit time is not spent.
        guard departureBlock(to: .store(shop), leaving: leave) == nil else { return false }
        data.hour = leave
        guard travel(to: .store(shop)) != nil else { return false }
        run.stops.append(shop)
        run.index = run.stops.count - 1
        run.arrivalHere = data.hour
        run.itemsHere = 0
        run.extrasHere = 0
        data.activeStoreRun = run
        arriveOnTrip(at: shop)
        save()
        return true
    }

    /// Leaves the stop and drives home. The run stays open for its summary until the player closes it.
    func endStoreTripHome() { endStoreTrip(to: .home) }

    /// Leaves the stop and drives to `place`: home, or the player's own store. The run stays open for its summary.
    /// The drive always goes, even late at night.
    func endStoreTrip(to place: Place) {
        guard var run = data.activeStoreRun, run.index < run.stops.count else { return }
        data.hour = min(Balance.lateNightLimit, data.hour + currentVisitMinutes / 60)
        rollVehicleTheft()
        let d = drive(from: location, to: place, hour: data.hour)
        payForTrip(d, to: "to \(placeName(place))")
        data.hour = min(Balance.lateNightLimit, data.hour + d.hours)
        if let e = d.event { log("\(e.title): +\(Int(e.delay))m on the drive to \(placeName(place)).") }
        if let first = d.blocks.first(where: { $0.reason.hasPrefix("Too much to carry") }) {
            log("Your haul did not fit by \(first.choice.name.lowercased()). You went by \(d.mode.name).")
        }
        data.location = place == .home ? nil : place
        run.index = run.stops.count
        data.activeStoreRun = run
        log("Store run: \(run.stops.map(\.rawValue).joined(separator: ", ")). At \(placeName(place)) at \(GameStore.clock(data.hour)).")
        save()
    }

    /// Ends the run at work: the trip to the job, the late minutes when the player arrives after 9 AM, and the shift
    /// until 5 PM (Hub/GoView.swift).
    func endStoreTripToWork() {
        let works = worksToday
        endStoreTrip(to: .job)
        guard works else { return }
        // An arrival at or after 5 PM misses the whole shift: all 8 hours are late and unpaid.
        let late = min(Balance.workEnd - Balance.workStart, max(0, data.hour - Balance.workStart))
        if late >= 1.0 / 60 { noteLateToWork(minutes: (late * 60).rounded()) }
        data.hour = max(data.hour, Balance.workEnd)
        save()
    }

    /// Counts an item bought at the stop, for the visit time.
    func noteTripItem() {
        updateStoreRun { $0.itemsHere = ($0.itemsHere ?? 0) + 1 }
    }

    /// Adds the space of a sealed product that the player bought on the run to the load.
    func noteTripLoad(_ spaces: Int, id: UUID) {
        updateStoreRun {
            $0.load = ($0.load ?? 0) + spaces
            $0.loadIDs = ($0.loadIDs ?? []) + [id]
        }
    }

    /// The tote spaces that the player carries on a trip that leaves `from`: the sealed product of the store run. A trip
    /// from home carries none.
    func haulLoad(from: Place) -> Int {
        guard from != .home, let run = data.activeStoreRun, run.index < run.stops.count else { return 0 }
        return run.load ?? 0
    }

    /// Counts a deal at a game shop on a run (a sale to the shop, a buy-in, a consignment, a pickup), for the visit time.
    /// Outside a run at that shop, it does nothing.
    func noteTripExtra(at shop: LocalStore) {
        guard let run = data.activeStoreRun, run.index < run.stops.count, run.stops[run.index] == shop else { return }
        updateStoreRun { $0.extrasHere = ($0.extrasHere ?? 0) + 1 }
    }

    /// Drives to the player's own store, outside a run. Returns false when the drive is blocked.
    @discardableResult
    func goToOwnStore() -> Bool {
        guard data.cardStore != nil else { return false }
        if location == .ownStore { return true }
        return travel(to: .ownStore) != nil
    }

    /// The arrival at a store: a game shop records the visit, and a big store records the vendor and the visit lines.
    private func arriveOnTrip(at shop: LocalStore) {
        if shop.isGameShop {
            var state = self.shop(shop)
            state.lastVisitDay = data.day
            data.shops[shop.rawValue] = state
        } else if shop.isHunt {
            arriveAtHunt(shop)
        } else {
            arrive(at: shop, hour: data.hour)
        }
    }
}
