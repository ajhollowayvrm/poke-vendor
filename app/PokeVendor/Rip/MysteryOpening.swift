import SwiftUI

// The opening of a physical mystery pack, for every seller. The finger tears the foil pack as on the rip screen
// (Rip/PackView.swift). The items come out one at a time, the least valuable first. The best one waits face down and
// turns with the hit effects of the rip screen. The list and the buttons come after it. No sound and no full-screen flash.

/// One item inside a mystery pack.
struct MysteryItem: Identifiable {
    enum Kind {
        case card(RipCard)
        case slab(RipCard, SlabGrade)
        case sealed(image: String?, name: String)
    }

    let id = UUID()
    let kind: Kind
    let name: String
    let detail: String
    let value: Double
    /// The quote spread of the value. A wide quote shows "~".
    var spread = 0.0
    /// The sealed item in Inventory, for "Rip now".
    var sealedID: UUID?

    var card: RipCard? {
        switch kind {
        case .card(let c), .slab(let c, _): c
        case .sealed: nil
        }
    }

    init(card owned: OwnedCard) {
        var card = RipCard(print: owned.print, energy: nil)
        card.condition = owned.condition
        kind = owned.grade.map { .slab(card, $0) } ?? .card(card)
        name = owned.print.name
        detail = owned.grade?.label ?? "Raw card"
        value = owned.seen
        spread = owned.quoteSpread
    }

    @MainActor
    init(sealed item: SealedItem, store: GameStore) {
        kind = .sealed(image: SetLibrary.product(item.productID)?.image, name: item.name)
        name = item.name
        detail = "Sealed"
        value = store.seenPrice(of: item)
        sealedID = item.id
    }

    /// The cards and the sealed items of a unit, the best one last.
    @MainActor
    static func unit(_ contents: MysteryContents, store: GameStore) -> [MysteryItem] {
        (contents.cards.map(MysteryItem.init(card:)) + contents.sealed.map { MysteryItem(sealed: $0, store: store) })
            .sorted { $0.value < $1.value }
    }
}

/// What the player can read on a pack before it opens: what can be inside, and the tiers that the seller publishes.
/// It never says which tier this unit has.
struct PackRecap {
    struct Row: Identifiable {
        var id: String
        let name: String
        /// The chance of the tier. Nil: the seller does not publish the counts.
        let chance: String?
        let value: String
    }

    var about = ""
    var rows: [Row] = []
    /// The names on the chase board of the edition.
    var chase: [String] = []
}

extension GameStore {
    func packRecap(run: PackRun?, seller: PackSeller) -> PackRecap {
        var recap = PackRecap()
        switch seller {
        case .shop(let id): recap.about = MysteryLine.line(id).map { $0.about ?? $0.kind.blurb } ?? ""
        case .influencer(let id): recap.about = Influencer.id(id)?.pack.blurb ?? ""
        case .vendor(let key): recap.about = MysteryPack.line(key)?.detail ?? ""
        case .player: break
        }
        guard let run, run.disclosure != .none else { return recap }
        let tiers = run.shownTiers
        let size = tiers.reduce(0) { $0 + $1.count }
        recap.rows = tiers.map { tier in
            let share = OddsEngine.publishedOdds(tier, size: size)
            return PackRecap.Row(id: tier.id, name: tier.name,
                                 chance: run.disclosure.showsOdds ? share.formatted(.percent.precision(.fractionLength(0...1))) : nil,
                                 value: "\(money(tier.low * run.price)) to \(money(tier.high * run.price))")
        }
        recap.chase = run.chaseItems.compactMap { packItemName($0) }
        return recap
    }
}

struct PackRecapView: View {
    let recap: PackRecap

