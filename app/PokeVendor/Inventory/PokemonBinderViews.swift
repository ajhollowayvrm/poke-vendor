import SwiftUI

/// The picker for a new Pokémon master set. The player sets the rarity floor and the promos rule once. They set the slots.
struct StartPokemonBinderSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let start: (Int) -> Void
    @State private var rules = ChallengeRules()
    @State private var pokemon: Int?

    private var block: String? {
        guard let pokemon else { return "Pick a Pokémon." }
        if store.pokemonBinder(pokemon) != nil { return "You started this master set." }
        return Pokedex.slotCount(pokemon, rules: rules) == 0 ? "No card of this Pokémon fits the rules." : nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    PokemonPicker(selection: $pokemon, rules: rules)
                }
                .listRowBackground(Theme.surface)
                Section {
                    ChallengeRulesFields(rules: $rules, showsChallenge: false)
                } header: {
                    Text("Slots")
                } footer: {
                    Text("A slot is one print that shows the Pokémon: a TAG TEAM or a LEGEND card counts. With a rarity floor, only prints at or above it are slots. With promos on, a promo card of a product is a slot too. The rules do not change after the start.")
                }
                .listRowBackground(Theme.surface)
                if let block {
                    Text(block).foregroundStyle(Theme.orange).listRowBackground(Theme.surface)
                }
            }
            .navyForm()
            .navigationTitle("Pokémon master set")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start") {
                        guard let pokemon, store.startPokemonBinder(pokemon, rules: rules) else { return }
                        start(pokemon)
                    }
                    .disabled(block != nil)
                }
            }
        }
    }
}

