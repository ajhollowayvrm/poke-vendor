import Foundation

// Getting around (docs/61-getting-around.md): walking, bikes, e-bikes, e-scooters, mopeds, and motorcycles, with the
// car, the bus, and the rideshare of docs/53-cost-of-living.md. The player picks a default mode. Each trip uses it,
// and falls to the next mode in `GameStore.modeOrder` when the default cannot make the trip.

extension Balance {
    /// A walk is for a trip of this many miles or less, at this many minutes for each mile.
    static let walkMaxMiles = 2.0
    static let walkMinutesPerMile = 20.0
    /// The carry of a walk, the bus, a rideshare, and a car, in tote spaces.
    static let walkCarry = 6
    static let busCarry = 8
    static let rideshareCarry = 30
    static let carCarry = 30
    /// A loan buys a vehicle with this price or more.
    static let vehicleLoanMin = 1_000.0
    /// The motorcycle license: the fee, the hours of the test at the DMV, and the DMV hours (closed on Sunday).
    static let motoLicenseFee = 120.0
    static let motoLicenseHours = 4.0
    static let dmvOpen = 8.0
    static let dmvClose = 17.0
    /// The chance, for each stop, that a thief takes the parked vehicle: a bike, an e-bike, or an e-scooter with no
    /// lock, with a U-lock, and a moped or a motorcycle.
    static let bikeTheftChance = 0.008
    static let bikeLockedTheftChance = 0.0015
    static let engineTheftChance = 0.003
}

/// A way to travel that the player can set as the default.
enum ModeChoice: String, Codable, CaseIterable, Hashable, Identifiable {
    case walk, car, motorcycle, moped, eBike, eScooter, bike, bus, rideshare

    var id: String { rawValue }

    var name: String {
        switch self {
        case .walk: "Walk"
        case .car: "Car"
        case .motorcycle: "Motorcycle"
        case .moped: "Moped"
        case .eBike: "E-bike"
        case .eScooter: "E-scooter"
        case .bike: "Bike"
        case .bus: "Bus"
        case .rideshare: "Rideshare"
        }
    }

    var icon: String {
        switch self {
        case .walk: "figure.walk"
        case .car: "car.side"
        case .motorcycle: "road.lanes"
        case .moped, .eScooter: "scooter"
        case .eBike, .bike: "bicycle"
        case .bus: "bus"
        case .rideshare: "car.fill"
        }
    }
}

/// A vehicle that the player can buy, besides a car.
enum VehicleKind: String, Codable, CaseIterable, Hashable, Identifiable {
    case usedBike, commuterBike, eScooter, eBike, moped, motorcycle

    var id: String { rawValue }

    var name: String {
        switch self {
        case .usedBike: "Used bike"
        case .commuterBike: "Commuter bike"
        case .eScooter: "E-scooter"
        case .eBike: "E-bike"
        case .moped: "Moped (50 cc)"
        case .motorcycle: "Motorcycle"
        }
    }

    /// The name in a sentence.
    var word: String {
        switch self {
        case .usedBike: "used bike"
        case .commuterBike: "commuter bike"
        case .eScooter: "e-scooter"
        case .eBike: "e-bike"
        case .moped: "moped"
        case .motorcycle: "motorcycle"
        }
    }

    var choice: ModeChoice {
        switch self {
        case .usedBike, .commuterBike: .bike
        case .eScooter: .eScooter
        case .eBike: .eBike
        case .moped: .moped
        case .motorcycle: .motorcycle
        }
    }

    var price: Double {
        switch self {
        case .usedBike: 180
        case .commuterBike: 450
        case .eScooter: 700
        case .eBike: 1_400
        case .moped: 2_200
        case .motorcycle: 5_500
        }
    }

    var minutesPerMile: Double {
        switch self {
        case .usedBike: 6
        case .commuterBike: 5.5
        case .eScooter: 4.5
        case .eBike: 4
        case .moped: 3
        case .motorcycle: 2.2
        }
    }

    /// The carry in tote spaces.
    var carry: Int {
        switch self {
        case .usedBike, .eScooter: 10
        case .commuterBike: 12
        case .eBike, .moped: 14
        case .motorcycle: 16
        }
    }

