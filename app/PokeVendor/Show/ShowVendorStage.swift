import SwiftUI

struct VendorStage: View {
    @Environment(GameStore.self) private var store
    let session: ShowSession
    let vendor: Vendor
    @State private var tab: Aisle = .singles
    @State private var trading = false
    @State private var selling = false

    private enum Aisle: String, CaseIterable { case singles = "Singles", sealed = "Sealed" }

    /// The aisles that hold items. An empty aisle has no tab.
    private var aisles: [Aisle] {
        let open = Aisle.allCases.filter { aisle in vendor.items.contains { inAisle($0, aisle) && !$0.firstLook } }
        return open.isEmpty ? Aisle.allCases : open
    }

    /// The chosen tab, or the first aisle with items when the chosen one is empty.
    private var activeTab: Aisle { aisles.contains(tab) ? tab : aisles[0] }

    /// Singles and slabs, or sealed product and mystery packs.
    private func inAisle(_ item: VendorItem, _ aisle: Aisle) -> Bool {
        switch item.goods {
        case .single, .slab: aisle == .singles
        case .sealed, .mystery: aisle == .sealed
        }
    }

    /// "Singles · 12", with the number of spotted deals in the aisle, so a deal in the other tab is not hidden.
    private func aisleLabel(_ aisle: Aisle, marks: [SpotterMark]) -> String {
        let items = vendor.items.filter { inAisle($0, aisle) && !$0.firstLook }
        let deals = SpotterMark.on(items, from: marks).count
        return "\(aisle.rawValue) ·\u{00A0}\(items.count)" + (deals == 0 ? "" : " ·\u{00A0}\(deals) deal\(deals == 1 ? "" : "s")")
    }

