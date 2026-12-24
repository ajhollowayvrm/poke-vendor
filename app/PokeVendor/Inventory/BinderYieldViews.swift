import SwiftUI

/// What a completed theme binder gives: the pick, the window, and the collector (Model/BinderYields.swift).
struct BinderYieldBox: View {
    @Environment(GameStore.self) private var store
    let key: String
    @State private var picking: BinderYield?

    var body: some View {
        if store.isThemeComplete(key) {
            let now = store.data.gallery.yields[key]
            DetailBox(title: now == nil ? "Your binder is complete: pick one" : "What the binder gives") {
                ForEach(BinderYield.allCases) { yield in
                    HStack(alignment: .top) {
                        Image(systemName: now == yield ? "checkmark.circle.fill" : "circle").foregroundStyle(now == yield ? Theme.green : Theme.muted)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(yield.label).font(.subheadline.weight(.medium))
                            Text(yield.detail).font(.caption).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        if store.canPickYield(key, yield) { Button("Pick") { picking = yield }.buttonStyle(PillStyle()) }
                    }
                }
                Text("The cards stay in the binder.").font(.caption).foregroundStyle(Theme.muted)
                if now == .gallery { window }
                if now == .collector { collector }
            }
            .confirmationDialog(picking?.label ?? "", isPresented: Binding(get: { picking != nil }, set: { if !$0 { picking = nil } }), titleVisibility: .visible, presenting: picking) { yield in
                Button(yield.label) { store.pickYield(key, yield) }
                Button("Cancel", role: .cancel) {}
            } message: { yield in
                Text(yield == .collector ? "This pick stays for this binder." : "You can change it later.")
            }
        }
    }

    @ViewBuilder private var window: some View {
        if store.data.cardStore?.has(.windowGallery) == true {
            let on = store.galleryBinder == key
            Toggle("In the window now", isOn: Binding(get: { on }, set: { store.setGallery($0 ? key : nil) })).font(.subheadline)
            if on {
                Picker("Brings more", selection: Binding(get: { store.data.gallery.pull }, set: { store.setGallery(key, pull: $0) })) {
                    ForEach(Balance.galleryPulls) { Text($0.rawValue).tag($0) }
                }
                .adaptiveSegmented()
            }
        } else {
            Text("Your store needs the window gallery (\(money(StoreFixture.windowGallery.cost))).").font(.caption).foregroundStyle(Theme.orange)
        }
    }

    @ViewBuilder private var collector: some View {
        if let fan = store.themeFan(key) {
            let cards = store.fanCards(key)
            Text("\(fan.name) wants your spares.").font(.subheadline)
            if let block = store.fanBlock { Text(block).font(.caption).foregroundStyle(Theme.muted) }
            if cards.isEmpty { Text("You have no spare card of this theme.").font(.caption).foregroundStyle(Theme.muted) }
            SetSections(items: cards, list: "fan-\(key)", slug: \.setSlug) { card in
                let price = store.fanPrice(card)
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(card.print.name + (card.grade.map { " " + $0.label } ?? "")).font(.subheadline)
                        Spacer()
                        Button("Sell ·\u{00A0}\(money(price))") { store.sellToFan(card.id, theme: key) }.buttonStyle(PillStyle()).disabled(store.fanBlock != nil)
                    }
                    CostLine(card.id, offer: price)
                }
            }
        }
    }
}
