import SwiftUI

// The PC and the master sets (docs/08-ui-direction.md, The PC and Master sets). Both hold items that are out of the
// regular Inventory tabs.

/// The PC: sealed product, raw cards, and slabs that the player collects. A PC item can go to a show or a meet, and
/// every deal on it carries the PC premium.
/// One row of the PC: a stack of cards or a stack of sealed product.
private enum PCUnit: Identifiable {
    case card(ItemStack<OwnedCard>)
    case sealed(ItemStack<SealedItem>)

    var id: UUID {
        switch self {
        case .card(let s): s.id
        case .sealed(let s): s.id
        }
    }

    var setSlug: String {
        switch self {
        case .card(let s): s.items[0].setSlug
        case .sealed(let s): s.items[0].setSlug
        }
    }

    var itemCount: Int {
        switch self {
        case .card(let s): s.items.count
        case .sealed(let s): s.items.count
        }
    }
}

struct PCSection: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let selecting: Bool
    @Binding var selection: Set<UUID>

    var body: some View {
        let sealed = store.data.sealed.filter(\.pc).sorted(byKey: { store.seenPrice(of: $0) }, by: >)
        let cards = (store.data.slabs + store.data.raw).filter(\.pc).sorted(byKey: \.seen, by: >)
        VStack(spacing: 0) {
            if sealed.isEmpty && cards.isEmpty {
                EmptyTab(text: "Your PC is empty. Select items in Inventory and tap PC. PC items can go to shows and meets, "
                             + "and every deal on them carries a \(Int((Balance.pcPremium - 1) * 100))% premium.")
            }
            // Every PC item shows in its set, newest set first. Value sorts each set. A stack sorts by its total, as its row shows.
            let units: [PCUnit] = stacks(cards, key: store.stackKey).sorted(byKey: { $0.items.reduce(0) { $0 + $1.seen } }, by: >).map { .card($0) }
                + stacks(sealed, key: store.stackKey).sorted(byKey: { $0.items.reduce(0) { $0 + store.seenPrice(of: $1) } }, by: >).map { .sealed($0) }
            SetSections(items: units, list: "pc", slug: \.setSlug, count: \.itemCount) { unit in
                switch unit {
                case .card(let stack):
                    row(stack.ids, route: .card(stack.id)) { CardRow(card: stack.items[0], count: stack.items.count) }
                case .sealed(let stack):
                    row(stack.ids, route: .sealed(stack.id)) {
                        SealedRow(item: stack.items[0], market: store.seenPrice(of: stack.items[0]), count: stack.items.count,
                                  paid: stack.items.reduce(0) { $0 + $1.paid })
                    }
                }
            }
        }
        .background(Theme.surface)
        .framed()
    }

    private func row<Content: View>(_ ids: Set<UUID>, route: AppRoute, @ViewBuilder content: () -> Content) -> some View {
        let chosen = ids.isSubset(of: selection)
        return ZoomButton(action: {
            if selecting {
                if chosen { selection.subtract(ids) } else { selection.formUnion(ids) }
            } else {
                nav.path.append(route)
            }
        }) {
            HStack(spacing: 10) {
                if selecting {
                    Image(systemName: chosen ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(chosen ? Theme.cyan : Theme.muted)
                }
                content()
            }
            .padding(12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }
}

/// The master sets that the player started, with the progress of each. "Start a master set" opens the set picker.
struct MasterSetsSection: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @State private var picking = false
    @State private var pickingPokemon = false
    @State private var pickingTheme = false

    var body: some View {
        let sets = store.startedMasterSets
        let pokemon = store.pokemonBinderProgressList
        let themes = store.themeBinderProgressList
        let ready = store.masterSetAddCounts()
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                Button { picking = true } label: {
                    Text("+ Set").lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity)
                }
                .primaryButton()
                Button { pickingPokemon = true } label: {
                    Text("+ Pokémon").lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
                Button { pickingTheme = true } label: {
                    Text("+ Theme").lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
            }
            .controlSize(.large)
            if !sets.isEmpty || !pokemon.isEmpty || !themes.isEmpty {
                let hunt = store.masterHunt
                ZoomLink(to: .huntList(nil)) {
                    ChevronRow(icon: "scope", title: "Hunt list", detail: "\(hunt.missing.count) to go · \(hunt.held.count) in inventory")
                        .padding(12)
                        .background(Theme.surface)
                        .framed()
                }
                .buttonStyle(.plain)
            }
            VStack(spacing: 0) {
                if sets.isEmpty && pokemon.isEmpty && themes.isEmpty {
                    EmptyTab(text: "A master set holds one copy of every print in a set, with each variant. "
                                 + "Tap Start a master set and pick a set.")
                }
                ForEach(sets) { progress in
                    ZoomLink(to: .masterSet(progress.slug)) {
                        MasterSetRow(progress: progress, completed: store.isMasterSetCompleted(progress.slug),
                                     ready: ready[progress.slug] ?? 0)
                            .padding(12)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
                }
                ForEach(pokemon) { progress in
                    ZoomLink(to: .pokemonBinder(progress.dex)) {
                        PokemonBinderRow(progress: progress, completed: store.isPokemonBinderCompleted(progress.dex),
                                         ready: store.pokemonBinderSpares(progress.dex).count)
                            .padding(12)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
                }
                ForEach(themes) { progress in
                    ZoomLink(to: .themeBinder(progress.key)) {
                        BinderProgressRow(title: "\(progress.key) master set", have: progress.have, total: progress.total, value: progress.value,
                                          completed: store.isThemeBinderCompleted(progress.key), ready: store.binderSpares(.theme(progress.key)).count)
                            .padding(12)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
                }
            }
            .background(Theme.surface)
            .framed()
        }
        #if DEBUG
        // Screenshot aid: `-pickset` opens the set picker.
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-pickset") { picking = true } }
        #endif
        .sheet(isPresented: $pickingTheme) {
            StartThemeBinderSheet { key in
                pickingTheme = false
                nav.path.append(.themeBinder(key))
            }
        }
        .sheet(isPresented: $pickingPokemon) {
            StartPokemonBinderSheet { dex in
                pickingPokemon = false
                nav.path.append(.pokemonBinder(dex))
            }
        }
        .sheet(isPresented: $picking) {
            StartMasterSetSheet { slug in
                store.startMasterSet(slug)
                picking = false
                nav.path.append(.masterSet(slug))
            }
        }
    }
}

/// The set picker for a new master set. Each set shows how many of its prints the player owns. The sets with the
/// most prints owned come first.
struct StartMasterSetSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let start: (String) -> Void
    @State private var search = ""

    var body: some View {
        let owned = store.ownedPrintsBySet
        let started = store.startedMasterSetSlugs
        let sets = SetLibrary.index
            .filter { !started.contains($0.slug) && $0.prints > 0 }
            .filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) || $0.series.localizedCaseInsensitiveContains(search) }
        let withCards = sets.filter { owned[$0.slug, default: 0] > 0 }
            .sorted { fraction($0, owned) != fraction($1, owned) ? fraction($0, owned) > fraction($1, owned) : ($0.release ?? "") > ($1.release ?? "") }
        let others = sets.filter { owned[$0.slug, default: 0] == 0 }.sorted { ($0.release ?? "") > ($1.release ?? "") }
        NavigationStack {
            List {
                if !withCards.isEmpty {
                    Section("You own cards from these sets") {
                        ForEach(withCards, id: \.slug) { row($0, have: owned[$0.slug, default: 0]) }
                    }
                    .listRowBackground(Theme.surface)
                }
                if !others.isEmpty {
                    Section("Other sets") {
                        ForEach(others, id: \.slug) { row($0, have: 0) }
                    }
                    .listRowBackground(Theme.surface)
                }
                if withCards.isEmpty && others.isEmpty {
                    Text(search.isEmpty ? "You started a master set for every set." : "No set matches \"\(search)\".")
                        .foregroundStyle(Theme.muted)
                }
            }
            .navyForm()
            .searchable(text: $search, prompt: "Set or series")
            .navigationTitle("Start a master set")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }

    private func fraction(_ set: SetInfo, _ owned: [String: Int]) -> Double {
        Double(owned[set.slug, default: 0]) / Double(max(set.prints, 1))
    }

    private func row(_ set: SetInfo, have: Int) -> some View {
        Button { start(set.slug) } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(set.name).font(.subheadline.weight(.medium)).lineLimit(1)
                    Spacer()
                    Text("\(have) of \(set.prints)")
                        .font(.subheadline.monospacedDigit().weight(.semibold))
                        .foregroundStyle(have > 0 ? Theme.cyan : Theme.muted)
                }
                Text("\(set.series) ·\u{00A0}\(String(set.year))").font(.caption).foregroundStyle(Theme.muted)
                if have > 0 {
                    ProgressView(value: Double(have), total: Double(max(set.prints, 1))).tint(Theme.cyan)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(Theme.surface)
    }
}

/// "5 TO ADD": cards that you own and the binder can take now.
struct ReadyTag: View {
    let count: Int
    var body: some View { Tag(text: "\(count) TO ADD", color: Theme.green) }
}

struct MasterSetRow: View {
    let progress: MasterSetProgress
    let completed: Bool
    /// Cards that "Add all" would add now. The list of sets passes it. The detail screen has its own button.
    var ready = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(SetLibrary.set(progress.slug).name).font(.subheadline.weight(.medium)).lineLimit(1)
                if completed { Tag(text: progress.complete ? "COMPLETE" : "COMPLETED ONCE", color: Theme.green) }
                if ready > 0 { ReadyTag(count: ready) }
                Spacer()
                Text(money(progress.value)).font(.subheadline.monospaced().weight(.semibold))
            }
            ProgressView(value: Double(progress.have), total: Double(max(progress.total, 1)))
                .tint(progress.complete ? Theme.green : Theme.cyan)
            Text("\(progress.have) of \(progress.total) prints")
                .font(.caption.monospacedDigit())
                .foregroundStyle(Theme.muted)
        }
    }
}