    /// The fold keys of the groups on the screen now, for "Collapse all".
    private func vendorFoldKeys(saved: Bool) -> [String] {
        var keys: [String] = []
        if saved { keys.append(FoldKey.title("Saved for you")) }
        if vendor.items.contains(where: \.firstLook) { keys.append(FoldKey.title("First look ·\u{00A0}for you, before the table opens")) }
        if activeTab == .sealed {
            let shown = vendor.items.filter { inAisle($0, .sealed) && !$0.firstLook }
            if shown.contains(where: { if case .mystery = $0.goods { return true }; return false }) { keys.append(FoldKey.title("Mystery packs")) }
            var slugs: [String] = []
            for item in shown {
                if case .sealed(let p) = item.goods, !slugs.contains(p.homeSlug) { slugs.append(p.homeSlug) }
            }
            keys += slugs.map(FoldKey.set)
        }
        return keys
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        Image(systemName: vendor.kind.icon).font(.title2).foregroundStyle(Theme.cyan)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(vendor.name).font(.title3.bold())
                            Text(vendor.kind.label).font(.subheadline).foregroundStyle(Theme.muted)
                        }
                    }
                    Text(vendor.kind.tagline).font(.subheadline).foregroundStyle(Theme.muted)
                    let hunt = store.masterHunt
                    if let line = hunt.header(vendor.items.map(\.goods)) {
                        Text(line).font(.caption.weight(.semibold)).foregroundStyle(MasterHitStyle.color)
                    }
                    let marks = session.spotterMarks(at: vendor)
                    if !marks.isEmpty {
                        Text("Spotter: \(marks.count) deal\(marks.count == 1 ? "" : "s") here · \(SpotterReport.best(marks))")
                            .font(.caption).foregroundStyle(Theme.orange)
                    }
                    if let favor = store.watchFavor(contactID: vendor.contactID, showID: session.show?.id), session.closeMinute - session.minute >= 60 {
                        Button {
                            session.spend(60)
                            store.completeFavor(favor.id)
                        } label: {
                            Label("Watch their table ·\u{00A0}1 hour (favor)", systemImage: "hand.raised").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(PillStyle(prominent: true))
                        .tint(Theme.green)
                        Text("Your own table is empty for that hour.").font(.caption2).foregroundStyle(Theme.muted)
                    }
                    PayFromPicker()
                    if session.hasTable { NewItemsToggle() }
                    if vendor.kind.trades {
                        Button { trading = true } label: {
                            Label("Trade with \(vendor.name)", systemImage: "arrow.left.arrow.right").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedTap)
                        .controlSize(.large)
                    }
                    if vendor.kind.buysForCash {
                        Button { selling = true } label: {
                            Label("Sell to \(vendor.name)", systemImage: "dollarsign.circle").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedTap)
                        .controlSize(.large)
                        if let best = vendor.kind.paysMostFor {
                            Text("Pays most for \(best). You can sell what you just got at another table.")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                    if let id = vendor.contactID {
                        HStack(spacing: 6) {
                            LevelBadge(level: store.level(id))
                            if let memory = store.contact(id)?.memory.first {
                                Text("Last time: \(memory)").font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
                            }
                        }
                    }
                    let saved = session.saved(at: vendor)
                    FoldAllButton(list: "show", keys: vendorFoldKeys(saved: !saved.isEmpty))
                    if !saved.isEmpty {
                        TitledGroup(title: "Saved for you", count: saved.count, list: "show", hits: store.masterHunt.count(saved.map(\.goods))) {
                            ForEach(saved) { item in
                                let detail = VendorItem(goods: item.goods, price: item.price, market: item.market)
                                HStack(alignment: .top, spacing: 10) {
                                    GoodsImage(item: detail)
                                        .frame(width: 44, height: 62)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.name).font(.subheadline.weight(.semibold))
                                        GoodsDetail(goods: item.goods, tool: store.data.centeringTool)
                                        Text("mkt \(quoteText(item.goods.seen(item.market), spread: item.goods.quoteSpread))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                                    }
                                    Spacer()
                                    Button(money(item.price)) { withAnimation { session.pickUp(item) } }
                                        .buttonStyle(PillStyle(prominent: true))
                                        .tint(Theme.green)
                                        .disabled(!store.canAfford(item.price))
                                    GoodsChevron(goods: item.goods)
                                }
                                .goodsDetailTap(item: detail, canAfford: store.canAfford(item.price),
                                                buy: { withAnimation { session.pickUp(item) } })
                                .padding(12)
                            }
                        }
                        .overlay(Rectangle().stroke(Theme.green.opacity(0.5)))
                    }
                    let firstLook = vendor.items.filter(\.firstLook)
                    if !firstLook.isEmpty {
                        // Reputation Trusted: a first look before the public table (docs/04).
                        TitledGroup(title: "First look ·\u{00A0}for you, before the table opens", count: firstLook.count, list: "show",
                                    marks: SpotterMark.on(firstLook, from: marks), hits: hunt.count(firstLook.map(\.goods))) {
                            ForEach(firstLook) { item in row(item) }
                        }
                        .overlay(Rectangle().stroke(Theme.cyan.opacity(0.5)))
                    }
                    if aisles.count > 1 {
                        Picker("Aisle", selection: Binding(get: { activeTab }, set: { tab = $0 })) {
                            ForEach(aisles, id: \.self) { aisle in
                                Text(aisleLabel(aisle, marks: marks)).tag(aisle)
                            }
                        }
                        .adaptiveSegmented()
                    }
                    let shown = vendor.items.filter { inAisle($0, activeTab) && !$0.firstLook }
                    if shown.isEmpty {
                        Text(activeTab == .singles ? "No singles left at this table." : "No sealed product left at this table.")
                            .font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    if activeTab == .sealed {
                        // Sealed shows by set, newest set first. Mystery packs have no set, so they come first.
                        let mystery = shown.filter { if case .mystery = $0.goods { return true }; return false }
                        if !mystery.isEmpty {
                            TitledGroup(title: "Mystery packs", count: mystery.count, list: "show", marks: SpotterMark.on(mystery, from: marks)) {
                                ForEach(mystery) { item in row(item) }
                            }
                        }
                        let sealed = shown.filter { if case .sealed = $0.goods { return true }; return false }
                        ForEach(SetLibrary.grouped(sealed, by: { item in
                            if case .sealed(let p) = item.goods { return p.homeSlug }
                            return ""
                        }), id: \.slug) { group in
                            SetGroup(slug: group.slug, count: group.items.count, list: "show", marks: SpotterMark.on(group.items, from: marks)) {
                                ForEach(group.items) { item in row(item) }
                            }
                        }
                    } else {
                        SetSections(items: shown, list: "show.vendor", slug: \.setSlug, marks: { SpotterMark.on($0, from: marks) },
                                    hits: { hunt.count($0.map(\.goods)) }) { item in
                            row(item)
                        }
                    }
                }
                .padding(16)
            }
            Button { withAnimation(.easeInOut(duration: 0.25)) { session.closeVendor() } } label: {
                Label("Back to the floor", systemImage: "chevron.left").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedTap)
            .controlSize(.large)
            .padding(16)
        }
        .sheet(isPresented: $trading) { VendorTradeSheet(session: session, vendorID: vendor.id) }
        .sheet(isPresented: $selling) { VendorSellSheet(session: session, vendorID: vendor.id) }
        .onAppear {
            #if DEBUG
            // Screenshot aid: `tradesheet` opens the trade sheet.
            if ProcessInfo.processInfo.arguments.contains("tradesheet"), vendor.kind.trades { trading = true }
            // Screenshot aid: `sellsheet` buys a cheap item at another table, then opens the sell sheet.
            if ProcessInfo.processInfo.arguments.contains("sellsheet"), vendor.kind.buysForCash {
                if session.carried.isEmpty,
                   let other = session.vendors.first(where: { $0.id != vendor.id && $0.items.contains { $0.price < 60 } }),
                   let item = other.items.first(where: { $0.price < 60 && $0.price > 8 }) { session.buy(item, from: other) }
                selling = true
            }
            #endif
        }
    }

    private func row(_ item: VendorItem) -> some View {
        GoodsRow(item: item, tool: store.data.centeringTool, canAfford: store.canAfford(item.price),
                 buy: { withAnimation { session.buy(item, from: vendor) } },
                 ask: { session.askForDeal(item, from: vendor) },
                 buyAndOpen: { withAnimation { session.buy(item, from: vendor, openNow: true) } }, spotter: session.spotterReason(item))
    }
}
