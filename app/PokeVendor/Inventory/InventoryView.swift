import SwiftUI

/// The old Inventory tabs. Routes still name one: Sealed, Raw, and Slabs pick the type chip, Grading opens Away, and
/// Bulk opens the Collection.
enum InventoryTab: String, CaseIterable, Hashable {
    case sealed = "Sealed", raw = "Raw", slabs = "Slabs", bulk = "Bulk", grading = "At Grading"

    var label: String { self == .grading ? "Grading" : rawValue }
}

/// The type chips of Inventory (docs/66-inventory-by-place.md, Part 2).
enum ItemKind: String, CaseIterable, Hashable {
    case all = "All", sealed = "Sealed", raw = "Raw", slabs = "Slabs", packs = "Packs"
}

/// The owner filter. Only the Store place shows it, because only the store mixes the two owners.
enum OwnerFilter: String, CaseIterable, Hashable {
    case all = "All", player = "Yours", store = "Store stock"
}

extension OwnedCard {
}

enum SortOrder: String, CaseIterable {
    case psa10 = "PSA 10 price", newest = "Newest", value = "Highest value", setOrder = "Set order", condition = "Best condition"
}

/// An item that shows tags in Inventory: a card or a sealed product.
protocol Tagged {
    var id: UUID { get }
    var pc: Bool { get }
    var status: ItemStatus? { get }
    var fake: FakeTier? { get }
    var isKnownFake: Bool { get }
    var isVerified: Bool { get }
    /// A raw card that is worth much more as a PSA 10 (the "Grade candidates" filter).
    var isGradeCandidate: Bool { get }
}

extension SealedItem {
    var isGradeCandidate: Bool { false }
}

extension OwnedCard {
    /// A raw card with no status, whose PSA 10 price is at least 3 times its price now and at least $50 above it.
    var isGradeCandidate: Bool {
        guard grade == nil, status == nil, !isKnownFake, let ten = Quotes.withErrors(known: errorKnown, { Quotes.price(of: print, graded: "psa10") })
        else { return false }
        let now = seen
        return ten - now >= Balance.gradeCandidateGap && ten >= now * Balance.gradeCandidateMultiple
    }
}

extension OwnedCard: Tagged {}
extension SealedItem: Tagged {}

/// The Inventory filter: one tag or one status. The filter menu offers only the facts that are not a place (Listed,
/// Fake, Looks off, Verified). A route can start Inventory on any other filter, for example the hub's In progress chips.
enum InventoryFilter: String, CaseIterable, Hashable {
    case all = "All", free = "No status"
    case onTheWay = "On the way", arriving = "Arriving", atGrader = "At grader", authenticating = "Authenticating"
    case listed = "Listed", consigned = "Consigned", inStore = "In your store", atAuction = "At auction"
    case soldToViewer = "Sold to a viewer"
    case openedAtShop = "Opened ·\u{00A0}rip it"
    case inStorage = "In storage"
    case stockroom = "In the back room"
    case inPsaBox = "In your grading box"
    case rented = "In your rented case or booth"
    case inGiveaway = "In a giveaway"
    case inGiveawayPile = "In the giveaway pile"
    case inMysteryPool = "In a mystery pack"
    case gradeCandidates = "Grade candidates"
    case fake = "Fake", looksOff = "Looks off", verified = "Verified"

    /// The filters in the menu.
    static let menu: [InventoryFilter] = [.all, .listed, .gradeCandidates, .fake, .looksOff, .verified]

    /// The place that a route filter opens on. Nil: the filter stays a filter.
    var place: ItemPlace? {
        switch self {
        case .inStorage: .unit
        case .stockroom, .inStore: .store
        case .atGrader, .authenticating, .consigned, .atAuction, .rented: .away
        default: nil
        }
    }

    func matches(_ item: some Tagged) -> Bool {
        switch self {
        case .all: return true
        case .free: return item.status == nil
        case .fake: return item.isKnownFake
        case .gradeCandidates: return item.isGradeCandidate
        case .verified: return !item.isKnownFake && item.isVerified
        case .looksOff:
            guard !item.isKnownFake, !item.isVerified, let fake = item.fake else { return false }
            return Counterfeit.eyeballCatches(fake, id: item.id)
        default: break
        }
        switch item.status {
        case .onTheWay: return self == .onTheWay
        case .arriving: return self == .arriving
        case .atGrader, .heldAtGrader: return self == .atGrader
        case .atAuthenticator: return self == .authenticating
        case .listed: return self == .listed
        case .consigned: return self == .consigned
        case .inStore: return self == .inStore
        case .atAuctionHouse: return self == .atAuction
        case .soldToViewer, .inBreak: return self == .soldToViewer
        case .openedAtShop: return self == .openedAtShop
        case .inStorage, .shipFromStorage: return self == .inStorage
        case .stockroom: return self == .stockroom
        case .inPsaBox: return self == .inPsaBox
        case .rented: return self == .rented
        case .inGiveaway: return self == .inGiveaway
        case .inGiveawayPile: return self == .inGiveawayPile
        case .inMysteryPool: return self == .inMysteryPool
        case .onHold: return false
        case nil: return false
        }
    }

    /// The filter matches a listed item in the unit or the back room too: its listing is a field there.
    func matchesListing(_ listing: Listing?) -> Bool { self == .listed && listing != nil }
}

/// The order of a card inside its set, from its card number.
func setOrder(_ num: String) -> Int {
    // The RGB Rare cards (R/RGB, G/RGB, B/RGB) come after the numbered cards, in that order.
    if let i = ["R/RGB", "G/RGB", "B/RGB"].firstIndex(of: num) { return 10_000 + i }
    return Int(num.split(separator: "/").first ?? "") ?? 0
}

/// One group of rows in a place: a header and its sealed and card stacks.
private struct InvGroup: Identifiable {
    let id: String
    let title: String
    var note = ""
    var sealed: [ItemStack<SealedItem>] = []
    var cards: [ItemStack<OwnedCard>] = []
    var isEmpty: Bool { sealed.isEmpty && cards.isEmpty }
}

/// One row of a group: a stack of sealed product or a stack of cards.
private enum InvRow: Identifiable {
    case sealed(ItemStack<SealedItem>)
    case card(ItemStack<OwnedCard>)

    var id: UUID {
        switch self {
        case .sealed(let s): s.id
        case .card(let s): s.id
        }
    }

    var ids: Set<UUID> {
        switch self {
        case .sealed(let s): s.ids
        case .card(let s): s.ids
        }
    }

    var setSlug: String {
        switch self {
        case .sealed(let s): s.items[0].setSlug
        case .card(let s): s.items[0].setSlug
        }
    }

    var itemCount: Int {
        switch self {
        case .sealed(let s): s.items.count
        case .card(let s): s.items.count
        }
    }
}

/// One search result: a sealed item or a card.
private enum FoundRow: Identifiable {
    case sealed(SealedItem)
    case card(OwnedCard)

    var id: UUID {
        switch self {
        case .sealed(let i): i.id
        case .card(let c): c.id
        }
    }

    var setSlug: String {
        switch self {
        case .sealed(let i): i.setSlug
        case .card(let c): c.setSlug
        }
    }
}

/// The items of each place, scanned once for each body.
private struct PlacedScan {
    var sealed: [(item: SealedItem, at: ItemPlacement)] = []
    var cards: [(item: OwnedCard, at: ItemPlacement)] = []
    var counts: [ItemPlace: Int] = [:]
}

