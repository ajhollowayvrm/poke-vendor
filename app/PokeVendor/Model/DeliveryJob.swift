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

    /// Why the player cannot start a shift of `hours` now, or nil.
    func deliveryBlock(hours: Int) -> String? {
        guard hasDeliveryApp else { return "Sign up for the app on the job board" }
        // Deliveries need a car that runs (docs/53-cost-of-living.md).
        guard carUsable else { return car == nil ? "Deliveries need a car" : "Your car is not running" }
        return slot(for: Double(hours)) == nil ? "No free block of \(hours) hour\(hours == 1 ? "" : "s") today" : nil
    }

    /// The hour a shift of `hours` starts: now, or after the work shift.
    func deliveryStart(hours: Int) -> Double? { hasDeliveryApp ? slot(for: Double(hours)) : nil }

    /// Works a delivery shift. The drops run from where the player is, the gas is paid for each drive, and the pay comes
    /// at the end. The player ends at the last customer's door. Returns the shift, or nil when it is blocked.
    @discardableResult
    func workDeliveryShift(hours: Int) -> DeliveryShift? {
        let hours = min(Balance.deliveryShiftHours.upperBound, max(Balance.deliveryShiftHours.lowerBound, hours))
        guard hasDeliveryApp, carUsable, let start = slot(for: Double(hours)) else { return nil }
        data.life.droveDay = data.day
        // The work shift first when the block comes after it.
        goTo(nil, startingAt: start)
        data.hour = start
        let end = start + Double(hours)
        let today = data.day
        // Heavy traffic means fewer drops. Each drop is a drive to a restaurant and a drive to a customer.
        let mood = trafficMood(day: today)
        var here = point(of: location)
        var clock = start
        var drops = 0, miles = 0.0, pay = 0.0, tips = 0.0, gas = 0.0
        // The next order comes after an idle gap. At dinner, orders come faster.
        func idleMinutes(_ hour: Double) -> Double {
            let rate = Balance.deliveryDropsPerHour * (hour >= 17 && hour < 20 ? Balance.deliveryDinnerFactor : 1)
            // The idle gap is the hour less the average drive time, spread over the drops.
            return max(2, 60 / rate - 20) * Double.random(in: 0.5...1.5) * mood
        }
        clock += idleMinutes(clock) / 60
        for _ in 0..<40 {
            func near(_ p: MapPoint, _ range: ClosedRange<Double>) -> MapPoint {
                let angle = Double.random(in: 0..<(2 * .pi))
                let reach = Double.random(in: range)
                return MapPoint(x: min(12, max(0, p.x + cos(angle) * reach)), y: min(12, max(0, p.y + sin(angle) * reach)))
            }
            let restaurant = near(here, Balance.deliveryPickupDistance)
            let customer = near(restaurant, Balance.deliveryDistance)
            let toFood = drive(from: here, to: restaurant, hour: clock, day: today)
            let toDoor = drive(from: restaurant, to: customer, hour: clock + toFood.hours, day: today)
            let minutes = toFood.minutes + Balance.deliveryPickupMinutes + toDoor.minutes + Balance.deliveryDoorMinutes
            guard clock + minutes / 60 <= end else { break }
            clock += minutes / 60
            let trip = toFood.miles + toDoor.miles
            let earned = Self.deliveryPay(miles: trip, tipShare: Double.random(in: Balance.deliveryTipShare))
            drops += 1
            miles += trip
            pay += earned.pay
            tips += earned.tip
            gas += toFood.gas + toDoor.gas
            here = customer
            clock += idleMinutes(clock) / 60
        }
        let badDay = drops > 0 && Double.random(in: 0..<1) < Balance.deliveryBadDayChance
        if badDay { pay = (pay * Balance.deliveryBadDayShare * 100).rounded() / 100 }
        pay = (pay * 100).rounded() / 100
        tips = (tips * 100).rounded() / 100
        gas = (gas * 100).rounded() / 100
        if gas > 0 { addLedger(-gas, .gas, "Gas · \(String(format: "%.1f", miles)) mi of deliveries") }
        if pay + tips > 0 { addLedger(pay + tips, .sideJob, "Delivery shift · \(drops) drop\(drops == 1 ? "" : "s")") }
        data.hour = end
        data.dropPoint = [here.x, here.y]
        data.location = .lastDrop
        let shift = DeliveryShift(hours: Double(hours), drops: drops, miles: (miles * 10).rounded() / 10, pay: pay, tips: tips,
                                  gas: gas, badDay: badDay)
        var line = "Delivery shift: \(drops) drop\(drops == 1 ? "" : "s"), \(String(format: "%.1f", shift.miles)) miles. Pay \(money(pay)) and tips \(money(tips)), less \(money(gas)) in gas."
        if badDay { line += " A bad rating cut the pay today." }
        log(line)
        save()
        return shift
    }

    /// A drive between two points on the map, with the traffic of the hour. The delivery shift uses it.
    func drive(from a: MapPoint, to b: MapPoint, hour: Double, day: Int) -> Drive {
        let miles = a.miles(to: b)
        guard miles > 0.01 else { return Drive(minutes: 0, miles: 0, gas: 0, event: nil) }
        let tier = car?.tier ?? .used
        let factor = trafficCurve(hour: hour, weekday: day % 7, nearMall: false) * trafficMood(day: day)
        let minutes = max(Balance.minDriveMinutes, miles * tier.minutesPerMile * factor) + 3
        let mpg = tier.mpg
        let gas = (miles / mpg * gasPrice(day: day) * 100).rounded() / 100
        return Drive(minutes: minutes.rounded(), miles: (miles * 10).rounded() / 10, gas: gas, event: nil)
    }
}
