import SwiftUI

/// One protect animation: the cards and the piece that goes on them (docs/56-card-protection.md).
struct ProtectShow: Identifiable {
    struct Item {
        let card: RipCard
        /// The card had a penny sleeve before. A top loader puts a sleeve on the other cards first.
        let sleeved: Bool
    }

    let id = UUID()
    let items: [Item]
    let choice: ProtectChoice
}

/// Protects cards and plays the animation on the top screen. Each screen that can show it has `.protectShows()`.
@MainActor @Observable
final class ProtectShows {
    static let shared = ProtectShows()
    var current: ProtectShow?
    /// The screens that can show the animation. The last one is on top, and only it shows the animation.
    fileprivate var hosts: [UUID] = []

    private init() {}

    /// Puts `choice` on the cards in `ids`, then plays the animation for a sleeve, a top loader, or a magnetic case.
    /// A slab holder has no animation. Returns the number of cards that the store protected.
    @discardableResult
    func protect(_ ids: Set<UUID>, with choice: ProtectChoice, store: GameStore) -> Int {
        let targets = store.protectTargets(ids, choice)
        let n = store.protectCards(ids, with: choice)
        if n > 0, ProtectChoice.raw.contains(choice), !targets.isEmpty {
            current = ProtectShow(items: targets.map { ProtectShow.Item(card: RipCard(print: $0.print, energy: nil),
                                                                        sleeved: $0.sleeved == true) },
                                  choice: choice)
        }
        return n
    }
}

/// Shows the protect animation over this screen when the screen is on top.
struct ProtectShowHost: ViewModifier {
    @State private var id = UUID()

    func body(content: Content) -> some View {
        let center = ProtectShows.shared
        content
            .overlay {
                if let show = center.current, center.hosts.last == id {
                    ProtectAnimation(show: show) { center.current = nil }
                        .id(show.id)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: center.current?.id)
            .onAppear { center.hosts.append(id) }
            .onDisappear { center.hosts.removeAll { $0 == id } }
    }
}

extension View {
    func protectShows() -> some View { modifier(ProtectShowHost()) }
}

/// The card slides down into a penny sleeve. For a top loader, the sleeved card then slides down into the top loader.
/// For a magnetic case, the card settles into the base and the lid snaps shut. A tap skips the rest.
struct ProtectAnimation: View {
    let show: ProtectShow
    let onDone: () -> Void

    /// The animation shows this many cards. The rest show as a count.
    private static let shownMax = 4

    @State private var index = 0
    /// The card inside its group, and the group (the card and its sleeve).
    @State private var cardY: CGFloat = 0
    @State private var groupY: CGFloat = 0
    @State private var groupScale: CGFloat = 1
    @State private var groupOpacity = 0.0
    @State private var sleeveOpacity = 0.0
    @State private var holderOpacity = 0.0
    @State private var lidScale: CGFloat = 1.3
    @State private var lidOpacity = 0.0
    @State private var done = false
    /// The light that crosses the plastic once the piece is on, from 0 to 1.
    @State private var shine = 0.0
    /// The small bounce as the piece settles.
    @State private var settle = false
    @State private var leaving = false
    @State private var moreShown = false