    /// The cost each month on the 1st: power for the electric ones, insurance for the engines.
    var monthly: Double {
        switch self {
        case .eScooter: 4
        case .eBike: 5
        case .moped: 20
        case .motorcycle: 45
        default: 0
        }
    }

    var monthlyLabel: String { self == .moped || self == .motorcycle ? "insurance" : "power" }

    /// Miles for each gallon. Zero: no gas.
    var mpg: Double { self == .moped ? 90 : self == .motorcycle ? 50 : 0 }

    /// The miles the vehicle goes in one day. Nil: no limit.
    var range: Double? { self == .eScooter ? 15 : self == .eBike ? 30 : nil }

    /// A moped or a motorcycle has an engine. It can break down, and the weather and the theft rules treat it as a
    /// motor vehicle.
    var hasEngine: Bool { self == .moped || self == .motorcycle }

    /// The chance of a breakdown on the End Day after a day that the player rode. A moped: half of a car's chance.
    var breakdownChance: Double { self == .moped ? 0.00175 : self == .motorcycle ? 0.0035 : 0 }

    /// The share of a car repair that a two-wheeler repair costs.
    var repairScale: Double { self == .moped ? 0.3 : 0.6 }

    /// How much of the traffic (the hour curve, the mood, and the events) slows the vehicle. A rider in a bike lane
    /// feels half of it.
    var trafficShare: Double { hasEngine ? 1 : 0.5 }

    var icon: String { choice.icon }

    var detail: String {
        var parts = ["\(String(format: "%g", minutesPerMile)) min a mile", "carries \(carry)"]
        if mpg > 0 { parts.append("\(Int(mpg)) mpg") }
        if monthly > 0 { parts.append("\(money(monthly)) a month in \(monthlyLabel)") }
        if let range { parts.append("range \(Int(range)) miles a day") }
        return parts.joined(separator: " · ")
    }

    var pitch: String {
        switch self {
        case .usedBike: "Cheap. No running cost. Slow. A thief can take it."
        case .commuterBike: "A rack and bags. No running cost. A thief can take it."
        case .eScooter: "Quick for short trips. It needs a charge each day."
        case .eBike: "Fast and long range. A thief can take it."
        case .moped: "Fast, light on gas, and no license. It can break down."
        case .motorcycle: "The fastest two-wheeler. It needs a license. It can break down."
        }
    }
}

/// A vehicle that the player owns.
struct Vehicle: Codable, Hashable, Identifiable {
    var id = UUID()
    let kind: VehicleKind
    let boughtDay: Int
    let price: Double
    /// A breakdown that the player has not repaired or scrapped (a moped or a motorcycle).
    var problem: CarProblem?
    /// The vehicle is in the shop until this day.
    var shopUntil: Int?
    /// The loan that paid for it, if any.
    var loanID: UUID?
    /// The miles that the vehicle went on `rangeDay`. A new day starts at zero.
    var rangeDay: Int?
    var rangeUsed: Double?
}

/// Why a mode did not make a trip.
struct ModeBlock: Hashable {
    let choice: ModeChoice
    let reason: String
}

/// The mode of a trip, and the modes that the trip tried first and could not use.
struct ModePlan: Hashable {
    let mode: TripMode
    let blocks: [ModeBlock]
}

/// What a trip needs from its mode.
struct TripNeed {
    var miles: Double
    var hour: Double
    var day: Int
    /// The tote spaces that the trip carries.
    var load = 0
    /// The trip carries table gear: only a car or a rideshare can take it.
    var hauler = false
}

@MainActor
extension GameStore {
    /// From the default mode down, a trip tries each of these in turn. A walk comes before the first.
    static let modeOrder: [ModeChoice] = [.car, .motorcycle, .moped, .eBike, .eScooter, .bike, .bus, .rideshare]

    // MARK: - The default mode

    /// The mode that each trip tries first. A save from before docs/61 has no choice: the car if it has one, else the
    /// bus or the rideshare that it picked.
    var defaultChoice: ModeChoice {
        if let choice = data.life.defaultMode {
            let owned = defaultChoices
            // A pick that the player sold goes to the best way left.
            return owned.contains(choice) ? choice : Self.modeOrder.first { owned.contains($0) } ?? .bus
        }
        return car != nil ? .car : data.life.transit == .rideshare ? .rideshare : .bus
    }

