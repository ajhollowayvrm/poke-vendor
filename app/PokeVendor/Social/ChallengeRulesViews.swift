import SwiftUI

/// The rule fields of a challenge start: the rarity floor, promos, and pulls only (docs/59-wheel-challenges.md).
/// A master set chase on a set has no promos, so `showsPromos` is false there.
struct ChallengeRulesFields: View {
    @Binding var rules: ChallengeRules
    var showsPromos = true
    /// A challenge on a Pokémon binder has no floor: the binder sets it.
    var showsFloor = true
    /// Pulls only and wheel mode belong to a challenge. A binder start does not show them.
    var showsChallenge = true
    /// Wheel mode needs a Pokémon or a set. A challenge on a theme binder has none.
    var showsWheel = true

    var body: some View {
        if showsFloor {
            Picker("Rarity floor", selection: $rules.floor) {
                ForEach(RarityFloor.options, id: \.self) { Text($0).tag($0) }
            }
        }
        if showsPromos {
            Toggle("Promos count", isOn: $rules.promos)
        }
        if showsChallenge {
            Toggle("Pulls only", isOn: $rules.pullsOnly)
            if showsWheel {
                Toggle("Wheel mode", isOn: Binding(get: { rules.wheel != nil }, set: { rules.wheel = $0 ? (rules.wheel ?? .to10) : nil }))
            }
        }
        if showsChallenge, showsWheel, let range = rules.wheel {
            Picker("Pack range", selection: Binding(get: { range }, set: { rules.wheel = $0 })) {
                ForEach(PackRange.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            Text(range == .tillHit
                 ? "Each episode, open every pack in hand that counts. A wheel picks the target."
                 : "Each episode, a wheel picks the number of packs. Another wheel picks the target.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
    }
}

/// A search field and the matching Pokémon, each with the number of cards under the rules.
struct PokemonPicker: View {
    @Binding var selection: Int?
    let rules: ChallengeRules
    @State private var query = ""

    var body: some View {
        TextField("Search a Pokémon", text: $query)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        ForEach(Pokedex.search(query, rules: rules), id: \.self) { dex in
            Button { selection = dex } label: {
                HStack {
                    Text(Pokedex.name(dex)).font(.subheadline)
                    Spacer()
                    Text("\(Pokedex.slotCount(dex, rules: rules)) cards").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    if selection == dex { Image(systemName: "checkmark").foregroundStyle(Theme.green) }
                }
            }
            .buttonStyle(.plain)
        }
        if let selection {
            let size = Pokedex.slotCount(selection, rules: rules)
            Text("\(Pokedex.name(selection)): \(size) card\(size == 1 ? "" : "s") to get.\(size == 0 ? " No card fits the rules." : "")")
                .font(.caption)
                .foregroundStyle(size == 0 ? Theme.orange : Theme.text)
        }
    }
}

/// The slots of the running Pokémon master set: each set with its cards, got or missing.
struct PokemonSetSheet: View {
    /// The challenge to show. Nil: the first Pokémon master set challenge.
    var seriesID: UUID?
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var missingOnly = false
    @State private var groups: [(slug: String, slots: [PokemonSlot])]?

    private static let promoGroup = "promo"

    var body: some View {
        NavigationStack {
            if let s = seriesID.flatMap(store.series(id:)) ?? store.pokemonSetSeries(), s.isSlotSet {
                let got = s.slotGot ?? [:]
                let rules = s.challengeRules
                List {
                    Toggle("Missing only", isOn: $missingOnly).listRowBackground(Theme.surface)
                    if let groups {
                        ForEach(groups, id: \.slug) { group in
                            let filled = group.slots.filter { got[$0.key] != nil }.count
                            if !missingOnly || filled < group.slots.count {
                                Section {
                                    ForEach(group.slots.filter { !missingOnly || got[$0.key] == nil }) { slot in
                                        HStack {
                                            Text("\(slot.print.num) ·\u{00A0}\(slot.print.name)").font(.subheadline).lineLimit(1)
                                            Spacer()
                                            Text([slot.print.rarityCode, slot.print.variantShort].filter { !$0.isEmpty }.joined(separator: " ·\u{00A0}")).font(.caption2).foregroundStyle(Theme.muted).lineLimit(1)
                                            if let pulled = got[slot.key] {
                                                Text(pulled ? "pulled" : "bought").font(.caption).foregroundStyle(pulled ? Theme.green : Theme.cyan)
                                            } else {
                                                Text("missing").font(.caption).foregroundStyle(Theme.orange)
                                            }
                                        }
                                    }
                                } header: {
                                    Text("\(group.slug == Self.promoGroup ? "Product promos" : SetLibrary.info(group.slug)?.name ?? group.slug) ·\u{00A0}\(filled) of \(group.slots.count)")
                                }
                            }
                        }
                    } else {
                        ProgressView()
                    }
                }
                .navyForm()
                .navigationTitle("\(got.count) of \(store.pokemonSetSize(s))")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
                .task(id: s.id) {
                    // The set files of a Pokémon in many sets load slowly, so the list loads off the main thread.
                    let dex = s.dexPokemon
                    let theme = s.themeBinder.flatMap(BinderTheme.init(rawValue:))
                    let slots = await Task.detached { dex.map { Pokedex.slots(for: $0, rules: rules) } ?? theme?.slots ?? [] }.value
                    groups = SetLibrary.grouped(slots, by: { $0.slug ?? Self.promoGroup }).map { (slug: $0.slug, slots: $0.items) }
                }
            } else {
                Text("No Pokémon master set runs.")
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.background.ignoresSafeArea())
                    .navigationTitle("Pokémon master set")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            }
        }
    }
}