    var body: some View {
        GeometryReader { geo in
            let w = min(geo.size.width * 0.46, 190)
            let h = w * 88 / 63
            ZStack {
                Color.black.opacity(0.72).ignoresSafeArea()
                if show.items.indices.contains(index) {
                    piece(show.items[index], w: w, h: h)
                        .overlay {
                            PlasticShine(progress: shine)
                                .frame(width: w + 40, height: h + 40)
                                .mask(RoundedRectangle(cornerRadius: 12).frame(width: outerSize(w, h).width, height: outerSize(w, h).height))
                        }
                        .overlay {
                            if done {
                                SparkleBurst(tier: .small)
                                    .frame(width: 500, height: 600)
                                    .id(index)
                            }
                        }
                        .scaleEffect(settle ? 1.035 : 1)
                        .scaleEffect(leaving ? 0.55 : 1)
                        .offset(y: leaving ? 90 : 0)
                        .opacity(leaving ? 0 : 1)
                }
                VStack(spacing: 6) {
                    Spacer()
                    HStack(spacing: 6) {
                        Image(systemName: done ? "checkmark.circle.fill" : show.choice.icon)
                            .foregroundStyle(done ? Theme.green : Theme.cyan)
                            .contentTransition(.symbolEffect(.replace))
                        Text(caption)
                            .font(.headline)
                            .foregroundStyle(.white)
                    }
                    if show.items.count > 1 {
                        Text(moreShown ? "+\(show.items.count - Self.shownMax) more" : "\(min(index + 1, show.items.count)) of \(show.items.count)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.white.opacity(0.7))
                            .contentTransition(.numericText())
                    }
                    Text("Tap to skip")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.5))
                }
                .padding(.bottom, geo.size.height * 0.12)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture(perform: onDone)
        .task { await play() }
    }

    /// The size of the outer piece: the holder, or the sleeve.
    private func outerSize(_ w: CGFloat, _ h: CGFloat) -> CGSize {
        switch show.choice {
        case .topLoader: CGSize(width: w + 22, height: h + 26)
        case .magneticCase: CGSize(width: w + 36, height: h + 36)
        default: CGSize(width: w + 8, height: h + 10)
        }
    }

    private var caption: String {
        switch show.choice {
        case .sleeve: done ? "Sleeved" : "Penny sleeve"
        case .topLoader: done ? "Top loaded" : "Top loader"
        default: done ? "In a magnetic case" : "Magnetic case"
        }
    }

    /// The layers, back to front: the back of the holder, the card and its sleeve, then the front of the holder.
    /// The front of a sleeve or a holder covers only the part of the card that is inside it.
    private func piece(_ item: ProtectShow.Item, w: CGFloat, h: CGFloat) -> some View {
        let choice = show.choice
        let hasSleeve = choice != .magneticCase || item.sleeved
        return ZStack {
            if choice == .topLoader {
                RoundedRectangle(cornerRadius: 7)
                    .fill(.white.opacity(0.06))
                    .frame(width: w + 22, height: h + 26)
                    .opacity(holderOpacity)
            }
            if choice == .magneticCase {
                MagneticBase(w: w, h: h).opacity(holderOpacity)
            }
            ZStack {
                CardFace(card: item.card)
                    .frame(width: w, height: h)
                    .shadow(color: .black.opacity(0.35), radius: 6, y: 4)
                    .offset(y: cardY)
                if hasSleeve {
                    SleeveFront()
                        .frame(width: w + 8, height: h + 10)
                        .offset(y: -2)
                        .opacity(sleeveOpacity)
                }
            }
            .scaleEffect(groupScale)
            .offset(y: groupY)
            .opacity(groupOpacity)
            if choice == .topLoader {
                TopLoaderFront()
                    .frame(width: w + 22, height: h + 26)
                    .opacity(holderOpacity)
            }
            if choice == .magneticCase {
                MagneticLid()
                    .frame(width: w + 36, height: h + 36)
                    .scaleEffect(lidScale)
                    .opacity(lidOpacity)
            }
        }
    }

    private func play() async {
        let shown = Array(show.items.prefix(Self.shownMax))
        let h = 190.0 * 88 / 63
        for (i, item) in shown.enumerated() {
            let speed = i == 0 ? 1.0 : 0.7
            let choice = show.choice
            let sleeveStep = choice == .sleeve || (choice == .topLoader && !item.sleeved)
            // Each card starts from a clean state, with no animation.
            var still = Transaction()
            still.disablesAnimations = true
            withTransaction(still) {
                index = i
                leaving = false
                done = false
                shine = 0
                settle = false
                cardY = sleeveStep ? -h * 1.08 : 0
                groupY = 0
                groupScale = choice == .magneticCase ? 1.15 : 1
                groupOpacity = choice == .magneticCase ? 0 : 1
                sleeveOpacity = sleeveStep ? 0 : 1
                holderOpacity = 0
                lidScale = 1.3
                lidOpacity = 0
            }
            if sleeveStep {
                withAnimation(Anim.of(.easeOut(duration: 0.2))) { sleeveOpacity = 1 }
                await pause(0.2 * speed)
                withAnimation(Anim.of(.easeOut(duration: 0.5 * speed))) { cardY = 0 }
                await slide(0.5 * speed, ticks: 4)
                Haptics.tap(.light)
            }
            if choice == .topLoader {
                await pause(0.12)
                withAnimation(Anim.of(.spring(response: 0.35, dampingFraction: 0.8))) { groupY = -h * 1.14 }
                withAnimation(Anim.of(.easeOut(duration: 0.25))) { holderOpacity = 1 }
                await pause(0.35 * speed)
                withAnimation(Anim.of(.easeIn(duration: 0.42 * speed))) { groupY = 0 }
                await slide(0.42 * speed, ticks: 3)
                Haptics.tap(.medium)
            }
            if choice == .magneticCase {
                withAnimation(Anim.of(.easeOut(duration: 0.25))) { holderOpacity = 1 }
                await pause(0.2 * speed)
                withAnimation(Anim.of(.spring(response: 0.35, dampingFraction: 0.75))) {
                    groupScale = 1
                    groupOpacity = 1
                }
                Haptics.tap(.soft)
                await pause(0.35 * speed)
                withAnimation(Anim.of(.spring(response: 0.28, dampingFraction: 0.62))) {
                    lidScale = 1
                    lidOpacity = 1
                }
                await pause(0.12)
                Haptics.thunk()
            }
            withAnimation(Anim.of(.spring(response: 0.3, dampingFraction: 0.7))) { done = true }
            withAnimation(Anim.of(.spring(response: 0.18, dampingFraction: 0.5))) { settle = true }
            withAnimation(Anim.of(.easeInOut(duration: 0.55))) { shine = 1 }
            await pause(0.12)
            withAnimation(Anim.of(.spring(response: 0.3, dampingFraction: 0.6))) { settle = false }
            await pause(0.55 * speed)
            if i < shown.count - 1 {
                withAnimation(Anim.of(.easeIn(duration: 0.25))) { leaving = true }
                await pause(0.25)
            }
        }
        if show.items.count > Self.shownMax {
            withAnimation(Anim.of(.snappy)) { moreShown = true }
            Haptics.tap()
            await pause(0.7)
        }
        await pause(0.25)
        guard !Task.isCancelled else { return }
        onDone()
    }

    private func pause(_ seconds: Double) async {
        try? await Task.sleep(for: .seconds(seconds))
    }

    /// Soft ticks while the card slides, as the plastic catches.
    private func slide(_ seconds: Double, ticks: Int) async {
        for k in 0..<ticks {
            Haptics.tick(0.18 + 0.06 * Double(k))
            await pause(seconds / Double(ticks))
        }
    }
}

/// The front of a penny sleeve: thin clear plastic, open at the top, with a soft shine.
struct SleeveFront: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                Rectangle().fill(.white.opacity(0.07))
                LinearGradient(stops: [.init(color: .clear, location: 0.3), .init(color: .white.opacity(0.22), location: 0.45),
                                       .init(color: .clear, location: 0.55)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                // The open top: the edge has three sides.
                Path { p in
                    p.move(to: CGPoint(x: 0, y: 0))
                    p.addLine(to: CGPoint(x: 0, y: h))
                    p.addLine(to: CGPoint(x: w, y: h))
                    p.addLine(to: CGPoint(x: w, y: 0))
                }
                .stroke(.white.opacity(0.4), lineWidth: 1)
                Rectangle().fill(.white.opacity(0.25)).frame(height: 1).frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .allowsHitTesting(false)
    }
}

/// The front of a top loader: stiff clear plastic with a thick edge, a thumb notch at the top, and a glare.
struct TopLoaderFront: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack {
                RoundedRectangle(cornerRadius: 7).fill(.white.opacity(0.05))
                RoundedRectangle(cornerRadius: 7).strokeBorder(.white.opacity(0.55), lineWidth: 3)
                RoundedRectangle(cornerRadius: 5).strokeBorder(.white.opacity(0.15), lineWidth: 1).padding(5)
                LinearGradient(stops: [.init(color: .clear, location: 0.2), .init(color: .white.opacity(0.28), location: 0.32),
                                       .init(color: .clear, location: 0.44)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .clipShape(RoundedRectangle(cornerRadius: 7))
                Capsule()
                    .fill(.black.opacity(0.35))
                    .frame(width: w * 0.22, height: 7)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .offset(y: -1)
            }
        }
        .allowsHitTesting(false)
    }
}

/// The base of a magnetic case: a dark tray with the black ring that holds the card.
struct MagneticBase: View {
    let w: CGFloat
    let h: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(white: 0.16).opacity(0.9))
                .frame(width: w + 36, height: h + 36)
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(.black, lineWidth: 6)
                .frame(width: w + 12, height: h + 12)
        }
        .allowsHitTesting(false)
    }
}