struct InventoryView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @AppStorage("inventoryPlace") private var savedPlace: String = ItemPlace.home.rawValue
    @State private var place: ItemPlace = .home
    @State private var kind: ItemKind
    @State private var ownerFilter: OwnerFilter = .all
    @State private var sort: SortOrder = .psa10
    @State private var filter: InventoryFilter = .all
    @State private var search = ""
    @State private var selecting = false
    @State private var selection: Set<UUID> = []
    @State private var sellIDs: SellRequest?
    @State private var repricing = false
    @State private var gradeIDs: GradeRequest?
    @State private var lotIDs: SellRequest?
    @State private var confirmBulk = false
    @State private var caseRequest: CaseRequest?
    @State private var caseSplit: CaseSplitRequest?
    /// The case that waits for the player to confirm that opening it loses its premium.
    @State private var confirmCaseID: UUID?
    @State private var confirmOpenAll = false
    @State private var moveRequest: MoveRequest?
    @State private var started = false

    /// The place that the route asks for. Nil: the place the player used last.
    private let startPlace: ItemPlace?
    /// A screen locked to one area of the store: the back room screen (Hub/BackRoomView.swift). Nil: the full inventory.
    private let area: StoreArea?

    init(startTab: InventoryTab = .sealed, filter: InventoryFilter = .all, area: StoreArea? = nil) {
        self.area = area
        let kind: ItemKind = switch startTab {
        case .sealed: .sealed
        case .raw: .raw
        case .slabs: .slabs
        case .bulk, .grading: .all
        }
        _kind = State(initialValue: area == nil ? kind : .all)
        _filter = State(initialValue: filter.place == nil ? filter : .all)
        // A route filter with no place of its own (Listed, On the way) is at home.
        startPlace = area != nil ? .store : startTab == .grading ? .away : filter.place ?? (filter == .all ? nil : .home)
    }

    var body: some View {
        let scan = placedScan
        let places = store.visiblePlaces(awayCount: scan.counts[.away] ?? 0)
        let here = shownPlace(scan)
        ScrollView {
            VStack(spacing: 14) {
                if area == nil { PortfolioHeader() } else { BackRoomTop() }
                if !search.isEmpty {
                    searchResults(scan)
                } else {
                    if area == nil, places.count > 1 {
                        // Bound to the place on screen: a hidden place (no unit, nothing away) never leaves the picker
                        // with no matching tag, which showed an empty menu at large text.
                        Picker("Place", selection: Binding(get: { here }, set: { place = $0 })) {
                            ForEach(places, id: \.self) { p in Text("\(p.rawValue) \(scan.counts[p] ?? 0)").tag(p) }
                        }
                        .adaptiveSegmented()
                    }
                    controls(here)
                    if area == nil { spaceRow(here, value: placeValue(scan, here)) }
                    if here == .home, kind == .raw || kind == .all, !store.psaBox.isEmpty {
                        PsaBoxBanner { bulk in gradeIDs = GradeRequest(ids: Set(store.psaBox.map(\.id)), bulk: bulk) }
                    }
                    // The grading finder looks at every place, so Home and the store both show the way in.
                    if here == .home || here == .store, kind == .raw || kind == .all { GradeFinderRow() }
                    if here == .away, !store.gradingBills.isEmpty { GradingBillsBox() }
                    if here == .store, area == nil, store.cardStore != nil {
                        ShelfPicture()
                        SetPollRow()
                    }
                    // Unopened mystery packs are at home (Inventory/HeldPacks.swift).
                    let packs = here == .home && area == nil ? shownPacks : []
                    let list = groups(scan, place: here)
                    if !packs.isEmpty { HeldPackRows(packs: packs) }
                    // No empty text under the packs when they are all that is at home.
                    if packs.isEmpty || !list.allSatisfy(\.isEmpty) { rows(list, place: here) }
                    if area == nil {
                        collectionRow
                        spaceLink(.packStudio, icon: "shippingbox", title: "Pack Studio",
                                  text: store.playerPacks.isEmpty ? "Make and sell your own mystery packs"
                                    : "\(store.openPlayerPacks.count) on sale · trust \(Int(store.packTrust.rounded()))", over: false)
                    } else { moveInBoxes(scan) }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        #if DEBUG
        // Screenshot aid: `-uibottom` opens the screen scrolled to the end.
        .defaultScrollAnchor(ProcessInfo.processInfo.arguments.contains("-uibottom") ? .bottom : nil)
        #endif
        .background(Theme.background.ignoresSafeArea())
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Find an item anywhere")
        .safeAreaInset(edge: .bottom) {
            if selecting { actionBar(scan) }
        }
        .navigationTitle(area == .backRoom ? "Back room" : "Inventory")
        .navigationBarTitleDisplayMode(.inline)
        // The search field stays over the page. A solid bar keeps the header numbers from showing through it when the page scrolls.
        .toolbarBackground(Theme.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if search.isEmpty {
                    Button(selecting ? "Done" : "Select") {
                        selecting.toggle()
                        selection = []
                    }
                }
            }
        }
        .onAppear {
            // Once: a return from a detail screen keeps the place that the player picked.
            guard !started else { return }
            started = true
            place = startPlace ?? ItemPlace(rawValue: savedPlace) ?? .home
        }
        .onChange(of: place) { _, new in
            if area == nil { savedPlace = new.rawValue }
            finishSelecting()
            if new != .store { ownerFilter = .all }
        }
        .onChange(of: kind) { _, _ in selection = [] }
        .onChange(of: search) { _, new in if !new.isEmpty { finishSelecting() } }
        #if DEBUG
        // Screenshot aid: `-gradesheet` opens the grade sheet with the 3 most valuable free raw cards.
        .onAppear {
            guard ProcessInfo.processInfo.arguments.contains("-gradesheet"), gradeIDs == nil else { return }
            // `-highcard` adds the Skyridge Charizard first, so the sheet shows an upcharge.
            if ProcessInfo.processInfo.arguments.contains("-highcard"),
               let charizard = SetLibrary.set("skyridge").prints.first(where: { $0.num == "146/144" && $0.variant == "Holo" }) {
                store.addTestCard(charizard, slug: "skyridge")
            }
            let top = store.data.raw.filter { $0.status == nil && !$0.setAside }.sorted(byKey: \.seen, by: >).prefix(3)
            if !top.isEmpty { gradeIDs = GradeRequest(ids: Set(top.map(\.id))) }
        }
        // Screenshot aid: `-packs` picks the Packs chip.
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-packs") { kind = .packs } }
        // Screenshot aid: `-select` opens select mode with the first free stack of the type selected.
        .onAppear {
            guard ProcessInfo.processInfo.arguments.contains("-select"), !selecting else { return }
            selecting = true
            let first: [UUID] = switch kind {
            case .sealed: store.data.sealed.first { $0.status == nil && !$0.setAside }.map { store.mates(of: $0).map(\.id) } ?? []
            case .slabs: store.data.slabs.first { $0.status == nil && !$0.setAside }.map { store.mates(of: $0).map(\.id) } ?? []
            case .raw, .all: store.data.raw.first { $0.status == nil && !$0.setAside }.map { store.mates(of: $0).map(\.id) } ?? []
            case .packs: []
            }
            selection = Set(first)
        }
        #endif
        .sheet(isPresented: $repricing) { RepriceSheet() }
        .sheet(item: $sellIDs) { request in
            SellSheet(ids: request.ids, startAll: request.startAll, alsoOnline: request.alsoOnline, startChannel: request.channel)
        }
        .sheet(item: $gradeIDs) { request in
            GradeSheet(ids: request.ids, bulk: request.bulk)
        }
        .sheet(item: $lotIDs) { request in
            LotSheet(ids: request.ids)
        }
        .sheet(item: $caseRequest) { CaseOpenSheet(source: $0.source, onDone: { _ in }) }
        .sheet(item: $caseSplit) { CaseSplitSheet(caseID: $0.id) }
        .confirmationDialog("Open the case?", isPresented: Binding(get: { confirmCaseID != nil }, set: { if !$0 { confirmCaseID = nil } }),
                            titleVisibility: .visible, presenting: confirmCaseID) { id in
            Button("Open the case", role: .destructive) { caseRequest = CaseRequest(source: .closed(id)) }
            Button("Cancel", role: .cancel) {}
        } message: { id in
            Text("Opening loses \(money(store.sealedItem(id).map { store.caseSeenPremium($0) } ?? 0)) of case premium. You cannot close the case again.")
        }
        .sheet(item: $moveRequest) { MoveSheet(request: $0) }
    }

    /// Opens every case with one save, then shows one summary.
    private func openAll(_ ids: [UUID]) {
        var units: [UUID] = []
        for id in ids { units += store.openCase(id, save: false) }
        store.save()
        caseRequest = CaseRequest(source: .opened(units: units, title: "\(ids.count) cases opened"))
    }

    // MARK: - Pieces

    private func controls(_ here: ItemPlace) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // The chips wrap at large text. Each one looks small, and its hit area is 44 pt high.
            FlowRows(spacing: 6) {
                // The back room screen moves items. A pack does not move.
                ForEach(ItemKind.allCases.filter { $0 != .packs || area == nil }, id: \.self) { k in
                    Button { kind = k } label: {
                        Text(k.rawValue)
                            .font(.subheadline)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 34)
                            .background(kind == k ? Theme.cyan.opacity(0.18) : .clear)
                            .overlay(Capsule().stroke(kind == k ? Theme.cyan : Theme.line, lineWidth: 1))
                            .clipShape(Capsule())
                            .foregroundStyle(kind == k ? Theme.cyan : Theme.text)
                            .padding(.vertical, 5)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(kind == k ? .isSelected : [])
                }
            }
            AdaptiveRow {
                if here == .store {
                    Menu {
                        Picker("Owner", selection: $ownerFilter) {
                            ForEach(OwnerFilter.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                    } label: {
                        Label(ownerFilter == .all ? "Owner" : ownerFilter.rawValue, systemImage: "person.2")
                            .font(.subheadline)
                            .tapTarget()
                    }
                    .foregroundStyle(ownerFilter == .all ? Theme.muted : Theme.cyan)
                }
                filterMenu
                Spacer(minLength: 0)
                if here == .home, kind == .sealed || kind == .all, !selecting { openAllCasesButton }
                if here == .home, kind == .raw, !selecting { sendToBulkButton }
                Menu {
                    Picker("Sort", selection: $sort) {
                        ForEach(SortOrder.allCases.filter { $0 != .condition || kind == .raw }, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                } label: {
                    Label(sort.rawValue, systemImage: "arrow.up.arrow.down").font(.subheadline).tapTarget()
                }
            }
            if !selecting, here != .home, hasListings { repriceRow }
            if !selecting, here == .away, hasGradingOrders {
                ZoomLink(to: .gradingOrders) { wideLabel("Orders at the graders") }.buttonStyle(.borderedTap)
            }
        }
    }

    private var filterMenu: some View {
        Menu {
            Picker("Filter", selection: $filter) {
                // A route filter that is not in the menu stays in the list while it is on.
                ForEach(InventoryFilter.menu.contains(filter) ? InventoryFilter.menu : InventoryFilter.menu + [filter], id: \.self) {
                    Text($0.rawValue).tag($0)
                }
            }
        } label: {
            Label(filter == .all ? "Filter" : filter.rawValue,
                  systemImage: filter == .all ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                .font(.subheadline)
                .tapTarget()
        }
        .foregroundStyle(filter == .all ? Theme.muted : Theme.cyan)
    }

    @ViewBuilder private var openAllCasesButton: some View {
        // The player holds 2 or more closed cases: open them in one step, with one summary.
        let cases = store.data.sealed.filter { $0.isCase && !$0.inCollection && $0.status == nil && $0.onlineListing == nil }
        let premium = cases.reduce(0) { $0 + store.casePremium($1) }
        if cases.count >= 2 {
            Button {
                if premium > Balance.caseOpenConfirmPremium { confirmOpenAll = true } else { openAll(cases.map(\.id)) }
            } label: {
                Label("Open all cases", systemImage: "shippingbox").font(.subheadline).tapTarget()
            }
            .foregroundStyle(Theme.cyan)
            .confirmationDialog("Open all cases?", isPresented: $confirmOpenAll, titleVisibility: .visible) {
                Button("Open all cases", role: .destructive) { openAll(cases.map(\.id)) }
                Button("Cancel") {}
            } message: {
                Text("Opening loses \(money(premium)) of case premium. You cannot close the cases again.")
            }
        }
    }

    @ViewBuilder private var sendToBulkButton: some View {
        // Cards that make no money on TCGplayer after the fees and the shipping.
        let losers = store.unprofitableRaw
        if !losers.isEmpty {
            Button { confirmBulk = true } label: {
                Label("Send \(losers.count) to bulk", systemImage: "tray.and.arrow.down").font(.subheadline).tapTarget()
            }
            .foregroundStyle(Theme.cyan)
            .confirmationDialog("Move \(losers.count) card\(losers.count == 1 ? "" : "s") to bulk?", isPresented: $confirmBulk,
                                titleVisibility: .visible) {
                Button("Move to bulk") { store.moveToBulk(Set(store.unprofitableRaw.map(\.id))) }
                Button("Cancel") {}
            } message: {
                Text("These cards make no money on TCGplayer after the fees and the shipping.")
            }
        }
    }

    /// The space of the place, and a link to the screen that manages it.
    /// The space of the place and the market value of what is there (docs/66, Part 2).
    @ViewBuilder private func spaceRow(_ here: ItemPlace, value: Double) -> some View {
        let worth = money(value)
        switch here {
        case .home:
            let used = store.homeSpaceUsed
            let limit = store.homeSpaceLimit
            spaceLink(.storage, icon: "house", title: "Home space",
                      text: (limit.map { "\(used) of \($0) spaces" } ?? "\(used) spaces") + " · \(worth)", over: limit.map { used > $0 } ?? false)
        case .unit:
            spaceLink(.storage, icon: "archivebox", title: "Unit space",
                      text: "\(store.storageUsed) of \(store.storageSize?.capacity ?? 0) spaces · \(worth)", over: false)
        case .store:
            if store.hasBackRoom {
                spaceLink(.backRoom, icon: "shippingbox", title: "Back room space",
                          text: "\(store.backRoomSpaceUsed) of \(store.backRoomSpaceCapacity) spaces · store \(worth)", over: false)
            }
        case .away:
            EmptyView()
        }
    }

    /// The market value of the items in a place.
    private func placeValue(_ scan: PlacedScan, _ here: ItemPlace) -> Double {
        scan.sealed.filter { $0.at.place == here }.reduce(0) { $0 + store.seenPrice(of: $1.item) }
            + scan.cards.filter { $0.at.place == here }.reduce(0) { $0 + $1.item.seen }
    }

    private func spaceLink(_ route: AppRoute, icon: String, title: String, text: String, over: Bool) -> some View {
        ZoomLink(to: route) {
            ChevronRow(icon: icon, title: title, detail: text, accent: over).padding(12)
        }
        .buttonStyle(RowPressStyle())
        .background(Theme.surface)
        .framed()
    }

    /// The PC, the master sets, the showcase, and the bulk: out of the places, and not for sale.
    private var collectionRow: some View {
        let pc = store.data.raw.filter(\.pc).count + store.data.slabs.filter(\.pc).count + store.data.sealed.filter(\.pc).count
        let sets = (store.data.raw + store.data.slabs).filter(\.inMasterSet).count
        let showcase = (store.data.raw + store.data.slabs).filter(\.inShowcase).count + store.data.sealed.filter(\.inShowcase).count
        let bulk = store.data.bulk.filter { $0.shipOrder == nil }.count
        // Only the parts that hold something.
        let parts = [("PC", pc), ("Sets", sets), ("Display case", showcase), ("Bulk", bulk)].filter { $0.1 > 0 }.map { "\($0.0) \($0.1)" }
        return ZoomLink(to: .collection) {
            ChevronRow(icon: "star", title: "Collection", detail: parts.isEmpty ? "Your PC, sets, display case, and bulk" : parts.joined(separator: " · "))
                .padding(12)
        }
        .buttonStyle(RowPressStyle())
        .background(Theme.surface)
        .framed()
    }

    /// The back room screen on a day at the store: the items at home (and in the storage unit, after a stop there) that
    /// can move in. They use the same type chip, filter, sort, and rows as the list above (AJ, 2026-12-17).
    @ViewBuilder private func moveInBoxes(_ scan: PlacedScan) -> some View {
        if store.hasBackRoom, store.atStoreToday {
            moveInBox(scan, from: .home, title: "At home")
            if store.atStorageToday { moveInBox(scan, from: .unit, title: "In your storage unit") }
        }
    }

    private func moveInBox(_ scan: PlacedScan, from: ItemPlace, title: String) -> some View {
        let source: MoveDest = from == .unit ? .unit : .home
        let list = groups(scan, place: from, only: { store.moveSource($0) == source })
        let ids = Set(list.flatMap { $0.sealed.flatMap(\.ids) + $0.cards.flatMap(\.ids) })
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(title.uppercased()) ·\u{00A0}\(ids.count)").font(.caption.weight(.semibold)).tracking(1.2).foregroundStyle(Theme.muted)
                Spacer()
                if ids.count > 1, !selecting {
                    Button("Move in all \(ids.count)") { _ = store.moveItems(ids, to: .backRoom) }
                        .buttonStyle(.borderedTap)
                        .font(.caption)
                }
            }
            if ids.isEmpty {
                Text(kind == .all && filter == .all ? "Nothing here can move in." : "Nothing here matches the type and the filter.")
                    .font(.subheadline).foregroundStyle(Theme.muted)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.surface)
                    .framed()
            } else {
                rows(list, place: from, moveIn: true)
            }
        }
    }

    /// `moveIn`: each row gets Keep and Move in, for the back room screen.
    @ViewBuilder private func rows(_ groups: [InvGroup], place here: ItemPlace, moveIn: Bool = false) -> some View {
        // A plain stack: each set group keeps its rows in its own LazyVStack (FoldingGroup), so only the rows on the screen
        // are built. A LazyVStack here put lazy stacks inside a lazy stack, and the last groups (the back room) stayed
        // blank until the page scrolled.
        VStack(spacing: 0) {
            if groups.allSatisfy(\.isEmpty) {
                EmptyTab(text: emptyText(here))
            }
            ForEach(groups) { group in
                if !group.isEmpty {
                    if !group.title.isEmpty { GroupHeader(title: group.title, note: group.note) }
                    // Every group shows by set, newest set first. The sort order holds inside each set.
                    let rows: [InvRow] = group.sealed.map { .sealed($0) } + group.cards.map { .card($0) }
                    SetSections(items: rows, list: "\(moveIn ? "backroom.movein" : "inventory").\(here.rawValue).\(kind.rawValue).\(group.id)",
                                slug: \.setSlug, count: \.itemCount) { row in
                        VStack(spacing: 0) {
                            switch row {
                            case .sealed(let stack):
                                if moveIn { sealedRowButton(stack, place: here) } else { sealedRow(stack, place: here) }
                            case .card(let stack):
                                rowButton(stack.ids, route: .card(stack.id)) {
                                    CardRow(card: stack.items[0], count: stack.items.count, placement: store.placement(of: stack.items[0]),
                                            showOwner: here == .store, stackChange: stackChange(stack.items.map { store.priceChange(of: $0) }))
                                }
                            }
                            if moveIn, !selecting { moveInActions(row.ids) }
                        }
                    }
                }
            }
        }
        // A new place or kind starts a new list, so the rows of the old one never stay on the screen.
        .id("\(here.rawValue).\(kind.rawValue)")
        .background(Theme.surface)
        .framed()
    }

    /// Keep and Move in under a row of the back room's move-in lists.
    private func moveInActions(_ ids: Set<UUID>) -> some View {
        HStack(spacing: 8) {
            Spacer()
            KeepMenu(ids: Set(ids), compact: true)
            Button(ids.count > 1 ? "Move in \(ids.count)" : "Move in") { _ = store.moveItems(Set(ids), to: .backRoom) }
                .buttonStyle(PillStyle())
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    /// The Open button of a case row. It does the same first step as the Open button of the case detail.
    private func openCaseFromRow(_ item: SealedItem) {
        switch store.caseOpenStep(item) {
        case .split: caseSplit = CaseSplitRequest(id: item.id)
        case .confirm: confirmCaseID = item.id
        case .open: caseRequest = CaseRequest(source: .closed(item.id))
        }
    }

    private func sealedRow(_ stack: ItemStack<SealedItem>, place here: ItemPlace) -> some View {
        VStack(spacing: 0) {
            sealedRowButton(stack, place: here)
            if !selecting, let label = store.caseOpenLabel(stack.items[0]) {
                Button(label) { openCaseFromRow(stack.items[0]) }
                    .buttonStyle(.borderedTap)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
            }
        }
    }

    private func sealedRowButton(_ stack: ItemStack<SealedItem>, place here: ItemPlace) -> some View {
        rowButton(stack.ids, route: .sealed(stack.id)) {
            SealedRow(item: stack.items[0], market: store.seenPrice(of: stack.items[0]), count: stack.items.count,
                      paid: stack.items.reduce(0) { $0 + $1.paid }, placement: store.placement(of: stack.items[0]),
                      showOwner: here == .store, stackChange: stackChange(stack.items.map { store.priceChange(of: $0) }))
        }
        .contextMenu {
            if stack.items[0].isCase, stack.items[0].status == nil, stack.items[0].onlineListing == nil {
                Button("Open the case", systemImage: "shippingbox") {
                    caseRequest = CaseRequest(source: .closed(stack.items[0].id))
                }
            }
        }
    }

    private func emptyText(_ here: ItemPlace) -> String {
        if filter != .all || ownerFilter != .all { return "Nothing here matches the filter." }
        if here != .home, kind != .all { return "No \(kind.rawValue.lowercased()) here. Tap All to see everything in this place." }
        switch here {
        case .home:
            return switch kind {
            case .sealed: "No sealed product. Buy some online from the hub."
            case .slabs: "Graded cards show here. Select raw cards and tap Grade."
            case .raw: "Hits from your rips and bought singles show here."
            case .all: "Nothing at home. Buy some product from the hub."
            case .packs: "Unopened mystery packs show here. Buy one online or at a show."
            }
        case .store: return "Nothing in the store. Move items to the floor or the back room."
        case .unit: return "Nothing in the unit."
        case .away: return "Nothing is away."
        }
    }

    /// The search: every place and the collection, by name. Each row shows the word for its place.
    private func searchResults(_ scan: PlacedScan) -> some View {
        let words = search.lowercased().split(separator: " ").map(String.init)
        func hit(_ text: String) -> Bool { let t = text.lowercased(); return words.allSatisfy { t.contains($0) } }
        let sealed = store.data.sealed.filter { hit("\($0.name) \(SetLibrary.set($0.setSlug).name)") }
            .sorted(byKey: { store.seenPrice(of: $0) }, by: >).prefix(60)
        let cards = (store.data.raw + store.data.slabs).filter { hit("\($0.print.name) \($0.print.setName($0.setSlug))") }
            .sorted(byKey: \.seen, by: >).prefix(60)
        // A plain stack: SetSections keeps the rows lazy in each set group. A LazyVStack here nests lazy stacks, and the last groups stay blank until the page scrolls.
        return VStack(spacing: 0) {
            let packs = store.heldPacks.filter { hit("\($0.name) \($0.seller) mystery pack") }
            if sealed.isEmpty && cards.isEmpty && packs.isEmpty { EmptyTab(text: "No item matches “\(search)”.") }
            if !packs.isEmpty { HeldPackRows(packs: packs) }
            // The results show by set too, newest set first, the most valuable first inside each set.
            let found: [FoundRow] = sealed.map { .sealed($0) } + cards.map { .card($0) }
            SetSections(items: found, list: "inventory.search", slug: \.setSlug) { row in
                switch row {
                case .sealed(let item):
                    rowButton([item.id], route: .sealed(item.id)) {
                        SealedRow(item: item, market: store.seenPrice(of: item), placement: store.placement(of: item),
                                  showOwner: true, placeWord: item.pc ? "Collection" : store.placement(of: item).word)
                    }
                case .card(let card):
                    rowButton([card.id], route: .card(card.id)) {
                        CardRow(card: card, placement: store.placement(of: card), showOwner: true,
                                placeWord: card.inCollection ? "Collection" : store.placement(of: card).word)
                    }
                }
            }
        }
        .background(Theme.surface)
        .framed()
    }

    /// A tap in select mode selects the whole stack.
    private func rowButton<Content: View>(_ ids: Set<UUID>, route: AppRoute, @ViewBuilder content: () -> Content) -> some View {
        let chosen = ids.isSubset(of: selection)
        return Button {
            if selecting {
                if chosen { selection.subtract(ids) } else { selection.formUnion(ids) }
            } else {
                nav.zoom(to: route)
            }
        } label: {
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
        // The detail page zooms out of the row.
        .zoomSource(route)
        // A row that leaves the list (sold, moved) slides out to the side.
        .transition(.asymmetric(insertion: .opacity, removal: .move(edge: .trailing).combined(with: .opacity)))
    }

    /// The place on screen: the chosen place, or Home when the chosen place is hidden now.
    private func shownPlace(_ scan: PlacedScan) -> ItemPlace {
        if area != nil { return .store }
        return store.visiblePlaces(awayCount: scan.counts[.away] ?? 0).contains(place) ? place : .home
    }

    private func actionBar(_ scan: PlacedScan) -> some View {
        let chosen = selection
        let here = shownPlace(scan)
        let blocked = chosen.contains { store.hasStatus($0) }
        let shown = shownIDs(scan)
        // The kind of the selection: the actions need one kind.
        let kinds = Set(chosen.map { id -> ItemActions<EmptyView>.Kind in
            if store.sealedItem(id) != nil { return .sealed }
            return store.card(id)?.grade == nil ? .raw : .slab
        })
        return VStack(alignment: .leading, spacing: 10) {
            if kind == .raw && here == .home {
                quickListRow(chosen, blocked: blocked)
            } else {
                selectAllRow(chosen, shown: shown.all)
            }
            if !shown.listed.isEmpty { unlistRow(chosen, listed: shown.listed) }
            Text("\(chosen.count) selected")
                .font(.caption.monospacedDigit())
                .foregroundStyle(Theme.muted)
            if kinds.count > 1 {
                Text("Pick one type (Sealed, Raw, or Slabs) to act on the selection.")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            } else {
                ItemActions(kind: kinds.first ?? (kind == .sealed ? .sealed : kind == .slabs ? .slab : .raw), ids: chosen,
                            present: present, done: finishSelecting) { EmptyView() }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Theme.background)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    private func present(_ sheet: ItemSheet) {
        switch sheet {
        case .sell(let ids): sellIDs = SellRequest(ids: ids)
        case .listStored(let ids): sellIDs = SellRequest(ids: ids, alsoOnline: true)
        case .lot(let ids): lotIDs = SellRequest(ids: ids)
        case .grade(let ids): gradeIDs = GradeRequest(ids: ids)
        case .move(let ids, _): moveRequest = MoveRequest(ids: Array(ids), startCount: ids.count)
        }
    }

    /// Select every listable raw card at home, and list the selection on TCGplayer at the lowest listing for its condition.
    private func quickListRow(_ chosen: Set<UUID>, blocked: Bool) -> some View {
        let listable = Set(store.data.raw.filter {
            $0.status == nil && $0.fromStore != true && !$0.isKnownFake && !$0.setAside && (filter == .all || filter.matches($0))
        }.map(\.id))
        let allChosen = !listable.isEmpty && listable == chosen
        return HStack(spacing: 8) {
            Button {
                selection = allChosen ? [] : listable
            } label: { wideLabel(allChosen ? "Clear" : "Select all \(listable.count)") }
            .buttonStyle(.borderedTap)
            .disabled(listable.isEmpty)
            // The sell sheet opens on TCGplayer at the lowest listing. The player can set a price for each card.
            Button {
                sellIDs = SellRequest(ids: chosen, channel: .tcgplayer)
                finishSelecting()
            } label: { wideLabel("List \(chosen.count) on TCGplayer") }
            .primaryButton()
            .disabled(chosen.isEmpty || blocked || chosen.contains { id in store.card(id)?.isKnownFake == true })
        }
    }

    /// Every item that the place shows, and the shown items with a listing that can come down. Store stock that is out
    /// at a show stays out: it is not on the shelf, so it cannot move.
    private func shownIDs(_ scan: PlacedScan) -> (all: Set<UUID>, listed: Set<UUID>) {
        let groups = groups(scan, place: shownPlace(scan))
        var all = Set<UUID>(), listed = Set<UUID>()
        for g in groups {
            for s in g.sealed { for i in s.items where i.fromStore != true { all.insert(i.id); if i.status?.isRemovableListing == true { listed.insert(i.id) } } }
            for s in g.cards { for c in s.items where c.fromStore != true { all.insert(c.id); if c.status?.isRemovableListing == true { listed.insert(c.id) } } }
        }
        return (all, listed)
    }

    /// Select every item that the place shows, or clear the selection.
    private func selectAllRow(_ chosen: Set<UUID>, shown: Set<UUID>) -> some View {
        let allChosen = !shown.isEmpty && shown == chosen
        return Button {
            selection = allChosen ? [] : shown
        } label: { wideLabel(allChosen ? "Clear" : "Select all \(shown.count)") }
        .buttonStyle(.borderedTap)
        .disabled(shown.isEmpty)
    }

    /// Select every listed item in the place, and take the selected listings down.
    private func unlistRow(_ chosen: Set<UUID>, listed: Set<UUID>) -> some View {
        let allChosen = listed == chosen
        let removable = chosen.filter { store.canRemoveListing($0) }
        return HStack(spacing: 8) {
            Button {
                selection = allChosen ? [] : listed
            } label: { wideLabel(allChosen ? "Clear" : "Select listed \(listed.count)") }
            .buttonStyle(.borderedTap)
            Button {
                store.removeListings(removable)
                finishSelecting()
            } label: { wideLabel("Unlist \(removable.count)") }
            .buttonStyle(.borderedTap)
            .tint(Theme.orange)
            .disabled(removable.isEmpty)
        }
    }

    private var hasGradingOrders: Bool {
        func away(_ card: OwnedCard) -> Bool { if case .atGrader = card.status { true } else { false } }
        return store.data.raw.contains(where: away) || store.data.slabs.contains(where: away)
    }

    private var hasListings: Bool {
        func on(_ status: ItemStatus?, _ online: Listing?) -> Bool { status?.isRemovableListing == true || online != nil }
        return store.data.raw.contains { on($0.status, $0.onlineListing) } || store.data.slabs.contains { on($0.status, $0.onlineListing) }
            || store.data.sealed.contains { on($0.status, $0.onlineListing) }
    }

    /// The reprice sweep and the pricing rules, over the listings (Model/PricingDoctrine.swift).
    private var repriceRow: some View {
        HStack(spacing: 8) {
            Button { repricing = true } label: { wideLabel("Reprice listings") }
                .buttonStyle(.borderedTap)
            ZoomLink(to: .pricing) { wideLabel("Pricing rules") }
                .buttonStyle(.borderedTap)
        }
    }

    /// A button label that fills its half of a row and stays on one line.
    private func wideLabel(_ title: String) -> some View {
        Text(title).lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity)
    }

    private func finishSelecting() {
        selecting = false
        selection = []
    }

    // MARK: - Data

    /// Every item that is not in the collection, with its placement. The PC, the master sets, and the showcase are in
    /// the Collection.
    private var placedScan: PlacedScan {
        var scan = PlacedScan()
        for item in store.data.sealed where !item.inCollection {
            let at = store.placement(of: item)
            scan.sealed.append((item, at))
            scan.counts[at.place, default: 0] += 1
        }
        for card in store.data.raw + store.data.slabs where !card.inCollection {
            let at = store.placement(of: card)
            scan.cards.append((card, at))
            scan.counts[at.place, default: 0] += 1
        }
        scan.counts[.home, default: 0] += store.heldPacks.reduce(0) { $0 + $1.count }
        return scan
    }

    /// The packs that the type chip and the filter show. A pack has one state to filter: on its way.
    private var shownPacks: [HeldPack] {
        guard kind == .all || kind == .packs else { return [] }
        return store.heldPacks.filter { filter == .all || (filter == .arriving && $0.arrivalDay > store.day) }
    }

    private func passes(_ item: some Tagged, listing: Listing?, at: ItemPlacement) -> Bool {
        (filter == .all || filter.matches(item) || filter.matchesListing(listing))
            && (ownerFilter == .all || (ownerFilter == .store) == (at.owner == .store))
    }

    /// The groups of a place (docs/66, Part 2): one list at home and in the unit, the floor, the pack display, and the
    /// back room in the store, and one group for each away kind.
    /// `only`: keep only these items (the back room's move-in lists keep the items that can move now).
    private func groups(_ scan: PlacedScan, place here: ItemPlace, only: ((UUID) -> Bool)? = nil) -> [InvGroup] {
        let sealed = sortedSealed(scan.sealed.filter {
            $0.at.place == here && (kind == .all || kind == .sealed) && passes($0.item, listing: $0.item.onlineListing, at: $0.at)
                && only?($0.item.id) != false
        })
        let cards = sortedCards(scan.cards.filter {
            $0.at.place == here && passes($0.item, listing: $0.item.onlineListing, at: $0.at) && only?($0.item.id) != false
                && (kind == .all || (kind == .raw && $0.item.grade == nil) || (kind == .slabs && $0.item.grade != nil))
        })
        func group(_ id: String, _ title: String, note: String = "", sealed s: [(item: SealedItem, at: ItemPlacement)],
                   cards c: [(item: OwnedCard, at: ItemPlacement)]) -> InvGroup {
            InvGroup(id: id, title: title, note: note, sealed: sortedStacks(stacks(s.map(\.item), key: store.stackKey)),
                     cards: sortedStacks(stacks(c.map(\.item), key: store.stackKey)))
        }
        switch here {
        case .home, .unit:
            if kind == .all {
                let raw = cards.filter { $0.item.grade == nil }, slabs = cards.filter { $0.item.grade != nil }
                return [group("sealed", sealed.isEmpty || (raw.isEmpty && slabs.isEmpty) ? "" : "SEALED", sealed: sealed, cards: []),
                        group("raw", sealed.isEmpty && slabs.isEmpty ? "" : "RAW", sealed: [], cards: raw),
                        group("slabs", sealed.isEmpty && raw.isEmpty ? "" : "SLABS", sealed: [], cards: slabs)]
            }
            return [group(here.rawValue, "", sealed: sealed, cards: cards)]
        case .store:
            // The back room screen: only its area, in the same groups as at home.
            if let only = area {
                let s = sealed.filter { $0.at.area == only }, c = cards.filter { $0.at.area == only }
                if kind == .all {
                    let raw = c.filter { $0.item.grade == nil }, slabs = c.filter { $0.item.grade != nil }
                    return [group("sealed", s.isEmpty || (raw.isEmpty && slabs.isEmpty) ? "" : "SEALED", sealed: s, cards: []),
                            group("raw", s.isEmpty && slabs.isEmpty ? "" : "RAW", sealed: [], cards: raw),
                            group("slabs", s.isEmpty && raw.isEmpty ? "" : "SLABS", sealed: [], cards: slabs)]
                }
                return [group(only.rawValue, "", sealed: s, cards: c)]
            }
            return [(StoreArea.floor, "FLOOR"), (.packDisplay, "PACK DISPLAY"), (.backRoom, "BACK ROOM")].map { area, title in
                let s = sealed.filter { $0.at.area == area }, c = cards.filter { $0.at.area == area }
                let packs = area == .packDisplay ? " · \(s.count) of \(store.packDisplaySlots)" : ""
                return group(title, title, note: "\(s.count + c.count) item\(s.count + c.count == 1 ? "" : "s")\(packs)", sealed: s, cards: c)
            }
        case .away:
            return AwayGroup.allCases.map { away in
                let s = sealed.filter { $0.at.away == away }, c = cards.filter { $0.at.away == away }
                return group(away.rawValue, away.rawValue, note: "\(s.count + c.count) item\(s.count + c.count == 1 ? "" : "s")", sealed: s, cards: c)
            }
        }
    }

    /// A stack row shows the total of its items, so a value sort orders the stacks by that total. The items are sorted
    /// first, so every other sort keeps the order of the first item of a stack.
    private func sortedStacks(_ list: [ItemStack<SealedItem>]) -> [ItemStack<SealedItem>] {
        guard sort == .value || sort == .psa10 else { return list }
        return list.enumerated().sorted { a, b in
            let x = shownTotal(a.element), y = shownTotal(b.element)
            return x != y ? x > y : a.offset < b.offset
        }.map(\.element)
    }

    private func sortedStacks(_ list: [ItemStack<OwnedCard>]) -> [ItemStack<OwnedCard>] {
        guard sort == .value || sort == .psa10 else { return list }
        // The PSA 10 sort uses the PSA 10 price of the stack. A card with none goes last, and the row total breaks a tie.
        let keyed: [(offset: Int, element: ItemStack<OwnedCard>, ten: Double, total: Double)] = list.enumerated().map { i, stack in
            let ten: Double = sort == .psa10 ? (stack.items[0].scoped { Quotes.price(of: $0, graded: "psa10") } ?? -1) * Double(stack.items.count) : 0
            return (i, stack, ten, shownTotal(stack))
        }
        return keyed.sorted { a, b in
            if a.ten != b.ten { return a.ten > b.ten }
            return a.total != b.total ? a.total > b.total : a.offset < b.offset
        }.map(\.element)
    }

    /// The number on the right of a stack row: the ask times the count for a fixed listing, else the market times the count.
    private func shownTotal(_ stack: ItemStack<SealedItem>) -> Double {
        let first = stack.items[0]
        if case .listed(let l) = first.status, l.auctionEndDay == nil { return l.price * Double(stack.items.count) }
        return stack.items.reduce(0) { $0 + store.seenPrice(of: $1) }
    }

    private func shownTotal(_ stack: ItemStack<OwnedCard>) -> Double {
        let first = stack.items[0]
        if case .listed(let l) = first.status, l.auctionEndDay == nil { return l.price * Double(stack.items.count) }
        return stack.items.reduce(0) { $0 + $1.seen }
    }

    private func sortedSealed(_ items: [(item: SealedItem, at: ItemPlacement)]) -> [(item: SealedItem, at: ItemPlacement)] {
        switch sort {
        case .newest, .condition: return items.sorted { $0.item.acquired > $1.item.acquired }
        // Sealed product has no PSA 10 price, so it sorts by value.
        case .value, .psa10: return items.sorted(byKey: { store.seenPrice(of: $0.item) }, by: >)
        case .setOrder: return items.sorted { $0.item.name < $1.item.name }
        }
    }

    private func sortedCards(_ items: [(item: OwnedCard, at: ItemPlacement)]) -> [(item: OwnedCard, at: ItemPlacement)] {
        switch sort {
        case .newest: return items.sorted { $0.item.acquired > $1.item.acquired }
        case .value: return items.sorted(byKey: { $0.item.seen }, by: >)
        // A card with no PSA 10 price goes last. Value breaks a tie.
        case .psa10: return items.sorted(byKey: { (pair: (item: OwnedCard, at: ItemPlacement)) -> (Double, Double) in
            let ten: Double? = pair.item.scoped { Quotes.price(of: $0, graded: "psa10") }
            return (ten ?? -1, pair.item.seen)
        }) {
            $0.0 != $1.0 ? $0.0 > $1.0 : $0.1 > $1.1
        }
        case .setOrder: return items.sorted { setOrder($0.item.print.num) < setOrder($1.item.print.num) }
        // A slab's condition is its grade, so slabs sort by value.
        case .condition: return items.sorted { store.conditionOrder($0.item, $1.item) }
        }
    }
}

/// The change of a whole stack: the sum of each item's start and now, so items from different days add up right.
func stackChange(_ changes: [PriceChangeInfo?]) -> PriceChangeInfo? {
    let known = changes.compactMap { $0 }
    guard !known.isEmpty else { return nil }
    return PriceChangeInfo(startDay: known.map(\.startDay).min() ?? 0, start: known.reduce(0) { $0 + $1.start },
                           now: known.reduce(0) { $0 + $1.now })
}

extension View {
    /// A hit area of at least 44 pt high for a small control (the app's tap target rule).
    func tapTarget() -> some View { frame(minHeight: 44).contentShape(Rectangle()) }
}

/// A small header over a group of rows: "BACK ROOM" and its note.
struct GroupHeader: View {
    let title: String
    var note = ""

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.caption.weight(.semibold)).tracking(1.2).foregroundStyle(Theme.muted)
            Spacer()
            if !note.isEmpty { Text(note).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted) }
        }
        .padding(.horizontal, 12)
        .padding(.top, 14)
        .padding(.bottom, 6)
        .accessibilityAddTraits(.isHeader)
    }
}

/// The collection: the PC, the master sets, the showcase, and the bulk. None of it is for sale.
struct CollectionView: View {
    enum Section: String, CaseIterable { case pc = "PC", sets = "Sets", showcase = "Display case", bulk = "Bulk" }

    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @State private var section: Section
    @State private var selecting = false
    @State private var selection: Set<UUID> = []

    init(start: Section = .pc) {
        #if DEBUG
        _section = State(initialValue: Self.debugStart ?? start)
        #else
        _section = State(initialValue: start)
        #endif
    }

    #if DEBUG
    /// Screenshot aid: the section that the Collection opens on (`-route sealedcase`).
    nonisolated(unsafe) static var debugStart: Section?
    #endif

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Picker("Section", selection: $section) {
                    ForEach(Section.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .adaptiveSegmented()
                switch section {
                case .pc: PCSection(selecting: selecting, selection: $selection)
                case .sets: MasterSetsSection()
                case .showcase: ShowcaseSection()
                case .bulk: bulkList
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .background(Theme.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            if selecting, section == .pc { pcActionBar }
        }
        .navigationTitle("Collection")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if section == .pc {
                    Button(selecting ? "Done" : "Select") {
                        selecting.toggle()
                        selection = []
                    }
                }
            }
        }
        .onChange(of: section) { _, _ in selecting = false; selection = [] }
        #if DEBUG
        // Screenshot aid: `-mastersets` opens the Master sets section.
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-mastersets") { section = .sets } }
        #endif
    }

    private var bulkList: some View {
        let groups = store.data.bulk.filter { $0.shipOrder == nil }.sorted { $0.date > $1.date }
        return LazyVStack(spacing: 0) {
            if groups.isEmpty { EmptyTab(text: "Each rip adds one bulk group.") }
            ForEach(groups) { group in
                Button { nav.zoom(to: .bulk(group.id)) } label: {
                    BulkRow(group: group).padding(12).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
                .zoomSource(AppRoute.bulk(group.id))
            }
        }
        .background(Theme.surface)
        .framed()
    }

    /// The PC action: move the selection back to the regular Inventory.
    private var pcActionBar: some View {
        HStack(spacing: 8) {
            Button("Back to Inventory") {
                store.setPC(selection, false)
                selecting = false
                selection = []
            }
            .primaryButton()
            .disabled(selection.isEmpty)
            Spacer()
            Text("\(selection.count)").font(.caption.monospaced()).foregroundStyle(Theme.muted)
        }
        .controlSize(.large)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Theme.surface)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }
}

struct ItemStack<T: Identifiable>: Identifiable where T.ID == UUID {
    let items: [T]
    var id: UUID { items[0].id }
    var ids: Set<UUID> { Set(items.map(\.id)) }
}

/// Groups identical items, in the order of their first appearance.
func stacks<T: Identifiable>(_ items: [T], key: (T) -> String) -> [ItemStack<T>] where T.ID == UUID {
    var order: [String] = []
    var groups: [String: [T]] = [:]
    for item in items {
        let k = key(item)
        if groups[k] == nil { order.append(k) }
        groups[k, default: []].append(item)
    }
    return order.map { ItemStack(items: groups[$0]!) }
}

struct CountBadge: View {
    let count: Int

    var body: some View {
        if count > 1 {
            Text("×\(count)")
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Theme.cyan)
                .foregroundStyle(.black)
        }
    }
}