    var body: some View {
        DetailBox(title: "What can be inside") {
            if !recap.about.isEmpty { Text(recap.about).font(.caption).foregroundStyle(Theme.muted) }
            ForEach(recap.rows) { row in
                HStack(spacing: 8) {
                    Text(row.name).lineLimit(1)
                    Spacer(minLength: 4)
                    Text(row.value).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.7)
                    if let chance = row.chance { Text(chance).frame(width: 44, alignment: .trailing) }
                }
                .font(.caption.monospacedDigit())
            }
            if recap.rows.isEmpty { Text("This seller does not publish the tiers.").font(.caption) }
            if !recap.chase.isEmpty {
                Text("Chase: " + recap.chase.joined(separator: ", ")).font(.caption2).foregroundStyle(Theme.muted).lineLimit(3)
            }
        }
    }
}

struct MysteryOpening<Footer: View>: View {
    let title: String
    let seller: String
    /// The line under the title: what the player paid.
    let paid: String
    /// The price that the total is compared with.
    let cost: Double
    let colors: [Color]
    /// The best item last.
    let items: [MysteryItem]
    /// Bulk and supplies, one line each.
    var extras: [String] = []
    /// The tier of the unit. Nil: the seller does not publish tiers.
    var tier: String?
    /// The influencer packs show the tier before the items.
    var tierFirst = false
    /// Puts the items in Inventory, before a rip of one of them. A unit that is there already needs nothing.
    var keep: () -> Void = {}
    /// Shows under the title while the pack is sealed.
    var recap: PackRecap?
    /// The buttons and the video box under the list. They show when every item is out.
    @ViewBuilder let footer: () -> Footer

    private enum Phase { case sealed, out, list }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(GameStore.self) private var store
    @State private var rip: RipSession?
    /// The sealed items that went to the rip screen.
    @State private var opened: Set<UUID> = []
    @State private var phase = Phase.sealed
    @State private var tear = 0.0
    @State private var torn = false
    @State private var fromLeft = true
    @State private var ticks = 0
    @State private var packGone = false
    @State private var index = 0
    /// The best item turned over.
    @State private var flipped = false
    /// The effects of the best item. They start when its face is up.
    @State private var burst: HitBurst?
    @State private var burstTier = HitTier.none
    @State private var charge = false
    @State private var price = 0.0
    @State private var drag: CGFloat = 0

    private var total: Double { items.reduce(0) { $0 + $1.value } }
    private var isLast: Bool { index >= items.count - 1 }

