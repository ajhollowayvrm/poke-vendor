import Foundation

// The day plan (docs/proposals/travel.md, section 5). The player lists the places they want to go today. The plan
// predicts each drive, arrival, wait, visit, and leave time from where the player is now, with the expected traffic.
// It changes nothing in the game. The real day decides, and the plan follows: a stop the player reaches is done.

/// One stop of the plan, in the save.
struct PlanStop: Codable, Hashable, Identifiable {
    var id = UUID()
    let place: Place
    /// At a big store: wait in the store for the vendor when the player arrives before it.
    var waitForVendor = false
}

/// The day plan, in the save. It holds for one day.
struct DayPlan: Codable, Hashable {
    let day: Int
    var stops: [PlanStop] = []
    /// The stops the player reached.
    var done: Set<UUID> = []
}

/// One line of the predicted plan.
struct PlanRow: Identifiable, Hashable {
    enum Kind: Hashable { case stop, work, home }
    let id: UUID
    let kind: Kind
    let title: String
    let leave: Double
    let drive: Drive?
    let arrive: Double
    let wait: Double
    /// The time at the place, after the wait.
    let stay: Double
    var leaveAfter: Double { arrive + wait + stay }
    /// Warnings in orange, notes in cyan.
    var warnings: [String] = []
    var notes: [String] = []
}

extension Balance {
    /// The planned time at a store when the plan cannot know what the player buys: a look and a few items.
    static let planStoreMinutes = 15.0
}

@MainActor
extension GameStore {
    /// Today's plan. A plan from another day does not count.
    var dayPlan: DayPlan? { data.dayPlan.flatMap { $0.day == data.day ? $0 : nil } }

    /// The stops the player has not reached yet, in order.
    var planStopsLeft: [PlanStop] {
        guard let plan = dayPlan else { return [] }
        return plan.stops.filter { !plan.done.contains($0.id) }
    }

    func updatePlan(_ change: (inout DayPlan) -> Void) {
        var plan = dayPlan ?? DayPlan(day: data.day)
        change(&plan)
        data.dayPlan = plan
        save()
    }

    func addPlanStop(_ place: Place) {
        updatePlan { plan in
            let wait = { if case .store(let s) = place { return s.isChain } else { return false } }()
            plan.stops.append(PlanStop(place: place, waitForVendor: wait))
        }
    }

    /// Marks the first stop left at `place` as done. `travel(to:)` calls it on each arrival.
    func markPlanVisited(_ place: Place) {
        guard let stop = planStopsLeft.first(where: { $0.place == place }) else { return }
        var plan = data.dayPlan
        plan?.done.insert(stop.id)
        data.dayPlan = plan
    }

    /// The places the plan can add today: the stores, today's visits, and the other places the player uses.
    var plannablePlaces: [Place] {
        var out: [Place] = LocalStore.allCases.map { .store($0) }
        if let show = showToday { out.append(.show(show.size)) }
        out += salesToday.map { .sale($0.id) }
        out += meetsToday.filter { meetUnlocked($0) }.map { .meet($0) }
        if fleaToday { out.append(.fleaMarket) }
        out += meetupsToday.map { .meetup($0.id) }
        out += machineRestocksNow.map { .machine($0.machine) }
        if data.cardStore != nil { out.append(.ownStore) }
        if storageSize != nil { out.append(.storage) }
        out += Set(data.machines.compactMap(\.host)).filter { $0 != .ownStore }.sorted { $0.rawValue < $1.rawValue }.map { .vending($0) }
        out.append(.home)
        return out
    }

    /// The title of a plan stop: the place, and what the player does there.
    func planTitle(_ place: Place) -> String {
        switch place {
        case .store(let s): s.rawValue
        case .show: showToday.map { "Card show: \($0.name)" } ?? "Card show"
        case .sale(let id): salesToday.first { $0.id == id }?.name ?? "A sale"
        case .meet(let kind): kind == .leagueNight ? "League night at \(leagueShop(day: data.day).rawValue)" : kind.label
        case .meetup(let id): data.meetups.first { $0.id == id }.map { $0.isPickup ? "Pick up \($0.name)" : "Meet \($0.who)" } ?? "Meetup"
        case .machine(let m): m.rawValue
        case .ownStore: "The counter at \(data.cardStore?.name ?? "your store")"
        default: placeName(place).prefix(1).uppercased() + placeName(place).dropFirst()
        }
    }

    // MARK: - The prediction

