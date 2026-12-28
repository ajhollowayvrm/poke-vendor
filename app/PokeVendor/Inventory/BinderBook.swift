import SwiftUI

// The open binder: two pages with rings between them. A master set screen turns its pages, and the pack summary drops new
// cards into its pockets (Rip/MasterFillViews.swift).

/// Where the pockets of an open binder are. Each page has two columns.
struct BinderLayout {
    static let edge: CGFloat = 8
    static let gap: CGFloat = 5
    static let spine: CGFloat = 18
    let width: CGFloat
    let rows: Int
    /// The height of the line of text under each card.
    var caption: CGFloat = 0

    var perPage: Int { 2 * rows }
    var perSpread: Int { 4 * rows }
    var cardWidth: CGFloat { max(20, (width - 2 * Self.edge - 2 * Self.gap - Self.spine) / 4) }
    var cardHeight: CGFloat { cardWidth * 88 / 63 }
    var pocketHeight: CGFloat { cardHeight + caption }
    var height: CGFloat { CGFloat(rows) * pocketHeight + CGFloat(rows - 1) * Self.gap + 2 * Self.edge }
    var pageWidth: CGFloat { (width - Self.spine) / 2 }
    /// The turn axis of the right page, in the middle of the rings. It is left of the page, so the page lands on the left page.
    var hinge: UnitPoint { UnitPoint(x: -Self.spine / 2 / pageWidth, y: 0.5) }

    /// The middle of a pocket in the spread. The left page comes first, row by row.
    func center(_ slot: Int) -> CGPoint {
        let column = slot % 2 + slot / perPage * 2
        let x = Self.edge + cardWidth / 2 + CGFloat(column) * (cardWidth + Self.gap) + (column >= 2 ? Self.spine - Self.gap : 0)
        let y = Self.edge + pocketHeight / 2 + CGFloat(slot % perPage / 2) * (pocketHeight + Self.gap)
        return CGPoint(x: x, y: y)
    }

    /// The middle of a pocket inside its own page.
    func pageCenter(_ slot: Int) -> CGPoint {
        let p = center(slot)
        return CGPoint(x: slot < perPage ? p.x : p.x - pageWidth - Self.spine, y: p.y)
    }
}

struct BinderLeaf: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(Theme.surface)
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.cyan.opacity(0.35), lineWidth: 1))
    }
}

struct BinderRings: View {
    var body: some View {
        VStack {
            ForEach(0..<3, id: \.self) { _ in
                Spacer()
                Capsule().fill(Theme.muted.opacity(0.7)).frame(width: BinderLayout.spine + 8, height: 5)
                Spacer()
            }
        }
        .allowsHitTesting(false)
    }
}

/// One slot of a binder that the player looks through.
struct BinderBookItem: Identifiable {
    let id: String
    let name: String
    let image: String?
    let caption: String
    /// An empty slot shows its print dimmed.
    let filled: Bool
    var tag: String?
    var tagColor = Theme.cyan
    var open: (() -> Void)?
}

/// A binder that turns its pages: swipe, tap the arrows, or move the slider.
struct BinderBook: View {
    let items: [BinderBookItem]
    /// The open spread. A value between two spreads is a page that turns.
    @State private var position: Double = 0
    @State private var width: CGFloat = 320
    /// The spread where the swipe started. Nil with no swipe.
    @State private var dragStart: Double?
    /// A swipe that ends on a card must not open it.
    @State private var swiped = false

    private var layout: BinderLayout { BinderLayout(width: width, rows: 3, caption: 22) }
    private var spreads: Int { max(1, (items.count + layout.perSpread - 1) / layout.perSpread) }
    private var current: Int { min(spreads - 1, max(0, Int(position.rounded()))) }

    var body: some View {
        VStack(spacing: 8) {
            BinderSpread(position: min(position, Double(spreads - 1)), items: items, layout: layout) { item in
                if !swiped { item.open?() }
            }
            .frame(maxWidth: .infinity)
            .frame(height: layout.height)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .contentShape(Rectangle())
            .simultaneousGesture(swipe)
            controls
        }
        .onChange(of: items.count) { position = Double(current) }
    }

    private var controls: some View {
        VStack(spacing: 2) {
            HStack {
                arrow("chevron.left", to: current - 1)
                Spacer()
                Text("Pages \(current * 2 + 1)–\(current * 2 + 2) of \(spreads * 2)")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                Spacer()
                arrow("chevron.right", to: current + 1)
            }
            if spreads > 2 {
                Slider(value: Binding(get: { Double(current) }, set: { position = $0.rounded() }),
                       in: 0...Double(spreads - 1))
                    .tint(Theme.cyan)
                    .accessibilityLabel("Page")
            }
        }
    }

