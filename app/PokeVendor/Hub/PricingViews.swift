import SwiftUI

/// The doctrine editor (docs/WHOLE_GAME_EXPANSION_PLAN.md, section A). It opens on raw singles in person. Each other
/// category and the online group are behind a disclosure group.
struct PricingView: View {
    @Environment(GameStore.self) private var store
    @State private var open: Set<String> = [Self.key(.inPerson, .raw)]
    @State private var onlineOpen = false

    private static func key(_ group: PriceGroup, _ category: PriceCategory) -> String { group.rawValue + category.rawValue }

    var body: some View {
        Form {
            Section {
                ForEach(PriceCategory.allCases) { categoryGroup(.inPerson, $0) }
            } header: {
                Text("In person")
            } footer: {
                Text("The store shelf and the show table. The share says how many customers pay that price. The shelf follows the market each day.")
            }
            .listRowBackground(Theme.surface)
            Section {
                DisclosureGroup("Online", isExpanded: $onlineOpen) {
                    ForEach(PriceCategory.allCases) { categoryGroup(.online, $0) }
                }
            } footer: {
                Text("The first price of a new listing, and the price of a reprice sweep. A raw card on TCGplayer counts from the lowest listing. The others count from market.")
            }
            .listRowBackground(Theme.surface)
            Section {
                Toggle("Weekly sweep on Monday", isOn: Binding(get: { store.data.pricing.weeklySweep }, set: { store.setWeeklySweep($0) }))
                    .disabledWhy(store.data.pricing.weeklySweep ? nil : store.weeklySweepBlock)
            } footer: {
                Text("A clerk on duty reprices your listings each Monday with no confirm. It never changes a locked price, a kept item, an auction, or a listing with an open offer.")
            }
            .listRowBackground(Theme.surface)
        }
        .navyForm()
        .navigationTitle("Pricing rules")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func categoryGroup(_ group: PriceGroup, _ category: PriceCategory) -> some View {
        let key = Self.key(group, category)
        return DisclosureGroup(category.rawValue, isExpanded: Binding(get: { open.contains(key) },
                                                                     set: { if $0 { open.insert(key) } else { open.remove(key) } })) {
            if open.contains(key) {
                ForEach(PriceBand.allCases) { bandRow(group, category, $0) }
                Menu("Set all bands") {
                    Button("Default") { store.setPriceFactors(group, category, nil) }
                    ForEach(category == .sealed || category == .pack ? Balance.storeSealedPrices : Balance.storePrices, id: \.self) { p in
                        Button(CardStoreView.percent(p)) { store.setPriceFactors(group, category, p) }
                    }
                }
                .font(.subheadline)
            }
        }
    }

    private func bandRow(_ group: PriceGroup, _ category: PriceCategory, _ band: PriceBand) -> some View {
        let factor = store.data.pricing.factor(group, category, band)
        let own = store.data.pricing.own(group, category, band)
        return Stepper(value: Binding(get: { factor }, set: { store.setPriceFactor(group, category, band, ($0 * 100).rounded() / 100) }),
                       in: Balance.doctrineRange, step: Balance.doctrineStep) {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(band.label).font(.subheadline)
                    Spacer(minLength: 4)
                    Text("\(Int((factor * 100).rounded()))%").font(.body.monospacedDigit()).foregroundStyle(own == nil ? Theme.text : Theme.cyan)
                }
                Text(store.acceptText(group, category, factor: factor)).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
        }
    }
}

/// The reprice sweep: each listing that changes, the count, and the total change. The player confirms.
struct RepriceSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var rows: [RepriceRow]?

    var body: some View {
        let list = rows ?? []
        let change = list.reduce(0) { $0 + $1.new - $1.old }
        NavigationStack {
            List {
                Section {
                    if list.isEmpty {
                        Text("Each listing is within \(Int(Balance.sweepMinChange * 100))% of your pricing rules.").foregroundStyle(Theme.muted)
                    } else {
                        LabeledContent("Listings", value: "\(list.count)")
                        LabeledContent("Total change") { Text(signedMoney(change)).foregroundStyle(PriceChange.color(change)) }
                    }
                    Text("A listing keeps its end day. Locked prices, kept items, auctions, and listings with an open offer do not change.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                .listRowBackground(Theme.surface)
                SetListSections(title: "Changes", items: list, list: "reprice", slug: \.slug) { row in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(row.name).font(.subheadline.weight(.medium))
                        HStack {
                            Text(row.channel.rawValue).foregroundStyle(Theme.muted)
                            Spacer()
                            Text("\(money(row.old)) → \(money(row.new))").foregroundStyle(PriceChange.color(row.new - row.old))
                        }
                        .font(.caption.monospacedDigit())
                        CostLine(row.id, offer: store.saleNet(row.new, row.channel, id: row.id))
                    }
                }
            }
            .navyForm()
            .navigationTitle("Reprice listings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .contentMargins(.bottom, 24, for: .scrollContent)
            .safeAreaInset(edge: .bottom) {
                Button {
                    store.applyReprice(list)
                    dismiss()
                } label: {
                    Text(list.isEmpty ? "Nothing to reprice" : "Reprice \(list.count) ·\u{00A0}\(signedMoney(change))").frame(maxWidth: .infinity)
                }
                .primaryButton()
                .controlSize(.large)
                .disabled(list.isEmpty)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .pinnedFooter()
            }
            .onAppear { if rows == nil { rows = store.repriceRows() } }
        }
    }
}

/// The menu that locks the price of one item or a stack at a share of market.
struct PriceLockMenu<Label: View>: View {
    @Environment(GameStore.self) private var store
    let ids: Set<UUID>
    @ViewBuilder let label: () -> Label

    var body: some View {
        Menu {
            Button("Use my pricing rules") { store.setPriceLock(ids, nil) }
            ForEach(Balance.storeSlabPrices, id: \.self) { p in
                Button("Lock at \(CardStoreView.percent(p))") { store.setPriceLock(ids, p) }
            }
        } label: { label() }
    }
}
