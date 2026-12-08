import Foundation

// A delivery side job (docs/proposals/early-game.md, section 6). The player signs up for a delivery app from the job
// board, then works a shift of 1 to 4 hours in a free block of time. Each delivery is a drive on the town map: to the
// restaurant, then to the customer. The pay is take-home income in its own ledger category, and the game's income tax
// does not count it (AJ, 2026-11-30). The gas comes from the real drives.

extension Balance {
    static let deliveryBasePay = 4.0
    static let deliveryPerMile = 1.10
    static let deliveryTipShare = 0.0...0.30
    static let deliveryShiftHours = 1...4
    /// Drops in an hour, and the factor at dinner (5 PM to 8 PM).
    static let deliveryDropsPerHour = 2.5
    static let deliveryDinnerFactor = 1.4
    /// The wait at the restaurant and at the door, in minutes.
    static let deliveryPickupMinutes = 5.0
    static let deliveryDoorMinutes = 2.0
    /// The app sends the driver to a restaurant this many miles away, and the customer lives this far from it.
    static let deliveryPickupDistance = 0.3...2.5
    static let deliveryDistance = 0.5...3.0
    /// A bad rating day: the chance, and the share of the pay that the player keeps.
    static let deliveryBadDayChance = 0.05
    static let deliveryBadDayShare = 0.7
    /// Rain lowers the drops of a rider in the open to this share, and raises the tips (docs/61-getting-around.md).
    static let deliveryRainDropFactor = 0.85
    static let deliveryRainTipFactor = 1.10
}

/// How a mode does the delivery job: the drops in an hour against a car, and how far from the start the app sends the
/// driver (docs/61-getting-around.md, section 5). Walking cannot deliver.
struct DeliveryTerms: Hashable {
    let mode: TripMode
    let dropFactor: Double
    /// The most miles from the start for a restaurant or a customer. Nil: any.
    let reach: Double?

    static func of(_ mode: TripMode) -> DeliveryTerms? {
        switch mode {
        case .car: DeliveryTerms(mode: mode, dropFactor: 1, reach: nil)
        case .ride(let kind):
            switch kind {
            case .motorcycle, .moped: DeliveryTerms(mode: mode, dropFactor: 1, reach: nil)
            case .eBike: DeliveryTerms(mode: mode, dropFactor: 0.8, reach: 4)
            case .eScooter: DeliveryTerms(mode: mode, dropFactor: 0.75, reach: 3)
            case .usedBike, .commuterBike: DeliveryTerms(mode: mode, dropFactor: 0.6, reach: 3)
            }
        default: nil
        }
    }
}

/// The mode a delivery shift uses, and the modes it tried first.
struct DeliveryPlan: Hashable {
    let terms: DeliveryTerms?
    let blocks: [ModeBlock]
}

/// The result of one delivery shift, for the screen and the tests.
struct DeliveryShift: Hashable {
    let hours: Double
    let drops: Int
    let miles: Double
    let pay: Double
    let tips: Double
    let gas: Double
    let badDay: Bool
    var net: Double { pay + tips - gas }
}

@MainActor
extension GameStore {
    var hasDeliveryApp: Bool { data.deliveryApp == true }

    /// Signs up for the delivery app. It is free.
    func joinDeliveryApp() {
        guard !hasDeliveryApp else { return }
        data.deliveryApp = true
        log("You signed up for a delivery app. Work a shift from the Job screen when you have a free block.")
        save()
    }

    /// The pay of one drop: the base, the miles, and the tip on top.
    static func deliveryPay(miles: Double, tipShare: Double) -> (pay: Double, tip: Double) {
        let pay = Balance.deliveryBasePay + Balance.deliveryPerMile * miles
        return ((pay * 100).rounded() / 100, (pay * tipShare * 100).rounded() / 100)
    }

    /// The mode of a delivery shift: from the default mode down the fallback order, the first vehicle that can work today.
    /// A walk, the bus, and a rideshare cannot deliver. A vehicle that the weather, a breakdown, the range, or the
    /// license stops is on the list of blocks.
    func deliveryPlan() -> DeliveryPlan {
        let start = defaultChoice
        var order = Self.modeOrder.filter { $0 != .bus && $0 != .rideshare }
        if let i = order.firstIndex(of: start) { order = Array(order[i...]) }
        let owned = defaultChoices
        var blocks: [ModeBlock] = []
        for choice in order where owned.contains(choice) {
            let result = tryMode(choice, TripNeed(miles: 2, hour: data.hour, day: data.day))
            if let mode = result.mode, let terms = DeliveryTerms.of(mode) {
                if case .ride(let kind) = mode, kind.hasEngine, weatherToday == .snow {
                    blocks.append(ModeBlock(choice: choice, reason: "Too much snow to deliver by \(kind.word)"))
                    continue
                }
                return DeliveryPlan(terms: terms, blocks: blocks)
            }
            blocks.append(ModeBlock(choice: choice, reason: result.reason ?? "Cannot go"))
        }
        return DeliveryPlan(terms: nil, blocks: blocks)
    }

