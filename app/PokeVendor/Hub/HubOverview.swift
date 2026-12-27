import SwiftUI

// The overview parts of the hub (docs/08-ui-direction.md): the Yesterday line, the quick tiles, the week strip, the
// In progress chips, the next goal, and the market pulse. Each part reads its numbers once per body.

/// What today is for, and what tomorrow has (Model/Rhythm.swift).
struct DayPurposeLine: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let line = store.dayHeaderLine
        ZoomLink(to: .calendar) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(line.name): \(line.today)").font(.subheadline.weight(.medium)).foregroundStyle(Theme.text)
                Text("Tomorrow: \(line.tomorrow)").font(.caption).foregroundStyle(Theme.muted)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
    }
}

/// The money from yesterday's sales and the change in net worth. A tap opens the morning report again.
struct YesterdayLine: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        if let saved = store.data.lastReport {
            Button { store.reopenLastReport() } label: {
                HStack(spacing: 6) {
                    Image(systemName: "sunrise").foregroundStyle(Theme.cyan)
                    Text("Yesterday").foregroundStyle(Theme.muted)
                    Text(saved.sales > 0 ? "\(money(saved.sales)) in sales" : "No sales")
                    if let change = saved.worthChange {
                        Text("·").foregroundStyle(Theme.muted)
                        Text("net worth \(signedMoney(change))")
                            .foregroundStyle(change >= 0 ? Theme.green : Theme.orange)
                    }
                    Spacer()
                    Text("Report").foregroundStyle(Theme.cyan)
                    Image(systemName: "chevron.right").foregroundStyle(Theme.cyan)
                }
                .font(.caption.monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

/// Where the player is, today's traffic, and the gas price. Away from home, a button drives home
/// (docs/proposals/travel.md).
struct LocationLine: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let here = store.location
        // The line says how the player travels now (docs/61-getting-around.md).
        let traffic = "Traffic \(store.trafficWord(day: store.day)) ·\u{00A0}" + store.travelStatus()
        VStack(alignment: .leading, spacing: 2) {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: here == .home ? "house" : "mappin.and.ellipse").foregroundStyle(Theme.cyan)
            Text(here == .home ? "Home" : "At \(store.placeName(here))").lineLimit(2)
            Text("·").foregroundStyle(Theme.muted)
            Text(traffic).foregroundStyle(Theme.muted).lineLimit(2)
            Spacer()
            // A visit or a store has its own way home.
            if here != .home, store.activeEvent == nil, store.data.activeStoreRun == nil {
                let d = store.drive(from: here, to: .home, hour: store.data.hour, knowsEvents: store.hasUpgrade(.routePlanner))
                Button("Go home ·\u{00A0}\(formatHours(d.hours))") { store.travel(to: .home) }
                    .buttonStyle(PillStyle())
                    .disabled(store.departureBlock(to: .home) != nil)
            }
        }
        Label(store.forecastLine, systemImage: store.weatherToday.icon)
            .foregroundStyle(Theme.muted)
            .accessibilityIdentifier("forecast")
        }
        .font(.caption.monospacedDigit())
        .minimumScaleFactor(0.8)
    }
}

