import SwiftUI

/// The Tuesday card auction (docs/76-card-auction.md): pick what to sell, then bid lot by lot. The room moves about once a
/// second. Stepping out stops the clock, and the auction waits on the hub.
struct LiveAuctionView: View {
    @Environment(GameStore.self) private var store
    let onClose: () -> Void
    @State private var selling: [UUID] = []
    /// What the player can sell, dearest first.
    @State private var cards: [OwnedCard] = []
    @State private var sealed: [SealedItem] = []
    @State private var loaded = false
    /// The last words of the auctioneer.
    @State private var call = "Next lot!"
    /// Counts the bids, so the price pops on each one.
    @State private var bids = 0
    @State private var slam = false

    private static let beat = 1.15

    var body: some View {
        NavigationStack {
            Group {
                if let auction = store.liveAuction {
                    if !auction.started {
                        setup(auction)
                    } else if let lot = auction.lot {
                        bidding(auction, lot)
                    } else {
                        summary(auction)
                    }
                } else {
                    // The auction is gone (a new run): the cover closes by itself.
                    Color.clear.onAppear(perform: onClose)
                }
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Card auction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Step out", action: onClose) }
                ToolbarItem(placement: .confirmationAction) {
                    if store.liveAuction?.finished != true { Button("Leave") { leave() }.disabled(store.liveAuction?.leader == LiveAuction.you && store.liveAuction?.lot?.over == false) }
                }
            }
        }
    }

    private func leave() {
        store.leaveLiveAuction()
        onClose()
    }

    // MARK: Setup