    func setDefaultMode(_ choice: ModeChoice) {
        data.life.defaultMode = choice
        if choice == .bus { data.life.transit = .bus }
        if choice == .rideshare { data.life.transit = .rideshare }
        save()
    }

    /// The modes that the player can pick as the default: the ones that need no purchase, and the owned vehicles.
    var defaultChoices: [ModeChoice] {
        var out: [ModeChoice] = [.walk]
        if car != nil { out.append(.car) }
        for kind in [VehicleKind.motorcycle, .moped, .eBike, .eScooter] where vehicle(kind) != nil { out.append(kind.choice) }
        if vehicle(.commuterBike) != nil || vehicle(.usedBike) != nil { out.append(.bike) }
        return out + [.bus, .rideshare]
    }

    /// One line about a mode for the Getting around screen: the speed, the cost, and the carry.
    func modeDetail(_ choice: ModeChoice) -> String {
        switch choice {
        case .walk: "\(Int(Balance.walkMinutesPerMile)) min a mile · carries \(Balance.walkCarry) · \(Int(Balance.walkMaxMiles)) miles at most · free"
        case .car: car.map { "\($0.tier.name) · \($0.tier.detail)" } ?? "No car"
        case .motorcycle: vehicle(.motorcycle)?.kind.detail ?? ""
        case .moped: vehicle(.moped)?.kind.detail ?? ""
        case .eBike: vehicle(.eBike)?.kind.detail ?? ""
        case .eScooter: vehicle(.eScooter)?.kind.detail ?? ""
        case .bike: (vehicle(.commuterBike) ?? vehicle(.usedBike))?.kind.detail ?? ""
        case .bus: "\(money(Balance.busFare)) a trip · carries \(Balance.busCarry) · 6 AM – midnight"
        case .rideshare: "Fare and a wait · carries \(Balance.rideshareCarry) · any hour"
        }
    }

    // MARK: - Vehicles the player owns

    func vehicle(_ kind: VehicleKind) -> Vehicle? { data.life.vehicles.first { $0.kind == kind } }

    func vehicleUsable(_ v: Vehicle) -> Bool { v.problem == nil && (v.shopUntil ?? Int.min) <= data.day }

    /// The miles that an e-bike or an e-scooter can still go on `day`. Nil: no limit.
    func rangeLeft(_ v: Vehicle, day: Int? = nil) -> Double? {
        guard let range = v.kind.range else { return nil }
        return v.rangeDay == (day ?? data.day) ? max(0, range - (v.rangeUsed ?? 0)) : range
    }

    /// The insurance and the power of every vehicle, and the car's insurance, for each month.
    var vehicleMonthly: Double { data.life.vehicles.reduce(0) { $0 + $1.kind.monthly } }

    // MARK: - The mode of a trip

    /// The carry of a mode, in tote spaces.
    func carry(of mode: TripMode) -> Int {
        switch mode {
        case .walk: Balance.walkCarry
        case .bus: Balance.busCarry
        case .rideshare: Balance.rideshareCarry
        case .car: Balance.carCarry
        case .ride(let kind): kind.carry
        }
    }

    /// The mode that `choice` gives for the trip, or why it cannot go. A trip tries the vehicle first, then the carry.
    func tryMode(_ choice: ModeChoice, _ need: TripNeed) -> (mode: TripMode?, reason: String?) {
        var mode: TripMode
        switch choice {
        case .walk:
            if need.miles > Balance.walkMaxMiles { return (nil, "Too far to walk (\(Int(Balance.walkMaxMiles)) miles at most)") }
            mode = .walk
        case .car:
            guard let car else { return (nil, "No car") }
            guard carUsable else { return (nil, "The car is not running") }
            mode = .car(car.tier)
        case .motorcycle, .moped, .eBike, .eScooter:
            let kind: VehicleKind = choice == .motorcycle ? .motorcycle : choice == .moped ? .moped : choice == .eBike ? .eBike : .eScooter
            let result = tryVehicle(kind, need)
            guard let found = result.kind else { return (nil, result.reason) }
            mode = .ride(found)
        case .bike:
            var reason = "No bike"
            var found: VehicleKind?
            for kind in [VehicleKind.commuterBike, .usedBike] where vehicle(kind) != nil && found == nil {
                let result = tryVehicle(kind, need)
                found = result.kind
                if let r = result.reason { reason = r }
            }
            guard let found else { return (nil, reason) }
            mode = .ride(found)
        case .bus:
            let h = need.hour.truncatingRemainder(dividingBy: 24)
            guard h >= Balance.busFirstHour && need.hour < Balance.busLastHour else { return (nil, "The bus does not run now") }
            mode = .bus
        case .rideshare:
            return (.rideshare, nil)
        }
        if need.hauler, !mode.hauls { return (nil, "A table needs a car or a rideshare") }
        let room = carry(of: mode)
        if need.load > room { return (nil, "Too much to carry (\(need.load) of \(room) spaces)") }
        return (mode, nil)
    }

