import Foundation

// Cars, the bus, and rideshares (docs/53-cost-of-living.md, Getting around and Breakdowns). A new run starts without a
// car. The drive itself is in Model/Travel.swift: `drive(from:to:hour:)` asks `tripMode(hour:)` how the player goes.

extension Balance {
    /// The bus: a flat fare, the wait at the stop, the walk, and the minutes for each mile with its stops.
    static let busFare = 1.75
    static let busWaitMinutes = 10.0
    static let busWalkMinutes = 5.0
    static let busMinutesPerMile = 4.0
    /// The bus runs from 6 AM to midnight (24).
    static let busFirstHour = 6.0
    static let busLastHour = 24.0
    /// A rideshare: the base fare, the fare for each mile and each minute, and the wait for the driver.
    static let rideBase = 3.0
    static let ridePerMile = 1.40
    static let ridePerMinute = 0.35
    static let rideWaitMinutes = 6.0
    /// A car sells for this share of its price, less the repair it needs. A repossessed car sells for less.
    static let carResaleShare = 0.6
    static let repossessionShare = 0.5
    static let carScrapValue = 400.0...800.0
    /// A car loan: the down payment share, and the terms in 4-week periods (about 36 and 48 months).
    static let carLoanDownShare = 0.10
    static let carLoanTerms = [39, 52]
}

/// A used car for sale. The prices come from the real used car market (docs/53).
enum CarTier: String, Codable, CaseIterable, Hashable {
    case beater, used, newer

    var name: String {
        switch self {
        case .beater: "Beater"
        case .used: "Used car"
        case .newer: "Newer car"
        }
    }
    var years: Int { [17, 8, 3][index] }
    var price: Double { [4_500, 9_000, 19_000][index] }
    var mpg: Double { [21, 24, 32][index] }
    var minutesPerMile: Double { [2.4, 2.2, 1.8][index] }
    var insurance: Double { [65, 140, 190][index] }
    /// The chance of a breakdown on the End Day after a day that the player drove.
    var breakdownChance: Double { [0.009, 0.0035, 0.001][index] }
    var detail: String { "\(years) years old · \(Int(mpg)) mpg · insurance \(money(insurance)) a month" }

    private var index: Int { CarTier.allCases.firstIndex(of: self) ?? 0 }
}

/// How the player travels without a car.
enum TransitMode: String, Codable, CaseIterable, Hashable {
    case bus, rideshare

    var name: String { self == .bus ? "Bus" : "Rideshare" }
}

/// How one trip goes.
enum TripMode: Hashable {
    case car(CarTier), ride(VehicleKind), walk, bus, rideshare

    /// The mode in a sentence: "by e-bike".
    var name: String {
        switch self {
        case .car: "car"
        case .ride(let kind): kind.word
        case .walk: "foot"
        case .bus: "bus"
        case .rideshare: "rideshare"
        }
    }

    /// The short note for a row: "18m drive".
    var note: String {
        switch self {
        case .car: "drive"
        case .rideshare: "ride"
        case .walk: "walk"
        case .bus: "by bus"
        case .ride(let kind): "by \(kind.word)"
        }
    }

    /// The mode can carry table gear.
    var hauls: Bool {
        switch self {
        case .car, .rideshare: true
        default: false
        }
    }

    /// The rider is in the open: the weather reaches the rider and the load.
    var isOpen: Bool {
        switch self {
        case .walk, .ride: true
        default: false
        }
    }
}

/// A breakdown that waits for the player's choice: repair or scrap.
struct CarProblem: Codable, Hashable {
    enum Severity: String, Codable { case minor, medium, major }

    let severity: Severity
    let title: String
    let repair: Double
    let shopDays: Int
    let scrap: Double
}

struct Car: Codable, Hashable {
    let tier: CarTier
    let boughtDay: Int
    let price: Double
    /// A breakdown that the player has not repaired or scrapped.
    var problem: CarProblem?
    /// The car is in the shop until this day. It is back on that day.
    var shopUntil: Int?
    /// The car loan that paid for it, if any.
    var loanID: UUID?
}

@MainActor
extension GameStore {
    var car: Car? { data.life.car }

    /// The car can drive today: the player has one, it is not broken, and it is not in the shop.
    var carUsable: Bool {
        guard let car else { return false }
        return car.problem == nil && (car.shopUntil ?? Int.min) <= data.day
    }

    /// The insurance of the car, and the insurance and the power of every vehicle, each month.
    var carInsurance: Double { (car?.tier.insurance ?? 0) + vehicleMonthly }

    /// How a trip of `miles` that leaves at `hour` goes (Model/Vehicles.swift). Without a distance, the trip is 1 mile.
    func tripMode(hour: Double, miles: Double = 1) -> TripMode {
        modePlan(TripNeed(miles: miles, hour: hour, day: data.day)).mode
    }

