import SwiftUI

/// The spotter on the setup screen of a show: the choice for today, and the way to the filters (Model/Spotter.swift).
struct SpotterSetupBox: View {
    @Environment(GameStore.self) private var store
    let session: ShowSession
    let show: CardShow
    @State private var open = false

    var body: some View {
        let fee = Balance.spotterFee(show.size)
        VStack(alignment: .leading, spacing: 6) {
            Text("SPOTTER").font(.system(size: 11, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
            if session.spotterDone {
                Text(session.spotterReport == nil ? "No spotter today." : "Your spotter walked the floor already.").font(.subheadline)
            } else if store.spotterFullTime {
                Text("Your full-time spotter walks the floor when you start the day. No charge today.").font(.subheadline)
            } else {
                Toggle("Bring a spotter ·\u{00A0}\(money(fee))", isOn: Bindable(session).spotterToday)
                    .font(.subheadline)
                    .disabled(!session.spotterToday && !store.canAfford(fee))
                if !store.canAfford(fee) {
                    Text("You cannot pay the spotter \(money(fee)). No spotter comes today.").font(.caption).foregroundStyle(Theme.orange)
                } else if session.spotterCostsHelper {
                    Text("You cannot pay the spotter and the helper. The helper stays home.").font(.caption).foregroundStyle(Theme.orange)
                }
            }
            Button { open = true } label: { SpotterRow() }.buttonStyle(.plain)
        }
        .sheet(isPresented: $open) { SpotterSheet(size: show.size, passDone: session.spotterDone) }
    }
}

/// The filters in one line. It sits inside a button that opens `SpotterSheet`.
struct SpotterRow: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        ChevronRow(icon: "binoculars", title: "Spotter filters and full-time hire", detail: store.data.spotter.filters.brief)
            .padding(12)
            .tapTarget()
            .background(Theme.surface)
            .framed()
    }
}

