import SwiftUI

/// Online mystery products: the orders to open, then each seller with its boxes and odds (docs/81-mystery-shop.md).
struct MysteryShopView: View {
    @Environment(GameStore.self) private var store
    @State private var confirm: MysteryLine?
    @State private var opened: MysteryOrder?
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
                seller(.vault)
                seller(.crate)
                seller(.anything)
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Mystery boxes")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(confirm?.name ?? "", isPresented: Binding(isPresent: $confirm), titleVisibility: .visible,
                            presenting: confirm) { line in
            Button("Buy ·\u{00A0}\(money(line.price))") { buy(line) }
            Button("Cancel") {}
        } message: { line in
            Text(line.kind == .vault ? "You see the pull now." : "It arrives in \(line.deliveryDays) days.")
        }
        .sheet(item: $opened) { MysteryOpenView(order: $0) }
        // Screenshot aid (Hub/HubView+Debug.swift, `-route mystery`).
        .task {
            if ProcessInfo.processInfo.arguments.contains("-mysteryopen") { opened = store.mysteryOrders.first { $0.arrivalDay <= store.day } }
        }
    }

    private func orderRow(_ order: MysteryOrder) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(order.kind.seller) ·\u{00A0}\(order.name)").font(.subheadline)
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

    private func seller(_ kind: MysteryLine.Kind) -> some View {
        DetailBox(title: kind.seller) {
            Text(kind.blurb).font(.caption).foregroundStyle(Theme.muted)
            if kind != .anything { oddsTable(kind) }
            ForEach(MysteryLine.catalog.filter { $0.kind == kind }) { line in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(line.name).font(.subheadline.weight(.semibold))
                        if kind != .anything {
                            Text("Grail: \(money(line.price * 4)) to \(money(line.price * 10))")
                                .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                    }
                    Spacer()
                    Button(money(line.price)) { confirm = line }
                        .primaryButton()
                        .disabled(!store.canAffordBuy(line.price))
                }
            }
        }
    }

    private func oddsTable(_ kind: MysteryLine.Kind) -> some View {
        VStack(spacing: 2) {
            ForEach(PullBand.published, id: \.self) { band in
                HStack {
                    Text(band.name)
                    Spacer()
                    Text("\(band.low.formatted())x to \(band.high.formatted())x the price").foregroundStyle(Theme.muted)
                    Text("\(Int((band.chance * 100).rounded()))%").frame(width: 38, alignment: .trailing)
                }
                .font(.caption.monospacedDigit())
            }
            if kind == .vault {
                Text("Buyback: \(Int(Balance.mysteryBuyback * 100))% of market. Kept cards ship in \(Balance.mysteryShipDays) days.")
                    .font(.caption).foregroundStyle(Theme.muted).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func buy(_ line: MysteryLine) {
        guard let order = store.buyMystery(line) else {
            message = "You cannot pay for this box."
            return
        }
        message = line.kind == .vault ? nil : "Ordered. It arrives in \(line.deliveryDays) days."
        if line.kind == .vault { opened = order }
    }
}

/// Opening a box: each item shows in turn, the best one last.
struct MysteryOpenView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GameStore.self) private var store
    let order: MysteryOrder
    @State private var shown = 0

    private struct Row: Identifiable {
        let id = UUID()
        var print: CardPrint?
        var image: String?
        var setName = ""
        let name: String
        let detail: String
        let value: Double
    }

    private var rows: [Row] {
        let cards = order.contents.cards.map {
            Row(print: $0.print, name: $0.print.name, detail: $0.grade?.label ?? "Raw card", value: store.seenPrice(of: $0))
        }
        let sealed = order.contents.sealed.map { item in
            Row(image: SetLibrary.product(item.productID)?.image, setName: item.name, name: item.name,
                detail: "Sealed", value: store.seenPrice(of: item))
        }
        return (cards + sealed).sorted { $0.value < $1.value }
    }

    var body: some View {
        let rows = self.rows
        let done = shown >= rows.count
        VStack(spacing: 12) {
            Text("\(order.kind.seller) ·\u{00A0}\(order.name)").font(.title3.bold()).padding(.top, 28)
            Text("You paid \(money(order.price)).").font(.subheadline).foregroundStyle(Theme.muted)
            ScrollView {
                VStack(spacing: 12) {
                    if !order.contents.bulk.isEmpty {
                        Text("\(order.contents.bulk.count) bulk cards").font(.subheadline)
                    }
                    ForEach(order.contents.supplies.sorted { $0.key < $1.key }, id: \.key) { key, count in
                        Text("\(count) × \(SupplyItem(rawValue: key)?.name ?? key)").font(.subheadline)
                    }
                    ForEach(rows.prefix(shown)) { row in
                        VStack(spacing: 6) {
                            if let print = row.print {
                                CardFace(card: RipCard(print: print, energy: nil)).frame(width: 150, height: 209)
                            } else {
                                ProductImage(url: row.image, setName: row.setName).frame(width: 150, height: 200)
                            }
                            Text(row.name).font(.headline).multilineTextAlignment(.center)
                            Text("\(row.detail) ·\u{00A0}worth about \(money(row.value))")
                                .font(.subheadline.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                        .transition(.scale(scale: 0.7).combined(with: .opacity))
                    }
                    if done {
                        let total = rows.reduce(0) { $0 + $1.value }
                        if let band = order.band { Text(band).font(.title2.bold()).foregroundStyle(Theme.cyan) }
                        Text("Total about \(money(total))").font(.title3.monospacedDigit().weight(.semibold))
                            .foregroundStyle(total >= order.price ? Theme.green : Theme.orange)
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .defaultScrollAnchor(.bottom, for: .sizeChanges)
            VStack(spacing: 8) {
                if !done {
                    Button { shown = rows.count } label: { Text("Skip").frame(maxWidth: .infinity) }.primaryButton()
                } else if order.kind == .vault {
                    Button { store.keepMystery(order.id); dismiss() } label: { Text("Keep and ship").frame(maxWidth: .infinity) }
                        .primaryButton()
                    Button { store.sellBackMystery(order.id); dismiss() } label: {
                        Text("Sell back ·\u{00A0}\(money(store.mysteryBuybackPrice(order)))").frame(maxWidth: .infinity)
                    }
                } else {
                    Button { store.keepMystery(order.id); dismiss() } label: { Text("Add to Inventory").frame(maxWidth: .infinity) }
                        .primaryButton()
                }
            }
            .controlSize(.large)
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .interactiveDismissDisabled(!done)
        .task {
            while shown < rows.count {
                try? await Task.sleep(for: .milliseconds(shown == rows.count - 1 ? 1100 : 600))
                guard shown < rows.count else { break }
                withAnimation(.spring(duration: 0.4)) { shown += 1 }
                Haptics.tap(shown == rows.count ? .heavy : .light)
            }
            if rows.reduce(0, { $0 + $1.value }) >= order.price { Haptics.hit() }
        }
    }
}