    /// The state of the player's travel for the top of Go: the car and its insurance, or the way they travel with no car.
    /// Example: "Used car · insurance due day 31".
    var gettingAroundLine: String {
        var parts: [String] = []
        if let car {
            if let p = car.problem {
                parts.append("\(car.tier.name) · \(p.title.lowercased())")
            } else if let until = car.shopUntil, until > day {
                parts.append("\(car.tier.name) · in the shop until day \(until + 1)")
            } else {
                parts.append(car.tier.name)
            }
        } else {
            parts.append("No car · by \(defaultChoice.name.lowercased())")
        }
        if carInsurance > 0 { parts.append("insurance due day \(day + daysUntilRent + 1)") }
        return parts.joined(separator: " · ")
    }

    /// A short word for the way the player travels now, for a line or a row.
    var travelWord: String { tripMode(hour: data.hour).name }

    /// The way the player travels now, with the price of gas when the mode burns it, for the hub and the Go screen.
    func travelStatus(gallon: Bool = false) -> String {
        let mode = tripMode(hour: data.hour)
        var burns = false
        if case .car = mode { burns = true }
        if case .ride(let kind) = mode, kind.mpg > 0 { burns = true }
        guard burns else { return "by \(mode.name)" }
        return "by \(mode.name) ·\u{00A0}gas \(money(gasPrice(day: day)))\(gallon ? " a gallon" : "")"
    }

    /// Pays for a trip: gas for the car or an engine, or the fare for the bus or a rideshare.
    func payForTrip(_ d: Drive, to label: String) {
        if d.gas > 0 { addLedger(-d.gas, .gas, "Gas · \(d.miles) mi \(label)") }
        if d.fare > 0 { addLedger(-d.fare, .transit, "\(d.mode == .bus ? "Bus fare" : "Rideshare") · \(d.miles) mi \(label)") }
        guard d.miles > 0 else { return }
        rollWaterDamage(trip: label, mode: d.mode)
        data.life.legCarry = carry(of: d.mode)
        if case .car = d.mode { data.life.legByCar = true } else { data.life.legByCar = false }
        data.life.legDay = data.day
        if case .ride(let kind) = d.mode { data.life.legKind = kind } else { data.life.legKind = nil }
        switch d.mode {
        case .car: data.life.droveDay = data.day
        case .ride(let kind):
            if kind.hasEngine { data.life.rodeDay = data.day }
            let today = data.day
            if let i = data.life.vehicles.firstIndex(where: { $0.kind == kind }) {
                let used = data.life.vehicles[i].rangeDay == today ? data.life.vehicles[i].rangeUsed ?? 0 : 0
                data.life.vehicles[i].rangeDay = today
                data.life.vehicles[i].rangeUsed = used + d.miles
            }
        default: break
        }
    }

    // MARK: - Buying and selling

    /// The rate of a car loan from the credit score (docs/53).
    var carLoanAPR: Double {
        let score = data.debt.score
        return score >= 720 ? 0.07 : score >= 660 ? 0.11 : score >= 600 ? 0.15 : 0.21
    }

    /// Why the player cannot buy this car now, or nil.
    func carBuyBlock(_ tier: CarTier, loanTerm: Int?) -> String? {
        if car != nil { return "Sell your car first" }
        if let term = loanTerm {
            guard Balance.carLoanTerms.contains(term) else { return "Pick a term" }
            return canAfford(carDownPayment(tier)) ? nil : "You need \(money(carDownPayment(tier))) for the down payment"
        }
        return canAfford(tier.price) ? nil : "You need \(money(tier.price))"
    }

    func carDownPayment(_ tier: CarTier) -> Double { (tier.price * Balance.carLoanDownShare).rounded() }

    /// The payment every 4 weeks of a car loan for this car and term.
    func carLoanPayment(_ tier: CarTier, term: Int) -> Double {
        cents(amortizedPayment(amount: tier.price - carDownPayment(tier), apr: carLoanAPR, periods: term))
    }

