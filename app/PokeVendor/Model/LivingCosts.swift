import Foundation

// The cost of living (docs/53-cost-of-living.md): the monthly living costs, the life bills, and the rent notice.
// The car and the bus are in Model/Cars.swift. The job courses are in Model/JobCourses.swift.

extension Balance {
    /// The living costs on the 1st of each month, with the rent.
    static let foodMonthly = 350.0
    static let utilitiesMonthly = 160.0
    static let phoneMonthly = 60.0
    /// The chance of a life bill on each day, its amount, and the days until it is due.
    static let medicalBillChance = 0.0012
    static let medicalBillAmount = 150.0...1_200.0
    static let medicalBillDueDays = 30
    static let phoneBillChance = 0.0008
    static let phoneBillAmount = 180.0...450.0
    static let phoneBillDueDays = 7
}

/// A rare bill that comes at End Day: a medical bill or a broken phone. The game pays it on its due day.
struct LifeBill: Codable, Identifiable, Hashable {
    enum Kind: String, Codable { case medical, phone }

    var id = UUID()
    let kind: Kind
    let title: String
    let amount: Double
    let dueDay: Int

    var category: LedgerEntry.Category { kind == .medical ? .medical : .living }
    var creditor: String { kind == .medical ? "The clinic" : "The phone store" }
}

/// The player's life outside the cards: the car, the way to travel without one, the life bills, and the job courses.
struct LifeState: Codable, Hashable {
    /// The car the player owns. Nil: no car (Model/Cars.swift).
    var car: Car?
    /// How the player travels without a car, or while the car is in the shop.
    var transit: TransitMode = .bus
    /// The day the player last drove the car. A breakdown can come only after a day that the player drove.
    var droveDay: Int?
    var bills: [LifeBill] = []
    /// The job courses: the day each course is done, by its job index (Model/JobCourses.swift).
    var courses: [Int: Int] = [:]
    /// The jobs that an old save had open before the slower ladder. They stay open.
    var openedJobs: [Int] = []
    /// The vehicles besides a car (Model/Vehicles.swift).
    var vehicles: [Vehicle] = []
    /// The mode that each trip tries first. Nil: the car if the player has one, else the bus or the rideshare.
    var defaultMode: ModeChoice?
    /// The player passed the motorcycle test.
    var licensed: Bool?
    /// The day the player last rode a moped or a motorcycle. A breakdown can come only after a day that the player rode.
    var rodeDay: Int?
    /// The carry of the last trip leg and whether it was a car, with its day. A bag is packed from this
    /// (Model/Packing.swift, `capacity`).
    var legCarry: Int?
    var legByCar: Bool?
    var legDay: Int?
    /// The vehicle that the last trip leg rode, parked where the player is (Model/Vehicles.swift, `rollVehicleTheft`).
    var legKind: VehicleKind?

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // Each field decodes on its own, so one bad value does not lose the car, the bills, and the courses.
        car = try? c.decodeIfPresent(Car.self, forKey: .car)
        transit = (try? c.decodeIfPresent(TransitMode.self, forKey: .transit)) ?? .bus
        droveDay = try? c.decodeIfPresent(Int.self, forKey: .droveDay)
        bills = (try? c.decodeIfPresent([LifeBill].self, forKey: .bills)) ?? []
        courses = (try? c.decodeIfPresent([Int: Int].self, forKey: .courses)) ?? [:]
        openedJobs = (try? c.decodeIfPresent([Int].self, forKey: .openedJobs)) ?? []
        vehicles = (try? c.decodeIfPresent([Vehicle].self, forKey: .vehicles)) ?? []
        defaultMode = try? c.decodeIfPresent(ModeChoice.self, forKey: .defaultMode)
        licensed = try? c.decodeIfPresent(Bool.self, forKey: .licensed)
        rodeDay = try? c.decodeIfPresent(Int.self, forKey: .rodeDay)
        legCarry = try? c.decodeIfPresent(Int.self, forKey: .legCarry)
        legByCar = try? c.decodeIfPresent(Bool.self, forKey: .legByCar)
        legDay = try? c.decodeIfPresent(Int.self, forKey: .legDay)
        legKind = try? c.decodeIfPresent(VehicleKind.self, forKey: .legKind)
    }
}

@MainActor
extension GameStore {
    var life: LifeState { data.life }

    /// The living costs of one month: food, utilities, and the phone. Car insurance is separate (`carInsurance`).
    var livingCosts: Double { Balance.foodMonthly + Balance.utilitiesMonthly + Balance.phoneMonthly }

