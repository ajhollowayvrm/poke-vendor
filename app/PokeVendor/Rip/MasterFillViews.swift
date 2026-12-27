import SwiftUI

/// "New to the master set": an open binder, and the new cards fly into its pockets one by one
/// (docs/60-master-set-challenges.md). A full spread turns its page. Each card gives a haptic tick. A binder that completes
/// plays the celebration ring and a bigger haptic. It has no sound and no full-screen flash. With Reduce Motion, the cards go
/// in at once.
struct MasterFillReview: View {
    /// The fills of one binder, oldest first. One box shows all of them.
    let fills: [BinderFill]
    /// The rip that remembers which fills flew already. Nil in a debug route.
    var model: RipModel?
    /// Two pages of 2 by 2 pockets.
    private static let perSpread = 8
    /// More new cards than this go in with no flight, so the review stays short.
    private static let flownMax = 24
    /// The cards that are in the binder. Nil before the first play.
    @State private var placed: Int?
    @State private var spread: Int?
    /// The angle of the page that turns: 0 is flat on the right, -180 is flat on the left.
    @State private var turn: Double?
    /// The page that turns passed the middle, so its blank back shows.
    @State private var turnedOver = false
    @State private var bump = false
    @State private var width: CGFloat = 320

    private var cards: [FilledCard] { fills.flatMap(\.added) }
    private var alreadyPlaced: Int {
        fills.filter { model?.playedFills.contains($0.id) == true }.reduce(0) { $0 + $1.added.count }
    }
    private var count: Int { placed ?? alreadyPlaced }
    private var page: Int { spread ?? max(0, alreadyPlaced - 1) / Self.perSpread }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("NEW TO THE MASTER SET")
                    .font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                Spacer()
                Text("+\(cards.count)").font(.caption.monospacedDigit().weight(.semibold)).foregroundStyle(Theme.green)
                    .contentTransition(.numericText())
            }
            binder
            binderBar
            if count >= cards.count, fills.contains(where: \.completed) {
                HStack(spacing: 10) {
                    CelebrationRing(icon: "checkmark.seal.fill", color: CelebrationRing.gold, size: 56)
                    Text("Master set complete.").font(.subheadline.weight(.semibold))
                }
            }
        }
        .padding(12)
        .background(Theme.background)
        .framed()
        .task(id: fills.map(\.id)) { await play() }
    }

    // MARK: The binder

    private static let edge: CGFloat = 8
    private static let gap: CGFloat = 5
    private static let spine: CGFloat = 18

    private var cardWidth: CGFloat { max(20, (width - 2 * Self.edge - 2 * Self.gap - Self.spine) / 4) }
    private var cardHeight: CGFloat { cardWidth * 88 / 63 }
    private var height: CGFloat { 2 * cardHeight + Self.gap + 2 * Self.edge }
    private var pageWidth: CGFloat { (width - Self.spine) / 2 }

    /// The middle of a pocket. Pockets 0 to 3 are on the left page.
    private func center(_ slot: Int) -> CGPoint {
        let column = (slot % 2) + (slot / 4) * 2
        let x = Self.edge + cardWidth / 2 + CGFloat(column) * (cardWidth + Self.gap)
            + (column >= 2 ? Self.spine - Self.gap : 0)
        let y = Self.edge + cardHeight / 2 + CGFloat((slot % 4) / 2) * (cardHeight + Self.gap)
        return CGPoint(x: x, y: y)
    }

    private var binder: some View {
        let first = page * Self.perSpread
        return ZStack {
            HStack(spacing: Self.spine) {
                leaf
                leaf
            }
            rings
            ForEach(0..<Self.perSpread, id: \.self) { slot in
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(Theme.muted.opacity(0.25), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .frame(width: cardWidth, height: cardHeight)
                    .position(center(slot))
            }
            // While a page turns, the right cards are on that page.
            ForEach(Array(cards.enumerated().dropFirst(first).prefix(turn == nil ? Self.perSpread : 4)), id: \.element.id) { i, card in
                let slot = i - first
                BinderPocket(card: card, isIn: i < count, isNew: i >= alreadyPlaced || placed != nil,
                             size: CGSize(width: cardWidth, height: cardHeight),
                             // Each card starts big, above the spine, as if from the hand.
                             from: CGSize(width: width / 2 - center(slot).x, height: -center(slot).y - 24))
                    .position(center(slot))
                    .zIndex(i == count - 1 ? 2 : 1)
            }
            if let turn {
                leaf
                    .overlay(Theme.cyan.opacity(0.10))
                    .overlay { if !turnedOver { turningCards(first) } }
                    .frame(width: pageWidth)
                    .rotation3DEffect(.degrees(turn), axis: (0, 1, 0), anchor: .leading, anchorZ: 0, perspective: 0.45)
                    .offset(x: (pageWidth + Self.spine) / 2)
                    .zIndex(3)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }

    /// The right page's cards, on the front of the page that turns.
    private func turningCards(_ first: Int) -> some View {
        ForEach(4..<Self.perSpread, id: \.self) { slot in
            if first + slot < count {
                let card = cards[first + slot]
                RemoteCardImage(url: card.image.flatMap(URL.init(string:)), name: card.name)
                    .frame(width: cardWidth, height: cardHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .position(x: center(slot).x - pageWidth - Self.spine, y: center(slot).y)
            }
        }
    }

    private var leaf: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(Theme.surface)
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.cyan.opacity(0.35), lineWidth: 1))
    }

    private var rings: some View {
        VStack {
            ForEach(0..<3, id: \.self) { _ in
                Spacer()
                Capsule().fill(Theme.muted.opacity(0.7)).frame(width: Self.spine + 8, height: 5)
                Spacer()
            }
        }
    }

    private var binderBar: some View {
        let last = fills.last
        let have = max(0, (last?.haveAfter ?? 0) - (cards.count - count))
        let total = last?.total ?? 0
        return HStack(spacing: 10) {
            Image(systemName: "books.vertical.fill").foregroundStyle(Theme.cyan).font(.title3)
                .scaleEffect(bump ? 1.3 : 1)
            VStack(alignment: .leading, spacing: 4) {
                Text(last?.name ?? "").font(.subheadline.weight(.semibold)).lineLimit(2)
                ProgressView(value: Double(min(have, total)), total: Double(max(1, total))).tint(Theme.green)
            }
            Text("\(have) of \(total)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                .contentTransition(.numericText())
        }
    }

    // MARK: The flight

    private func play() async {
        let n = cards.count
        let start = min(n, max(placed ?? 0, alreadyPlaced))
        model?.playedFills.formUnion(fills.map(\.id))
        turn = nil
        guard start < n, !Anim.reduced else {
            placed = n
            spread = max(0, n - 1) / Self.perSpread
            return
        }
        placed = start
        spread = max(0, start - 1) / Self.perSpread
        try? await Task.sleep(for: .seconds(0.5))
        let end = min(n, start + Self.flownMax)
        let step = max(0.16, min(0.4, 5.0 / Double(end - start)))
        for i in start..<end {
            if Task.isCancelled { return }
            if i / Self.perSpread != page { await turnPage(to: i / Self.perSpread) }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.68)) { placed = i + 1 }
            try? await Task.sleep(for: .seconds(step))
            // The tick and the bump come as the card lands.
            Haptics.tick(0.7)
            withAnimation(.spring(response: 0.18, dampingFraction: 0.45)) { bump = true }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7).delay(0.12)) { bump = false }
        }
        if Task.isCancelled { return }
        if end < n {
            withAnimation(.easeOut(duration: 0.4)) {
                placed = n
                spread = (n - 1) / Self.perSpread
            }
        }
        if fills.contains(where: \.completed) { Haptics.celebrate() }
    }

    /// The right page turns over to the left, and the next spread is under it.
    private func turnPage(to next: Int) async {
        try? await Task.sleep(for: .seconds(0.3))
        turnedOver = false
        turn = 0
        Haptics.tick(0.4)
        withAnimation(.easeIn(duration: 0.25)) { turn = -90 }
        try? await Task.sleep(for: .seconds(0.25))
        turnedOver = true
        withAnimation(.easeOut(duration: 0.25)) { turn = -180 }
        try? await Task.sleep(for: .seconds(0.25))
        spread = next
        turn = nil
    }
}