    private func tryVehicle(_ kind: VehicleKind, _ need: TripNeed) -> (kind: VehicleKind?, reason: String?) {
        guard let v = vehicle(kind) else { return (nil, "No \(kind.word)") }
        guard vehicleUsable(v) else { return (nil, "The \(kind.word) is not running") }
        if let block = weatherBlock(kind, day: need.day) { return (nil, block) }
        if kind == .motorcycle, data.life.licensed != true { return (nil, "No motorcycle license") }
        if let left = rangeLeft(v, day: need.day), left < need.miles {
            return (nil, "Out of range today (\(String(format: "%.1f", left)) miles left)")
        }
        return (kind, nil)
    }

    /// The mode of a trip, and the modes it tried first. It starts at the default mode and falls down `modeOrder`. A mode
    /// that the player does not own is not on the list.
    func modePlan(_ need: TripNeed) -> ModePlan {
        let start = defaultChoice
        let order: [ModeChoice]
        if need.hauler {
            // Table gear goes by car or by rideshare, whatever the default is.
            order = [start] + [ModeChoice.car, .rideshare].filter { $0 != start }
        } else if start == .walk {
            order = [.walk] + Self.modeOrder
        } else {
            order = Array(Self.modeOrder[(Self.modeOrder.firstIndex(of: start) ?? 0)...])
        }
        var blocks: [ModeBlock] = []
        let owned = defaultChoices
        for choice in order where owned.contains(choice) {
            let result = tryMode(choice, need)
            if let mode = result.mode { return ModePlan(mode: mode, blocks: blocks) }
            blocks.append(ModeBlock(choice: choice, reason: result.reason ?? "Cannot go"))
        }
        return ModePlan(mode: .rideshare, blocks: blocks)
    }

    // MARK: - Buying and selling

    /// Why the player cannot buy this vehicle now, or nil.
    func vehicleBuyBlock(_ kind: VehicleKind, loanTerm: Int?) -> String? {
        if vehicle(kind) != nil { return "You own one already" }
        if let term = loanTerm {
            guard kind.price >= Balance.vehicleLoanMin else { return "A loan needs a price of \(money(Balance.vehicleLoanMin)) or more" }
            guard Balance.carLoanTerms.contains(term) else { return "Pick a term" }
            return canAfford(vehicleDownPayment(kind)) ? nil : "You need \(money(vehicleDownPayment(kind))) for the down payment"
        }
        return canAfford(kind.price) ? nil : "You need \(money(kind.price))"
    }

    func vehicleDownPayment(_ kind: VehicleKind) -> Double { (kind.price * Balance.carLoanDownShare).rounded() }

    func vehicleLoanPayment(_ kind: VehicleKind, term: Int) -> Double {
        (amortizedPayment(amount: kind.price - vehicleDownPayment(kind), apr: carLoanAPR, periods: term) * 100).rounded() / 100
    }

