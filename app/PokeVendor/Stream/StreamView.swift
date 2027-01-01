import SwiftUI

/// The live stream: the clock, the viewers, the card on camera, chat, and the six actions
/// (docs/08-ui-direction.md, 5. Live stream). One real second is one stream minute.
struct StreamView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    let session: StreamSession
    let onClose: () -> Void
    @State private var pick: PickMode?
    @State private var rip: RipSession?
    /// The product picked for a rip. The cover opens after the pick sheet is gone.
    @State private var pendingRip: SealedItem?
    /// A Rip & Ship case: the case sheet shows first, and the rip starts when it closes.
    @State private var buyerCase: CaseRequest?
    @State private var pendingShip: RipSession?
    @State private var confirmEnd = false
    @State private var pickingBox = false
    /// The box picked on the stream. The opening screen shows after the pick sheet is gone.
    @State private var pendingBox: PackOrder?
    @State private var box: PackOrder?
    /// The rip cover of a break stream.
    @State private var breakRip = false
    /// The newest chat line that the haptics looked at. A tip, a bid, or a buy after it gives one tap.
    @State private var lastChatID: UUID?

    /// The app is in front. A headless simulator keeps the scene inactive, so the `-stream` screenshot aid ticks then too.
    private var isLive: Bool {
        #if DEBUG
        if scenePhase == .inactive, ProcessInfo.processInfo.arguments.contains("-stream") { return true }
        #endif
        return scenePhase == .active
    }

    enum PickMode: Identifiable {
        case show, giveaway, rip, auction, buyNow, ripShip
        var id: Int { hashValue }
    }

    var body: some View {
        Group {
            if session.ended {
                StreamSummaryView(session: session, onDone: onClose)
            } else {
                live
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .task {
            while !session.ended {
                try? await Task.sleep(for: .seconds(1))
                if isLive, session.ripping == nil, pick == nil, !breakRip, box == nil, !pickingBox { session.tick() }
            }
        }
        .sheet(item: $pick, onDismiss: {
            if let sealed = pendingRip {
                pendingRip = nil
                var started = RipSession(items: [sealed])
                started.live = LiveRip(viewers: Int(session.viewers))
                rip = started
            }
        }) { mode in
            StreamPickSheet(session: session, mode: mode) { item, price, auction in
                switch mode {
                case .show: session.showCard(item)
                case .giveaway: session.giveaway(item)
                case .rip: pendingRip = session.ripNow(item)
                case .auction: session.startAuction(item, startShare: price / max(item.market, 0.01))
                case .buyNow: session.offerBuyNow(item, price: price)
                case .ripShip:
                    if auction {
                        session.auctionRipShip(item, startShare: price / max(item.market, 0.01))
                    } else if price > 0 {
                        session.offerRipShip(item, price: price)
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
        .fullScreenCover(item: $rip) { rip in
            RipView(session: rip, store: store, allowedModes: [.normal, .fast],
                    onHits: { hits, line in session.ripDone(hits: hits, ripShipLine: line) }) { self.rip = nil }
        }
        .sheet(isPresented: $pickingBox, onDismiss: {
            if let order = pendingBox {
                pendingBox = nil
                box = session.openBox(order.id)
            }
        }) {
            StreamBoxSheet(boxes: session.openableBoxes) { order in
                pendingBox = order
                pickingBox = false
            }
            .presentationDetents([.medium, .large])
        }
        .sheet(item: $box) { order in
            if case .influencer = order.seller { PackOpenView(order: order) } else { MysteryOpenView(order: order) }
        }
        .fullScreenCover(isPresented: $breakRip) {
            if let id = session.breakID { BreakRipView(session: session, breakID: id) { breakRip = false } }
        }
        #if DEBUG
        // Screenshot aid: `-breakrip` opens the rip of a break stream.
        .onAppear {
            if ProcessInfo.processInfo.arguments.contains("-breakrip"), let id = session.breakID, store.beginBreakRip(id) || store.hostedBreak(id)?.state == .ripping {
                breakRip = true
            }
        }
        #endif
        .confirmationDialog("End the stream?", isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("End stream", role: .destructive) { session.end() }
            Button("Cancel") {}
        } message: {
            Text("The unused hours go back to your day.")
        }
    }

    private var live: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: 12) {
                    if let id = session.breakID { BreakStreamPanel(breakID: id) { ripBreak(id) } } else { camera }
                    if session.chatSlow {
                        Banner(text: "Chat is slowing down. Talk to chat, or show something.", color: Theme.orange, icon: "bubble.left.and.exclamationmark.bubble.right")
                    }
                    if let order = session.ripShipWaiting { RipShipWaitingPanel(order: order, onRip: ripForBuyer) }
                    if let a = session.auction { auctionPanel(a) }
                    if let b = session.buyNow { buyNowPanel(b) }
                    chat
                }
                .padding(16)
            }
            if session.breakID != nil {
                // A break stream is its own stream: no other sale runs on it.
                HStack(spacing: 8) {
                    action("Talk to chat", "bubble.left.and.bubble.right", enabled: true) { session.talk() }
                }
                .padding(12)
                .background(Theme.surface)
            } else {
                actions
            }
        }
        .sheet(item: $buyerCase, onDismiss: {
            // The rip starts when the case sheet closes, also when the player swipes it away.
            if let ship = pendingShip {
                pendingShip = nil
                rip = ship
            }
        }) { request in
            CaseOpenSheet(source: request.source, onDone: { _ in })
        }
    }

    /// "Rip for the buyer": the clock stops, and the rip opens. A case opens into its units first.
    private func ripForBuyer() {
        guard let started = session.startRipShipRip() else { return }
        var ripSession = RipSession(items: started.items, ripID: started.ripID, shipOrder: started.order)
        ripSession.live = LiveRip(viewers: Int(session.viewers))
        if started.order.caseUnits != nil {
            pendingShip = ripSession
            buyerCase = CaseRequest(source: .forBuyer(units: started.items.map(\.id), buyer: started.order.buyer))
        } else {
            rip = ripSession
        }
    }

    private func ripBreak(_ id: UUID) {
        if store.hostedBreak(id)?.state == .ripping || store.beginBreakRip(id) { breakRip = true }
    }

    private var header: some View {
        VStack(spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Circle().fill(.red).frame(width: 8, height: 8)
                    Text("LIVE").font(.caption.weight(.black)).foregroundStyle(.red)
                    Text(session.clock).font(.caption.monospaced()).foregroundStyle(Theme.muted)
                }
                Spacer()
                Text("\(Int(session.minutesLeft)) min left").font(.subheadline.monospacedDigit()).foregroundStyle(Theme.cyan)
                Button("End") { confirmEnd = true }
                    .buttonStyle(PillStyle())
                    .tint(Theme.orange)
            }
            ProgressView(value: min(1, session.minute / session.totalMinutes)).tint(.red)
            HStack(spacing: 0) {
                StatCell(label: "Viewers", value: "\(session.viewerCount)")
                StatCell(label: "Tips", value: money(session.tips), color: Theme.green)
                StatCell(label: "Followers", value: "\(session.followersGained >= 0 ? "+" : "")\(session.followersGained)")
                StatCell(label: "Sold", value: money(session.soldTotal))
            }
        }
        .padding(16)
        .background(Theme.surface)
    }

    private var camera: some View {
        VStack(spacing: 8) {
            if let item = session.onCamera {
                Group {
                    if item.sealed {
                        ProductImage(url: item.image, setName: item.name)
                    } else {
                        CardOrSlab(image: item.image, name: item.cardName ?? item.name, grade: item.grade, subgrades: item.subgrades,
                                   certID: item.id, cornerRadius: 8)
                    }
                }
                .frame(width: 150, height: 210)
                .shadow(color: .black.opacity(0.5), radius: 10, y: 6)
                Text(item.name).font(.subheadline.weight(.semibold))
                Text("market \(item.quotedText)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            } else {
                Image(systemName: "video").font(.system(size: 40)).foregroundStyle(Theme.muted)
                    .frame(width: 150, height: 210)
                Text("Nothing on camera. Show a card, or rip something.").font(.caption).foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .background(Theme.surface)
        .framed()
    }

    private var chat: some View {
        DetailBox(title: "Chat ·\u{00A0}\(session.viewerCount) watching") {
            if session.chat.isEmpty {
                Text("Quiet so far.").font(.caption).foregroundStyle(Theme.muted)
            }
            // The newest line is at the top, so it shows above the action buttons.
            ForEach(Array(session.chat.suffix(10).reversed())) { line in
                ChatRow(line: line, icon: icon(line.kind), color: color(line.kind))
                    .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity))
            }
        }
        // New lines slide in at the top, and the oldest line fades at the bottom.
        .animation(Anim.of(.spring(response: 0.35, dampingFraction: 0.85)), value: session.chat.last?.id)
        .onChange(of: session.chat.last?.id) { chatHaptic() }
    }

    /// One tap for the new lines since the last look: a success tap for a buy, a tick for a bid, a light tap for a tip.
    private func chatHaptic() {
        let lines = session.chat
        let start = lastChatID.flatMap { id in lines.lastIndex { $0.id == id } }.map { $0 + 1 } ?? max(0, lines.count - 1)
        lastChatID = lines.last?.id
        let kinds = Set(lines[min(start, lines.count)...].map(\.kind))
        if kinds.contains(.buy) {
            Haptics.hit()
        } else if kinds.contains(.bid) {
            Haptics.select()
        } else if kinds.contains(.tip) {
            Haptics.tap(.light)
        }
    }

    private func icon(_ kind: ChatLine.Kind) -> String {
        switch kind {
        case .chat: "bubble.left"
        case .tip: "dollarsign.circle.fill"
        case .bid: "hammer.fill"
        case .buy: "cart.fill"
        case .system: "info.circle"
        }
    }

    private func color(_ kind: ChatLine.Kind) -> Color {
        switch kind {
        case .chat: Theme.muted
        case .tip: Theme.green
        case .bid: Theme.orange
        case .buy: Theme.cyan
        case .system: Theme.muted
        }
    }

    private func auctionPanel(_ a: StreamAuction) -> some View {
        DetailBox(title: "Auction ·\u{00A0}\(a.item.name)") {
            HStack(spacing: 0) {
                StatCell(label: "Top bid", value: money(a.top), color: a.top >= a.item.quoted ? Theme.green : Theme.text)
                StatCell(label: "Bidder", value: a.topBidder ?? "—")
                StatCell(label: "Bids", value: "\(a.bids.count)")
                StatCell(label: "Ends in", value: "\(Int(max(0, a.endsAt - session.minute))) min", color: Theme.orange)
            }
            Text("Market \(a.item.quotedText) ·\u{00A0}\(Int(a.top / max(a.item.quoted, 0.01) * 100))% of it ·\u{00A0}\(a.bidders) bidder\(a.bidders == 1 ? "" : "s") in chat")
                .font(.caption.monospacedDigit())
                .foregroundStyle(Theme.muted)
            CostLine(a.item.id, offer: a.bids.isEmpty ? nil : store.saleNet(a.top, .whatnot, id: a.item.id))
            ProgressView(value: min(1, (session.minute - (a.endsAt - Balance.auctionMinutes)) / Balance.auctionMinutes)).tint(Theme.orange)
            // A bid list row keys on its name and amount, so a new bid slides in at the top.
            ForEach(Array(a.bids.suffix(4).reversed()), id: \.self) { bid in
                HStack {
                    Text(bid.name).font(.caption)
                    Spacer()
                    Text(money(bid.amount)).font(.caption.monospaced())
                }
                .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity))
            }
        }
        .animation(Anim.of(.spring(response: 0.3, dampingFraction: 0.8)), value: a.bids.count)
        .overlay(Rectangle().stroke(Theme.orange.opacity(0.6)))
    }

    private func buyNowPanel(_ b: StreamBuyNow) -> some View {
        DetailBox(title: "Buy now ·\u{00A0}\(b.item.name)") {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(money(b.price)).font(.title3.monospaced().weight(.semibold))
                    Text("market \(b.item.quotedText) ·\u{00A0}\(Int(max(0, b.expiresAt - session.minute))) min left").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    CostLine(b.item.id, offer: store.saleNet(b.price, .whatnot, id: b.item.id))
                }
                Spacer()
                Button("Take it down") { session.cancelBuyNow() }.buttonStyle(PillStyle())
            }
        }
        .overlay(Rectangle().stroke(Theme.cyan.opacity(0.6)))
    }

    private var actions: some View {
        let whatnot = session.whatnotOpen
        let free = session.ripShipWaiting == nil
        return VStack(spacing: 8) {
            HStack(spacing: 8) {
                action("Show a card", "rectangle.portrait.on.rectangle.portrait", enabled: !session.items.isEmpty) { pick = .show }
                action("Talk to chat", "bubble.left.and.bubble.right", enabled: true) { session.talk() }
                action("Rip", "sparkles", enabled: session.items.contains { $0.sealed && !$0.isCase }) { pick = .rip }
                action("Give away", "gift", enabled: !session.items.isEmpty) { pick = .giveaway }
                action("Open a box", "shippingbox.fill", enabled: !session.openableBoxes.isEmpty) { pickingBox = true }
            }
            // The three Whatnot actions have their own row. An order that waits for its rip blocks the other sales.
            HStack(spacing: 8) {
                action(whatnot ? "Auction" : "Auction ·\u{00A0}1k followers", "hammer", enabled: whatnot && free && session.auction == nil && !session.items.isEmpty) { pick = .auction }
                action(whatnot ? "Buy now" : "Buy now ·\u{00A0}1k followers", "tag", enabled: whatnot && free && session.buyNow == nil && !session.items.isEmpty) { pick = .buyNow }
                action("Rip & Ship", "shippingbox", enabled: session.ripShipOpen && session.items.contains(where: \.ripShip)) { pick = .ripShip }
            }
            if store.whatnotBanned {
                Text("Whatnot banned you until day \((store.data.ripShip.bannedUntil ?? 0) + 1). Auctions, Buy now, and Rip & Ship are closed.")
                    .font(.caption2).foregroundStyle(Theme.orange)
            } else if !whatnot {
                Text("Auctions, Buy now, and Rip & Ship use Whatnot. It opens at 1,000 followers.").font(.caption2).foregroundStyle(Theme.muted)
            } else if store.data.ripShip.ripShipClosed {
                Text("Whatnot ended your Rip & Ship access.").font(.caption2).foregroundStyle(Theme.orange)
            } else if !session.items.contains(where: \.ripShip) {
                Text("Mark a sealed product \"R&S\" in the setup to sell it on Rip & Ship.").font(.caption2).foregroundStyle(Theme.muted)
            }
        }
        .padding(12)
        .background(Theme.surface)
    }

    private func action(_ title: String, _ icon: String, enabled: Bool, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.title3)
                Text(title).font(.caption2.weight(.semibold)).multilineTextAlignment(.center).lineLimit(2)
            }
            .frame(maxWidth: .infinity, minHeight: 58)
            .background(Theme.background)
            .framed()
        }
        .buttonStyle(.plain)
        .foregroundStyle(enabled ? Theme.cyan : Theme.muted)
        .disabled(!enabled)
    }
}

