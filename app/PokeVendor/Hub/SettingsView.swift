import SwiftUI

/// Settings: the default rip mode and the stop rule (docs/18-ripping.md, Picking the mode; The stop rule).
struct SettingsView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @State private var slug: String?
    @State private var search = ""
    @State private var resetting = false
    @State private var businessName = ""

    private func link(_ title: String, icon: String, detail: String?, to route: AppRoute) -> some View {
        ZoomLink(to: route) {
            AdaptiveRow {
                Label(title, systemImage: icon)
                Spacer(minLength: 0)
                HStack {
                    if let detail { Text(detail).font(.caption).foregroundStyle(Theme.muted).lineLimit(1) }
                    Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
                }
            }
        }
    }

    var body: some View {
        let rule = store.data.settings.stopRule
        Form {
            Section {
                ZoomLink(to: .upgrades) {
                    AdaptiveRow {
                        Label("Upgrades", systemImage: "wrench.and.screwdriver")
                        Spacer(minLength: 0)
                        HStack {
                            Text("\(store.upgradesOwned) owned").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                            Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
                        }
                    }
                }
            }
            .listRowBackground(Theme.surface)
            // How long the player has played, and the vending machines. The hub shows a Vending tile after the first machine (docs/08-ui-direction.md).
            // The business name and business cards (Model/BusinessName.swift).
            Section {
                TextField(store.data.businessName ?? "Name your business", text: $businessName)
                    .textInputAutocapitalization(.words)
                let nameBlock = store.businessNameBlock(businessName)
                Button {
                    if store.setBusinessName(businessName) { businessName = "" }
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.businessNameFee > 0 ? "Rename ·\u{00A0}\(money(store.businessNameFee))" : "Save the name ·\u{00A0}free")
                        if let nameBlock { Text(nameBlock).font(.caption).foregroundStyle(Theme.muted) }
                    }
                }
                .disabled(nameBlock != nil)
                if !store.data.gallery.titles.isEmpty {
                    Picker("Title on your card", selection: Binding(get: { store.data.gallery.title }, set: { store.showTitle($0) })) {
                        Text("None").tag(String?.none)
                        ForEach(store.data.gallery.titles, id: \.self) { Text($0).tag(String?.some($0)) }
                    }
                }
                link("Business cards", icon: "person.text.rectangle", detail: "\(store.supplyCount(.businessCard)) in hand", to: .supplies)
            } header: {
                Text("Your business")
            } footer: {
                Text("The name shows on the hub, your social account, and the store sign when you lease. The first name is free. A rename costs \(money(Balance.businessRenameFee)). Business cards cost \(money(SupplyItem.businessCard.packPrice)) for \(SupplyItem.businessCard.packSize). Buyers at your table and shipped orders get one, and they keep in touch more often.")
            }
            .listRowBackground(Theme.surface)
            Section("Your game") {
                HStack {
                    Text("Played")
                    Spacer()
                    Text("Day \(store.day + 1) ·\u{00A0}Week \(store.week)").font(.subheadline.monospacedDigit()).foregroundStyle(Theme.muted)
                }
                link("Rented space", icon: "square.grid.2x2", detail: store.data.rentals.isEmpty ? nil : "\(store.data.rentals.count) rented", to: .rentals)
                link("Vending machines", icon: "cabinet", detail: store.machines.isEmpty ? nil : "\(store.machines.filter { $0.host != nil }.count) placed", to: .vending)
            }
            .listRowBackground(Theme.surface)
            Section {
                Picker("Rip mode", selection: Binding(get: { store.data.settings.ripMode }, set: { store.setRipMode($0) })) {
                    ForEach(RipMode.allCases, id: \.self) { Text($0.label).tag($0) }
                }
                .adaptiveSegmented()
                Text(store.data.settings.ripMode.detail).font(.caption).foregroundStyle(Theme.muted)
            } header: {
                Text("Default rip mode")
            } footer: {
                Text("The rip screen has the same control. A change there is for that rip only.")
            }
            .listRowBackground(Theme.surface)
            Section {
                Toggle("Stop on a dollar amount", isOn: Binding(get: { rule.dollar != nil },
                                                                set: { store.setStopDollar($0 ? Balance.defaultStopDollar : nil) }))
                if let dollar = rule.dollar {
                    HStack {
                        Slider(value: Binding(get: { dollar }, set: { store.setStopDollar($0) }), in: 1...200, step: 1)
                        Text(money(dollar)).font(.body.monospaced()).frame(width: 70, alignment: .trailing)
                    }
                }
            } header: {
                Text("Stop rule ·\u{00A0}dollar amount")
            } footer: {
                Text("Fast and Sift stop on a card worth this much or more. It applies to every set.")
            }
            .listRowBackground(Theme.surface)
            Section {
                Toggle("Stop on rarities", isOn: Binding(get: { rule.raritiesOn }, set: { store.setRaritiesOn($0) }))
                if rule.raritiesOn {
                    ForEach(ownedSets, id: \.slug) { info in
                        setRow(info)
                    }
                }
            } header: {
                Text("Stop rule ·\u{00A0}rarities ·\u{00A0}your sets")
            } footer: {
                Text(rule.isEmpty ? "Both parts are off. Sift runs straight to the summary, and Fast never stops."
                     : "Pick the rarities that stop the rip, for each set. With no rarities picked, a hit stops it: rare or higher, or $1.00 or more. A rip always stops on a resealed pack.")
            }
            .listRowBackground(Theme.surface)
            if rule.raritiesOn {
                Section("All sets") {
                    TextField("Search sets", text: $search)
                    ForEach(allSets, id: \.slug) { info in
                        setRow(info)
                    }
                }
                .listRowBackground(Theme.surface)
            }
            Section {
                link("House Rules", icon: "slider.horizontal.3",
                     detail: store.data.houseRules.picked.isEmpty ? "All default" : "\(store.data.houseRules.picked.count) changed", to: .houseRules)
            } footer: {
                Text("Tune the economy of the game.")
            }
            .listRowBackground(Theme.surface)
            Section {
                Button("Reset save", role: .destructive) { resetting = true }
            } header: {
                Text("Save")
            } footer: {
                Text("Deletes this run and starts again on Day 1. The rip mode, the stop rule, and the payment rules go back to the defaults. The House Rules stay.")
            }
            .listRowBackground(Theme.surface)
        }
        .navyForm()
        .confirmationDialog("Reset your save?", isPresented: $resetting, titleVisibility: .visible) {
            Button("Delete this run and start again", role: .destructive) {
                store.resetSave()
                nav.path = []
            }
            Button("Cancel") {}
        } message: {
            Text("Day \(store.day + 1) (\(store.date.text), \(String(store.date.year))), \(money(store.cash)) cash. The new run starts on Monday, January 1. You cannot undo this.")
        }
        .navyForm()
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: Binding(get: { slug.map { SlugBox(slug: $0) } }, set: { slug = $0?.slug })) { box in
            StopRuleSheet(slug: box.slug)
        }
    }

    private struct SlugBox: Identifiable {
        let slug: String
        var id: String { slug }
    }

    private var ownedSets: [SetInfo] {
        let slugs = Set(store.data.sealed.flatMap { store.packSlugs(of: $0) })
        return SetLibrary.index.filter { slugs.contains($0.slug) }.sorted { ($0.release ?? "") > ($1.release ?? "") }
    }

    private var allSets: [SetInfo] {
        let sorted = SetLibrary.index.sorted { ($0.release ?? "") > ($1.release ?? "") }
        guard !search.isEmpty else { return Array(sorted.prefix(20)) }
        return sorted.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    private func setRow(_ info: SetInfo) -> some View {
        let picked = store.data.settings.stopRule.entries(for: info.slug)
        return Button { slug = info.slug } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(info.name).foregroundStyle(Theme.text)
                    Text(picked.isEmpty ? "Hits stop the rip" : "\(picked.count) rarit\(picked.count == 1 ? "y" : "ies") picked")
                        .font(.caption).foregroundStyle(picked.isEmpty ? Theme.muted : Theme.cyan)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }
}