    var body: some View {
        VStack(spacing: 10) {
            VStack(spacing: 2) {
                Text(title).font(.title3.bold()).multilineTextAlignment(.center)
                Text("\(seller) ·\u{00A0}\(paid)").font(.subheadline).foregroundStyle(Theme.muted)
            }
            .padding(.top, 28)
            .padding(.horizontal, 16)
            if phase == .list {
                list.transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                if phase == .sealed, let recap {
                    PackRecapView(recap: recap)
                        .padding(.horizontal, 16)
                        .transition(.opacity)
                }
                stage
                Button { showList() } label: { Text("Skip").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedTap)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .interactiveDismissDisabled(phase != .list)
        .fullScreenCover(item: $rip) { session in
            RipView(session: session, store: store) { rip = nil }
        }
        #if DEBUG
        // Screenshot aid: `-packauto` tears the pack and turns each item.
        .task {
            guard ProcessInfo.processInfo.arguments.contains("-packauto") else { return }
            try? await Task.sleep(for: .seconds(2))
            open()
            while phase != .list {
                try? await Task.sleep(for: .seconds(1.5))
                advance()
            }
            // `-packrip` also taps "Open it now".
            guard ProcessInfo.processInfo.arguments.contains("-packrip") else { return }
            try? await Task.sleep(for: .seconds(1))
            open(sealed: sealed)
        }
        #endif
    }

    // MARK: - The pack and the items

    private var stage: some View {
        GeometryReader { geo in
            let width = min(geo.size.width * 0.62, (geo.size.height - 120) * 63 / 100)
            let card = CGSize(width: width * 0.94, height: width * 0.94 * 88 / 63)
            ZStack {
                if phase == .out, items.indices.contains(index) {
                    current(items[index], size: card)
                        .id(items[index].id)
                        .transition(.asymmetric(insertion: .scale(scale: 0.86).combined(with: .opacity),
                                                removal: .offset(x: (fromLeft ? 1 : -1) * geo.size.width).combined(with: .opacity)))
                }
                if !packGone {
                    pack(width: width)
                        .offset(y: phase == .out ? geo.size.height : 0)
                        .opacity(phase == .out ? 0 : 1)
                }
                if tierFirst, phase == .out, let tier, burst == nil {
                    tierBadge(tier).frame(maxHeight: .infinity, alignment: .top)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .gesture(gesture(width: width))
        }
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: phase == .sealed ? "Tear the pack open" : "Next item") {
            if phase == .sealed { open() } else { advance() }
        }
    }

    private func pack(width: CGFloat) -> some View {
        PackView(setName: seller, tearProgress: tear, torn: torn, fromLeft: fromLeft,
                 cover: AnyView(MysteryWrapper(seller: seller, title: title, colors: colors)))
            .frame(width: width, height: width * 100 / 63)
    }

    private func gesture(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if phase == .sealed, !torn {
                    if tear == 0, abs(value.translation.width) > 2 { fromLeft = value.translation.width > 0 }
                    tear = min(1, abs(value.translation.width) / (width * 0.8))
                    let step = Int(tear * 14)
                    if step > ticks {
                        ticks = step
                        Haptics.tick(0.3 + 0.5 * tear)
                    }
                } else if phase == .out, !isLast {
                    drag = value.translation.width
                }
            }
            .onEnded { value in
                let moved = abs(value.translation.width)
                if phase == .sealed {
                    if moved < 8 || tear > 0.45 || abs(value.predictedEndTranslation.width) > width * 0.8 {
                        open()
                    } else {
                        ticks = 0
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { tear = 0 }
                    }
                } else if phase == .out {
                    if drag != 0 { fromLeft = drag > 0 }
                    withAnimation(.spring(response: 0.3)) { drag = 0 }
                    advance()
                }
            }
    }

    private func open() {
        guard phase == .sealed, !torn else { return }
        tear = 1
        torn = true
        Haptics.tap(.heavy)
        Task {
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 550))
            guard phase == .sealed else { return }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { phase = .out }
            Haptics.tap(.medium)
            try? await Task.sleep(for: .milliseconds(500))
            packGone = true
            if items.isEmpty { showList() }
        }
    }

