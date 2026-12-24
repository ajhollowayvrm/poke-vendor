import SwiftUI

/// The home hub: the summary of the whole game and the fastest way to anywhere (docs/08-ui-direction.md).
struct HubView: View {
    @Environment(GameStore.self) var store
    @Environment(AppNav.self) var nav
    @State private var haul: CampHaul?
    @State private var streamSetup: StreamSetupRequest?
    @State private var meetupMessage: String?
    /// The meet the player tapped. A dialog asks: deal at a spot, or only browse.
    @State private var meetChoice: MeetKind?
    @State private var fleaChoice = false
    @State private var confirmLockUp = false
    /// Today's store decision, opened from Plans for today (Model/StoreFloor.swift).
    @State private var decisionOpen = false
    /// The scene of the day (Hub/DailySceneSheet.swift).
    @State private var sceneOpen = false
    /// The Bills popup from the quick tiles.
    @State private var showBills = false
    /// True a moment after a full-screen cover opens. The hub content then leaves, so a change to the data under the
    /// cover does not run the hub's boxes. A clear space of the same height keeps the scroll position.
    @State private var frozen = false
    @State private var contentHeight: CGFloat = 0
    /// Pairs each zoom source with its page (`AppNav.zoom(to:)`).
    @Namespace private var zoomSpace
    /// The night between two days: a dark curtain while End Day runs (`startNight`).
    @State private var night: Night?
    /// The tile amounts from before End Day. The tiles show them until the morning report closes, and then roll.
    @State private var tileSnapshot: [String: String]?
    /// The alerts that showed in this session. An orange alert pulses once, the first time it shows.
    @State private var seenAlerts: Set<String> = []
    @State private var alertsLoaded = false
    /// The orange alerts that pulse now, and a count that starts their pulse.
    @State private var pulseIDs: Set<String> = []
    @State private var pulseRound = 0
    /// The alert block shows 3 rows. "+N more" opens the rest.
    @State private var alertsExpanded = false

    struct Night {
        var clock: String
        var day: Int
        /// The clock moved to the morning: the moon turns into a sunrise.
        var morning = false
        /// The curtain shows. The morning report waits until it starts to fade.
        var shown = false
    }

    /// A show, a visit, or a store run covers the hub. A visit that ends away from home opens Go.
    private var visitOpen: Bool { nav.showDay != nil || nav.encounter != nil || nav.storeRun != nil || nav.auction != nil }

    /// A show, a visit, a rip, a stream, or a store run covers the hub.
    private var coverOpen: Bool {
        nav.showDay != nil || nav.encounter != nil || nav.rip != nil || nav.stream != nil || nav.storeRun != nil || nav.auction != nil
    }

    /// Opens the stream setup, for a new stream or for today's scheduled one.
    struct StreamSetupRequest: Identifiable {
        let id = UUID()
        var plan: StreamPlan?
    }

