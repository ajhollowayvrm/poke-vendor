import Foundation

// Staff (docs/proposals/store-business.md, part 5). The store hires from weekly candidates with traits: card knowledge,
// sales, honesty, and reliability, from 1 to 5. Each has a wage and morale. A manager brings more event players and
// watches the staff. The old clerk is one staff member with average traits and the old wage, so an older save keeps
// its numbers. `CardStoreState.clerk` stays the flag that someone staffs the store.

enum StaffRole: String, Codable, CaseIterable {
    case clerk = "Clerk"
    case manager = "Manager"
    /// Does one errand each day, off the floor (Model/StaffRunner.swift).
    case runner = "Runner"
}

/// The personality of an employee (docs/WHOLE_GAME_EXPANSION_PLAN.md, section B).
enum StaffTag: String, Codable, CaseIterable {
    case talker = "Talker", expert = "Expert", hustler = "Hustler", steady = "Steady"

    var detail: String {
        switch self {
        case .talker: "Customers come back. Sells 2% less."
        case .expert: "Counts as 1 more card knowledge in reviews."
        case .hustler: "Sells 3% more. Some customers do not like it."
        case .steady: "Comes in when morale is low."
        }
    }
}

struct Employee: Codable, Hashable, Identifiable {
    var id = UUID()
    let name: String
    let role: StaffRole
    var knowledge: Int
    var sales: Int
    let honesty: Int
    let reliability: Int
    /// The wage for each hour the store is open.
    var wage: Double
    var morale = 60.0
    var hiredDay = 0
    /// The days and the half of the day this person works (Model/StoreHours.swift). Nil: every open day, all day.
    var schedule: StaffSchedule?
    /// The last day this person works: a quit with notice (`staffWeekEnd`). Nil: no notice given.
    var quitDay: Int?
    /// The days this person worked, and the personality. Nil: none yet, and the clerk of an older save.
    var daysWorked: Int?
    var tag: StaffTag?

    /// A long time in the job with good morale: no theft, and half the sick days.
    var isLoyal: Bool { (daysWorked ?? 0) >= Balance.loyalDays && morale >= Balance.loyalMorale }

    /// The old clerk: average traits and the old wage.
    static var standard: Employee {
        Employee(id: standardID, name: "Sam", role: .clerk, knowledge: 3, sales: 3, honesty: 3, reliability: 3,
                 wage: Balance.clerkWage / (Balance.storeClose - Balance.storeOpen))
    }
    private static let standardID = UUID()
}

extension Balance {
    static let staffMax = 4
    /// Each time this many days are worked, sales or knowledge gains 1, up to the top.
    static let staffGrowthDays = 28
    static let staffTraitMax = 5
    /// Loyal: this many worked days, and this morale. The sick chance of a loyal person.
    static let loyalDays = 84
    static let loyalMorale = 80.0
    static let loyalSickFactor = 0.5
    /// The effects of the personality tags.
    static let talkerLoyalty = 1.0
    static let talkerSales = 0.98
    static let hustlerSales = 1.03
    static let hustlerBadReview = 0.03
    static let staffCandidates = 3
    static let staffNames = ["Alex", "Jordan", "Priya", "Marcus", "Tess", "Diego", "Kim", "Owen", "Rosa", "Theo", "Maya", "Jamal",
                             "Erin", "Luis", "Nina", "Cole"]
    /// The wage of a candidate: from the base, plus a step for each trait point above 12. A manager costs more.
    static var staffWageBase: Double { 13.0 * HouseRules.value(.staffWages) }
    static var staffWageStep: Double { 0.6 * HouseRules.value(.staffWages) }
    static var staffWageMax: Double { 22.0 * HouseRules.value(.staffWages) }
    static var managerWageExtra: Double { 4.0 * HouseRules.value(.staffWages) }
    /// A raise is this much an hour, and it lifts morale.
    static var raiseStep: Double { 1.0 * HouseRules.value(.staffWages) }
    static let raiseMorale = 10.0
    /// Each sales point above 3 sells this much more often. Each knowledge point moves reviews.
    static let staffSalesStep = 0.03
    /// The chance each open day that a staff member does not come in: 1% for each reliability point under 5, more with low morale.
    static let staffAbsentStep = 0.01
    /// Staff theft: the chance each open day for each honesty point under 5, and the most taken from the register.
    static let staffTheftStep = 0.003
    static let staffTheftMax = 200.0
    /// Morale under this, and the chance each week to quit.
    static let quitMorale = 25.0
    static let quitChance = 0.15
    /// A clerk who quits gives this many days of notice, with this chance. Otherwise the clerk stops coming at once.
    static let quitNoticeDays = 14
    static let quitNoticeChance = 0.7
    /// The stock count (docs/39-store-shift.md, The stock count): its hours, and the days between two counts.
    static let stockCountHours = 2.0
    static let stockCountDays = 7
    static let managerEventPlayers = 1.1
}

