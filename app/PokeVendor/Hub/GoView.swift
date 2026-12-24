import SwiftUI

/// Go (docs/proposals/travel.md, Go): where the player can go now, from where they are. A tap goes there at once and
/// opens the place. When the visit ends away from home, this screen comes back, so the player picks the next stop.
/// Work is one of the places on a workday. It replaced the day plan on 2026-12-02.
struct GoView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @State private var message: String?
    @State private var meetChoice: MeetKind?
    @State private var fleaChoice = false
    @State private var haul: CampHaul?

    var body: some View {
        let here = store.location
        let hour = store.data.hour
        ScrollView {
            VStack(spacing: 12) {
                header(here, hour: hour)
                // How the player travels, with its state. The Getting around screen has the car, the bus, and the other vehicles.
                ZoomLink(to: .car) {
                    ChevronRow(icon: "figure.walk.motion", title: "Getting around", detail: store.gettingAroundLine,
                               accent: store.car != nil && !store.carUsable)
                        .padding(12)
                }
                .buttonStyle(RowPressStyle())
                .background(Theme.surface)
                .framed()
                if let message { Banner(text: message, color: Theme.cyan, icon: "info.circle") }
                if let run = store.data.activeStoreRun, run.index < run.stops.count {
                    ZoomButton(action: { nav.storeRun = StoreRunSession() }) {
                        ChevronRow(icon: "cart", title: "Back to \(run.stops[run.index].rawValue)", detail: "You are in the store", accent: true)
                    }
                    .buttonStyle(RowPressStyle())
                }
                VStack(spacing: 0) {
                    workRow(hour: hour)
                    if here != .home {
                        placeRow(.home, icon: "house", title: "Go home", detail: "End the trip", block: nil) {
                            if store.inStore {
                                // In a store, the trip home leaves it first.
                                store.endStoreTripHome()
                                message = nil
                            } else {
                                message = store.travel(to: .home) == nil ? (store.departureBlock(to: .home) ?? "You cannot go now.") : nil
                            }
                        }
                    }
                    eventRows
                }
                .background(Theme.surface)
                .framed()
                Text("STORES").font(.system(size: 11, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                StoreTripPicker(header: false)
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Go")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $haul) { CampView(haul: $0).presentationDetents([.medium, .large]) }
        .confirmationDialog(meetChoice?.label ?? "",
                            isPresented: Binding(get: { meetChoice != nil }, set: { if !$0 { meetChoice = nil } }),
                            titleVisibility: .visible, presenting: meetChoice) { kind in
            if !kind.browseOnly { Button("Set up a spot and deal · by car or rideshare") { goToMeet(kind, browse: false) } }
            Button("Just browse") { goToMeet(kind, browse: true) }
            Button("Cancel") {}
        } message: { _ in
            Text("Just browse: no spot. Pack a bag, look through other people's binders, and buy or trade. Nothing of yours is for sale.")
        }
        .confirmationDialog("Flea market", isPresented: $fleaChoice, titleVisibility: .visible) {
            if store.fleaBlock(table: true) == nil {
                Button((store.fleaTableBooked(day: store.day) ? "Sell at your table" : "Rent a table at the gate ·\u{00A0}\(money(Balance.fleaTableFee))") + " · by car or rideshare") { goToFlea(table: true) }
            }
            if store.fleaBlock(table: false) == nil {
                Button("Walk in and browse ·\u{00A0}\(money(Balance.fleaParking)) parking") { goToFlea(table: false) }
            }
            Button("Cancel") {}
        }
    }

    private func header(_ here: Place, hour: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(here == .home ? "At home" : "At \(store.placeName(here))") ·\u{00A0}\(GameStore.clock(hour))").font(.headline)
            Text(store.trafficLine)
                .font(.caption).foregroundStyle(Theme.muted)
            Label(store.forecastLine, systemImage: store.weatherToday.icon).font(.caption).foregroundStyle(Theme.muted)
            Text("Pick where to go now. When you leave there, you pick the next place.").font(.caption).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Work, on a workday before 5 PM. The trip leaves in time for 9 AM, or now when it is already late.
    @ViewBuilder private func workRow(hour: Double) -> some View {
        if let job = store.job, store.worksToday, hour < Balance.workEnd {
            let atWork = store.location == .job
            let d = store.drive(from: store.location, to: .job, hour: max(hour, Balance.workStart - 1), knowsEvents: store.hasUpgrade(.routePlanner))
            let arrive = max(hour, Balance.workStart - d.hours) + d.hours
            let late = max(0, arrive - Balance.workStart)
            placeRow(.job, icon: "briefcase", title: "Go to work",
                     detail: "\(job.title) ·\u{00A0}9 AM – 5 PM" + (late >= 1.0 / 60 ? " ·\u{00A0}\(Int((late * 60).rounded()))m late, unpaid" : atWork ? "" : " ·\u{00A0}on time"),
                     block: store.workBlock, accent: true, arrive: arrive) {
                message = store.goToWork() ? "You worked until 5 PM. You are at work now." : "There is no shift to go to."
            }
        }
    }

    /// Today's places: the card show, sales, meets, the flea market, meetups, and restocks.
    @ViewBuilder private var eventRows: some View {
        if let show = store.showToday {
            let waiting = store.activeEvent?.show?.id == show.id
            placeRow(.show(show.size), icon: "tablecells", title: store.showTodayTitle(show),
                     detail: store.showTodayDetail(show),
                     block: waiting || store.canGoToShowToday ? nil : "Done for today", hauler: show.booked) {
                if let event = store.activeEvent, event.show?.id == show.id {
                    nav.encounter = EncounterSession(session: event)
                } else if let started = store.startShowDay() {
                    nav.showDay = ShowDaySession(show: started, store: store)
                }
            }
        }
        ForEach(store.salesToday) { sale in
            placeRow(.sale(sale.id), icon: sale.kind == .garage ? "house" : "house.and.flag", title: sale.name,
                     detail: store.saleTodayDetail(sale), block: store.saleBlock(sale),
                     visitHours: store.saleHours(sale)) {
                if let session = store.startSale(sale) { nav.encounter = EncounterSession(session: session) }
            }
        }
        ForEach(store.meetsToday, id: \.self) { kind in
            placeRow(.meet(kind), icon: kind.icon, title: store.meetTodayTitle(kind),
                     detail: store.meetTodayDetail(kind), block: store.meetBlock(kind)) {
                if kind == .cardAuction { if store.startLiveAuction() { nav.auction = AuctionCover() } } else { meetChoice = kind }
            }
        }
        if store.vehicle(.motorcycle) != nil, store.data.life.licensed != true {
            placeRow(.dmv, icon: "checkmark.seal", title: "DMV: motorcycle test",
                     detail: "\(GameStore.clock(Balance.dmvOpen)) – \(GameStore.clock(Balance.dmvClose)) ·\u{00A0}\(formatHours(Balance.motoLicenseHours)) ·\u{00A0}\(money(Balance.motoLicenseFee))",
                     block: store.licenseBlock, visitHours: Balance.motoLicenseHours) {
                message = store.takeLicenseTest() ? "You passed the test. You can ride a motorcycle now." : (store.licenseBlock ?? "You cannot take the test now.")
            }
        }
        if store.fleaToday {
            let block = store.fleaBlock(table: true) != nil && store.fleaBlock(table: false) != nil ? store.fleaBlock(table: false) : nil
            placeRow(.fleaMarket, icon: "tent", title: store.fleaTodayTitle,
                     detail: "\(GameStore.clock(Balance.fleaOpen)) – \(GameStore.clock(Balance.fleaClose))", block: block) { fleaChoice = true }
        }
        ForEach(store.meetupsToday) { m in
            let fits = store.slot(for: Balance.facebookPickupHours, at: .meetup(m.id)) != nil
            placeRow(.meetup(m.id), icon: m.isPickup ? "shippingbox" : "figure.wave",
                     title: m.isPickup ? "Pick up \(m.name)" : "Meet \(m.who) for the \(m.name)",
                     detail: m.isPickup ? "Paid ·\u{00A0}15m there" : "\(money(m.price)) cash ·\u{00A0}15m there", block: fits ? nil : "No time left today",
                     visitHours: Balance.facebookPickupHours) {
                message = store.doMeetup(m.id)
            }
        }
        ForEach(store.restocksNow) { restock in
            placeRow(.store(restock.store), icon: "cart.badge.clock", title: "Camp the \(restock.store.rawValue) restock",
                     detail: store.restockTodayDetail(), block: store.campBlock(restock.store)) {
                if let result = store.camp(restock.store) { haul = result }
            }
        }
        ForEach(store.machineRestocksNow) { restock in
            placeRow(.machine(restock.machine), icon: "square.grid.3x3", title: "Wait at the \(restock.machine.rawValue.lowercased())",
                     detail: store.machineRestockTodayDetail(restock), block: store.machineCampBlock(restock)) {
                if let result = store.campMachine(restock) { haul = result }
            }
        }
    }

    /// One place: the title and detail, and the trip from here now, or why the player cannot go.
    /// `arrive`: the arrival when the trip does not leave now. Work leaves in time for 9 AM.
    /// `visitHours`: a visit that `slot(for:at:)` places. A visit that runs into the work shift moves after it, and the
    /// trip starts at the job.
    private func placeRow(_ place: Place, icon: String, title: String, detail: String, block: String?, accent: Bool = false,
                          arrive: Double? = nil, visitHours: Double? = nil, hauler: Bool = false, action: @escaping () -> Void) -> some View {
        let here = store.location == place
        let now = store.data.hour
        let afterWork = visitHours.flatMap { store.slot(for: $0, at: place) }.map { $0 >= Balance.workEnd && now < Balance.workEnd } ?? false
        let d = afterWork ? store.drive(from: .job, to: place, hour: Balance.workEnd, knowsEvents: store.hasUpgrade(.routePlanner), hauler: hauler)
                          : store.drive(from: store.location, to: place, hour: now, knowsEvents: store.hasUpgrade(.routePlanner), hauler: hauler)
        let arrive = afterWork ? Balance.workEnd + d.hours : arrive
        let detail = afterWork ? detail + " ·\u{00A0}after work" : detail
        return ZoomButton(action: action) {
            AdaptiveRow(alignment: .center, spacing: 10) {
                Image(systemName: icon).foregroundStyle(block == nil ? Theme.cyan : Theme.muted).iconColumn(24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(accent ? .semibold : .medium))
                    Text(block ?? detail).font(.caption).foregroundStyle(block == nil ? Theme.muted : Theme.orange)
                    if !here { Text(d.modeLine).font(.caption2).foregroundStyle(Theme.muted) }
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(here ? "You are here" : "\(formatHours(d.hours)) ·\u{00A0}\(money(d.cost))").font(.caption.monospacedDigit())
                        .foregroundStyle(block == nil ? Theme.cyan : Theme.muted)
                    if !here {
                        Text("arrive \(GameStore.clock(arrive ?? store.data.hour + d.hours))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                }
            }
            .padding(12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(block != nil)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    private func goToFlea(table: Bool) {
        fleaChoice = false
        if let session = store.startFleaMarket(table: table) { nav.encounter = EncounterSession(session: session) }
    }

    private func goToMeet(_ kind: MeetKind, browse: Bool) {
        meetChoice = nil
        if let session = store.startMeet(kind, browse: browse) { nav.encounter = EncounterSession(session: session) }
    }
}

@MainActor
extension GameStore {
    /// Why the player cannot go to work now: an open visit or a live stream waits. Nil: they can.
    var workBlock: String? { activeEvent != nil || activeStream != nil ? "Finish your visit first" : nil }

    /// Goes to work now: the trip, and the shift until 5 PM (`runWorkShift`). Returns false with no shift to go to.
    @discardableResult
    func goToWork() -> Bool {
        guard worksToday, data.hour < Balance.workEnd, workBlock == nil else { return false }
        // In a store, the trip to work leaves it first.
        if inStore {
            endStoreTripToWork()
            return location == .job
        }
        runWorkShift()
        return location == .job
    }
}

/// One wording for the events of today. The hub Today box and the Go screen both read these (docs/69-ui-audit.md, phase 6).
/// `tag` is the drive note, for example " · 12 min by car". The hub puts it in the line, and Go shows the trip beside it.
@MainActor
extension GameStore {
    func showTodayTitle(_ show: CardShow) -> String { "Card show today: \(show.name)" }

    func showTodayDetail(_ show: CardShow, tag: String = "") -> String {
        // A vendor who saves something for the player at this show (AJ, 2026-12-15).
        let saved = data.saved.filter { $0.showID == show.id && $0.accepted }
        return (show.booked ? "Your table is booked" : "Walk in for \(money(show.size.entryFee))") + tag
            + (saved.isEmpty ? "" : " ·\u{00A0}\(saved.count == 1 ? saved[0].name : "\(saved.count) items") saved for you")
            + " ·\u{00A0}takes the rest of the day"
    }

    func meetTodayTitle(_ kind: MeetKind) -> String {
        meetShop(kind, day: day).map { "\(kind.label) at \($0.rawValue)" } ?? "\(kind.label) today"
    }

    func meetTodayDetail(_ kind: MeetKind, tag: String = "") -> String {
        let what = switch kind {
        case .tradeInNight: "the weekend's trade-ins at lower prices"
        case .cardAuction: "live lots, and you can sell 3 items"
        default: kind.crowd.short
        }
        return "\(kind.hoursText) ·\u{00A0}\(kind.place)\(tag) ·\u{00A0}\(what)"
    }

    var fleaTodayTitle: String { "Flea market this morning" }

    func saleTodayDetail(_ sale: PostedSale, tag: String = "") -> String {
        "\(sale.hoursText)\(tag) ·\u{00A0}\(formatHours(saleHours(sale))) there ·\u{00A0}\(rivalText(sale) ?? "early gets the best")"
    }

    func restockTodayDetail(tag: String = "") -> String {
        "Doors at \(Self.clock(Balance.campStart))\(tag) ·\u{00A0}\(formatHours(Balance.campHours)) ·\u{00A0}product at MSRP if you get in"
    }

    func machineRestockTodayDetail(_ restock: MachineRestock, tag: String = "") -> String {
        "About \(Self.clock(restock.hour))\(tag) ·\u{00A0}\(formatHours(Balance.machineCampHours)) ·\u{00A0}limit \(Balance.machineLimit) of each"
    }

    /// The traffic and travel line. Go and Buy, Local show it.
    var trafficLine: String { "Traffic \(trafficWord(day: day)) ·\u{00A0}\(travelStatus(gallon: true))" }
}