/// The lid of a magnetic case: thick clear plastic with a bright edge and a glare.
struct MagneticLid: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.06))
            RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.5), lineWidth: 3)
            RoundedRectangle(cornerRadius: 9).strokeBorder(.white.opacity(0.18), lineWidth: 1).padding(6)
            LinearGradient(stops: [.init(color: .clear, location: 0.25), .init(color: .white.opacity(0.3), location: 0.36),
                                   .init(color: .clear, location: 0.47)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .allowsHitTesting(false)
    }
}

/// A band of light that crosses the plastic once, from the top left to the bottom right.
struct PlasticShine: View, Animatable {
    var progress: Double

    nonisolated var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let x = -1.0 + progress * 2.6
        LinearGradient(stops: [.init(color: .clear, location: 0.42), .init(color: .white.opacity(0.6), location: 0.5),
                               .init(color: .clear, location: 0.58)],
                       startPoint: UnitPoint(x: x - 0.5, y: 0), endPoint: UnitPoint(x: x + 0.5, y: 1))
            .opacity(progress > 0 && progress < 1 ? 1 : 0)
            .blendMode(.plusLighter)
            .allowsHitTesting(false)
    }
}

extension View {
    /// Draws the card's protection over its picture: a penny sleeve, a top loader, or a magnetic case on a raw card, and
    /// a slab sleeve or a slab guard on a slab. The sizes follow the picture's width, so a small row picture and the big
    /// detail picture both look right. The holder reaches a little past the picture and takes no room in the layout.
    /// `reserve` adds room around the picture for the holder, so it covers nothing next to it.
    func protectionLook(_ card: OwnedCard, reserve: Bool = false) -> some View {
        modifier(ProtectionLook(sleeved: card.sleeved == true, holder: card.holder, reserve: reserve))
    }
}