@MainActor
extension GameStore {
    /// The staff. A store from an older save with the clerk on has the standard clerk.
    var staff: [Employee] {
        guard let s = data.cardStore else { return [] }
        if let list = s.business?.staff { return list }
        return s.clerk ? [.standard] : []
    }

    var hasManager: Bool { staff.contains { $0.role == .manager } }

    private func setStaff(_ list: [Employee]) {
        updateBusiness { $0.staff = list }
        guard var s = data.cardStore else { return }
        s.clerk = list.contains { $0.role != .runner }
        data.cardStore = s
    }

    /// This week's candidates. The same week always gives the same people.
    var candidates: [Employee] {
        let week = data.day / 7
        if let b = data.cardStore?.business, b.candidatesWeek == week, let list = b.candidates { return list }
        var r = SeededRandom(seed: UInt64(week + 1) &* 69_069 &+ 41)
        func trait() -> Int { [1, 2, 3, 3, 3, 4, 4, 5][r.int(0...7)] }
        return (0..<candidateCount).map { i in
            let role: StaffRole = i == 0 && r.double(0...1) < 0.5 ? .manager
                : i == Balance.staffCandidates - 1 && r.double(0...1) < Balance.runnerCandidateChance ? .runner : .clerk
            let k = max(role == .manager ? 3 : 1, trait())
            let traits = [k, trait(), trait(), trait()]
            var wage = Balance.staffWageBase + Double(traits.reduce(0, +) - 12) * Balance.staffWageStep + (role == .manager ? Balance.managerWageExtra : 0)
            wage = min(Balance.staffWageMax + (role == .manager ? Balance.managerWageExtra : 0), max(Balance.staffWageBase, (wage * 2).rounded() / 2))
            var e = Employee(name: Balance.staffNames[r.int(0...(Balance.staffNames.count - 1))], role: role, knowledge: traits[0],
                             sales: traits[1], honesty: traits[2], reliability: traits[3], wage: wage)
            e.tag = StaffTag.allCases[r.int(0...(StaffTag.allCases.count - 1))]
            return e
        }
    }

    func hire(_ candidate: Employee) {
        guard data.cardStore != nil, staff.count < staffLimit else { return }
        var e = candidate
        e.id = UUID()
        e.hiredDay = data.day
        let week = data.day / 7
        let rest = candidates.filter { $0.name != candidate.name || $0.role != candidate.role }
        updateBusiness { $0.candidates = rest; $0.candidatesWeek = week }
        setStaff(staff + [e])
        log("Hired \(e.name) as \(e.role.rawValue.lowercased()) at \(money(e.wage)) an hour.")
        save()
    }

    func fire(_ id: UUID) {
        guard let e = staff.first(where: { $0.id == id }) else { return }
        setStaff(staff.filter { $0.id != id })
        log("Let \(e.name) go.")
        save()
    }

    /// A talk with a staff member moves their morale (Model/SceneContexts.swift).
    func moveMorale(_ name: String, by amount: Double) {
        guard data.cardStore?.business?.staff != nil else { return }
        setStaff(staff.map { e in
            guard e.name == name else { return e }
            var x = e
            x.morale = min(100, max(0, x.morale + amount))
            return x
        })
    }

