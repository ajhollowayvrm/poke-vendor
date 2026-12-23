import SwiftUI

// The pack drops of the influencers (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 7, UI screens). Each value comes
// from the run (Model/PackRun.swift) and from the catalog (Model/InfluencerCatalog.swift).

/// The art of a pack theme. The game has no image files for the themes: the colors come from the catalog ID.
struct ThemeArt: View {
    let person: Influencer
    var compact = false

    /// Two colors from the ID. The same ID gives the same colors on each launch.
    static func colors(_ id: String) -> [Color] {
        let hue = Double(SplitMix64.hash(id) % 360) / 360
        return [Color(hue: hue, saturation: 0.65, brightness: 0.75),
                Color(hue: (hue + 0.12).truncatingRemainder(dividingBy: 1), saturation: 0.8, brightness: 0.35)]
    }

    var body: some View {
        let colors = Self.colors(person.id)
        RoundedRectangle(cornerRadius: compact ? 6 : 14)
            .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay {
                if compact {
                    Image(systemName: "shippingbox.fill").foregroundStyle(.white.opacity(0.9))
                } else {
                    VStack(spacing: 6) {
                        Image(systemName: "shippingbox.fill").font(.largeTitle)
                        Text(person.pack.title).font(.title3.bold()).multilineTextAlignment(.center)
                        Text(person.handle).font(.caption)
                    }
                    .foregroundStyle(.white)
                    .padding(10)
                }
            }
            .overlay { RoundedRectangle(cornerRadius: compact ? 6 : 14).strokeBorder(.white.opacity(0.25)) }
            .accessibilityHidden(true)
    }
}

/// The open runs and the coming runs, and the orders of the player.
struct PackDropsView: View {
    @Environment(GameStore.self) private var store
    @State private var opened: PackOrder?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text("Each run is finite, and its odds are exact. Most units are worth less than the price.")
                    .font(.caption).foregroundStyle(Theme.muted).frame(maxWidth: .infinity, alignment: .leading)
                if !store.dropOrders.isEmpty {
                    DetailBox(title: "Your orders") {
                        ForEach(store.dropOrders.reversed()) { order in orderRow(order) }
                    }
                }
                ZoomLink(to: .chaseBoard) {
                    ChevronRow(icon: "trophy", title: "Chase board", detail: store.chaseBoardDetail)
                }
                .buttonStyle(RowPressStyle())
                let open = store.openDrops
                DetailBox(title: "On sale") {
                    if open.isEmpty { Text("No run is on sale today.").font(.subheadline).foregroundStyle(Theme.muted) }
                    ForEach(open) { run in
                        if let person = store.dropSeller(run.seller) {
                            ZoomLink(to: .packDrop(run.id)) { runRow(run, person) }.buttonStyle(RowPressStyle())
                        }
                    }
                }
                let coming = store.comingDrops
                DetailBox(title: "Coming") {
                    if coming.isEmpty {
                        Text("No drop is announced for the next \(Balance.dropAnnounceDays) days.").font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    ForEach(coming, id: \.person.id) { entry in
                        HStack(spacing: 10) {
                            ThemeArt(person: entry.person, compact: true).frame(width: 34, height: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(store.comingDropTitle(entry.person)).font(.subheadline)
                                Text("\(entry.person.name) ·\u{00A0}about \(GameCalendar.date(entry.day).shortText)")
                                    .font(.caption).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Pack drops")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $opened) { PackOpenView(order: $0) }
    }

    private func orderRow(_ order: PackOrder) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(order.sellerName) ·\u{00A0}\(order.title)").font(.subheadline)
                let days = order.arrivalDay - store.day
                Text(days > 0 ? "Arrives in \(days) \(days == 1 ? "day" : "days")" : "Ready to open")
                    .font(.caption).foregroundStyle(days > 0 ? Theme.muted : Theme.green)
            }
            Spacer()
            if order.arrivalDay <= store.day {
                Button("Open") { opened = order }.primaryButton()
            }
        }
    }

    private func runRow(_ run: PackRun, _ person: Influencer) -> some View {
        HStack(spacing: 10) {
            ThemeArt(person: person, compact: true).frame(width: 34, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(run.editionTitle).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                    if run.limited { Tag(text: "LIMITED") }
                    if run.paused == true { Tag(text: "PAUSED", color: Theme.orange) }
                }
                Text("\(person.name) ·\u{00A0}\(money(run.price)) ·\u{00A0}\(run.unsold.formatted()) of \(run.size.formatted()) left")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                if let grail = run.grail {
                    Text(grail.text).font(.caption).foregroundStyle(grail.remaining > 0 ? Theme.green : Theme.orange)
                }
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
        }
        .contentShape(Rectangle())
    }
}

/// One run: the theme art, the odds, and the purchase.
struct PackDetailView: View {
    @Environment(GameStore.self) private var store
    let runID: UUID
    @State private var odds: OddsTarget?
    @State private var confirm = false
    @State private var message: String?

