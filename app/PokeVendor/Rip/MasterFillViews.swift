import SwiftUI

/// "New to the master set": the cards of a fill fly into the binder one by one (docs/60-master-set-challenges.md). Each card
/// gives a haptic tick. A binder that completes plays the celebration ring and a bigger haptic. It has no sound and no
/// full-screen flash. With Reduce Motion, the cards go in at once.
struct MasterFillReview: View {
    let fill: BinderFill
    /// The cards that show as pictures. A longer list only counts up.
    private static let shownMax = 12
    @State private var flown = 0
    @State private var pulse = false
    @State private var done = false
    @State private var cardFrames: [Int: CGRect] = [:]
    @State private var binderFrame: CGRect = .zero

    private var shown: [FilledCard] { Array(fill.added.prefix(Self.shownMax)) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("NEW TO THE MASTER SET")
                    .font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                Spacer()
                Text("+\(fill.added.count)").font(.caption.monospacedDigit().weight(.semibold)).foregroundStyle(Theme.green)
            }
            // The cards fly out of the grid. When the last one is in the binder, the empty space closes.
            if !done {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 56), spacing: 8)], spacing: 8) {
                    ForEach(Array(shown.enumerated()), id: \.element.id) { i, card in cell(i, card) }
                }
                .transition(.opacity)
                if fill.added.count > Self.shownMax {
                    Text("and \(fill.added.count - Self.shownMax) more").font(.caption).foregroundStyle(Theme.muted)
                }
            }
            binderBar
            if done, fill.completed {
                HStack(spacing: 10) {
                    CelebrationRing(icon: "checkmark.seal.fill", color: CelebrationRing.gold, size: 56)
                    Text("Master set complete.").font(.subheadline.weight(.semibold))
                }
            }
        }
        .coordinateSpace(name: "fill")
        .padding(12)
        .background(Theme.background)
        .framed()
        .task { await play() }
    }

    private func cell(_ i: Int, _ card: FilledCard) -> some View {
        let gone = flown > i
        return VStack(spacing: 2) {
            RemoteCardImage(url: card.image.flatMap(URL.init(string:)), name: card.name)
                .aspectRatio(63.0 / 88.0, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 3))
            Text(card.detail).font(.system(size: 9, design: .monospaced)).foregroundStyle(Theme.muted).lineLimit(1)
        }
        // Each frame write draws the whole review again, so a card keeps the first frame it gets.
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("fill")) } action: { if cardFrames[i] == nil, $0.width > 0 { cardFrames[i] = $0 } }
        .offset(gone ? offset(i) : .zero)
        .scaleEffect(gone ? 0.2 : 1)
        .opacity(gone ? 0 : 1)
    }

    /// The move from a card to the middle of the binder bar.
    private func offset(_ i: Int) -> CGSize {
        guard let frame = cardFrames[i], binderFrame != .zero else { return .zero }
        return CGSize(width: binderFrame.midX - frame.midX, height: binderFrame.midY - frame.midY)
    }

    private var binderBar: some View {
        let have = fill.haveBefore + min(flown, fill.added.count)
        return HStack(spacing: 10) {
            Image(systemName: "books.vertical.fill").foregroundStyle(Theme.cyan).font(.title3)
            VStack(alignment: .leading, spacing: 4) {
                Text(fill.name).font(.subheadline.weight(.semibold)).lineLimit(2)
                ProgressView(value: Double(have), total: Double(max(1, fill.total))).tint(Theme.green)
            }
            Text("\(have) of \(fill.total)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
        }
        .padding(10)
        .background(Theme.surface)
        .framed()
        // Measured before the pulse: a scale changes the frame on each animation step, and each change drew the
        // whole review again.
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("fill")) } action: { binderFrame = $0 }
        .scaleEffect(pulse ? 1.04 : 1)
    }

    /// The cards fly one by one. A long list goes faster, so the whole review takes about five seconds at most.
    private func play() async {
        guard !done else { return }
        let n = fill.added.count
        if Anim.reduced {
            flown = n
            done = true
            return
        }
        let lead = 0.7
        try? await Task.sleep(for: .seconds(lead))
        let step = max(0.1, min(0.45, 5.0 / Double(max(n, 1))))
        for i in 0..<n {
            if Task.isCancelled { return }
            withAnimation(.easeIn(duration: min(0.45, step * 1.3))) { flown = i + 1 }
            Haptics.tick(0.6)
            withAnimation(.spring(response: 0.22, dampingFraction: 0.5)) { pulse = true }
            try? await Task.sleep(for: .seconds(step))
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { pulse = false }
        }
        withAnimation(.easeOut(duration: 0.3)) { done = true }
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

    private func refreshPlans() {
        let challenge = model.recording.contains(.masterSet) && model.challengeID != nil
        plans = model.hasNextPack && challenge ? [] : store.masterFillPlans(ripID: model.ripID)
        hits = model.masterHitList
    }

    var body: some View {
        let challenge = model.recording.contains(.masterSet) && model.challengeID != nil
        VStack(alignment: .leading, spacing: 10) {
            if !hits.isEmpty { hitList }
            if let fill = model.masterFill {
                MasterFillReview(fill: fill)
            } else if challenge, model.masterFillDone {
                Text("Nothing in this rip was new to the master set.").font(.caption).foregroundStyle(Theme.muted)
            }
            ForEach(model.appliedFills) { MasterFillReview(fill: $0) }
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