    func giveRaise(_ id: UUID) {
        setStaff(staff.map { e in
            guard e.id == id else { return e }
            var x = e
            x.wage += Balance.raiseStep
            x.morale = min(100, x.morale + Balance.raiseMorale)
            return x
        })
        data.chapters.raises += 1
        save()
    }

    /// The sales factor of the best salesperson on duty. 1 for the standard clerk.
    var staffSalesFactor: Double {
        let best = staff.filter { $0.role != .runner }.map(\.sales).max() ?? 3
        // The tags of the people on the floor today.
        let tags = floorStaffToday.reduce(1.0) { $0 * ($1.tag == .talker ? Balance.talkerSales : $1.tag == .hustler ? Balance.hustlerSales : 1) }
        return (1 + Double(best - 3) * Balance.staffSalesStep) * tags
    }

    /// The average card knowledge of the staff, or nil with no staff.
    var staffKnowledge: Double? {
        let list = staff.filter { $0.role != .runner }
        // An expert counts as 1 more. Only reviews read this number.
        return list.isEmpty ? nil : Double(list.reduce(0) { $0 + $1.knowledge + ($1.tag == .expert ? 1 : 0) }) / Double(list.count)
    }

    /// Today's wages: the staff at work, for their hours (Model/StoreHours.swift).
    var staffDailyWage: Double { staffWageToday }

    // MARK: - The day

    /// Who comes in today. Returns false when nobody does, and the lines for the report.
    func staffDay(storeName: String) -> (present: Bool, lines: [String]) {
        let list = staff
        guard !list.isEmpty else { return (false, []) }
        // The standard clerk of an older save has no sick days and no theft: the old numbers.
        guard data.cardStore?.business?.staff != nil else { return (true, []) }
        var lines: [String] = []
        // The sick calls came in the morning (`staffMorning`, Model/StoreHours.swift).
        let working = floorStaffToday
        let present = !working.isEmpty
        // Theft: a dishonest employee takes cash from the register, or an item from the shelf. A manager halves the chance.
        // Cameras catch both at once. A stolen item is hidden until the stock count (`stockTheft`).
        if present, let thief = working.randomElement(), !thief.isLoyal {
            var chance = Double(5 - thief.honesty) * Balance.staffTheftStep + (thief.morale < 30 ? 0.01 : 0)
            if hasManager, thief.role != .manager { chance /= 2 }
            let cameras = data.cardStore?.has(.cameras) == true
            var caught = false
            if Double.random(in: 0..<1) < chance {
                let taken = (Double.random(in: 20...Balance.staffTheftMax)).rounded()
                if cameras {
                    setStaff(staff.filter { $0.id != thief.id })
                    caught = true
                    lines.append("The cameras caught \(thief.name) taking \(money(taken)) from the register. You let them go, and got the money back.")
                } else {
                    bizLedger(-taken, .wages, "Register short · \(storeName)")
                    lines.append("The register at \(storeName) came up \(money(taken)) short. Someone on the staff took it.")
                }
            }
            if !caught, Double.random(in: 0..<1) < chance, let item = stockTheftTarget() {
                if cameras {
                    setStaff(staff.filter { $0.id != thief.id })
                    lines.append("The cameras caught \(thief.name) taking \(item.name) from the shelf. You let them go, and the item stayed.")
                } else {
                    markMissing(item.id)
                }
            }
        }
        return (present, lines)
    }

    /// The morale after this week's move, before the quit roll. Morale moves a quarter of the way toward a target that
    /// the wage and the hours set. The hub's morale alert uses it too.
    func weekEndMorale(_ e: Employee, openDays: Int, manager: Bool) -> Double {
        let fair = Balance.staffWageBase + Double(e.knowledge + e.sales + e.honesty + e.reliability - 12) * Balance.staffWageStep
        // The gap is in the money of the default wages, so the "Staff wages" house rule does not move morale.
        var target = 60 + (e.wage - fair) / HouseRules.value(.staffWages) * 6
        if openDays >= 7 { target -= 10 }
        if manager, e.role != .manager { target += 5 }
        return e.morale + (min(100, max(0, target)) - e.morale) * 0.25
    }