    var body: some View {
        ScrollView {
            if let run = store.packRun(runID), let person = store.dropSeller(run.seller) {
                VStack(spacing: 14) {
                    ThemeArt(person: person).frame(height: 190)
                    if let message { Banner(text: message, color: Theme.cyan) }
                    DetailBox(title: run.displayName) {
                        Text(person.pack.blurb).font(.subheadline)
                        ZoomLink(to: .influencer(person.id)) {
                            Text("By \(person.name) ·\u{00A0}\(person.handle)").font(.caption).foregroundStyle(Theme.cyan)
                        }
                        .buttonStyle(RowPressStyle())
                        line("Price", money(run.price))
                        line("Units left", "\(run.unsold.formatted()) of \(run.size.formatted())")
                        if run.limited {
                            Text("A limited edition. This run does not restock, and it has no preorders. The next edition opens \(Balance.editionDays) days after this one closes, or later.")
                                .font(.caption).foregroundStyle(Theme.orange)
                            if let history = run.editionHistory { Text(history).font(.caption).foregroundStyle(Theme.muted) }
                        }
                        line("Expected value", "\(money(run.ev * run.price)) ·\u{00A0}\(Int((run.ev * 100).rounded()))% of the price")
                        if let grail = run.grail {
                            Text(grail.text + ".").font(.subheadline.weight(.semibold))
                                .foregroundStyle(grail.remaining > 0 ? Theme.green : Theme.orange)
                        }
                    }
                    DetailBox(title: "Tiers") {
                        // The same tier data makes the draws (Model/OddsEngine.swift).
                        ForEach(run.shownTiers) { tier in
                            HStack {
                                Text(tier.name).font(.caption)
                                Spacer()
                                Text("\(money(tier.low * run.price)) to \(money(tier.high * run.price))").foregroundStyle(Theme.muted)
                                Text("1:\(OddsEngine.oneIn(tier, size: run.size))").frame(width: 56, alignment: .trailing)
                            }
                            .font(.caption.monospacedDigit())
                        }
                        Button("See the full odds") { odds = OddsTarget(id: run.id) }.font(.subheadline)
                    }
                    buyBox(run)
                }
                .padding(16)
            } else {
                Text("This run is not on sale now.").font(.subheadline).foregroundStyle(Theme.muted).padding(16)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Pack drop")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $odds) { OddsSheet(runID: $0.id) }
        .confirmationDialog(store.packRun(runID)?.editionTitle ?? "", isPresented: $confirm, titleVisibility: .visible) {
            if let run = store.packRun(runID) {
                Button("Buy ·\u{00A0}\(money(run.price))") { buy() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("It arrives in \(Balance.dropDeliveryDays) days. The unit is fixed at the purchase.")
        }
    }

    private func line(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(Theme.muted)
            Spacer()
            Text(value).monospacedDigit()
        }
        .font(.subheadline)
    }

    private func buyBox(_ run: PackRun) -> some View {
        DetailBox(title: "Buy") {
            PayFromPicker(scope: .buy)
            HStack {
                Text("Delivery in \(Balance.dropDeliveryDays) days. Limit: \(Balance.dropDailyLimit) units of a run each day.")
                    .font(.caption).foregroundStyle(Theme.muted)
                Spacer()
                Text(store.buyCashLabel).font(.caption.monospacedDigit())
            }
            let today = store.dropBoughtToday(run)
            if today > 0 {
                Text("You bought \(today) of \(Balance.dropDailyLimit) today.").font(.caption).foregroundStyle(Theme.muted)
            }
            if let warning = store.dropStorageWarning {
                Text(warning).font(.caption).foregroundStyle(Theme.orange)
            }
            Text("Sell back: \(Int(Balance.dropBuyback * 100))% of market, after you open the unit.")
                .font(.caption).foregroundStyle(Theme.muted)
            Button { confirm = true } label: {
                Text("Buy one unit ·\u{00A0}\(money(run.price))").frame(maxWidth: .infinity)
            }
            .primaryButton()
            .controlSize(.large)
            .disabledWhy(store.dropBlock(run.id))
        }
    }

    private func buy() {
        let result = store.buyDrop(runID: runID)
        message = result.message
        if result.order != nil { Haptics.tap(.light) }
    }
}