struct SellRequest: Identifiable {
    let id = UUID()
    let ids: Set<UUID>
    var startAll = true
    /// The channel the sheet starts on. Nil: TCGplayer when every item is raw, or eBay.
    var channel: Listing.Channel?
    /// Raw singles go on TCGplayer and the other items on eBay Buy It Now (List all online in the store).
    var split = false
    /// The items stay where they are (the store or the storage unit) and get an online listing.
    var alsoOnline = false
}

struct GradeRequest: Identifiable {
    let id = UUID()
    let ids: Set<UUID>
    /// The grading box opens the sheet on Value Bulk when it can go as one. Any other selection opens it on Regular.
    var bulk = false
}

/// A sheet that an item action opens. The screen that shows the actions owns the sheet.
enum ItemSheet {
    case sell(Set<UUID>)
    /// Items in the storage unit: an online listing, and they stay in the unit.
    case listStored(Set<UUID>)
    case lot(Set<UUID>)
    case grade(Set<UUID>)
    /// The Move sheet (docs/66, Part 4). `all`: every item moves at the start (select mode), not only the first.
    case move(Set<UUID>, all: Bool)
}

/// The actions on Inventory items. Select mode and the detail screens show the same grid, so an item has the same
/// actions in both places. `extra` adds the tiles that only a detail screen has.
struct ItemActions<Extra: View>: View {
    enum Kind { case sealed, raw, slab }

    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let kind: Kind
    /// The items that Rip, Hits only, Grade, Bulk, Master set, Challenge, and PC act on.
    let ids: Set<UUID>
    /// The stack on a detail screen. Sell and Lot act on it. A sealed stack also gets "Rip all" and "Hits all".
    /// Select mode leaves it out, and it is then the same as `ids`.
    let stackIDs: Set<UUID>
    let present: (ItemSheet) -> Void
    /// Runs after each action. Select mode ends the selection here.
    let done: () -> Void
    let extra: Extra
    @State private var confirmCrack = false
    @State private var confirmProtect = false
    @State private var confirmBreak = false
    @State private var confirmBreakAll = false
    /// Several master set challenges can take the rip: the player picks one (docs/60-master-set-challenges.md).
    @State private var giveAll = false
    @State private var pickChallenge = false