struct ProtectionLook: ViewModifier {
    let sleeved: Bool
    let holder: CardHolder?
    var reserve = false

    /// How far the protection reaches past the picture, as a part of its width.
    private var reach: CGFloat {
        switch holder {
        case .magneticCase: 0.14
        case .topLoader: 0.1
        case .slabGuard: 0.05
        case .slabSleeve: 0.03
        case nil: sleeved ? 0.035 : 0
        }
    }

    func body(content: Content) -> some View {
        content
            .background {
                if holder == .magneticCase {
                    GeometryReader { g in
                        let w = g.size.width
                        RoundedRectangle(cornerRadius: w * 0.08)
                            .fill(Color(white: 0.16))
                            .padding(-w * 0.14)
                            .shadow(color: .black.opacity(0.4), radius: w * 0.04, y: w * 0.02)
                    }
                }
            }
            .overlay {
                GeometryReader { g in
                    let w = g.size.width
                    ZStack {
                        if sleeved || holder == .topLoader { sleeve(w, pad: 0.035, corner: 0.02) }
                        switch holder {
                        case .topLoader: topLoader(w)
                        case .magneticCase: magnetic(w)
                        case .slabSleeve: sleeve(w, pad: 0.03, corner: 0.05)
                        case .slabGuard: guardFrame(w)
                        case nil: EmptyView()
                        }
                    }
                }
                .allowsHitTesting(false)
            }
            .modifier(Reserve(reach: reserve ? reach : 0))
    }

