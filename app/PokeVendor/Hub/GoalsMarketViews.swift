import SwiftUI

/// A market change as "+4%", "−2%", or "flat".
func marketPercent(_ change: Double) -> String {
    let value = Int((abs(change) * 100).rounded())
    return value == 0 ? "flat" : "\(change > 0 ? "+" : "−")\(value)%"
}

/// The moving market: the whole market, the news, and what moved in the player's stock (docs/05-pricing-and-market.md).
struct MarketView: View {
    @Environment(GameStore.self) private var store

    private struct Mover: Identifiable {
        let id: UUID
        let name: String
        let value: Double
        let change: Double
    }

    /// Slow: a trend for each card. The body reads it once.
    private var computeMovers: [Mover] {
        (store.data.raw + store.data.slabs)
            .filter { $0.market >= 5 }
            .map { Mover(id: $0.id, name: $0.print.name, value: $0.market, change: $0.print.trend()) }
            .sorted { abs($0.change) * $0.value > abs($1.change) * $1.value }
            .prefix(8).map { $0 }
    }

    var body: some View {
        let movers = computeMovers
        ScrollView {
            VStack(spacing: 14) {
                DetailBox(title: "The card market") {
                    HStack(spacing: 0) {
                        StatCell(label: "Against real prices", value: marketPercent(PriceCycle.index() - 1))
                        StatCell(label: "Last 4 weeks", value: marketPercent(store.marketChange),
                                 color: store.marketChange >= 0 ? Theme.green : Theme.orange)
                    }
                    if let regime = PriceCycle.regime() {
                        HStack(spacing: 0) {
                            StatCell(label: "Now", value: regime.kind.label,
                                     color: regime.kind == .boom ? Theme.green : regime.kind == .correction ? Theme.orange : Theme.muted)
                            StatCell(label: "Since", value: "\(store.day - regime.start) days")
                        }
                    }
                    Text("The market goes through booms, corrections, and steady times. Cards of $1 or more move a little most days. Out of print, older sets gain value each year, and the oldest sealed gains the most.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                ZoomLink(to: .marketCalls) {
                    ChevronRow(icon: "chart.line.uptrend.xyaxis", title: "Market calls", detail: "Say what goes up or down, and build a record")
                }
                .buttonStyle(RowPressStyle())
                FlipperMarketBox()
                DetailBox(title: "Season") {
                    HStack(spacing: 0) {
                        StatCell(label: PriceCycle.monthName(), value: PriceCycle.seasonName() ?? "No season")
                        StatCell(label: "Sealed price", value: marketPercent(PriceCycle.seasonSealedPrice() - 1))
                    }
                    HStack(spacing: 0) {
                        StatCell(label: "Sealed sales", value: marketPercent(PriceCycle.seasonDemand(sealed: true) - 1))
                        StatCell(label: "Singles sales", value: marketPercent(PriceCycle.seasonDemand(sealed: false) - 1))
                    }
                    Text(PriceCycle.seasonText()).font(.caption).foregroundStyle(Theme.muted)
                }
                DetailBox(title: "News") {
                    if store.activeMarketEvents.isEmpty {
                        Text("No market news now.").font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    ForEach(store.activeMarketEvents) { event in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.title).font(.subheadline)
                            Text("\(marketPercent(event.factor(day: store.day) - 1)) now ·\u{00A0}\(dayCount(event.startDay + event.days - store.day)) left")
                                .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                    }
                }
                DetailBox(title: "Print news") {
                    let upcoming = store.upcomingPrintChanges
                    let recent = store.recentPrintChanges
                    if upcoming.isEmpty && recent.isEmpty {
                        Text("No print news now.").font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    ForEach(upcoming) { c in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.printTitle(c)).font(.subheadline)
                            Text(c.inPrint
                                 ? "On shelves in \(c.day - store.day) day\(c.day - store.day == 1 ? "" : "s") ·\u{00A0}sealed \(marketPercent(c.jump)) from the news"
                                 : "In \(c.day - store.day) day\(c.day - store.day == 1 ? "" : "s") ·\u{00A0}sealed \(marketPercent(c.jump)) over a month after")
                                .font(.caption.monospacedDigit()).foregroundStyle(c.inPrint ? Theme.orange : Theme.green)
                        }
                    }
                    ForEach(recent) { c in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.printTitle(c)).font(.subheadline)
                            Text("\(store.day - c.day == 0 ? "Today" : "\(store.day - c.day) days ago")\(c.inPrint ? " · on store shelves now" : "")")
                                .font(.caption.monospaced()).foregroundStyle(Theme.muted)
                        }
                    }
                    Text("\(store.setsInPrint.count) sets in print. Stores sell only product that is in print. Out of print, sealed gains value faster.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                DetailBox(title: "Your biggest movers, last 4 weeks") {
                    if movers.isEmpty {
                        Text("You have no cards of $5 or more.").font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    ForEach(movers) { mover in
                        HStack {
                            Text(mover.name).font(.subheadline).lineLimit(1)
                            Spacer()
                            Text(money(mover.value)).font(.caption.monospaced()).foregroundStyle(Theme.muted)
                            Text(marketPercent(mover.change)).font(.caption.monospaced())
                                .foregroundStyle(mover.change >= 0 ? Theme.green : Theme.orange)
                                .frame(width: 48, alignment: .trailing)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Market")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Every goal, by route (docs/03-currencies.md, Goals).
struct GoalsView: View {
    @Environment(GameStore.self) private var store

    private func value(_ amount: Double, _ route: GoalRoute) -> String {
        route == .cash || route == .collection ? money(amount) : Int(amount).formatted()
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ForEach(GoalRoute.allCases, id: \.self) { route in
                    DetailBox(title: route.rawValue) {
                        ForEach(Balance.goals.filter { $0.route == route }) { goal in
                            let done = store.isReached(goal)
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Image(systemName: done ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(done ? Theme.green : Theme.muted)
                                    Text(goal.title).font(.subheadline)
                                    Spacer()
                                    Text(value(goal.target, route)).font(.caption.monospaced()).foregroundStyle(Theme.muted)
                                }
                                if !done, store.nextGoal(route)?.id == goal.id {
                                    ProgressView(value: min(1, max(0, store.seenGoalProgress(route) / goal.target)))
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Goals")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The milestones of the night: a badge for each, one after the other (Model/Milestones.swift).
struct MilestoneStrip: View {
    let milestones: [Milestone]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("MILESTONES").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
            // The badges wrap in rows, so a fourth milestone shows with no scroll.
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 12, alignment: .top)], alignment: .center, spacing: 12) {
                ForEach(Array(milestones.enumerated()), id: \.element.id) { index, m in
                    MilestoneBadge(icon: m.icon, title: m.title, detail: m.detail, color: Self.color(m.kind),
                                   delay: 0.3 + Double(index) * 0.7)
                }
            }
            .padding(.vertical, 4)
        }
    }

    static func color(_ kind: Milestone.Kind) -> Color {
        switch kind {
        case .goal, .followers: Theme.cyan
        case .seller: CelebrationRing.gold
        case .reputation: Theme.green
        case .store: Theme.orange
        }
    }
}

/// One milestone: the ring draws in, the icon bounces, and confetti bursts, with the celebrate haptic.
private struct MilestoneBadge: View {
    let icon: String
    let title: String
    let detail: String
    let color: Color
    /// The wait before this badge starts, so the badges go one after the other.
    let delay: Double

    var body: some View {
        VStack(spacing: 6) {
            CelebrationRing(icon: icon, color: color, size: 64, delay: delay)
            Text(title.uppercased())
                .font(.system(size: 9, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(detail)
                .font(.caption.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
    }
}

/// An icon in a ring that draws in. Then the icon bounces, confetti bursts, and the celebrate haptic plays.
struct CelebrationRing: View {
    let icon: String
    let color: Color
    let size: CGFloat
    var delay = 0.0
    @State private var drawn = false
    @State private var bounce = 0
    @State private var burst = 0

    static let gold = Color(red: 1, green: 0.82, blue: 0.35)

    var body: some View {
        ZStack {
            Circle().stroke(Theme.line, lineWidth: size * 0.05)
            Circle()
                .trim(from: 0, to: drawn ? 1 : 0)
                .stroke(color, style: StrokeStyle(lineWidth: size * 0.05, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Image(systemName: icon)
                .font(.system(size: size * 0.4))
                .foregroundStyle(color)
                .symbolEffect(.bounce, value: bounce)
            ConfettiBurst(trigger: burst, colors: [color, Theme.cyan, Self.gold, Theme.green], reach: size * 0.75)
        }
        .frame(width: size, height: size)
        .task {
            try? await Task.sleep(for: .seconds(delay))
            withAnimation(Anim.of(.easeOut(duration: 0.6))) { drawn = true }
            try? await Task.sleep(for: .seconds(Anim.reduced ? 0 : 0.6))
            Haptics.celebrate()
            guard !Anim.reduced else { return }
            bounce += 1
            burst += 1
        }
    }
}

/// Small pieces that fly out from the middle and fade, once for each change of `trigger`.
private struct ConfettiBurst: View {
    let trigger: Int
    let colors: [Color]
    /// How far the pieces fly from the middle.
    let reach: CGFloat
    @State private var t: CGFloat = 0

    var body: some View {
        ConfettiPieces(t: t, colors: colors, reach: reach)
            .allowsHitTesting(false)
            .onChange(of: trigger) {
                t = 0
                withAnimation(.easeOut(duration: 0.9)) { t = 1 }
            }
    }
}

/// The confetti pieces at time `t`, from 0 (in the middle) to 1 (gone). At 0 and at 1 nothing shows. The view is
/// Animatable, so SwiftUI builds it again for each frame with the time between, and each piece follows it.
private struct ConfettiPieces: View, Animatable {
    var t: CGFloat
    let colors: [Color]
    let reach: CGFloat

    private static let count = 14

    nonisolated var animatableData: CGFloat {
        get { t }
        set { t = newValue }
    }

    var body: some View {
        ZStack {
            ForEach(0..<Self.count, id: \.self) { i in
                let angle = Double(i) / Double(Self.count) * 2 * .pi + (i.isMultiple(of: 2) ? 0.2 : -0.15)
                let distance = reach * (0.8 + 0.15 * CGFloat(i % 3))
                RoundedRectangle(cornerRadius: 1)
                    .fill(colors[i % colors.count])
                    .frame(width: 4, height: 7)
                    .rotationEffect(.degrees(Double(i) * 40 + Double(t) * 220))
                    .offset(x: cos(angle) * distance * t, y: sin(angle) * distance * t + t * t * reach * 0.25)
                    .opacity(t <= 0 ? 0 : Double(1 - t))
            }
        }
    }
}

/// The moment the player reaches the top goal of a route. The run goes on.
struct MadeItView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let route: GoalRoute

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            CelebrationRing(icon: route.icon, color: Theme.cyan, size: 120, delay: 0.2)
            Text("You made it").font(.largeTitle.bold())
            Text(route.madeItText).multilineTextAlignment(.center).foregroundStyle(Theme.muted)
            DetailBox(title: "Your run") {
                HStack(spacing: 0) {
                    StatCell(label: "Days", value: "\(store.day + 1)")
                    StatCell(label: "Cash", value: money(store.cash))
                    StatCell(label: "Collection", value: money(store.collectionValue))
                }
            }
            Spacer()
            Button { store.madeIt = nil } label: {
                Text("Keep playing").frame(maxWidth: .infinity)
            }
            .primaryButton()
            .controlSize(.large)
            // The run goes on with the chapters (Hub/ChapterViews.swift).
            ZoomButton {
                store.madeIt = nil
                nav.path.append(.chapters)
            } label: {
                Text("Next chapter").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedTap)
        }
        .padding(24)
        // CelebrationRing gives the haptic when its ring closes.
        .background(Theme.background.ignoresSafeArea())
    }
}

/// The slabs whose grades posted overnight. Each label is covered until the player taps the slab: a rumble
/// grows, the cover shakes, and then it lifts off. A top grade gets a shine and a gold edge.
struct SlabReturnStrip: View {
    let slabs: [OwnedCard]
    /// The slabs that the player revealed. The morning report shows the grade lines when every slab is in it.
    @Binding var revealed: Set<UUID>
    @State private var shown = false
    /// The slab whose rumble plays now. Taps wait until it ends.
    @State private var revealing: UUID?
    /// Reveal all runs. Its button stays off until the last slab.
    @State private var revealingAll = false
    /// The slab in the full-screen grade reveal (GradeRevealStage).
    @State private var stageCard: OwnedCard?

    /// The time that the rumble grows before the cover lifts.
    private static let build = 0.75
    /// The shorter rumble of Reveal all.
    private static let quickBuild = 0.45

    private var hidden: Int { slabs.filter { !revealed.contains($0.id) }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(hidden > 0 ? "BACK FROM THE GRADER ·\u{00A0}TAP TO REVEAL" : "BACK FROM THE GRADER")
                    .font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                Spacer()
                if hidden > 1 {
                    Button("Reveal all", action: revealAll)
                        .font(.caption.weight(.semibold))
                        .disabled(revealing != nil || revealingAll)
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Array(slabs.enumerated()), id: \.element.id) { index, card in
                        RevealSlab(card: card, revealed: revealed.contains(card.id), building: revealing == card.id)
                            .onTapGesture { openStage(card) }
                            .scaleEffect(shown ? 1 : 0.7)
                            .opacity(shown ? 1 : 0)
                            .animation(.spring(response: 0.4, dampingFraction: 0.65).delay(Double(index) * 0.08), value: shown)
                    }
                }
                .padding(.vertical, 6)
            }
        }
        .fullScreenCover(item: $stageCard) { card in
            GradeRevealStage(card: card) {
                var still = Transaction()
                still.disablesAnimations = true
                withTransaction(still) { stageCard = nil }
                withAnimation(Anim.of(.spring(response: 0.35, dampingFraction: 0.62))) { _ = revealed.insert(card.id) }
            }
            .presentationBackground(.clear)
        }
        .onAppear {
            shown = true
            Haptics.tap(.heavy)
            #if DEBUG
            // Screenshot aid: `-reveal auto` presses Reveal all (Hub/HubView+Debug.swift).
            // `-reveal stage <n>` opens the full-screen reveal of slab n (0 is the PSA 10, 1 the PSA 8, 2 the Black Label).
            let args = ProcessInfo.processInfo.arguments
            if let i = args.firstIndex(of: "stage"), args.contains("-reveal") {
                let n = i + 1 < args.count ? Int(args[i + 1]) ?? 0 : 0
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.5))
                    if slabs.indices.contains(n) { openStage(slabs[n]) }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("auto"), ProcessInfo.processInfo.arguments.contains("-reveal") {
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(2))
                    revealAll()
                }
            }
            #endif
        }
    }

    /// A tap opens the full-screen reveal of one slab. The cover shows no slide: the stage fades in by itself.
    private func openStage(_ card: OwnedCard) {
        guard !revealed.contains(card.id), revealing == nil, !revealingAll else { return }
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { stageCard = card }
    }

    private func reveal(_ card: OwnedCard, build: Double = Self.build) {
        guard !revealed.contains(card.id), revealing == nil else { return }
        revealing = card.id
        Haptics.crescendo(duration: build, top: RevealSlab.isTop(card))
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(build))
            withAnimation(Anim.of(.spring(response: 0.35, dampingFraction: 0.62))) { _ = revealed.insert(card.id) }
            revealing = nil
        }
    }

    /// Reveals the hidden slabs one after the other, with a shorter rumble.
    private func revealAll() {
        let left = slabs.filter { !revealed.contains($0.id) }
        revealingAll = true
        Task { @MainActor in
            for card in left {
                // A slab that the player tapped by hand can still lift. Wait for it, so no slab is skipped.
                while revealing != nil { try? await Task.sleep(for: .milliseconds(50)) }
                reveal(card, build: Self.quickBuild)
                try? await Task.sleep(for: .seconds(Self.quickBuild + 0.35))
            }
            revealingAll = false
        }
    }
}

/// One slab of the reveal strip: the label is under a cover until `revealed`.
private struct RevealSlab: View {
    let card: OwnedCard
    let revealed: Bool
    /// The rumble plays: the cover shakes more and more.
    let building: Bool
    @State private var pop = false

    private static let width: CGFloat = 112
    private static let gold = Color(red: 1, green: 0.82, blue: 0.35)

    /// A 10, a Pristine, or a Black Label.
    static func isTop(_ card: OwnedCard) -> Bool {
        guard let g = card.grade else { return false }
        return g.blackLabel || g.pristine || g.grade >= 10
    }

    private var top: Bool { Self.isTop(card) }
    private var edge: Color { card.grade?.blackLabel == true ? Color(white: 0.92) : Self.gold }

    var body: some View {
        let w = Self.width
        VStack(spacing: 4) {
            CardOrSlab(image: card.print.image, name: card.print.name, grade: card.grade,
                       subgrades: card.slabSubgrades, certID: card.id)
                .frame(width: w, height: w / SlabView.ratio)
                .overlay(alignment: .top) {
                    if !revealed {
                        cover(w)
                            .modifier(BuildShake(active: building))
                            .transition(.asymmetric(insertion: .identity, removal: .move(edge: .top).combined(with: .opacity)))
                    }
                }
                .overlay {
                    if revealed && top { ShineSweep(color: edge) }
                }
                .clipShape(RoundedRectangle(cornerRadius: w * 0.06))
                .overlay {
                    if revealed && top {
                        RoundedRectangle(cornerRadius: w * 0.06).stroke(edge, lineWidth: 2)
                            .shadow(color: edge.opacity(0.6), radius: 6)
                    }
                }
                .scaleEffect(pop ? 1.08 : 1)
            Text(revealed ? quoteText(card.seen, spread: card.quoteSpread) : "?")
                .font(.caption.monospaced().weight(.semibold))
                .foregroundStyle(revealed && top ? edge : Theme.text)
                .contentTransition(.numericText())
        }
        .contentShape(Rectangle())
        .onChange(of: revealed) { _, now in
            guard now, !Anim.reduced else { return }
            withAnimation(.spring(response: 0.18, dampingFraction: 0.5)) { pop = true }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7).delay(0.18)) { pop = false }
        }
    }

    /// The cover over the label: the grader's name and a hint.
    private func cover(_ w: CGFloat) -> some View {
        let bgs = card.grade?.company == .bgs
        return VStack(spacing: 2) {
            Text(card.grade?.company.rawValue ?? "").font(.system(size: 11, weight: .heavy)).kerning(1)
            Text("TAP TO REVEAL").font(.system(size: 7, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
        }
        .foregroundStyle(Theme.text)
        .frame(maxWidth: .infinity)
        .frame(height: w * (0.06 + (bgs ? 0.36 : 0.27) + 0.025))
        .background(Theme.surface)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.cyan.opacity(0.6)).frame(height: 1) }
    }
}

/// A shake that grows while the reveal rumble plays. With Reduce Motion it does not move.
private struct BuildShake: ViewModifier {
    let active: Bool

    func body(content: Content) -> some View {
        let still = Anim.reduced
        return content.keyframeAnimator(initialValue: 0.0, trigger: active) { view, x in
            view.offset(x: still || !active ? 0 : x)
        } keyframes: { _ in
            KeyframeTrack {
                for (i, a) in [0.4, 0.7, 1.0, 1.3, 1.6, 2.0, 2.4].enumerated() {
                    LinearKeyframe(i.isMultiple(of: 2) ? a : -a, duration: 0.055)
                }
                LinearKeyframe(0, duration: 0.05)
            }
        }
    }
}

/// One band of light that crosses a slab once.
private struct ShineSweep: View {
    let color: Color
    @State private var x: CGFloat = -1

    var body: some View {
        GeometryReader { geo in
            LinearGradient(colors: [.clear, color.opacity(0.7), .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: geo.size.width * 0.45, height: geo.size.height * 1.4)
                .rotationEffect(.degrees(20))
                .offset(x: x * geo.size.width * 1.3, y: -geo.size.height * 0.2)
                .blendMode(.screen)
        }
        .allowsHitTesting(false)
        .onAppear { withAnimation(Anim.of(.easeInOut(duration: 0.9).delay(0.1))) { x = 1.2 } }
    }
}