    /// Buys a vehicle with cash (and the card), or with a loan when `loanTerm` is set. The new vehicle becomes the
    /// default when it comes before the default in the fallback order.
    func buyVehicle(_ kind: VehicleKind, loanTerm: Int? = nil) {
        guard vehicleBuyBlock(kind, loanTerm: loanTerm) == nil else { return }
        var loanID: UUID?
        if let term = loanTerm {
            let down = vehicleDownPayment(kind)
            let amount = kind.price - down
            let apr = carLoanAPR
            let payment = vehicleLoanPayment(kind, term: term)
            changeScore(Balance.scoreInquiry)
            let loan = Loan(kind: .auto, lender: "Tri-County Auto Credit", amount: amount, apr: apr,
                            payment: payment, startDay: data.day, balance: amount,
                            nextDueDay: data.day + Balance.loanCycleDays, paymentsLeft: term)
            data.debt.loans.append(loan)
            loanID = loan.id
            addLedger(amount, .loan, "Vehicle loan · \(loan.lender)")
            addLedger(-amount, .car, "\(kind.name) · the financed part", account: .personal)
            addLedger(-down, .car, "\(kind.name) · down payment")
            log("Bought a \(kind.word) for \(money(kind.price)): \(money(down)) down and a loan at \(percent(apr)) APR, \(term) payments of \(money(payment)) every 4 weeks.",
                cash: -down)
        } else {
            addLedger(-kind.price, .car, "\(kind.name) · bought")
            log("Bought a \(kind.word) for \(money(kind.price)).", cash: -kind.price)
        }
        data.life.vehicles.append(Vehicle(kind: kind, boughtDay: data.day, price: kind.price, loanID: loanID))
        if Self.rank(kind.choice) < Self.rank(defaultChoice) { data.life.defaultMode = kind.choice }
        save()
    }

    /// The place of a mode in the fallback order. A walk is last.
    static func rank(_ choice: ModeChoice) -> Int { modeOrder.firstIndex(of: choice) ?? modeOrder.count }

    func vehicleSaleValue(_ v: Vehicle) -> Double {
        max(0, (v.price * Balance.carResaleShare - (v.problem?.repair ?? 0)).rounded())
    }

    func vehicleLoan(_ v: Vehicle) -> Loan? { v.loanID.flatMap { id in data.debt.loans.first { $0.id == id } } }

    func vehicleSellBlock(_ v: Vehicle) -> String? {
        let value = vehicleSaleValue(v)
        if let loan = vehicleLoan(v), loan.payoff > value, !canAffordCash(loan.payoff - value) {
            return "The sale does not cover the loan: you need \(money(loan.payoff - value)) more"
        }
        return nil
    }

    /// Sells a vehicle. The sale pays off its loan first.
    func sellVehicle(_ kind: VehicleKind) {
        guard let v = vehicle(kind), vehicleSellBlock(v) == nil else { return }
        let value = vehicleSaleValue(v)
        addLedger(value, .car, "\(kind.name) · sold")
        var payoff = 0.0
        if let loan = vehicleLoan(v), let i = data.debt.loans.firstIndex(where: { $0.id == loan.id }) {
            payoff = loan.payoff
            addLedger(-payoff, .loan, "Vehicle loan paid off · \(loan.lender)")
            data.debt.loans.remove(at: i)
            changeScore(Balance.scorePaidOff)
        }
        data.life.vehicles.removeAll { $0.kind == kind }
        let loanText = payoff > 0 ? " The sale paid off the loan of \(money(payoff))." : ""
        log("Sold your \(kind.word) for \(money(value)).\(loanText)", cash: value - payoff)
        save()
    }

    // MARK: - The license

    /// Why the player cannot take the license test now, or nil. The test is a block of hours at the DMV.
    var licenseBlock: String? {
        if data.life.licensed == true { return "You have your license" }
        if activeEvent != nil || activeStream != nil { return "Finish your visit first" }
        if weekday == 6 { return "The DMV is closed on Sunday" }
        if !canAfford(Balance.motoLicenseFee) { return "You need \(money(Balance.motoLicenseFee)) for the fee" }
        guard let start = slot(for: Balance.motoLicenseHours, at: .dmv) else { return "No free block of \(Int(Balance.motoLicenseHours)) hours today" }
        if max(start, Balance.dmvOpen) + Balance.motoLicenseHours > Balance.dmvClose { return "The DMV closes at \(GameStore.clock(Balance.dmvClose)). The test needs \(Int(Balance.motoLicenseHours)) hours." }
        return nil
    }

