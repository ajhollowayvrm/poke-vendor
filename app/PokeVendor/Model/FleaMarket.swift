import Foundation

// The weekend flea market at the fairgrounds (docs/proposals/early-game.md, section 4). Every Saturday and Sunday
// morning. The player rents a table (booked the day before, or at the gate at 7 AM) or walks in for the parking fee.
// It runs on the meet session: a table with buyers and haggling, and a floor of sellers with old cards and bulk.

extension Balance {
    static let fleaOpen = 7.0
    static let fleaClose = 13.0
    static let fleaTableFee = 25.0
    static let fleaParking = 3.0
    /// The gate rents its last tables to the first sellers: a table at the gate needs an arrival by this hour.
    static let fleaGateCutoff = 7.5
    /// The mean number of people at the player's table in the whole morning: many casual buyers.
    static let fleaVisitors = 16.0
    static let fleaSellerShare = 0.25
    static let fleaRegularShare = 0.2
    /// The sellers on the floor: people clearing out old cards and bulk.
    static let fleaSellers = 3...6
    static let fleaApproach = 0.35
}

@MainActor
extension GameStore {
    /// Saturday and Sunday.
    func isFleaDay(_ day: Int) -> Bool { day % 7 >= 5 }

    var fleaToday: Bool { isFleaDay(data.day) }

    func fleaTableBooked(day: Int) -> Bool { data.fleaTables.contains(day) }

    /// Why the player cannot book a table for tomorrow, or nil.
    var fleaBookBlock: String? {
        let tomorrow = data.day + 1
        guard isFleaDay(tomorrow) else { return "The market runs on Saturday and Sunday" }
        if fleaTableBooked(day: tomorrow) { return "Your table is booked" }
        if !canAfford(Balance.fleaTableFee) { return "You need \(money(Balance.fleaTableFee))" }
        return nil
    }

    /// Books a table for tomorrow's market. The fee is paid now.
    @discardableResult
    func bookFleaTable() -> Bool {
        guard fleaBookBlock == nil else { return false }
        let tomorrow = data.day + 1
        addLedger(-Balance.fleaTableFee, .showFees, "Flea market table · \(GameCalendar.date(tomorrow).text)")
        data.fleaTables.append(tomorrow)
        log("Booked a table at tomorrow's flea market for \(money(Balance.fleaTableFee)).", cash: -Balance.fleaTableFee)
        save()
        return true
    }

    /// Why the player cannot go today with a table (`table`) or as a walk-in, or nil.
    func fleaBlock(table: Bool) -> String? {
        guard fleaToday else { return "The market runs on Saturday and Sunday" }
        if data.fleaVisits.contains(data.day) { return "Done for today" }
        if let block = eventBlock { return block }
        if let block = stormBlock() { return block }
        let arrive = arrivalHour(at: .fleaMarket)
        // A walk-in can come until 15 minutes before close. A table needs an hour for its setup.
        if arrive > Balance.fleaClose - (table ? 1 : Balance.lastEntryHours) {
            return data.hour < Balance.fleaClose ? "Closes at \(GameStore.clock(Balance.fleaClose)) before you get there" : "Over for today"
        }
        if worksToday, Balance.fleaOpen < Balance.workEnd, Balance.fleaClose > Balance.workStart { return "You work today" }
        if let block = storeShiftBlock(from: max(data.hour, Balance.fleaOpen), to: Balance.fleaClose) { return block }
        if table, !fleaTableBooked(day: data.day) {
            if max(arrive, Balance.fleaOpen) > Balance.fleaGateCutoff { return "The gate tables are gone. Book a day ahead." }
            if !canAfford(Balance.fleaTableFee) { return "You need \(money(Balance.fleaTableFee)) for a table" }
        }
        if !table, !canAfford(Balance.fleaParking) { return "You need \(money(Balance.fleaParking)) for parking" }
        return nil
    }

    /// Starts the market. With `table`, the player sells from a table: booked, or rented at the gate. Without it, the
    /// player walks in, pays for parking, and browses the sellers.
    func startFleaMarket(table: Bool) -> ShowSession? {
        guard fleaBlock(table: table) == nil else { return nil }
        haulTrip = table
        goTo(.fleaMarket, startingAt: max(arrivalHour(at: .fleaMarket), Balance.fleaOpen))
        haulTrip = false
        data.hour = max(data.hour, Balance.fleaOpen)
        if table, !fleaTableBooked(day: data.day) {
            addLedger(-Balance.fleaTableFee, .showFees, "Flea market table · at the gate")
            data.fleaTables.append(data.day)
        } else if !table {
            addLedger(-Balance.fleaParking, .showFees, "Flea market parking")
        }
        data.fleaVisits.append(data.day)
        seedContacts()
        let hours = "\(GameStore.clock(Balance.fleaOpen)) – \(GameStore.clock(Balance.fleaClose))"
        var venue = Venue(kind: .meet, name: "Flea market", detail: "The fairgrounds · \(hours) · \(table ? "your table" : "walking in")",
                          open: Balance.fleaOpen, close: Balance.fleaClose, hours: Balance.fleaClose - Balance.fleaOpen,
                          visitorsMean: table ? Balance.fleaVisitors : 0, sellerShare: Balance.fleaSellerShare,
                          regularShare: Balance.fleaRegularShare, hasFloor: true, hasTable: table, fakeSource: .garageSale,
                          crowd: .fleaMarket)
        venue.approachChance = Balance.fleaApproach
        venue.outdoor = true
        venue.hostSells = !table
        save()
        return ShowSession(venue: venue, store: self, vendors: fleaSellers(), regulars: [])
    }

    /// The sellers on the floor: people clearing out a garage, and a few collectors with binders.
    private func fleaSellers() -> [Vendor] {
        var used: Set<String> = []
        var out: [Vendor] = []
        for i in 0..<Int.random(in: Balance.fleaSellers) {
            let kind: VendorKind = i % 3 == 2 ? .collector : .garageSale
            var name = VendorKind.randomName(.collector)
            for _ in 0..<20 where used.contains(name) { name = VendorKind.randomName(.collector) }
            used.insert(name)
            let items = kind == .collector ? VendorFloor.stock(.collector)
                : VendorFloor.lot(kind: .garageSale, count: Int.random(in: 4...10), priceFactor: 1)
            out.append(Vendor(name: name, kind: kind, items: items))
        }
        return out
    }

    /// The calendar entry of a flea market day.
    func fleaEntry(day: Int) -> CalendarEntry? {
        guard isFleaDay(day) else { return nil }
        let hours = "\(GameStore.clock(Balance.fleaOpen)) – \(GameStore.clock(Balance.fleaClose))"
        return CalendarEntry(kind: .meet, title: "Flea market",
                             detail: "\(hours) · the fairgrounds · \(fleaTableBooked(day: day) ? "table booked" : "table \(money(Balance.fleaTableFee))")")
    }
}