    var body: some View {
        @Bindable var nav = nav
        // The Inbox counts are read one time for each body. The alerts, the tiles, and the End Day chip all use this value.
        let inbox = store.inboxSummary
        return NavigationStack(path: $nav.path) {
            ScrollView {
                if coverOpen && frozen {
                    Color.clear.frame(height: contentHeight)
                } else {
                VStack(spacing: 12) {
                    dayHeader
                    DayPurposeLine()
                    YesterdayLine()
                    LocationLine()
                    alerts(inbox)
                    AuraStrip()
                    newToday
                    QuickTiles(inbox: inbox) { showBills = true }
                    tiles
                    WeekStrip()
                    timeActions
                    InProgressBox()
                    ProgressBox()
                    LotsBox()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
                }
            }
            // Screenshot aid: `-hubbottom` opens the hub at the bottom (DEBUG only).
            .defaultScrollAnchor(Self.startAtBottom ? .bottom : .top)
            .background(Theme.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) { if !(coverOpen && frozen) { endDayBar(inbox) } }
            .navigationTitle(store.data.businessName ?? "PokeVendor")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { nav.zoom(to: .settings) } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Settings")
                        .zoomSource(.settings)
                }
            }
            .appDestinations()
        }
        .protectShows()
        // A visit that ends away from home opens Go, so the player picks the next place (Hub/GoView.swift).
        .onChange(of: visitOpen) { _, open in
            guard !open, store.location != .home, store.data.hour < Balance.lateNightLimit - 0.25, store.data.gameOver == nil,
                  nav.path.last != .go else { return }
            nav.path.append(.go)
        }
        // The freeze waits for the cover to finish its slide up, so no blank hub shows under it.
        .task(id: coverOpen) {
            guard coverOpen else { return frozen = false }
            try? await Task.sleep(for: .milliseconds(600))
            if !Task.isCancelled, coverOpen { frozen = true }
        }
        .saleReceipts(active: store.report == nil && haul == nil && streamSetup == nil)
        .fullScreenCover(item: $nav.rip) { session in
            // A rip from a rip tile zooms out of the tile (Inventory/InventoryView.swift, ItemActions).
            RipView(session: session, store: store) { nav.rip = nil }
                .zoomCover(from: nav.coverZoom)
        }
        .fullScreenCover(item: $nav.showDay) { session in
            ShowDayView(session: session.session) { nav.showDay = nil }
                // The receipt waits for the coin to land and the player to continue, so it does not show the price first.
                .saleReceipts(active: session.session.coinFlip == nil)
                .zoomCover(from: nav.coverZoom)
        }
        .onAppear {
            // After a quit during a visit, the app opens the visit again, once (docs/40-resume-events.md).
            guard !nav.launchResumeDone else { return }
            nav.launchResumeDone = true
            if let event = store.activeEvent, nav.encounter == nil, nav.showDay == nil {
                nav.encounter = EncounterSession(session: event)
            } else if let stream = store.activeStream, nav.stream == nil {
                nav.stream = StreamCover(session: stream)
            } else if store.data.activeStoreRun != nil, nav.storeRun == nil {
                nav.storeRun = StoreRunSession()
            } else if store.data.liveAuction != nil, nav.auction == nil {
                nav.auction = AuctionCover()
            }
        }
        .fullScreenCover(item: $nav.auction) { _ in
            LiveAuctionView { nav.auction = nil }
                .saleReceipts()
                .zoomCover(from: nav.coverZoom)
        }
        .fullScreenCover(item: $nav.encounter) { encounter in
            ShowDayView(session: encounter.session) { nav.encounter = nil }
                // The receipt waits for the coin to land and the player to continue, so it does not show the price first.
                .saleReceipts(active: encounter.session.coinFlip == nil)
                .zoomCover(from: nav.coverZoom)
        }
        .fullScreenCover(item: $nav.stream) { cover in
            StreamView(session: cover.session) { nav.stream = nil }
                .zoomCover(from: nav.coverZoom)
        }
        .sheet(item: $streamSetup) { request in
            StreamSetupView(plan: request.plan)
        }
        .fullScreenCover(item: $nav.storeRun) { session in
            StoreRunView { nav.storeRun = nil }
                .saleReceipts()
                .zoomCover(from: nav.coverZoom)
        }
        // The night curtain covers the hub and the navigation bar. The morning report waits until the curtain fades.
        .overlay {
            if let night {
                NightCurtain(night: night)
                    .opacity(night.shown ? 1 : 0)
            }
        }
        // The tiles roll to the new amounts when the morning report closes.
        .onChange(of: store.report == nil) { _, closed in
            guard closed, night == nil, tileSnapshot != nil else { return }
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(0.35))
                rollTiles()
            }
        }
        .sheet(item: Binding(get: { night?.shown == true ? nil : store.report }, set: { store.report = $0 })) { report in
            // Slabs and milestones fill half the sheet, so a report with them opens at full height.
            DayReportView(report: report)
                .presentationDetents(report.slabs.isEmpty && report.milestones.isEmpty ? [.medium, .large] : [.large])
        }
        .sheet(isPresented: $showBills) {
            NavigationStack {
                ScrollView { BillsBox().padding(16) }
                    .background(Theme.background.ignoresSafeArea())
                    .navigationTitle("Bills")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showBills = false } } }
            }
            .presentationDetents([.medium, .large])
        }
        .sheet(item: $haul) { haul in
            CampView(haul: haul)
                .presentationDetents([.medium, .large])
        }
        #if DEBUG
        .sheet(item: $nav.debugSheet) { UIFixtures.sheetView($0, store: store) }
        .fullScreenCover(item: $nav.debugCover) { UIFixtures.coverView($0, store: store, nav: nav) }
        #endif
        .fullScreenCover(isPresented: Binding(get: { store.data.gameOver != nil }, set: { _ in })) {
            GameOverView()
        }
        .fullScreenCover(isPresented: Binding(get: { store.madeIt != nil && store.report == nil }, set: { _ in })) {
            if let route = store.madeIt { MadeItView(route: route) }
        }
        .alert("New game", isPresented: Binding(get: { store.saveDiscardedNotice }, set: { store.saveDiscardedNotice = $0 })) {
            Button("OK") {}
        } message: {
            Text("Your saved game is from an older version. It cannot load. A new game started.")
        }
        .onAppear {
            #if DEBUG
            runDemo()
            #endif
        }
        // Last in the chain, so the covers (the rip) get the zoom namespace too, not only the navigation stack.
        .environment(\.zoomSpace, zoomSpace)
    }

    private static var startAtBottom: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-hubbottom")
        #else
        false
        #endif
    }

    // MARK: - Pieces

    private var dayHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(store.weekdayName), \(store.date.text)").font(.title3.bold())
                if let title = store.data.gallery.title { Text(title).font(.caption.weight(.semibold)).foregroundStyle(Theme.cyan) }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(GameStore.clock(store.data.hour)).font(.title3.monospaced().weight(.semibold))
                Text("\(formatHours(store.hoursLeft)) free today").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
        }
        .padding(.top, 8)
    }

    /// One thing the player must do today, or a consequence follows at End Day (docs/08-ui-direction.md, Alerts).
    struct HubAlert: Identifiable {
        let id: String
        let icon: String
        let text: String
        /// Orange: a consequence today. Cyan: soon, or money to watch. Green: a chance that ends today.
        let color: Color
        let action: () -> Void
        /// A status line, not a must-do: it shows under the alerts as one line with a button, and is not in the count.
        var button: String?
    }

    /// The most alert rows that show before "+N more".
    private static let alertRows = 3

    @ViewBuilder private func alerts(_ inbox: InboxSummary) -> some View {
        // The late-night choice waits here too, in case the morning report is gone (a relaunch).
        if store.data.lateHours > 0, store.report == nil {
            LateNightChoice(lateHours: store.data.lateHours,
                            message: "Start tired, or sleep in. Nothing else happens until you choose." + (store.sleepInWarning.map { " " + $0 } ?? ""))
                .overlay(Rectangle().stroke(Theme.orange.opacity(0.6)))
        }
        let all = alertItems(inbox)
        // Must-answer alerts (orange: a consequence today) come first. At most 3 show, and "+N more" opens the rest.
        let items = all.filter { $0.button == nil }
        let ordered = items.filter { $0.color == Theme.orange } + items.filter { $0.color != Theme.orange }
        let shown = alertsExpanded ? ordered : Array(ordered.prefix(Self.alertRows))
        let status = all.filter { $0.button != nil }
        VStack(alignment: .leading, spacing: 8) {
            Text(items.isEmpty ? "ALERTS" : "ALERTS ·\u{00A0}\(items.count)")
                .font(.system(size: 11, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
            if items.isEmpty {
                Text("Nothing you must do today.").font(.caption).foregroundStyle(Theme.muted)
            }
            ForEach(shown) { a in
                ZoomButton(action: {
                    Haptics.press()
                    a.action()
                }) {
                    Banner(text: a.text, color: a.color, icon: a.icon, bounce: pulseIDs.contains(a.id) ? pulseRound : 0)
                        .modifier(AlertPulse(round: pulseIDs.contains(a.id) ? pulseRound : 0))
                }
                    .buttonStyle(PressScaleStyle())
                    .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity),
                                            removal: .opacity.combined(with: .scale(scale: 0.96))))
            }
            if ordered.count > Self.alertRows {
                Button {
                    withAnimation(Anim.of(.snappy(duration: 0.3))) { alertsExpanded.toggle() }
                } label: {
                    Text(alertsExpanded ? "Show fewer" : "+\(ordered.count - Self.alertRows) more")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.cyan)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Theme.surface)
                        .overlay(Rectangle().stroke(Theme.line))
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityIdentifier("alertsMore")
            }
            ForEach(status) { a in
                HStack(spacing: 8) {
                    Image(systemName: a.icon).foregroundStyle(a.color)
                    Text(a.text).font(.caption).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 4)
                    ZoomButton(action: { a.action() }) { Text(a.button ?? "Open") }
                        .buttonStyle(PillStyle())
                        .tint(a.color)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // An alert that comes or goes moves the others, and does not jump.
        .animation(Anim.of(.spring(response: 0.35, dampingFraction: 0.85)), value: items.map(\.id))
        .onChange(of: items.map(\.id), initial: true) { _, ids in noteAlerts(items) }
        .confirmationDialog(store.pendingDecision?.kind.title ?? "", isPresented: $decisionOpen, titleVisibility: .visible,
                            presenting: store.pendingDecision) { d in
            Button(d.kind.yes) { store.answerDecision(true) }
            Button(d.kind.no) { store.answerDecision(false) }
            Button("Decide later") {}
        } message: { d in
            Text("\(d.kind.text) If you do not choose today, \"\(d.kind.no)\" happens.")
        }
    }

    /// Marks the alerts as seen. A new orange alert pulses once. One that comes while the hub is open also gives the
    /// warning tap. The pulse list clears after the pulse, so a hub that shows again does not pulse the same alert.
    private func noteAlerts(_ items: [HubAlert]) {
        let fresh = items.filter { $0.color == Theme.orange && !seenAlerts.contains($0.id) }.map(\.id)
        seenAlerts.formUnion(items.map(\.id))
        defer { alertsLoaded = true }
        guard !fresh.isEmpty else { return }
        if alertsLoaded { Haptics.loss() }
        pulseIDs = Set(fresh)
        pulseRound += 1
        let round = pulseRound
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            if pulseRound == round { pulseIDs = [] }
        }
    }

    /// Everything the player must do today. Each one has a consequence at End Day when it waits.
    private func alertItems(_ inbox: InboxSummary) -> [HubAlert] {
        var out: [HubAlert] = []
        let today = store.day
        func go(_ route: AppRoute) -> () -> Void { { nav.path.append(route) } }
        // The owner's shift: End Day waits for it (Model/StoreShift.swift).
        if let shop = store.cardStore, store.storeShiftPending {
            out.append(HubAlert(id: "shift", icon: "storefront", text: "You run \(shop.name) today. Work the counter or lock up before End Day.",
                                color: Theme.orange, action: go(.cardStore)))
        }
        // With no money for the wages, the staff stay home (Model/CardStore.swift, storeDayEnd).
        if store.wagesShortfall > 0 {
            out.append(HubAlert(id: "wages", icon: "person.2",
                                text: "The business account cannot pay today's staff wages of \(money(store.staffDailyWage)). The staff stay home. Move money into it.",
                                color: Theme.orange, action: go(.walletStore)))
        }
        out += openingAlerts(go: go)
        // Unhappy staff can quit at the end of the week. Morale moves first, then the quit roll (Model/StoreStaff.swift).
        let manager = store.hasManager
        let openDays = store.cardStore?.openDays.count ?? 0
        let unhappy = store.staff.filter { store.weekEndMorale($0, openDays: openDays, manager: manager) < Balance.quitMorale }
        if let first = unhappy.first {
            out.append(HubAlert(id: "morale", icon: "person.crop.circle.badge.exclamationmark",
                                text: "\(unhappy.count == 1 ? first.name : "\(unhappy.count) staff") \(unhappy.count == 1 ? "has" : "have") low morale and can quit at the end of the week. A raise lifts morale.",
                                color: Theme.orange, action: go(.business)))
        }
        // A broken car waits for a choice, and a life bill comes due (docs/53-cost-of-living.md).
        if let p = store.car?.problem {
            out.append(HubAlert(id: "car", icon: "car.side", text: "Your car will not start: \(p.title.lowercased()). Repair it or scrap it.",
                                color: Theme.orange, action: go(.car)))
        }
        if let v = store.data.life.vehicles.first(where: { $0.problem != nil }), let p = v.problem {
            out.append(HubAlert(id: "vehicle", icon: v.kind.icon, text: "Your \(v.kind.word) will not start: \(p.title.lowercased()). Repair it or scrap it.",
                                color: Theme.orange, action: go(.car)))
        }
        if let bill = store.data.life.bills.first(where: { $0.dueDay - today <= 3 }) {
            out.append(HubAlert(id: "lifeBill", icon: "doc.text", text: "\(bill.title) of \(money(bill.amount)) is due \(bill.dueDay <= today + 1 ? "tomorrow" : "in \(bill.dueDay - today) days").",
                                color: Theme.orange, action: go(.wallet)))
        }
        if let d = store.pendingDecision {
            out.append(HubAlert(id: "decision", icon: "questionmark.bubble",
                                text: "\(d.kind.title): \(d.kind.yes.lowercased()) or \(d.kind.no.lowercased()). If you wait, the second choice happens.",
                                color: Theme.orange, action: { decisionOpen = true }))
        }
        // Only a scheduled day asks for an episode (docs/52-series-update.md).
        // One alert lists every series that needs an episode.
        let due = store.shorts.series.filter { store.episodeDue($0) }.map { "\"\($0.name)\"" }
        if !due.isEmpty {
            let names = due.count == 1 ? due[0] : due.dropLast().joined(separator: ", ") + " and " + due[due.count - 1]
            out.append(HubAlert(id: "series-due", icon: "film",
                                text: "Record today's episode for the series \(names). A missed scheduled day costs momentum.",
                                color: Theme.orange, action: go(.social)))
        }
        // The vlog alert shows while the vlog can post. A vlog keeps through the next day.
        for p in store.episodePiles where p.promised {
            guard let deadline = p.deadline else { continue }
            out.append(HubAlert(id: "episode-\(p.ripID)", icon: "gift",
                                text: "Post the giveaway that you promised (\(p.name)) \(deadline <= today ? "today" : "by day \(deadline + 1)").",
                                color: deadline <= today ? Theme.orange : Theme.cyan) { nav.zoom(to: .social) })
        }
        if let vlog = store.openVlog, store.shortBlock(store.series(.vlog), long: true) == nil {
            out.append(HubAlert(id: "vlog", icon: "video",
                                text: vlog.day == today ? "Post your vlog of \(vlog.venue). It keeps until tomorrow."
                                    : "Post your vlog of \(vlog.venue) today. Tomorrow it is too old.",
                                color: Theme.orange, action: go(.social)))
        }
        if let plan = store.streamToday {
            out.append(HubAlert(id: "stream", icon: "dot.radiowaves.left.and.right",
                                text: "Your stream is at \(GameStore.clock(plan.startHour)). A missed stream costs followers.",
                                color: Theme.orange, action: { streamSetup = StreamSetupRequest(plan: plan) }))
        }
        // One alert for everything that the Inbox lists: offers, messages, favors, callouts, Rip & Ship orders, and store work.
        if let text = inbox.alertText {
            out.append(HubAlert(id: "inbox", icon: "tray", text: text + ".", color: inbox.endsToday ? Theme.orange : Theme.cyan,
                                action: { nav.zoom(to: .inbox) }))
        }
        for o in store.activeOpportunities {
            out.append(HubAlert(id: "opp-\(o.id)", icon: o.kind.icon,
                                text: "\(o.title)\(o.day > today ? " · tomorrow" : " · today")\(o.hours > 0 ? " · \(formatHours(o.hours))" : ""). Answer it.",
                                color: Theme.orange, action: go(.opportunity(o.id))))
        }
        for item in store.data.saved where item.accepted && item.untilDay >= today && item.untilDay - today <= 1 {
            out.append(HubAlert(id: "saved-\(item.id)", icon: "hand.raised",
                                text: "Pick up the \(item.name) from \(store.contact(item.contactID)?.name ?? "a vendor") by \(item.untilDay == today ? "today" : "tomorrow").",
                                color: item.untilDay == today ? Theme.orange : Theme.cyan, action: go(.contacts)))
        }
        for o in store.data.social.offers where o.accepted && o.postsDone < o.posts && (o.deadlineDay.map { $0 - today <= 2 } ?? false) {
            let left = (o.deadlineDay ?? today) - today
            out.append(HubAlert(id: "sponsor-\(o.id)", icon: "megaphone",
                                text: "\(o.posts - o.postsDone) sponsor post\(o.posts - o.postsDone == 1 ? "" : "s") for \(o.brand), due \(left <= 0 ? "today" : left == 1 ? "tomorrow" : "in \(left) days").",
                                color: left <= 0 ? Theme.orange : Theme.cyan, action: go(.social)))
        }
        let reveals = store.openReveals
        if !reveals.isEmpty {
            out.append(HubAlert(id: "reveals", icon: "seal",
                                text: "Post a grading reveal: \(reveals.count) submission\(reveals.count == 1 ? "" : "s") back. Post within \(Balance.revealDays) days.",
                                color: Theme.cyan, action: go(.social)))
        }
        let endingBids = store.openLots.filter { $0.endDay == today && $0.playerMax != nil }
        let outbid = endingBids.filter { !store.lotView($0).playerLeads }.count
        if outbid > 0 {
            out.append(HubAlert(id: "bids", icon: "hammer", text: "You are outbid on \(outbid) auction\(outbid == 1 ? "" : "s") that end\(outbid == 1 ? "s" : "") today.",
                                color: Theme.orange, action: go(.auctions)))
        }
        // An outside host ends the contract when the machine sits empty or jammed for days (Model/Vending.swift).
        for m in store.data.machines {
            guard let host = m.host, host != .ownStore, m.stock.isEmpty || m.jammed else { continue }
            // End Day sets `idleSince` after the day moves, so a machine that went empty today counts from tomorrow.
            let since = m.idleSince ?? today + 1
            let left = max(0, since + Balance.vendNeglectDays - 1 - today)
            out.append(HubAlert(id: "vend-\(m.id)", icon: "square.grid.3x3",
                                text: "Your vending machine at the \(host.rawValue.lowercased()) is \(m.jammed ? "jammed" : "empty"). The host ends the contract \(left == 0 ? "tonight" : left == 1 ? "tomorrow" : "in \(left) days").",
                                color: left <= 1 ? Theme.orange : Theme.cyan, action: go(.vending)))
        }
        // A rent that the personal account cannot pay ends the rental, and the items come home (Model/RentedSpace.swift).
        for r in store.rentalsAtRisk {
            // The rent comes at the End Day before its day: 0 is tonight.
            let left = max(0, r.nextRentDay - today - 1)
            out.append(HubAlert(id: "rental-\(r.spot.title)", icon: "square.grid.2x2",
                                text: "The \(money(r.spot.rent)) rent for \(r.spot.name) is due \(left == 0 ? "tonight" : left == 1 ? "tomorrow" : "in \(left) days"). You cannot pay it now, so the host ends it and your items come home.",
                                color: Theme.orange, action: go(.rentals)))
        }
        out += supplyAlerts(go: go)
        // A third back-door warning in the window closes the distributor account (Model/Distributor.swift).
        // The check runs at End Day after the day moves, so tonight it keeps the warnings from `today + 1 - window` on.
        // The oldest warning counts through the End Day of `oldest + window - 1`.
        let warnings = store.data.distributor.warnings.filter { $0 >= today + 1 - Balance.backDoorWarningWindowDays }
        if store.data.distributor.approvedDay != nil, warnings.count >= 2, let oldest = warnings.min() {
            out.append(HubAlert(id: "distributorWarnings", icon: "exclamationmark.shield",
                                text: "Your distributor gave you 2 warnings. A third on or before \(GameCalendar.date(oldest + Balance.backDoorWarningWindowDays - 1).text) closes the account for 12 weeks. Keep hot cases on your shelf.",
                                color: Theme.cyan, action: go(.wholesale)))
        }
        // Money: rent, taxes, debt, and bills due today.
        let over = store.homeOverflow
        if over > 0 {
            out.append(HubAlert(id: "clutter", icon: "shippingbox",
                                text: "Your home is \(over) space\(over == 1 ? "" : "s") over its limit. The clutter fee is about \(money(Double(over) * Balance.clutterFeePerSpace)) tonight. Rent a storage unit, or sell stock.",
                                color: Theme.orange, action: go(.storage)))
        }
        if store.daysUntilRent <= Balance.rentWarningDays {
            out.append(HubAlert(id: "rent", icon: "house",
                                text: "Rent of \(money(store.rentNow)) is due in \(store.daysUntilRent) day\(store.daysUntilRent == 1 ? "" : "s"). \(store.payWithCard ? "You can spend" : "You have") \(money(store.spendable)).",
                                color: store.canAfford(store.rentNow) ? Theme.cyan : Theme.orange, action: { showBills = true }))
        }
        if let shop = store.cardStore, let days = store.daysUntilStoreRent, days <= Balance.rentWarningDays {
            out.append(HubAlert(id: "storeRent", icon: "storefront",
                                text: "Store rent of \(money(shop.rent)) for \(shop.name) is due in \(days) day\(days == 1 ? "" : "s").",
                                // The bill on its day is the rent and the overhead.
                                color: store.bizAfford(shop.rent + store.storeOverhead(shop).total) ? Theme.cyan : Theme.orange,
                                action: { showBills = true }))
        }
        for w in store.taxWarnings {
            out.append(HubAlert(id: "tax-\(w.text)", icon: "doc.text", text: w.text, color: w.affordable ? Theme.cyan : Theme.orange, action: go(.wallet)))
        }
        for w in store.debtWarnings {
            out.append(HubAlert(id: "debt-\(w.text)", icon: "creditcard", text: w.text, color: w.affordable ? Theme.cyan : Theme.orange, action: go(.loans)))
        }
        let bills = store.walletBills.filter { b in
            // Rent, taxes, and loans have their own alerts above.
            !["rent", "wages", "storeRent", "incomeEstimate", "incomeTax", "salesTax"].contains(b.id) && !b.id.hasPrefix("loan-")
                && (b.urgent || (b.dueIn ?? 0) <= 0)
        }
        if !bills.isEmpty {
            out.append(HubAlert(id: "bills", icon: "doc.text",
                                text: "Bill\(bills.count == 1 ? "" : "s") due: \(bills.map(\.title).joined(separator: ", ")) ·\u{00A0}\(money(bills.reduce(0) { $0 + $1.amount })).",
                                color: bills.contains(where: \.urgent) ? Theme.orange : Theme.cyan, action: { showBills = true }))
        }
        // A chance that ends today.
        if store.isPokemonCenterDropLive && !store.data.pokemonCenterAttempted {
            out.append(HubAlert(id: "drop", icon: "bolt", text: "A Pokémon Center drop is live today. You get one attempt.",
                                color: Theme.green, action: go(.store(.pokemonCenter))))
        }
        if store.hasUpgrade(.dropDiscord), store.isPokemonCenterDropLive(day: today + 1) {
            out.append(HubAlert(id: "discord", icon: "bell", text: "Discord: a Pokémon Center drop is set for tomorrow.", color: Theme.cyan,
                                action: go(.store(.pokemonCenter))))
        }
        return out
    }

    /// Supplies that run short (Model/Supplies.swift). A missing supply costs the rush price when the game uses it.
    private func supplyAlerts(go: (AppRoute) -> () -> Void) -> [HubAlert] {
        var out: [HubAlert] = []
        func shortText(_ needs: [SupplyItem: Int]) -> String {
            SupplyItem.allCases.compactMap { item in
                let short = (needs[item] ?? 0) - store.supplyCount(item)
                return short > 0 ? "\(short) \(item.single)\(short == 1 ? "" : "s")" : nil
            }.joined(separator: ", ")
        }
        // A booked show table uses sleeves, top loaders, and team bags when it opens.
        let today = store.day
        func workable(_ show: CardShow, _ day: Int) -> Bool { show.booked && show.covers(day) && !show.attended.contains(day - show.startDay) }
        if let show = store.data.shows.first(where: { workable($0, today) || workable($0, today + 1) }) {
            let short = shortText([.pennySleeve: Balance.tablePennySleeves, .topLoader: Balance.tableTopLoaders, .teamBag: Balance.tableTeamBags])
            if !short.isEmpty {
                let isToday = workable(show, today)
                out.append(HubAlert(id: "tableSupplies", icon: "tray.full",
                                    text: "Your table at \(show.name) \(isToday ? "today" : "tomorrow") is short \(short). The table pays the rush price.",
                                    color: isToday ? Theme.orange : Theme.cyan, action: go(.supplies)))
            }
        }
        // Each listing on a channel that ships uses its supplies when it sells.
        var needs: [SupplyItem: Int] = [:]
        var listings = 0
        func add(_ status: ItemStatus?, slab: Bool, sealed: Bool, holder: CardHolder? = nil) {
            guard case .listed(let l) = status, l.channel.ships else { return }
            listings += 1
            for (item, count) in store.shippingSupplies(price: l.price, slab: slab, sealed: sealed, holder: holder) { needs[item, default: 0] += count }
        }
        // A sealed listing that needs a box (docs/57). A box has no rush price, so a short stock ships in a mailer.
        var boxes: [SupplyItem: Int] = [:]
        for item in store.data.sealed {
            guard case .listed(let l) = item.status, l.channel.ships else { continue }
            if let box = GameStore.shipBox(for: item) {
                listings += 1
                boxes[box, default: 0] += 1
            } else {
                add(item.status, slab: false, sealed: true)
            }
        }
        let boxShort = boxes.compactMap { box, need in
            let short = need - store.supplyCount(box)
            return short > 0 ? "\(short) \(box.single)\(short == 1 ? "" : "es")" : nil
        }.sorted()
        if !boxShort.isEmpty {
            out.append(HubAlert(id: "shipBoxes", icon: "shippingbox",
                                text: "Your sealed listings need \(boxShort.joined(separator: " and ")) more. Without a box, a sale ships in a mailer and comes back more often.",
                                color: Theme.orange, action: go(.supplies)))
        }
        for card in store.data.raw { add(card.status, slab: false, sealed: false, holder: card.holder) }
        for card in store.data.slabs { add(card.status, slab: true, sealed: false) }
        let short = shortText(needs)
        if !short.isEmpty {
            out.append(HubAlert(id: "shipSupplies", icon: "envelope",
                                text: "Short on shipping supplies for \(listings) listing\(listings == 1 ? "" : "s")",
                                color: Theme.cyan, action: go(.supplies), button: "Order supplies"))
        }
        return out
    }

    /// The required opening tasks (Model/StoreOpening.swift). The night before the opening, a missing task moves it.
    private func openingAlerts(go: (AppRoute) -> () -> Void) -> [HubAlert] {
        guard store.openingInProgress, let s = store.cardStore, let p = store.openingPlan else { return [] }
        let today = store.day
        var out: [HubAlert] = []
        // The check runs at End Day on the day before the opening. The license must be ready by then, and the
        // inspection must be done that day at the latest. A missing task moves the opening `openingDelayDays`.
        let lastDay = s.openDay - 1
        let moves = "The opening moves \(Balance.openingDelayDays) days"
        if let ready = p.licenseReadyDay, ready > lastDay {
            out.append(HubAlert(id: "license", icon: "doc.badge.plus",
                                text: "The business license is ready on \(GameCalendar.date(ready).text), after the opening day. \(moves).",
                                color: Theme.orange, action: go(.cardStore)))
        } else if p.licenseReadyDay == nil {
            let left = lastDay - Balance.licenseDays - today
            out.append(HubAlert(id: "license", icon: "doc.badge.plus",
                                text: left < 0 ? "File the business license now. It is too late for the opening day: \(moves.lowercased()), and it must be ready by the new day."
                                    : "File the business license \(left == 0 ? "today" : "within \(dayCount(left + 1))"), or the opening moves.",
                                color: left <= 1 ? Theme.orange : Theme.cyan, action: go(.cardStore)))
        }
        if !p.inspectionPassed, let d = p.inspectionDay, d > lastDay {
            out.append(HubAlert(id: "inspection", icon: "flame",
                                text: "The fire inspection is on \(GameCalendar.date(d).text), after the opening day. \(moves).",
                                color: Theme.orange, action: go(.cardStore)))
        } else if !p.inspectionPassed, p.inspectionDay == nil, today >= s.leaseDay + Balance.inspectionFromDay {
            // The inspector comes the next day, and the result comes at End Day.
            let left = lastDay - 1 - today
            let fix = p.inspectionFailed ? " Pay \(money(Balance.inspectionFixCost)) for the fix, then book it again." : ""
            out.append(HubAlert(id: "inspection", icon: "flame",
                                text: (p.inspectionFailed ? "The fire inspection failed." : "Book the fire inspection.") + fix
                                    + (left < 0 ? " It is too late for the opening day: \(moves.lowercased())." : left == 0 ? " Book it today, or the opening moves." : ""),
                                color: p.inspectionFailed || left <= 1 ? Theme.orange : Theme.cyan, action: go(.cardStore)))
        }
        return out
    }

    /// Sales and restocks today (docs/17-calendar-and-events.md, Posted entries; docs/12, Camp a store drop).
    @ViewBuilder private var eventRows: some View {
        ForEach(store.meetupsToday) { m in
            let fits = store.slot(for: Balance.facebookPickupHours, at: .meetup(m.id)) != nil
            Button { meetupMessage = store.doMeetup(m.id) } label: {
                ChevronRow(icon: m.isPickup ? "shippingbox" : "figure.wave",
                        title: m.isPickup ? "Pick up \(m.name)" : "Meet \(m.who) for the \(m.name)",
                        detail: fits ? "\(m.isPickup ? "Paid" : money(m.price) + " cash")\(store.driveTag(to: .meetup(m.id))) ·\u{00A0}15m there" : "No time left today",
                        accent: fits)
            }
            .buttonStyle(RowPressStyle())
            .disabled(!fits)
        }
        if let meetupMessage {
            Text(meetupMessage).font(.caption).foregroundStyle(Theme.cyan)
        }
        ForEach(store.salesToday) { sale in
            let block = store.saleBlock(sale)
            ZoomButton(action: {
                if let session = store.startSale(sale) { nav.encounter = EncounterSession(session: session) }
            }) {
                ChevronRow(icon: sale.kind == .garage ? "house" : "house.and.flag", title: sale.name,
                        detail: block ?? store.saleTodayDetail(sale, tag: store.driveTag(to: .sale(sale.id))),
                        accent: block == nil)
            }
            .buttonStyle(RowPressStyle())
            .disabled(block != nil)
        }
        ForEach(store.restocksNow) { restock in
            let block = store.campBlock(restock.store)
            Button {
                if let result = store.camp(restock.store) { haul = result }
            } label: {
                ChevronRow(icon: "cart.badge.clock", title: "Camp the \(restock.store.rawValue) restock",
                        detail: block ?? store.restockTodayDetail(tag: store.driveTag(to: .store(restock.store))),
                        accent: block == nil)
            }
            .buttonStyle(RowPressStyle())
            .disabled(block != nil)
        }
        ForEach(store.machineRestocksNow) { restock in
            let block = store.machineCampBlock(restock)
            Button {
                if let result = store.campMachine(restock) { haul = result }
            } label: {
                ChevronRow(icon: "square.grid.3x3", title: "Wait at the \(restock.machine.rawValue.lowercased())",
                        detail: block ?? store.machineRestockTodayDetail(restock, tag: store.driveTag(to: .machine(restock.machine))),
                        accent: block == nil)
            }
            .buttonStyle(RowPressStyle())
            .disabled(block != nil)
        }
        ForEach(store.data.retail.drawingWins) { win in
            let name = SetLibrary.product(win.productID)?.name ?? "a product"
            Button {
                store.claimDrawingWin(win.id)
            } label: {
                ChevronRow(icon: "ticket", title: "Claim your drawing win: \(name)",
                           // The claim pays from the Buy screen's account, so the row names it.
                           detail: "Pay \(money(win.price))\(store.buyAccount == .card ? " with the card" : store.hasBusinessAccount ? " from \(store.buyAccount == .business ? "the business" : "your own") account" : "") ·\u{00A0}until \(GameCalendar.date(win.claimUntil).text)",
                           accent: store.canAffordBuy(win.price))
            }
            .buttonStyle(RowPressStyle())
            .disabled(!store.canAffordBuy(win.price))
        }
    }

    /// True when the Today box has no row for today after the job: no event, no tonight row, and no calendar entry.
    private func nothingToday(tonight: Tonight, info: [CalendarEntry]) -> Bool {
        !store.fleaToday && !store.isFleaDay(store.day + 1) && store.salesToday.isEmpty && store.restocksNow.isEmpty && store.machineRestocksNow.isEmpty && store.meetsToday.isEmpty
            && store.showToday == nil && store.meetupsToday.isEmpty && store.data.retail.drawingWins.isEmpty
            && !store.alertedStores.contains(where: { store.vendorSlot($0).weekday == store.weekday })
            && tonight.isEmpty && info.isEmpty
    }

    /// Vendor stock days from the restock alerts (Model/RetailOnline.swift). A tap opens the store run, like a sale row
    /// opens its sale.
    @ViewBuilder private var vendorRows: some View {
        ForEach(store.alertedStores.filter { store.vendorSlot($0).weekday == store.weekday }, id: \.self) { shop in
            ZoomLink(to: .buyLocal) {
                ChevronRow(icon: "cart.badge.clock", title: "\(shop.rawValue) vendor stock",
                           detail: "About \(GameStore.clock(store.vendorSlot(shop).hour)) ·\u{00A0}from your alert ·\u{00A0}go to the store", accent: true)
            }
            .buttonStyle(RowPressStyle())
        }
    }

    /// Things that happen at tonight's End Day, and two warnings: a plug delivery (Model/Plug.swift), a chain whose staff
    /// are close to a ban (the same hint as on a store run), the bans that end tonight (Model/Flippers.swift, heatEndDay;
    /// Model/RipShip.swift), and a rival who can answer the player's reply to a callout (Model/Callouts.swift).
    private struct Tonight {
        var plugOrders: [PlugOrder] = []
        var watched: [LocalStore] = []
        var bansEnd: [LocalStore] = []
        var whatnotBanEnds = false
        var answers: [Callout] = []
        var isEmpty: Bool { plugOrders.isEmpty && watched.isEmpty && bansEnd.isEmpty && !whatnotBanEnds && answers.isEmpty }
    }

    private var tonight: Tonight {
        let today = store.day
        let retail = store.data.retail
        var t = Tonight()
        t.plugOrders = store.data.plug.orders.filter { $0.state == .waiting && $0.arrivesDay <= today + 1 }
        t.watched = LocalStore.allCases.filter(\.isChain).filter { (retail.storeHeat[$0.rawValue] ?? 0) >= Balance.storeBanHeat * Balance.heatHintHigh && !store.isBanned($0) }
        t.bansEnd = LocalStore.allCases.filter { retail.bannedUntil[$0.rawValue] == today }
        t.whatnotBanEnds = store.data.ripShip.bannedUntil == today + 1
        t.answers = store.openCallouts.filter { c in
            guard let reply = c.reply, reply == .deny || reply == .counter, c.replyDay == today, c.fallFrom == nil,
                  case .rival(.rival) = c.accuser else { return false }
            return true
        }
        return t
    }

    @ViewBuilder private func tonightRows(_ t: Tonight) -> some View {
        if !t.plugOrders.isEmpty {
            let cases = t.plugOrders.reduce(0) { $0 + $1.cases }
            ZoomLink(to: .wholesale) {
                ChevronRow(icon: "shippingbox", title: "\(store.data.plug.name ?? "The plug") delivers tonight",
                           detail: "\(cases) case\(cases == 1 ? "" : "s") ·\u{00A0}\(t.plugOrders.map(\.productName).joined(separator: ", ")) ·\u{00A0}\(money(t.plugOrders.reduce(0) { $0 + $1.total })) prepaid")
            }
            .buttonStyle(RowPressStyle())
        }
        ForEach(t.watched, id: \.self) { shop in
            ZoomLink(to: .buyLocal) {
                ChevronRow(icon: "eye", title: "The \(shop.rawValue) staff watch you", detail: "One more push and they stop selling to you")
            }
            .buttonStyle(RowPressStyle())
        }
        ForEach(t.bansEnd, id: \.self) { shop in
            ChevronRow(icon: "checkmark.circle", title: "\(shop.rawValue) sells you cards again tomorrow", detail: "Your ban ends tonight")
        }
        if t.whatnotBanEnds {
            ChevronRow(icon: "checkmark.circle", title: "Your Whatnot ban ends tomorrow", detail: "Rip & Ship opens again")
        }
        ForEach(t.answers) { c in
            ZoomLink(to: .callouts) {
                ChevronRow(icon: "megaphone", title: "\(store.name(of: c.accuser)) can answer your reply tonight",
                           detail: "Heat \(Int(c.heat)) ·\u{00A0}an answer adds heat")
            }
            .buttonStyle(RowPressStyle())
        }
    }

    /// Today's calendar entries that have no row above: store events, payday, rent, auctions, time off, and the rest.
    /// The rows above cover the job, shows, meets, sales, restocks, meetups, the store's hours, and streams (an alert).
    private var calendarInfo: [CalendarEntry] {
        let shopName = store.cardStore?.name
        let covered: Set<CalendarEntry.Kind> = [.work, .show, .meet, .league, .sale, .restock, .meetup, .stream]
        return store.calendarEntries(day: store.day).filter { e in
            !covered.contains(e.kind) && !(e.kind == .store && e.title == shopName) && !(e.kind == .timeOff && store.job != nil)
        }
    }

    @ViewBuilder private func calendarInfoRows(_ info: [CalendarEntry]) -> some View {
        // By position: an entry gets a new ID each time the calendar builds it, and a new ID rebuilds its view.
        ForEach(Array(info.enumerated()), id: \.offset) { _, e in
            ZoomLink(to: .calendar) {
                ChevronRow(icon: e.icon, title: e.title, detail: e.detail)
            }
            .buttonStyle(RowPressStyle())
        }
    }

    private var nextEventText: String {
        if let sale = store.visibleSales.first(where: { $0.startDay > store.day }) {
            let days = sale.startDay - store.day
            return "Nothing today. Next: \(sale.name), \(days == 1 ? "tomorrow" : "in \(days) days")."
        }
        return "Nothing today. The calendar has the week."
    }

    /// The tile amounts now. `tileSnapshot` keeps a copy of them through End Day.
    private var liveTileValues: [String: String] {
        ["Net worth": money(store.seenNetWorth),
         "Cash": money(store.personalCash + store.businessCash + store.savingsTotal),
         "Stock": money(store.seenMarketValue - store.seenCollectionValue),
         "Followers": store.hasAccount ? store.social.followers.formatted() : "Start posting"]
    }

    /// The tiles roll from the amounts before End Day to the amounts now, with ticks.
    private func rollTiles() {
        guard let before = tileSnapshot else { return }
        let changed = before != liveTileValues
        withAnimation(Anim.of(.snappy(duration: 0.5))) { tileSnapshot = nil }
        if changed { Haptics.countUp(duration: 0.5, ticks: 6) }
    }

    /// End Day with a night between the days: a heavy tap, a dark curtain, End Day under it, the clock rolls to the
    /// morning, and the curtain fades as the morning report rises. With Reduce Motion, End Day runs at once.
    func startNight() {
        guard night == nil else { return }
        Haptics.thunk()
        guard !Anim.reduced else { return store.endDay() }
        tileSnapshot = liveTileValues
        night = Night(clock: GameStore.clock(store.data.hour), day: store.day + 1)
        withAnimation(.easeIn(duration: 0.45)) { night?.shown = true }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.55))
            store.endDay()
            withAnimation(.snappy(duration: 0.6)) {
                night?.clock = GameStore.clock(store.data.hour)
                night?.day = store.day + 1
                night?.morning = true
            }
            Haptics.press()
            try? await Task.sleep(for: .seconds(1.0))
            withAnimation(.easeOut(duration: 0.4)) { night?.shown = false }
            try? await Task.sleep(for: .seconds(0.45))
            night = nil
            // The report is already closed (closed in the fade, or none because the run ended): the tiles roll now.
            // The report-close handler skips a close while `night` is set.
            if store.report == nil { rollTiles() }
        }
    }

    /// The money at a glance (docs/68-money-screens.md): net worth, cash, and stock, the last 7 days, and what is owed
    /// and due. The Finances screen has the rest. Followers and reputation follow in two small tiles.
    private var tiles: some View {
        let live = liveTileValues
        let value = { (label: String) in tileSnapshot?[label] ?? live[label] ?? "" }
        let change = store.data.lastReport?.worthChange
        let cashSplit = store.hasBusinessAccount
            ? "You \(shortMoney(store.personalCash)) ·\u{00A0}Biz \(shortMoney(store.businessCash))"
            : store.savingsTotal >= 0.01 ? "Saved \(shortMoney(store.savingsTotal))" : "Checking"
        let stockSplit = store.cardStore != nil ? "Store \(shortMoney(store.seenStoreStockWorth))" : "PC \(shortMoney(store.seenCollectionValue))"
        return VStack(spacing: 8) {
            // The net worth gets the full width, and cash and stock share a row: the amounts grow with a store.
            Tile(label: "Net worth", value: value("Net worth"),
                 detail: change.map { "\(signedMoney($0)) yesterday" } ?? "Less what you owe", hero: true) { nav.zoom(to: .wallet) }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 8) {
                Tile(label: "Cash", value: value("Cash"), detail: cashSplit) { nav.zoom(to: .wallet) }
                Tile(label: "Stock", value: value("Stock"), detail: stockSplit) { nav.zoom(to: .inventory(.sealed)) }
            }
            HubWeekBox()
            HubMoneyRows()
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 8) {
                Tile(label: "Followers", value: value("Followers"),
                     detail: store.hasAccount ? "Tier \(store.followerTier) ·\u{00A0}\(store.social.handle ?? "")" : "Social media", compact: true) { nav.zoom(to: .social) }
                Tile(label: "Reputation", value: store.reputationName,
                     detail: !store.activeRecords.isEmpty ? "Busted thread ·\u{00A0}\(dayCount(max(0, (store.activeRecords.map(\.untilDay).max() ?? store.day) - store.day + 1)))"
                         : store.pendingOffers.isEmpty ? "\(store.data.contacts.count) contacts" : "\(store.pendingOffers.count) new offer\(store.pendingOffers.count == 1 ? "" : "s")",
                     compact: true) {
                    nav.zoom(to: .contacts)
                }
            }
        }
    }

    /// The day job. A player with no job sees the job board, unless they own a store: then the store is the job, and
    /// its shift shows in the plans. A store owner who keeps a day job sees both.
    @ViewBuilder private var jobRows: some View {
        if store.job == nil, store.cardStore != nil {
            // A store owner with no day job keeps a short way to the job board and the delivery side job.
            ZoomLink(to: .job) {
                ChevronRow(icon: "briefcase", title: "No day job ·\u{00A0}Apply", detail: "The job board and the delivery side job")
            }
            .buttonStyle(RowPressStyle())
            Divider().overlay(Theme.line)
        }
        if store.job != nil || store.cardStore == nil {
            ZoomLink(to: .job) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        if let job = store.job {
                            Text(store.isWorkDay ? (store.dayOffReason ?? "Work 9 AM – 5 PM") : "Day off").font(.subheadline.weight(.medium))
                            Text("\(job.title) ·\u{00A0}payday Friday \(money(job.weeklyPay))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        } else {
                            Text("No job").font(.subheadline.weight(.medium)).foregroundStyle(Theme.orange)
                            Text("The job board is open").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                    }
                    Spacer()
                    if let tired = store.tiredLabel { Tag(text: tired.uppercased(), color: Theme.orange) }
                    Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if store.isWorkDay, store.worksToday, store.data.hour < Balance.workStart {
                HStack(spacing: 8) {
                    Button("Call in sick (\(store.data.sickDaysLeft))") { store.callInSick() }
                        .buttonStyle(PillStyle())
                        .disabled(store.data.sickDaysLeft == 0)
                    Button("Skip work") { _ = store.skipWork() }
                        .buttonStyle(PillStyle())
                        .tint(Theme.orange)
                }
            }
            Divider().overlay(Theme.line)
        }
    }

    /// What each new day brings, near the top of the hub (docs/74-market-calls.md, docs/75-daily-scenes.md).
    private var newToday: some View {
        DetailBox(title: "New today") {
            if let scene = store.dailyScene {
                Button {
                    Haptics.press()
                    sceneOpen = true
                } label: {
                    ChevronRow(icon: scene.kind.icon, title: scene.kind.title, detail: scene.result ?? "\(scene.who) ·\u{00A0}what do you do?", accent: scene.answered == nil)
                }
                .buttonStyle(RowPressStyle())
                .accessibilityIdentifier("dailyScene")
                Divider().overlay(Theme.line)
            }
            morningTalkRow
        }
        .sheet(isPresented: $sceneOpen) { DailySceneSheet() }
        // A new run and an older save have no scene yet.
        .onAppear { if store.data.dailyScenes.seen.isEmpty { store.rollDailyScene() } }
    }

    /// The topic of the day, or the finished calls that wait for a post (Model/MarketCalls.swift).
    @ViewBuilder private var morningTalkRow: some View {
        if let call = store.callsToAnswer.first {
            ZoomLink(to: .marketCalls) {
                ChevronRow(icon: "chart.line.uptrend.xyaxis", title: call.result == .hit ? "You called it: \(call.name)" : "You missed it: \(call.name)",
                           detail: call.result == .hit ? "Post a victory lap" : "Own the miss", accent: true)
            }
            .buttonStyle(RowPressStyle())
        } else if let talk = store.morningTalk {
            ZoomLink(to: .marketCalls) {
                ChevronRow(icon: "chart.line.uptrend.xyaxis", title: "Morning talk: \(talk.name)",
                           detail: store.calledMorningTalk ? "You made your call" : "Up or down? Make your call", accent: !store.calledMorningTalk)
            }
            .buttonStyle(RowPressStyle())
        }
    }

    private var timeActions: some View {
        // Today: what the player can do with time today, then the rest of today's calendar (docs/08-ui-direction.md).
        DetailBox(title: "Today") {
            // Go: where to go now, from here (Hub/GoView.swift).
            ZoomLink(to: .go) {
                ChevronRow(icon: "car", title: store.location == .home ? "Go somewhere" : "Where next?",
                           detail: "\(store.location == .home ? "At home" : "At \(store.placeName(store.location))") ·\u{00A0}\(GameStore.clock(store.data.hour)) ·\u{00A0}by \(store.travelWord)",
                           accent: true)
            }
            .buttonStyle(RowPressStyle())
            jobRows
            // A visit that waits: the player stepped out, or the app quit during it (docs/40-resume-events.md).
            if let event = store.activeEvent {
                ZoomButton(action: { nav.encounter = EncounterSession(session: event) }) {
                    ChevronRow(icon: "arrow.uturn.backward.circle", title: "Back to \(event.venue.name)",
                               detail: "\(event.clock) ·\u{00A0}the visit waits for you", accent: true)
                }
                .buttonStyle(RowPressStyle())
            }
            if let stream = store.activeStream {
                ZoomButton(action: { nav.stream = StreamCover(session: stream) }) {
                    ChevronRow(icon: "dot.radiowaves.left.and.right", title: "Back to your stream",
                               detail: "\(stream.clock) ·\u{00A0}chat is waiting", accent: true)
                }
                .buttonStyle(RowPressStyle())
            }
            if store.data.liveAuction != nil {
                ZoomButton(action: { nav.auction = AuctionCover() }) {
                    ChevronRow(icon: "hammer", title: "Back to the card auction", detail: "The next lot waits for you", accent: true)
                }
                .buttonStyle(RowPressStyle())
            }
            if let run = store.data.activeStoreRun, run.index < run.stops.count {
                ZoomButton(action: { nav.storeRun = StoreRunSession() }) {
                    ChevronRow(icon: "cart", title: "Back to \(run.stops[run.index].rawValue)", detail: "You are in the store", accent: true)
                }
                .buttonStyle(RowPressStyle())
            }
            if let show = store.showToday {
                ZoomButton(action: {
                    // The show the player stepped out of opens again (Model/EventResume.swift).
                    if let event = store.activeEvent, event.show?.id == show.id {
                        nav.encounter = EncounterSession(session: event)
                    } else if store.canGoToShowToday, let started = store.startShowDay() {
                        nav.showDay = ShowDaySession(show: started, store: store)
                    } else {
                        nav.path.append(.show(show.id))
                    }
                }) {
                    let waiting = store.activeEvent?.show?.id == show.id
                    ChevronRow(icon: "tablecells", title: store.showTodayTitle(show),
                            detail: waiting ? "Your show waits ·\u{00A0}\(store.activeEvent?.clock ?? "")" : store.canGoToShowToday
                                ? store.showTodayDetail(show, tag: store.driveTag(to: .show(show.size)))
                                : store.storeShiftPending ? "You run the store today ·\u{00A0}lock up to go" : "Done for today",
                            accent: waiting || store.canGoToShowToday)
                }
                .buttonStyle(RowPressStyle())
            }
            if let shop = store.cardStore, store.storeOpenToday {
                let block = store.counterBlock
                ZoomButton(action: {
                    if let waiting = store.waitingCounter { nav.encounter = EncounterSession(session: waiting) }
                    else if let session = store.startCounter() { nav.encounter = EncounterSession(session: session) }
                }) {
                    ChevronRow(icon: "storefront", title: store.storeShiftPending ? "Your shift at \(shop.name)" : "Work the counter at \(shop.name)",
                            detail: store.waitingCounter.map { "Your counter waits ·\u{00A0}\($0.clock)" }
                                ?? block ?? "\(GameStore.clock(store.counterStart)) – \(GameStore.clock(store.storeCloseHour))\(store.driveTag(to: .ownStore)) ·\u{00A0}walk-ins buy, trade, and sell",
                            accent: block == nil)
                }
                .buttonStyle(RowPressStyle())
                .disabled(block != nil)
                // With no staff, the counter is the owner's job. The only way out is to lock up (Model/StoreShift.swift).
                if store.storeShiftPending {
                    Button { confirmLockUp = true } label: {
                        Text("Lock up today").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PillStyle())
                    .tint(Theme.orange)
                    .confirmationDialog("Lock up \(shop.name) today?", isPresented: $confirmLockUp, titleVisibility: .visible) {
                        Button("Lock up", role: .destructive) { store.asBusiness { _ = store.lockUp() } }
                        Button("Cancel") {}
                    } message: {
                        Text(store.lockUpWarning)
                    }
                }
            }
            ForEach(store.meetsToday, id: \.self) { kind in
                let block = store.meetBlock(kind)
                Button {
                    if kind == .cardAuction { if store.startLiveAuction() { nav.auction = AuctionCover() } } else { meetChoice = kind }
                } label: {
                    ChevronRow(icon: kind.icon,
                            title: store.meetTodayTitle(kind),
                            detail: block ?? store.meetTodayDetail(kind, tag: store.driveTag(to: .meet(kind))),
                            accent: block == nil)
                }
                .buttonStyle(RowPressStyle())
                .disabled(block != nil)
            }
            fleaRows
            eventRows
            vendorRows
            let tonight = tonight
            let info = calendarInfo
            tonightRows(tonight)
            calendarInfoRows(info)
            if nothingToday(tonight: tonight, info: info) {
                Text(nextEventText).font(.caption2).foregroundStyle(Theme.muted)
            }
            ZoomLink(to: .calendar) {
                HStack {
                    Text("The whole calendar").font(.caption.weight(.semibold)).foregroundStyle(Theme.cyan)
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.cyan)
                }
            }
            .buttonStyle(.plain)
        }
        .confirmationDialog(meetChoice?.label ?? "",
                            isPresented: Binding(get: { meetChoice != nil }, set: { if !$0 { meetChoice = nil } }),
                            titleVisibility: .visible, presenting: meetChoice) { kind in
            if !kind.browseOnly { Button("Set up a spot and deal") { goToMeet(kind, browse: false) } }
            Button("Just browse") { goToMeet(kind, browse: true) }
            Button("Cancel") {}
        } message: { _ in
            Text("Just browse: no spot. Pack a bag, look through other people's binders, and buy or trade. Nothing of yours is for sale.")
        }
    }

    /// The flea market on a weekend morning, and the table for tomorrow on Friday and Saturday (Model/FleaMarket.swift).
    @ViewBuilder private var fleaRows: some View {
        if store.fleaToday {
            let table = store.fleaBlock(table: true)
            let walk = store.fleaBlock(table: false)
            Button { fleaChoice = true } label: {
                ChevronRow(icon: "tent", title: store.fleaTodayTitle,
                           detail: (walk ?? "\(GameStore.clock(Balance.fleaOpen)) – \(GameStore.clock(Balance.fleaClose))\(store.driveTag(to: .fleaMarket)) ·\u{00A0}\(store.fleaTableBooked(day: store.day) ? "your table is booked" : "walk in \(money(Balance.fleaParking))")") + " ·\u{00A0}\(Crowd.fleaMarket.short)",
                           accent: table == nil || walk == nil)
            }
            .buttonStyle(RowPressStyle())
            .disabled(table != nil && walk != nil)
            .confirmationDialog("Flea market", isPresented: $fleaChoice, titleVisibility: .visible) {
                if store.fleaBlock(table: true) == nil {
                    Button(store.fleaTableBooked(day: store.day) ? "Sell at your table" : "Rent a table at the gate ·\u{00A0}\(money(Balance.fleaTableFee))") { goToFlea(table: true) }
                }
                if store.fleaBlock(table: false) == nil {
                    Button("Walk in and browse ·\u{00A0}\(money(Balance.fleaParking)) parking") { goToFlea(table: false) }
                }
                Button("Cancel") {}
            } message: {
                Text(store.fleaBlock(table: true).map { "Table: \($0)." } ?? "Many casual buyers and kids with small budgets. Some sellers clear out old cards and bulk.")
            }
        }
        if store.isFleaDay(store.day + 1), !store.fleaTableBooked(day: store.day + 1) {
            Button { store.bookFleaTable() } label: {
                ChevronRow(icon: "tent", title: "Book a flea market table for tomorrow",
                           detail: store.fleaBookBlock ?? "\(money(Balance.fleaTableFee)) ·\u{00A0}the gate tables go fast at 7 AM",
                           accent: store.fleaBookBlock == nil)
            }
            .buttonStyle(RowPressStyle())
            .disabled(store.fleaBookBlock != nil)
        }
    }

    private func goToFlea(table: Bool) {
        fleaChoice = false
        if let session = store.startFleaMarket(table: table) { nav.encounter = EncounterSession(session: session) }
    }

    private func goToMeet(_ kind: MeetKind, browse: Bool) {
        meetChoice = nil
        if let session = store.startMeet(kind, browse: browse) { nav.encounter = EncounterSession(session: session) }
    }

    private func endDayBar(_ inbox: InboxSummary) -> some View {
        let block = store.endDayBlock
        let waiting = inbox.mustAnswer
        return VStack(spacing: 4) {
            // The owner's shift at the store comes first (Model/StoreShift.swift).
            if let block { Text(block).font(.caption).foregroundStyle(Theme.orange) }
            HStack(spacing: 8) {
                // Items that need an answer before the day ends. The count opens the Inbox. It never blocks End Day.
                if waiting > 0 {
                    ZoomLink(to: .inbox) {
                        Label(inbox.endDayChip ?? "", systemImage: "tray.full").lineLimit(1).fixedSize()
                    }
                    .buttonStyle(PillStyle())
                    .tint(Theme.orange)
                    .accessibilityIdentifier("endDayWaiting")
                }
                Button(action: startNight) {
                    Text("End Day \(store.day + 1)")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .primaryButton()
                .controlSize(.large)
                .disabled(block != nil || night != nil)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .pinnedFooter()
    }
}

/// Hours as "2h", "1h 30m", or "30m". Under an hour, the hours part does not show.
func formatHours(_ h: Double) -> String {
    let m = Int((h * 60).rounded())
    if m < 60 { return "\(m)m" }
    return m % 60 == 0 ? "\(m / 60)h" : "\(m / 60)h \(m % 60)m"
}

/// The night between two days: darker than the hub, never brighter. The clock and the day roll to the morning.
private struct NightCurtain: View {
    let night: HubView.Night

    var body: some View {
        ZStack {
            Color(red: 0.01, green: 0.02, blue: 0.05).ignoresSafeArea()
            VStack(spacing: 12) {
                Image(systemName: night.morning ? "sunrise.fill" : "moon.stars.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(night.morning ? Theme.orange.opacity(0.8) : Theme.cyan.opacity(0.7))
                    .contentTransition(.symbolEffect(.replace))
                Text(night.clock)
                    .font(.system(size: 40, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Theme.text)
                    .contentTransition(.numericText())
                Text("Day \(night.day)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Theme.muted)
                    .contentTransition(.numericText())
            }
        }
        // The curtain takes every tap while it shows.
        .contentShape(Rectangle())
    }
}

/// One pulse of an orange edge: it shows, grows a little, and fades. A round above 0 starts it, also when the view
/// first shows. With Reduce Motion it does not pulse.
private struct AlertPulse: ViewModifier {
    let round: Int
    @State private var on = false

    func body(content: Content) -> some View {
        content
            .overlay(Rectangle().stroke(Theme.orange, lineWidth: 2).opacity(on ? 0.9 : 0).scaleEffect(on ? 1 : 1.04))
            .onChange(of: round, initial: true) { _, now in
                guard now > 0, !Anim.reduced else { return }
                on = true
                withAnimation(.easeOut(duration: 1.0).delay(0.25)) { on = false }
            }
    }
}

struct Banner: View {
    let text: String
    let color: Color
    var icon = "exclamationmark.circle.fill"
    /// Each change bounces the icon once.
    var bounce = 0

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .symbolEffect(.bounce, value: bounce)
            Text(text).font(.subheadline).multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .foregroundStyle(color)
        .padding(12)
        .background(color.opacity(0.12))
        .overlay(Rectangle().stroke(color.opacity(0.5)))
    }
}

/// The change in net worth on each of the last 7 End Days, as bars (docs/68). A loss is orange.
struct HubWeekBox: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let changes = store.weekWorthChanges
        let known = changes.compactMap { $0 }
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("THE LAST 7 DAYS").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                Spacer()
                if !known.isEmpty {
                    let total = known.reduce(0, +)
                    Text(signedMoney(total)).font(.caption.monospaced()).foregroundStyle(total >= 0 ? Theme.green : Theme.orange)
                }
            }
            DailyBars(values: changes.map { $0 ?? 0 }, id: "hubWeek")
                .frame(height: 48)
            Text(known.isEmpty ? "The bars fill in after each End Day: the change in net worth that day."
                               : "Each bar is the change in net worth that day. Orange is a loss.")
                .font(.caption2).foregroundStyle(Theme.muted)
        }
        .padding(12)
        .background(Theme.surface)
        .framed()
        .accessibilityElement(children: .combine)
    }
}