    /// The hour the test starts, or nil.
    var licenseStart: Double? { licenseBlock == nil ? slot(for: Balance.motoLicenseHours, at: .dmv).map { max($0, Balance.dmvOpen) } : nil }

    /// Takes the test: the player goes to the DMV, pays the fee, and passes. It takes half a day.
    @discardableResult
    func takeLicenseTest() -> Bool {
        guard licenseBlock == nil, let start = licenseStart else { return false }
        goTo(.dmv, startingAt: start)
        data.hour = start + Balance.motoLicenseHours
        addLedger(-Balance.motoLicenseFee, .car, "Motorcycle license · DMV")
        data.life.licensed = true
        log("You passed the motorcycle test at the DMV. The fee was \(money(Balance.motoLicenseFee)). You can ride a motorcycle now.", cash: -Balance.motoLicenseFee)
        save()
        return true
    }

    // MARK: - Theft

    /// The chance that a thief takes `kind` while it is parked at a stop.
    func theftChance(_ kind: VehicleKind) -> Double {
        if kind.hasEngine { return Balance.engineTheftChance }
        return hasUpgrade(.uLock) ? Balance.bikeLockedTheftChance : Balance.bikeTheftChance
    }

    /// One roll when the player leaves a stop with a parked vehicle: the one that the last trip leg rode. A theft takes
    /// the vehicle, so the trip home falls to the next mode, a bus or a rideshare. Insurance does not cover it.
    @discardableResult
    func rollVehicleTheft() -> Bool {
        guard location != .home, location != .job, let kind = data.life.legKind, let v = vehicle(kind) else { return false }
        data.life.legKind = nil
        var chance = theftChance(kind)
        #if DEBUG
        if GameStore.noVehicleTheft { chance = 0 }
        if let forced = GameStore.forcedTheft { chance = forced }
        #endif
        guard Double.random(in: 0..<1) < chance else {
            data.life.legKind = kind
            return false
        }
        data.life.vehicles.removeAll { $0.id == v.id }
        let owed = vehicleLoan(v).map { " You still owe \(money($0.payoff)) on its loan." } ?? ""
        log("A thief took your \(kind.word) at \(placeName(location)). You go on by \(tripMode(hour: data.hour).name).\(owed)")
        save()
        return true
    }

    // MARK: - Breakdowns

    /// One breakdown of a two-wheeler: minor 65%, medium 28%, major 7%, as a car. The repair and the scrap cost less.
    static func rollVehicleProblem(_ kind: VehicleKind) -> CarProblem {
        let roll = Double.random(in: 0..<1)
        let scale = kind.repairScale
        let scrap = (Double.random(in: Balance.carScrapValue) * scale).rounded()
        if roll < 0.65 {
            let title = ["A dead battery", "A flat tire", "A worn chain", "Worn brake pads"].randomElement() ?? "A dead battery"
            return CarProblem(severity: .minor, title: title, repair: (Double.random(in: 150...450) * scale).rounded(), shopDays: 1, scrap: scrap)
        } else if roll < 0.93 {
            let title = ["A failed starter", "A bad carburetor", "A broken clutch cable", "A failed stator"].randomElement() ?? "A failed starter"
            return CarProblem(severity: .medium, title: title, repair: (Double.random(in: 600...1_500) * scale).rounded(), shopDays: Int.random(in: 2...4), scrap: scrap)
        } else {
            let title = ["A seized engine", "A bent frame after a fall"].randomElement() ?? "A seized engine"
            return CarProblem(severity: .major, title: title, repair: (Double.random(in: 3_500...6_000) * scale).rounded(), shopDays: Int.random(in: 5...7), scrap: scrap)
        }
    }