    private func arrow(_ icon: String, to spread: Int) -> some View {
        Button { turn(to: spread) } label: {
            Image(systemName: icon).font(.title3.weight(.semibold)).frame(width: 56, height: 36)
        }
        .buttonStyle(.borderedTap)
        .disabled(spread < 0 || spread >= spreads)
        .accessibilityLabel(icon == "chevron.left" ? "Previous pages" : "Next pages")
    }

    private func turn(to spread: Int) {
        let target = Double(min(spreads - 1, max(0, spread)))
        Haptics.tick(0.5)
        withAnimation(Anim.of(.easeInOut(duration: 0.5))) { position = target }
    }

    /// The page follows the finger. A mostly vertical drag is a scroll of the screen, and turns nothing.
    private var swipe: some Gesture {
        DragGesture(minimumDistance: 15)
            .onChanged { drag in
                if dragStart == nil {
                    guard abs(drag.translation.width) > abs(drag.translation.height) else { return }
                    dragStart = Double(current)
                    swiped = true
                }
                guard let start = dragStart else { return }
                let moved = max(-1, min(1, -drag.translation.width / (width * 0.8)))
                position = min(Double(spreads - 1), max(0, start + moved))
            }
            .onEnded { drag in
                if let start = dragStart {
                    let moved = -drag.predictedEndTranslation.width / (width * 0.8)
                    turn(to: Int(start) + (moved > 0.35 ? 1 : moved < -0.35 ? -1 : 0))
                    dragStart = nil
                }
                // The button under the finger acts after the gesture ends.
                Task { @MainActor in swiped = false }
            }
    }
}

/// The two pages at one position. It is animatable, so the page that turns changes its face at the middle of the turn.
private struct BinderSpread: View, Animatable {
    var position: Double
    let items: [BinderBookItem]
    let layout: BinderLayout
    let tap: (BinderBookItem) -> Void

    nonisolated var animatableData: Double {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        let base = Int(position.rounded(.down))
        let progress = position - Double(base)
        let turning = progress > 0.001
        ZStack {
            HStack(spacing: BinderLayout.spine) {
                page(base, left: true)
                // Under the page that turns, the next right page shows.
                page(turning ? base + 1 : base, left: false)
            }
            BinderRings()
            if turning {
                Group {
                    if progress < 0.5 {
                        page(base, left: false)
                    } else {
                        // The back of the page is mirrored by the turn, so it is mirrored again.
                        page(base + 1, left: true).scaleEffect(x: -1)
                    }
                }
                .frame(width: layout.pageWidth)
                .brightness(-0.25 * (0.5 - abs(progress - 0.5)))
                .rotation3DEffect(.degrees(-180 * progress), axis: (0, 1, 0), anchor: layout.hinge, perspective: 0.45)
                .offset(x: (layout.pageWidth + BinderLayout.spine) / 2)
                .allowsHitTesting(false)
            }
        }
    }

    private func page(_ spread: Int, left: Bool) -> some View {
        let first = spread * layout.perSpread + (left ? 0 : layout.perPage)
        return ZStack {
            BinderLeaf()
            ForEach(0..<layout.perPage, id: \.self) { i in
                if first + i >= 0, first + i < items.count {
                    pocket(items[first + i]).position(layout.pageCenter(left ? i : i + layout.perPage))
                }
            }
        }
        .frame(width: layout.pageWidth, height: layout.height)
    }

    private func pocket(_ item: BinderBookItem) -> some View {
        ZoomButton(action: { tap(item) }) {
            VStack(spacing: 2) {
                RemoteCardImage(url: item.image.flatMap(URL.init(string:)), name: item.name)
                    .frame(width: layout.cardWidth, height: layout.cardHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .opacity(item.filled ? 1 : 0.25)
                    .overlay(alignment: .bottomTrailing) {
                        if let tag = item.tag { Tag(text: tag, color: item.tagColor) }
                    }
                Text(item.caption).font(.system(size: 8, design: .monospaced)).foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                    .frame(width: layout.cardWidth, height: layout.caption - 2, alignment: .top)
            }
        }
        .buttonStyle(.plain)
        .id(item.id)
        .accessibilityLabel("\(item.name), \(item.caption), \(item.filled ? "in the binder" : "missing")")
    }
}