    /// The predicted day: each stop left, in order, from where the player is now. A work shift goes in where the day
    /// needs it, and the drive home ends the day. Each row has its warnings.
    var planRows: [PlanRow] {
        let knows = hasUpgrade(.routePlanner)
        var rows: [PlanRow] = []
        var here = location
        var clock = data.hour
        var worked = !worksToday || data.hour >= Balance.workEnd

        /// Puts in the work shift: the drive to the job, the shift, and the player at the job at 5 PM.
        func work() {
            guard !worked else { return }
            let d = drive(from: here, to: .job, hour: clock, knowsEvents: knows)
            let leave = max(clock, Balance.workStart - d.hours)
            let reach = leave + d.hours
            var row = PlanRow(id: UUID(), kind: .work, title: "Work", leave: leave, drive: d, arrive: reach, wait: 0,
                              stay: max(0, Balance.workEnd - reach))
            if reach > Balance.workStart + 0.01 {
                row.warnings.append("You arrive at work \(Int(((reach - Balance.workStart) * 60).rounded()))m late. The late time is unpaid.")
            }
            rows.append(row)
            here = .job
            clock = Balance.workEnd
            worked = true
        }

        /// The wait and the time at a stop for an arrival hour, with its notes and warnings.
        func window(_ stop: PlanStop, arrive: Double) -> (wait: Double, stay: Double, notes: [String], warnings: [String]) {
            var wait = 0.0, stay = 0.0
            var notes: [String] = [], warnings: [String] = []
            switch stop.place {
            case .store(let s):
                stay = Balance.planStoreMinutes / 60
                let slot = vendorSlot(s)
                if s.isChain, vendorKnown(s), slot.weekday == weekday {
                    if arrive >= slot.hour {
                        notes.append("Vendor came ~\(GameStore.clock(slot.hour)). You arrive after it.")
                    } else if stop.waitForVendor, let gap = vendorWaitGap(s, arrival: arrive) {
                        wait = gap
                        notes.append("Vendor comes ~\(GameStore.clock(slot.hour)). You wait \(formatHours(gap)) for it.")
                    } else {
                        warnings.append("Vendor comes ~\(GameStore.clock(slot.hour)). You arrive \(formatHours(slot.hour - arrive)) before it.")
                    }
                }
                if isBanned(s) { warnings.append("The staff refuse to sell you cards.") }
            case .show(let size):
                if arrive > size.close - 1 { warnings.append("The show closes at \(GameStore.clock(size.close)).") }
                if arrive < size.open { wait = size.open - arrive; notes.append("Doors open at \(GameStore.clock(size.open)).") }
                stay = max(0, Balance.dayEnd - arrive - wait)
                notes.append("The show takes the rest of the day.")
            case .sale(let id):
                if let sale = salesToday.first(where: { $0.id == id }) {
                    if arrive < sale.kind.open { wait = sale.kind.open - arrive; notes.append("Doors open at \(GameStore.clock(sale.kind.open)). Early gets the best.") }
                    if arrive > sale.kind.close - 1 { warnings.append("The sale ends at \(GameStore.clock(sale.kind.close)).") }
                    stay = saleHours(sale)
                }
            case .meet(let kind):
                if arrive < kind.open { wait = kind.open - arrive }
                if arrive > kind.close - 1 { warnings.append("The meet ends at \(GameStore.clock(kind.close)).") }
                stay = max(0, kind.close - arrive - wait)
            case .fleaMarket:
                if arrive < Balance.fleaOpen { wait = Balance.fleaOpen - arrive }
                if arrive > Balance.fleaClose - 1 { warnings.append("The market ends at \(GameStore.clock(Balance.fleaClose)).") }
                if !fleaTableBooked(day: data.day), arrive > Balance.fleaGateCutoff { notes.append("No table at the gate this late. You can walk in.") }
                stay = max(0, Balance.fleaClose - arrive - wait)
            case .meetup: stay = Balance.facebookPickupHours
            case .machine(let m):
                if let r = machineRestocksNow.first(where: { $0.machine == m }) {
                    if arrive < r.hour - 1 { wait = r.hour - 1 - arrive }
                    if arrive > r.hour + 2 { warnings.append("The machine sells out by then.") }
                    stay = Balance.machineCampHours
                }
            case .ownStore:
                if arrive < storeOpenHour { wait = storeOpenHour - arrive }
                stay = max(0, storeCloseHour - arrive - wait)
                notes.append("You work the counter until \(GameStore.clock(storeCloseHour)).")
            case .storage: stay = Balance.storageVisitHours
            case .vending(let host): stay = host.visitHours
            default: break
            }
            return (wait, stay, notes, warnings)
        }

        for stop in planStopsLeft {
            var d = drive(from: here, to: stop.place, hour: clock, knowsEvents: knows)
            var w = window(stop, arrive: clock + d.hours)
            if !worked {
                // The game moves a visit after the shift when the visit itself (not only the drive) would run into it. A store
                // visit is the one that can run late: the player is then late to work.
                let start = clock + d.hours + w.wait
                let isStore = { if case .store = stop.place { return true } else { return false } }()
                if start >= Balance.workStart || (!isStore && start + w.stay > Balance.workStart) {
                    work()
                    d = drive(from: here, to: stop.place, hour: clock, knowsEvents: knows)
                    w = window(stop, arrive: clock + d.hours)
                }
            }
            let arrive = clock + d.hours
            var row = PlanRow(id: stop.id, kind: .stop, title: planTitle(stop.place), leave: clock, drive: d, arrive: arrive,
                              wait: w.wait, stay: w.stay, warnings: w.warnings, notes: w.notes)
            if !worked, row.leaveAfter > Balance.workStart {
                row.warnings.append("This runs into your shift. You get to work late.")
            }
            rows.append(row)
            // A show day ends at home at 11 PM, with the drive home inside it.
            if case .show = stop.place { here = .home } else { here = stop.place }
            clock = row.leaveAfter
        }
        if worksToday, clock < Balance.workEnd { work() }
        // The drive home ends the day.
        if here != .home {
            let d = drive(from: here, to: .home, hour: clock, knowsEvents: knows)
            var row = PlanRow(id: UUID(), kind: .home, title: "Home", leave: clock, drive: d, arrive: clock + d.hours, wait: 0, stay: 0)
            if row.arrive > Balance.dayEnd { row.warnings.append("You get home at \(GameStore.clock(row.arrive)): a late night.") }
            rows.append(row)
        }
        return rows
    }
}