/// The picker for a new theme master set. The theme sets the slots. The player picks one theme.
struct StartThemeBinderSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let start: (String) -> Void

    var body: some View {
        NavigationStack {
            List {
                ForEach(BinderTheme.allCases) { theme in
                    let started = store.themeBinder(theme.rawValue) != nil
                    Button {
                        guard store.startThemeBinder(theme) else { return }
                        start(theme.rawValue)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(theme.rawValue).font(.subheadline.weight(.semibold))
                                Spacer()
                                Text(started ? "STARTED" : "\(theme.slotCount) slots\(theme.tier == .long ? " · long" : "")").font(.caption.monospacedDigit()).foregroundStyle(started ? Theme.green : Theme.muted)
                            }
                            Text(theme.rule).font(.caption).foregroundStyle(Theme.muted)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(started)
                    .listRowBackground(Theme.surface)
                }
            }
            .navyForm()
            .navigationTitle("Theme master set")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}

/// One Pokémon binder or theme binder: a slot for each print that the binder counts. A filled slot shows the card. An empty slot shows the
/// print dimmed. The slot list reads the set files, so it loads off the main thread.
struct PokemonBinderView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let ref: BinderRef
    @State private var slots: [PokemonSlot]?
    @State private var missingOnly = false
    @State private var confirmAddAll = false
    @State private var confirmStop = false
    @AppStorage("binderAsBook") private var asBook = true

    private var rulesText: String {
        switch ref {
        case .pokemon(let dex):
            let binder = store.pokemonBinder(dex)
            return "Rarity floor: \(binder?.floor ?? RarityFloor.any). Promos \(binder?.promos == true ? "count" : "do not count")."
        case .theme(let key): return BinderTheme(rawValue: key)?.rule ?? ""
        case .set: return ""
        }
    }

    var body: some View {
        if let progress = store.binderProgress(ref), store.binderIsStarted(ref) {
            let filled = Dictionary(store.binderCards(ref).map { (store.pokemonSlotKey($0), $0) }, uniquingKeysWith: { a, _ in a })
            let spareList = store.binderSpares(ref)
            let spares = Dictionary(spareList.map { (store.pokemonSlotKey($0), $0) }, uniquingKeysWith: { a, _ in a })
            ScrollView {
                VStack(spacing: 14) {
                    BinderProgressRow(title: store.binderName(ref), have: progress.have, total: progress.total, value: progress.value,
                                      completed: store.isBinderCompleted(ref))
                        .padding(12)
                        .background(Theme.surface)
                        .framed()
                    if !asBook { actions(spareList) }
                    Picker("View", selection: $asBook) {
                        Text("Binder").tag(true)
                        Text("Grid").tag(false)
                    }
                    .adaptiveSegmented()
                    Toggle("Missing prints only", isOn: $missingOnly).font(.subheadline)
                    if let slots {
                        let shown = missingOnly ? slots.filter { filled[$0.key] == nil } : slots
                        if asBook {
                            BinderBook(items: shown.map { slot in
                                let card = filled[slot.key]
                                let owned = card == nil ? spares[slot.key] : nil
                                return BinderBookItem(
                                    id: slot.key, name: slot.print.name, image: slot.print.image,
                                    caption: "\(slot.print.num)\n\(slot.print.setName(slot.slug ?? ""))", filled: card != nil,
                                    tag: card?.grade?.label ?? (owned != nil ? "OWNED" : nil),
                                    tagColor: owned != nil ? Theme.green : Theme.cyan,
                                    open: {
                                        if let card { nav.path.append(.card(card.id)) } else if let owned { nav.path.append(.card(owned.id)) }
                                    })
                            })
                        } else {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8, alignment: .top)], spacing: 10) {
                                ForEach(shown) { slot in cell(slot, card: filled[slot.key], owned: filled[slot.key] == nil ? spares[slot.key] : nil) }
                            }
                        }
                    } else {
                        ProgressView().frame(maxWidth: .infinity).padding(.vertical, 30)
                    }
                    if asBook { actions(spareList) }
                    Text("An empty slot with OWNED: you have a free copy in Inventory or the PC. Tap Add all.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    Button(role: .destructive) { confirmStop = true } label: {
                        Text("Stop this master set").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedTap)
                    .tint(Theme.orange)
                    .padding(.top, 8)
                    .confirmationDialog("Stop the \(store.binderName(ref))?", isPresented: $confirmStop, titleVisibility: .visible) {
                        Button("Stop the master set", role: .destructive) {
                            store.stopBinder(ref)
                            if !nav.path.isEmpty { nav.path.removeLast() }
                        }
                        Button("Cancel") {}
                    } message: {
                        Text((filled.isEmpty ? "The binder is empty." : "The \(filled.count) card\(filled.count == 1 ? "" : "s") in the binder \(filled.count == 1 ? "goes" : "go") back to your Inventory.") + "\(store.masterSetSeries(for: ref) != nil ? " Your challenge on it ends." : "")")
                    }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Master set")
            .navigationBarTitleDisplayMode(.inline)
            .task(id: "\(store.binderRulesKey(ref))") {
                let ref = ref
                let rules = store.pokemonRules(ref)
                slots = await Task.detached {
                    switch ref {
                    case .pokemon(let dex): Pokedex.slots(for: dex, rules: rules)
                    case .theme(let key): BinderTheme(rawValue: key)?.slots ?? []
                    case .set: []
                    }
                }.value
            }
        } else {
            GoneView()
        }
    }

    /// The missing list, the rules, and "Add all". The binder view shows them below the book, the grid view above the grid.
    @ViewBuilder private func actions(_ spareList: [OwnedCard]) -> some View {
                BinderMissingRow(ref: ref)
                if case .theme(let key) = ref { BinderYieldBox(key: key) }
                Text(rulesText)
                    .font(.caption).foregroundStyle(Theme.muted).frame(maxWidth: .infinity, alignment: .leading)
                Button { confirmAddAll = true } label: {
                    Label(spareList.isEmpty ? "No cards to add" : "Add all \(spareList.count) cards you own", systemImage: "plus.rectangle.on.rectangle")
                        .frame(maxWidth: .infinity)
                }
                .primaryButton()
                .controlSize(.large)
                .disabled(spareList.isEmpty)
                .confirmationDialog("Add \(spareList.count) cards to the binder?", isPresented: $confirmAddAll, titleVisibility: .visible) {
                    Button("Add \(spareList.count) cards") { store.addToBinder(Set(spareList.map(\.id)), ref) }
                    Button("Cancel") {}
                } message: {
                    Text("One copy of each missing print leaves Inventory. Market value \(money(spareList.reduce(0) { $0 + $1.seen })). A raw copy goes in before a slab. Display case cards stay in the display case.")
                }
    }

    private func cell(_ slot: PokemonSlot, card: OwnedCard?, owned: OwnedCard?) -> some View {
        ZoomButton(action: {
            if let card { nav.path.append(.card(card.id)) } else if let owned { nav.path.append(.card(owned.id)) }
        }) {
            VStack(spacing: 3) {
                RemoteCardImage(url: slot.print.image.flatMap(URL.init(string:)), name: slot.print.name)
                    .aspectRatio(63.0 / 88.0, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .opacity(card == nil ? 0.25 : 1)
                    .overlay(alignment: .bottomTrailing) {
                        if let grade = card?.grade { Tag(text: grade.label) } else if owned != nil { Tag(text: "OWNED", color: Theme.green) }
                    }
                Text(slot.print.num).font(.caption2.monospaced()).foregroundStyle(Theme.muted)
                Text(slot.print.setName(slot.slug ?? "")).font(.caption2).foregroundStyle(Theme.muted).lineLimit(2)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
        }
        .buttonStyle(.plain)
    }
}
