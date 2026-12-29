import SwiftUI

/// A sale to one vendor for cash: items from the player's stock, at a share of the dealer quote.
struct VendorSellSheet: View {
    @Environment(\.dismiss) private var dismiss
    let session: ShowSession
    let vendorID: UUID
    @State private var give: Set<UUID> = []
    @State private var rate = 0.7
    /// The cash that the vendor counters with. Nil when there is no counter.
    @State private var counterTotal: Double?
    /// The items of the counter. The picks lock while the counter shows, and Accept sells only these items.
    @State private var counterSet: Set<UUID> = []
    /// Why the vendor turned down the last offer, such as a fake that they caught. The show screen is behind the sheet,
    /// so the sheet shows the reason itself.
    @State private var refusal: String?
    /// The item list tab that the player picked. Nil until the first tap.
    @State private var pickedTab: ItemTab?

    private var vendor: Vendor? { session.vendors.first { $0.id == vendorID } }

    var body: some View {
        if let vendor {
            let mine = session.sellStock(at: vendor)
            // Items that left the stock drop out of the picks.
            let giving = give.intersection(mine.map(\.id))
            let quote = session.sellQuote(give: giving, rate: rate, at: vendor)
            let tab = ItemTab.shown(pickedTab, in: mine)
            VStack(spacing: 0) {
                sheetTitle("Sell to \(vendor.name)")
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("FROM YOUR STOCK ·\u{00A0}\(mine.count)").font(.system(size: 11, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                        if !mine.isEmpty {
                            ItemTabPicker(items: mine, picked: giving, tab: tab, verb: "sell") { pickedTab = $0 }
                        }
                        SetSections(items: mine.filter { ItemTab.of($0) == tab }, list: "sell", slug: \.setSlug) { item in
                            pick(selected: giving.contains(item.id), locked: counterTotal != nil, toggle: { flip(item.id) }) {
                                HStack(spacing: 10) {
                                    ItemLine(item: item, offer: session.sellValue(item) * rate)
                                    Spacer(minLength: 0)
                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text(money(session.sellValue(item) * rate)).font(.subheadline.monospaced())
                                        Text("dealer \(money(session.sellValue(item)))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                                        if vendor.kind.isSpecialty(item) { Tag(text: "SPECIALTY", color: Theme.green) }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                footer(vendor, quote: quote, giving: giving)
            }
            .background(Theme.background)
        }
    }

    private func sheetTitle(_ title: String) -> some View {
        ZStack {
            Text(title).font(.title3.bold()).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 80)
            HStack {
                Button("Cancel") { dismiss() }
                Spacer()
            }
        }
        .padding(16)
    }

    private func footer(_ vendor: Vendor, quote: VendorSellQuote, giving: Set<UUID>) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text("Dealer quote").foregroundStyle(Theme.muted)
                Spacer()
                Text(money(quote.value)).monospaced()
            }
            HStack {
                Text("Their cash").foregroundStyle(Theme.muted)
                Spacer()
                Text(money(vendor.cashOnHand)).monospaced()
            }
            if !giving.isEmpty {
                HStack {
                    Text("Your picks").foregroundStyle(Theme.muted)
                    Spacer()
                    CostLine(ids: Array(giving), offer: counterTotal ?? quote.asked)
                }
            }
            if let total = counterTotal {
                HStack {
                    Text("They offer").font(.headline)
                    Spacer()
                    Text(money(total)).font(.headline.monospaced()).foregroundStyle(Theme.green)
                }
                HStack(spacing: 10) {
                    Button { counterTotal = nil } label: { Text("Walk away").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedTap)
                    Button { accept(vendor) } label: { Text("Accept").frame(maxWidth: .infinity) }
                        .primaryButton()
                }
                .controlSize(.large)
            } else {
                // The price moves in round deal numbers. The share of the quote follows it (docs/30, Round numbers).
                Stepper(onIncrement: { move(up: true, value: quote.value) }, onDecrement: { move(up: false, value: quote.value) }) {
                    Text("Your price: \(Int((rate * 100).rounded()))% of the quote").foregroundStyle(Theme.muted)
                }
                HStack {
                    Text("You ask").font(.headline)
                    Spacer()
                    Text(money(quote.asked)).font(.headline.monospaced())
                }
                if let refusal {
                    Text(refusal).font(.caption.weight(.semibold)).foregroundStyle(Theme.orange)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                if let problem = quote.problem {
                    Text(problem).font(.caption).foregroundStyle(Theme.orange).frame(maxWidth: .infinity, alignment: .leading)
                }
                Button { offer(vendor, giving: giving) } label: {
                    Text("Make the offer").frame(maxWidth: .infinity)
                }
                .primaryButton()
                .controlSize(.large)
                .disabled(quote.problem != nil)
            }
        }
        .font(.subheadline)
        .padding(16)
        .background(Theme.surface)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    private func move(up: Bool, value: Double) {
        guard value > 0 else { return }
        let now = Money.dealRound(value * rate)
        let next = up ? Money.dealUp(now) : Money.dealDown(now)
        let share = next / value
        if next >= 1, share >= Double(Balance.sellMinPercent) / 100 - 0.0001, share <= Double(Balance.sellMaxPercent) / 100 + 0.0001 { rate = share }
    }

    private func offer(_ vendor: Vendor, giving: Set<UUID>) {
        let outcome = withAnimation { session.offerToSell(give: giving, rate: rate, at: vendor) }
        switch outcome {
        case .sold: dismiss()
        case .counter(let total, _):
            counterSet = giving
            counterTotal = total
        case .refused:
            give = []
            refusal = session.note
        }
    }

    private func accept(_ vendor: Vendor) {
        let done = withAnimation { session.acceptSellCounter(give: counterSet, at: vendor) }
        if done { dismiss() } else { counterTotal = nil }
    }

    private func flip(_ id: UUID) {
        refusal = nil
        if give.contains(id) { give.remove(id) } else { give.insert(id) }
    }

    /// One row with a check mark. The row toggles its pick when tapped. A locked row (during a counter) does not.
    private func pick<Label: View>(selected: Bool, locked: Bool, toggle: @escaping () -> Void,
                                   @ViewBuilder label: () -> Label) -> some View {
        Button(action: toggle) {
            HStack(spacing: 10) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle").foregroundStyle(selected ? Theme.cyan : Theme.muted)
                label()
            }
            .padding(12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(locked)
    }
}