    /// Each week: morale moves toward a target that the wage and the hours set, and unhappy staff can quit.
    func staffWeekEnd(storeName: String, openDays: Int) -> [String] {
        var lines: [String] = []
        var list = staff
        guard !list.isEmpty else { return [] }
        // The standard clerk of an older save has no staff list. Writing one would turn on theft and sick days.
        guard data.cardStore?.business?.staff != nil else { return [] }
        let manager = hasManager
        for i in list.indices {
            list[i].morale = weekEndMorale(list[i], openDays: openDays, manager: manager)
        }
        // A clerk who gave notice does not quit again. Most quitters give notice, and work until their last day.
        let today = data.day
        let quitters = list.filter { $0.quitDay == nil && $0.morale < Balance.quitMorale && Double.random(in: 0..<1) < Balance.quitChance }
        for q in quitters {
            if Double.random(in: 0..<1) < Balance.quitNoticeChance, let i = list.firstIndex(where: { $0.id == q.id }) {
                list[i].quitDay = today + Balance.quitNoticeDays
                lines.append("\(q.name) gave notice at \(storeName). Morale was low. The last day is day \(today + Balance.quitNoticeDays + 1).")
            } else {
                list.removeAll { $0.id == q.id }
                lines.append("\(q.name) quit \(storeName) with no notice. Morale was low.")
            }
        }
        setStaff(list)
        // A talker brings people back.
        let talkers = list.filter { $0.tag == .talker && $0.role != .runner }.count
        if talkers > 0 { nudgeLoyalty(Balance.talkerLoyalty * Double(talkers)) }
        return lines
    }

    /// A paid day of work: each 28 of them, sales or knowledge grows by 1. The fair wage follows the traits
    /// (`weekEndMorale`), so the player gives a raise or loses morale.
    func staffWorkedDay() -> [String] {
        guard var list = data.cardStore?.business?.staff else { return [] }
        let on = Set(staffOnToday.map(\.id))
        var lines: [String] = []
        for i in list.indices where on.contains(list[i].id) {
            let days = (list[i].daysWorked ?? 0) + 1
            list[i].daysWorked = days
            if days == Balance.loyalDays, list[i].isLoyal { lines.append("\(list[i].name) is loyal to the store now: no theft, and fewer sick days.") }
            guard days % Balance.staffGrowthDays == 0 else { continue }
            let sales = list[i].sales < Balance.staffTraitMax, knowledge = list[i].knowledge < Balance.staffTraitMax
            guard sales || knowledge else { continue }
            if sales, !knowledge || Bool.random() {
                list[i].sales += 1
                lines.append("\(list[i].name) got better at sales: \(list[i].sales) of \(Balance.staffTraitMax). The fair wage is higher now.")
            } else {
                list[i].knowledge += 1
                lines.append("\(list[i].name) learned more about cards: \(list[i].knowledge) of \(Balance.staffTraitMax). The fair wage is higher now.")
            }
        }
        setStaff(list)
        return lines
    }

    /// One line about a real event of the day, in the voice of a person on the floor.
    func staffLine(sold: Int, customers: Int, receiptsBefore: Int) -> String? {
        guard data.cardStore?.business?.staff != nil, let e = floorStaffToday.randomElement() else { return nil }
        let best = receipts.dropFirst(receiptsBefore).max { $0.price < $1.price }
        guard sold > 0, let best else {
            return customers > 0 ? "\(e.name): \"\(customers) people came in, and nobody bought. A slow one.\"" : nil
        }
        let what = "\(best.name) for \(money(best.price))"
        return switch e.tag {
        case .talker: "\(e.name): \"I had a good chat with the buyer of the \(what).\""
        case .expert: "\(e.name): \"Someone asked good questions about the \(best.name). I knew the answers, and it sold for \(money(best.price)).\""
        case .hustler: "\(e.name): \"I closed the \(what). \(sold) sold in total.\""
        case .steady, nil: "\(e.name): \"\(customers) customers and \(sold) sold. The best one was the \(what).\""
        }
    }