/// One card of the binder. Out of the binder it is big, tilted, and clear. It lands with a shine and a green ring.
private struct BinderPocket: View {
    let card: FilledCard
    let isIn: Bool
    /// A card that was in the binder before this review has no ring and no shine.
    let isNew: Bool
    let size: CGSize
    let from: CGSize
    @State private var landed = false

    var body: some View {
        RemoteCardImage(url: card.image.flatMap(URL.init(string:)), name: card.name)
            .frame(width: size.width, height: size.height)
            .overlay {
                LinearGradient(colors: [.clear, .white.opacity(0.55), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: size.width * 0.6)
                    .rotationEffect(.degrees(18))
                    .offset(x: landed ? size.width : -size.width)
                    .opacity(isNew && isIn ? 1 : 0)
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Theme.green, lineWidth: 2).opacity(isNew && isIn ? 1 : 0))
            .shadow(color: Theme.green.opacity(isNew && isIn && !landed ? 0.9 : 0), radius: 10)
            .rotation3DEffect(.degrees(isIn ? 0 : 55), axis: (1, 0.6, 0))
            .rotationEffect(.degrees(isIn ? 0 : -16))
            .scaleEffect(isIn ? 1 : 1.9)
            .offset(isIn ? .zero : from)
            .opacity(isIn ? 1 : 0)
            .onChange(of: isIn) {
                if isIn { withAnimation(.easeOut(duration: 0.55).delay(0.22)) { landed = true } }
            }
            .onAppear { if isIn { landed = true } }
            .accessibilityLabel(card.name)
    }
}

