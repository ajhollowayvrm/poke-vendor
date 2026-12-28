import SwiftUI

/// "New to the master set": one 9-pocket page of the binder, and the new cards fly into their own slots one by one
/// (docs/60-master-set-challenges.md). The cards that the binder has already show around them. A new card on another page
/// turns the page. Each card gives a haptic tick. A binder that completes plays the celebration ring and a bigger haptic.
/// It has no sound and no full-screen flash. With Reduce Motion, the cards go in at once.
struct MasterFillReview: View {
    @Environment(GameStore.self) private var store
    /// The fills of one binder, oldest first. One box shows all of them.
    let fills: [BinderFill]
    /// The rip that remembers which fills flew already. Nil in a debug route.
    var model: RipModel?
    private static let perPage = 9
    /// More new cards or page turns than this go in with no flight, so the review stays short.
    private static let flownMax = 24
    private static let turnMax = 5
    private static let gap: CGFloat = 6
    private static let edge: CGFloat = 10
    /// The strip at the left of the page that holds the rings.
    private static let ringStrip: CGFloat = 14
    /// The pages of the binder, as the review needs them. It is built once, not in the body.
    @State private var sheet: Sheet?
    /// The new cards that are in the binder. Nil before the first play.
    @State private var placed: Int?
    @State private var shown = 0
    /// The page that turns and its angle: 0 is flat, -90 stands on its edge.
    @State private var turning: (page: Int, angle: Double)?
    @State private var bump = false
    @State private var width: CGFloat = 320

    private struct Sheet {
        /// The new cards, in the order that they fly, each with its slot.
        var new: [(card: FilledCard, slot: Int)] = []
        /// The cards that the binder had before this review, by slot.
        var old: [Int: (name: String, image: String?)] = [:]
        /// The number of the print of each slot.
        var numbers: [String] = []
        var pages: Int { max(1, (numbers.count + 8) / 9) }
    }