    // One init only: with a second init that has no `extra`, a trailing closure went to `done`, and the extra tiles
    // never showed.
    init(kind: Kind, ids: Set<UUID>, stackIDs: Set<UUID>? = nil, present: @escaping (ItemSheet) -> Void,
         done: @escaping () -> Void = {}, @ViewBuilder extra: () -> Extra) {
        self.kind = kind
        self.ids = ids
        self.stackIDs = stackIDs ?? ids
        self.present = present
        self.done = done
        self.extra = extra()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if canPromise {
                Toggle("Record & Rip: give away everything", isOn: $giveAll)
                    .font(.subheadline)
                    .accessibilityIdentifier("giveAll")
            }
            tiles
            if let note = recordNote {
                Text("Record & Rip: \(note)").font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    /// The promise to give away everything is open for this pick (docs/58-social-giveaway.md).
    private var canPromise: Bool {
        guard kind == .sealed, store.canRecordSomething, !ids.isEmpty else { return false }
        let items = sealed(ids)
        return store.canPromiseEpisode(items, formats: store.recordableSeries(items))
    }

    /// Why the Record & Rip tile is off: no running series takes the selected items.
    private var recordNote: String? {
        guard kind == .sealed, store.canRecordSomething, !ids.isEmpty else { return nil }
        let items = sealed(ids)
        guard !items.isEmpty, !items.allSatisfy({ $0.isCase }), store.recordableSeries(items).isEmpty else { return nil }
        return store.recordBlock(items)
    }

    @ViewBuilder private var tiles: some View {
        let all = ids.union(stackIDs)
        let aside = all.contains { isSetAside($0) }
        let free = !ids.isEmpty && !all.contains { store.hasStatus($0) } && !aside
        // A product that a game shop opened can only be ripped. It has a status, so every other action skips it.
        let ripFree = !ids.isEmpty && !all.contains { store.ripBlocked($0) } && !aside
        ActionGrid {
            // A closed case opens first. It has no rip tiles.
            if kind == .sealed && (all.isEmpty || !all.allSatisfy({ store.sealedItem($0)?.isCase == true })) {
                ActionTile(title: "Rip", icon: "scissors", filled: true) { run { nav.startRip(sealed(ids)) } }
                    .disabled(!ripFree)
                // One swipe opens every pack, and the stack holds only the hit slots (docs/18, Hits only).
                ActionTile(title: "Hits only", icon: "sparkles", tint: Theme.orange, filled: true) {
                    run { nav.startRip(sealed(ids), hitsOnly: true) }
                }
                .disabled(!ripFree)
                // Record & Rip films the rip for each running series that can take it (docs/32, Record & Rip).
                let recordable = store.recordableSeries(sealed(ids))
                if store.canRecordSomething {
                    let masters = store.recordableMasterSets(sealed(ids))
                    ActionTile(title: "Record & Rip", icon: "record.circle", tint: .red, filled: true) {
                        if masters.count > 1 {
                            pickChallenge = true
                        } else {
                            run { recordRip(recordable, challenge: masters.first?.id) }
                        }
                    }
                    .disabled(!ripFree || recordable.isEmpty)
                    .confirmationDialog("Record for which challenge?", isPresented: $pickChallenge, titleVisibility: .visible) {
                        ForEach(masters) { s in
                            Button(s.name) { run { recordRip(recordable, challenge: s.id) } }
                        }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text("A rip films for one master set challenge. The cards that fill its binder go in by themselves.")
                    }
                }
                if stackIDs.count > ids.count {
                    ActionTile(title: "Rip all \(stackIDs.count)", icon: "scissors", filled: true) {
                        run { nav.startRip(sealed(stackIDs)) }
                    }
                    .disabled(!ripFree)
                    ActionTile(title: "Hits all \(stackIDs.count)", icon: "sparkles", tint: Theme.orange, filled: true) {
                        run { nav.startRip(sealed(stackIDs), hitsOnly: true) }
                    }
                    .disabled(!ripFree)
                }
            }
            if kind == .sealed { breakTile }
            // Items in the storage unit list online and stay there (Model/Storage.swift).
            let stored = !stackIDs.isEmpty && stackIDs.allSatisfy { id in
                GameStore.listsAway(store.card(id)?.status ?? store.sealedItem(id)?.status) && store.onlineListing(of: id) == nil
            }
            ActionTile(title: stored ? "List" : "Sell", icon: "dollarsign.circle", filled: kind != .sealed) {
                run { present(stored ? .listStored(stackIDs) : .sell(stackIDs)) }
            }
            .disabled(!(free || stored) || stackIDs.isEmpty)
            ActionTile(title: "Lot", icon: "square.stack.3d.up") { run { present(.lot(stackIDs)) } }
                .disabled(!free || stackIDs.count < Balance.lotMinItems)
            if kind == .raw {
                ActionTile(title: "Grade", icon: "checkmark.seal") { run { present(.grade(ids)) } }
                    .disabled(!free)
                // Bulk works from home, and from the store floor and the back room (AJ, 2026-12-15).
                ActionTile(title: "Bulk", icon: "archivebox") { run { _ = store.moveToBulkAnywhere(ids) } }
                    .disabled(!free && !store.canBulkFromStore(ids))
                protectTile(ProtectChoice.raw)
                // The grading box: cards set aside for the next grading order (Model/PsaBox.swift).
                if !ids.isEmpty, ids.allSatisfy({ store.card($0)?.status == .inPsaBox }) {
                    ActionTile(title: "Leave box", icon: "tray.and.arrow.up") { run { store.removeFromPsaBox(ids) } }
                } else {
                    ActionTile(title: "Grading box", icon: "tray.and.arrow.down") { run { store.addToPsaBox(ids) } }
                        .disabled(aside || !store.canBox(ids))
                }
            }
            if kind == .slab {
                // Crack and resubmit (docs/10-grading.md). The sheet reviews or crosses over the slabs.
                ActionTile(title: "Resubmit", icon: "arrow.triangle.2.circlepath") { run { present(.grade(ids)) } }
                    .disabled(!free)
                protectTile(ProtectChoice.slab)
                ActionTile(title: "Crack", icon: "hammer.circle") { confirmCrack = true }
                    .disabled(!free)
                    .confirmationDialog(ids.count == 1 ? "Crack this slab?" : "Crack \(ids.count) slabs?", isPresented: $confirmCrack,
                                        titleVisibility: .visible) {
                        Button("Crack", role: .destructive) { run { store.crack(ids) } }
                        Button("Cancel") {}
                    } message: {
                        Text("The grade is gone for good. The card goes back to Raw. Rarely, the case breaks badly and nicks the card.")
                    }
            }
            // One Move for every place (docs/66, Part 4). The sheet shows the trip and the owner for each place.
            ActionTile(title: "Move", icon: "arrow.left.arrow.right") { run { present(.move(stackIDs, all: stackIDs == ids)) } }
                .disabled(store.movableIDs(stackIDs).isEmpty)
            if kind != .sealed { masterSetTile }
            // The P&L challenge counts rips: sealed product joins only through Record & Rip (docs/52-series-update.md).
            pcTile
            extra
        }
    }

    /// "Break" opens sealed products into their loose packs, without a rip (docs/38-loose-packs-and-straight-buys.md).
    /// On a detail screen, "Break all" breaks every product in the stack, the same as "Rip all".
    @ViewBuilder private var breakTile: some View {
        breakTile(ids, title: "Break", confirm: $confirmBreak)
        if stackIDs.count > ids.count {
            breakTile(stackIDs, title: "Break all \(stackIDs.count)", confirm: $confirmBreakAll)
        }
    }

    /// The dialog shows what the packs are worth against the products, because a break can gain or lose value.
    @ViewBuilder private func breakTile(_ group: Set<UUID>, title: String, confirm: Binding<Bool>) -> some View {
        let items = sealed(group)
        let breakable = items.filter { store.breakRefusal($0) == nil }
        // A closed case opens first, and a loose pack has nothing to break.
        if !items.isEmpty, !items.allSatisfy({ $0.isLoosePack || $0.isCase }) {
            ActionTile(title: title, icon: "square.split.2x2") { confirm.wrappedValue = true }
                .disabled(breakable.isEmpty)
                .confirmationDialog(store.breakTitle(breakable), isPresented: confirm, titleVisibility: .visible) {
                    Button("Break into packs", role: .destructive) {
                        run {
                            for item in breakable { store.breakIntoPacks(item.id, save: false) }
                            store.save()
                        }
                    }
                    Button("Cancel") {}
                } message: {
                    Text(store.breakMessage(breakable, skipped: items.count - breakable.count))
                }
        }
    }

    /// "Master set" puts the cards in their master sets. A card in its master set shows "Leave set".
    @ViewBuilder private var masterSetTile: some View {
        let cards = ids.compactMap { store.card($0) }
        if !cards.isEmpty, cards.allSatisfy(\.inMasterSet) {
            ActionTile(title: "Leave set", icon: "square.grid.3x3") { run { cards.forEach { store.removeFromMasterSet($0.id) } } }
        } else {
            ActionTile(title: "Master set", icon: "square.grid.3x3") { run { store.addToMasterSet(ids) } }
                .disabled(!cards.contains { store.masterSetBlock($0) == nil })
        }
    }

    /// "PC" moves the items into the PC. An item in the PC shows "Leave PC". A card in a master set or the showcase
    /// leaves there first.
    @ViewBuilder private var pcTile: some View {
        if !ids.isEmpty, ids.allSatisfy({ store.isPC($0) }) {
            ActionTile(title: "Leave PC", icon: "arrow.uturn.backward") { run { store.setPC(ids, false) } }
        } else {
            let cards = ids.compactMap { store.card($0) }
            let sealed = ids.compactMap { store.sealedItem($0) }
            ActionTile(title: "PC", icon: "heart") { run { store.setPC(ids, true) } }
                .disabled(ids.isEmpty || ids.contains { store.hasStatus($0) }
                          || cards.contains { $0.inMasterSet || $0.inShowcase }
                          || sealed.contains { $0.inShowcase || $0.fromStore == true })
        }
    }

    /// An action on the selected rows. It runs inside an animation, so the rows that leave the list slide out and the
    /// rest close the gap.
    private func run(_ action: () -> Void) {
        withAnimation(Anim.of(.snappy(duration: 0.35))) {
            action()
            done()
        }
    }

    /// "Protect" puts a sleeve or a holder on the selected cards (docs/56-card-protection.md). Each choice shows its cost.
    private func protectTile(_ choices: [ProtectChoice]) -> some View {
        let open = choices.filter { !store.protectTargets(ids, $0).isEmpty }
        return ActionTile(title: "Protect", icon: "shield.lefthalf.filled") { confirmProtect = true }
            .disabled(open.isEmpty)
            .confirmationDialog("Protect \(ids.count == 1 ? "this card" : "\(ids.count) cards")", isPresented: $confirmProtect,
                                titleVisibility: .visible) {
                ForEach(open, id: \.self) { choice in
                    let n = store.protectTargets(ids, choice).count
                    Button("\(choice.name) for \(n) card\(n == 1 ? "" : "s") ·\u{00A0}\(money(store.protectCost(ids, choice)))") {
                        run { ProtectShows.shared.protect(ids, with: choice, store: store) }
                    }
                }
                Button("Cancel") {}
            } message: {
                Text(protectMessage(choices))
            }
    }

    private func protectMessage(_ choices: [ProtectChoice]) -> String {
        let stock = Set(choices.flatMap { c in [c.holder?.supply ?? .pennySleeve] + (c == .topLoader ? [.pennySleeve] : []) })
        let have = SupplyItem.allCases.filter { stock.contains($0) }.map { "\($0.name.lowercased()) \(store.supplyCount($0)) in hand" }
        let why = choices == ProtectChoice.slab
            ? "A slab in a sleeve or a guard comes back from a buyer less often."
            : "A protected card takes no handling wear. A card in a holder takes less water damage and ships with only a mailer."
        return "\(why) Supplies: \(have.joined(separator: ", ")). A shortfall pays the rush price."
    }

    private func recordRip(_ recordable: [SeriesFormat], challenge: UUID?) {
        let items = sealed(ids)
        let ripID = UUID()
        if giveAll && store.canPromiseEpisode(items, formats: recordable) { store.promiseEpisode(ripID) }
        giveAll = false
        store.prepareRecording(items, for: recordable)
        nav.startRip(items, recording: recordable, challengeID: challenge,
                     wheel: store.recordingIsWheel(recordable, challengeID: challenge), ripID: ripID)
    }

    private func sealed(_ ids: Set<UUID>) -> [SealedItem] {
        store.data.sealed.filter { ids.contains($0.id) }
    }

    private func isInStore(_ id: UUID) -> Bool {
        if let c = store.card(id) { return GameStore.isInStore(c.status) }
        return GameStore.isInStore(store.sealedItem(id)?.status)
    }

    private func isSetAside(_ id: UUID) -> Bool {
        store.card(id)?.setAside ?? store.sealedItem(id)?.setAside ?? false
    }
}

/// The PSA bills: the held orders with Pay, and the orders still at PSA with the day their bill comes due
/// (docs/10-grading.md, Paying PSA).
struct GradingBillsBox: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let bills = store.gradingBills.sorted { $0.dueDay < $1.dueDay }
        let total = store.unpaidGradingTotal
        DetailBox(title: "PSA bills") {
            ForEach(bills) { bill in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(bill.cards) card\(bill.cards == 1 ? "" : "s") ·\u{00A0}\(bill.tier)").font(.subheadline)
                        Text(bill.held ? "Graded ·\u{00A0}held until you pay"
                             : "Due in \(max(0, bill.dueDay - store.day)) day\(bill.dueDay - store.day == 1 ? "" : "s"), with the grades")
                            .font(.caption)
                            .foregroundStyle(bill.held ? Theme.orange : Theme.muted)
                    }
                    Spacer()
                    if bill.held {
                        Button("Pay \(money(bill.amount))") { store.payGradingBill(bill.id) }
                            .primaryButton()
                            .disabled(!store.canPay(bill.amount, from: store.gradingAccount))
                    } else {
                        Text(money(bill.amount)).font(.subheadline.monospaced())
                    }
                }
            }
            Text("Total due \(money(total)). You have \(money(store.cash)).")
                .font(.caption.monospacedDigit())
                .foregroundStyle(store.canAfford(total) ? Theme.muted : Theme.orange)
            Text("PSA bills when the grades come back, and charges your cash when it covers the bill. Keep a reserve, or PSA holds the slabs until you pay.")
                .font(.caption2)
                .foregroundStyle(Theme.muted)
        }
    }
}