    /// Buys a car with cash (and the card), or with a car loan when `loanTerm` is set.
    func buyCar(_ tier: CarTier, loanTerm: Int? = nil) {
        guard carBuyBlock(tier, loanTerm: loanTerm) == nil else { return }
        var loanID: UUID?
        if let term = loanTerm {
            let down = carDownPayment(tier)
            let amount = tier.price - down
            // The rate and the payment come from the score before the inquiry, as the sheet showed them.
            let apr = carLoanAPR
            let payment = carLoanPayment(tier, term: term)
            changeScore(Balance.scoreInquiry)
            let loan = Loan(kind: .auto, lender: "Tri-County Auto Credit", amount: amount, apr: apr,
                            payment: payment, startDay: data.day, balance: amount,
                            nextDueDay: data.day + Balance.loanCycleDays, paymentsLeft: term)
            data.debt.loans.append(loan)
            loanID = loan.id
            // The loan pays the dealer its part in cash. Only the down payment can go on the card.
            addLedger(amount, .loan, "Car loan · \(loan.lender)")
            addLedger(-amount, .car, "\(tier.name) · the financed part", account: .personal)
            addLedger(-down, .car, "\(tier.name) · down payment")
            log("Bought a \(tier.name.lowercased()) for \(money(tier.price)): \(money(down)) down and a car loan at \(percent(apr)) APR, \(term) payments of \(money(loan.payment)) every 4 weeks.",
                cash: -down)
        } else {
            addLedger(-tier.price, .car, "\(tier.name) · bought")
            log("Bought a \(tier.name.lowercased()) for \(money(tier.price)).", cash: -tier.price)
        }
        data.life.car = Car(tier: tier, boughtDay: data.day, price: tier.price, loanID: loanID)
        data.life.defaultMode = .car
        save()
    }

    /// What the car sells for today: a share of its price, less the repair it needs.
    var carSaleValue: Double {
        guard let car else { return 0 }
        return max(0, (car.price * Balance.carResaleShare - (car.problem?.repair ?? 0)).rounded())
    }

    /// The car loan that the car still has, if any.
    var carLoan: Loan? { car?.loanID.flatMap { id in data.debt.loans.first { $0.id == id } } }

    /// Why the player cannot sell the car now, or nil. A sale must pay off the car loan.
    var carSellBlock: String? {
        guard car != nil else { return "You have no car" }
        if let loan = carLoan, loan.payoff > carSaleValue, !canAffordCash(loan.payoff - carSaleValue) {
            return "The sale does not cover the car loan: you need \(money(loan.payoff - carSaleValue)) more"
        }
        return nil
    }

    /// Sells the car. The sale pays off the car loan first.
    func sellCar() {
        guard let car, carSellBlock == nil else { return }
        let value = carSaleValue
        addLedger(value, .car, "\(car.tier.name) · sold")
        var payoff = 0.0
        if let loan = carLoan, let i = data.debt.loans.firstIndex(where: { $0.id == loan.id }) {
            payoff = loan.payoff
            addLedger(-payoff, .loan, "Car loan paid off · \(loan.lender)")
            data.debt.loans.remove(at: i)
            changeScore(Balance.scorePaidOff)
        }
        data.life.car = nil
        let loanText = payoff > 0 ? " The sale paid off the car loan of \(money(payoff))." : ""
        log("Sold your \(car.tier.name.lowercased()) for \(money(value)).\(loanText) You travel by \(tripMode(hour: data.hour).name) now.",
            cash: value - payoff)
        save()
    }

    func setTransit(_ mode: TransitMode) {
        data.life.transit = mode
        data.life.defaultMode = mode == .bus ? .bus : .rideshare
        save()
    }

    // MARK: - Breakdowns

    /// At End Day, after a day that the player drove: the car can break down. Returns the lines for the report.
    func carEndDay(endedDay: Int) -> [String] {
        var lines: [String] = []
        guard var car = data.life.car else { return lines }
        if let until = car.shopUntil, until == data.day {
            car.shopUntil = nil
            data.life.car = car
            lines.append("Your \(car.tier.name.lowercased()) is back from the shop.")
        }
        #if DEBUG
        if GameStore.noCarBreakdowns { return lines }
        #endif
        guard data.life.droveDay == endedDay, car.problem == nil, car.shopUntil == nil,
              Double.random(in: 0..<1) < car.tier.breakdownChance else { return lines }
        car.problem = Self.rollProblem()
        data.life.car = car
        if let p = car.problem {
            lines.append("Your \(car.tier.name.lowercased()) will not start: \(p.title.lowercased()). The repair is \(money(p.repair)). Repair it or scrap it on the Getting around screen.")
        }
        return lines
    }

    /// One breakdown: minor 65%, medium 28%, major 7% (docs/53).
    static func rollProblem() -> CarProblem {
        let roll = Double.random(in: 0..<1)
        let scrap = Double.random(in: Balance.carScrapValue).rounded()
        if roll < 0.65 {
            let title = ["A dead battery", "Worn brakes", "A broken serpentine belt", "A bad tire and a bent rim"].randomElement() ?? "A dead battery"
            return CarProblem(severity: .minor, title: title, repair: Double.random(in: 150...450).rounded(), shopDays: 1, scrap: scrap)
        } else if roll < 0.93 {
            let title = ["A failed alternator", "A failed starter", "A leaking radiator", "A failed water pump"].randomElement() ?? "A failed alternator"
            return CarProblem(severity: .medium, title: title, repair: Double.random(in: 600...1_500).rounded(), shopDays: Int.random(in: 2...4), scrap: scrap)
        } else {
            let title = ["A failed transmission", "A blown head gasket"].randomElement() ?? "A failed transmission"
            return CarProblem(severity: .major, title: title, repair: Double.random(in: 3_500...6_000).rounded(), shopDays: Int.random(in: 5...7), scrap: scrap)
        }
    }