/// What the player owes, the next bill, the sales today, and the way to the Finances screen (docs/68).
struct HubMoneyRows: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let owed = store.owedTotal
        let next = store.nextBill()
        VStack(spacing: 6) {
            if owed >= 0.01 { row("You owe", money(owed), color: Theme.orange) }
            if let next {
                let when = next.dueIn.map { $0 == 0 ? "today" : $0 == 1 ? "tomorrow" : "in \($0) days" } ?? "now"
                row("Next bill ·\u{00A0}\(next.title.lowercased()) \(when)", money(next.amount), color: next.urgent ? Theme.orange : Theme.text)
            }
            row("Sales today", money(store.data.dayTally.sales), color: Theme.text)
            ZoomLink(to: .wallet) {
                HStack {
                    Text("All finances").font(.subheadline)
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption)
                }
                .foregroundStyle(Theme.cyan)
                .tapTarget()
            }
            .buttonStyle(RowPressStyle())
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 2)
        .background(Theme.surface)
        .framed()
    }

    private func row(_ title: String, _ value: String, color: Color) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.subheadline).foregroundStyle(Theme.text).lineLimit(2)
            Spacer()
            Text(value).font(.subheadline.monospaced()).foregroundStyle(color)
        }
    }
}

struct Tile: View {
    @Environment(\.dynamicTypeSize) private var size
    let label: String
    let value: String
    let detail: String
    /// Three tiles in a row: a smaller value and less padding.
    var compact = false
    /// A full-width tile with a large value: the net worth on the hub (docs/68).
    var hero = false
    let action: (() -> Void)?