/// The mystery boxes that can be opened on the stream.
private struct StreamBoxSheet: View {
    let boxes: [PackOrder]
    let onPick: (PackOrder) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Text("Open a box on stream").font(.headline).padding(.top, 20)
                ForEach(boxes) { order in
                    Button { onPick(order) } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(order.title).font(.subheadline.weight(.semibold))
                                Text(order.sellerName).font(.caption).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            if order.sponsorOfferID != nil { Tag(text: "SPONSOR", color: Theme.green) }
                        }
                        .padding(12)
                        .background(Theme.surface)
                        .framed()
                    }
                    .buttonStyle(RowPressStyle())
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
    }
}

/// Picks an item for a stream action, and a price for an auction or a Buy now.
struct StreamPickSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GameStore.self) private var store
    let session: StreamSession
    let mode: StreamView.PickMode
    /// The item, the price, and (Rip & Ship only) true for an auction.
    let onPick: (StreamItem, Double, Bool) -> Void
    @State private var chosen: StreamItem?
    @State private var percent: Double = 100
    /// Rip & Ship: Buy now or auction.
    @State private var ripShipAuction = false

    private var items: [StreamItem] {
        switch mode {
        // Store stock only sells on a stream: no rip and no giveaway (Model/StoreUpgrades.swift).
        case .rip: session.items.filter { $0.sealed && !$0.isCase && $0.fromStore != true }
        case .giveaway: session.items.filter { $0.fromStore != true }
        case .ripShip: session.items.filter(\.ripShip)
        default: session.items
        }
    }

    private var title: String {
        switch mode {
        case .show: "Show a card"
        case .giveaway: "Give away"
        case .rip: "Rip on stream"
        case .auction: "Auction"
        case .buyNow: "Buy now"
        case .ripShip: "Rip & Ship"
        }
    }

    private var needsPrice: Bool { mode == .auction || mode == .buyNow || mode == .ripShip }
    /// Rip & Ship Buy now runs from 80% to 130% of market. Every other price runs from 20% to 150%.
    private var range: ClosedRange<Double> { mode == .ripShip && !ripShipAuction ? 80...130 : 20...150 }
    /// A whole case needs stream time: 0.75 minutes for each pack.
    private func caseBlock(_ item: StreamItem) -> String? {
        guard mode == .ripShip, item.isCase, session.minutesLeft < Double(item.packs) * Balance.ripShipCaseMinutesPerPack else { return nil }
        return "Not enough stream time to open the whole case."
    }
    private var price: Double { ShowSession.round(max(0.5, (chosen?.quoted ?? 0) * percent / 100)) }

    var body: some View {
        NavigationStack {
            Form {
                if let item = chosen, needsPrice {
                    Section(mode == .auction || (mode == .ripShip && ripShipAuction) ? "Start price" : "Price") {
                        Text(item.name).font(.headline)
                        CostLine(item.id, offer: store.saleNet(price, .whatnot, id: item.id))
                        if mode == .ripShip {
                            Picker("Sale", selection: $ripShipAuction) {
                                Text("Buy now").tag(false)
                                Text("Auction").tag(true)
                            }
                            .adaptiveSegmented()
                            .onChange(of: ripShipAuction) { _, auction in percent = auction ? Balance.auctionStartShare * 100 : 95 }
                        }
                        HStack {
                            Slider(value: $percent, in: range, step: 5)
                            Text(money(price)).font(.body.monospaced()).frame(width: 90, alignment: .trailing)
                        }
                        if mode == .ripShip {
                            // An auction ends near market, so its fees show at market.
                            RipShipFeeBox(item: item, price: ripShipAuction ? item.quoted : price)
                            Text("Rip & Ship: one viewer buys the whole product. You open it on stream. Every card ships to that viewer.")
                                .font(.caption).foregroundStyle(Theme.muted)
                            Text("Viewers pay about 95% to 120% of market for hot product, 90% to 105% for the rest.")
                                .font(.caption).foregroundStyle(Theme.muted)
                        } else {
                            Text(mode == .auction
                                 ? "\(Int(percent))% of market. A low start brings bids. The timer runs \(Int(Balance.auctionMinutes)) minutes. Whatnot takes \(Int(Balance.whatnotFeeRate * 1000) / 10)% + \(money(Balance.whatnotFeeFlat)), and you ship."
                                 : "\(Int(percent))% of market. The first viewer who taps Buy gets it. It comes down after \(Int(Balance.buyNowMinutes)) minutes.")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                        Button(mode == .auction || ripShipAuction && mode == .ripShip ? "Start the auction" : "Put it up") {
                            onPick(item, price, ripShipAuction)
                            dismiss()
                        }
                    }
                    .listRowBackground(Theme.surface)
                } else {
                    if items.isEmpty {
                        Section(mode == .giveaway ? "The item leaves your Inventory" : "Pick an item") { Text("Nothing fits.").foregroundStyle(Theme.muted) }
                            .listRowBackground(Theme.surface)
                    }
                    SetListSections(title: mode == .giveaway ? "The item leaves your Inventory" : "Pick an item", items: items, list: "stream.pick", slug: \.group) { item in
                            Button {
                                if needsPrice {
                                    chosen = item
                                    ripShipAuction = false
                                    percent = mode == .auction ? Balance.auctionStartShare * 100 : mode == .ripShip ? 95 : 100
                                } else {
                                    onPick(item, item.market, false)
                                    dismiss()
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(item.name).foregroundStyle(Theme.text).lineLimit(2)
                                        if item.fakeKnown { Tag(text: "FAKE", color: .red) }
                                        if item.fromStore == true { Tag(text: "STORE", color: Theme.cyan) }
                                        Spacer()
                                        Text(item.quotedText).font(.caption.monospaced()).foregroundStyle(Theme.muted)
                                    }
                                    CostLine(item.id)
                                    if let block = caseBlock(item) { Text(block).font(.caption).foregroundStyle(Theme.orange) }
                                }
                            }
                            .disabled(caseBlock(item) != nil)
                    }
                }
            }
            .navyForm()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}

/// The end of the stream: peak viewers, tips, sales with fees, pulls, followers, and giveaways.
struct StreamSummaryView: View {
    @Environment(AppNav.self) private var nav
    @Environment(GameStore.self) private var store
    let session: StreamSession
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Stream over").font(.title2.bold())
                    Text("You were live for \(session.minute < 1 ? "0 minutes" : formatHours(ceil(session.minute / 15) / 4)).").font(.subheadline).foregroundStyle(Theme.muted)
                    HStack(spacing: 0) {
                        StatCell(label: "Peak viewers", value: "\(session.peakViewers)")
                        StatCell(label: "Tips", value: money(session.tips), color: Theme.green)
                        StatCell(label: "Followers", value: "\(session.followersGained >= 0 ? "+" : "")\(session.followersGained)",
                                 color: session.followersGained >= 0 ? Theme.green : Theme.orange)
                    }
                    if let id = session.breakID, let b = store.hostedBreak(id), let summary = b.summary {
                        BreakSummaryBox(item: b.itemName, summary: summary)
                        if !store.ordersToShip.isEmpty {
                            Button("Go to the ship queue") {
                                onDone()
                                nav.path.append(.shipQueue)
                            }
                            .buttonStyle(.borderedTap)
                        }
                    }
                    if !session.liveSold.isEmpty {
                        DetailBox(title: "Sold on Whatnot ·\u{00A0}\(session.liveSold.count)") {
                            ForEach(Array(session.liveSold.enumerated()), id: \.offset) { _, s in
                                HStack {
                                    Text(s.name).font(.subheadline).lineLimit(1)
                                    Spacer()
                                    Text("\(money(s.price)) ·\u{00A0}fees \(money(s.fees))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                                }
                            }
                            Text("Total \(money(session.soldTotal)), fees and shipping \(money(session.feesTotal)).").font(.caption.monospacedDigit())
                        }
                    }
                    if !session.ripShipOrders.isEmpty {
                        RipShipSummaryBox(session: session) {
                            onDone()
                            nav.path.append(.shipQueue)
                        }
                    }
                    if !session.pulls.isEmpty {
                        DetailBox(title: "Pulls ·\u{00A0}\(session.pulls.count) hits") {
                            ForEach(session.pulls.sorted(byKey: \.seen, by: >).prefix(8)) { card in
                                HStack {
                                    Text(card.name).font(.subheadline).lineLimit(1)
                                    Spacer()
                                    Text(card.seenText).font(.caption.monospaced()).foregroundStyle(Theme.muted)
                                }
                            }
                        }
                    }
                    if !session.giveaways.isEmpty {
                        DetailBox(title: "Giveaways") {
                            ForEach(Array(session.giveaways.enumerated()), id: \.offset) { _, g in
                                HStack {
                                    Text(g.name).font(.subheadline).lineLimit(1)
                                    Spacer()
                                    Text("+\(g.followers) followers").font(.caption.monospacedDigit()).foregroundStyle(Theme.green)
                                }
                            }
                        }
                    }
                    Text("\(session.tipCount) tip\(session.tipCount == 1 ? "" : "s") ·\u{00A0}the tips are in Finances.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                .padding(16)
            }
            Button(action: onDone) { Text("Done").frame(maxWidth: .infinity) }
                .primaryButton()
                .controlSize(.large)
                .padding(16)
        }
    }
}

/// Setup: the length, the items, and the start (now, or a later day) (docs/08-ui-direction.md, 5. Live stream).
struct StreamSetupView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @Environment(\.dismiss) private var dismiss
    /// Today's scheduled plan, when the setup opens for it.
    var plan: StreamPlan?
    @State private var hours = Balance.streamHours[0]
    @State private var chosen: Set<UUID> = []
    /// The chosen items that the player marked for Rip & Ship.
    @State private var ripShip: Set<UUID> = []
    @State private var later = false
    @State private var day = 0
    @State private var startHour = 19.0

    var body: some View {
        let stock = store.streamStock
        NavigationStack {
            Form {
                Section("Length") {
                    Picker("Hours", selection: $hours) {
                        ForEach(Balance.streamHours, id: \.self) { Text(formatHours($0)).tag($0) }
                    }
                    .adaptiveSegmented()
                    Text("End early and the unused hours go back to the day. A rip on stream takes about \(Int(Balance.streamRipMinutesPerPack)) minutes a pack.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                .listRowBackground(Theme.surface)
                if plan == nil {
                    Section("When") {
                        Picker("When", selection: $later) {
                            Text("Now").tag(false)
                            Text("A later day").tag(true)
                        }
                        .adaptiveSegmented()
                        if later {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(1...14, id: \.self) { offset in
                                        let d = store.day + offset
                                        let free = store.freeHours(on: d)
                                        let taken = store.data.streams.contains { $0.day == d }
                                        Button {
                                            day = d
                                            startHour = d % 7 < 5 && store.job != nil ? 19 : 10
                                        } label: {
                                            VStack(spacing: 2) {
                                                Text(String(GameStore.weekdays[d % 7].prefix(3))).font(.caption.weight(.semibold))
                                                Text("D\(d + 1)").font(.caption2.monospaced())
                                                Text(free >= hours ? "\(formatHours(free)) free" : "no").font(.caption2).foregroundStyle(free >= hours ? Theme.green : Theme.orange)
                                            }
                                            .frame(width: 60, height: 56)
                                            .background(day == d ? Theme.cyan.opacity(0.2) : Theme.background)
                                            .overlay(Rectangle().stroke(day == d ? Theme.cyan : Theme.line))
                                        }
                                        .buttonStyle(.plain)
                                        .disabled(free < hours || taken)
                                    }
                                }
                            }
                            if day > store.day {
                                Picker("Start", selection: $startHour) {
                                    ForEach(startOptions(day), id: \.self) { Text(GameStore.clock($0)).tag($0) }
                                }
                                Text("Followers see a scheduled stream, so more come. Miss it, and it costs followers and authenticity.")
                                    .font(.caption).foregroundStyle(Theme.muted)
                            } else {
                                Text("Pick a day. A day with a booked show is blocked.").font(.caption).foregroundStyle(Theme.muted)
                            }
                        } else if let block = store.streamBlock(hours: hours) {
                            Text(block).foregroundStyle(Theme.orange)
                        } else if let start = store.slot(for: hours, at: store.streamPlace) {
                            Text("Starts at \(GameStore.clock(start))\(store.location == .home ? "" : " · \(store.driveNote(to: .home)) home first").").font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                    .listRowBackground(Theme.surface)
                }
                if stock.isEmpty {
                    Section("Bring ·\u{00A0}0 of 0") { Text("You have nothing free to bring. PC items, master set cards, and listed items stay home.").foregroundStyle(Theme.muted) }
                        .listRowBackground(Theme.surface)
                }
                SetListSections(title: "Bring ·\u{00A0}\(chosen.count) of \(stock.count)", items: stock, list: "stream.bring", slug: \.group) { item in
                        HStack {
                            Image(systemName: chosen.contains(item.id) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(chosen.contains(item.id) ? Theme.cyan : Theme.muted)
                            Text(item.name).foregroundStyle(Theme.text).lineLimit(2)
                            if item.sealed { Tag(text: "SEALED") }
                            if item.fromStore == true { Tag(text: "STORE", color: Theme.cyan) }
                            Spacer()
                            Text(item.quotedText).font(.caption.monospaced()).foregroundStyle(Theme.muted)
                            if chosen.contains(item.id), item.sealed, store.followerTier >= 1, store.ripShipBlock(item.id) == nil {
                                Button {
                                    if ripShip.contains(item.id) { ripShip.remove(item.id) } else { ripShip.insert(item.id) }
                                } label: {
                                    Text("R&S")
                                        .font(.system(size: 11, weight: .bold))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 3)
                                        .foregroundStyle(ripShip.contains(item.id) ? Color.black : Theme.cyan)
                                        .background(ripShip.contains(item.id) ? Theme.cyan : Theme.cyan.opacity(0.15))
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel("Rip and Ship \(item.name)")
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if chosen.contains(item.id) {
                                chosen.remove(item.id)
                                ripShip.remove(item.id)
                            } else {
                                chosen.insert(item.id)
                            }
                        }
                }
                Section {
                    if store.data.ripShip.ripShipClosed {
                        Text("Whatnot ended your Rip & Ship access.").font(.caption).foregroundStyle(Theme.orange)
                    } else if store.whatnotBanned {
                        Text("Whatnot banned you until day \((store.data.ripShip.bannedUntil ?? 0) + 1).").font(.caption).foregroundStyle(Theme.orange)
                    } else {
                        Text("Rip & Ship: one viewer buys the whole product. You open it on stream. Every card ships to that viewer. Whatnot takes 8% plus 2.9% and $0.30.")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                }
                .listRowBackground(Theme.surface)
            }
            .navyForm()
            .navigationTitle(plan == nil ? "Go live" : "Your scheduled stream")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    if later, plan == nil {
                        Button("Schedule") {
                            store.scheduleStream(day: day, startHour: startHour, hours: hours, itemIDs: Array(chosen),
                                                 ripShipIDs: Array(ripShip.intersection(chosen)))
                            dismiss()
                        }
                        .disabled(day <= store.day)
                    } else {
                        Button("Go live") {
                            if let session = store.startStream(hours: hours, itemIDs: Array(chosen), scheduled: plan != nil,
                                                               ripShipIDs: Array(ripShip.intersection(chosen))) {
                                dismiss()
                                nav.stream = StreamCover(session: session)
                            }
                        }
                        .disabled(store.streamBlock(hours: hours) != nil)
                    }
                }
            }
            .onAppear {
                if let plan {
                    hours = plan.hours
                    chosen = Set(plan.itemIDs).intersection(stock.map(\.id))
                    ripShip = Set(plan.ripShipIDs ?? []).intersection(chosen)
                }
            }
        }
    }

    private func startOptions(_ d: Int) -> [Double] {
        var out: [Double] = []
        var h = Balance.dayStart
        while h + hours <= Balance.dayEnd {
            let inShift = d % 7 < 5 && store.job != nil && h < Balance.workEnd && h + hours > Balance.workStart
            if !inShift { out.append(h) }
            h += 1
        }
        return out
    }
}

/// One chat line. A tip, a bid, or a buy glows in its color for a moment when it comes in.
private struct ChatRow: View {
    let line: ChatLine
    let icon: String
    let color: Color
    @State private var glow = false

    private var stands: Bool { line.kind == .tip || line.kind == .bid || line.kind == .buy }

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: icon).font(.caption2).foregroundStyle(color).frame(width: 14).padding(.top, 2)
            Text(line.text).font(.caption).foregroundStyle(line.kind == .chat ? Theme.text : color)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 2)
        .padding(.horizontal, 4)
        .background(color.opacity(glow ? 0.22 : 0), in: RoundedRectangle(cornerRadius: 4))
        .onAppear {
            guard stands, !Anim.reduced else { return }
            glow = true
            withAnimation(.easeOut(duration: 1.2).delay(0.2)) { glow = false }
        }
    }
}
