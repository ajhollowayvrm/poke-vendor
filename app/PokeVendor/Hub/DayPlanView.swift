import SwiftUI

/// The day plan (docs/proposals/travel.md, section 5): the stops the player wants today, with the predicted drives,
/// arrivals, waits, and leave times. "Go" starts the next stop. The real day can run late, and the plan follows it.
struct DayPlanView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @State private var adding = false
    @State private var message: String?
    @State private var haul: CampHaul?

    var body: some View {
        let rows = store.planRows
        let stops = store.planStopsLeft
        ScrollView {
            VStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Now \(GameStore.clock(store.data.hour)) · \(store.location == .home ? "home" : "at \(store.placeName(store.location))")")
                        .font(.subheadline.weight(.semibold))
                    Text("Traffic today: \(store.trafficWord(day: store.day)) · gas \(money(store.gasPrice(day: store.day))) a gallon")
                        .font(.caption.monospaced()).foregroundStyle(Theme.muted)
                    if store.hasUpgrade(.routePlanner) {
                        if let e = store.trafficEvent(day: store.day) {
                            Text("Traffic app: \(e.title), \(GameStore.clock(e.from)) – \(GameStore.clock(e.to)). The times include it.")
                                .font(.caption).foregroundStyle(Theme.orange)
                        } else {
                            Text("Traffic app: no accidents or roadwork today.").font(.caption).foregroundStyle(Theme.cyan)
                        }
                    } else {
                        Text("The times use the usual traffic. An accident or roadwork can make a drive longer. The Traffic app shows them.")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if let message { Banner(text: message, color: Theme.orange) }

                if stops.isEmpty {
                    Text("Add the places you want to go today. The plan shows when you get to each one.")
                        .font(.subheadline).foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                VStack(spacing: 0) {
                    ForEach(rows) { row in
                        rowView(row, isNext: row.id == stops.first?.id, stops: stops)
                    }
                }
                .background(Theme.surface)
                .framed()

                if let last = rows.last {
                    let cost = rows.reduce(0) { $0 + ($1.drive?.cost ?? 0) }
                    Text("\(store.carUsable ? "Gas" : "Fares") for the day: about \(money(cost)). Home at \(GameStore.clock(last.kind == .home ? last.arrive : last.leaveAfter)).")
                        .font(.caption.monospaced()).foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Button { adding = true } label: {
                    Label("Add a stop", systemImage: "plus").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Day plan")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $adding) { addSheet }
        .sheet(item: $haul) { haul in
            CampView(haul: haul).presentationDetents([.medium, .large])
        }
    }

    @ViewBuilder
    private func rowView(_ row: PlanRow, isNext: Bool, stops: [PlanStop]) -> some View {
        let stop = stops.first { $0.id == row.id }
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Image(systemName: row.kind == .work ? "briefcase" : row.kind == .home ? "house" : "mappin")
                    .foregroundStyle(isNext ? Theme.cyan : Theme.muted)
                Text(row.title).font(.subheadline.weight(.medium)).foregroundStyle(isNext ? Theme.cyan : Theme.text)
                Spacer()
                Text("arrive \(GameStore.clock(row.arrive))").font(.caption.monospaced()).foregroundStyle(Theme.muted)
            }
            if let d = row.drive, d.minutes > 0 {
                Text("Leave \(GameStore.clock(row.leave)) · \(formatHours(d.hours)) \(d.mode == .bus ? "bus" : d.mode == .rideshare ? "ride" : "drive") · \(d.miles) mi · \(money(d.cost))"
                     + (d.event.map { " · \($0.title) +\(Int($0.delay))m" } ?? ""))
                    .font(.caption.monospaced()).foregroundStyle(Theme.muted)
            }
            if row.kind == .stop, row.stay + row.wait > 0 {
                Text((row.wait > 0 ? "Wait \(formatHours(row.wait)) · " : "") + "about \(formatHours(row.stay)) there · leave \(GameStore.clock(row.leaveAfter))")
                    .font(.caption.monospaced()).foregroundStyle(Theme.muted)
            }
            ForEach(row.notes, id: \.self) { Text($0).font(.caption).foregroundStyle(Theme.cyan) }
            ForEach(row.warnings, id: \.self) { Text($0).font(.caption).foregroundStyle(Theme.orange) }
            if let stop {
                HStack(spacing: 8) {
                    if isNext {
                        Button("Go") { go(stop) }.primaryButton().controlSize(.small)
                    }
                    if case .store(let s) = stop.place, s.isChain {
                        Toggle("Wait for the vendor", isOn: Binding(
                            get: { stop.waitForVendor },
                            set: { on in store.updatePlan { p in
                                if let i = p.stops.firstIndex(where: { $0.id == stop.id }) { p.stops[i].waitForVendor = on }
                            } }))
                            .font(.caption).fixedSize()
                    }
                    Spacer()
                    Button { move(stop, by: -1) } label: { Image(systemName: "arrow.up") }
                        .disabled(stops.first?.id == stop.id)
                    Button { move(stop, by: 1) } label: { Image(systemName: "arrow.down") }
                        .disabled(stops.last?.id == stop.id)
                    Button(role: .destructive) {
                        store.updatePlan { p in p.stops.removeAll { $0.id == stop.id } }
                    } label: { Image(systemName: "trash") }
                }
                .buttonStyle(.borderless)
                .controlSize(.small)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    /// Moves a stop up or down among the stops left. The done stops keep their places.
    private func move(_ stop: PlanStop, by step: Int) {
        let left = store.planStopsLeft
        guard let k = left.firstIndex(of: stop), left.indices.contains(k + step) else { return }
        let other = left[k + step]
        store.updatePlan { p in
            guard let a = p.stops.firstIndex(where: { $0.id == stop.id }), let b = p.stops.firstIndex(where: { $0.id == other.id }) else { return }
            p.stops.swapAt(a, b)
        }
    }

    /// Starts the next stop: the drive, then the visit at that place.
    private func go(_ stop: PlanStop) {
        message = nil
        switch stop.place {
        case .store(let s):
            if store.data.activeStoreRun != nil {
                nav.storeRun = StoreRunSession()
            } else if store.startStoreTrip(to: s) {
                nav.storeRun = StoreRunSession()
            } else {
                message = store.departureBlock(to: stop.place) ?? "You cannot go now."
            }
        case .home:
            if store.travel(to: .home) == nil { message = store.departureBlock(to: .home) ?? "You cannot go now." }
        case .show:
            if store.canGoToShowToday, let started = store.startShowDay() {
                nav.showDay = ShowDaySession(show: started, store: store)
            } else { message = "You cannot go to the show now." }
        case .sale(let id):
            if let sale = store.salesToday.first(where: { $0.id == id }) {
                if let session = store.startSale(sale) { nav.encounter = EncounterSession(session: session) }
                else { message = store.saleBlock(sale) ?? "You cannot go now." }
            }
        case .meet(let kind):
            if let session = store.startMeet(kind) { nav.encounter = EncounterSession(session: session) }
            else { message = store.meetBlock(kind) ?? "You cannot go now." }
        case .fleaMarket:
            // A booked table sells. With no booking, the player walks in.
            let table = store.fleaTableBooked(day: store.day)
            if let session = store.startFleaMarket(table: table) { nav.encounter = EncounterSession(session: session) }
            else { message = store.fleaBlock(table: table) ?? "You cannot go now." }
        case .meetup(let id):
            message = store.doMeetup(id)
        case .machine(let m):
            if let r = store.machineRestocksNow.first(where: { $0.machine == m }) {
                if let result = store.campMachine(r) { haul = result } else { message = store.machineCampBlock(r) ?? "You cannot go now." }
            }
        case .ownStore:
            if let session = store.startCounter() { nav.encounter = EncounterSession(session: session) }
            else { message = store.counterBlock ?? "You cannot go now." }
        case .storage:
            nav.path.append(.storage)
        case .vending:
            nav.path.append(.vending)
        default:
            break
        }
    }

    /// The places the plan can add, nearest to the last planned stop first.
    private var addSheet: some View {
        let from = store.planStopsLeft.last?.place ?? store.location
        let places = store.plannablePlaces.filter { $0 != from }.sorted {
            store.drive(from: from, to: $0, hour: store.data.hour, knowsEvents: false).minutes
                < store.drive(from: from, to: $1, hour: store.data.hour, knowsEvents: false).minutes
        }
        return NavigationStack {
            List(places, id: \.self) { place in
                Button {
                    store.addPlanStop(place)
                    adding = false
                } label: {
                    HStack {
                        Text(store.planTitle(place))
                        Spacer()
                        Text(formatHours(store.drive(from: from, to: place, hour: store.data.hour, knowsEvents: false).hours))
                            .font(.caption.monospaced()).foregroundStyle(Theme.muted)
                    }
                }
            }
            .navigationTitle("Add a stop")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { adding = false } } }
        }
        .presentationDetents([.medium, .large])
    }
}