/// The quick tiles in a grid of 4 columns that wraps, so every unlocked tile shows with no sideways scroll
/// (docs/69-ui-audit.md, problem 2). The daily tiles come first: Inbox, Go, Store, Buy, and Bills. A screen that
/// another link on the hub opens has no tile: the PC tile opens Inventory, the week strip opens the calendar, and the
/// Progress box opens Goals and Market. Goals and Market get a tile only when the Progress box has no row for them.
struct QuickTiles: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    /// The Inbox counts. The hub reads them one time for each body and passes them down.
    let inbox: InboxSummary
    let showBills: () -> Void
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let hasStore = store.cardStore != nil
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: size.isAccessibilitySize ? 2 : 4), spacing: 8) {
            // The daily tiles.
            tile("Inbox", "tray", to: .inbox, attention: inbox.mustAnswer > 0, badge: inbox.tileBadge.count,
                 badgeLabel: inbox.tileBadge.muted ? "in the Inbox" : "must answer", badgeMuted: inbox.tileBadge.muted)
            tile("Go", "car", to: .go)
            if hasStore { tile("Store", "storefront", to: .cardStore, badge: inbox.store) }
            tile("Buy", "cart", to: .buy)
            ActionTile(title: "Bills", icon: "doc.text", minHeight: store.data.machines.isEmpty || store.data.rentals.isEmpty ? 78 : 64, action: showBills).frame(height: size.isAccessibilitySize ? 120 : nil)
            // The rest. A player with no store sees the Store tile here: it opens the lease.
            if !hasStore { tile("Store", "storefront", to: .cardStore) }
            if store.hubMover == nil {
                tile("Market", "chart.line.uptrend.xyaxis", to: .market)
            }
            tile("Auctions", "hammer", to: .auctions)
            if !store.data.ripShip.orders.isEmpty {
                tile("Ship queue", "shippingbox.and.arrow.backward", to: .shipQueue, attention: !store.ordersToShip.isEmpty)
            }
            upgradesTile
            // The first machine and the first rented space show as tiles with a line that says what they are.
            if store.data.machines.isEmpty {
                tile("Vending", "cabinet", to: .vending, caption: "Vend packs")
            } else {
                // A placed machine that is empty or jammed needs a visit.
                let waiting = store.data.machines.contains { $0.host != nil && ($0.stock.isEmpty || $0.jammed) }
                tile("Vending", "cabinet", to: .vending, attention: waiting)
            }
            if store.data.rentals.isEmpty {
                tile("Rented", "square.grid.2x2", to: .rentals, caption: "Rent a table")
            } else {
                tile("Rented", "square.grid.2x2", to: .rentals)
            }
            if store.closestGoal == nil {
                tile("Goals", "flag.checkered", to: .goals)
            }
            tile("Activity", "list.bullet.rectangle", to: .activity)
            // After the shift, the work row leaves Today, so the job screen opens from here.
            if store.workRowResolved, store.job != nil || !hasStore { tile("Job", "briefcase", to: .job) }
        }
    }

    /// The Upgrades tile. Its badge counts the upgrades that became affordable since the player last opened the Upgrades screen.
    private var upgradesTile: some View {
        tile("Upgrades", "wrench.and.screwdriver", to: .upgrades, badge: store.upgradesNew, badgeLabel: "new to buy")
    }

    /// A quick tile that opens its page with a zoom out of the tile.
    private func tile(_ title: String, _ icon: String, to route: AppRoute, attention: Bool = false, badge: Int = 0,
                      caption: String? = nil, badgeLabel: String = "waiting", badgeMuted: Bool = false) -> some View {
        // Every tile is as tall as the tiles with a caption, so the rows stay even.
        let tall = store.data.machines.isEmpty || store.data.rentals.isEmpty
        return ActionTile(title: title, icon: icon, attention: attention, caption: caption, minHeight: tall ? 78 : 64) { nav.zoom(to: route) }
            .frame(height: size.isAccessibilitySize ? 120 : nil)
            .overlay(alignment: .topTrailing) {
                if badge > 0 {
                    Text("\(badge)")
                        .font(.caption2.bold().monospacedDigit())
                        .foregroundStyle(badgeMuted ? Theme.text : .black)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(badgeMuted ? Theme.line : Theme.orange, in: Capsule())
                        .padding(4)
                        .accessibilityLabel("\(badge) \(badgeLabel)")
                }
            }
    }
}