/// The rarity ladder of one set, most common first. Tap an entry to pick it, or "or higher" to pick it and
/// every rarer one (docs/18-ripping.md, The stop rule).
struct StopRuleSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let slug: String

    var body: some View {
        let ladder = SetLibrary.ladder(slug)
        let picked = store.data.settings.stopRule.entries(for: slug)
        NavigationStack {
            List {
                Section {
                    Text(picked.isEmpty ? "No rarities picked. A hit stops the rip: rare or higher, or $1.00 or more."
                                        : "The rip stops on \(picked.count) of \(ladder.entries.count) entries.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    if !picked.isEmpty {
                        Button("Clear") { store.setStopEntries([], for: slug) }
                    }
                }
                .listRowBackground(Theme.surface)
                Section("Most common first") {
                    ForEach(ladder.entries, id: \.self) { entry in
                        HStack {
                            Button {
                                var set = picked
                                if set.contains(entry) { set.remove(entry) } else { set.insert(entry) }
                                store.setStopEntries(ladder.entries.filter { set.contains($0) }, for: slug)
                            } label: {
                                HStack {
                                    Image(systemName: picked.contains(entry) ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(picked.contains(entry) ? Theme.cyan : Theme.muted)
                                    Text(entry).foregroundStyle(Theme.text)
                                }
                            }
                            .buttonStyle(.plain)
                            Spacer()
                            if entry != ladder.entries.last {
                                Button("or higher") {
                                    let set = picked.union(ladder.orHigher(entry))
                                    store.setStopEntries(ladder.entries.filter { set.contains($0) }, for: slug)
                                }
                                .buttonStyle(PillStyle())
                                .font(.caption)
                            }
                        }
                    }
                }
                .listRowBackground(Theme.surface)
            }
            .navyForm()
            .navigationTitle(SetLibrary.info(slug)?.name ?? slug)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