// MARK: - Rows and header

struct PortfolioHeader: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 0) {
                StatCell(label: "Market value", value: money(store.seenMarketValue))
                StatCell(label: "Paid", value: money(store.paid))
                StatCell(label: "Unrealized", value: signedMoney(store.seenNet),
                         color: store.seenNet >= 0 ? Theme.green : Theme.orange)
            }
            HStack {
                Text("COLLECTION VALUE (PC, MASTER SETS, DISPLAY CASE)")
                    .font(.system(size: 10, weight: .semibold))
                    .kerning(0.8)
                    .foregroundStyle(Theme.muted)
                Spacer()
                Text(money(store.seenCollectionValue))
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
            }
        }
        .padding(12)
        .background(Theme.surface)
        .framed()
    }
}

struct Tag: View {
    let text: String
    var color: Color = Theme.cyan

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .bold))
            .monospacedDigit()
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
    }
}

struct Tags: View {
    @Environment(GameStore.self) private var store
    let pc: Bool
    let status: ItemStatus?
    /// The item's hidden fake tier, and what the player knows (docs/14-counterfeit-risk.md).
    var fake: FakeTier?
    var fakeKnown = false
    var verified = false
    var id: UUID?
    /// A sealed case: its unit count, and the trusted-case tag (Model/Cases.swift).
    var caseUnits: Int?
    var caseFresh = false
    /// The sleeve or holder on a card (docs/56-card-protection.md).
    var protection: String?
    /// The activity tag from the item's placement (docs/66).
    var activity: String?
    /// The owner tag, in the store place only.
    var owner: ItemOwner?