/// The full-time hire and the filters of the spotter. The setup screen, the show screen, and the Upgrades screen open it.
struct SpotterSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    /// The size of the show, for the day fee. Nil: no show, so the text names both fees.
    var size: ShowSize?
    /// The spotter walked the floor today already, or the player started the day without one.
    var passDone = false

    var body: some View {
        NavigationStack {
            Form {
                hire
                price
                more
            }
            .navyForm()
            .navigationTitle("Spotter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }

    private var hire: some View {
        let dollars = SpotterFilters.dollars
        let day = size.map { "\(dollars(Balance.spotterFee($0))) a show day" }
            ?? "\(dollars(Balance.spotterFee)) a show day (\(dollars(Balance.spotterSmallFee)) at a small show)"
        return Section {
            Text("Your spotter walks the floor at the start of the show day and marks the vendors holding stock that matches your filters — price range, how far under market, what kinds of stock. \(day), or hire them full-time at \(dollars(Balance.spotterRetainer)) every \(Balance.spotterRetainerDays) days. The spotter only points — you still look, haggle, and buy yourself.")
                .font(.subheadline)
            if let next = store.data.spotter.nextBillDay {
                let date = GameCalendar.date(next).shortText
                let ending = store.data.spotter.ending
                LabeledContent("Full-time", value: ending ? "Ends \(date)" : "Next bill \(date)")
                Button(ending ? "Keep the spotter" : "Let the spotter go") { store.endSpotterRetainer(!ending) }
                Text(ending ? "The spotter works each show day before \(date). No more bills." : "If you let the spotter go, the paid days stay.")
                    .font(.caption).foregroundStyle(Theme.muted)
            } else {
                let short = !store.canAfford(Balance.spotterRetainer)
                Button("Hire full-time ·\u{00A0}\(money(Balance.spotterRetainer))") { store.hireSpotterFullTime() }
                    .disabledWhy(short ? "You need \(money(Balance.spotterRetainer))." : nil)
                Text("You choose the day hire on the setup screen of a show.").font(.caption).foregroundStyle(Theme.muted)
            }
        }
        .listRowBackground(Theme.surface)
    }

    private var price: some View {
        let f = store.data.spotter.filters
        return Section {
            stepper("At least \(f.under)% under market", value: f.under, in: Array(stride(from: Balance.spotterUnderRange.lowerBound, through: Balance.spotterUnderRange.upperBound, by: Balance.spotterUnderStep))) { f, v in f.under = v }
            stepper("Min price \(SpotterFilters.dollars(f.minPrice))", value: f.minPrice, in: Balance.spotterPriceSteps) { f, v in f.setMinPrice(v) }
            stepper("Max price \(f.maxPrice.map(SpotterFilters.dollars) ?? "no limit")", value: f.maxPrice ?? .infinity,
                    in: Balance.spotterPriceSteps.filter { $0 > 0 } + [.infinity]) { f, v in f.setMaxPrice(v.isFinite ? v : nil) }
            stepper(f.minSavings > 0 ? "At least \(SpotterFilters.dollars(f.minSavings)) under market" : "Dollars under market: off",
                    value: f.minSavings, in: Balance.spotterSavingsSteps) { f, v in f.minSavings = v }
        } header: {
            Text("Filters")
        } footer: {
            Text(passDone ? "Today's pass is over. A change starts at the next show day." : "The spotter uses the filters as they are when the show day starts. A later change starts at the next show day.")
        }
        .listRowBackground(Theme.surface)
    }

    private var more: some View {
        Section {
            DisclosureGroup("Kinds of stock") {
                toggle("Raw singles", \.raws, group: SpotterFilters.kinds)
                toggle("Slabs", \.slabs, group: SpotterFilters.kinds)
                toggle("Sealed", \.sealed, group: SpotterFilters.kinds)
                toggle("Mystery packs", \.mystery)
                note("One of raw singles, slabs, and sealed stays on. A mystery pack counts against its list price.")
            }
            DisclosureGroup("Eras") {
                toggle("Vintage", \.vintage, group: SpotterFilters.eras)
                toggle("Older", \.older, group: SpotterFilters.eras)
                toggle("Modern", \.modern, group: SpotterFilters.eras)
                note("One era stays on.")
            }
            DisclosureGroup("Worn cards and error prints") {
                toggle("Raw cards below Near Mint", \.worn)
                note("A worn card counts against the price of its condition.")
                toggle("Tag error prints", \.errors)
                if store.data.spotter.filters.errors { toggle("Tag errors even if they miss the price filters", \.errorsAnyPrice) }
            }
        }
        .listRowBackground(Theme.surface)
    }

    private func note(_ text: String) -> some View { Text(text).font(.caption).foregroundStyle(Theme.muted) }

    private func change(_ edit: (inout SpotterFilters) -> Void) {
        var f = store.data.spotter.filters
        edit(&f)
        store.setSpotterFilters(f)
    }

    private func toggle(_ title: String, _ key: WritableKeyPath<SpotterFilters, Bool>, group: [WritableKeyPath<SpotterFilters, Bool>]? = nil) -> some View {
        let f = store.data.spotter.filters
        let last = group.map { f[keyPath: key] && $0.filter { f[keyPath: $0] }.count == 1 } ?? false
        return Toggle(title, isOn: Binding(get: { store.data.spotter.filters[keyPath: key] }, set: { on in
            change { if let group { $0.set(key, on, in: group) } else { $0[keyPath: key] = on } }
        }))
        .font(.subheadline)
        .tint(Theme.cyan)
        .disabled(last)
    }

    /// A stepper over a list of values. A value between two steps moves to the next step on that side.
    private func stepper<V: Comparable>(_ title: String, value: V, in steps: [V], set: @escaping (inout SpotterFilters, V) -> Void) -> some View {
        let up = steps.first { $0 > value }
        let down = steps.last { $0 < value }
        return Stepper {
            Text(title).font(.subheadline.monospacedDigit())
        } onIncrement: {
            if let up { change { set(&$0, up) } }
        } onDecrement: {
            if let down { change { set(&$0, down) } }
        }
    }
}

/// The tag of a table that the spotter marked. The player sees it before the first look.
struct SpotterTag: View {
    let marks: [SpotterMark]

    var body: some View {
        if !marks.isEmpty {
            Label("Deal spotted ·\u{00A0}\(marks.count) ·\u{00A0}\(SpotterReport.best(marks))", systemImage: "binoculars.fill")
                .font(.caption2.weight(.bold))
                .foregroundStyle(Theme.orange)
        }
    }
}

/// The mark of one item, with the reason.
struct SpotterLine: View {
    let reason: String?

    var body: some View {
        if let reason {
            Label(reason, systemImage: "binoculars.fill").font(.caption.weight(.semibold)).foregroundStyle(Theme.orange)
        }
    }
}