    var body: some View {
        ZoomButton(action: {
            Haptics.press()
            action?()
        }) {
            VStack(alignment: .leading, spacing: 4) {
                Text(label.uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .kerning(0.8)
                    .foregroundStyle(Theme.muted)
                Text(value)
                    .font(.system(size: hero ? 28 : compact ? 15 : 18, weight: .semibold).value(value))
                    .foregroundStyle(action == nil ? Theme.muted : Theme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(compact ? 0.55 : 0.7)
                    // A new amount rolls to its digits.
                    .contentTransition(.numericText())
                    .animation(Anim.of(.snappy(duration: 0.4)), value: value)
                Text(detail).font(.caption2).foregroundStyle(Theme.muted).lineLimit(size.isAccessibilitySize ? 2 : 1).minimumScaleFactor(compact ? 0.8 : 1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(compact ? 9 : 12)
            .background(Theme.surface)
            .framed()
        }
        .buttonStyle(PressScaleStyle())
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .disabled(action == nil)
    }
}

struct DayReportView: View {
    @Environment(GameStore.self) var store
    @Environment(\.dismiss) private var dismiss
    let report: DayReport
    /// The lines come in one at a time.
    @State private var appeared = false
    /// The slabs that the player revealed in the strip.
    @State private var revealed: Set<UUID> = []

    /// The grade lines wait until every slab is revealed, so the text does not tell a grade first.
    /// Each line keeps its place in the whole report as its ID, because two lines can have the same text.
    private var shownLines: [(offset: Int, element: String)] {
        let allRevealed = report.slabs.allSatisfy { revealed.contains($0.id) }
        return report.lines.enumerated().filter { allRevealed || !report.revealLines.contains($0.element) }
    }

    var body: some View {
        let late = store.data.lateHours
        VStack(alignment: .leading, spacing: 14) {
            Text("Good morning. Day \(report.day + 1)").font(.title2.bold())
            if late > 0 {
                // The late-night choice (docs/16-time-and-day.md, Late nights).
                LateNightChoice(lateHours: late,
                                message: "Start at 7 AM \(GameStore.tiredPenalty(lateHours: late) >= Balance.exhaustedLabelFrom ? "exhausted" : "tired"): haggling and your eye are \(Int((GameStore.tiredPenalty(lateHours: late) * 100).rounded()))% worse today."
                                    + (store.sleepInWarning.map { " " + $0 } ?? ""))
            }
            if !report.milestones.isEmpty { MilestoneStrip(milestones: report.milestones) }
            if !report.slabs.isEmpty { SlabReturnStrip(slabs: report.slabs, revealed: $revealed) }
            if report.lines.isEmpty {
                Text("Nothing happened overnight.").foregroundStyle(Theme.muted)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(shownLines, id: \.offset) { index, line in
                        HStack(alignment: .top, spacing: 8) {
                            Circle().fill(Theme.cyan).frame(width: 6, height: 6).padding(.top, 7)
                            Text(line).font(.subheadline)
                        }
                        .opacity(appeared ? 1 : 0)
                        .offset(x: appeared ? 0 : -10)
                        .animation(Anim.of(.easeOut(duration: 0.3).delay(0.15 + Anim.stagger(index, step: 0.06))), value: appeared)
                    }
                }
            }
            Button { dismiss() } label: {
                Text(late > 0 ? "Choose first" : "Start the day").frame(maxWidth: .infinity)
            }
            .primaryButton()
            .controlSize(.large)
            .disabled(late > 0)
        }
        .padding(20)
        .background(Theme.surface.ignoresSafeArea())
        .interactiveDismissDisabled(late > 0)
        .onAppear { appeared = true }
    }
}

struct GameOverView: View {
    @Environment(GameStore.self) var store

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("Game over").font(.largeTitle.bold())
            Text(store.data.gameOver ?? "").multilineTextAlignment(.center).foregroundStyle(Theme.muted)
            DetailBox(title: "Your run") {
                HStack(spacing: 0) {
                    StatCell(label: "Days", value: "\(store.day + 1)")
                    StatCell(label: "Inventory", value: money(store.seenMarketValue))
                    StatCell(label: "PC", value: money(store.seenCollectionValue))
                }
            }
            Spacer()
            Button { store.startRun() } label: {
                Text("Start a new run").frame(maxWidth: .infinity)
            }
            .primaryButton()
            .controlSize(.large)
        }
        .padding(24)
        .background(Theme.background.ignoresSafeArea())
    }
}