    private var total: Int { fills.reduce(0) { $0 + $1.added.count } }
    private var alreadyPlaced: Int {
        fills.filter { model?.playedFills.contains($0.id) == true }.reduce(0) { $0 + $1.added.count }
    }
    private var count: Int { placed ?? alreadyPlaced }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("NEW TO THE MASTER SET")
                    .font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                Spacer()
                if let sheet {
                    Text("Page \(shown + 1) of \(sheet.pages)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
                Text("+\(total)").font(.caption.monospacedDigit().weight(.semibold)).foregroundStyle(Theme.green)
                    .contentTransition(.numericText())
            }
            binder
            binderBar
            if count >= total, fills.contains(where: \.completed) {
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

    private var cardWidth: CGFloat { max(20, (width - Self.ringStrip - 2 * Self.edge - 2 * Self.gap) / 3) }
    private var cardHeight: CGFloat { cardWidth * 88 / 63 }
    private var height: CGFloat { 3 * cardHeight + 2 * Self.gap + 2 * Self.edge }

    /// The middle of a pocket on the page, row by row.
    private func center(_ pocket: Int) -> CGPoint {
        CGPoint(x: Self.ringStrip + Self.edge + cardWidth / 2 + CGFloat(pocket % 3) * (cardWidth + Self.gap),
                y: Self.edge + cardHeight / 2 + CGFloat(pocket / 3) * (cardHeight + Self.gap))
    }

    private var binder: some View {
        ZStack(alignment: .topLeading) {
            // While a page turns, this is the page under it.
            page(shown).id(shown)
            if let turning {
                page(turning.page)
                    .rotation3DEffect(.degrees(turning.angle), axis: (0, 1, 0), anchor: .leading, perspective: 0.45)
                    .zIndex(1)
            }
            BinderRings()
                .frame(width: BinderLayout.spine + 8, height: height)
                .offset(x: -(BinderLayout.spine + 8) / 2 + 4)
                .zIndex(2)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }

    private func page(_ number: Int) -> some View {
        let first = number * Self.perPage
        return ZStack {
            BinderLeaf()
            ForEach(0..<Self.perPage, id: \.self) { pocket in
                emptyPocket(first + pocket).position(center(pocket))
            }
            if let sheet {
                ForEach(0..<Self.perPage, id: \.self) { pocket in
                    if let card = sheet.old[first + pocket] {
                        RemoteCardImage(url: card.image.flatMap(URL.init(string:)), name: card.name)
                            .frame(width: cardWidth, height: cardHeight)
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                            .position(center(pocket))
                    }
                }
                ForEach(Array(sheet.new.enumerated()).filter { $0.element.slot / Self.perPage == number }, id: \.element.card.id) { i, new in
                    let at = center(new.slot % Self.perPage)
                    BinderPocket(card: new.card, isIn: i < count, size: CGSize(width: cardWidth, height: cardHeight),
                                 // Each card starts big, above the page, as if from the hand.
                                 from: CGSize(width: width / 2 - at.x, height: -at.y - 24))
                        .position(at)
                        .zIndex(i == count - 1 ? 2 : 1)
                }
            }
        }
        .frame(width: width, height: height)
    }

    /// The dashed pocket, with the number of the print that goes there.
    @ViewBuilder private func emptyPocket(_ slot: Int) -> some View {
        if let sheet, slot >= sheet.numbers.count {
            Color.clear.frame(width: cardWidth, height: cardHeight)
        } else {
            RoundedRectangle(cornerRadius: 5)
                .strokeBorder(Theme.muted.opacity(0.25), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                .frame(width: cardWidth, height: cardHeight)
                .overlay {
                    Text(sheet?.numbers[slot] ?? "").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted.opacity(0.6))
                }
        }
    }

    private var binderBar: some View {
        let last = fills.last
        let have = max(0, (last?.haveAfter ?? 0) - (total - count))
        let size = last?.total ?? 0
        return HStack(spacing: 10) {
            Image(systemName: "books.vertical.fill").foregroundStyle(Theme.cyan).font(.title3)
                .scaleEffect(bump ? 1.3 : 1)
            VStack(alignment: .leading, spacing: 4) {
                Text(last?.name ?? "").font(.subheadline.weight(.semibold)).lineLimit(2)
                ProgressView(value: Double(min(have, size)), total: Double(max(1, size))).tint(Theme.green)
            }
            Text("\(have) of \(size)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                .contentTransition(.numericText())
        }
    }

    /// The slots of the binder in its own order, with the old and the new cards in them.
    private func load() -> Sheet {
        guard let ref = fills.last?.ref else { return Sheet() }
        let slots = store.huntSlotList(ref)
        var index = Dictionary(slots.enumerated().map { ($0.element.key, $0.offset) }, uniquingKeysWith: { a, _ in a })
        var sheet = Sheet(numbers: slots.map(\.print.num))
        for fill in fills {
            var found: [(card: FilledCard, slot: Int)] = []
            for card in fill.added {
                // A card with no slot in the list gets a pocket after the last one, so it still shows.
                if index[card.slotKey] == nil {
                    index[card.slotKey] = sheet.numbers.count
                    sheet.numbers.append("")
                }
                found.append((card, index[card.slotKey] ?? 0))
            }
            sheet.new += found.sorted { $0.slot < $1.slot }
        }
        let new = Set(sheet.new.map(\.slot))
        for card in store.binderCards(ref) {
            let key = if case .set(let slug) = ref { Pokedex.slotKey(card.print, slug: slug) } else { store.pokemonSlotKey(card) }
            if let slot = index[key], !new.contains(slot) { sheet.old[slot] = (card.print.name, card.print.image) }
        }
        return sheet
    }

    // MARK: The flight

    private func play() async {
        let built = load()
        sheet = built
        let pages = built.new.map { $0.slot / Self.perPage }
        let n = pages.count
        let start = min(n, max(placed ?? 0, alreadyPlaced))
        model?.playedFills.formUnion(fills.map(\.id))
        turning = nil
        guard start < n, !Anim.reduced else {
            placed = n
            shown = pages.last ?? 0
            return
        }
        placed = start
        shown = pages[max(0, start - 1)]
        try? await Task.sleep(for: .seconds(0.5))
        let step = max(0.16, min(0.4, 5.0 / Double(min(n - start, Self.flownMax))))
        var turns = 0
        var i = start
        while i < n, i - start < Self.flownMax {
            if Task.isCancelled { return }
            if pages[i] != shown {
                if turns == Self.turnMax { break }
                turns += 1
                await turnPage(to: pages[i])
            }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.68)) { placed = i + 1 }
            i += 1
            try? await Task.sleep(for: .seconds(step))
            // The tick and the bump come as the card lands.
            Haptics.tick(0.7)
            withAnimation(.spring(response: 0.18, dampingFraction: 0.45)) { bump = true }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7).delay(0.12)) { bump = false }
        }
        if Task.isCancelled { return }
        if i < n {
            withAnimation(.easeOut(duration: 0.4)) {
                placed = n
                shown = pages[n - 1]
            }
        }
        if fills.contains(where: \.completed) { Haptics.celebrate() }
    }

    /// A later page: the open page lifts off to the left. An earlier page: it comes back down on top.
    private func turnPage(to next: Int) async {
        try? await Task.sleep(for: .seconds(0.3))
        let forward = next > shown
        turning = forward ? (shown, 0) : (next, -90)
        if forward { shown = next }
        Haptics.tick(0.4)
        // One frame with the page in place, so the turn has a start.
        try? await Task.sleep(for: .seconds(0.03))
        withAnimation(.easeInOut(duration: 0.4)) { turning?.angle = forward ? -90 : 0 }
        try? await Task.sleep(for: .seconds(0.4))
        shown = next
        turning = nil
        // The pockets of the new page must exist before a card flies in.
        try? await Task.sleep(for: .seconds(0.05))
    }
}

/// One card of the binder. Out of the binder it is big, tilted, and clear. It lands with a shine and a green ring.
private struct BinderPocket: View {
    let card: FilledCard
    let isIn: Bool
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
                    .opacity(isIn ? 1 : 0)
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: 5))
            .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Theme.green, lineWidth: 2).opacity(isIn ? 1 : 0))
            .shadow(color: Theme.green.opacity(isIn && !landed ? 0.9 : 0), radius: 10)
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