    var body: some View {
        HStack(spacing: 4) {
            if let owner { Tag(text: owner == .store ? "STORE STOCK" : "YOURS", color: owner == .store ? Theme.orange : Theme.muted) }
            if let activity { Tag(text: activity, color: Theme.cyan) }
            if let protection { Tag(text: protection, color: Theme.muted) }
            if let caseUnits { Tag(text: "CASE ×\(caseUnits)", color: Theme.orange) }
            if caseFresh { Tag(text: "CASE FRESH") }
            if pc { Tag(text: "PC", color: Theme.green) }
            if let id, store.isChallengeItem(id) { Tag(text: "CHALLENGE", color: Theme.cyan) }
            if let status { Tag(text: status.tag(today: store.day), color: Theme.orange) }
            if fakeKnown {
                Tag(text: "FAKE", color: .red)
            } else if verified {
                Tag(text: "VERIFIED", color: Theme.green)
            } else if let fake, let id, Counterfeit.eyeballCatches(fake, id: id) {
                Tag(text: "LOOKS OFF", color: Theme.orange)
            }
        }
    }
}

/// A list row: the lead (image and text) and the price block. At accessibility text sizes the price moves under the lead,
/// so it does not run off the edge.
struct SplitRow<Lead: View, Price: View>: View {
    @Environment(\.dynamicTypeSize) private var size
    @ViewBuilder let lead: Lead
    @ViewBuilder let price: Price