    /// Why the player cannot start a shift of `hours` now, or nil. The Start button and the shift use this check.
    func deliveryBlock(hours: Int) -> String? {
        guard hasDeliveryApp else { return "Sign up for the app on the job board" }
        let plan = deliveryPlan()
        if plan.terms == nil {
            guard !plan.blocks.isEmpty else { return "Deliveries need a car, a bike, or another vehicle" }
            return plan.blocks.map { "\($0.choice.name): \($0.reason.prefix(1).lowercased() + $0.reason.dropFirst())" }.joined(separator: ". ")
        }
        return slot(for: Double(hours)) == nil ? "No free block of \(hours) hour\(hours == 1 ? "" : "s") today" : nil
    }

    /// For the Job screen: the mode that the shift uses, what it changes, and why a faster mode did not go.
    func deliveryModeLine() -> String? {
        let plan = deliveryPlan()
        guard let terms = plan.terms else { return nil }
        var parts = ["Your shift is by \(terms.mode.name)"]
        var facts: [String] = []
        if terms.dropFactor != 1 { facts.append("\(Int((terms.dropFactor * 100).rounded()))% of the drops of a car") }
        if let reach = terms.reach { facts.append("drops within \(Int(reach)) miles of the start") }
        if case .ride(let kind) = terms.mode, let left = vehicle(kind).flatMap({ rangeLeft($0) }) { facts.append("\(String(format: "%.0f", left)) miles of range left today") }
        if terms.mode.isOpen, weatherToday == .rain { facts.append("rain: fewer drops, bigger tips") }
        if !facts.isEmpty { parts.append(facts.joined(separator: ", ")) }
        var line = parts.joined(separator: ": ") + "."
        if !plan.blocks.isEmpty {
            line += " " + plan.blocks.map { "\($0.choice.name): \($0.reason.prefix(1).lowercased() + $0.reason.dropFirst())." }.joined(separator: " ")
        }
        return line
    }

    /// The hour a shift of `hours` starts: now, or after the work shift.
    func deliveryStart(hours: Int) -> Double? { hasDeliveryApp ? slot(for: Double(hours)) : nil }

