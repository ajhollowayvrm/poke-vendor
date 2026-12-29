import SwiftUI

/// The sub nav of a show item list.
enum ItemTab: CaseIterable {
    case singles, slabs, sealed

    var title: String {
        switch self {
        case .singles: "Singles"
        case .slabs: "Slabs"
        case .sealed: "Sealed"
        }
    }

    static func of(_ item: ShowItem) -> ItemTab {
        item.kind == .sealed ? .sealed : item.graded ? .slabs : .singles
    }

    /// Before the first tap, the list opens on the first tab that has an item.
    static func shown(_ picked: ItemTab?, in items: [ShowItem]) -> ItemTab {
        picked ?? allCases.first { t in items.contains { of($0) == t } } ?? .singles
    }
}

/// The tab control, with the picked and total count of each tab. An empty tab says so.
struct ItemTabPicker: View {
    let items: [ShowItem]
    let picked: Set<UUID>
    let tab: ItemTab
    /// What the player does with the items, for the empty text.
    let verb: String
    let select: (ItemTab) -> Void

    var body: some View {
        Picker("Item type", selection: Binding(get: { tab }, set: { select($0) })) {
            ForEach(ItemTab.allCases, id: \.self) { t in
                let all = items.filter { ItemTab.of($0) == t }
                Text("\(t.title) \(all.count { picked.contains($0.id) })/\(all.count)").tag(t)
            }
        }
        .adaptiveSegmented()
        if !items.contains(where: { ItemTab.of($0) == tab }) {
            Text("You have no \(tab.title.lowercased()) to \(verb).")
                .font(.subheadline).foregroundStyle(Theme.muted)
        }
    }
}

struct SetupStage: View {
    @Environment(GameStore.self) private var store
    let session: ShowSession
    @State private var tableOptions = false
    /// The item list tab that the player picked. Nil until the first tap.
    @State private var pickedTab: ItemTab?