/// The master set part of a rip summary. A master set challenge rip fills its binder by itself. Any other rip offers "Add N to
/// <master set>" for each started master set that the cards fill.
struct MasterFillBox: View {
    @Environment(GameStore.self) private var store
    let model: RipModel
    /// The offers, computed once when the box appears and again after a fill. The body only reads them, because the
    /// rip animations run the body many times for each second (memory: project_view_performance).
    @State private var plans: [BinderPlan] = []
    @State private var hits: [RipMasterHit] = []

    /// The binders that the fills of this rip went into, in the order of the first fill.
    private var filledBinders: [BinderRef] {
        var out: [BinderRef] = []
        for fill in model.appliedFills where !out.contains(fill.ref) { out.append(fill.ref) }
        return out
    }

    private func refreshPlans() {
        let challenge = model.recording.contains(.masterSet) && model.challengeID != nil
        plans = model.hasNextPack && challenge ? [] : store.masterFillPlans(ripID: model.ripID)
        hits = model.masterHitList
    }

    var body: some View {
        let challenge = model.recording.contains(.masterSet) && model.challengeID != nil
        VStack(alignment: .leading, spacing: 10) {
            if !hits.isEmpty { hitList }
            if challenge, model.masterFillDone, model.appliedFills.isEmpty {
                Text("Nothing in this rip was new to the master set.").font(.caption).foregroundStyle(Theme.muted)
            }
            // One binder for each master set, however many fills the rip ran.
            ForEach(filledBinders, id: \.self) { ref in
                MasterFillReview(fills: model.appliedFills.filter { $0.ref == ref }, model: model)
            }
            if !plans.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(plans) { plan in
                        Button {
                            if let fill = store.applyFill(plan) { model.appliedFills.append(fill) }
                            refreshPlans()
                        } label: {
                            Label("Add \(plan.count) to \(plans.count == 1 ? "master set" : plan.name)", systemImage: "books.vertical").frame(maxWidth: .infinity)
                        }
                        .primaryButton()
                        .controlSize(.regular)
                    }
                    Text(plans.count == 1 ? "Adds to \(plans[0].name). Skip it and the cards stay in Inventory." : "Skip it and the cards stay in Inventory.").font(.caption).foregroundStyle(Theme.muted)
                }
            }
        }
        .task {
            model.runMasterFill()
            refreshPlans()
        }
        // No refresh on `hasNextPack`: each pack gets a new summary, and its .task loads the offers. A refresh there ran
        // in the summary that was fading out, as the last pack loaded, and changed it mid-fade.
        .onChange(of: model.masterFillDone) { refreshPlans() }
    }

    private var hitList: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("Master set hits: \(hits.count)", systemImage: "books.vertical.fill")
                .font(.subheadline.weight(.bold)).foregroundStyle(MasterHitStyle.color)
            // A long list would push the Add button off the card.
            ForEach(hits.prefix(6)) { hit in
                Text("\(hit.name) ·\u{00A0}\(hit.binder)").font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
            }
            if hits.count > 6 { Text("+ \(hits.count - 6) more").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted) }
        }
    }
}