    /// On the 1st of each month, after the rent: the living costs and the car insurance. An unpaid amount goes to
    /// collections. The run goes on. Returns the lines for the report.
    func livingCostsEndDay() -> [String] {
        guard GameCalendar.isFirstOfMonth(data.day) else { return [] }
        var lines: [String] = []
        func charge(_ amount: Double, _ category: LedgerEntry.Category, _ label: String, creditor: String) {
            guard amount >= 0.01 else { return }
            if coverBill(amount, for: label) {
                addLedger(-amount, category, label)
                lines.append("\(label): \(money(amount)).")
            } else {
                lines.append("You could not pay \(money(amount)) for \(label.lowercased()).")
                lines.append(sendToCollections(creditor: creditor, balance: amount, accrued: 0, category: category))
            }
        }
        charge(livingCosts, .living, "Living costs (food \(money(Balance.foodMonthly)), utilities \(money(Balance.utilitiesMonthly)), phone \(money(Balance.phoneMonthly)))",
               creditor: "The utility company")
        let insurance = carInsurance
        if insurance > 0 { charge(insurance, .car, data.life.vehicles.isEmpty ? "Car insurance" : "Vehicle insurance and power", creditor: "The insurance company") }
        return lines
    }

    /// The life bills at End Day: a new bill can come, and a bill on its due day is paid or goes to collections.
    func lifeBillsEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        // Read the bills first. A payment writes `data`.
        let due = data.life.bills.filter { $0.dueDay <= today }
        for bill in due {
            data.life.bills.removeAll { $0.id == bill.id }
            if coverBill(bill.amount, for: bill.title) {
                addLedger(-bill.amount, bill.category, bill.title)
                lines.append("\(bill.title) paid: \(money(bill.amount)).")
            } else {
                lines.append("You could not pay the \(bill.title.lowercased()).")
                lines.append(sendToCollections(creditor: bill.creditor, balance: bill.amount, accrued: 0, category: bill.category))
            }
        }
        #if DEBUG
        if GameStore.noLifeBills { return lines }
        #endif
        if Double.random(in: 0..<1) < Balance.medicalBillChance {
            let reasons = ["An urgent care visit", "A clinic visit and lab tests", "An ER visit", "A dentist visit"]
            let amount = cents(Double.random(in: Balance.medicalBillAmount))
            let bill = LifeBill(kind: .medical, title: "Medical bill", amount: amount, dueDay: today + Balance.medicalBillDueDays)
            data.life.bills.append(bill)
            lines.append("\(reasons.randomElement() ?? "A clinic visit"): a medical bill of \(money(amount)). It is due in \(Balance.medicalBillDueDays) days.")
        }
        if Double.random(in: 0..<1) < Balance.phoneBillChance {
            let amount = cents(Double.random(in: Balance.phoneBillAmount))
            data.life.bills.append(LifeBill(kind: .phone, title: "Phone replacement", amount: amount, dueDay: today + Balance.phoneBillDueDays))
            lines.append("Your phone screen broke. A replacement costs \(money(amount)). It is due in \(Balance.phoneBillDueDays) days.")
        }
        return lines
    }

    /// Pays a life bill now. Returns false when the account cannot cover it.
    @discardableResult
    func payLifeBill(_ id: UUID, from account: MoneyAccount) -> Bool {
        let restore = paying(from: account)
        defer { restore() }
        guard let bill = data.life.bills.first(where: { $0.id == id }), canAfford(bill.amount) else { return false }
        addLedger(-bill.amount, bill.category, bill.title)
        data.life.bills.removeAll { $0.id == id }
        log("Paid the \(bill.title.lowercased()): \(money(bill.amount)).", cash: -bill.amount)
        save()
        return true
    }

    /// On December 1, the landlord's notice of the new rent for January 1.
    func rentNoticeLine() -> String? {
        let date = GameCalendar.date(data.day)
        guard date.month == 12, date.day == 1, rentNow > 0, !hasUpgrade(.ownHome) else { return nil }
        let next = (Balance.rent * pow(1 + Balance.rentYearlyRise, Double(GameCalendar.yearsSinceStart(data.day) + 1))).rounded()
        return "Your landlord sent a notice: rent goes from \(money(rentNow)) to \(money(next)) on January 1."
    }

    #if DEBUG
    /// Test tool: no random life bills, so a test that checks exact cash across End Day is stable.
    nonisolated(unsafe) static var noLifeBills = false
    #endif
}

private func cents(_ value: Double) -> Double { (value * 100).rounded() / 100 }