    var body: some View {
        let items = session.loadItems
        let used = session.usage(items)
        let table = session.hasTable
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(!table ? "Pack your bag" : session.venue.isShow ? "Set up your table" : "Lay out your cards").font(.title3.bold())
                    Text(table ? "Pick what to bring, and set your prices. Buyers haggle, so a markup leaves room to come down."
                         : "You have no table, so nothing in the bag is for sale. Pack what you want to trade\(session.venue.isShow ? " to vendors" : "")\(session.hasGradingBooth ? " or grade at the booth" : ""). You cannot come back for more.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)
                    if session.bansInPrintSealed {
                        VStack(alignment: .leading, spacing: 4) {
                            NoInPrintTag()
                            Text("This show bans sealed product that stores sell now. Bring singles, slabs, or out-of-print sealed.")
                                .font(.caption).foregroundStyle(Theme.orange)
                        }
                    }
                    if table {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("PRICE").font(.system(size: 11, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                        Picker("Price", selection: Binding(get: { session.useDoctrine ? -1 : session.markup },
                                                           set: { session.useDoctrine = $0 < 0; if $0 > 0 { session.markup = $0 } })) {
                            Text("90%").tag(0.9)
                            Text("Market").tag(1.0)
                            Text("110%").tag(1.10)
                            Text("125%").tag(1.25)
                            Text("My rules").tag(-1.0)
                        }
                        .adaptiveSegmented()
                        if session.useDoctrine {
                            Text("Each item gets the price of your pricing rules, by its kind and its value. A locked price wins.")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                    tableOptionsButton
                    if session.venue.tableRules, store.hasUpgrade(.showcaseCase), store.showcaseHasItems {
                        let count = store.showcaseUsed
                        VStack(alignment: .leading, spacing: 4) {
                            Toggle(isOn: Bindable(session).showcaseBrought) {
                                Text("Bring the display case ·\u{00A0}\(count) item\(count == 1 ? "" : "s") ·\u{00A0}\(money(store.showcaseValue))")
                                    .font(.subheadline)
                            }
                            Text("\(Int((store.showcaseDraw * 100).rounded()))% more people, whales \(Int((store.showcaseWhaleChance * 100).rounded()))% of visitors, and \(Int(Balance.showcaseSetupMinutes)) more minutes to set up. Display case items are not on the table, but a whale can ask to buy one. Each item has your case price, and a buyer pays at most \(Int(((Balance.showcaseBuyerTop.upperBound - 1) * 100).rounded()))% over market.")
                                .font(.caption)
                                .foregroundStyle(Theme.muted)
                        }
                    }
                    // The store showcase can come to a show. It sells only where it is (docs/63-store-ties.md, part 4).
                    if session.venue.isShow, session.venue.tableRules, store.hasStoreShowcase, store.storeShowcaseHasItems, !session.packed {
                        let count = store.storeShowcaseUsed
                        let value = store.storeShowcaseValue
                        VStack(alignment: .leading, spacing: 4) {
                            Toggle(isOn: Bindable(session).storeCaseBrought) {
                                Text("Bring the store case ·\u{00A0}\(count) item\(count == 1 ? "" : "s") ·\u{00A0}\(money(value))")
                                    .font(.subheadline)
                            }
                            Text("Its items sell only at this show today, and the sales pay the business. The store has no case until it goes back after the show.")
                                .font(.caption)
                                .foregroundStyle(Theme.muted)
                        }
                    }
                    }
                    if session.venue.isShow, let show = session.show { SpotterSetupBox(session: session, show: show) }
                    if session.venue.tableRules { crowdBox }
                    if items.isEmpty {
                        Text("You have nothing to \(table ? "sell" : "carry"). Master set cards, listed items, and items at a grader stay home.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.muted)
                    }
                    HStack {
                        Text("\(table ? "BRING" : "CARRY") ·\u{00A0}\(session.bring.count) of \(items.count)")
                            .font(.system(size: 11, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                        Spacer()
                        if !items.isEmpty {
                            Button("Fill") { session.fillBring() }
                                .font(.caption.weight(.semibold))
                                .disabled(session.packed)
                            Button("Clear") { session.clearBring() }
                                .font(.caption.weight(.semibold))
                                .padding(.leading, 8)
                        }
                    }
                    if session.venue.limitsLoad { loadBox(items, used: used) }
                    let tab = ItemTab.shown(pickedTab, in: items)
                    let tabItems = items.filter { ItemTab.of($0) == tab }
                    if !items.isEmpty {
                        ItemTabPicker(items: items, picked: session.bring, tab: tab, verb: table ? "sell" : "carry") { pickedTab = $0 }
                    }
                    // Every item shows in its set, newest set first. Copies of one sealed product share a stack row.
                    let units = stacks(tabItems, key: { $0.kind == .sealed ? Self.stackKey($0) : $0.id.uuidString })
                    SetSections(items: units, list: "show", slug: { $0.items[0].setSlug }, count: { $0.items.count }) { stack in
                        if stack.items.count == 1 {
                            bringRow(stack.items[0], items: items, used: used)
                        } else {
                            stackRow(stack, items: items, used: used)
                        }
                    }
                }
                .padding(16)
            }
            // A pinned footer must not cover the last control: the scroll ends 24 pt above it.
            .contentMargins(.bottom, 24, for: .scrollContent)
            .safeAreaInset(edge: .bottom, spacing: 0) { footer(table: table, items: items) }
        }
        .sheet(isPresented: $tableOptions) { tableOptionsSheet }
    }

    /// The row that opens the table options. It shows the choices now, so the player need not open it to read them.
    private var tableOptionsButton: some View {
        Button { tableOptions = true } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Table options").font(.subheadline.weight(.semibold))
                    Text("Payment: \(store.paymentPolicy.label)\(session.venue.tableRules ? " · Helper: \(helperName)" : "")")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
            }
            .padding(12)
            .tapTarget()
            .background(Theme.surface)
            .framed()
        }
        .buttonStyle(.plain)
    }

    private var helperName: String {
        session.helper.map { $0 == .friend ? "Friend" : "Paid" } ?? "None"
    }

    /// Payment and Helper. They change seldom, so they sit in a sheet and not above the item list.
    private var tableOptionsSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    PaymentPolicyPicker()
                    if session.venue.tableRules { helperBox }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Table options")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { tableOptions = false } }
            }
        }
        .presentationDetents([.medium, .large])
    }

    /// One line above the pinned buttons: when the table opens, how long the setup takes, and the storage stop.
    @ViewBuilder private func summaryLine(items: [ShowItem]) -> some View {
        let stop = session.storageStop(items)
        let setup = session.setupMinutes(items) + (stop ?? 0)
        let late = session.setupRunsLate(setup: setup)
        let parts = ["Opens \(session.openingClock(setup: setup))", "setup \(Int(session.setupMinutes(items))) min"]
            + (stop.map { ["storage stop +\(Int($0)) min"] } ?? [])
        Text(parts.joined(separator: " · "))
            .font(.caption.weight(.semibold))
            .foregroundStyle(late ? Theme.orange : Theme.muted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 10)
    }

    private func footer(table: Bool, items: [ShowItem]) -> some View {
        VStack(spacing: 0) {
            if table, session.venue.tableRules { summaryLine(items: items) }
            HStack(spacing: 10) {
                if !table {
                    Button { session.walkFloor() } label: { Text("Walk the floor").frame(maxWidth: .infinity) }
                        .primaryButton()
                } else if session.venue.hasFloor {
                    Button("Walk the floor") { session.walkFloor() }
                        .buttonStyle(.borderedTap)
                } else {
                    Button("Leave") { session.packUp() }
                        .buttonStyle(.borderedTap)
                }
                if table {
                    Button { session.openTable() } label: { Text(session.venue.isShow ? "Open the table" : "Start dealing").frame(maxWidth: .infinity) }
                        .primaryButton()
                        .disabled(session.bring.isEmpty)
                }
            }
            .controlSize(.large)
            .padding(16)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .pinnedFooter()
    }

    /// A helper works the table while the player walks the floor (docs/20-card-shows.md, A helper at the table).
    private var helperBox: some View {
        let options: [ShowHelper?] = [nil] + (store.friendCanHelp || session.helper == .friend ? [.friend] : []) + [.paid]
        return VStack(alignment: .leading, spacing: 6) {
            Text("HELPER").font(.system(size: 11, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
            Picker("Helper", selection: Bindable(session).helper) {
                ForEach(options, id: \.self) { option in
                    Text(option.map { $0 == .friend ? "Friend" : "Paid ·\u{00A0}\(money(Balance.paidHelperFee))" } ?? "None").tag(option)
                }
            }
            .adaptiveSegmented()
            .disabled(session.opened)
            Text(session.helper == nil
                 ? "A helper sells at your asking price while you walk the floor. Setup takes \(Int(((1 - Balance.helperSetupFactor) * 100).rounded()))% less. A friend is free and helps one day in \(Balance.friendHelperGapDays). A paid helper costs \(money(Balance.paidHelperFee)) for each show day."
                 : "Your helper sells to buyers at your asking price while you are on the floor. A seller or a trader waits for you, up to 30 minutes.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
    }

    /// Who comes to this venue (docs/29-packing-and-crowds.md).
    private var crowdBox: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("THE CROWD").font(.system(size: 11, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
            Text(session.venue.crowd.summary).font(.subheadline)
            if let type = session.venue.rumorType {
                Text("A rumor was true: more \(type.rumorWords) than usual.").font(.caption).foregroundStyle(Theme.green)
            }
            if let want = session.tradeWant {
                Text("Traders want \(want.label).").font(.caption).foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The bins, and at a table, the setup time and the turnout of the load.
    private func loadBox(_ items: [ShowItem], used: [CarryBin: Int]) -> some View {
        // A stop at the storage unit on the way comes before the setup (Model/Storage.swift).
        let stop = session.storageStop(items)
        let setup = session.setupMinutes(items) + (stop ?? 0)
        let late = session.setupRunsLate(setup: setup)
        return VStack(alignment: .leading, spacing: 4) {
            Text(CarryBin.allCases.map { "\($0.name) \(used[$0, default: 0])/\(store.capacity($0))" }.joined(separator: " ·\u{00A0}"))
                .font(.caption.monospaced())
            if let stop {
                let stops = session.storageStops(items).map { $0 == .ownStore ? "your store" : "your storage unit" }.joined(separator: " and ")
                Text("Stop at \(stops) on the way: +\(Int(stop)) min").font(.caption).foregroundStyle(Theme.orange)
            } else if !store.storageLoanable.cards.isEmpty || !store.storageLoanable.sealed.isEmpty
                        || !store.backRoomLoanable.cards.isEmpty || !store.backRoomLoanable.sealed.isEmpty, session.venue.isShow, !session.packed {
                Text("Items marked IN STORAGE or IN THE BACK ROOM are away from home. Packing one adds a stop on the way.").font(.caption).foregroundStyle(Theme.muted)
            }
            if session.venue.tableRules {
            // The setup time and the open time are in the line above the buttons.
            Text("Turnout \(Int((session.turnout(items) * 100).rounded()))%")
                .font(.caption)
                .foregroundStyle(Theme.muted)
            if late {
                Text("The setup ends after the doors close. Bring less.").font(.caption).foregroundStyle(Theme.orange)
            }
            // Price stickers go on at the setup when the stock covers the load (docs/57).
            if session.tableGear, !items.isEmpty {
                let have = store.supplyCount(.priceSticker)
                Text(have >= items.count ? "Price stickers: \(items.count) of \(have) go on the load. Buyers open closer to your price."
                                         : "Price stickers: \(have) in hand, and the load needs \(items.count). The table goes without stickers.")
                    .font(.caption2)
                    .foregroundStyle(have >= items.count ? Theme.muted : Theme.orange)
            }
            let bare = session.unsleevedLoad(items).count
            if bare > 0 {
                let short = max(0, bare - store.supplyCount(.pennySleeve))
                Button("Sleeve the load ·\u{00A0}\(bare) card\(bare == 1 ? "" : "s")") { session.sleeveLoad(items) }
                    .font(.caption.weight(.semibold))
                Text("A sleeve stops handling wear. It uses \(bare) penny sleeve\(bare == 1 ? "" : "s")\(short > 0 ? ", and you buy \(short) at the rush price" : "").")
                    .font(.caption2)
                    .foregroundStyle(Theme.muted)
            }
            }
        }
    }

    /// Why an item cannot go in the load.
    private func blockReason(_ item: ShowItem, used: [CarryBin: Int]) -> String {
        if session.packed { return "Your load left the car. You can only take items out." }
        let bin = CarryBin.of(item)
        let room = store.capacity(bin)
        if store.carrySpace(item) > room {
            return "Too big: it needs \(store.carrySpace(item)) spaces, and your \(bin.name.lowercased()) holds \(room)."
        }
        return "Your \(bin.name.lowercased()) is full."
    }

    /// Copies of sealed product share a row when they are the same product at the same market price.
    private static func stackKey(_ item: ShowItem) -> String {
        "\(item.productID ?? item.name)|\(item.detail)|\(item.isCase)|\(item.packs)|\(item.market)|\(item.pc)|\(item.fromStore)|\(item.fromStorage == true)|\(item.fromBackRoom == true)|\(item.fakeKnown)"
    }

    /// One row for a stack of identical sealed copies. The stepper sets how many copies go in the load.
    private func stackRow(_ stack: ItemStack<ShowItem>, items: [ShowItem], used: [CarryBin: Int]) -> some View {
        let item = stack.items[0]
        let total = stack.items.count
        let n = stack.items.filter { session.bring.contains($0.id) }.count
        let next = stack.items.first { !session.bring.contains($0.id) }
        let canAdd = next.map { !session.packed && session.fits($0, usage: used) } ?? false
        let blocked = next.flatMap { canAdd ? nil : blockReason($0, used: used) }
        let shown = session.venue.tableRules ? stack.items.map { store.tableShowings($0.id) }.max() ?? 0 : 0
        let icon = n == 0 ? "circle" : n == total ? "checkmark.circle.fill" : "circle.lefthalf.filled"
        return VStack(alignment: .leading, spacing: 6) {
            Button {
                session.setBring(stack.items, count: n == 0 ? total : 0, items: items)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: icon)
                        .foregroundStyle(n > 0 ? Theme.cyan : Theme.muted)
                    VStack(alignment: .leading, spacing: 2) {
                        ItemLine(item: item, count: total)
                        if shown > 0 {
                            Text("On a table \(shown)× in 3 weeks").font(.caption2).foregroundStyle(Theme.orange)
                        }
                        if session.venue.limitsLoad, store.carrySpace(item) > 1 {
                            Text("\(store.carrySpace(item)) spaces each").font(.caption2).foregroundStyle(Theme.muted)
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        if session.hasTable {
                            Text(money(session.asking(item))).font(.subheadline.monospaced())
                            Text("each ·\u{00A0}mkt \(item.quotedText)").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                        } else {
                            Text(item.quotedText).font(.subheadline.monospaced())
                            Text("each").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                    }
                }
                .opacity(n > 0 || canAdd ? 1 : 0.5)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(n == 0 && !canAdd)
            Stepper("Bring \(n) of \(total)",
                    value: Binding(get: { n }, set: { session.setBring(stack.items, count: $0, items: items) }),
                    in: 0...(canAdd ? total : n))
                .font(.caption)
                .padding(.leading, 34)
            if let blocked, n < total {
                Text(blocked).font(.caption2).foregroundStyle(Theme.muted).padding(.leading, 34)
            }
        }
    }

    private func bringRow(_ item: ShowItem, items: [ShowItem], used: [CarryBin: Int]) -> some View {
        let on = session.bring.contains(item.id)
        // After the first trip to the floor, the load can only get smaller.
        let fits = on || (!session.packed && session.fits(item, usage: used))
        let shown = session.venue.tableRules ? store.tableShowings(item.id) : 0
        let blocked = fits ? nil : blockReason(item, used: used)
        return Button {
            session.toggleBring(item, items: items)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(on ? Theme.cyan : Theme.muted)
                VStack(alignment: .leading, spacing: 2) {
                    ItemLine(item: item)
                    if shown > 0 {
                        Text("On a table \(shown)× in 3 weeks").font(.caption2).foregroundStyle(Theme.orange)
                    }
                    if session.venue.limitsLoad, item.kind == .sealed, store.carrySpace(item) > 1 {
                        Text("\(store.carrySpace(item)) spaces").font(.caption2).foregroundStyle(Theme.muted)
                    }
                    if let blocked {
                        Text(blocked).font(.caption2).foregroundStyle(Theme.muted)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    if session.hasTable {
                        Text(money(session.asking(item))).font(.subheadline.monospaced())
                        Text("mkt \(item.quotedText)").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                    } else {
                        Text(item.quotedText).font(.subheadline.monospaced())
                    }
                }
            }
            .opacity(fits ? 1 : 0.5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!fits)
    }
}
