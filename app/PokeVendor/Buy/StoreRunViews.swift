import SwiftUI

/// One row in a list of stores to drive to: the store, its rules and vendor tags, and the drive from here now.
struct StoreTripRow: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let shop: LocalStore
    /// The hour the player leaves.
    let leaveHour: Double
    /// The place the player leaves from.
    let from: Place
    let go: () -> Void

    var body: some View {
        let here = from == .store(shop)
        let d = store.drive(from: from, to: .store(shop), hour: leaveHour, knowsEvents: store.hasUpgrade(.routePlanner))
        let arrive = leaveHour + d.hours
        // The player at this store (after a camp, or after they left it) goes in again, with no drive.
        let block = here ? nil : store.departureBlock(to: .store(shop), leaving: leaveHour)
        HStack(spacing: 10) {
            ZoomButton(action: go) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(shop.rawValue).font(.subheadline.weight(.medium))
                        Text(store.storeDetail(shop)).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        ForEach(store.storeTags(shop, arrive: arrive), id: \.text) { tag in
                            Text(tag.text).font(.caption.monospacedDigit()).foregroundStyle(tag.color)
                        }
                        if let e = d.event {
                            Text("\(e.title): +\(Int(e.delay))m").font(.caption).foregroundStyle(Theme.orange)
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(here ? "You are here" : block ?? "\(formatHours(d.hours)) ·\u{00A0}\(money(d.cost))").font(.caption.monospacedDigit())
                            .foregroundStyle(block == nil ? Theme.cyan : Theme.muted)
                        if block == nil, !here {
                            Text("arrive \(GameStore.clock(arrive))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(block != nil)
            // Every row ends with the same kind of button: Shop for a game shop, Go for any other store.
            if shop.isGameShop {
                ZoomLink(to: .shop(shop)) { Text("Shop") }
                    .buttonStyle(PillStyle())
            } else {
                if shop.isClub, !store.isClubMember {
                    Button(store.data.retail.clubUntil == nil ? "Join" : "Renew") { store.joinClub() }
                        .buttonStyle(PillStyle())
                        .disabled(!store.canAfford(Balance.clubFee))
                }
                ZoomButton(action: go) { Text("Go") }
                    .buttonStyle(PillStyle(prominent: true))
                    .disabled(block != nil)
            }
        }
        .padding(12)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }
}

/// The player's own store as a destination: drive there, then open its screen.
struct OwnStoreTripRow: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let leaveHour: Double
    let from: Place
    let failed: (String) -> Void

    var body: some View {
        let here = from == .ownStore
        let d = store.drive(from: from, to: .ownStore, hour: leaveHour, knowsEvents: store.hasUpgrade(.routePlanner))
        let block = here ? nil : store.departureBlock(to: .ownStore, leaving: leaveHour)
        ZoomButton(action: {
            if store.inStore, !here {
                // In a store, the trip leaves it first.
                store.endStoreTrip(to: .ownStore)
                nav.path.append(.cardStore)
            } else if store.goToOwnStore() {
                nav.path.append(.cardStore)
            } else {
                failed(block ?? "You cannot go now.")
            }
        }) {
            HStack(spacing: 10) {
                Image(systemName: "storefront").foregroundStyle(Theme.cyan)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.data.cardStore?.name ?? "Your store").font(.subheadline.weight(.medium))
                    Text("Your store ·\u{00A0}\(store.data.cardStore?.location.name ?? "")").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(here ? "You are here" : block ?? "\(formatHours(d.hours)) ·\u{00A0}\(money(d.cost))").font(.caption.monospacedDigit())
                        .foregroundStyle(block == nil ? Theme.cyan : Theme.muted)
                    if block == nil, !here {
                        Text("arrive \(GameStore.clock(leaveHour + d.hours))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                }
            }
            .padding(12)
            .background(Theme.surface)
            .framed()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(block != nil)
    }
}

/// The local list: go to a store (docs/proposals/travel.md). The nearest store comes first.
struct StoreTripPicker: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @State private var message: String?
    /// The traffic line on top. Go has its own (Hub/GoView.swift).
    var header = true

    var body: some View {
        let here = store.location
        // In a store, the player leaves after the visit time there.
        let onRun = store.inStore
        let hour = onRun ? min(Balance.lateNightLimit, store.data.hour + store.currentVisitMinutes / 60) : store.data.hour
        let shops = LocalStore.allCases.sorted {
            store.drive(from: here, to: .store($0), hour: hour, knowsEvents: false).minutes
                < store.drive(from: here, to: .store($1), hour: hour, knowsEvents: false).minutes
        }
        VStack(spacing: 12) {
            if header {
                Text(store.trafficLine)
                    .font(.caption).foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if store.data.cardStore != nil { OwnStoreTripRow(leaveHour: hour, from: here) { message = $0 } }
            VStack(spacing: 0) {
                ForEach(shops, id: \.self) { s in
                    StoreTripRow(shop: s, leaveHour: hour, from: here) {
                        if onRun {
                            if store.continueStoreTrip(to: s) {
                                message = nil
                                nav.storeRun = StoreRunSession()
                            } else {
                                message = store.departureBlock(to: .store(s), leaving: hour) ?? "You cannot go there now."
                            }
                        } else if store.startStoreTrip(to: s) {
                            message = nil
                            nav.storeRun = StoreRunSession()
                        } else {
                            message = store.departureBlock(to: .store(s)) ?? "You cannot go now."
                        }
                    }
                }
            }
            .background(Theme.surface)
            .framed()
            if let message { Banner(text: message, color: Theme.orange) }
            Text("Tap a store to go there. When you leave, you pick the next place. A visit takes longer when you buy more, and the checkout line is longer in busy hours and after a restock.")
                .font(.caption2).foregroundStyle(Theme.muted)
        }
    }
}

@MainActor
extension GameStore {
    /// The tag for the items that someone saves for the player: "Saving Charizard ex for you · until Dec 18", or
    /// "Saving 3 items for you". Nil when nothing waits.
    func savedForYouTag(_ items: [SavedItem]) -> String? {
        guard let first = items.first else { return nil }
        let what = items.count == 1 ? first.name : "\(items.count) items"
        let last = items.filter { $0.keep != true }.map(\.untilDay).min()
        return "Saving \(what) for you" + (last.map { " ·\u{00A0}until \(GameCalendar.date($0).text)" } ?? "")
    }

    /// The detail line of a store in a trip list.
    func storeDetail(_ s: LocalStore) -> String {
        if s.isGameShop { return "Game shop ·\u{00A0}near market ·\u{00A0}\(standing(s).rawValue) ·\u{00A0}credit \(money(shop(s).credit))" }
        if s.isHunt { return "\(s.huntKind) ·\u{00A0}\(s.huntPricing)" + (huntNote(s).map { " ·\u{00A0}\($0)" } ?? "") }
        if s.isClub {
            return isClubMember ? "Member until \(GameCalendar.date(data.retail.clubUntil ?? day).text)"
                                : "Members only ·\u{00A0}\(money(Balance.clubFee)) a year"
        }
        return "Big store ·\u{00A0}MSRP ·\u{00A0}\(limitText(s))" + (s == .gamestop ? " ·\u{00A0}hot items over MSRP" : "")
    }

    /// The tags of a store in a trip list: strictness, a ban, the vendor day, and the vendor today against the arrival.
    func storeTags(_ s: LocalStore, arrive: Double) -> [(text: String, color: Color)] {
        // Something the shop saves for the player shows first, at any store (AJ, 2026-12-15).
        let savedTag = savedForYouTag(savedAtShop(s)).map { [(text: $0, color: Theme.green)] } ?? []
        guard s.isChain else {
            return savedTag + (sealedWantText(s).map { [(text: $0, color: Theme.cyan)] } ?? [])
        }
        var out: [(text: String, color: Color)] = savedTag
        let level = strictness(s)
        if level.level > 0 { out.append(("Strict ·\u{00A0}level \(level.level)", Theme.orange)) }
        if isBanned(s) {
            out.append(("Refused until \(GameCalendar.date(data.retail.bannedUntil[s.rawValue] ?? day).text)", Theme.orange))
        }
        if level.level >= 4 { out.append(("Card sales stopped", Theme.orange)) }
        let slot = vendorSlot(s)
        if vendorKnown(s), slot.weekday == weekday {
            if arrive >= slot.hour {
                out.append(("Vendor came ~\(GameStore.clock(slot.hour)) ·\u{00A0}you arrive after it", Theme.cyan))
            } else {
                let gap = vendorWaitGap(s, arrival: arrive)
                out.append(("Vendor comes ~\(GameStore.clock(slot.hour)) ·\u{00A0}you arrive before it" + (gap.map { " ·\u{00A0}wait \(formatHours($0))" } ?? ""), Theme.orange))
            }
        } else if let w = data.retail.seenSlot[s.rawValue] {
            out.append(("Vendor day: \(GameStore.weekdays[w]) (you saw it)", Theme.cyan))
        }
        if alertedStores.contains(s), slot.weekday == (weekday + 1) % 7 {
            out.append(("Vendor stock tomorrow ~\(GameStore.clock(slot.hour))", Theme.cyan))
        }
        return out
    }
}

/// One store visit: the shelf, then buy, sell, or leave. Leaving closes it, and Go shows every place from here.
struct StoreRunView: View {
    @Environment(GameStore.self) private var store
    let onClose: () -> Void
    @State private var useCredit = false
    @State private var spent = 0.0
    @State private var bought: [String] = []
    /// Someone who came up to the player at this stop (docs/28-messages-and-encounters.md).
    @State private var encounter: ShopEncounter?
    @State private var encounterResult: String?
    /// The rip of a product that the shop opened for the player (integration 4.1). It opens at once after the buy.
    @State private var rip: RipSession?
    @State private var side = VisitSide.buy

    private enum VisitSide: String, CaseIterable { case buy = "Buy", sell = "Sell" }

    /// The run lives in the save (docs/40-resume-events.md). The view reads its stops and its stop from there.
    private var run: StoreRunState? { store.data.activeStoreRun }
    private var stops: [LocalStore] { run?.stops ?? [] }
    private var index: Int { run?.index ?? 0 }

    var body: some View {
        NavigationStack {
            Group {
                if index < stops.count {
                    stopView(stops[index])
                } else {
                    // The visit is over: the cover closes, and the hub opens Go from here.
                    Color.clear.onAppear { onClose() }
                }
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(index < stops.count ? stops[index].rawValue : "")
            .navigationBarTitleDisplayMode(.inline)
        }
        .fullScreenCover(item: $rip) { session in
            RipView(session: session, store: store) { rip = nil }
        }
        .onAppear {
            // A run from the save picks up where it stopped (docs/40-resume-events.md).
            spent = run?.spent ?? 0
            bought = run?.bought ?? []
            rollEncounter()
        }
        .onChange(of: index) { _, _ in
            useCredit = false
            side = .buy
            rollEncounter()
        }
        .onChange(of: spent) { _, now in store.updateStoreRun { $0.spent = now } }
        .onChange(of: bought) { _, now in store.updateStoreRun { $0.bought = now } }
    }

    private func stopView(_ s: LocalStore) -> some View {
        let shelf = store.shelf(at: s, hour: store.data.hour)
        let rule = store.limitRule(s)
        // A chain only sells to the player, so it has no Sell tab.
        let buying = !s.buysSealed || side == .buy
        return ScrollView {
            VStack(spacing: 14) {
                HStack {
                    if s.isGameShop {
                        Text("\(store.standing(s).rawValue) ·\u{00A0}\(store.shop(s).points) pts ·\u{00A0}credit \(money(store.shop(s).credit))")
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Text(store.payWithCard ? "Cash + card \(money(store.spendable))" : "Cash \(money(store.cash))")
                }
                .font(.caption.monospacedDigit())
                if let encounter, encounter.shop == s {
                    ShopEncounterBox(encounter: encounter, result: $encounterResult) { self.encounter = nil }
                } else if let encounterResult {
                    Banner(text: encounterResult, color: Theme.cyan)
                }
                if s.buysSealed {
                    Picker("Buy or sell", selection: $side) {
                        ForEach(VisitSide.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .adaptiveSegmented()
                }
                if s.isHunt && buying {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(s.huntKind) ·\u{00A0}\(s.huntPricing) ·\u{00A0}here since \(GameStore.clock(run?.arrivalHere ?? store.data.hour)) ·\u{00A0}now \(GameStore.clock(store.data.hour))")
                            .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        if let note = store.huntNote(s) { Text(note).font(.caption).foregroundStyle(Theme.cyan) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    HuntBox(shop: s) { item in
                        spent += item.price
                        bought.append(item.name)
                    }
                }
                if s.isChain {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(store.limitText(s)) ·\u{00A0}here since \(GameStore.clock(run?.arrivalHere ?? store.data.hour)) ·\u{00A0}now \(GameStore.clock(store.data.hour))")
                            .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        if let hint = store.heatHint(s) { Text(hint).font(.caption).foregroundStyle(Theme.orange) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if rule.closed {
                        Banner(text: store.isBanned(s) ? "The \(s.rawValue) staff refuse to sell you cards." : "\(s.rawValue) stopped in-store card sales.",
                               color: Theme.orange)
                    } else if s.isClub && !store.isClubMember {
                        HStack {
                            Banner(text: "The club sells to members only.", color: Theme.orange)
                            Button("Join ·\u{00A0}\(money(Balance.clubFee))") { store.joinClub() }
                                .buttonStyle(PillStyle())
                                .disabled(!store.canAfford(Balance.clubFee))
                        }
                    }
                    if let notice = store.retailNotice { Banner(text: notice, color: Theme.orange) }
                    if let gap = store.vendorWaitGap(s, arrival: store.data.hour) {
                        Button("Wait for the vendor ·\u{00A0}\(formatHours(gap))") {
                            _ = store.waitForVendor(s, arrival: store.data.hour)
                        }
                        .buttonStyle(.borderedTap)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                if buying {
                    PayFromPicker()
                    if s.isGameShop {
                        Toggle("Use store credit first", isOn: $useCredit).font(.subheadline)
                        SavedBox(shop: s, useCredit: useCredit)
                        BuyInBox(shop: s, useCredit: useCredit)
                    }
                }
                if buying && !s.isHunt { DetailBox(title: "The shelf") {
                    if shelf.isEmpty {
                        Text(s.isGameShop ? "The shelf is empty. This stop is a bust." : "No card product on the shelf now.")
                            .font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    let groups = SetLibrary.grouped(shelf, by: { $0.product.homeSlug })
                    FoldAllButton(list: "shelf", keys: groups.map { FoldKey.set($0.slug) })
                    ForEach(groups, id: \.slug) { group in
                        SetGroup(slug: group.slug, count: group.items.count, list: "shelf") {
                            ForEach(group.items) { item in
                                let left = store.shelfLeft(item)
                                let allowed = store.limitLeft(item, at: s)
                                HStack(spacing: 10) {
                                    RemoteCardImage(url: item.product.image.flatMap(URL.init(string:)), name: "", upright: false)
                                        .aspectRatio(contentMode: .fit)
                                        .padding(2)
                                        .background(Color.white)
                                        .frame(width: 44, height: 56)
                                        // The front box on the shelf: the copy that the player buys next.
                                        .looksInside(item.product) {
                                            BoxContents.draw(item.product, key: BoxContents.shelfKey(item.id, copy: store.shelfCopy(item)))
                                        }
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 6) {
                                            Text(item.product.name).font(.subheadline).lineLimit(2)
                                            if item.hot { HotTag() }
                                            if item.ripHere { OpenedTag() }
                                        }
                                        Text(shelfCaption(item, left: left, allowed: allowed, game: s.isGameShop))
                                            .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                                        if item.ripHere {
                                            Text("The shop opened this box and sells it at MSRP. You must rip it here. You cannot sell it or keep it closed.")
                                                .font(.caption).foregroundStyle(Theme.orange)
                                        }
                                        if item.batchDay != nil, left == 0 {
                                            Text(store.data.retail.batchBought[item.id]?.emptied == true ? "You took the last one."
                                                 : store.data.retail.visitLines[item.id] ?? "Sold out.")
                                                .font(.caption).foregroundStyle(Theme.orange)
                                        }
                                    }
                                    Spacer()
                                    Button(left == 0 ? "Gone" : money(item.price)) {
                                        store.retailNotice = nil
                                        if store.buyShelf(item, at: s, credit: useCredit && s.isGameShop) {
                                            store.noteTripItem()
                                            spent += item.price
                                            bought.append(item.product.name)
                                            // The buy made the item. Open the rip on it now.
                                            if item.ripHere, let opened = store.data.sealed.last, opened.status == .openedAtShop {
                                                rip = RipSession(items: [opened])
                                            }
                                        }
                                    }
                                    .buttonStyle(PillStyle(prominent: true))
                                    .disabled(left == 0 || allowed == 0)
                                }
                            }
                        }
                    }
                }
                }
                if s.isChain {
                    Text("Hot items: limit 1 at most chains. They sell out within hours, and staff remember who clears them.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                if !buying {
                    SellHereBox(shop: s)
                    if s.isGameShop {
                        ConsignBox(shop: s)
                        RentalBox(spot: .showcase(s), inRun: true)
                    }
                    if s == .antiqueMall { RentalBox(spot: .booth, inRun: true) }
                }
            }
            .padding(16)
        }
        // Leaving ends the visit. The hub then opens Go, with every place from here (Hub/GoView.swift).
        // The button stays on screen, so a long list does not hide it.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button {
                store.retailNotice = nil
                store.leaveStore()
                onClose()
            } label: {
                Text("Leave ·\u{00A0}\(formatHours(store.currentVisitMinutes / 60)) here").frame(maxWidth: .infinity)
            }
            .primaryButton()
            .controlSize(.large)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Theme.surface)
            .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
        }
    }

    private func shelfCaption(_ item: ShelfItem, left: Int, allowed: Int, game: Bool) -> String {
        game ? "\(left) left ·\u{00A0}mkt \(quoteText(Quotes.price(of: item.product), spread: item.product.quoteSpread))"
             : "\(left) left ·\u{00A0}limit \(allowed) ·\u{00A0}mkt \(quoteText(Quotes.price(of: item.product), spread: item.product.quoteSpread))" + flipText(item)
    }

    /// The flip margin on eBay, with the expected value readout.
    private func flipText(_ item: ShelfItem) -> String {
        guard store.hasUpgrade(.evReadout) else { return "" }
        return " ·\u{00A0}flip \(money(store.flipMargin(market: Quotes.price(of: item.product), cost: item.price)))"
    }

    private func rollEncounter() {
        encounterResult = nil
        encounter = index < stops.count ? store.rollShopEncounter(stops[index]) : nil
    }
}

/// The one sell box of a visit. A game shop buys singles, slabs, and sealed product, each on its own tab. A hunting place
/// buys sealed product only, so it has no tabs.
struct SellHereBox: View {
    @Environment(GameStore.self) private var store
    let shop: LocalStore
    /// The tab that the player picked. Nil until the first tap.
    @State private var picked: ItemTab?

    var body: some View {
        let singles = sellable(store.data.raw)
        let slabs = sellable(store.data.slabs)
        let sealed = store.data.sealed.count { $0.status.isSellable && !$0.setAside }
        // The list opens on the first tab that has an item.
        let tab = !shop.isGameShop ? .sealed
            : picked ?? (!singles.isEmpty || !store.movableBulk.isEmpty ? .singles : !slabs.isEmpty ? .slabs : sealed > 0 ? .sealed : .singles)
        DetailBox(title: shop.isGameShop ? "Sell to the shop" : "Sell sealed") {
            if shop.isGameShop {
                Picker("Item type", selection: Binding(get: { tab }, set: { picked = $0 })) {
                    ForEach(ItemTab.allCases, id: \.self) { t in
                        Text("\(t.title) \(t == .singles ? singles.count : t == .slabs ? slabs.count : sealed)").tag(t)
                    }
                }
                .adaptiveSegmented()
            }
            switch tab {
            case .singles:
                buylistNote
                if singles.isEmpty && store.movableBulk.isEmpty { empty("singles") }
                cardList(singles)
                bulkRows
            case .slabs:
                buylistNote
                if slabs.isEmpty { empty("slabs") }
                cardList(slabs)
            case .sealed:
                SellSealedList(shop: shop)
            }
        }
    }

    private func sellable(_ cards: [OwnedCard]) -> [OwnedCard] {
        cards.filter { $0.status.isSellable && !$0.setAside }.sorted(byKey: { store.seenPrice(of: $0) }, by: >)
    }

    private var buylistNote: some View {
        Text("The buylist pays \(Int(store.standing(shop).buylistRate * 100))% of market.").font(.caption).foregroundStyle(Theme.muted)
    }

    private func empty(_ what: String) -> some View {
        Text("You have no \(what) to sell.").font(.subheadline).foregroundStyle(Theme.muted)
    }

    private func cardList(_ cards: [OwnedCard]) -> some View {
        SetSections(items: cards, list: "shop.sell", slug: \.setSlug) { card in
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(card.print.name)\(card.grade.map { " · " + $0.label } ?? "")").font(.subheadline).lineLimit(1)
                    Text("mkt \(quoteText(store.seenPrice(of: card), spread: card.quoteSpread))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    CostLine(card.id, offer: store.buylistPrice(card, at: shop))
                    if let note = card.status.listedNote { Text(note).font(.caption2).foregroundStyle(Theme.orange) }
                }
                Spacer()
                Button("Sell \(money(store.buylistPrice(card, at: shop)))") { if store.sellToShop(card.id, at: shop) { store.noteTripExtra(at: shop) } }
                    .buttonStyle(PillStyle())
            }
        }
    }

    /// Bulk sells for store credit, or for cash with the bulk broker.
    private var bulkRows: some View {
        ForEach(store.movableBulk) { group in
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Bulk ·\u{00A0}\(group.cards.count) cards").font(.subheadline)
                    Text("mkt \(money(group.value))\(store.hasUpgrade(.bulkBroker) ? "" : " · store credit only")").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
                Spacer()
                Button("Credit \(money(store.bulkCredit(group)))") { store.sellBulk(group.id, at: shop); store.noteTripExtra(at: shop) }
                    .buttonStyle(PillStyle())
                if store.hasUpgrade(.bulkBroker) {
                    // The bulk broker pays cash (docs/09-upgrades.md).
                    Button("Cash \(money(store.bulkCash(group)))") { store.sellBulkForCash(group.id) }
                        .buttonStyle(PillStyle())
                        .tint(Theme.green)
                }
            }
        }
    }
}

/// The game shop's own screen: standing, store credit, the display case (docs/08-ui-direction.md).
struct ShopView: View {
    @Environment(GameStore.self) private var store
    let shop: LocalStore
    @State private var useCredit = false

    var body: some View {
        let state = store.shop(shop)
        let level = store.standing(shop)
        ScrollView {
            VStack(spacing: 14) {
                DetailBox(title: "Standing") {
                    HStack(spacing: 0) {
                        StatCell(label: "Level", value: level.rawValue)
                        StatCell(label: "Points", value: "\(state.points) / 100")
                        StatCell(label: "Store credit", value: money(state.credit))
                    }
                    Text("Buylist pays \(Int(level.buylistRate * 100))% of market. Each $50 spent here is +1 point. Holds and consignment open at Regular (30 points).")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
                if let want = store.sealedWantText(shop) { Banner(text: want + ". Sell there on a visit.", color: Theme.cyan) }
                SavedBox(shop: shop, useCredit: useCredit)
                BuyInBox(shop: shop, useCredit: useCredit)
                ConsignBox(shop: shop)
                RentalBox(spot: .showcase(shop))
                ShopTiesBox(shop: shop)
                DetailBox(title: "Shop shelf ·\u{00A0}changes weekly") {
                    Toggle("Use store credit first", isOn: $useCredit).font(.subheadline)
                    PayFromPicker()
                    ForEach(Market.displayCase(shop, day: store.day, discount: store.shopDiscount(shop))) { single in
                        let bought = store.data.weekBought.contains(single.id)
                        let detail = VendorItem(goods: .single(single.print, slug: single.setSlug, condition: single.condition), price: single.price,
                                                market: (single.print.market ?? 0) * single.condition.wear.valueFactor,
                                                fake: single.fake, looksOff: single.looksOff)
                        HStack(spacing: 10) {
                            RemoteCardImage(url: single.print.image.flatMap(URL.init(string:)), name: "")
                                .frame(width: 40, height: 56)
                                .clipShape(RoundedRectangle(cornerRadius: 3))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(single.print.name).font(.subheadline)
                                Text("\(single.print.rarityCode) ·\u{00A0}\(single.print.setName()) ·\u{00A0}mkt \(quoteText(Quotes.price(of: single.print), spread: single.print.quoteSpread()))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                                ConditionLine(condition: single.condition, tool: store.data.centeringTool)
                                if single.looksOff { LooksOffLine(sealed: false) }
                                MasterHitLine(goods: detail.goods)
                            }
                            Spacer()
                            Button(bought ? "Bought" : money(single.price)) {
                                store.buyCaseSingle(single, at: shop, credit: useCredit)
                            }
                            .buttonStyle(PillStyle(prominent: true))
                            .disabled(bought)
                            GoodsChevron(goods: detail.goods)
                        }
                        .goodsDetailTap(item: detail, canAfford: !bought, buy: { store.buyCaseSingle(single, at: shop, credit: useCredit) })
                    }
                }
                DetailBox(title: "League night") {
                    let mine = store.leagueShop(day: store.day) == shop
                    Text("Thursday, \(MeetKind.leagueNight.hoursText). The shops take turns: \(mine ? "this shop hosts this week." : "the other shop hosts this week.")")
                        .font(.subheadline)
                    Text("A small meet with the shop's regulars. Each night is +\(Balance.leagueStandingPoints) standing. Go from the hub on Thursday.")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                    Text("On the Monday and the Friday of the other weeks, this shop has trade-in night and pack night.")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(shop.rawValue)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// What a game shop bought from local sellers this week (Market.buyIns).
struct BuyInBox: View {
    @Environment(GameStore.self) private var store
    let shop: LocalStore
    let useCredit: Bool

    var body: some View {
        let items = Market.buyIns(shop, day: store.day, discount: store.shopDiscount(shop))
        DetailBox(title: "Just came in ·\u{00A0}changes weekly") {
            Text("People sell their collections to the shop. Sometimes it is old and good.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
            SetSections(items: items, list: "shop.buyins", slug: { $0.goods.setSlug }, hits: { store.masterHunt.count($0.map(\.goods)) }) { item in
                let bought = store.data.weekBought.contains(item.id)
                let detail = VendorItem(goods: item.goods, price: item.price, market: item.market, fake: item.fake, looksOff: item.looksOff)
                HStack(alignment: .top, spacing: 10) {
                    GoodsImage(item: detail, contentsKey: item.id)
                        .frame(width: 44, height: 62)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.name).font(.subheadline).lineLimit(2)
                        GoodsDetail(goods: item.goods, tool: store.data.centeringTool)
                        HStack(spacing: 6) {
                            Text("mkt \(quoteText(item.goods.seen(item.market), spread: item.goods.quoteSpread))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                            if item.steal {
                                Text("PRICED TO MOVE")
                                    .font(.system(size: 9, weight: .bold))
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Theme.green.opacity(0.2))
                                    .foregroundStyle(Theme.green)
                            }
                        }
                        if item.looksOff { LooksOffLine(sealed: item.isSealed) }
                    }
                    Spacer()
                    Button(bought ? "Bought" : money(item.price)) {
                        if store.buyBuyIn(item, at: shop, credit: useCredit) { store.noteTripExtra(at: shop) }
                    }
                    .buttonStyle(PillStyle(prominent: true))
                    .disabled(bought)
                    GoodsChevron(goods: item.goods)
                }
                .goodsDetailTap(item: detail, canAfford: !bought,
                                buy: { if store.buyBuyIn(item, at: shop, credit: useCredit) { store.noteTripExtra(at: shop) } })
            }
        }
    }
}

/// Consignment in the shop's display case, at Regular and up (docs/15-selling.md, The local game shop).
struct ConsignBox: View {
    @Environment(GameStore.self) private var store
    let shop: LocalStore
    @State private var sheet = false

    var body: some View {
        let mine = store.consignedCards.filter { if case .consigned(let c) = $0.status { return c.shop == shop }; return false }
        DetailBox(title: "Consignment") {
            if store.canConsign(at: shop) {
                Text("Your cards in the shop's case, at a better price than the buylist. The shop takes \(Int(store.consignCut(at: shop) * 100))%, and a sale is slow.")
                    .font(.caption).foregroundStyle(Theme.muted)
                ForEach(mine) { card in
                    if case .consigned(let c) = card.status {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(card.grade.map { "\(card.print.name) \($0.label)" } ?? card.print.name).font(.subheadline).lineLimit(1)
                                CostLine(card.id, offer: c.price * (1 - c.cut))
                            }
                            Spacer()
                            Text("\(money(c.price)) ·\u{00A0}day \(store.day - c.dayListed + 1) of \(Balance.consignDays)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                            Button("Take back") { store.endConsignment(card.id) }.buttonStyle(PillStyle())
                        }
                    }
                }
                Button("Consign cards") { sheet = true }
                    .buttonStyle(.borderedTap)
            } else if store.cardStore != nil {
                Text("With your own store, the shop consigns for you at \(Balance.shopTieLevel.rawValue) standing (60 points).").font(.caption).foregroundStyle(Theme.muted)
            } else {
                Text("Consignment opens at Regular standing (30 points).").font(.caption).foregroundStyle(Theme.muted)
            }
        }
        .sheet(isPresented: $sheet) { ConsignSheet(shop: shop) }
    }
}

/// What a game shop set aside for the player, at Regular and up (docs/21-relationships-and-reputation.md).
struct SavedBox: View {
    @Environment(GameStore.self) private var store
    let shop: LocalStore
    let useCredit: Bool

    var body: some View {
        let items = store.savedAtShop(shop)
        if !items.isEmpty {
            DetailBox(title: "Saved for you") {
                SetSections(items: items, list: "shop.saved", slug: { $0.goods.setSlug }, hits: { store.masterHunt.count($0.map(\.goods)) }) { item in
                    let detail = VendorItem(goods: item.goods, price: item.price, market: item.market)
                    HStack(alignment: .top, spacing: 10) {
                        GoodsImage(item: detail)
                            .frame(width: 44, height: 62)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.name).font(.subheadline).lineLimit(2)
                            GoodsDetail(goods: item.goods, tool: store.data.centeringTool)
                            Text("mkt \(quoteText(item.goods.seen(item.market), spread: item.goods.quoteSpread)) ·\u{00A0}held until day \(item.untilDay + 1)")
                                .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Button(money(item.price)) { if store.pickUp(item, credit: useCredit) { store.noteTripExtra(at: shop) } }
                            .buttonStyle(PillStyle(prominent: true))
                            .tint(Theme.green)
                        GoodsChevron(goods: item.goods)
                    }
                    .goodsDetailTap(item: detail, canAfford: true,
                                    buy: { if store.pickUp(item, credit: useCredit) { store.noteTripExtra(at: shop) } })
                }
                Text("A hold you do not pick up costs standing.").font(.caption2).foregroundStyle(Theme.muted)
            }
        }
    }
}

/// Someone comes up to the player at a game shop stop. Each choice closes the encounter.
struct ShopEncounterBox: View {
    @Environment(GameStore.self) private var store
    let encounter: ShopEncounter
    @Binding var result: String?
    let close: () -> Void

    var body: some View {
        let e = encounter
        DetailBox(title: "Someone comes up to you") {
            HStack(alignment: .top, spacing: 12) {
                if let url = imageURL {
                    RemoteCardImage(url: url, name: "", upright: !isSealed)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 50, height: 70)
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(e.who).font(.subheadline.weight(.semibold))
                    Text("“\(e.line)”").font(.subheadline.italic())
                    if e.market > 0 {
                        Text("Market \(quoteText(e.seen, spread: e.quoteSpread))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                    if let id = e.cardID { CostLine(id, offer: e.kind == .buyer ? e.price : nil) }
                }
            }
            buttons(e)
        }
    }

    @ViewBuilder private func buttons(_ e: ShopEncounter) -> some View {
        switch e.kind {
        case .kidWithHit:
            let fair = Money.dealRound(e.market * Balance.kidFairShare)
            let low = max(1, Money.dealRound(e.market * Balance.kidLowballShare))
            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    choice("Tell them the value", tint: Theme.green) { store.tellKidValue(e) }
                    choice("Offer fair ·\u{00A0}\(money(fair))", tint: Theme.cyan) { store.buyKidFair(e) }
                        .disabled(!store.canAfford(fair))
                }
                choice("Say it's not worth much ·\u{00A0}\(money(low))", tint: Theme.orange) { store.lowballKid(e) }
                    .disabled(!store.canAfford(low))
            }
        case .buyer:
            HStack(spacing: 8) {
                choice("Sell ·\u{00A0}\(money(e.price))", tint: Theme.green) { store.sellToShopBuyer(e) }
                choice("No thanks", tint: Theme.muted) { "\(e.who) nodded and went back to their game." }
            }
        case .seller, .ownerHold:
            HStack(spacing: 8) {
                choice("Buy ·\u{00A0}\(money(e.price))", tint: Theme.cyan) { store.buyFromShopEncounter(e) }
                    .disabled(!store.canAfford(e.price))
                choice("Pass", tint: Theme.muted) { "You passed." }
            }
        case .trader:
            HStack(spacing: 8) {
                choice(e.price > 0 ? "Trade ·\u{00A0}+\(money(e.price))" : e.price < 0 ? "Trade ·\u{00A0}you add \(money(-e.price))" : "Trade", tint: Theme.green) {
                    store.tradeWithShopPlayer(e)
                }
                .disabled(e.price < 0 && !store.canAfford(-e.price))
                choice("No thanks", tint: Theme.muted) { "\(e.who) shrugged and went back to their binder." }
            }
        case .tip:
            HStack(spacing: 8) {
                choice("Add to calendar", tint: Theme.green) { store.takeShopTip(e) }
                choice("Ignore", tint: Theme.muted) { "You let it go." }
            }
        }
    }

    private func choice(_ title: String, tint: Color, action: @escaping () -> String) -> some View {
        Button {
            result = action()
            close()
        } label: {
            Text(title).frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedTap)
        .tint(tint)
    }

    private var isSealed: Bool {
        if case .sealed = encounter.goods { return true }
        return false
    }

    private var imageURL: URL? {
        switch encounter.goods {
        case .single(let p, _, _), .slab(let p, _, _): return p.image.flatMap(URL.init(string:))
        case .sealed(let product): return product.image.flatMap(URL.init(string:))
        default:
            guard let id = encounter.cardID, let card = store.card(id) else { return nil }
            return card.print.image.flatMap(URL.init(string:))
        }
    }
}

/// The stock of a thrift store, the antique mall, or the pawn shop for the week (Model/Hunting.swift).
struct HuntBox: View {
    @Environment(GameStore.self) private var store
    let shop: LocalStore
    let bought: (HuntItem) -> Void

    var body: some View {
        let items = store.huntStock(shop)
        DetailBox(title: "For sale ·\u{00A0}changes weekly") {
            Text(blurb).font(.caption).foregroundStyle(Theme.muted)
            if items.isEmpty { Text("Nothing with cards this week.").font(.subheadline).foregroundStyle(Theme.muted) }
            ForEach(items) { hunt in
                HuntRow(hunt: hunt, shop: shop, bought: bought)
            }
        }
    }

    private var blurb: String {
        switch shop {
        case .thriftWest, .thriftEast: "Donated cards at thrift prices. Most of it is worthless, but now and then a good card hides in a binder."
        case .antiqueMall: "Dealers' booths with old cards and sealed product. Prices are near market, and some booths price under it."
        case .pawnShop: "Slabs and sealed product that people did not pay back for. The shop sells under market. The loan counter is in Loans."
        default: ""
        }
    }
}

/// One item for sale at a hunting place. A tap on a card or a slab opens its details, with the full condition.
private struct HuntRow: View {
    @Environment(GameStore.self) private var store
    let hunt: HuntItem
    let shop: LocalStore
    let bought: (HuntItem) -> Void

    var body: some View {
        let done = store.data.weekBought.contains(hunt.id)
        let row = HStack(alignment: .top, spacing: 10) {
            if let item = hunt.item {
                GoodsImage(item: item, contentsKey: hunt.id).frame(width: 44, height: 62)
            } else {
                Image(systemName: "books.vertical").font(.title2).foregroundStyle(Theme.cyan).frame(width: 44, height: 62)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(hunt.name).font(.subheadline).lineLimit(2)
                if let item = hunt.item {
                    GoodsDetail(goods: item.goods, tool: store.data.centeringTool)
                    Text("mkt \(quoteText(item.seen ?? 0, spread: item.quoteSpread))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    if item.looksOff { LooksOffLine(sealed: item.isSealed) }
                } else if let lot = hunt.lot {
                    Text(lot.summary).font(.caption).foregroundStyle(Theme.muted)
                    let top = lot.pieces.prefix(3).map(\.name).joined(separator: ", ")
                    if !top.isEmpty { Text("Best: \(top)").font(.caption).foregroundStyle(Theme.muted).lineLimit(2) }
                    Text("worth about \(money(lot.dealValue)) to a dealer").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    MasterHitSummary(lot: lot, price: hunt.price)
                    if lot.pieces.contains(where: \.looksOff) { LooksOffLine(sealed: false) }
                }
            }
            Spacer()
            Button(done ? "Bought" : money(hunt.price)) {
                if store.buyHuntItem(hunt, at: shop) { bought(hunt) }
            }
            .buttonStyle(PillStyle(prominent: true))
            .disabled(done || !store.canAfford(hunt.price))
            if let item = hunt.item { GoodsChevron(goods: item.goods) }
        }
        if let item = hunt.item {
            row.goodsDetailTap(item: item, price: hunt.price, canAfford: !done && store.canAfford(hunt.price),
                               buy: { if store.buyHuntItem(hunt, at: shop) { bought(hunt) } })
        } else {
            row
        }
    }
}

/// The one "Pay from" control (docs/69-ui-audit.md, phase 6). The scope picks what it sets: personal costs at stores and
/// shows (`spend`), online buys and bids (`buy`), or the graders' fees and bills (`graders`). Each scope keeps its own save
/// field, and the words of the choices are the same everywhere (`PayFromChoice`).
struct PayFromPicker: View {
    @Environment(GameStore.self) private var store
    var scope: PayFromScope = .spend

    var body: some View {
        let choices = store.payFromChoices(scope)
        if choices.count > 1 {
            VStack(alignment: .leading, spacing: 4) {
                Text(scope == .graders ? "PAY FROM · GRADERS" : scope == .buy ? "PAY FROM · ONLINE BUYS" : "PAY FROM")
                    .font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                Picker("Pay from", selection: Binding(get: { store.payFrom(scope) }, set: { store.setPayFrom(scope, $0) })) {
                    ForEach(choices, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .adaptiveSegmented()
                Text(detail)
                    .font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    private var detail: String {
        switch scope {
        case .spend:
            return "\(store.cardPayMode.detail) Cash \(money(store.data.cash)) ·\u{00A0}card \(money(store.card?.available ?? 0)) left."
        case .buy:
            return "Cash \(money(store.personalCash))"
                + (store.hasBusinessAccount ? " ·\u{00A0}Business \(money(store.businessCash))" : "")
                + (store.card.map { " ·\u{00A0}Card \(money($0.available)) left" } ?? "")
                + ". Online buys, case splits, supplies, and auction bids pay from this account."
                + (store.hasBusinessAccount ? " The distributor always bills the business account." : "")
        case .graders:
            return "PSA's bills when the grades come back, and the fees of CGC and BGS when the cards go in."
        }
    }
}