    /// Pays for the repair. The car is in the shop for the problem's days.
    func repairCar() {
        guard var car = data.life.car, let p = car.problem, canAfford(p.repair) else { return }
        addLedger(-p.repair, .car, "Car repair · \(p.title)")
        car.problem = nil
        car.shopUntil = data.day + p.shopDays
        data.life.car = car
        log("Paid \(money(p.repair)) to fix \(p.title.lowercased()). The car is back in \(p.shopDays) day\(p.shopDays == 1 ? "" : "s").", cash: -p.repair)
        save()
    }

    /// Scraps a broken car. The scrap pays off what it can of the car loan; the rest stays a loan.
    func scrapCar() {
        guard let car = data.life.car, let p = car.problem else { return }
        addLedger(p.scrap, .car, "\(car.tier.name) · scrapped")
        var left = ""
        var paid = 0.0
        if let loan = carLoan, let i = data.debt.loans.firstIndex(where: { $0.id == loan.id }) {
            // The scrap pays the balance, then the unpaid interest. A loan with nothing left closes.
            let toBalance = min(p.scrap, loan.balance)
            let toInterest = min(p.scrap - toBalance, loan.accrued)
            paid = toBalance + toInterest
            data.debt.loans[i].balance = cents(loan.balance - toBalance)
            data.debt.loans[i].accrued = cents(loan.accrued - toInterest)
            addLedger(-paid, .loan, "Scrap value to the car loan · \(loan.lender)")
            let owed = data.debt.loans[i].payoff
            if owed < 0.01 {
                data.debt.loans.remove(at: i)
                changeScore(Balance.scorePaidOff)
                left = " The scrap paid off its car loan."
            } else {
                left = " You still owe \(money(owed)) on its car loan."
            }
        }
        data.life.car = nil
        log("Scrapped your \(car.tier.name.lowercased()) for \(money(p.scrap)).\(left)", cash: p.scrap - paid)
        save()
    }

    /// A car loan that went to collections takes the car. The lender sells it for half of its price. The sale pays the
    /// balance and then the unpaid interest. A real lender must pay any surplus to the borrower, so the rest is the
    /// player's. Returns the balance and the interest left for collections.
    func repossess(loan: Loan) -> (balance: Double, accrued: Double, line: String?) {
        if let taken = repossessVehicle(loan: loan) { return taken }
        guard let car = data.life.car, car.loanID == loan.id else { return (loan.balance, loan.accrued, nil) }
        let sale = (car.price * Balance.repossessionShare).rounded()
        data.life.car = nil
        let balance = max(0, loan.balance - sale)
        let accrued = max(0, loan.accrued - max(0, sale - loan.balance))
        let surplus = max(0, sale - loan.balance - loan.accrued)
        var line = "The lender took your \(car.tier.name.lowercased()) and sold it for \(money(sale))."
        if surplus >= 0.01 {
            addLedger(surplus, .car, "Repossession surplus · \(loan.lender)")
            line += " The sale paid the loan, and the lender sent you the rest: \(money(surplus))."
        } else {
            line += " The sale paid part of the car loan."
        }
        return (balance, accrued, line)
    }

    // MARK: - Old saves

    /// A save from before docs/53 keeps the car it had: the newer car with the Better car upgrade, else the used car.
    /// Jobs that were open stay open.
    nonisolated static func legacyLife(_ data: GameData) -> LifeState {
        var life = LifeState()
        let better = data.upgrades.contains(Upgrade.betterCar.rawValue)
        let tier: CarTier = better ? .newer : .used
        // The car sells for what the player paid: the $900 Better car upgrade, or nothing for the old free car.
        let paid = better ? Upgrade.betterCar.cost : 0
        life.car = Car(tier: tier, boughtDay: data.day, price: (paid / Balance.carResaleShare).rounded())
        let worked = data.jobState.daysWorked
        life.openedJobs = Job.ladder.indices.filter { i in
            i == 0 || worked.filter { $0.key >= i - 1 }.values.reduce(0, +) >= Balance.oldJobOpensAfterDays
        }
        return life
    }

    #if DEBUG
    /// Test tool: no random breakdowns.
    nonisolated(unsafe) static var noCarBreakdowns = false

    /// Test tool: a car owned outright.
    func testGiveCar(_ tier: CarTier = .used) {
        data.life.car = Car(tier: tier, boughtDay: data.day, price: tier.price)
    }
    #endif
}

private func cents(_ value: Double) -> Double { (value * 100).rounded() / 100 }