    /// Room around the picture: the reach times the picture's width, on every side.
    /// Room around the card for the holder, `reach` times the card's width on each side. The room is computed in one
    /// layout pass from the space the card gets. A measure-then-pad loop never settled in a fixed-width grid cell (the
    /// Inventory showcase hung the app, 2026-12-11).
    private struct Reserve: ViewModifier {
        let reach: CGFloat

        func body(content: Content) -> some View {
            ReserveLayout(reach: reach) { content }
        }
    }

    private struct ReserveLayout: Layout {
        let reach: CGFloat

        /// The card's size for a proposal: the width less the room on both sides.
        private func inner(_ proposal: ProposedViewSize, _ child: LayoutSubview) -> CGSize {
            let scale = 1 + 2 * reach
            let width = proposal.width.map { $0 / scale }
            // The room on the top and the bottom uses the card's width too. Without a width, take the height's share.
            let height = proposal.height.map { h in max(0, h - 2 * reach * (width ?? h / scale)) }
            return child.sizeThatFits(ProposedViewSize(width: width, height: height))
        }

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            guard let child = subviews.first else { return .zero }
            let size = inner(proposal, child)
            let room = 2 * reach * size.width
            return CGSize(width: size.width + room, height: size.height + room)
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            guard let child = subviews.first else { return }
            let size = inner(ProposedViewSize(width: bounds.width, height: bounds.height), child)
            child.place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: ProposedViewSize(size))
        }
    }

    private func glare(_ w: CGFloat, strength: Double) -> some View {
        LinearGradient(stops: [.init(color: .clear, location: 0.22), .init(color: .white.opacity(strength), location: 0.34),
                               .init(color: .clear, location: 0.46)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// Thin clear plastic, a little larger than the card, with a soft shine.
    private func sleeve(_ w: CGFloat, pad: CGFloat, corner: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: w * corner)
        return ZStack {
            shape.fill(.white.opacity(0.07))
            glare(w, strength: 0.18).clipShape(shape)
            shape.stroke(.white.opacity(0.4), lineWidth: max(0.5, w * 0.007))
        }
        .padding(-w * pad)
    }

    /// Stiff clear plastic with a thick edge, a thumb notch at the top, and a glare.
    private func topLoader(_ w: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: w * 0.05)
        return ZStack {
            shape.fill(.white.opacity(0.05))
            glare(w, strength: 0.28).clipShape(shape)
            shape.strokeBorder(.white.opacity(0.55), lineWidth: max(1, w * 0.022))
            Capsule()
                .fill(.black.opacity(0.4))
                .frame(width: w * 0.24, height: max(2, w * 0.04))
                .frame(maxHeight: .infinity, alignment: .top)
        }
        .padding(-w * 0.1)
    }

    /// The black ring that holds the card, and the thick clear lid over the tray.
    private func magnetic(_ w: CGFloat) -> some View {
        let lid = RoundedRectangle(cornerRadius: w * 0.08)
        return ZStack {
            RoundedRectangle(cornerRadius: w * 0.04)
                .strokeBorder(.black, lineWidth: max(1.5, w * 0.035))
                .padding(-w * 0.05)
            ZStack {
                lid.fill(.white.opacity(0.05))
                glare(w, strength: 0.3).clipShape(lid)
                lid.strokeBorder(.white.opacity(0.5), lineWidth: max(1, w * 0.02))
            }
            .padding(-w * 0.14)
        }
    }

    /// A slab guard: a stiff frame with bumpers that hugs the slab.
    private func guardFrame(_ w: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: w * 0.08)
        return ZStack {
            shape.fill(.white.opacity(0.04))
            glare(w, strength: 0.2).clipShape(shape)
            shape.strokeBorder(Color(white: 0.85).opacity(0.6), lineWidth: max(1.5, w * 0.035))
        }
        .padding(-w * 0.05)
    }
}