    /// At End Day: a vehicle comes back from the shop, and a moped or a motorcycle that the player rode can break
    /// down. Returns the lines for the report.
    func vehiclesEndDay(endedDay: Int) -> [String] {
        var lines: [String] = []
        let today = data.day
        for i in data.life.vehicles.indices {
            let v = data.life.vehicles[i]
            if let until = v.shopUntil, until == today {
                data.life.vehicles[i].shopUntil = nil
                lines.append("Your \(v.kind.word) is back from the shop.")
            }
        }
        #if DEBUG
        if GameStore.noCarBreakdowns { return lines }
        #endif
        guard data.life.rodeDay == endedDay else { return lines }
        for i in data.life.vehicles.indices {
            let v = data.life.vehicles[i]
            guard v.kind.hasEngine, v.problem == nil, v.shopUntil == nil, Double.random(in: 0..<1) < v.kind.breakdownChance else { continue }
            let problem = Self.rollVehicleProblem(v.kind)
            data.life.vehicles[i].problem = problem
            lines.append("Your \(v.kind.word) will not start: \(problem.title.lowercased()). The repair is \(money(problem.repair)). Repair it or scrap it on the Getting around screen.")
        }
        return lines
    }

    func repairVehicle(_ kind: VehicleKind) {
        guard let i = data.life.vehicles.firstIndex(where: { $0.kind == kind }), let p = data.life.vehicles[i].problem, canAfford(p.repair) else { return }
        addLedger(-p.repair, .car, "\(kind.name) repair · \(p.title)")
        data.life.vehicles[i].problem = nil
        data.life.vehicles[i].shopUntil = data.day + p.shopDays
        log("Paid \(money(p.repair)) to fix \(p.title.lowercased()). The \(kind.word) is back in \(p.shopDays) day\(p.shopDays == 1 ? "" : "s").", cash: -p.repair)
        save()
    }

    /// Scraps a broken vehicle. The scrap pays what it can of the loan; the rest stays a loan.
    func scrapVehicle(_ kind: VehicleKind) {
        guard let v = vehicle(kind), let p = v.problem else { return }
        addLedger(p.scrap, .car, "\(kind.name) · scrapped")
        var left = ""
        var paid = 0.0
        if let loan = vehicleLoan(v), let i = data.debt.loans.firstIndex(where: { $0.id == loan.id }) {
            let toBalance = min(p.scrap, loan.balance)
            let toInterest = min(p.scrap - toBalance, loan.accrued)
            paid = toBalance + toInterest
            data.debt.loans[i].balance = ((loan.balance - toBalance) * 100).rounded() / 100
            data.debt.loans[i].accrued = ((loan.accrued - toInterest) * 100).rounded() / 100
            addLedger(-paid, .loan, "Scrap value to the loan · \(loan.lender)")
            let owed = data.debt.loans[i].payoff
            if owed < 0.01 {
                data.debt.loans.remove(at: i)
                changeScore(Balance.scorePaidOff)
                left = " The scrap paid off its loan."
            } else {
                left = " You still owe \(money(owed)) on its loan."
            }
        }
        data.life.vehicles.removeAll { $0.kind == kind }
        log("Scrapped your \(kind.word) for \(money(p.scrap)).\(left)", cash: p.scrap - paid)
        save()
    }

    /// A loan that went to collections takes its vehicle, as it takes a car (`repossess(loan:)`).
    func repossessVehicle(loan: Loan) -> (balance: Double, accrued: Double, line: String?)? {
        guard let v = data.life.vehicles.first(where: { $0.loanID == loan.id }) else { return nil }
        let sale = (v.price * Balance.repossessionShare).rounded()
        data.life.vehicles.removeAll { $0.id == v.id }
        let balance = max(0, loan.balance - sale)
        let accrued = max(0, loan.accrued - max(0, sale - loan.balance))
        let surplus = max(0, sale - loan.balance - loan.accrued)
        var line = "The lender took your \(v.kind.word) and sold it for \(money(sale))."
        if surplus >= 0.01 {
            addLedger(surplus, .car, "Repossession surplus · \(loan.lender)")
            line += " The sale paid the loan, and the lender sent you the rest: \(money(surplus))."
        } else {
            line += " The sale paid part of the loan."
        }
        return (balance, accrued, line)
    }

    #if DEBUG
    /// Test tools: no theft of a parked vehicle, or a forced chance.
    nonisolated(unsafe) static var noVehicleTheft = false
    nonisolated(unsafe) static var forcedTheft: Double?

    /// Test tool: a vehicle owned outright.
    func testGiveVehicle(_ kind: VehicleKind) {
        data.life.vehicles.removeAll { $0.kind == kind }
        data.life.vehicles.append(Vehicle(kind: kind, boughtDay: data.day, price: kind.price))
    }
    #endif
}
