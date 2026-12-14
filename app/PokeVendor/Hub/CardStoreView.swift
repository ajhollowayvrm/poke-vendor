import SwiftUI

/// The player's own card store: the lease, the shelves, the prices, the staff, and the fixtures
/// (docs/22-own-store.md).
struct CardStoreView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @Environment(\.dynamicTypeSize) private var dynamicType
    @State private var name = ""
    @State private var signing: StoreLocation?
    /// Take an investor at the lease (Model/StoreOpening.swift).
    @State private var withInvestor = false
    @State private var term = Balance.leaseTerms[0]
    @State private var stocking = false
    @State private var closing = false
    @State private var offerResult: String?
    @State private var reliefResult: String?
    @State private var onlineSheet: SellRequest?
    @State private var caseRequest: CaseRequest?

    /// The sections of the store screen. The store has many boxes, so each tab shows a few of them.
    enum StoreTab: String, CaseIterable {
        case today = "Today", shelves = "Shelves", buying = "Buying", staff = "Staff", setup = "Setup"
    }

    @AppStorage("storeTab") private var tab: StoreTab = .today
    /// Select mode on the shelves: the picked items, and the kind of stock that shows.
    @State private var selectingShelf = false
    @State private var shelfPick: Set<UUID> = []
    @State private var shelfKind: ShelfKind = .all
    /// The order of the singles and slabs on the shelves. "PSA 10 price" puts the best grading candidates first.
    @AppStorage("shelfSort") private var shelfSort: ShelfSort = .price
    /// Raw singles picked on the shelves to send to a grader.
    @State private var gradeRequest: GradeRequest?
    @State private var confirmShelfBreak = false
    /// List all online picked both raw singles and slabs: the player picks the channels.
    @State private var listAllMixed: Set<UUID>?
    @State private var confirmCloseToday = false
    @State private var seed = Balance.accountSeeds[1]

    enum ShelfKind: String, CaseIterable { case all = "All", singles = "Singles", slabs = "Slabs", sealed = "Sealed" }
    enum ShelfSort: String, CaseIterable { case price = "Shelf price", psa10 = "PSA 10 price" }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                AccountsLine()
                if let s = store.cardStore {
                    storeHeader(s)
                    if store.day < s.openDay {
                        Banner(text: "The build-out finishes on day \(s.openDay + 1). You can stock the shelves now.", color: Theme.cyan,
                               icon: "hammer")
                    }
                    rentBanner(s)
                    if store.pendingDecision != nil { DecisionCard() }
                    let inbox = store.inboxSummary
                    if dynamicType.isAccessibilitySize {
                        tabStrip(inbox)
                    } else {
                        Picker("Section", selection: $tab) {
                            ForEach(StoreTab.allCases, id: \.self) { t in Text(t.rawValue).tag(t) }
                        }
                        .pickerStyle(.segmented)
                        .overlay { tabBadges(inbox) }
                    }
                    switch tab {
                    case .today:
                        if store.openingInProgress { OpeningBox() }
                        todayBox(s)
                        OrdersAndHoldsBox()
                        PullListBox()
                        MarketingLinkRow()
                        WalletLinkRow()
                        numbersBox
                        BusinessLink(waiting: inbox.storeBusiness)
                    case .shelves:
                        shelvesBox
                        if store.hasBackRoom { backRoomBox }
                        pricesBox(s)
                        bulkBox(s)
                    case .buying:
                        SetPollRow()
                        buylistBox(s)
                        StoreCreditBox()
                        StoreSealedBuylistBox()
                        CollectorLotBox()
                        StoreConsignmentBox()
                    case .staff:
                        staffBox(s)
                        hoursBox(s)
                    case .setup:
                        fixturesBox
                        StoreEventsBox()
                        StoreSpaceBox()
                        leaseBox(s)
                        MoveStoreBox()
                    }
                } else {
                    pitch
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(store.cardStore?.name ?? "Your own store")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $stocking) { StockShelvesSheet() }
        #if DEBUG
        // Screenshot aid: `-stocking` opens the Stock the shelves sheet.
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-stocking"), store.cardStore != nil { stocking = true } }
        // Screenshot aid: `-sealedshelf` shows the sealed stock on the shelves.
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-sealedshelf") { shelfKind = .sealed } }
        // Screenshot aid: `-listall` opens List all online with the split (raw on TCGplayer, slabs on eBay).
        .onAppear {
            if ProcessInfo.processInfo.arguments.contains("-listall") {
                let ids = Set(store.storeStock.cards.filter { $0.onlineListing == nil }.map(\.id))
                onlineSheet = SellRequest(ids: ids, startAll: true, split: true)
            }
        }
        #endif
        .sheet(item: $onlineSheet) { SellSheet(ids: $0.ids, startAll: $0.startAll, alsoOnline: true, startChannel: $0.channel, splitRawSlabs: $0.split) }
        .sheet(item: $caseRequest) { CaseOpenSheet(source: $0.source, onDone: { _ in }) }
        .sheet(item: $gradeRequest) { GradeSheet(ids: $0.ids, fromStore: true) }
        .confirmationDialog("Sign the lease?", isPresented: Binding(isPresent: $signing),
                            titleVisibility: .visible, presenting: signing) { location in
            Button("Sign for \(money(store.leaseUpfront(location, term: term) - (withInvestor ? store.investorMoney(location) : 0) + seed))") {
                store.signLease(location, term: term, name: name, investor: withInvestor, seed: seed)
            }
            Button("Cancel") {}
        } message: { location in
            Text(leaseMessage(location))
        }
        .confirmationDialog("Close the store?", isPresented: $closing, titleVisibility: .visible) {
            if let s = store.cardStore {
                let buyout = store.leaseBuyout(s)
                Button(buyout > 0 ? "Close and pay \(money(buyout))" : "Close the store", role: .destructive) { store.closeStore() }
                    .disabled(!store.canCloseStore)
            }
            Button("Cancel") {}
        } message: {
            if let s = store.cardStore, store.leaseBuyout(s) > 0 {
                Text("The lease runs to day \((s.lease?.endDay ?? 0) + 1). The business account pays the buyout, and the landlord keeps the \(money(s.deposit)) deposit. The money left in the business account comes to you. Your stock comes home tomorrow. The fixtures stay with the building.")
            } else {
                Text("The landlord gives back the deposit. The money in the business account comes to you. Your stock comes home tomorrow. The fixtures stay with the building.")
            }
        }
    }

    /// The count of work on each tab (the same counts as the badges).
    private func tabCounts(_ inbox: InboxSummary) -> [StoreTab: Int] {
        [.today: inbox.storeToday + inbox.storeBusiness, .buying: inbox.storeBuying, .staff: store.staff.isEmpty ? store.candidates.count : 0]
    }

    /// At large text the five tabs do not fit in a picker, and a menu hides them. A strip that scrolls shows every tab.
    private func tabStrip(_ inbox: InboxSummary) -> some View {
        let counts = tabCounts(inbox)
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(StoreTab.allCases, id: \.self) { t in
                    Button { tab = t } label: {
                        Text(t.rawValue + (counts[t].map { $0 > 0 ? " · \($0)" : "" } ?? ""))
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .background(tab == t ? Theme.cyan : Theme.surface)
                            .foregroundStyle(tab == t ? Color.black : Theme.text)
                            .overlay(Rectangle().stroke(Theme.line))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(tab == t ? .isSelected : [])
                }
            }
        }
    }

    /// A count on each tab that has work. The tabs are equal parts of the picker, so each badge sits at its tab's corner.
    @ViewBuilder private func tabBadges(_ inbox: InboxSummary) -> some View {
        if !dynamicType.isAccessibilitySize {
            let counts = tabCounts(inbox)
            HStack(spacing: 0) {
                ForEach(StoreTab.allCases, id: \.self) { t in
                    Color.clear.overlay(alignment: .topTrailing) {
                        if let n = counts[t], n > 0 {
                            Text("\(n)")
                                .font(.caption2.bold().monospacedDigit())
                                .foregroundStyle(.black)
                                .padding(.horizontal, 5)
                                .background(Theme.orange, in: Capsule())
                                .offset(x: -2, y: -6)
                                .accessibilityLabel("\(n) waiting")
                        }
                    }
                }
            }
            .allowsHitTesting(false)
        }
    }

    private func leaseLine(_ title: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(Theme.text).frame(width: 64, alignment: .leading)
            Text(text).font(.caption).foregroundStyle(Theme.muted)
        }
    }

    /// The terms of the lease, for the signing dialog.
    private func leaseMessage(_ location: StoreLocation) -> String {
        let endDay = store.day + term * Balance.rentCycleDays + 1
        let rent = money(location.rent(term: term))
        let overhead = money(location.fixedOverhead)
        let fee = Int(Balance.cardFeeRate * 100)
        var parts = ["\(location.name): \(term) periods of 28 days, to day \(endDay)."]
        parts.append("You pay the first rent, a deposit, and the build-out now, and \(money(seed)) goes into the business account.")
        parts.append("Rent of \(rent) is due every 28 days, with about \(overhead) of overhead and a \(fee)% card fee.")
        // The deposit, the buyout, and the renewal show in the lease rows on the page, so a dialog that fits leaves them out.
        parts.append("If the business account cannot pay, the landlord locks the store and keeps the deposit.")
        parts.append("Cardboard Castle and Top Deck Games lose \(Balance.rivalStandingLoss) points of standing with you. Below Trusted, they stop consigning for you. At Trusted and Friend, they work with your store.")
        return parts.joined(separator: " ")
    }

    // MARK: - Before the lease

    @ViewBuilder private var pitch: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Open your own store").font(.title2.bold())
            Text("A storefront of your own: walk-in customers every day, people who bring their collections to you, and a distributor account. It also brings a second rent.")
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        DetailBox(title: "What a landlord wants") {
            ForEach(store.storeRequirements) { r in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: r.met ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(r.met ? Theme.green : Theme.muted)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.label).font(.subheadline.weight(.medium))
                        Text(r.detail).font(.caption).foregroundStyle(Theme.muted)
                    }
                }
            }
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "dollarsign.circle").foregroundStyle(Theme.muted)
                Text("The cash to sign: the first rent, a deposit of one rent, and the build-out. After that, every 28 days: rent, and overhead for insurance, utilities, software, and card fees.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
        }
        DetailBox(title: "The store name") {
            TextField(store.data.businessName ?? "Card Corner", text: $name)
                .textInputAutocapitalization(.words)
                .padding(8)
                .background(Theme.background)
                .framed()
        }
        DetailBox(title: "The lease term") {
            Picker("Term", selection: $term) {
                ForEach(Balance.leaseTerms, id: \.self) { t in
                    Text("\(t) periods").tag(t)
                }
            }
            .adaptiveSegmented()
            VStack(alignment: .leading, spacing: 4) {
                leaseLine("Rent", "A period is 28 days. \(termDiscountText)")
                leaseLine("Deposit", "The landlord gives it back when you close in the notice window. It is lost when you close sooner.")
                leaseLine("Buyout", "Close before the term ends and you pay up to \(Balance.leaseBuyoutRents) rents.")
                leaseLine("Renewal", "The rent rises about 3% for each year of the term. The new rent comes \(Balance.leaseOfferDays) days early. Close in the last \(Balance.leaseNoticeDays) days to leave with no buyout.")
            }
        }
        DetailBox(title: "Money to open") {
            Text("THE BUSINESS ACCOUNT").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
            Picker("Seed", selection: $seed) {
                ForEach(Balance.accountSeeds, id: \.self) { a in Text(money(a)).tag(a) }
            }
            .adaptiveSegmented()
            Text("The store gets its own bank account. You pay the cost to sign into it, plus this much to run on. After that, store sales go in, and rent, wages, and other store bills come out. A bill that it cannot pay fails, so start with enough for the second rent.")
                .font(.caption).foregroundStyle(Theme.muted)
            Toggle("Take an investor", isOn: $withInvestor).font(.subheadline)
            Text("An investor pays \(Int(Balance.investorBuildoutShare * 100))% of the build-out now. In return, they take \(Int(Balance.investorProfitShare * 100))% of each profitable month, until you buy them out for \(Int(Balance.investorBuyout)) times the money.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
        ForEach(StoreLocation.allCases, id: \.self) { location in
            DetailBox(title: location.name) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: location.icon).font(.title3).foregroundStyle(Theme.cyan).frame(width: 28)
                    Text(location.detail).font(.caption).foregroundStyle(Theme.muted)
                }
                HStack(spacing: 0) {
                    StatCell(label: "Rent / 28 d", value: money(location.rent(term: term)))
                    StatCell(label: "Build-out", value: money(location.buildout))
                    StatCell(label: "Weekday", value: "~\(Int(location.traffic)) ppl")
                }
                // The business plan: who shops there, and the nearest rival.
                Text(CustomerType.allCases.map { "\($0.rawValue) \(Int(((location.customerMix[$0] ?? 0) * 100).rounded()))%" }.joined(separator: " ·\u{00A0}"))
                    .font(.caption2.monospaced()).foregroundStyle(Theme.muted)
                Text(location.rivalNote).font(.caption2).foregroundStyle(Theme.muted)
                if withInvestor {
                    Text("The investor pays \(money(store.investorMoney(location))).").font(.caption2.monospacedDigit()).foregroundStyle(Theme.cyan)
                }
                Button { signing = location } label: {
                    Text("Sign the lease ·\u{00A0}\(money(store.leaseUpfront(location, term: term) - (withInvestor ? store.investorMoney(location) : 0) + seed))").frame(maxWidth: .infinity)
                }
                .primaryButton()
                .disabledWhy(store.canSignLease(location, term: term, investor: withInvestor, seed: seed) ? nil
                             : !store.storeRequirementsMet ? "Meet the store requirements first." : "You need more cash to sign.")
            }
        }
    }

    // MARK: - The store

    /// The rent saving of each term, for the term picker.
    private var termDiscountText: String {
        let parts = Balance.leaseTerms.compactMap { t -> String? in
            let cut = Int(((1 - (Balance.leaseRentFactor[t] ?? 1)) * 100).rounded())
            return cut > 0 ? "\(t) periods: rent \(cut)% lower." : nil
        }
        return parts.joined(separator: " ")
    }

    private func storeHeader(_ s: CardStoreState) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(s.name).font(.title2.bold())
                Text(s.location.name).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            Spacer()
            if store.day < s.openDay {
                Tag(text: "BUILDING", color: Theme.orange)
            } else if store.storeOpenToday {
                Tag(text: "OPEN TODAY", color: Theme.green)
            } else {
                Tag(text: "CLOSED TODAY", color: Theme.muted)
            }
        }
    }

    @ViewBuilder private func rentBanner(_ s: CardStoreState) -> some View {
        if let days = store.daysUntilStoreRent, days <= Balance.rentWarningDays {
            let overhead = store.storeOverhead(s).total
            Banner(text: "Store rent of \(money(store.nextRentDue(s))) and about \(money(overhead)) of overhead are due in \(days) day\(days == 1 ? "" : "s"). The business account has \(money(store.businessCash)).",
                   color: store.bizAfford(store.nextRentDue(s) + overhead) ? Theme.cyan : Theme.orange)
            if store.reliefAvailable {
                VStack(alignment: .leading, spacing: 6) {
                    Button("Ask the landlord for relief") { reliefResult = store.askLandlordForRelief() }.buttonStyle(.borderedTap)
                    Text("The chance is \(Int((store.reliefChance(s) * 100).rounded()))%. A yes halves the rent for \(Balance.reliefHalfPeriods) periods. The other half comes back in \(Balance.reliefParts) parts with the later rents, and the term grows by \(Balance.reliefExtraPeriods) periods. You can ask once in each term.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
            }
            if let reliefResult { Text(reliefResult).font(.caption).foregroundStyle(Theme.cyan) }
        }
        if let offer = s.lease?.offer { DetailBox(title: "Lease offer") { leaseOfferBox(s, offer) } }
    }

    private func todayBox(_ s: CardStoreState) -> some View {
        DetailBox(title: "Today") {
            let block = store.counterBlock
            ZoomButton(action: {
                if let waiting = store.waitingCounter { nav.encounter = EncounterSession(session: waiting) }
                else if let session = store.startCounter() { nav.encounter = EncounterSession(session: session) }
            }) {
                ChevronRow(icon: "person.crop.square", title: "Work the counter",
                           detail: store.waitingCounter.map { "Your counter waits ·\u{00A0}\($0.clock)" } ?? block ?? "From \(GameStore.clock(store.counterStart)) to \(GameStore.clock(store.storeCloseHour)) ·\u{00A0}buy, sell, and trade with walk-ins",
                           accent: block == nil)
            }
            .buttonStyle(RowPressStyle())
            .disabled(block != nil)
            if store.storeOpenToday {
                Text("About \(Int(store.expectedCustomers(day: store.day).rounded())) customers come in today. \(s.clerk ? "The clerk covers the hours you are not there." : "With no clerk, the store is open only while you work the counter.")")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    private var numbersBox: some View {
        let week = store.storeTotals(days: 7)
        return DetailBox(title: "Last 7 days") {
            HStack(spacing: 0) {
                StatCell(label: "Sales", value: money(week.revenue), color: Theme.green)
                StatCell(label: "Costs", value: money(week.costs), color: Theme.orange)
                StatCell(label: "Net", value: signedMoney(week.revenue - week.costs),
                         color: week.revenue >= week.costs ? Theme.green : Theme.orange)
            }
            Text("\(week.customers) customer\(week.customers == 1 ? "" : "s") ·\u{00A0}\(week.sold) item\(week.sold == 1 ? "" : "s") sold. Costs are wages, rent, and overhead. Sales are the price paid, before what you paid for the stock.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
    }

    private var shelvesBox: some View {
        let stock = store.storeStock
        let room = store.sealedRoom(stock.sealed)
        let all = store.showItems(stock).sorted(byKey: \.quoted, by: >)
        let value = all.reduce(0) { $0 + store.storePrice(item: $1) }
        let items = all.filter { item in
            switch shelfKind {
            case .all: true
            case .singles: item.kind == .card && !item.graded
            case .slabs: item.kind == .card && item.graded
            case .sealed: item.kind == .sealed
            }
        }
        return DetailBox(title: "Shelves") {
            HStack(spacing: 0) {
                StatCell(label: "Cards", value: "\(store.storeCardsUsed) / \(store.storeCardSlots)")
                StatCell(label: "Sealed", value: "\(room.used) / \(store.storeSealedSlots)")
                if store.packDisplaySlots > 0 {
                    StatCell(label: "Pack display", value: "\(room.packsOnDisplay) / \(store.packDisplaySlots)")
                }
                StatCell(label: "At your price", value: money(value))
            }
            if store.cardStore?.has(.floorRunner) == true { floorRunnerRow }
            // The pack refill setting is on the shelf picture in Inventory, Store (docs/66, Part 6).
            // The rep watches where hot distributor product goes: customers, or resellers.
            if !store.data.distributor.hotRecords.isEmpty {
                if let share = store.hotShelfShare {
                    Text("Hot product from your distributor sold to customers, last \(Balance.backDoorWindowDays / 7) weeks: \(Int((share * 100).rounded()))%. Your rep wants \(Int(Balance.backDoorShelfShare * 100))% or more.")
                        .font(.caption)
                        .foregroundStyle(share < Balance.backDoorShelfShare ? Theme.orange : Theme.muted)
                } else {
                    Text("No hot product from your distributor has sold yet. Your rep wants \(Int(Balance.backDoorShelfShare * 100))% of it to reach customers.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
            }
            HStack(spacing: 8) {
                Button { stocking = true } label: { Text("Stock the shelves").frame(maxWidth: .infinity) }
                    .primaryButton()
                    .disabled(store.stockable.cards.isEmpty && store.stockable.sealed.isEmpty
                              && store.storageStockable.cards.isEmpty && store.storageStockable.sealed.isEmpty)
                Button {
                    selectingShelf.toggle()
                    shelfPick = []
                } label: { Text(selectingShelf ? "Done" : "Select").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedTap)
                    .disabled(all.isEmpty)
            }
            if all.isEmpty {
                Text("The shelves are empty. Empty shelves turn customers away.").font(.caption).foregroundStyle(Theme.orange)
            } else {
                Picker("Kind", selection: $shelfKind) {
                    ForEach(ShelfKind.allCases, id: \.self) { k in Text(k.rawValue).tag(k) }
                }
                .adaptiveSegmented()
            }
            if selectingShelf { shelfActions(items) }
            onlineBox(items, stock: stock.cards)
            let keys = shelfStackKeys(stock)
            // The PSA 10 price of each raw single, read one time for the sort and the rows.
            let tens = shelfSort == .psa10 ? psa10Prices(stock.cards) : [:]
            let cards = sortedShelfCards(items.filter { $0.kind == .card }, tens: tens)
            let groups = SetLibrary.grouped(items.filter { $0.kind == .sealed }, by: { $0.setSlug })
            HStack {
                if !cards.isEmpty {
                    Menu {
                        Picker("Sort", selection: $shelfSort) {
                            ForEach(ShelfSort.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                    } label: {
                        Label("Sort: \(shelfSort.rawValue)", systemImage: "arrow.up.arrow.down")
                            .font(.caption.weight(.semibold))
                    }
                    .tapTarget()
                }
                FoldAllButton(list: "store", keys: (cards.isEmpty ? [] : [FoldKey.title("In the cases")]) + groups.map { FoldKey.set($0.slug) })
            }
            if !cards.isEmpty {
                TitledGroup(title: "In the cases", count: cards.count, list: "store") {
                    ForEach(stacks(cards, key: { keys[$0.id] ?? $0.id.uuidString })) { stockRow($0, ten: tens[$0.items[0].id]) }
                }
            }
            ForEach(groups, id: \.slug) { group in
                SetGroup(slug: group.slug, count: group.items.count, list: "store") {
                    ForEach(stacks(group.items, key: { keys[$0.id] ?? $0.id.uuidString })) { stockRow($0, ten: nil) }
                }
            }
        }
    }

    /// The floor runner setting (docs/72-floor-runner.md): what it refills from the back room while the store sells.
    private var floorRunnerRow: some View {
        let last = store.cardStore?.history.last { ($0.runnerCards ?? 0) + ($0.runnerSealed ?? 0) > 0 }
        return VStack(alignment: .leading, spacing: 6) {
            Text("Floor runner refills").font(.caption).foregroundStyle(Theme.muted)
            Picker("Floor runner", selection: Binding(get: { store.floorRunnerKind }, set: { store.setFloorRunnerKind($0) })) {
                ForEach(FloorRunnerKind.allCases) { Text($0.rawValue).tag($0) }
            }
            .adaptiveSegmented()
            Text("A sale that frees a space brings the dearest item from the back room to the shelf. Someone must be at the store.")
                .font(.caption2).foregroundStyle(Theme.muted)
            if let last {
                Text("Day \(last.day + 1): \(store.floorRunnerLine(cards: last.runnerCards ?? 0, sealed: last.runnerSealed ?? 0))")
                    .font(.caption2.monospacedDigit()).foregroundStyle(Theme.text)
            }
            if !store.hasBackRoom {
                Text("The floor runner takes items from the back room. Buy the back room first.").font(.caption2).foregroundStyle(Theme.orange)
            }
        }
    }

    /// The PSA 10 price of each raw single on the shelves. A slab and a card with no PSA 10 price have no entry.
    private func psa10Prices(_ cards: [OwnedCard]) -> [UUID: Double] {
        var out: [UUID: Double] = [:]
        for card in cards where card.grade == nil {
            if let ten = card.scoped({ Quotes.price(of: $0, graded: "psa10") }) { out[card.id] = ten }
        }
        return out
    }

    /// The singles and slabs in the order of the sort. By PSA 10 price, a raw single with the dearest PSA 10 comes
    /// first. Slabs and singles with no PSA 10 price follow, by market price.
    private func sortedShelfCards(_ cards: [ShowItem], tens: [UUID: Double]) -> [ShowItem] {
        guard shelfSort == .psa10 else { return cards }
        return cards.sorted { a, b in
            let x = tens[a.id] ?? -1, y = tens[b.id] ?? -1
            return x != y ? x > y : a.quoted > b.quoted
        }
    }

    /// List all online: every single and slab on the shelves (in the kind filter) with no online listing, and the
    /// state of the store website (docs/22-own-store.md, Online listings).
    @ViewBuilder
    private func onlineBox(_ shown: [ShowItem], stock: [OwnedCard]) -> some View {
        let listed = Set(stock.filter { $0.onlineListing != nil }.map(\.id))
        let open = shown.filter { $0.kind == .card && !$0.showcase && !listed.contains($0.id) }
        let raw = open.filter { !$0.graded }.count
        if !open.isEmpty {
            Button {
                let ids = Set(open.map(\.id))
                if raw > 0, raw < open.count {
                    listAllMixed = ids
                } else {
                    onlineSheet = SellRequest(ids: ids, startAll: true, channel: raw > 0 ? .tcgplayer : .ebay)
                }
            } label: { Text("List all \(open.count) online").frame(maxWidth: .infinity) }
            .buttonStyle(.borderedTap)
            .confirmationDialog("Where do these go?", isPresented: Binding(isPresent: $listAllMixed), titleVisibility: .visible,
                                presenting: listAllMixed) { ids in
                Button("Raw singles on TCGplayer, slabs on eBay") { onlineSheet = SellRequest(ids: ids, startAll: true, split: true) }
                Button("Everything on eBay") { onlineSheet = SellRequest(ids: ids, startAll: true, channel: .ebay) }
                Button("Cancel") {}
            } message: { _ in
                Text("TCGplayer takes raw singles only.")
            }
        }
        if store.hasStoreWebsite {
            Text("Your website shows every single and slab on the shelves at its shelf price. An item listed on TCGplayer or eBay is not on the website.")
                .font(.caption).foregroundStyle(Theme.muted)
        } else if !stock.isEmpty {
            Text("A store website in Upgrades puts every single and slab on the shelves online, with lower fees.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    /// The actions on the picked shelf items: take back, list online, put on clearance, and the slab price.
    private func shelfActions(_ shown: [ShowItem]) -> some View {
        let picked = shown.filter { shelfPick.contains($0.id) }
        let ids = Set(picked.map(\.id))
        let slabs = picked.filter(\.graded).map(\.id)
        let allPicked = !shown.isEmpty && picked.count == shown.count
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("PICKED ·\u{00A0}\(picked.count) of \(shown.count)")
                    .font(.system(size: 11, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                Spacer()
                Button(allPicked ? "None" : "All") {
                    shelfPick = allPicked ? [] : Set(shown.map(\.id))
                }
                .font(.caption.weight(.semibold))
                .accessibilityIdentifier("shelfPickAll")
            }
            HStack(spacing: 8) {
                Button {
                    store.takeBackFromStore(ids)
                    shelfPick = []
                } label: { Text("Take back \(ids.count)").lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity) }
                .primaryButton()
                .disabled(ids.isEmpty)
                // Items that already have an online listing stay as they are.
                let unlisted = Set(store.storeStock.cards.filter { ids.contains($0.id) && $0.onlineListing == nil && !$0.inShowcase }.map(\.id))
                    .union(store.storeStock.sealed.filter { ids.contains($0.id) && $0.onlineListing == nil }.map(\.id))
                Button {
                    onlineSheet = SellRequest(ids: unlisted, startAll: true)
                    shelfPick = []
                } label: { Text("List \(unlisted.count) online").lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity) }
                .buttonStyle(.borderedTap)
                .disabled(unlisted.isEmpty)
            }
            HStack(spacing: 8) {
                Button {
                    store.markDown(Array(ids))
                    shelfPick = []
                } label: { Text("Clearance \(Int(Balance.clearanceFactor * 100))%").lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity) }
                .buttonStyle(.borderedTap)
                .tint(Theme.orange)
                .disabled(ids.isEmpty)
                Menu {
                    Button("Singles price") { slabs.forEach { store.setSlabPrice($0, nil) } }
                    ForEach(Balance.storeSlabPrices, id: \.self) { p in
                        Button(Self.percent(p)) { slabs.forEach { store.setSlabPrice($0, p) } }
                    }
                } label: {
                    Text("Slab price ·\u{00A0}\(slabs.count)").lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
                .disabled(slabs.isEmpty)
            }
            // Raw singles go to a grader from here. They come off the shelf when the order goes.
            let gradable = Set(store.data.raw.filter { ids.contains($0.id) && store.shelfGradable($0) }.map(\.id))
            if !picked.filter({ $0.kind == .card && !$0.graded }).isEmpty {
                Button { gradeRequest = GradeRequest(ids: gradable) } label: {
                    Text("Grade \(gradable.count)").lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
                .disabled(gradable.isEmpty)
                if gradable.count < picked.filter({ $0.kind == .card && !$0.graded }).count {
                    Text("A single with an online listing cannot go to a grader. Remove the listing first.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
            }
            // A sealed product on the shelf breaks into loose packs (docs/38-loose-packs-and-straight-buys.md).
            let products = store.data.sealed.filter { ids.contains($0.id) && !$0.isLoosePack }
            if !products.isEmpty {
                let breakable = products.filter { store.breakRefusal($0) == nil }
                Button { confirmShelfBreak = true } label: {
                    Text("Break \(breakable.count) into packs").lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
                .disabled(breakable.isEmpty)
                .confirmationDialog(store.breakTitle(breakable), isPresented: $confirmShelfBreak, titleVisibility: .visible) {
                    Button("Break into packs", role: .destructive) {
                        for item in breakable { store.breakIntoPacks(item.id, save: false) }
                        store.save()
                        shelfPick = []
                    }
                    Button("Cancel") {}
                } message: {
                    Text(store.breakMessage(breakable, skipped: products.count - breakable.count))
                }
            }
        }
        .padding(10)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 10))
    }

    /// Sealed cases off the shelf. When a product runs low, the store opens a case of it at night and restocks.
    private var backRoomBox: some View {
        let cases = store.backRoomCases
        // Loose units that wait in the back room, counted for each product.
        let loose = Dictionary(grouping: store.backRoomUnits, by: { $0.productID ?? $0.name })
            .compactMap { group -> (name: String, count: Int)? in group.value.first.map { ($0.name, group.value.count) } }
            .sorted { $0.name < $1.name }
        return DetailBox(title: "Back room") {
            Text("\(store.backRoomSpaceUsed) of \(store.backRoomSpaceCapacity) spaces in use, \(cases.count) case\(cases.count == 1 ? "" : "s"). When a product has \(Balance.backRoomRestockAt) unit or fewer on the shelf, the store opens a case of it overnight and puts the units out. Customers never see a case.")
                .font(.caption).foregroundStyle(Theme.muted)
            // The stockroom: the player's own items, the tiers, and the moves (Hub/BackRoomView.swift).
            ZoomLink(to: .backRoom) {
                Label("Open the back room", systemImage: "shippingbox").font(.subheadline)
            }
            ForEach(loose, id: \.name) { row in
                HStack {
                    Text("\(row.count) × \(row.name)").font(.subheadline).lineLimit(2)
                    Spacer()
                    Text("loose").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                }
                .padding(.vertical, 2)
            }
            ForEach(cases) { item in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name).font(.subheadline).lineLimit(2)
                        Text("case mkt \(quoteText(store.seenRealPrice(of: item), spread: item.quoteSpread))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    if item.onlineListing == nil {
                        Button("Open") { caseRequest = CaseRequest(source: .closed(item.id)) }.buttonStyle(PillStyle())
                    }
                    Button { store.takeBackFromStore([item.id]) } label: { Image(systemName: "arrow.uturn.backward.circle") }
                        .buttonStyle(.plain)
                        .foregroundStyle(Theme.muted)
                        .accessibilityLabel("Take back \(item.name)")
                }
                .padding(.vertical, 2)
            }
        }
    }

    /// The stack key of each shelf item. Copies share a row when they are the same item at the same shelf price,
    /// with the same online listing.
    private func shelfStackKeys(_ stock: (cards: [OwnedCard], sealed: [SealedItem])) -> [UUID: String] {
        func listing(_ l: Listing?) -> String { l.map { "|\($0.channel.rawValue)|\($0.price)|\($0.auctionEndDay ?? -1)" } ?? "" }
        var out: [UUID: String] = [:]
        for c in stock.cards { out[c.id] = store.stackKey(c) + listing(c.onlineListing) + "|\(store.storePrice(card: c))" }
        for item in stock.sealed {
            out[item.id] = store.stackKey(item) + listing(item.onlineListing) + "|\(store.isOnClearance(item.id))"
        }
        return out
    }

    @ViewBuilder private func stockRow(_ stack: ItemStack<ShowItem>, ten: Double?) -> some View {
        let item = stack.items[0]
        if selectingShelf {
            let on = stack.ids.isSubset(of: shelfPick)
            Button {
                if on { shelfPick.subtract(stack.ids) } else { shelfPick.formUnion(stack.ids) }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: on ? "checkmark.circle.fill" : "circle").foregroundStyle(on ? Theme.cyan : Theme.muted)
                    ItemLine(item: item, storeTag: false, count: stack.items.count)
                    Spacer()
                    priceColumn(item, count: stack.items.count, ten: ten)
                }
                .padding(.vertical, 4)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
            plainStockRow(stack, ten: ten)
        }
    }

    /// The shelf price and the market price of one copy. A stack says "each".
    private func priceColumn(_ item: ShowItem, count: Int, ten: Double? = nil) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(money(store.storePrice(item: item))).font(.subheadline.monospaced())
            Text((count > 1 ? "each ·\u{00A0}" : "") + "mkt \(quoteText(item.quoted, spread: store.quoteSpread(ofItem: item.id)))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
            // With the PSA 10 sort, the row shows the number that sets its place.
            if let ten {
                Text("PSA 10 \(money(ten))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.cyan)
            }
            if let listing = store.onlineListing(of: item.id) {
                Text("also \(listing.channel.rawValue) \(money(listing.price))")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(Theme.cyan)
            }
        }
    }

    private func plainStockRow(_ stack: ItemStack<ShowItem>, ten: Double?) -> some View {
        let item = stack.items[0]
        let ids = stack.items.map(\.id)
        return HStack(spacing: 10) {
            ItemLine(item: item, storeTag: false, count: ids.count)
            Spacer()
            priceColumn(item, count: ids.count, ten: ten)
            Menu {
                // A showcase card has its showcase price, and it sells at the store only.
                if item.graded, !item.showcase {
                    Menu("Slab price") {
                        Button("Singles price") { ids.forEach { store.setSlabPrice($0, nil) } }
                        ForEach(Balance.storeSlabPrices, id: \.self) { p in
                            Button(Self.percent(p)) { ids.forEach { store.setSlabPrice($0, p) } }
                        }
                    }
                }
                if item.showcase {
                    EmptyView()
                } else if store.onlineListing(of: item.id) == nil {
                    // A stack opens the sheet with a quantity stepper, starting at 1.
                    Button("List online too") { onlineSheet = SellRequest(ids: Set(ids), startAll: false) }
                } else {
                    Button("Remove online listing", role: .destructive) { ids.forEach { store.removeOnlineListing($0) } }
                }
                if ids.count > 1 {
                    Button("Take back all \(ids.count)") { store.takeBackFromStore(Set(ids)) }
                }
                // The store showcase (Model/Showcase.swift).
                if item.showcase {
                    Button("Take out of the showcase") { store.removeFromShowcase(item.id) }
                } else if store.hasStoreShowcase, item.kind == .card, let card = store.card(item.id), store.storeShowcaseBlock(card) == nil {
                    Button("Put in the showcase") { store.addToStoreShowcase(item.id) }
                }
            } label: { Image(systemName: "ellipsis.circle") }
                .foregroundStyle(Theme.muted)
                .accessibilityLabel("Options for \(item.name)")
            // The arrow takes back one copy. "Take back all" is in the menu.
            Button { store.takeBackFromStore([item.id]) } label: { Image(systemName: "arrow.uturn.backward.circle") }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.muted)
                .accessibilityLabel(ids.count > 1 ? "Take back one \(item.name)" : "Take back \(item.name)")
        }
        .padding(.vertical, 4)
    }

    static func percent(_ p: Double) -> String { p == 1 ? "Market" : "\(Int((p * 100).rounded()))%" }

    private func pricesBox(_ s: CardStoreState) -> some View {
        DetailBox(title: "Prices") {
            Text("SINGLES AND SLABS").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
            Picker("Singles", selection: Binding(get: { s.singlesPrice }, set: { store.setSinglesPrice($0) })) {
                ForEach(Balance.storePrices, id: \.self) { p in Text(Self.percent(p)).tag(p) }
            }
            .adaptiveSegmented()
            Text("SEALED").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted).padding(.top, 4)
            Picker("Sealed", selection: Binding(get: { s.sealedPrice }, set: { store.setSealedPrice($0) })) {
                ForEach(Balance.storeSealedPrices, id: \.self) { p in Text(Self.percent(p)).tag(p) }
            }
            .adaptiveSegmented()
            // Loose packs have their own price (docs/38-loose-packs-and-straight-buys.md).
            HStack {
                Text("Loose packs").font(.subheadline)
                Spacer()
                Menu {
                    Button("Same as sealed") { store.setPackPrice(nil) }
                    ForEach(Balance.storePackPrices, id: \.self) { p in Button(Self.percent(p)) { store.setPackPrice(p) } }
                } label: {
                    Text(s.packFactor.map { Self.percent($0) } ?? "Same as sealed").font(.subheadline.monospacedDigit())
                }
            }
            Text("A buyer at the pack display pays up to about \(Int(Balance.packBuyerLimit.upperBound * 100))% of market for a pack or two.")
                .font(.caption).foregroundStyle(Theme.muted)
            Text("Sealed product sells near MSRP. Put hot product above market. A slab uses the singles price, unless you set its own price with the menu on its row. A customer pays up to about \(Int(Balance.storeBuyerLimit.upperBound * 100))% of market, so a lower price sells more. At the counter, buyers still haggle.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
    }

    /// The posted hours, the week's coverage, and the closed days posted ahead (Model/StoreHours.swift).
    private func hoursBox(_ s: CardStoreState) -> some View {
        let now = store.storeHours
        let next = s.pendingHours
        return DetailBox(title: "Hours and closed days") {
            HStack {
                Menu {
                    // With a day job, only hours that the owner can work show as choices (storeHoursBlock).
                    ForEach(Balance.storeOpenChoices, id: \.self) { h in
                        let length = store.storeHoursBlock(open: h, length: (next ?? now).length) == nil ? (next ?? now).length
                            : Balance.storeLengthChoices.first { store.storeHoursBlock(open: h, length: $0) == nil } ?? (next ?? now).length
                        Button(GameStore.clock(h)) { store.setStoreHours(open: h, length: length) }
                            .disabled(store.storeHoursBlock(open: h, length: length) != nil)
                    }
                } label: { Text("Open \(GameStore.clock((next ?? now).open))").frame(maxWidth: .infinity) }
                .buttonStyle(PillStyle())
                Menu {
                    ForEach(Balance.storeLengthChoices, id: \.self) { l in
                        Button("\(Int(l)) hours") { store.setStoreHours(open: (next ?? now).open, length: l) }
                            .disabled(store.storeHoursBlock(open: (next ?? now).open, length: l) != nil)
                    }
                } label: { Text("\(Int((next ?? now).length)) hours").frame(maxWidth: .infinity) }
                .buttonStyle(PillStyle())
            }
            // The posted hours run into the day job: the store stands locked until the owner gets there.
            if let block = store.storeHoursBlock(open: (next ?? now).open, length: (next ?? now).length) {
                Text("\(block) The store stands locked until you get there. Pick later hours or schedule staff.")
                    .font(.caption).foregroundStyle(Theme.orange)
            }
            Text("Today: \(GameStore.clock(now.open)) – \(GameStore.clock(now.close))."
                 + (next.map { " From tomorrow: \(GameStore.clock($0.open)) – \(GameStore.clock($0.close))." } ?? "")
                 + " Most customers come from 3 to 7 PM. Staff are paid for every open hour they work.")
                .font(.caption).foregroundStyle(Theme.muted)
            Text("THIS WEEK").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted).padding(.top, 4)
            HStack(spacing: 4) {
                ForEach(0..<7, id: \.self) { d in
                    let open = s.openDays.contains(d)
                    let c = store.covered(weekday: d)
                    let label = !open ? "Shut" : c.opening && c.closing ? "Staff" : c.opening ? "You PM" : c.closing ? "You AM" : "You"
                    VStack(spacing: 2) {
                        Text(String(GameStore.weekdays[d].prefix(2))).font(.caption2.weight(.semibold))
                        Text(label).font(.system(size: 9)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity, minHeight: 34)
                    .foregroundStyle(!open ? Theme.muted : label == "Staff" ? Theme.cyan : Theme.orange)
                    .overlay(Rectangle().stroke(Theme.line))
                }
            }
            Text("PLAN A CLOSED DAY").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted).padding(.top, 4)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach((store.day + 1)...(store.day + Balance.closureAhead), id: \.self) { day in
                        let posted = store.plannedClosure(on: day)
                        let block = store.closureBlock(day)
                        Button {
                            if posted != nil { store.cancelClosure(day) } else { store.planClosure(day) }
                        } label: {
                            VStack(spacing: 2) {
                                Text(String(GameStore.weekdays[day % 7].prefix(2))).font(.caption2.weight(.semibold))
                                Text(GameCalendar.date(day).text).font(.system(size: 9)).lineLimit(1)
                            }
                            .padding(.horizontal, 6)
                            .frame(minHeight: 34)
                            .background(posted != nil ? Theme.orange.opacity(0.2) : Theme.background)
                            .foregroundStyle(posted != nil ? Theme.orange : block == nil ? Theme.text : Theme.muted)
                            .overlay(Rectangle().stroke(posted != nil ? Theme.orange : Theme.line))
                        }
                        .buttonStyle(.plain)
                        .disabled(posted == nil && block != nil)
                    }
                }
            }
            Text("Post a closed day at least \(Balance.closureNotice) days ahead. Up to \(Balance.closureAllowance) in 4 weeks cost only a little loyalty. More than that costs as much as locking up.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private func staffBox(_ s: CardStoreState) -> some View {
        DetailBox(title: "Staff and hours") {
            StaffList()
            Text("OPEN DAYS").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted).padding(.top, 4)
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { d in
                    let on = s.openDays.contains(d)
                    Button {
                        // Closing today while the shift waits is a lock-up, so it asks first (Model/StoreShift.swift).
                        if on, d == store.weekday, store.storeShiftPending { confirmCloseToday = true } else { store.toggleOpenDay(d) }
                    } label: {
                        Text(String(GameStore.weekdays[d].prefix(2)))
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 32)
                            .background(on ? Theme.cyan.opacity(0.18) : Theme.background)
                            .foregroundStyle(on ? Theme.cyan : Theme.muted)
                            .overlay(Rectangle().stroke(on ? Theme.cyan.opacity(0.6) : Theme.line))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(GameStore.weekdays[d]) \(on ? "open" : "closed")")
                }
            }
            Text("Saturday brings the most customers, then Sunday and Friday.").font(.caption).foregroundStyle(Theme.muted)
        }
        .confirmationDialog("Close today and lock up?", isPresented: $confirmCloseToday, titleVisibility: .visible) {
            Button("Lock up", role: .destructive) { store.toggleOpenDay(store.weekday) }
            Button("Cancel") {}
        } message: {
            Text(store.lockUpWarning)
        }
    }

    private func buylistBox(_ s: CardStoreState) -> some View {
        let src = s.source
        return DetailBox(title: "Buylist and store credit") {
            HStack(spacing: 0) {
                StatCell(label: "Credit owed", value: money(src.creditOwed), color: src.creditOwed > 0 ? Theme.orange : Theme.text)
                StatCell(label: "Buylist", value: src.buylistRate > 0 ? "\(Int((src.buylistRate * 100).rounded()))%" : "Off")
                StatCell(label: "Daily budget", value: src.buylistRate > 0 ? money(src.buylistBudget) : "-")
            }
            Picker("Buylist", selection: Binding(get: { src.buylistRate },
                                                 set: { store.setBuylist(rate: $0, budget: src.buylistBudget, offerCredit: src.offerCredit) })) {
                Text("Off").tag(0.0)
                ForEach(Balance.buylistRates, id: \.self) { r in Text("\(Int((r * 100).rounded()))%").tag(r) }
            }
            .adaptiveSegmented()
            Picker("Budget", selection: Binding(get: { src.buylistBudget },
                                                set: { store.setBuylist(rate: src.buylistRate, budget: $0, offerCredit: src.offerCredit) })) {
                ForEach(Balance.buylistBudgets, id: \.self) { b in Text(money(b)).tag(b) }
            }
            .adaptiveSegmented()
            Toggle(isOn: Binding(get: { src.offerCredit },
                                 set: { store.setBuylist(rate: src.buylistRate, budget: src.buylistBudget, offerCredit: $0) })) {
                Text("The clerk offers store credit at \(Int((Balance.creditBonus * 100).rounded()))% of the cash offer")
                    .font(.subheadline)
            }
            Text("On each open day with a clerk, walk-in sellers offer collections. The clerk pays this share of market, up to the daily budget, and does not check for fakes. A higher share brings more sellers. Bought items go to Inventory. Customers pay up to \(Int(Balance.creditRedeemShare * 100))% of a day's sales with credit, so no cash comes in for that part. At the counter, you can pay a seller in store credit.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
    }

    private func bulkBox(_ s: CardStoreState) -> some View {
        let src = s.source
        let groups = store.movableBulk
        return DetailBox(title: "Bulk box") {
            HStack(spacing: 0) {
                StatCell(label: "Cards in the box", value: "\(src.bulkCards)")
                StatCell(label: "Price a card", value: money(Balance.bulkBoxPrice))
                StatCell(label: "Inventory bulk", value: "\(groups.reduce(0) { $0 + $1.cards.count })")
            }
            HStack(spacing: 8) {
                Button { store.moveBulkToBox(Set(groups.map(\.id))) } label: { Text("Move all bulk").frame(maxWidth: .infinity) }
                    .primaryButton()
                    .disabled(groups.isEmpty)
                Button { store.takeBulkBack() } label: { Text("Take the box back").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedTap)
                    .disabled(src.bulkBox.isEmpty)
            }
            Text("Small-budget customers buy handfuls of \(Balance.bulkHandful.lowerBound) to \(Balance.bulkHandful.upperBound) cards at \(money(Balance.bulkBoxPrice)) each.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
    }

    private var fixturesBox: some View {
        DetailBox(title: "Fixtures") {
            ForEach(StoreFixture.allCases, id: \.self) { f in
                let owned = store.cardStore?.has(f) == true
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: f.icon).font(.title3).foregroundStyle(owned ? Theme.green : Theme.cyan).frame(width: 28)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(f.name).font(.subheadline.weight(.semibold))
                        Text(f.detail + (f.requires.map { " Needs the \($0.name.lowercased())." } ?? "")).font(.caption).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    if owned {
                        Tag(text: "OWNED", color: Theme.green)
                    } else {
                        Button(money(f.cost)) { store.buyFixture(f) }
                            .buttonStyle(PillStyle(prominent: true))
                            .disabled(!store.canBuyFixture(f))
                    }
                }
                .padding(.vertical, 6)
            }
        }
    }

    /// The landlord's offer for the next term: accept, negotiate once, or leave by closing in the notice window.
    private func leaseOfferBox(_ s: CardStoreState, _ offer: LeaseOffer) -> some View {
        let old = s.lease?.rent ?? 0
        let rise = old > 0 ? (offer.rent / old - 1) * 100 : 0
        return VStack(alignment: .leading, spacing: 6) {
            Text("THE LANDLORD'S OFFER").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
            Text("\(abs(rise) < 0.05 ? "The rent stays the same: \(money(s.paidRent(offer.rent))) a period." : "New rent \(money(s.paidRent(offer.rent))) a period, \(rise > 0 ? "up" : "down") \(String(format: "%.1f", abs(rise)))% from \(money(s.paidRent(old))).") It starts on day \((s.lease?.endDay ?? 0) + 1).\(offer.high ? " This is a high ask." : "")")
                .font(.subheadline).foregroundStyle(offer.high ? Theme.orange : Theme.cyan)
            if offer.accepted {
                Text(offer.longTerm == true ? "You chose to renew for \(Balance.leaseRenewLongPeriods) periods." : "You accepted this rent.").font(.caption).foregroundStyle(Theme.muted)
            } else {
                HStack {
                    Button("Accept") { store.acceptLeaseOffer() }.buttonStyle(.borderedTap)
                    Button("Negotiate") { offerResult = store.negotiateLeaseOffer() }.buttonStyle(.borderedTap).disabled(offer.negotiated)
                    Button("Leave", role: .destructive) { closing = true }.buttonStyle(.borderedTap).disabled(store.leaseBuyout(s) > 0)
                }
                Button("Renew for \(Balance.leaseRenewLongPeriods) periods") { store.acceptLeaseOffer(longTerm: true) }.buttonStyle(.borderedTap)
                Text(offer.negotiated ? "You tried to negotiate once." : "Negotiate once: the chance is \(Int((store.negotiateChance(s) * 100).rounded()))%. A win cuts the rise by half.")
                    .font(.caption).foregroundStyle(Theme.muted)
                Text("Renew \(Balance.leaseRenewLongPeriods) periods: the rent is \(money(s.paidRent((offer.rent * Balance.leaseRenewLongFactor).rounded()))) a period, \(Int(((1 - Balance.leaseRenewLongFactor) * 100).rounded()))% less, and the first period is free. You stay about 2 years. A close early still costs \(Balance.leaseBuyoutRents) rents.")
                    .font(.caption).foregroundStyle(Theme.muted)
                if store.leaseBuyout(s) > 0 {
                    Text("Leave opens in the last \(Balance.leaseNoticeDays) days of the term. It costs no buyout, and the landlord gives back the deposit.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
            }
            if let offerResult { Text(offerResult).font(.caption).foregroundStyle(Theme.cyan) }
        }
    }

    private func leaseBox(_ s: CardStoreState) -> some View {
        DetailBox(title: "Lease") {
            HStack {
                Text("Rent \(money(s.rent))").font(.subheadline)
                Spacer()
                if let days = store.daysUntilStoreRent {
                    Text("due in \(days) day\(days == 1 ? "" : "s")")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(days <= Balance.rentWarningDays ? Theme.orange : Theme.muted)
                }
            }
            if let lease = s.lease {
                let left = max(0, lease.endDay - store.day)
                Text("Term \(lease.periods) periods ·\u{00A0}ends on day \(lease.endDay + 1) (\(left) day\(left == 1 ? "" : "s") left)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.cyan)
                Text(store.leaseBuyout(s) > 0 ? "It renews at the end at a new rent that the landlord offers \(Balance.leaseOfferDays) days before. To leave without a buyout, close in the last \(Balance.leaseNoticeDays) days of the term. A close now costs \(money(store.leaseBuyout(s))), and the landlord keeps the deposit." : "The term ends soon. Close now and the landlord gives back the deposit. If you do not, the lease renews at the offered rent.")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            } else {
                Text("Month to month. You can close at any time.").font(.caption.monospacedDigit()).foregroundStyle(Theme.cyan)
            }
            if let relief = s.lease?.relief {
                Text(relief.halfLeft > 0 ? "Rent relief: half the rent for \(relief.halfLeft) more period\(relief.halfLeft == 1 ? "" : "s"). \(money(relief.owed)) is deferred so far."
                                         : "Rent relief: \(money(relief.owed)) of deferred rent comes back in \(relief.partsLeft) more part\(relief.partsLeft == 1 ? "" : "s") with the rents.")
                    .font(.caption).foregroundStyle(Theme.orange)
            }
            let overhead = store.storeOverhead(s)
            Text("Overhead every 28 days: insurance \(money(overhead.insurance)), utilities \(money(overhead.utilities)), software \(money(overhead.software)), and a \(Int(Balance.cardFeeRate * 100))% card fee on sales.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
            Text("Deposit \(money(s.deposit)) ·\u{00A0}signed on day \(s.leaseDay + 1). If you miss a payment, the landlord locks the store, keeps the deposit, and word gets around. The two game shops consign for you and rent you a case only at Trusted while you own a store.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
            Button("Close the store", role: .destructive) { closing = true }
                .buttonStyle(.borderedTap)
        }
    }
}

/// Picks items from Inventory to put in the store.
struct StockShelvesSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var picked: Set<UUID> = []

    var body: some View {
        let home = store.stockable
        // Items in the storage unit can come too, with a stop at the unit (Model/Storage.swift).
        let unit = store.storageStockable
        let stockable = (cards: home.cards + unit.cards, sealed: home.sealed + unit.sealed)
        let unitIDs = Set(unit.cards.map(\.id) + unit.sealed.map(\.id))
        let items = store.showItems(stockable).map { item in
            var one = item
            if unitIDs.contains(item.id) {
                one.fromStorage = true
                if store.isStockroomItem(item.id) { one.fromBackRoom = true }
            }
            return one
        }.sorted(byKey: \.quoted, by: >)
        let unitNote = store.storageStockNote(picked)
        let stock = store.storeStock
        let cardRoom = max(0, store.storeCardSlots - store.storeCardsUsed)
        let room = store.sealedRoom(stock.sealed)
        let sealedRoom = room.total
        // The same count as `stockStore`: a loose pack can use a display slot, other sealed items cannot.
        var free = room
        let sealedFits = stockable.sealed.filter { picked.contains($0.id) && !$0.isCase && free.take($0) }.count
        // Cases go in the back room by space (Model/StoreBackRoom.swift). The plan is the one `stockStore` uses.
        let caseSpace = store.backRoomSpaceFree
        let plan = store.stockPlan(picked)
        let pickedCards = items.filter { $0.kind == .card && picked.contains($0.id) }.count
        let pickedSealed = items.filter { $0.kind == .sealed && !$0.isCase && picked.contains($0.id) }.count
        let pickedCases = items.filter { $0.isCase && picked.contains($0.id) }.count
        let casesFit = plan.sealed.filter { id in items.contains { $0.id == id && $0.isCase } }.count
        let fits = plan.cards.count + plan.sealed.count
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Room for \(cardRoom) card\(cardRoom == 1 ? "" : "s") and \(sealedRoom) sealed item\(sealedRoom == 1 ? "" : "s")\(room.display > 0 ? " (\(room.display) on the pack display, for loose packs only)" : "")\(store.hasBackRoom ? ", and \(caseSpace) free space\(caseSpace == 1 ? "" : "s") in the back room for cases" : ""). PC items, master set cards, listed items, and known fakes stay home.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.muted)
                        if let unitNote {
                            Text(unitNote.text).font(.caption).foregroundStyle(unitNote.blocked ? Theme.orange : Theme.muted)
                        } else if !unitIDs.isEmpty, !store.atStorageToday {
                            Text("Items marked IN STORAGE or IN THE BACK ROOM are away from home. Picking one adds a stop.").font(.caption).foregroundStyle(Theme.muted)
                        }
                        if pickedCards > cardRoom || pickedSealed > sealedFits || pickedCases > casesFit {
                            Text("Not everything fits. The dearest cards go in first.").font(.caption).foregroundStyle(Theme.orange)
                        }
                        // The quick pick: every raw card except the ones to keep for grading, the most valuable
                        // first, up to the free card slots. It replaces the raw cards in the picks.
                        let quick = store.quickStockSingles
                        let rawIDs = Set(stockable.cards.filter { $0.grade == nil }.map(\.id))
                        Button {
                            picked = picked.subtracting(rawIDs).union(quick.ids)
                        } label: {
                            Label("Quick pick \(quick.ids.count) single\(quick.ids.count == 1 ? "" : "s")", systemImage: "bolt.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedTap)
                        .disabled(quick.ids.isEmpty)
                        Text("Keeps \(quick.kept) card\(quick.kept == 1 ? "" : "s") home for grading: Near Mint, centered by eye, and \(money(Balance.gradeKeepPSA10)) or more in a PSA 10. Then the most valuable singles go in first, up to the free card slots.")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                        HStack {
                            Text("PICKED ·\u{00A0}\(picked.count) of \(items.count)")
                                .font(.system(size: 11, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                            Spacer()
                            Button(picked.count == items.count ? "None" : "All") {
                                picked = picked.count == items.count ? [] : Set(items.map(\.id))
                            }
                            .font(.caption.weight(.semibold))
                        }
                        let cards = items.filter { $0.kind == .card }
                        let groups = SetLibrary.grouped(items.filter { $0.kind == .sealed }, by: { $0.setSlug })
                        FoldAllButton(list: "stock", keys: (cards.isEmpty ? [] : [FoldKey.title("Singles and slabs")]) + groups.map { FoldKey.set($0.slug) })
                        if !cards.isEmpty {
                            TitledGroup(title: "Singles and slabs", count: cards.count, list: "stock") {
                                ForEach(cards) { pickRow($0) }
                            }
                        }
                        ForEach(groups, id: \.slug) { group in
                            SetGroup(slug: group.slug, count: group.items.count, list: "stock") {
                                ForEach(group.items) { pickRow($0) }
                            }
                        }
                    }
                    .padding(16)
                }
                Button {
                    store.stockStore(picked)
                    dismiss()
                } label: {
                    Text(fits > 0 ? "Put \(fits) in the store" : "Pick items").frame(maxWidth: .infinity)
                }
                .primaryButton()
                .controlSize(.large)
                .disabledWhy(fits == 0 ? "Pick at least one item to stock." : nil)
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Stock the shelves")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }

    private func pickRow(_ item: ShowItem) -> some View {
        Button {
            if picked.contains(item.id) { picked.remove(item.id) } else { picked.insert(item.id) }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: picked.contains(item.id) ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(picked.contains(item.id) ? Theme.cyan : Theme.muted)
                ItemLine(item: item)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(money(store.storePrice(item: item))).font(.subheadline.monospaced())
                    Text("mkt \(quoteText(item.quoted, spread: store.quoteSpread(ofItem: item.id)))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