    var body: some View {
        if size.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 6) {
                lead
                HStack {
                    price
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                }
            }
        } else {
            HStack(spacing: 12) {
                lead
                Spacer()
                price
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted).frame(width: 12)
            }
        }
    }
}

struct SealedRow: View {
    @Environment(GameStore.self) private var store
    let item: SealedItem
    let market: Double
    var count = 1
    var paid: Double?
    /// Inventory by place (docs/66): the row shows the activity tag in place of the status tag.
    var placement: ItemPlacement?
    /// The owner tag shows only where the two owners mix: the store.
    var showOwner = false
    /// A search result shows the word for its place.
    var placeWord: String?
    /// The change of the whole stack. Nil: the change of this item times the count.
    var stackChange: PriceChangeInfo?

    var body: some View {
        SplitRow {
            HStack(spacing: 12) {
            ProductImage(url: SetLibrary.product(item.productID, in: item.setSlug)?.image, setName: SetLibrary.set(item.setSlug).name)
                .frame(width: 43, height: 60)
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .top, spacing: 6) {
                    Text(item.name).font(.subheadline.weight(.medium)).lineLimit(3)
                    Spacer(minLength: 0)
                    CountBadge(count: count)
                }
                Text(count > 1 ? "\(quoteText(market, spread: item.quoteSpread)) each" : "\(item.packs) pack\(item.packs == 1 ? "" : "s")")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.muted)
                Tags(pc: item.pc, status: placement == nil ? item.status : nil, fake: item.fake, fakeKnown: item.isKnownFake,
                     verified: item.isVerified, id: item.id, caseUnits: item.caseUnits, caseFresh: item.isCaseFresh,
                     activity: placement?.activity, owner: showOwner ? placement?.owner : nil)
                if let placeWord { Text(placeWord).font(.caption).foregroundStyle(Theme.muted) }
            }
            }
        } price: {
            VStack(alignment: .trailing, spacing: 3) {
                let ask: Double? = { if case .listed(let listing) = item.status, listing.auctionEndDay == nil { return listing.price }; return nil }()
                Text(ask == nil ? "MKT" : "ASK").font(.system(size: 9, weight: .semibold)).foregroundStyle(Theme.muted)
                Text(ask.map { money($0 * Double(count)) } ?? quoteText(market * Double(count), spread: item.quoteSpread))
                    .font(.subheadline.monospaced().weight(.semibold))
                // The change since the item arrived (docs/66, Part 5).
                // A change of $0.00 shows nothing: it adds noise to every new item.
                if let change = stackChange ?? store.priceChange(of: item).map({ PriceChangeInfo(startDay: $0.startDay, start: $0.start * Double(count), now: $0.now * Double(count)) }) {
                    if abs(change.change) >= 0.005 {
                        Text(PriceChange.short(change)).font(.caption.monospaced()).foregroundStyle(PriceChange.color(change.change))
                    }
                }
                Text("paid \(money(paid ?? item.paid * Double(count)))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
        }
    }
}