    /// The end of a notice: a clerk who gave notice leaves after the last day.
    func staffNoticeEnd(storeName: String) -> [String] {
        guard data.cardStore?.business?.staff != nil else { return [] }
        let today = data.day
        let gone = staff.filter { ($0.quitDay ?? .max) <= today }
        guard !gone.isEmpty else { return [] }
        setStaff(staff.filter { e in !gone.contains { $0.id == e.id } })
        return gone.map { "\($0.name) left \(storeName). The notice ended." }
    }

    // MARK: - Stock theft and the count

    /// An item that a clerk can take: on the shelf, up to the theft limit, with no online listing, no hold, and not in
    /// the showcase.
    private func stockTheftTarget() -> (id: UUID, name: String)? {
        let held = heldItemIDs
        let stock = storeStock
        let cards = stock.cards.filter { !$0.inShowcase && $0.onlineListing == nil && !held.contains($0.id) && $0.realMarket <= Balance.staffTheftMax }
            .map { (id: $0.id, name: $0.print.name + ($0.grade.map { " " + $0.label } ?? "")) }
        let packs = stock.sealed.filter { $0.isLoosePack && !$0.inShowcase && $0.onlineListing == nil && !held.contains($0.id) && realMarket(of: $0) <= Balance.staffTheftMax }
            .map { (id: $0.id, name: $0.name) }
        return (cards + packs).randomElement()
    }

    private func markMissing(_ id: UUID) {
        let today = data.day
        for i in data.raw.indices where data.raw[i].id == id { data.raw[i].missingDay = today }
        for i in data.slabs.indices where data.slabs[i].id == id { data.slabs[i].missingDay = today }
        for i in data.sealed.indices where data.sealed[i].id == id { data.sealed[i].missingDay = today }
    }

    /// Takes the missing items out of the collection. Returns how many, and their market value.
    func removeMissingItems() -> (count: Int, value: Double) {
        let cards = (data.raw + data.slabs).filter(\.isMissing)
        let sealed = data.sealed.filter(\.isMissing)
        let ids = Set(cards.map(\.id) + sealed.map(\.id))
        guard !ids.isEmpty else { return (0, 0) }
        let value = cards.reduce(0) { $0 + $1.realMarket } + sealed.reduce(0) { $0 + realMarket(of: $1) }
        cancelHolds(ids)
        noteSponsorGiftsLost(ids)
        data.raw.removeAll { $0.isMissing }
        data.slabs.removeAll { $0.isMissing }
        data.sealed.removeAll { $0.isMissing }
        return (ids.count, value)
    }

    /// The stock count shows on a store that keeps a staff list. A store from an older save with its standard clerk has none.
    var stockCountVisible: Bool { data.cardStore?.business?.staff != nil }

    /// Why the player cannot count the stock now, or nil when they can.
    var stockCountBlock: String? {
        guard stockCountVisible else { return "No staff have worked here yet" }
        if let last = business.lastCountDay, data.day - last < Balance.stockCountDays {
            return "Counted on day \(last + 1). The next count is on day \(last + Balance.stockCountDays + 1)."
        }
        if slot(for: Balance.stockCountHours, at: .ownStore) == nil { return "There is no time left today." }
        return nil
    }

    /// The count: 2 hours at the store. It removes the missing items and books the loss. No cash moves, because the
    /// stock was paid for when the player bought it. The ledger entry records the loss for the Wallet.
    @discardableResult
    func countStock() -> String? {
        guard stockCountBlock == nil, let s = data.cardStore, spendHours(Balance.stockCountHours, at: .ownStore) else { return nil }
        let today = data.day
        let since = business.lastCountDay
        let gone = removeMissingItems()
        updateBusiness { $0.lastCountDay = today }
        let period = since.map { " since the count on day \($0 + 1)" } ?? ""
        let text: String
        if gone.count == 0 {
            text = "You counted the stock at \(s.name). Nothing is missing."
        } else {
            text = "You counted the stock at \(s.name). \(gone.count) item\(gone.count == 1 ? " is" : "s are") missing\(period), worth \(money(gone.value))."
            bizLedger(0, .businessCosts, "Stock shrink · \(gone.count) item\(gone.count == 1 ? "" : "s"), \(money(gone.value)) · \(s.name)")
        }
        log(text)
        save()
        return text
    }
}
