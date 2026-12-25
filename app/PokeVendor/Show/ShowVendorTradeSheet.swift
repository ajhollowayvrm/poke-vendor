import SwiftUI

/// A trade with one vendor: items from their table for items from the player's stock, with cash to even the deal.
struct VendorTradeSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let session: ShowSession
    let vendorID: UUID
    @State private var give: Set<UUID> = []
    @State private var get: Set<UUID> = []
    /// Why the vendor turned down the last offer, such as a fake that they caught. The show screen is behind the sheet,
    /// so the sheet shows the reason itself.
    @State private var refusal: String?

    private var vendor: Vendor? { session.vendors.first { $0.id == vendorID } }

    var body: some View {
        if let vendor {
            let theirs = vendor.items.filter { if case .mystery = $0.goods { return false }; return $0.caseUnits == nil }
            let mine = session.tradeStock(at: vendor)
            // Items that left the table or the stock drop out of the picks.
            let giving = give.intersection(mine.map(\.id))
            let getting = get.intersection(theirs.map(\.id))
            let quote = session.tradeQuote(give: giving, get: getting, at: vendor)
            VStack(spacing: 0) {
                sheetTitle("Trade with \(vendor.name)")
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("FROM THEIR TABLE ·\u{00A0}\(theirs.count)").font(.system(size: 11, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                        SetSections(items: theirs, list: "trade.theirs", slug: \.setSlug, hits: { store.masterHunt.count($0.map(\.goods)) }) { item in
                                pick(selected: getting.contains(item.id), toggle: { flip(item.id, in: &get) }) {
                                    HStack(alignment: .top, spacing: 10) {
                                        GoodsImage(item: item).frame(width: 44, height: 62)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(item.name).font(.subheadline.weight(.semibold)).lineLimit(2)
                                            GoodsDetail(goods: item.goods, tool: store.data.centeringTool)
                                            if item.looksOff { LooksOffLine(sealed: item.isSealed) }
                                        }
                                        Spacer(minLength: 0)
                                        VStack(alignment: .trailing, spacing: 2) {
                                            Text(money(item.price)).font(.subheadline.monospaced())
                                            if let seen = item.seen {
                                                Text("mkt \(quoteText(seen, spread: item.quoteSpread))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                                            }
                                        }
                                        // Only the chevron opens the details. A tap on the rest of the row picks the item.
                                        GoodsChevron(goods: item.goods)
                                            .padding(.vertical, 8)
                                            .padding(.horizontal, 6)
                                            .goodsDetailTap(item: item)
                                    }
                                }
                        }
                        Text("FROM YOUR STOCK ·\u{00A0}\(mine.count)").font(.system(size: 11, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                        SetSections(items: mine, list: "trade.mine", slug: \.setSlug) { item in
                            pick(selected: giving.contains(item.id), toggle: { flip(item.id, in: &give) }) {
                                HStack(spacing: 10) {
                                    ItemLine(item: item, offer: session.tradeValue(item, at: vendor))
                                    Spacer(minLength: 0)
                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text(money(session.tradeValue(item, at: vendor))).font(.subheadline.monospaced())
                                        Text("mkt \(item.quotedText)").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                footer(vendor, quote: quote, giving: giving, getting: getting)
            }
            .background(Theme.background)
            .onAppear {
                #if DEBUG
                debugPicks()
                #endif
            }
        }
    }

    private func sheetTitle(_ title: String) -> some View {
        ZStack {
            Text(title).font(.title3.bold()).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 80)
            HStack {
                Button("Cancel") { dismiss() }
                Spacer()
            }
        }
        .padding(16)
    }

    private func footer(_ vendor: Vendor, quote: VendorTradeQuote, giving: Set<UUID>, getting: Set<UUID>) -> some View {
        VStack(spacing: 8) {
            // The trade says that it brings a needed card before the player accepts.
            let bringing = store.masterHunt.count(vendor.items.filter { getting.contains($0.id) }.map(\.goods))
            if bringing > 0 {
                Label("This trade brings \(bringing) master set hit\(bringing == 1 ? "" : "s")", systemImage: MasterHitStyle.icon)
                    .font(.caption.weight(.bold)).foregroundStyle(MasterHitStyle.color)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Text("Their items").foregroundStyle(Theme.muted)
                Spacer()
                Text(money(quote.getValue)).monospaced()
            }
            HStack {
                Text("Your items at \(Int((quote.rate * 100).rounded()))%").foregroundStyle(Theme.muted)
                Spacer()
                Text(money(quote.giveValue)).monospaced()
            }
            CostLine(ids: Array(giving), offer: quote.giveValue)
                .frame(maxWidth: .infinity, alignment: .trailing)
            HStack {
                Text(quote.cash < 0 ? "They add" : "You add").font(.headline)
                Spacer()
                Text(money(abs(quote.cash))).font(.headline.monospaced())
                    .foregroundStyle(quote.cash < 0 ? Theme.green : Theme.text)
            }
            if let refusal {
                Text(refusal).font(.caption.weight(.semibold)).foregroundStyle(Theme.orange)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let problem = quote.problem {
                Text(problem).font(.caption).foregroundStyle(Theme.orange).frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack(spacing: 10) {
                Button(vendor.askedForRate ? "Asked" : "Ask for a better rate") { session.askForBetterRate(at: vendor) }
                    .buttonStyle(.borderedTap)
                    .disabled(vendor.askedForRate)
                Button { propose(vendor, giving: giving, getting: getting) } label: {
                    Text("Propose").frame(maxWidth: .infinity)
                }
                .primaryButton()
                .disabled(quote.problem != nil)
            }
            .controlSize(.large)
        }
        .font(.subheadline)
        .padding(16)
        .background(Theme.surface)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    #if DEBUG
    /// Screenshot aid: `tradesheet` picks the two best items of the player and the cheapest item of the vendor.
    private func debugPicks() {
        guard ProcessInfo.processInfo.arguments.contains("tradesheet"), let vendor else { return }
        give = Set(session.tradeStock.filter { $0.market >= Balance.tradeMinItem }.prefix(2).map(\.id))
        if let item = vendor.items.filter({ if case .mystery = $0.goods { return false }; return $0.caseUnits == nil }).min(by: { $0.price < $1.price }) {
            get = [item.id]
        }
    }
    #endif

    private func propose(_ vendor: Vendor, giving: Set<UUID>, getting: Set<UUID>) {
        let done = withAnimation { session.proposeVendorTrade(give: giving, get: getting, at: vendor) }
        if done { dismiss() } else { refusal = session.note }
    }

    private func flip(_ id: UUID, in set: inout Set<UUID>) {
        refusal = nil
        if set.contains(id) { set.remove(id) } else { set.insert(id) }
    }

    /// One row with a check mark. The row toggles its pick when tapped.
    private func pick<Label: View>(selected: Bool, toggle: @escaping () -> Void, @ViewBuilder label: () -> Label) -> some View {
        Button(action: toggle) {
            HStack(spacing: 10) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle").foregroundStyle(selected ? Theme.cyan : Theme.muted)
                label()
            }
            .padding(12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