    /// Works a delivery shift. The drops run from where the player is, the gas is paid for each drive, and the pay comes
    /// at the end. The player ends at the last customer's door. Returns the shift, or nil when it is blocked.
    @discardableResult
    func workDeliveryShift(hours: Int) -> DeliveryShift? {
        let hours = min(Balance.deliveryShiftHours.upperBound, max(Balance.deliveryShiftHours.lowerBound, hours))
        guard deliveryBlock(hours: hours) == nil, let terms = deliveryPlan().terms, let start = slot(for: Double(hours)) else { return nil }
        if case .car = terms.mode { data.life.droveDay = data.day }
        if case .ride(let kind) = terms.mode, kind.hasEngine { data.life.rodeDay = data.day }
        // The work shift first when the block comes after it.
        goTo(nil, startingAt: start)
        data.hour = start
        let end = start + Double(hours)
        let today = data.day
        // Heavy traffic means fewer drops. Each drop is a drive to a restaurant and a drive to a customer.
        let mood = trafficMood(day: today)
        let startPoint = point(of: location)
        var here = startPoint
        var clock = start
        let rainy = terms.mode.isOpen && weather(day: today).wets
        let dropFactor = terms.dropFactor * (rainy ? Balance.deliveryRainDropFactor : 1)
        // A vehicle with a daily range stops when the range ends.
        var rangeLeftNow: Double?
        if case .ride(let kind) = terms.mode, let v = vehicle(kind) { rangeLeftNow = rangeLeft(v) }
        var drops = 0, miles = 0.0, pay = 0.0, tips = 0.0, gas = 0.0
        // The next order comes after an idle gap. At dinner, orders come faster.
        func idleMinutes(_ hour: Double) -> Double {
            let rate = Balance.deliveryDropsPerHour * (hour >= 17 && hour < 20 ? Balance.deliveryDinnerFactor : 1)
            // The idle gap is the hour less the average drive time, spread over the drops.
            return max(2, 60 / rate - 20) * Double.random(in: 0.5...1.5) * mood
        }
        func within(_ p: MapPoint) -> Bool { terms.reach.map { startPoint.miles(to: p) <= $0 } ?? true }
        clock += idleMinutes(clock) / 60 / dropFactor
        for _ in 0..<40 {
            func near(_ p: MapPoint, _ range: ClosedRange<Double>) -> MapPoint {
                let angle = Double.random(in: 0..<(2 * .pi))
                let reach = Double.random(in: range)
                return MapPoint(x: min(12, max(0, p.x + cos(angle) * reach)), y: min(12, max(0, p.y + sin(angle) * reach)))
            }
            // The app sends a rider only to places within its reach of the start.
            var restaurant = near(here, Balance.deliveryPickupDistance)
            var customer = near(restaurant, Balance.deliveryDistance)
            for _ in 0..<8 where !(within(restaurant) && within(customer)) {
                restaurant = near(startPoint, 0.2...(terms.reach ?? 3) / 2)
                customer = near(restaurant, Balance.deliveryDistance)
            }
            if !within(restaurant) || !within(customer) { restaurant = startPoint; customer = near(startPoint, 0.5...(terms.reach ?? 1)) }
            let toFood = drive(from: here, to: restaurant, hour: clock, day: today, mode: terms.mode)
            let toDoor = drive(from: restaurant, to: customer, hour: clock + toFood.hours, day: today, mode: terms.mode)
            // The drops in an hour follow the mode (section 5 of the proposal): one drop takes 1 / factor of a car's time.
            let minutes = (toFood.minutes + Balance.deliveryPickupMinutes + toDoor.minutes + Balance.deliveryDoorMinutes) / dropFactor
            guard clock + minutes / 60 <= end else { break }
            let trip = toFood.miles + toDoor.miles
            if let left = rangeLeftNow {
                guard trip <= left else { break }
                rangeLeftNow = left - trip
            }
            clock += minutes / 60
            var earned = Self.deliveryPay(miles: trip, tipShare: Double.random(in: Balance.deliveryTipShare))
            if rainy { earned.tip = (earned.tip * Balance.deliveryRainTipFactor * 100).rounded() / 100 }
            drops += 1
            miles += trip
            pay += earned.pay
            tips += earned.tip
            gas += toFood.gas + toDoor.gas
            here = customer
            clock += idleMinutes(clock) / 60 / dropFactor
        }
        let badDay = drops > 0 && Double.random(in: 0..<1) < Balance.deliveryBadDayChance
        if badDay { pay = (pay * Balance.deliveryBadDayShare * 100).rounded() / 100 }
        pay = (pay * 100).rounded() / 100
        tips = (tips * 100).rounded() / 100
        gas = (gas * 100).rounded() / 100
        if gas > 0 { addLedger(-gas, .gas, "Gas · \(String(format: "%.1f", miles)) mi of deliveries") }
        if pay + tips > 0 { addLedger(pay + tips, .sideJob, "Delivery shift · \(drops) drop\(drops == 1 ? "" : "s")") }
        // The vehicle rode the shift: it used range, and it is with the player at the last door.
        if case .ride(let kind) = terms.mode, let i = data.life.vehicles.firstIndex(where: { $0.kind == kind }), kind.range != nil {
            let used = data.life.vehicles[i].rangeDay == today ? data.life.vehicles[i].rangeUsed ?? 0 : 0
            data.life.vehicles[i].rangeDay = today
            data.life.vehicles[i].rangeUsed = used + miles
        }
        data.life.legKind = nil
        data.hour = end
        data.dropPoint = [here.x, here.y]
        data.location = .lastDrop
        let shift = DeliveryShift(hours: Double(hours), drops: drops, miles: (miles * 10).rounded() / 10, pay: pay, tips: tips,
                                  gas: gas, badDay: badDay)
        var line = "Delivery shift by \(terms.mode.name): \(drops) drop\(drops == 1 ? "" : "s"), \(String(format: "%.1f", shift.miles)) miles. Pay \(money(pay)) and tips \(money(tips)), less \(money(gas)) in gas."
        if badDay { line += " A bad rating cut the pay today." }
        log(line)
        save()
        return shift
    }

    /// A drive between two points on the map, with the traffic of the hour. The delivery shift uses it. It uses the
    /// car's time and gas, or the gas of the engine vehicle in `mode`. The drops of a slower mode come from `DeliveryTerms`.
    func drive(from a: MapPoint, to b: MapPoint, hour: Double, day: Int, mode: TripMode? = nil) -> Drive {
        let miles = a.miles(to: b)
        guard miles > 0.01 else { return Drive(minutes: 0, miles: 0, gas: 0, event: nil) }
        let tier = car?.tier ?? .used
        let factor = trafficCurve(hour: hour, weekday: day % 7, nearMall: false) * trafficMood(day: day)
        let minutes = max(Balance.minDriveMinutes, miles * tier.minutesPerMile * factor) + 3
        var mpg = tier.mpg
        if case .ride(let kind) = mode { mpg = kind.mpg }
        let gas = mpg > 0 ? (miles / mpg * gasPrice(day: day) * 100).rounded() / 100 : 0
        return Drive(minutes: minutes.rounded(), miles: (miles * 10).rounded() / 10, gas: gas, event: nil)
    }
}
