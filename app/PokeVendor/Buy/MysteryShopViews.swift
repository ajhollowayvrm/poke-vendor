import SwiftUI

/// Online mystery products: the orders to open, then each seller with its boxes and odds (docs/81-mystery-shop.md).
struct MysteryShopView: View {
    @Environment(GameStore.self) private var store
    @State private var confirm: MysteryLine?
    @State private var opened: PackOrder?
    @State private var odds: OddsTarget?
    @State private var message: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                PayFromPicker(scope: .buy)
                HStack {
                    Text("Most boxes lose money.").font(.caption).foregroundStyle(Theme.muted)
                    Spacer()
                    Text(store.buyCashLabel).font(.caption.monospacedDigit())
                }
                if let message { Banner(text: message, color: Theme.cyan) }
                if !store.mysteryOrders.isEmpty {
                    DetailBox(title: "Your orders") {
                        ForEach(store.mysteryOrders.reversed()) { order in orderRow(order) }
                    }
                }
                seller(.bonus)
                seller(.bank)
                seller(.bankReserve)
                seller(.oneShot)
                seller(.vault)
                seller(.crate)
                seller(.anything)
                ForEach(MysteryLine.catalog.filter { $0.kind == .partner }) { line in
                    seller(.partner, only: line)
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Mystery boxes")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(confirm.map { store.shopRun($0)?.editionTitle ?? $0.name } ?? "", isPresented: Binding(isPresent: $confirm), titleVisibility: .visible,
                            presenting: confirm) { line in
            Button("Buy ·\u{00A0}\(money(line.price))") { buy(line) }
            Button("Cancel") {}
        } message: { line in
            Text("It arrives in \(line.deliveryDays) days.")
        }
        .sheet(item: $opened) { MysteryOpenView(order: $0) }
        .sheet(item: $odds) { OddsSheet(runID: $0.id) }
        .task {
            // Each line needs an open run. The first call of the day builds the item pool.
            store.ensureShopRuns()
            // Screenshot aid (Hub/HubView+Debug.swift, `-route mystery`).
            if ProcessInfo.processInfo.arguments.contains("-mysteryopen") { opened = store.mysteryOrders.first { $0.arrivalDay <= store.day } }
        }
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

    private func seller(_ kind: MysteryLine.Kind, only: MysteryLine? = nil) -> some View {
        DetailBox(title: only?.seller ?? kind.seller) {
            Text(only?.about ?? kind.blurb).font(.caption).foregroundStyle(Theme.muted)
            if kind.disclosure.showsOdds { oddsTable(kind) }
            ForEach(only.map { [$0] } ?? MysteryLine.catalog.filter { $0.kind == kind }) { line in
                let run = store.shopRun(line)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(run?.editionTitle ?? line.name).font(.subheadline.weight(.semibold))
                        if kind.disclosure.showsOdds, let grail = run?.tiers.last ?? kind.ladder.tiers(size: kind.runSize)?.last {
                            Text("\(grail.name): \(money(line.price * grail.low)) to \(money(line.price * grail.high))")
                                .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                    }
                    Spacer()
                    if kind.disclosure.showsOdds, let run {
                        Button("Odds") { odds = OddsTarget(id: run.id) }.font(.caption)
                    }
                    Button(money(line.price)) { confirm = line }
                        .primaryButton()
                        .disabled(!store.canAffordBuy(line.price))
                }
            }
        }
    }

    private func oddsTable(_ kind: MysteryLine.Kind) -> some View {
        VStack(spacing: 2) {
            // The same tier data makes the draws (Model/OddsEngine.swift).
            let size = kind.runSize
            ForEach(kind.ladder.tiers(size: size) ?? []) { tier in
                HStack {
                    Text(tier.name)
                    Spacer()
                    Text("\(tier.low.formatted(.number.precision(.fractionLength(0...2))))x to \(tier.high.formatted(.number.precision(.fractionLength(0...2))))x the price").foregroundStyle(Theme.muted)
                    Text("\(Int((OddsEngine.publishedOdds(tier, size: size) * 100).rounded()))%").frame(width: 38, alignment: .trailing)
                }
                .font(.caption.monospacedDigit())
            }
            Text("Each edition has \(size) units. The counts are exact. A flop makes the next Floor better. See Odds on a box for its edition.")
                .font(.caption).foregroundStyle(Theme.muted).frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func buy(_ line: MysteryLine) {
        guard store.buyMystery(line) != nil else {
            message = store.canAffordBuy(line.price) ? "This box is not available today." : "You cannot pay for this box."
            return
        }
        message = "Ordered. It arrives in \(line.deliveryDays) days."
    }
}

/// The run whose Odds sheet is open.
struct OddsTarget: Identifiable, Hashable {
    let id: UUID
}

/// Opening a box of the mystery shop (Rip/MysteryOpening.swift).
struct MysteryOpenView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GameStore.self) private var store
    let order: PackOrder

    private var colors: [Color] {
        switch order.sellerName {
        case MysteryLine.Kind.vault.seller: [.purple, .blue]
        case MysteryLine.Kind.oneShot.seller: [.pink, .orange]
        case MysteryLine.Kind.bank.seller: [Color(red: 0.85, green: 0.68, blue: 0.2), Color(red: 0.4, green: 0.3, blue: 0.05)]
        case MysteryLine.Kind.bankReserve.seller: [Color(red: 0.15, green: 0.5, blue: 0.3), Color(red: 0.05, green: 0.2, blue: 0.12)]
        case MysteryLine.Kind.bonus.seller: [.red, .purple]
        case MysteryLine.Kind.crate.seller: [Color(red: 0.75, green: 0.45, blue: 0.15), Color(red: 0.4, green: 0.2, blue: 0.08)]
        default: [.teal, .indigo]
        }
    }

    private var extras: [String] {
        (order.contents.bulk.isEmpty ? [] : ["\(order.contents.bulk.count) bulk cards"])
            + order.contents.supplies.sorted { $0.key < $1.key }.map { "\($0.value) × \(SupplyItem(rawValue: $0.key)?.name ?? $0.key)" }
    }

    var body: some View {
        MysteryOpening(title: order.title, seller: order.sellerName,
                       paid: order.sponsorOfferID == nil ? "You paid \(money(order.price))" : "A sponsor sent it", cost: order.price,
                       colors: colors, items: MysteryItem.unit(order.contents, store: store), extras: extras, tier: order.tierName, keep: { store.keepMystery(order.id) },
                       recap: store.packRecap(run: store.packRun(order.runID), seller: order.seller)) {
            PackVideoBox(order: order)
            Button { store.keepMystery(order.id); dismiss() } label: {
                Text(store.packOrders.contains { $0.id == order.id } ? "Add to Inventory" : "Done").frame(maxWidth: .infinity)
            }
                .primaryButton()
                .controlSize(.large)
        }
    }
}