/// The next 7 days, one icon for each kind of entry. A tap opens the calendar.
struct WeekStrip: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav

    var body: some View {
        let today = store.day
        let scan = store.calendarScan()
        let shopName = store.cardStore?.name
        ZoomLink(to: .calendar) {
            HStack(spacing: 4) {
                ForEach(today..<(today + 7), id: \.self) { day in
                    // The job and the store's open hours repeat every week, so they do not show here.
                    let entries = store.calendarEntries(day: day, scan: scan).filter { e in
                        e.kind != .work && !(e.kind == .store && e.title == shopName)
                    }
                    let icons = Array(NSOrderedSet(array: entries.map(\.icon)).array.compactMap { $0 as? String }.prefix(3))
                    VStack(spacing: 4) {
                        Text(String(GameStore.weekdays[day % 7].prefix(3))).font(.caption2.weight(.semibold))
                            .foregroundStyle(day == today ? Theme.cyan : Theme.muted)
                        Text(GameCalendar.date(day).shortText).font(.system(size: 9).monospaced()).foregroundStyle(Theme.muted)
                            .lineLimit(1).minimumScaleFactor(0.7)
                        VStack(spacing: 3) {
                            ForEach(icons, id: \.self) { Image(systemName: $0).font(.caption2).foregroundStyle(Theme.cyan) }
                            if icons.isEmpty { Text("·").font(.caption2).foregroundStyle(Theme.muted) }
                        }
                        .frame(height: 44, alignment: .top)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(day == today ? Theme.cyan.opacity(0.08) : Theme.surface)
                    .overlay(Rectangle().stroke(day == today ? Theme.cyan.opacity(0.5) : Theme.line))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("The next 7 days. Opens the calendar.")
    }
}

/// The items that are not in hand and not sold, as chips. Each chip opens its items.
struct InProgressBox: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav

    var body: some View {
        let p = store.hubPipeline
        if !p.isEmpty {
            DetailBox(title: "In progress") {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    chip("Listed", "tag", p.listed) { open(p.listed) }
                    chip("At grading", "seal", p.grading) { open(p.grading) }
                    chip("On the way", "box.truck", p.coming) { open(p.coming) }
                    chip("Consigned", "building.columns", p.consigned) { open(p.consigned) }
                    chip("In vending", "cabinet", p.vending) { nav.path.append(.vending) }
                }
            }
        }
    }

    private func open(_ group: HubPipeline.Group) {
        nav.path.append(.inventoryFiltered(group.best.tab, group.best.filter))
    }

    @ViewBuilder
    private func chip(_ title: String, _ icon: String, _ group: HubPipeline.Group, action: @escaping () -> Void) -> some View {
        if group.count > 0 {
            ZoomButton(action: action) {
                HStack(spacing: 8) {
                    Image(systemName: icon).foregroundStyle(Theme.cyan)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(title) ·\u{00A0}\(group.count)").font(.caption.weight(.semibold)).foregroundStyle(Theme.text)
                        Text(money(group.value)).font(.caption2.monospaced()).foregroundStyle(Theme.muted)
                    }
                    Spacer(minLength: 0)
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.surface)
                .overlay(Rectangle().stroke(Theme.line))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

/// The goal closest to done, with a bar, and the biggest mover in the player's cards.
struct ProgressBox: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav

    var body: some View {
        let goal = store.closestGoal
        let mover = store.hubMover
        if goal != nil || mover != nil || !store.openChapters.isEmpty {
            VStack(spacing: 8) {
                if let goal {
                    let progress = store.seenGoalProgress(goal.route)
                    let share = min(1, max(0, progress / max(goal.target, 1)))
                    ZoomLink(to: .goals) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Image(systemName: "flag.checkered").foregroundStyle(Theme.cyan)
                                Text("Next goal: \(goal.title)").font(.caption.weight(.semibold)).foregroundStyle(Theme.text).lineLimit(1)
                                Spacer()
                                Text("\(Int(share * 100))%").font(.caption.monospaced()).foregroundStyle(Theme.muted)
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                            }
                            ProgressView(value: share).tint(Theme.cyan)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                ChapterRows()
                if let mover {
                    ZoomLink(to: .market) {
                        HStack {
                            Image(systemName: mover.change >= 0 ? "arrow.up.right" : "arrow.down.right")
                                .foregroundStyle(mover.change >= 0 ? Theme.green : Theme.orange)
                            Text(mover.name).font(.caption.weight(.semibold)).foregroundStyle(Theme.text).lineLimit(1)
                            Spacer()
                            Text("\(money(mover.value)) ·\u{00A0}\(mover.change >= 0 ? "+" : "−")\(Int((abs(mover.change) * 100).rounded()))% in 4 weeks")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(mover.change >= 0 ? Theme.green : Theme.orange)
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
            .background(Theme.surface)
            .overlay(Rectangle().stroke(Theme.line))
        }
    }
}