    private func setup(_ auction: LiveAuction) -> some View {
        ScrollView {
            VStack(spacing: 14) {
                // The creators who appear at the auction today (Model/InfluencerAmbient.swift).
                AppearanceBox(spot: "auction")
                DetailBox(title: "Tonight") {
                    Text("\(auction.lots.count) lots come up, one by one. Bid against the room, and stop when it gets too dear.").font(.subheadline)
                    Text(auction.lots.prefix(6).map(\.title).joined(separator: ", ") + (auction.lots.count > 6 ? ", and more." : "."))
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                DetailBox(title: "Sell up to \(Balance.auctionConsignMax) items ·\u{00A0}\(selling.count) picked") {
                    Text("There is no lowest price. The highest bid wins, and the house takes \(Int(Balance.auctionConsignFee * 100))%.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    if loaded, cards.isEmpty, sealed.isEmpty {
                        Text("You have nothing worth \(money(Balance.auctionConsignMin)) or more at hand.").font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    if !sealed.isEmpty {
                        Text("SEALED").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                        SetSections(items: sealed, list: "auction.sealed", slug: \.setSlug) { s in
                            pick(s.id, s.name, detail: "Sealed", price: quoteText(store.seenPrice(of: s), spread: s.quoteSpread),
                                 image: SetLibrary.product(s.productID)?.image)
                        }
                    }
                    if !cards.isEmpty {
                        Text("CARDS").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                        SetSections(items: cards, list: "auction.cards", slug: \.setSlug) { c in
                            pick(c.id, c.print.name, detail: "\(c.grade?.label ?? c.condition.wear.rawValue) ·\u{00A0}\(c.print.listLine(c.setSlug))",
                                 price: quoteText(store.seenPrice(of: c), spread: c.quoteSpread), image: c.print.image)
                        }
                    }
                }
            }
            .padding(16)
        }
        // The lists sort by price, so the screen reads them once.
        .onAppear {
            cards = store.auctionConsignCards
            sealed = store.auctionConsignSealed
            loaded = true
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                Haptics.thunk()
                store.openLiveAuction(selling: selling)
            } label: {
                Text(selling.isEmpty ? "Take a seat" : "Hand over \(selling.count) and take a seat").frame(maxWidth: .infinity)
            }
            .primaryButton()
            .controlSize(.large)
            .padding(16)
            .background(Theme.background)
        }
    }

    private func pick(_ id: UUID, _ name: String, detail: String, price: String, image: String?) -> some View {
        let on = selling.contains(id)
        return Button {
            Haptics.select()
            if on { selling.removeAll { $0 == id } } else if selling.count < Balance.auctionConsignMax { selling.append(id) }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle").foregroundStyle(on ? Theme.cyan : Theme.muted)
                ProductImage(url: image, setName: name).frame(width: 32, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(name).font(.subheadline).foregroundStyle(Theme.text).lineLimit(1)
                    Text(detail).font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
                }
                Spacer(minLength: 4)
                Text(price).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
    }

    // MARK: Bidding

    private func bidding(_ auction: LiveAuction, _ lot: LiveLot) -> some View {
        let mine = auction.leader == LiveAuction.you
        return VStack(spacing: 12) {
            HStack {
                Text("Lot \(auction.index + 1) of \(auction.lots.count)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                Spacer()
                Text("You have \(money(store.spendable))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            picture(lot)
                .frame(maxHeight: .infinity)
                .id(lot.id)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity)))
            VStack(spacing: 4) {
                Text(lot.title).font(.title3.bold()).multilineTextAlignment(.center).lineLimit(2)
                Text(lot.detail).font(.caption).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                Text(lot.seen.map { "Worth about \(money($0))" } ?? "Nobody knows what it is worth").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                if lot.mine != nil { Tag(text: "YOUR ITEM", color: Theme.cyan) }
                if lot.mine == nil, let card = lot.card, card.grade == nil {
                    MasterHitLine(goods: .single(card.print, slug: card.setSlug, condition: card.condition))
                }
            }
            VStack(spacing: 2) {
                Text(money(auction.leader == nil ? lot.start : auction.bid))
                    .font(.system(size: 46, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(lot.over ? (lot.winner == LiveAuction.you || (lot.mine != nil && lot.price != nil) ? Theme.green : Theme.muted) : mine ? Theme.green : Theme.text)
                    .contentTransition(.numericText(value: auction.bid))
                    .scaleEffect(slam ? 1.18 : 1)
                    .phaseAnimator([1.0, 1.12, 1.0], trigger: bids) { view, scale in view.scaleEffect(Anim.reduced ? 1 : scale) } animation: { _ in .spring(response: 0.2, dampingFraction: 0.5) }
                Text(auction.leader.map { $0 == LiveAuction.you ? "You have the top bid" : "\($0) has the top bid" } ?? "Opening bid")
                    .font(.subheadline).foregroundStyle(mine ? Theme.green : Theme.muted)
            }
            hammer(auction, lot)
            controls(auction, lot)
        }
        .padding(16)
        .animation(Anim.of(.snappy(duration: 0.3)), value: auction.index)
        // One loop for each lot. It stops when the view goes away, so a step out stops the room.
        .task(id: lot.id) { await run(lot) }
    }

    private func run(_ lot: LiveLot) async {
        guard !lot.over else { return }
        call = "Who gives me \(money(lot.start))?"
        try? await Task.sleep(for: .seconds(Self.beat * 1.4))
        while !Task.isCancelled, store.liveAuction?.lot?.id == lot.id, store.liveAuction?.lot?.over == false {
            let wasMine = store.liveAuction?.leader == LiveAuction.you
            withAnimation(Anim.of(.snappy(duration: 0.25))) { show(store.auctionTick(), wasMine: wasMine) }
            try? await Task.sleep(for: .seconds(Self.beat))
        }
    }

    private func show(_ beat: AuctionBeat, wasMine: Bool) {
        switch beat {
        case .bid(let who):
            bids += 1
            call = "\(money(store.liveAuction?.bid ?? 0)) from \(who)!"
            // An outbid player feels it more than a bid between two others.
            if wasMine { Haptics.loss() } else { Haptics.tick(0.5) }
        case .count(let n):
            call = n == 1 ? "Going once..." : "Going twice..."
            Haptics.tap(n == 1 ? .light : .medium)
        case .sold(let who):
            call = who == LiveAuction.you ? "Sold, to you!" : "Sold to \(who)!"
            Haptics.thunk()
            if who == LiveAuction.you || store.liveAuction?.lot?.mine != nil { Haptics.celebrate() }
            withAnimation(Anim.of(.spring(response: 0.25, dampingFraction: 0.45))) { slam = true }
            Task {
                try? await Task.sleep(for: .seconds(0.35))
                withAnimation(Anim.of(.spring(response: 0.3, dampingFraction: 0.7))) { slam = false }
            }
        case .passed:
            call = "No bids. We move on."
        case .idle: break
        }
    }

    /// The auctioneer's words and the three lights: once, twice, sold.
    private func hammer(_ auction: LiveAuction, _ lot: LiveLot) -> some View {
        VStack(spacing: 8) {
            Text(call).font(.headline).contentTransition(.opacity)
            HStack(spacing: 10) {
                ForEach(1...3, id: \.self) { n in
                    Capsule().fill(auction.count >= n ? (n == 3 ? Theme.green : Theme.orange) : Theme.line).frame(width: 46, height: 6)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Theme.surface)
        .framed()
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private func controls(_ auction: LiveAuction, _ lot: LiveLot) -> some View {
        if lot.over {
            Button {
                Haptics.press()
                call = "Next lot!"
                store.nextAuctionLot()
            } label: {
                Text(auction.index + 1 < auction.lots.count ? "Next lot" : "See how you did").frame(maxWidth: .infinity)
            }
            .primaryButton()
            .controlSize(.large)
        } else {
            let block = store.auctionBidBlock
            VStack(spacing: 8) {
                Button { bid(jump: false) } label: {
                    Text(block ?? "Bid \(money(store.auctionNextBid))").frame(maxWidth: .infinity)
                }
                .primaryButton()
                .controlSize(.large)
                .disabled(block != nil)
                HStack(spacing: 8) {
                    Button { bid(jump: true) } label: { Text("Jump to \(money(store.auctionJumpBid))").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedTap)
                        .disabled(block != nil || !store.canAfford(store.auctionJumpBid))
                    Button {
                        Haptics.press()
                        store.skipAuctionLot()
                        call = store.liveAuction?.lot?.winner.map { "Sold to \($0)!" } ?? "No bids. We move on."
                    } label: { Text("Skip the lot").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedTap)
                        .tint(Theme.muted)
                        .disabled(auction.leader == LiveAuction.you)
                }
            }
        }
    }

    private func bid(jump: Bool) {
        guard store.auctionBid(jump: jump) else { return }
        bids += 1
        if jump { Haptics.thunk() } else { Haptics.tap(.medium) }
        call = "\(money(store.liveAuction?.bid ?? 0)) from you!"
    }

    @ViewBuilder private func picture(_ lot: LiveLot) -> some View {
        if let card = lot.card {
            CardFace(card: RipCard(print: card.print, energy: nil)).aspectRatio(63.0 / 88.0, contentMode: .fit)
        } else if let p = SetLibrary.product(lot.productID) {
            ProductImage(url: p.image, setName: p.name)
        } else {
            Image(systemName: "shippingbox.fill").resizable().scaledToFit().padding(50).foregroundStyle(Theme.orange)
        }
    }

    // MARK: Summary

    private func summary(_ auction: LiveAuction) -> some View {
        let won = auction.lots.filter { $0.winner == LiveAuction.you && $0.mine == nil }
        let mine = auction.lots.filter { $0.mine != nil }
        return ScrollView {
            VStack(spacing: 14) {
                DetailBox(title: "You won \(won.count)") {
                    if won.isEmpty { Text("Nothing tonight. The room paid too much.").font(.subheadline).foregroundStyle(Theme.muted) }
                    ForEach(won) { row($0) }
                }
                if !mine.isEmpty { DetailBox(title: "You sold") { ForEach(mine) { row($0) } } }
                Button { leave() } label: { Text("Go").frame(maxWidth: .infinity) }.primaryButton().controlSize(.large)
            }
            .padding(16)
        }
    }

    private func row(_ lot: LiveLot) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(lot.title).font(.subheadline).lineLimit(1)
                Text(lot.seen.map { "Worth about \(money($0))" } ?? "Mystery box").font(.caption).foregroundStyle(Theme.muted)
            }
            Spacer()
            Text(lot.price.map { money($0) } ?? "No bids").font(.subheadline.monospacedDigit().weight(.semibold)).foregroundStyle(lot.price == nil ? Theme.muted : Theme.green)
        }
        .padding(.vertical, 3)
    }
}
