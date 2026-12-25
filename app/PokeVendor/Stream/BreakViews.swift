import SwiftUI

// The host side of breaks (docs/85-breaks.md): the list, the create screen, and one break before its rip.

/// "110% of fair share", in green at or under fair share, orange above it, red when the slot is stalled.
struct FairShareText: View {
    let ratio: Double

    var body: some View {
        Text("\(Int((ratio * 100).rounded()))% of fair")
            .font(.caption.monospacedDigit())
            .foregroundStyle(ratio <= 1.005 ? Theme.green : ratio >= Balance.breakStallRatio ? .red : Theme.orange)
    }
}

/// The result of a break that the player ran: the stream summary and the past breaks use it.
struct BreakSummaryBox: View {
    let item: String
    let summary: BreakSummary

    var body: some View {
        DetailBox(title: "Break ·\u{00A0}\(item)") {
            if summary.resealed {
                Text("The product was resealed, live on camera. Whatnot refunded every buyer.").font(.caption).foregroundStyle(Theme.orange)
            }
            HStack(spacing: 0) {
                StatCell(label: "Slots sold", value: "\(summary.sold) / \(summary.total)")
                StatCell(label: "Gross", value: money(summary.gross), color: Theme.green)
                StatCell(label: "Fees", value: money(summary.fees))
                StatCell(label: "Followers", value: "+\(summary.followers)")
            }
            if let best = summary.best { row("Best slot", best) }
            if let worst = summary.worst, summary.sold > 1 { row("Worst slot", worst) }
            if summary.sold > 0 {
                Text("Skunked: \(summary.skunked.count)\(summary.skunked.isEmpty ? "" : " — " + summary.skunked.joined(separator: ", "))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(summary.skunked.isEmpty ? Theme.muted : Theme.orange)
            }
            if summary.keptCards > 0 {
                Text("Kept, not sold: \(summary.keptCards) card\(summary.keptCards == 1 ? "" : "s") from the unsold slots, worth \(money(summary.keptValue)).")
                    .font(.caption.monospacedDigit())
            }
        }
    }

    private func row(_ title: String, _ slot: BreakResultSlot) -> some View {
        HStack {
            Text("\(title): \(slot.label) ·\u{00A0}\(slot.buyer)").font(.caption).lineLimit(1)
            Spacer()
            Text("\(money(slot.value)) for \(money(slot.price))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
        }
    }
}

struct BreaksView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                DetailBox(title: "Run a break") {
                    Text("Put up one sealed product as slots. Buyers pay before the rip. You rip it live, and every card goes to the owner of its slot.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    if !store.breaksOpen {
                        Text("Breaks use Whatnot. It opens at 1,000 followers.").font(.caption).foregroundStyle(Theme.orange)
                    } else if store.breakStock.isEmpty {
                        Text("You have no sealed product with 2 packs or more in hand.").font(.caption).foregroundStyle(Theme.orange)
                    }
                    ZoomLink(to: .breakCreate) { Text("Create a break").frame(maxWidth: .infinity) }
                        .primaryButton()
                        .controlSize(.large)
                        .disabled(!store.breaksOpen || store.breakStock.isEmpty)
                }
                ForEach(store.liveBreaks) { b in
                    ZoomLink(to: .hostedBreak(b.id)) {
                        ChevronRow(icon: "square.grid.3x3", title: b.itemName,
                                   detail: "\(b.scheme.label) ·\u{00A0}\(b.soldCount) of \(b.slots.count) sold ·\u{00A0}\(b.day <= store.day ? "rips today" : "rips day \(b.day + 1)")",
                                   accent: b.day <= store.day)
                    }
                    .buttonStyle(RowPressStyle())
                }
                ForEach(store.pastBreaks.prefix(5)) { b in
                    if let summary = b.summary {
                        BreakSummaryBox(item: b.itemName, summary: summary)
                    } else {
                        DetailBox(title: "Cancelled") { Text(b.itemName).font(.caption).foregroundStyle(Theme.muted) }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Breaks")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct BreakCreateView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @State private var itemID: UUID?
    @State private var scheme = BreakScheme.pack
    /// The price of each slot as a percent of its fair share. A pack break reads "Pack" for all.
    @State private var percents: [String: Double] = [:]
    @State private var day = 0

    private var item: SealedItem? {
        let stock = store.breakStock
        return stock.first { $0.id == itemID } ?? stock.filter { !$0.isCase }.max { store.realMarket(of: $0) < store.realMarket(of: $1) } ?? stock.first
    }

    private func key(_ slot: BreakSlot) -> String { scheme == .pack ? "Pack" : slot.label }
    private func price(_ slot: BreakSlot) -> Double {
        max(0.05, (slot.fair * (percents[key(slot)] ?? 100)).rounded() / 100)
    }

    var body: some View {
        let product = item
        let market = product.map { store.realMarket(of: $0) } ?? 0
        let slots = product.map { store.breakSlots(for: $0, scheme: scheme, market: market) } ?? []
        ScrollView {
            VStack(spacing: 12) {
                if let product {
                    productBox(product, market: market)
                    Picker("Slots", selection: $scheme) {
                        ForEach(BreakScheme.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    .adaptiveSegmented()
                    priceBox(slots)
                    dayBox
                    totalsBox(product, slots: slots)
                    Button {
                        let prices = Dictionary(slots.map { ($0.label, price($0)) }, uniquingKeysWith: { a, _ in a })
                        if let b = store.createBreak(itemID: product.id, scheme: scheme, prices: prices, day: day == 0 ? store.day : day) {
                            Haptics.hit()
                            nav.path.removeLast()
                            nav.path.append(.hostedBreak(b.id))
                        }
                    } label: {
                        Text("Put up \(slots.count) slots").frame(maxWidth: .infinity)
                    }
                    .primaryButton()
                    .controlSize(.large)
                    .disabledWhy(store.breakBlock(product.id))
                } else {
                    Text("Nothing to break.").foregroundStyle(Theme.muted)
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Create a break")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: scheme) { percents = [:] }
        #if DEBUG
        // Screenshot aid: `-breaktype` opens on type slots.
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-breaktype") { scheme = .type } }
        #endif
    }

    private func productBox(_ product: SealedItem, market: Double) -> some View {
        DetailBox(title: "Product") {
            Picker("Product", selection: Binding(get: { product.id }, set: { itemID = $0; percents = [:] })) {
                ForEach(store.breakStock) { Text($0.name).tag($0.id) }
            }
            .labelsHidden()
            HStack(spacing: 0) {
                StatCell(label: "Market", value: money(market))
                StatCell(label: "Packs", value: "\(product.packs)")
                StatCell(label: "You paid", value: money(product.paid))
            }
        }
    }

    private func priceBox(_ slots: [BreakSlot]) -> some View {
        DetailBox(title: "Price ·\u{00A0}\(slots.count) slots") {
            if scheme == .pack, let first = slots.first {
                Text("Every pack is equal before it opens. Fair share: \(money(market(slots))) ÷ \(slots.count) packs = \(money(first.fair)).")
                    .font(.caption).foregroundStyle(Theme.muted)
                priceRow(first, title: "Each pack")
            } else {
                Text("A type's fair share is its share of the expected pull value of the product.")
                    .font(.caption).foregroundStyle(Theme.muted)
                HStack {
                    Text("All types").font(.caption)
                    Spacer()
                    ForEach([90.0, 100, 110], id: \.self) { p in
                        Button("\(Int(p))%") { percents = Dictionary(slots.map { ($0.label, p) }, uniquingKeysWith: { a, _ in a }) }
                            .buttonStyle(PillStyle())
                    }
                }
                ForEach(slots) { slot in priceRow(slot, title: slot.label) }
            }
            Text("Above fair share, buyers fall away fast: about half at 110%, a quarter at 125%, and the slot stalls at 150%.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private func market(_ slots: [BreakSlot]) -> Double { item.map { store.realMarket(of: $0) } ?? 0 }

    private func priceRow(_ slot: BreakSlot, title: String) -> some View {
        let value = percents[key(slot)] ?? 100
        return VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title).font(.subheadline.weight(.medium))
                Text("fair \(money(slot.fair))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                Spacer()
                Text(money(price(slot))).font(.subheadline.monospaced())
            }
            HStack {
                FairShareText(ratio: price(slot) / max(slot.fair, 0.01))
                Spacer()
                Stepper(title, value: Binding(get: { value }, set: { percents[key(slot)] = $0 }), in: 50...200, step: 5)
                    .labelsHidden()
            }
        }
    }

    private var dayBox: some View {
        DetailBox(title: "Rip day") {
            Picker("Rip day", selection: $day) {
                Text("Now").tag(0)
                ForEach(1...14, id: \.self) { offset in
                    let d = store.day + offset
                    Text("Day \(d + 1) ·\u{00A0}\(GameStore.weekdays[d % 7])").tag(d)
                }
            }
            .labelsHidden()
            Text(day == 0 ? "Now: one round of buyers, then you rip. A same-day break lives on your crowd of today."
                          : "A scheduled break sells one round now and one each day until the rip.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private func totalsBox(_ product: SealedItem, slots: [BreakSlot]) -> some View {
        let gross = slots.reduce(0) { $0 + price($1) }
        let fees = slots.reduce(0) { total, slot in
            let f = store.ripShipFees(price: price(slot), shipping: Balance.breakSlotShipping)
            return total + f.commission + f.processing + f.flat
        }
        return DetailBox(title: "If it sells out") {
            Text("Gross \(money(gross)) ·\u{00A0}Whatnot fees \(money(fees)) ·\u{00A0}you paid \(money(product.paid)) ·\u{00A0}profit \(signedMoney(gross - fees - product.paid))")
                .font(.caption.monospacedDigit())
                .foregroundStyle(gross - fees - product.paid >= 0 ? Theme.green : Theme.orange)
            Text("Then \(slots.count) orders to pack and ship within \(Balance.ripShipDeadlineDays) days, \(Int(store.ripShipShipMinutes)) minutes each. Each order takes a mailer, a team bag, and a sleeve and a loader for each hit.")
                .font(.caption).foregroundStyle(Theme.muted)
            Text("Unsold slots: if you run the break, their cards are yours. Buyers see this before they pay.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }
}

struct HostedBreakView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let id: UUID
    @State private var confirmCancel = false
    @State private var askUnsold = false
    @State private var newDay = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if let b = store.hostedBreak(id) {
                    header(b)
                    if let summary = b.summary { BreakSummaryBox(item: b.itemName, summary: summary) }
                    if b.state == .open { run(b) }
                    slotsBox(b)
                    if b.state == .open { manage(b) }
                } else {
                    Text("This break is gone.").foregroundStyle(Theme.muted)
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Your break")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func header(_ b: HostedBreak) -> some View {
        DetailBox(title: b.scheme.label) {
            Text(b.itemName).font(.subheadline.weight(.medium))
            HStack(spacing: 0) {
                StatCell(label: "Sold", value: "\(b.soldCount) / \(b.slots.count)")
                StatCell(label: "Gross", value: money(b.grossSold), color: Theme.green)
                StatCell(label: "Market", value: money(b.market))
                StatCell(label: "Rip", value: b.state == .open ? (b.day <= store.day ? "Today" : "Day \(b.day + 1)") : b.state == .cancelled ? "Cancelled" : "Done")
            }
        }
    }

    private func run(_ b: HostedBreak) -> some View {
        let block = store.breakRunBlock(b)
        return Button {
            if b.soldCount < b.slots.count { askUnsold = true } else { goLive() }
        } label: {
            Text("Go live and rip ·\u{00A0}\(formatHours(store.breakStreamHours(b))) stream").frame(maxWidth: .infinity)
        }
        .primaryButton()
        .controlSize(.large)
        .disabledWhy(block)
        .confirmationDialog("\(b.slots.count - b.soldCount) slots are unsold.", isPresented: $askUnsold, titleVisibility: .visible) {
            Button("Run it and keep the unsold slots") { goLive() }
            Button("Postpone to tomorrow") { _ = store.postponeBreak(b.id, to: max(b.day, store.day) + 1) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(postponeNote(b))
        }
    }

    private func goLive() {
        if let session = store.startBreakStream(id) { nav.stream = StreamCover(session: session) }
    }

    private func postponeNote(_ b: HostedBreak) -> String {
        b.postpones == 0 ? "The first postpone is free, and sold slots stay sold."
            : "Chat was promised a rip. A postpone now makes 1 in 10 buyers leave, and it costs authenticity."
    }

    @ViewBuilder private func slotsBox(_ b: HostedBreak) -> some View {
        DetailBox(title: "Fill") {
            if b.scheme == .pack {
                let price = b.slots.first { !$0.sold }?.price
                ProgressView(value: Double(b.soldCount), total: Double(max(1, b.slots.count))).tint(Theme.green)
                if let price, let fair = b.slots.first?.fair, b.state == .open {
                    HStack {
                        Text("\(b.slots.count - b.soldCount) packs open at \(money(price))").font(.caption.monospacedDigit())
                        Spacer()
                        FairShareText(ratio: price / max(fair, 0.01))
                    }
                }
                ForEach(b.soldSlots) { slot in slotRow(slot) }
            } else {
                ForEach(b.slots) { slot in slotRow(slot) }
            }
        }
    }

    private func slotRow(_ slot: BreakSlot) -> some View {
        HStack {
            Image(systemName: slot.sold ? "checkmark.circle.fill" : "circle").foregroundStyle(slot.sold ? Theme.green : Theme.muted)
            Text(slot.label).font(.subheadline)
            Spacer()
            VStack(alignment: .trailing, spacing: 1) {
                Text("\(money(slot.price)) ·\u{00A0}\(slot.buyer ?? "open")").font(.caption.monospacedDigit())
                FairShareText(ratio: slot.ratio)
            }
        }
    }

    private func manage(_ b: HostedBreak) -> some View {
        DetailBox(title: "Before the rip") {
            if b.soldCount < b.slots.count {
                Text("Lower the price of the unsold slots").font(.caption).foregroundStyle(Theme.muted)
                HStack {
                    ForEach([5, 10, 20], id: \.self) { off in
                        Button("−\(off)%") {
                            let prices = Dictionary(b.slots.filter { !$0.sold }.map { ($0.label, $0.price * (100 - Double(off)) / 100) },
                                                    uniquingKeysWith: { a, _ in a })
                            store.discountBreak(b.id, prices: prices)
                            Haptics.select()
                        }
                        .buttonStyle(PillStyle())
                    }
                    Spacer()
                }
            }
            HStack {
                Picker("Postpone to", selection: $newDay) {
                    Text("Pick a day").tag(0)
                    ForEach(1...14, id: \.self) { offset in
                        let d = max(b.day, store.day) + offset
                        Text("Day \(d + 1)").tag(d)
                    }
                }
                .labelsHidden()
                Button("Postpone") {
                    _ = store.postponeBreak(b.id, to: newDay)
                    newDay = 0
                }
                .buttonStyle(PillStyle())
                .disabled(newDay == 0)
                Spacer()
            }
            Text(postponeNote(b)).font(.caption).foregroundStyle(Theme.muted)
            Button("Cancel the break", role: .destructive) { confirmCancel = true }
                .buttonStyle(PillStyle())
                .tint(.red)
                .confirmationDialog("Cancel the break?", isPresented: $confirmCancel, titleVisibility: .visible) {
                    Button("Refund every buyer", role: .destructive) { _ = store.cancelBreak(b.id) }
                    Button("Keep it", role: .cancel) {}
                } message: {
                    Text("Each buyer gets the full price back. You pay the processing fees of \(money(b.soldSlots.reduce(0) { $0 + ($1.fees.map { $0.processing + $0.flat } ?? 0) }))."
                         + (b.soldCount * 2 > b.slots.count ? " More than half is sold, so it also costs authenticity." : ""))
                }
        }
    }
}
