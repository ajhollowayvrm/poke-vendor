import Foundation

// Store growth (docs/WHOLE_GAME_EXPANSION_PLAN.md, section C): the decor theme, the appointment room, the event hall, and the
// operating costs that grow with the store.

/// The decor of the store. One at a time.
enum StoreTheme: String, Codable, CaseIterable, Identifiable {
    case vintageParlor = "Vintage parlor", playCafe = "Play café", familyCorner = "Family corner"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .vintageParlor: "crown"
        case .playCafe: "cup.and.saucer"
        case .familyCorner: "figure.2.and.child.holdinghands"
        }
    }

    var detail: String {
        func p(_ x: Double) -> String { "\(Int((abs(x) * 100).rounded()))%" }
        switch self {
        case .vintageParlor: return "Collectors +\(p(Balance.themeShift)), and slab buyers pay up to \(p(Balance.parlorSlabTop)) more. Kids −\(p(Balance.themeShift))."
        case .playCafe: return "Players +\(p(Balance.themeShift)), and event players +\(p(Balance.cafeEventPlayers - 1)). Investors −\(p(Balance.cafeInvestors)), and \(Balance.cafeSealedSlots) fewer sealed slots."
        case .familyCorner: return "Kids +\(p(Balance.cornerKids)), and loyalty grows each open day. Collectors −\(p(Balance.themeShift))."
        }
    }

    /// What the theme adds to the share of each customer type.
    var mix: [CustomerType: Double] {
        switch self {
        case .vintageParlor: [.collectors: Balance.themeShift, .kids: -Balance.themeShift]
        case .playCafe: [.players: Balance.themeShift, .investors: -Balance.cafeInvestors]
        case .familyCorner: [.kids: Balance.cornerKids, .collectors: -Balance.themeShift]
        }
    }
}

extension Balance {
    static let themeCost = 3_000.0
    static let themeShift = 0.08
    static let parlorSlabTop = 0.03
    static let cafeEventPlayers = 1.15
    static let cafeInvestors = 0.05
    static let cafeSealedSlots = 20
    static let cornerKids = 0.10
    static let cornerLoyalty = 0.1

    /// A buy counter gives one more floor setup.
    static let buyCounterSetups = 1
    /// The event hall: the vendors who rent a table, at the table fee of a local show, and the traffic of the day.
    static let hallVendors = 8...16
    static let hallTraffic = 1.5

    /// The operating costs, every 28 days: a share of the market value of the stock, and a share of the fixture cost.
    static var stockInsuranceRate: Double { 0.005 * HouseRules.value(.storeCosts) }
    static var fixtureUpkeepRate: Double { 0.02 * HouseRules.value(.storeCosts) }
}

@MainActor
extension GameStore {
    // MARK: - Theme

    var storeTheme: StoreTheme? { data.cardStore?.growth.theme }

    func canSetTheme(_ theme: StoreTheme) -> Bool { data.cardStore != nil && storeTheme != theme && bizAfford(Balance.themeCost) }

    /// Puts a theme in the store. A change costs the full price again.
    func setTheme(_ theme: StoreTheme) {
        guard canSetTheme(theme), var s = data.cardStore else { return }
        bizLedger(-Balance.themeCost, .storeSetup, "Decor · \(theme.rawValue) · \(s.name)")
        s = data.cardStore ?? s
        var g = s.growth
        g.theme = theme
        s.growth = g
        data.cardStore = s
        log("\(s.name) has a new look: \(theme.rawValue.lowercased()).", cash: -Balance.themeCost)
        save()
    }

    /// The most that a slab buyer adds to their limit today.
    var slabThemeFactor: Double { storeTheme == .vintageParlor ? Double.random(in: 1...(1 + Balance.parlorSlabTop)) : 1 }

    var floorSetupRoom: Int { Balance.floorSetupMax + (data.cardStore?.has(.buyCounter) == true ? Balance.buyCounterSetups : 0) }

    // MARK: - Appointment room

    /// The weekday of the weekly appointment. 0 is Monday. Nil: no appointment.
    var appointmentWeekday: Int? { data.cardStore?.has(.appointmentRoom) == true ? business.appointmentDay : nil }

    func setAppointmentDay(_ weekday: Int?) {
        updateBusiness { $0.appointmentDay = weekday }
        save()
    }

    /// A collection seller waits for the player at the counter today.
    var appointmentDue: Bool { appointmentWeekday == weekday && business.lastAppointment != data.day }

    func noteAppointment() {
        let today = data.day
        updateBusiness { $0.lastAppointment = today }
    }

    // MARK: - Event hall

    /// The large event is on the first Saturday of each month.
    func isHallDay(_ day: Int) -> Bool {
        data.cardStore?.has(.eventHall) == true && day % 7 == 5 && GameCalendar.date(day).day <= 7
    }

    /// End Day at the store, in the business account: the theme, the hall event, and a missed appointment.
    func storeDecorDayEnd() -> [String] {
        guard let s = data.cardStore else { return [] }
        let today = data.day
        guard storeSells(on: today), s.openDays.contains(today % 7), plannedClosure(on: today) == nil else { return [] }
        let customers = s.history.last { $0.day == today }?.customers ?? 0
        guard customers > 0 || s.counterDay == today else { return [] }
        var lines: [String] = []
        if storeTheme == .familyCorner { nudgeLoyalty(Balance.cornerLoyalty) }
        if isHallDay(today) {
            let vendors = Int.random(in: Balance.hallVendors)
            let fees = Double(vendors) * Balance.localTableFee
            bizLedger(fees, .sale, "Event hall · \(vendors) vendor tables · \(s.name)")
            addTodayRevenue(fees)
            lines.append("The event hall at \(s.name) had \(vendors) vendors today: \(money(fees)) in table fees.")
        }
        if appointmentDue, s.counterDay != today {
            noteAppointment()
            lines.append("A seller came to \(s.name) for the appointment, and you were not at the counter. They left.")
        }
        return lines
    }

    // MARK: - Operating costs

    /// The market value of the store stock on the premises.
    var stockOnPremises: Double {
        let stock = storeStock
        return stock.cards.reduce(0) { $0 + $1.market } + stock.sealed.reduce(0) { $0 + market(of: $1) }
    }

    func stockInsurance(_ s: CardStoreState) -> Double { (stockOnPremises * Balance.stockInsuranceRate * 100).rounded() / 100 }

    func fixtureUpkeep(_ s: CardStoreState) -> Double {
        (s.fixtures.reduce(0) { $0 + $1.cost } * Balance.fixtureUpkeepRate * 100).rounded() / 100
    }
}