    /// A tap or a swipe: the next item, or the turn of the best one, or the list.
    private func advance() {
        guard phase == .out else { return }
        if !isLast {
            withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) { index += 1 }
            Haptics.tap(.light)
        } else if !flipped {
            turnBest()
        } else if burst != nil {
            showList()
        }
    }

    /// The best item trembles, turns, and lands with its effects.
    private func turnBest() {
        guard let item = items.last else { return }
        flipped = true
        let tier = strength(item)
        burstTier = tier
        charge = true
        Task {
            if tier >= .medium, !reduceMotion {
                for i in 0..<6 {
                    Haptics.tick(0.35 + 0.1 * Double(i))
                    try? await Task.sleep(for: .milliseconds(130))
                }
            } else {
                Haptics.tap(.light)
            }
            withAnimation(Anim.of(.spring(response: 0.6, dampingFraction: 0.72))) { charge = false }
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 330))
            let card = item.card
            burst = HitBurst(card: card ?? RipCard(print: nil, energy: nil), style: card?.hitStyle)
            if item.value >= cost { Haptics.hit() } else { Haptics.tap(.medium) }
            let duration = tier == .big ? 0.9 : 0.6
            guard !reduceMotion else {
                price = item.value
                return
            }
            withAnimation(.countUp(duration)) { price = item.value }
            Haptics.countUp(duration: duration, ticks: tier == .big ? 8 : 5)
        }
    }

    /// The effect of an item: its rarity, raised when it pays back the pack.
    private func strength(_ item: MysteryItem) -> HitTier {
        let paidBack: HitTier = item.value >= cost * 3 ? .big : item.value >= cost ? .medium : .none
        return max(item.card?.hitTier ?? .none, paidBack)
    }

    @ViewBuilder
    private func current(_ item: MysteryItem, size: CGSize) -> some View {
        let best = isLast
        let shownColors = burst?.style?.colors ?? (burstTier > .none ? burstTier.colors : colors)
        VStack(spacing: 14) {
            ZStack {
                if best, charge, burstTier >= .medium {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(colors[0])
                        .frame(width: size.width, height: size.height)
                        .blur(radius: 30)
                }
                if best, let burst {
                    if burstTier > .none { HitGlow(tier: burstTier, cardSize: size, colors: shownColors) }
                    if let style = burst.shownStyle { HitFlourish(style: style, layer: .back, cardSize: size, start: burst.start) }
                    if burstTier == .big, !reduceMotion { HitShockwave(tier: burstTier, cardSize: size, colors: shownColors) }
                }
                // Each item but the best one comes out face up.
                FlipCard(angle: !best || (flipped && !charge) ? 0 : 180, front: face(item, size: size), back: back(item))
                    .frame(width: size.width, height: size.height)
                    .shadow(color: .black.opacity(0.55), radius: 14, y: 10)
                    .scaleEffect(best && charge ? 1.06 : 1)
                    .modifier(MysteryTremble(on: best && charge && !reduceMotion && burstTier >= .medium))
                if best, let burst {
                    if burstTier > .none, !reduceMotion { SparkleBurst(tier: burstTier, colors: shownColors).frame(width: 500, height: 500) }
                    if let style = burst.shownStyle { HitFlourish(style: style, layer: .front, cardSize: size, start: burst.start) }
                    if let mark = item.card?.rarityMark { RarityMarkView(mark: mark, cardSize: size) }
                }
            }
            .frame(width: size.width, height: size.height)
            .offset(x: drag)
            .rotationEffect(.degrees(drag / 22), anchor: .bottom)
            VStack(spacing: 3) {
                if best, burst == nil {
                    Text(flipped ? " " : items.count == 1 ? "Tap to turn it over" : "Tap to turn the last one").font(.headline).foregroundStyle(Theme.cyan)
                } else {
                    Text(item.name).font(.headline).lineLimit(2).multilineTextAlignment(.center)
                    Text(item.detail).font(.caption).foregroundStyle(Theme.muted)
                    Group {
                        if best {
                            RollingQuote(value: price, spread: item.spread)
                                .foregroundStyle(item.value >= cost ? Theme.green : Theme.orange)
                        } else {
                            Text(quoteText(item.value, spread: item.spread))
                        }
                    }
                    .font(.title3.monospacedDigit().weight(.bold))
                }
                Text(best && burst != nil ? "Tap for the list" : items.count == 1 ? " " : "\(index + 1) of \(items.count)")
                    .font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            .frame(height: 92, alignment: .top)
            .padding(.horizontal, 16)
        }
    }

    @ViewBuilder
    private func face(_ item: MysteryItem, size: CGSize) -> some View {
        switch item.kind {
        case .card(let card): CardFace(card: card)
        case .slab(_, let grade): SlabView(image: item.card?.print?.image, name: item.name, grade: grade)
        case .sealed(let image, let name): ProductImage(url: image, setName: name)
        }
    }

    @ViewBuilder
    private func back(_ item: MysteryItem) -> some View {
        if case .card = item.kind {
            CardBack()
        } else {
            MysteryWrapper(seller: seller, title: "", colors: colors).clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func tierBadge(_ tier: String) -> some View {
        Text(tier.uppercased())
            .font(.system(size: 17, weight: .black, design: .rounded))
            .kerning(1.5)
            .padding(.horizontal, 18)
            .padding(.vertical, 7)
            .background(.black.opacity(0.75), in: Capsule())
            .overlay(Capsule().stroke(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing), lineWidth: 1.5))
            .transition(.scale(scale: 2).combined(with: .opacity))
    }

    // MARK: - The list

    private func showList() {
        packGone = true
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { phase = .list }
    }

    private var sealed: [UUID] { items.compactMap(\.sealedID) }

    /// The rip screen, on top of this one.
    private func open(sealed ids: [UUID]) {
        keep()
        let set = Set(ids)
        let found = store.data.sealed.filter { set.contains($0.id) && !$0.isCase }
        guard !found.isEmpty else { return }
        opened.formUnion(set)
        rip = RipSession(items: found, hitsOnly: false, recording: [], challengeID: nil, ripID: UUID())
    }

    private var list: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let tier { tierBadge(tier) }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: min(3, max(1, items.count))),
                          spacing: 12) {
                    // The best first.
                    ForEach(items.reversed()) { item in
                        VStack(spacing: 4) {
                            face(item, size: .zero)
                                .aspectRatio(63.0 / 88.0, contentMode: .fit)
                                .frame(maxWidth: items.count == 1 ? 180 : 110)
                            Text(item.name).font(.caption).lineLimit(1)
                            Text(quoteText(item.value, spread: item.spread)).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                            if let id = item.sealedID, sealed.count > 1, !opened.contains(id) {
                                Button("Open") { open(sealed: [id]) }.buttonStyle(PillStyle())
                            }
                        }
                    }
                }
                ForEach(extras, id: \.self) { Text($0).font(.subheadline) }
                VStack(spacing: 2) {
                    Text("Total about \(money(total))").font(.title3.monospacedDigit().weight(.semibold))
                        .foregroundStyle(total >= cost ? Theme.green : Theme.orange)
                    Text(total >= cost ? "A win." : "Most mystery packs lose money.").font(.caption).foregroundStyle(Theme.muted)
                }
                let left = sealed.filter { !opened.contains($0) }
                if !left.isEmpty {
                    Button { open(sealed: left) } label: {
                        Text(left.count == 1 ? "Open it now" : "Open all \(left.count) now").frame(maxWidth: .infinity)
                    }
                    .primaryButton()
                    .controlSize(.large)
                }
                footer()
            }
            .padding(16)
        }
    }
}

