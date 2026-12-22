import SwiftUI

/// One day at a card show: set up the table, deal with buyers, walk the floor, then the summary
/// (docs/20-card-shows.md).
struct ShowDayView: View {
    @Environment(GameStore.self) private var store
    @State private var session: ShowSession
    @State private var rip: RipSession?
    let onClose: () -> Void

    /// Any venue: a show, a meet, league night, a sale, or an opportunity. The caller builds the session once
    /// (`ShowDaySession`, `EncounterSession`), because this init runs each time the parent body runs.
    init(session: ShowSession, onClose: @escaping () -> Void) {
        _session = State(initialValue: session)
        self.onClose = onClose
    }

    /// The visitor at the table, for the UI walker marker.
    private var showKind: String {
        guard let v = session.visitor else { return "none" }
        if v.event != nil { return "event" }
        if v.collection != nil { return "collection" }
        return "\(v.intent)"
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Group {
                switch session.phase {
                case .setup: SetupStage(session: session)
                case .table: TableStage(session: session)
                case .floor: FloorStage(session: session)
                case .summary: SummaryStage(session: session, onDone: finish)
                }
            }
            .frame(maxHeight: .infinity)
        }
        .background(Theme.background.ignoresSafeArea())
        .walkerMarker("show:\(session.phase)|\(showKind)|\(session.coinFlip != nil ? "coin" : "-")|\(session.openVendor != nil ? "vendor" : "-")")
        .overlay(alignment: .bottom) {
            if let note = session.note {
                Text(note)
                    .font(.subheadline)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.black.opacity(0.8), in: Capsule())
                    .padding(.bottom, 110)
                    .transition(.opacity)
                    .task(id: note) {
                        try? await Task.sleep(for: .seconds(2))
                        withAnimation { session.note = nil }
                    }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: session.phase)
        .overlay {
            if let flip = session.coinFlip {
                CoinFlipView(flip: flip) { withAnimation { session.coinFlip = nil } }
                    .id(flip.id)
                    .transition(.opacity)
            }
        }
        .sheet(item: Bindable(session).reveal) { MysteryRevealView(reveal: $0) }
        .fullScreenCover(item: $rip) { rip in
            RipView(session: rip, store: store) {
                self.rip = nil
                session.finishRip()
            }
        }
        #if DEBUG
        .task {
            // Walker aid: `-uiinnerrip` opens this screen's own rip cover with one test pack.
            if let r = UIFixtures.innerRip(store) { try? await Task.sleep(for: .seconds(1.5)); rip = r }
        }
        #endif
        .overlay(alignment: .bottom) {
            if let item = session.justBought {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Bought").font(.caption).foregroundStyle(Theme.muted)
                        Text(item.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                    }
                    Spacer()
                    Button("Later") { withAnimation { session.justBought = nil } }
                        .buttonStyle(PillStyle())
                    if !item.isCase {
                        Button("Rip it now") {
                            if let ready = session.ripJustBought() { rip = RipSession(items: [ready]) }
                        }
                        .buttonStyle(PillStyle(prominent: true))
                    }
                }
                .padding(12)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.cyan.opacity(0.5)))
                .padding(.horizontal, 16)
                .padding(.bottom, 96)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: session.justBought?.id)
        #if DEBUG
        .task {
            if ProcessInfo.processInfo.arguments.contains("-showbench") {
                await ShowAutoplay.run(session)
                // `-close` closes the show after the run, to check the hub that comes back.
                if ProcessInfo.processInfo.arguments.contains("-close") { finish() }
            }
        }
        #endif
        .onAppear {
            // The visit is the active event: the save holds it, and the hub can bring it back (docs/40-resume-events.md).
            store.enterEvent(session)
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("open"), session.phase == .setup { session.openTable() }
            let args = ProcessInfo.processInfo.arguments
            if args.contains("floor") { session.walkFloor() }
            for kind in ["seller", "trader", "naive", "collection", "advice", "gift", "packrip", "return", "order", "hold", "shoplifter", "pricecheck", "tradeup", "tradein"] where args.contains(kind) { session.debugVisitor(kind) }
            // `-scene twoItems`: a counter scene (docs/67).
            if let i = args.firstIndex(of: "-scene"), i + 1 < args.count { session.debugVisitor("scene:" + args[i + 1]) }
            if args.contains("buysealed"), let v = session.vendors.first(where: { $0.kind == .gameShop }),
               let item = v.items.first(where: { if case .sealed(let p) = $0.goods { return p.market < 80 }; return false }) {
                session.walkFloor()
                session.visit(v)
                session.buy(item, from: v)
            }
            if args.contains("approach") {
                session.walkFloor()
                session.debugVisitor("approach")
            }
            // Screenshot aids: `vintage` opens a vintage dealer, and `mystery` buys a vintage mystery pack.
            // Screenshot aid: `modern` opens a modern dealer.
            if args.contains("modern"), let v = session.vendors.first(where: { $0.kind == .modernDealer }) {
                session.walkFloor()
                session.visit(v)
            }
            if args.contains("vintage"), let v = session.vendors.first(where: { $0.kind == .vintageDealer }) {
                session.walkFloor()
                session.visit(v)
            }
            if args.contains("mystery"), let v = session.vendors.first(where: { $0.kind == .mysteryPacks }),
               let item = v.items.first(where: { if case .mystery(let p) = $0.goods { return p.tier == .vintage }; return false }) {
                session.walkFloor()
                session.visit(v)
                session.buy(item, from: v)
            }
            #endif
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                // Step out to the hub. The visit waits with its clock stopped, and the hub brings it back.
                if session.phase != .summary {
                    Button {
                        store.stepOut(of: session)
                        onClose()
                    } label: {
                        Image(systemName: "chevron.down.circle").font(.title2)
                    }
                    .accessibilityLabel("Step out to the hub")
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.venue.name).font(.headline)
                    Text(session.venue.detail.keepingTimesTogether)
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                Text(session.clock)
                    .font(.system(size: 20, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Theme.cyan)
            }
            ProgressView(value: min(1, session.minute / session.closeMinute))
            HStack(spacing: 0) {
                StatCell(label: "Sold", value: money(session.soldTotal), color: Theme.green)
                StatCell(label: "Bought", value: money(session.boughtTotal))
                // With a card pay mode, the header shows the cash plus the card's room (Model/CreditCard.swift).
                if store.payWithCard {
                    StatCell(label: "Cash + card", value: money(store.spendable), color: Theme.cyan)
                } else {
                    StatCell(label: "Cash", value: money(store.cash))
                }
            }
            if !session.trades.isEmpty || !session.sold.isEmpty {
                Text("Profit: sales \(signedMoney(session.salesProfit)) ·\u{00A0}trades \(signedMoney(session.tradeTotal)) ·\u{00A0}result \(signedMoney(session.showResult))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(session.showResult >= 0 ? Theme.green : Theme.orange)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            // Walk-ins who grab something small and pay while you handle the counter (docs/39-store-shift.md).
            if session.venue.kind == .store, session.registerCount > 0 {
                Text("Register ·\u{00A0}\(session.registerCount) small sale\(session.registerCount == 1 ? "" : "s") ·\u{00A0}\(money(session.registerTotal))")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
        }
        .padding(16)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .background(Theme.surface)
    }

    private func finish() {
        store.finishEncounter(session)
        onClose()
    }
}
