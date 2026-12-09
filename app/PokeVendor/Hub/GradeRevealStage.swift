import SwiftUI

/// The full-screen grade reveal of one slab back from the grader (docs/10-grading.md). The slab comes up close with its
/// label covered. A rumble grows, the cover shakes and lets light out at its edges, and then it flies off. The grade
/// lands with an effect for its level, and the slab value counts up against the raw price. A tap closes it.
struct GradeRevealStage: View {
    let card: OwnedCard
    let onDone: () -> Void

    private enum Step { case arrive, build, open, done }

    @State private var step: Step = .arrive
    @State private var on = false
    /// The light that leaks out at the edges of the cover while the rumble grows, from 0 to 1.
    @State private var leak = 0.0
    @State private var shakeKey = 0
    @State private var landed = false
    @State private var value = 0.0
    @State private var thud = false

    /// The time that the rumble grows before the cover flies off.
    private static let build = 1.25

    private var grade: SlabGrade? { card.grade }
    private var level: Level { Level(grade) }
    private var raw: Double { Quotes.price(of: card.print, wear: card.condition.wear) }
    private var slab: Double { card.seen }

    /// How big the moment is.
    enum Level {
        case top, high, mid, low

        init(_ g: SlabGrade?) {
            guard let g else {
                self = .mid
                return
            }
            if g.blackLabel || g.pristine || g.grade >= 10 { self = .top }
            else if g.grade >= 9 { self = .high }
            else if g.grade >= 7 { self = .mid }
            else { self = .low }
        }

        var tier: HitTier {
            switch self {
            case .top: .big
            case .high: .medium
            case .mid: .small
            case .low: .none
            }
        }
    }