/// A product photo on a white tile, or the drawn pack when there is no photo.
struct ProductImage: View {
    let url: String?
    let setName: String

    var body: some View {
        if let url, let u = URL(string: url) {
            RemoteCardImage(url: u, name: "", upright: false)
                .aspectRatio(contentMode: .fit)
                .padding(2)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 3))
        } else {
            PackArt(setName: setName, sheen: 0)
        }
    }
}

struct CardRow: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dynamicTypeSize) private var size
    let card: OwnedCard
    var count = 1
    /// Inventory by place (docs/66): the row shows the activity tag in place of the status tag.
    var placement: ItemPlacement?
    /// The owner tag shows only where the two owners mix: the store.
    var showOwner = false
    /// A search result shows the word for its place.
    var placeWord: String?
    /// The change of the whole stack. Nil: the change of this item times the count.
    var stackChange: PriceChangeInfo?

    var body: some View {
        SplitRow {
            HStack(spacing: 12) {
            CardOrSlab(image: card.print.image, name: card.print.name, grade: card.grade, subgrades: card.slabSubgrades, certID: card.id)
                .frame(width: 43, height: 60)
                .protectionLook(card)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(card.print.name).font(.subheadline.weight(.medium)).lineLimit(size.isAccessibilitySize ? 3 : 1)
                        .layoutPriority(1)
                    // The variant tells two prints of one name apart, for example a Master Ball pattern.
                    if card.grade == nil, !size.isAccessibilitySize, !card.print.variantShort.isEmpty {
                        Text(card.print.variantShort).font(.caption2).foregroundStyle(Theme.muted).lineLimit(1)
                    }
                    if let error = card.copyError { Tag(text: error.label.uppercased(), color: Theme.green) }
                    Spacer(minLength: 0)
                    CountBadge(count: count)
                }
                // Line 2: the set and the condition, with the status badge. The PSA prices are on the detail screen.
                let tags = Tags(pc: card.pc, status: placement == nil ? card.status : nil, fake: card.fake, fakeKnown: card.isKnownFake,
                                verified: card.isVerified, id: card.id, protection: card.protectionTag,
                                activity: placement?.activity, owner: showOwner ? placement?.owner : nil)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 6) { detailLine.lineLimit(1); tags }
                    VStack(alignment: .leading, spacing: 3) { detailLine.lineLimit(size.isAccessibilitySize ? 4 : 1); tags }
                }
                if let placeWord { Text(placeWord).font(.caption).foregroundStyle(Theme.muted) }
            }
            }
        } price: {
            VStack(alignment: .trailing, spacing: 3) {
                priceLabel
                if let ask = askPrice {
                    Text(money(ask * Double(count))).font(.subheadline.monospaced().weight(.semibold))
                    if count > 1 { Text("\(money(ask)) each").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted) }
                } else {
                    Text(quoteText(card.seen * Double(count), spread: card.quoteSpread)).font(.subheadline.monospaced().weight(.semibold))
                    if count > 1 {
                        Text("\(quoteText(card.seen, spread: card.quoteSpread)) each").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                }
                // The change since the card arrived (docs/66, Part 5).
                if let change = stackChange ?? store.priceChange(of: card).map({ PriceChangeInfo(startDay: $0.startDay, start: $0.start * Double(count), now: $0.now * Double(count)) }) {
                    if abs(change.change) >= 0.005 {
                        Text(PriceChange.short(change)).font(.caption.monospaced()).foregroundStyle(PriceChange.color(change.change))
                    }
                }
                Text((card.isPulled ? card.paid.map { "cost \(money($0))" } ?? "pulled" : "paid \(money(card.paid ?? 0))") + (count > 1 ? " each" : ""))
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
        }
    }
}

extension CardRow {
    /// The set line of the row. A slab shows its grade first. A raw card ends with its wear, in the color of the wear.
    var detailLine: some View {
        Group {
            if let grade = card.grade {
                Text("\(grade.label) ·\u{00A0}\(card.print.rarityCode(in: card.setSlug)) ·\u{00A0}\(card.print.setName(card.setSlug))")
                    .foregroundStyle(Theme.cyan)
            } else {
                let wearColor: Color = card.condition.wear == .nearMint ? Theme.green : card.condition.wear == .lightlyPlayed ? Theme.orange : .red
                // The wear comes first, so a long set name is the part that gets cut.
                let rest = card.print.setName(card.setSlug)
                Text("\(Text(card.condition.wear.short).foregroundStyle(wearColor))\(Text(" · " + rest).foregroundStyle(Theme.muted))")
            }
        }
        .font(.caption.monospacedDigit())
    }

    /// "ASK" when the card is listed at a fixed price, else "MKT".
    var priceLabel: some View {
        Text(askPrice == nil ? "MKT" : "ASK").font(.system(size: 9, weight: .semibold)).foregroundStyle(Theme.muted)
    }

    /// The fixed listing price of the card, or nil when it has none. Then the row shows the market price.
    var askPrice: Double? {
        if case .listed(let listing) = card.status, listing.auctionEndDay == nil { return listing.price }
        return nil
    }
}

struct BulkRow: View {
    let group: BulkGroup

    var body: some View {
        SplitRow {
            HStack(spacing: 12) {
            Image(systemName: "square.stack.3d.up.fill")
                .font(.title2)
                .foregroundStyle(Theme.muted)
                .frame(width: 43, height: 60)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("Bulk ·\u{00A0}\(SetLibrary.set(group.setSlug).name)").font(.subheadline.weight(.medium))
                    if group.isBoxed { Tag(text: "BOXED", color: Theme.muted) }
                }
                Text("\(group.cards.count) card\(group.cards.count == 1 ? "" : "s") ·\u{00A0}\(group.moved ? "moved" : "rip") on day \(group.day + 1)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
            }
            }
        } price: {
            Text(money(group.value)).font(.subheadline.monospaced().weight(.semibold))
        }
    }
}

struct EmptyTab: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Theme.muted)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 36)
            .padding(.horizontal, 16)
    }
}

/// The condition and the front cut of a raw card, as the player can read them, on one line.
struct RawLooks: View {
    @Environment(GameStore.self) private var store
    let condition: Condition

    var body: some View {
        ConditionLine(condition: condition, tool: store.data.centeringTool)
    }
}

/// The grading box: cards set aside for the next grading order, to any company and level, and the button that sends
/// them (Model/PsaBox.swift). It shows the progress to PSA Value Bulk, which needs 20 cards.
struct PsaBoxBanner: View {
    @Environment(GameStore.self) private var store
    /// `bulk`: the box can go as a Value Bulk order now, so the sheet opens on it.
    let send: (_ bulk: Bool) -> Void

    var body: some View {
        let box = store.psaBox
        let tier = store.psaBulkTier
        let need = tier?.minCards ?? 20
        let risk = store.psaBoxUpchargeRisk.count
        let bulkReady = store.psaBoxBlock == nil
        DetailBox(title: "Grading box ·\u{00A0}\(box.count) card\(box.count == 1 ? "" : "s")") {
            Text("Cards in the box stay home. Send them to any grader, at any level.").font(.caption).foregroundStyle(Theme.muted)
            HStack {
                Text("PSA Value Bulk ·\u{00A0}\(min(box.count, need)) of \(need)").font(.caption.monospacedDigit())
                ProgressView(value: Double(min(box.count, need)), total: Double(need)).tint(Theme.cyan)
            }
            if let tier {
                Text(bulkReady ? "Value Bulk is ready: \(money(store.gradingFee(tier, .psa) * Double(box.count))) for \(box.count) cards, billed when the grades come back."
                               : (store.psaBoxBlock ?? "").hasSuffix(".") ? (store.psaBoxBlock ?? "") : "Value Bulk: \(store.psaBoxBlock ?? "").")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            if risk > 0, let cap = tier?.maxValue {
                Text("\(risk) card\(risk == 1 ? "" : "s") could grade over \(money(cap)). PSA upcharges a card worth more than the level allows.")
                    .font(.caption).foregroundStyle(Theme.orange)
            }
            Button { send(bulkReady) } label: {
                Text("Send the box to a grader").frame(maxWidth: .infinity)
            }
            .primaryButton()
            .disabled(box.isEmpty)
            // A box that waits for the runner (Model/StaffRunner.swift).
            if let packed = store.data.packedBox {
                HStack {
                    Text("Packed for the runner: \(packed.cardIDs.count) cards, PSA \(packed.tier)").font(.subheadline)
                    Spacer()
                    Button("Unpack") { store.unpackGradingBox() }.buttonStyle(PillStyle())
                }
            } else if store.staff.contains(where: { $0.role == .runner }), !box.isEmpty {
                Menu("Pack it for the runner") {
                    ForEach(Balance.gradingTiers[.psa] ?? [], id: \.self) { t in
                        Button("PSA \(t.name) ·\u{00A0}\(money(store.gradingFee(t, .psa) * Double(box.count)))") { store.packGradingBox(t) }
                            .disabled(store.packBoxBlock(t) != nil)
                    }
                }
                .font(.subheadline)
            }
        }
    }
}