/// The foil of a mystery pack: the colors of the seller, a question mark, and the name.
struct MysteryWrapper: View {
    let seller: String
    let title: String
    let colors: [Color]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                LinearGradient(colors: [colors[0], colors[colors.count - 1], colors[0]], startPoint: .topLeading, endPoint: .bottomTrailing)
                // A sheen band across the foil.
                LinearGradient(stops: [.init(color: .clear, location: 0.3), .init(color: .white.opacity(0.35), location: 0.45),
                                       .init(color: .clear, location: 0.6)], startPoint: .topLeading, endPoint: .bottomTrailing)
                Color.black.opacity(0.18)
                VStack(spacing: h * 0.04) {
                    Text(seller.uppercased()).font(.system(size: w * 0.075, weight: .black, design: .rounded)).kerning(1)
                    Image(systemName: "questionmark").font(.system(size: w * 0.45, weight: .black))
                    Text(title).font(.system(size: w * 0.062, weight: .bold)).lineLimit(2)
                }
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .shadow(color: .black.opacity(0.5), radius: 4, y: 2)
                .padding(w * 0.08)
                VStack {
                    Crimp().frame(height: h * 0.055)
                    Spacer()
                    Crimp().frame(height: h * 0.055)
                }
            }
            .frame(width: w, height: h)
            .clipShape(RoundedRectangle(cornerRadius: w * 0.03))
        }
    }
}

/// A short, fast shake while the best item waits to turn.
private struct MysteryTremble: ViewModifier {
    let on: Bool

    func body(content: Content) -> some View {
        TimelineView(.animation(paused: !on)) { timeline in
            content.offset(x: on ? sin(timeline.date.timeIntervalSinceReferenceDate * 60) * 3 : 0)
        }
    }
}