    var body: some View {
        GeometryReader { geo in
            let w = min(geo.size.width * 0.62, 300)
            let h = w / SlabView.ratio
            ZStack {
                Color.black.opacity(on ? 0.97 : 0).ignoresSafeArea()
                VStack(spacing: 18) {
                    Spacer(minLength: 0)
                    slabView(w: w, h: h)
                    gradeText
                    valueText
                    Spacer(minLength: 0)
                    Text(step == .done ? "Tap to continue" : " ")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(.bottom, 24)
                }
                .frame(width: geo.size.width)
                if landed && level >= .mid {
                    SparkleBurst(tier: level.tier)
                        .frame(width: 800, height: 900)
                        .position(x: geo.size.width / 2, y: geo.size.height * 0.42)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .contentShape(Rectangle())
        .onTapGesture { if step == .done { onDone() } }
        .task { await play() }
    }

    private func slabView(w: CGFloat, h: CGFloat) -> some View {
        CardOrSlab(image: card.print.image, name: card.print.name, grade: card.grade, subgrades: card.slabSubgrades,
                   certID: card.id)
            .frame(width: w, height: h)
            .background {
                // The glow behind the slab: white while the rumble grows, then the colors of the grade.
                ZStack {
                    if landed && level >= .high {
                        HitGlow(tier: level.tier, cardSize: CGSize(width: w, height: h))
                    }
                    RoundedRectangle(cornerRadius: w * 0.08)
                        .fill(.white)
                        .frame(width: w * 1.05, height: h * 1.03)
                        .blur(radius: 24)
                        .opacity(leak * 0.55)
                }
            }
            .overlay(alignment: .top) {
                if step != .open && step != .done {
                    cover(w)
                        .modifier(GrowingShake(key: shakeKey, active: step == .build))
                        .transition(.asymmetric(insertion: .identity,
                                                removal: .offset(y: -h * 0.9).combined(with: .opacity)))
                }
            }
            .overlay {
                if landed && level == .top {
                    StageShine().clipShape(RoundedRectangle(cornerRadius: w * 0.06))
                }
            }
            .overlay {
                if landed && level == .top {
                    RoundedRectangle(cornerRadius: w * 0.06)
                        .stroke(edge, lineWidth: 3)
                        .shadow(color: edge.opacity(0.7), radius: 10)
                }
            }
            .shadow(color: .black.opacity(0.6), radius: 20, y: 14)
            .scaleEffect(on ? (landed && level == .top ? 1.04 : 1) : 0.5)
            .offset(y: thud ? 10 : 0)
            .opacity(on ? 1 : 0)
    }

    private var edge: Color {
        grade?.blackLabel == true ? Color(white: 0.92) : Color(red: 1, green: 0.82, blue: 0.35)
    }

    /// The cover over the label, with the grader's name. Light leaks out under it as the rumble grows.
    private func cover(_ w: CGFloat) -> some View {
        let bgs = grade?.company == .bgs
        return VStack(spacing: 4) {
            Text(grade?.company.rawValue ?? "").font(.system(size: w * 0.1, weight: .heavy)).kerning(2)
            Text(step == .build ? "· ·\u{00A0}·" : "GRADE INSIDE").font(.system(size: w * 0.045, weight: .semibold)).kerning(1)
                .foregroundStyle(Theme.muted)
        }
        .foregroundStyle(Theme.text)
        .frame(maxWidth: .infinity)
        .frame(height: w * (0.06 + (bgs ? 0.36 : 0.27) + 0.025))
        .background(Theme.surface)
        .overlay(alignment: .bottom) {
            // The bright seam at the bottom edge of the cover.
            Rectangle()
                .fill(LinearGradient(colors: [.clear, .white, .clear], startPoint: .leading, endPoint: .trailing))
                .frame(height: 1 + 3 * leak)
                .blur(radius: 1 + 3 * leak)
                .opacity(0.3 + 0.7 * leak)
        }
        .clipShape(RoundedRectangle(cornerRadius: w * 0.04))
    }

    @ViewBuilder private var gradeText: some View {
        if let grade {
            VStack(spacing: 2) {
                Text(Self.words(grade))
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .kerning(2)
                    .foregroundStyle(level == .top ? AnyShapeStyle(LinearGradient(colors: HitTier.big.colors,
                                                                                    startPoint: .leading, endPoint: .trailing))
                                     : AnyShapeStyle(level == .low ? Theme.muted : Theme.text))
                Text(grade.label)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.85))
            }
            .scaleEffect(landed ? 1 : 2.4)
            .opacity(landed ? 1 : 0)
        }
    }

    private var valueText: some View {
        VStack(spacing: 4) {
            RollingQuote(value: value, spread: card.quoteSpread)
                .font(.system(size: 30, weight: .semibold, design: .monospaced))
                .foregroundStyle(slab >= raw ? Theme.green : Theme.orange)
            Text("Raw \(money(raw)) ·\u{00A0}\(signedMoney(slab - raw)) as a slab")
                .font(.caption.monospacedDigit())
                .foregroundStyle(Theme.muted)
        }
        .opacity(landed ? 1 : 0)
    }

    private func play() async {
        let reduced = Anim.reduced
        withAnimation(Anim.of(.spring(response: 0.45, dampingFraction: 0.8)) ?? .linear(duration: 0.01)) { on = true }
        Haptics.tap(.medium)
        try? await Task.sleep(for: .milliseconds(reduced ? 150 : 550))
        // The rumble: the cover shakes more and more, and light leaks out at its edges.
        step = .build
        Haptics.crescendo(duration: Self.build, top: level == .top)
        withAnimation(.easeIn(duration: Self.build)) { leak = 1 }
        if !reduced {
            for _ in 0..<5 {
                shakeKey += 1
                try? await Task.sleep(for: .seconds(Self.build / 5))
            }
        } else {
            try? await Task.sleep(for: .seconds(Self.build))
        }
        // The cover flies off, and the grade lands.
        withAnimation(Anim.of(.easeIn(duration: 0.3))) { step = .open }
        withAnimation(.easeOut(duration: 0.4)) { leak = 0 }
        // The grade lands only when the cover is well on its way, so no grade shows under it.
        try? await Task.sleep(for: .milliseconds(150))
        withAnimation(Anim.of(.spring(response: 0.32, dampingFraction: level == .low ? 0.9 : 0.55))) { landed = true }
        switch level {
        case .top: Haptics.celebrate(.big)
        case .high: Haptics.celebrate(.medium)
        case .mid: Haptics.tap(.heavy)
        case .low:
            Haptics.loss()
            withAnimation(Anim.of(.spring(response: 0.2, dampingFraction: 0.4))) { thud = true }
            withAnimation(Anim.of(.spring(response: 0.4, dampingFraction: 0.7)).map { $0.delay(0.2) }) { thud = false }
        }
        try? await Task.sleep(for: .milliseconds(250))
        withAnimation(Anim.of(.countUp(1.0)) ?? .linear(duration: 0.01)) { value = slab }
        Haptics.countUp(duration: 1.0, ticks: 8)
        try? await Task.sleep(for: .milliseconds(reduced ? 100 : 900))
        step = .done
    }

    /// The words on the grade: the PSA words, or Pristine and Black Label.
    static func words(_ g: SlabGrade) -> String {
        if g.blackLabel { return "BLACK LABEL" }
        if g.pristine { return "PRISTINE" }
        switch g.grade {
        case 10...: return g.company == .bgs ? "PRISTINE" : "GEM MINT"
        case 9.5...: return g.company == .bgs ? "GEM MINT" : "MINT+"
        case 9...: return "MINT"
        case 8...: return "NEAR MINT-MINT"
        case 7...: return "NEAR MINT"
        case 6...: return "EXCELLENT-MINT"
        case 5...: return "EXCELLENT"
        case 4...: return "VERY GOOD-EXCELLENT"
        case 3...: return "VERY GOOD"
        case 2...: return "GOOD"
        default: return "POOR"
        }
    }
}

extension GradeRevealStage.Level: Comparable {
    private var rank: Int {
        switch self {
        case .low: 0
        case .mid: 1
        case .high: 2
        case .top: 3
        }
    }

    static func < (a: Self, b: Self) -> Bool { a.rank < b.rank }
}

/// A shake that grows each time `key` changes while the rumble plays. With Reduce Motion it does not move.
private struct GrowingShake: ViewModifier {
    let key: Int
    let active: Bool

    func body(content: Content) -> some View {
        let still = Anim.reduced || !active
        let amp = Double(min(key, 5)) * 0.7 + 0.6
        return content.keyframeAnimator(initialValue: 0.0, trigger: key) { view, x in
            view.offset(x: still ? 0 : x).rotationEffect(.degrees(still ? 0 : x * 0.15))
        } keyframes: { _ in
            KeyframeTrack {
                for i in 0..<5 {
                    LinearKeyframe(i.isMultiple(of: 2) ? amp : -amp, duration: 0.045)
                }
                LinearKeyframe(0, duration: 0.04)
            }
        }
    }
}

/// A band of light that crosses the slab again and again.
private struct StageShine: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: Anim.reduced)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 2.2) / 2.2
            LinearGradient(stops: [.init(color: .clear, location: 0.42), .init(color: .white.opacity(0.55), location: 0.5),
                                   .init(color: .clear, location: 0.58)],
                           startPoint: UnitPoint(x: -1.4 + t * 3.2, y: 0), endPoint: UnitPoint(x: -0.4 + t * 3.2, y: 1))
                .blendMode(.plusLighter)
        }
        .allowsHitTesting(false)
    }
}