struct PokemonBinderRow: View {
    let progress: PokemonBinderProgress
    let completed: Bool
    var ready = 0

    var body: some View {
        BinderProgressRow(title: "\(Pokedex.name(progress.dex)) master set", have: progress.have, total: progress.total,
                          value: progress.value, completed: completed, ready: ready)
    }
}

/// One row of a Pokémon binder or a theme binder: the name, the value, the progress bar, and the count.
struct BinderProgressRow: View {
    let title: String
    let have: Int
    let total: Int
    let value: Double
    let completed: Bool
    var ready = 0

    var body: some View {
        let complete = total > 0 && have >= total
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.subheadline.weight(.medium)).lineLimit(1)
                if completed { Tag(text: complete ? "COMPLETE" : "COMPLETED ONCE", color: Theme.green) }
                if ready > 0 { ReadyTag(count: ready) }
                Spacer()
                Text(money(value)).font(.subheadline.monospaced().weight(.semibold))
            }
            ProgressView(value: Double(have), total: Double(max(total, 1)))
                .tint(complete ? Theme.green : Theme.cyan)
            Text("\(have) of \(total) prints")
                .font(.caption.monospacedDigit())
                .foregroundStyle(Theme.muted)
        }
    }
}

/// One master set binder: a slot for each print. A filled slot shows the card. An empty slot shows the print dimmed.
struct MasterSetDetailView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let slug: String
    @State private var missingOnly = false
    @State private var confirmAddAll = false
    @State private var confirmStop = false
    @AppStorage("binderAsBook") private var asBook = true

    var body: some View {
        let progress = store.masterSetProgress(slug)
        let slots = MasterSet.slots(slug)
        let filled = Dictionary(store.masterSetCards(slug: slug).map { ($0.masterKey, $0) },
                                uniquingKeysWith: { a, _ in a })
        // A free copy in the regular Inventory or the PC that can fill an empty slot.
        let spareList = store.masterSetSpares(slug)
        let spares = Dictionary(spareList.map { ($0.masterKey, $0) }, uniquingKeysWith: { a, _ in a })
        // Bulk cards fill the slots that no copy in Inventory fills.
        let bulkList = store.masterSetBulkSpares(slug, after: spareList)
        let bulkSpares = Dictionary(bulkList.map { ($0.key, $0) }, uniquingKeysWith: { a, _ in a })
        ScrollView {
            VStack(spacing: 14) {
                MasterSetRow(progress: progress, completed: store.isMasterSetCompleted(slug))
                    .padding(12)
                    .background(Theme.surface)
                    .framed()
                if !asBook { actions(spareList, bulkList) }
                Picker("View", selection: $asBook) {
                    Text("Binder").tag(true)
                    Text("Grid").tag(false)
                }
                .adaptiveSegmented()
                Toggle("Missing prints only", isOn: $missingOnly).font(.subheadline)
                let shown = missingOnly ? slots.filter { filled[MasterSet.key($0)] == nil } : slots
                if asBook {
                    BinderBook(items: shown.map { print in
                        let key = MasterSet.key(print)
                        let card = filled[key]
                        let owned = card == nil ? spares[key] : nil
                        let inBulk = card == nil && owned == nil ? bulkSpares[key] : nil
                        return BinderBookItem(
                            id: key, name: print.name, image: print.image, caption: "\(print.num)\n\(bookVariant(print.variant))", filled: card != nil,
                            tag: card?.grade?.label ?? (owned != nil ? "OWNED" : inBulk != nil ? "IN BULK" : nil),
                            tagColor: owned != nil ? Theme.green : inBulk != nil ? Theme.orange : Theme.cyan,
                            open: {
                                if let card { nav.path.append(.card(card.id)) } else if let owned { nav.path.append(.card(owned.id)) }
                                else if let inBulk { nav.path.append(.bulk(inBulk.groupID)) }
                            })
                    })
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8, alignment: .top)], spacing: 10) {
                        ForEach(shown, id: \.self) { print in
                            let card = filled[MasterSet.key(print)]
                            let owned = card == nil ? spares[MasterSet.key(print)] : nil
                            let inBulk = card == nil && owned == nil ? bulkSpares[MasterSet.key(print)] : nil
                            ZoomButton(action: {
                                if let card { nav.path.append(.card(card.id)) } else if let owned { nav.path.append(.card(owned.id)) }
                                else if let inBulk { nav.path.append(.bulk(inBulk.groupID)) }
                            }) {
                                VStack(spacing: 3) {
                                    RemoteCardImage(url: print.image.flatMap(URL.init(string:)), name: print.name)
                                        .aspectRatio(63.0 / 88.0, contentMode: .fit)
                                        .clipShape(RoundedRectangle(cornerRadius: 5))
                                        .opacity(card == nil ? 0.25 : 1)
                                        .overlay(alignment: .bottomTrailing) {
                                            if let grade = card?.grade { Tag(text: grade.label) } else if owned != nil { Tag(text: "OWNED", color: Theme.green) } else if inBulk != nil { Tag(text: "IN BULK", color: Theme.orange) }
                                        }
                                    Text(print.num).font(.caption2.monospaced()).foregroundStyle(Theme.muted)
                                    Text(print.variant).font(.caption2).foregroundStyle(Theme.muted).lineLimit(2).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if asBook { actions(spareList, bulkList) }
                Text("An empty slot with OWNED: you have a free copy in Inventory or the PC. Tap Add all, or open the card and tap Master set.")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                if store.isMasterSetStarted(slug) {
                    Button(role: .destructive) { confirmStop = true } label: {
                        Text("Stop this master set").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedTap)
                    .tint(Theme.orange)
                    .padding(.top, 8)
                    .confirmationDialog("Stop the \(SetLibrary.set(slug).name) master set?", isPresented: $confirmStop,
                                        titleVisibility: .visible) {
                        Button("Stop the master set", role: .destructive) {
                            store.stopMasterSet(slug)
                            if !nav.path.isEmpty { nav.path.removeLast() }
                        }
                        Button("Cancel") {}
                    } message: {
                        Text(stopMessage(cards: filled.count))
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Master set")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// A short variant name, so it fits under a binder pocket: "Reverse holo (Master Ball)" reads "Master Ball reverse".
    private func bookVariant(_ variant: String) -> String {
        let prefix = "Reverse holo ("
        guard variant.hasPrefix(prefix), variant.hasSuffix(")") else { return variant }
        return "\(variant.dropFirst(prefix.count).dropLast()) reverse"
    }

    /// The missing list and "Add all". The binder view shows them below the book, the grid view above the grid.
    @ViewBuilder private func actions(_ spareList: [OwnedCard], _ bulkList: [BulkSpare]) -> some View {
        let addCount = spareList.count + bulkList.count
        BinderMissingRow(ref: .set(slug))
        Button { confirmAddAll = true } label: {
            Label(addCount == 0 ? "No cards to add" : "Add all \(addCount) cards you own",
                  systemImage: "plus.rectangle.on.rectangle")
                .frame(maxWidth: .infinity)
        }
        .primaryButton()
        .controlSize(.large)
        .disabled(addCount == 0)
        .confirmationDialog("Add \(addCount) cards to the binder?", isPresented: $confirmAddAll,
                            titleVisibility: .visible) {
            Button("Add \(addCount) cards") {
                store.addToMasterSet(Set(spareList.map(\.id)))
                store.addBulkToMasterSet(bulkList)
            }
            Button("Cancel") {}
        } message: {
            Text(addAllMessage(spareList, bulk: bulkList.count))
        }
    }

    /// What stopping the set does: the binder empties, a completed set keeps its reward, and a chase series ends.
    private func stopMessage(cards: Int) -> String {
        var lines = ["The \(cards) card\(cards == 1 ? "" : "s") in the binder go\(cards == 1 ? "es" : "") back to your Inventory."]
        if store.isMasterSetCompleted(slug) { lines.append("You keep the reward for the completed set. It does not pay again.") }
        if store.masterSetSeries(for: .set(slug)) != nil {
            lines.append(store.isMasterSetCompleted(slug) ? "Your Master set chase series ends."
                         : "Your Master set chase series ends before its finale, and your followers notice.")
        }
        lines.append("You can start the set again later.")
        return lines.joined(separator: " ")
    }

    /// One copy goes in for each empty slot. The message says where the cards come from and what they are worth.
    private func addAllMessage(_ cards: [OwnedCard], bulk: Int) -> String {
        let pc = cards.filter(\.pc).count
        let slabs = cards.filter { $0.grade != nil }.count
        var lines = ["One copy of each missing print leaves Inventory. Market value \(money(cards.reduce(0) { $0 + $1.seen }))."]
        if bulk > 0 { lines.append("\(bulk) of the cards come from your bulk.") }
        if slabs > 0 { lines.append("\(slabs) of the cards \(slabs == 1 ? "is a slab" : "are slabs"). A raw copy goes in first when you have one.") }
        if pc > 0 { lines.append("\(pc) of the cards \(pc == 1 ? "comes" : "come") from your PC.") }
        lines.append("Display case cards stay in the display case.")
        return lines.joined(separator: " ")
    }
}

/// The price of a showcase card or sealed item: a text field, and how far it is over or under market (Model/Showcase.swift).
struct ShowcasePriceBox: View {
    @Environment(GameStore.self) private var store
    let id: UUID
    @State private var text = ""
    @FocusState private var typing: Bool

    init(card: OwnedCard) { id = card.id }
    init(sealed: SealedItem) { id = sealed.id }

    /// The price, the market the player sees, the spread, whether the player set the price, and whether it is in the store.
    /// Nil once the item leaves its case.
    private var now: (price: Double, market: Double, spread: Double, custom: Bool, inStore: Bool)? {
        if let card = store.card(id), card.inShowcase {
            return (store.showcasePrice(card), card.seenRealPrice, card.quoteSpread, card.showcasePrice != nil, GameStore.isInStore(card.status))
        }
        if let item = store.sealedItem(id), item.inShowcase {
            return (store.showcasePrice(sealed: item), store.seenRealPrice(of: item), item.quoteSpread, item.showcasePrice != nil,
                    GameStore.isInStore(item.status))
        }
        return nil
    }

    var body: some View {
        if let now { box(now) }
    }

    private func box(_ now: (price: Double, market: Double, spread: Double, custom: Bool, inStore: Bool)) -> some View {
        let price = now.price
        let market = now.market
        let share = market > 0 ? (price / market - 1) * 100 : 0
        let top = ((Balance.showcaseBuyerTop.upperBound - 1) * 100).rounded()
        return DetailBox(title: now.inStore ? "Store case price" : "Display case price") {
            HStack {
                Text("$").font(.body.monospaced()).foregroundStyle(Theme.muted)
                TextField("Price", text: $text)
                    .keyboardType(.decimalPad)
                    .font(.body.monospaced())
                    .focused($typing)
                // The decimal pad has no return key, so Set saves the price. Leaving the field saves it too.
                if let value = typed, abs(value - price) >= 0.005 {
                    Button("Set") { apply(); typing = false }
                        .font(.caption.weight(.semibold))
                        .buttonStyle(.borderless)
                } else if now.custom {
                    Button("Reset") {
                        store.setShowcasePrice(id, nil)
                        text = String(format: "%.2f", self.now?.price ?? price)
                    }
                    .font(.caption)
                    .buttonStyle(.borderless)
                }
            }
            Text(abs(share) < 0.5 ? "At market (\(quoteText(market, spread: now.spread)))"
                 : "\(Int(abs(share).rounded()))% \(share > 0 ? "over" : "under") market (\(quoteText(market, spread: now.spread)))")
                .font(.caption.monospacedDigit())
                .foregroundStyle(share > top + 0.5 ? Theme.orange : Theme.cyan)
            Text(share > top + 0.5
                 ? "Buyers pay at most \(Int(top))% over market. At this price, it does not sell."
                 : "Buyers pay at most \(Int(top))% over market. A higher price sells less often.")
                .font(.caption2).foregroundStyle(Theme.muted)
        }
        .onAppear { text = String(format: "%.2f", price) }
        .onChange(of: typing) { _, now in if !now { apply() } }
        .onDisappear(perform: apply)
    }

    /// The typed price. With a "." in the text, commas are group marks ("1,500.50"). With no ".", a comma followed by
    /// 1 or 2 digits is the decimal mark ("1500,50"), and other commas are group marks ("1,500").
    private var typed: Double? {
        var t = text.filter { $0.isNumber || $0 == "." || $0 == "," }
        if !t.contains("."), let comma = t.lastIndex(of: ","), (1...2).contains(t.distance(from: comma, to: t.endIndex) - 1) {
            t.replaceSubrange(comma...comma, with: ".")
        }
        guard let value = Double(t.filter { $0 != "," }), value > 0 else { return nil }
        return value
    }

    private func apply() {
        // The box closes when the item leaves its case: then it saves nothing.
        guard let value = typed, let now else { return }
        if abs(value - now.price) >= 0.005 { store.setShowcasePrice(id, value) }
    }
}

/// The showcase: the player's biggest cards, $1,000 or more each, in a lit case (docs/08-ui-direction.md, The showcase).
struct ShowcaseSection: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    /// The case the tab shows, when the player has both: the table showcase or the store showcase.
    @AppStorage("showcaseStoreCase") private var storeCase = false
    /// The tab of the store screen. The button below sets it to Setup (Hub/CardStoreView.swift).
    @AppStorage("storeTab") private var storeTab = "Today"

    var body: some View {
        let both = store.hasUpgrade(.showcaseCase) && store.hasStoreShowcase
        let showStore = store.hasStoreShowcase && (storeCase || !store.hasUpgrade(.showcaseCase))
        VStack(spacing: 14) {
            if both {
                Picker("Case", selection: $storeCase) {
                    Text("Display case").tag(false)
                    Text("Store case").tag(true)
                }
                .adaptiveSegmented()
            }
            if showStore {
                caseView(cards: store.storeShowcaseCards, sealed: store.storeShowcaseSealed, value: store.storeShowcaseValue,
                         note: "The store case sells at the store at each item's price, and brings more customers. An item in the store goes in where it is. A personal item moves to the store.",
                         candidates: (store.data.slabs + store.data.raw).filter { $0.seen >= Balance.showcaseMinValue && store.storeShowcaseBlock($0) == nil }.sorted(byKey: \.seen, by: >),
                         sealedCandidates: store.data.sealed.filter { store.seenPrice(of: $0) >= Balance.showcaseMinValue && store.storeShowcaseBlock(sealed: $0) == nil }
                            .sorted { store.seenPrice(of: $0) > store.seenPrice(of: $1) },
                         add: { store.addToStoreShowcase($0) }, addSealed: { store.addSealedToStoreShowcase($0) })
            } else if store.hasUpgrade(.showcaseCase) {
                caseView(cards: store.showcaseCards, sealed: store.showcaseSealed, value: store.showcaseValue,
                         note: "Bring the display case to a show for more visitors and whales. A whale can ask to buy an item at its price.",
                         candidates: (store.data.slabs + store.data.raw).filter { $0.seen >= Balance.showcaseMinValue && store.showcaseBlock($0) == nil }.sorted(byKey: \.seen, by: >),
                         sealedCandidates: store.data.sealed.filter { store.seenPrice(of: $0) >= Balance.showcaseMinValue && store.showcaseBlock(sealed: $0) == nil }
                            .sorted { store.seenPrice(of: $0) > store.seenPrice(of: $1) },
                         add: { store.addToShowcase($0) }, addSealed: { store.addSealedToShowcase($0) })
            } else {
                VStack(spacing: 10) {
                    EmptyTab(text: "The display case holds your biggest cards and sealed products: \(money(Balance.showcaseMinValue)) or more each. "
                                 + "Bring it to a table for more visitors, more whales, and followers. Buy the display case "
                                 + "(\(money(Balance.showcaseCost))) in Upgrades. With a store, the store case is on the store's Setup tab.")
                    ZoomLink(to: .upgrades) { Text("Open Upgrades") }
                        .buttonStyle(.borderedTap)
                        .padding(.bottom, store.cardStore == nil ? 16 : 0)
                    if store.cardStore != nil {
                        ZoomButton(action: {
                            storeTab = "Setup"
                            nav.path.append(.cardStore)
                        }) { Text("Open the store's Setup tab") }
                            .buttonStyle(.borderedTap)
                            .padding(.bottom, 16)
                    }
                }
                .background(Theme.surface)
                .framed()
            }
        }
    }

    /// The cards of the case in a grid of two columns.
    private func caseGrid(_ list: [OwnedCard]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 16) {
            ForEach(list) { card in
                ZoomLink(to: .card(card.id)) {
                    VStack(spacing: 6) {
                        CardOrSlab(image: card.print.image, name: card.print.name, grade: card.grade,
                                   subgrades: card.slabSubgrades, certID: card.id)
                            .aspectRatio(card.grade == nil ? 63.0 / 88.0 : SlabView.ratio, contentMode: .fit)
                            .protectionLook(card, reserve: true)
                            .shadow(color: Theme.cyan.opacity(0.35), radius: 10)
                        Text(card.print.name).font(.subheadline.weight(.medium)).lineLimit(1)
                        Text(card.grade?.label ?? card.condition.wear.short)
                            .font(.caption.monospacedDigit()).foregroundStyle(Theme.cyan)
                        Text(money(store.showcasePrice(card))).font(.subheadline.monospaced().weight(.semibold))
                        Text("mkt \(quoteText(card.seen, spread: card.quoteSpread))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// The sealed items of the case in a grid of two columns.
    private func sealedGrid(_ list: [SealedItem]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 16) {
            ForEach(list) { item in
                ZoomLink(to: .sealed(item.id)) {
                    VStack(spacing: 6) {
                        ProductImage(url: SetLibrary.product(item.productID, in: item.setSlug)?.image, setName: SetLibrary.set(item.setSlug).name)
                            .aspectRatio(1, contentMode: .fit)
                            .shadow(color: Theme.cyan.opacity(0.35), radius: 10)
                        Text(item.name).font(.subheadline.weight(.medium)).lineLimit(2).multilineTextAlignment(.center)
                        Text(item.isCase ? "Sealed case" : "Sealed").font(.caption).foregroundStyle(Theme.cyan)
                        Text(money(store.showcasePrice(sealed: item))).font(.subheadline.monospaced().weight(.semibold))
                        Text("mkt \(quoteText(store.seenPrice(of: item), spread: item.quoteSpread))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func caseView(cards: [OwnedCard], sealed: [SealedItem], value: Double, note: String, candidates: [OwnedCard],
                          sealedCandidates: [SealedItem], add: @escaping (UUID) -> Void, addSealed: @escaping (UUID) -> Void) -> some View {
        let used = cards.count + sealed.count
        return VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 0) {
                    StatCell(label: "Display case value", value: money(value))
                    StatCell(label: "Items", value: "\(used) of \(store.showcaseSlots)")
                }
                Text(note).font(.caption).foregroundStyle(Theme.muted)
            }
            .padding(12)
            .background(Theme.surface)
            .framed()
            if cards.isEmpty && sealed.isEmpty {
                EmptyTab(text: "The case is empty. Add a card or a sealed product of \(money(Balance.showcaseMinValue)) or more.")
                    .background(Theme.surface)
                    .framed()
            } else if !cards.isEmpty {
                // The case holds a few cards. From three, each set has a section with its own grid.
                if cards.count >= 3 {
                    let groups = SetLibrary.grouped(cards, by: \.setSlug)
                    FoldAllButton(list: "showcase.case", keys: groups.map { FoldKey.set($0.slug) })
                    ForEach(groups, id: \.slug) { group in
                        SetGroup(slug: group.slug, count: group.items.count, list: "showcase.case") { caseGrid(group.items) }
                    }
                } else {
                    caseGrid(cards)
                }
            }
            if !sealed.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Sealed ·\u{00A0}\(sealed.count)").font(.subheadline.weight(.semibold))
                    sealedGrid(sealed)
                }
            }
            if used > 0 {
                Text("Tap an item to set its price or take it out.").font(.caption).foregroundStyle(Theme.muted)
            }
            if !sealedCandidates.isEmpty, used < store.showcaseSlots {
                VStack(spacing: 0) {
                    Text("Sealed that can go in ·\u{00A0}\(sealedCandidates.count)").font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading).padding(12)
                    ForEach(sealedCandidates) { item in
                        HStack(spacing: 10) {
                            SealedRow(item: item, market: store.seenPrice(of: item))
                            Button("Add") { addSealed(item.id) }
                                .buttonStyle(.borderedTap)
                        }
                        .padding(12)
                        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
                    }
                }
                .background(Theme.surface)
                .framed()
            }
            if !candidates.isEmpty, used < store.showcaseSlots {
                VStack(spacing: 0) {
                    Text("Cards that can go in ·\u{00A0}\(candidates.count)").font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading).padding(12)
                    SetSections(items: candidates, list: "showcase", slug: \.setSlug) { card in
                        HStack(spacing: 10) {
                            CardRow(card: card)
                            Button("Add") { add(card.id) }
                                .buttonStyle(.borderedTap)
                        }
                        .padding(12)
                        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
                    }
                }
                .background(Theme.surface)
                .framed()
            }
        }
    }
}
