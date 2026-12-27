import Foundation

// The Home screen's Today list holds only what is left to do. A row leaves when its event is done, or when its time
// has passed. These are read-only views of the save: the list removes nothing, and End Day keeps its own rules. The
// calendar and the Activity log keep the record.

@MainActor
extension GameStore {
    /// The clock has passed the last hour at which the player can arrive. Before the shift starts, the player can still
    /// call in sick, so the shift alone does not make an event missed. During a visit the clock is in the middle of an
    /// event, so nothing counts as missed until the player leaves.
    private func missedToday(_ place: Place, lastArrival: Double, earliest: Double = 0) -> Bool {
        guard eventBlock == nil else { return false }
        let shiftCanDrop = worksToday && data.hour < Balance.workStart
        let arrive = shiftCanDrop ? data.hour + drive(from: location, to: place, hour: data.hour).hours : arrivalHour(at: place)
        return max(arrive, earliest) > lastArrival
    }

    // MARK: - What is done or missed

    /// The work row has nothing left after the shift ends, or on a work day with no shift (sick, time off, skipped).
    var workRowResolved: Bool { isWorkDay && (!worksToday || data.hour >= Balance.workEnd) }

    /// The counter stays while the owner's shift waits, because End Day needs the counter or a lock-up.
    var counterResolved: Bool {
        guard waitingCounter == nil, !storeShiftPending else { return false }
        return data.cardStore?.counterDay == data.day || lockedUpToday
            || missedToday(.ownStore, lastArrival: storeCloseHour - 0.5, earliest: storeOpenHour)
    }

    private func showResolved(_ show: CardShow) -> Bool {
        guard activeEvent?.show?.id != show.id else { return false }
        // `canGoToShowToday` needs an arrival before the last hour, so an arrival at that hour is already late.
        return show.attended.contains(data.day - show.startDay)
            || missedToday(.show(show.size), lastArrival: show.size.close - 1.001)
    }

    private func meetMissed(_ kind: MeetKind) -> Bool { missedToday(.meet(kind), lastArrival: kind.close - 1) }

    private func saleMissed(_ sale: PostedSale) -> Bool {
        missedToday(.sale(sale.id), lastArrival: min(sale.kind.close - Balance.lastEntryHours, Balance.lateNightLimit - saleHours(sale)))
    }

    private var fleaMissed: Bool {
        missedToday(.fleaMarket, lastArrival: Balance.fleaClose - Balance.lastEntryHours, earliest: Balance.fleaOpen)
    }

    private func campMissed(_ store: LocalStore) -> Bool {
        missedToday(.store(store), lastArrival: Balance.campStart + 3, earliest: Balance.campStart)
    }

    private func machineMissed(_ r: MachineRestock) -> Bool {
        missedToday(.machine(r.machine), lastArrival: min(r.hour + 2, Balance.lateNightLimit - Balance.machineCampHours),
                    earliest: r.hour - 1)
    }

    private func vendorMissed(_ store: LocalStore) -> Bool {
        missedToday(.store(store), lastArrival: Balance.chainClose - Balance.lastEntryHours)
    }

    // MARK: - What is left

    var openShowToday: CardShow? { showToday.flatMap { showResolved($0) ? nil : $0 } }
    var openMeetsToday: [MeetKind] { meetsToday.filter { !attendedMeet($0) && !meetMissed($0) } }
    var openSalesToday: [PostedSale] { salesToday.filter { !$0.visited.contains(data.day) && !saleMissed($0) } }
    var fleaRowOpen: Bool { fleaToday && !data.fleaVisits.contains(data.day) && !fleaMissed }
    var openMeetupsToday: [Meetup] {
        meetupsToday.filter { !missedToday(.meetup($0.id), lastArrival: Balance.lateNightLimit - Balance.facebookPickupHours) }
    }
    var openRestocksNow: [Restock] { restocksNow.filter { !campedToday($0.store) && !campMissed($0.store) } }
    var openMachineRestocksNow: [MachineRestock] {
        machineRestocksNow.filter { !data.campedDays.contains($0.id) && !machineMissed($0) }
    }
    private var vendorDayStores: [LocalStore] { alertedStores.filter { vendorSlot($0).weekday == weekday } }
    /// Vendor stock from an alert is done after a visit that came after the vendor.
    var openVendorStores: [LocalStore] {
        vendorDayStores.filter { data.retail.vendorSeenDay[$0.rawValue] != data.day && !vendorMissed($0) }
    }

    /// Today's calendar entries that have no row of their own on Home: store events, payday, time off, and the rest. The
    /// rows cover the job, shows, meets, sales, restocks, meetups, the store's hours, and streams (an alert).
    var openCalendarInfo: [CalendarEntry] {
        let shopName = cardStore?.name
        let covered: Set<CalendarEntry.Kind> = [.work, .show, .meet, .league, .sale, .restock, .meetup, .stream]
        return calendarEntries(day: day).filter { e in
            if covered.contains(e.kind) || (e.kind == .store && e.title == shopName) || (e.kind == .timeOff && job != nil) {
                return false
            }
            // End Day into the 1st charges the rent, so on the 1st it is already paid.
            if e.kind == .rent { return false }
            if e.kind == .store, e.title == "Appointment", !appointmentDue { return false }
            if e.kind == .store, e.title == "Event hall", data.hour >= storeCloseHour { return false }
            return true
        }
    }

    // MARK: - The record of a missed event

    /// Writes one Activity line for each event of today that passed without the player, so it stays findable after its
    /// row leaves. A second call on the same day writes nothing new.
    func recordMissedToday() {
        guard data.gameOver == nil, eventBlock == nil else { return }
        var missed: [String] = []
        if let show = showToday, !show.attended.contains(data.day - show.startDay), showResolved(show) { missed.append(show.name) }
        missed += meetsToday.filter { meetUnlocked($0) && !attendedMeet($0) && meetMissed($0) }.map(\.label)
        missed += salesToday.filter { !$0.visited.contains(data.day) && saleMissed($0) }.map(\.name)
        if fleaToday, !data.fleaVisits.contains(data.day), fleaMissed { missed.append("Flea market") }
        missed += restocksNow.filter { !campedToday($0.store) && campMissed($0.store) }.map { "\($0.store.rawValue) restock" }
        missed += machineRestocksNow.filter { !data.campedDays.contains($0.id) && machineMissed($0) }
            .map { "\($0.machine.rawValue) restock" }
        let today = data.day
        let written = Set(data.activity.lazy.filter { $0.day == today }.map(\.text))
        let lines = missed.map { "Missed: \($0)." }.filter { !written.contains($0) }
        guard !lines.isEmpty else { return }
        for line in lines { log(line) }
        save()
    }
}
