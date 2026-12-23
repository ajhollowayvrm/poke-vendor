import SwiftUI

// The named hit flourishes (docs/18-ripping.md, Hit flourishes). Each rarity family has its own effect and its own haptic
// pattern: ex, Ultra Rare, Illustration rare, Special illustration rare, and Hyper rare. The other families are in
// Rip/HitFlourishesMore.swift. The top chase of a set gets a
// full celebration. A hit that an active master set still needs gets a stamp on top of its own flourish. No effect
// brightens the whole screen (AJ: no screen flash).

/// The flourish of one hit card.
enum HitStyle: String, CaseIterable, Sendable {
    case ex, ultraRare, illustration, specialIllustration, hyper, topChase
    /// The families of Rip/HitFlourishesMore.swift.
    case blackWhite, megaAttack, futuristic, shiny, v, vmax, vstar, rainbow, radiant, amazing, aceSpec, pokeBall, masterBall, crest, vintage, pikachu

    var colors: [Color] {
        switch self {
        case .ex:
            [Color(red: 0.35, green: 0.9, blue: 1.0), .white, Color(red: 0.62, green: 0.45, blue: 1.0), Color(red: 0.2, green: 0.55, blue: 1.0)]
        case .ultraRare:
            [Color(white: 0.96), Color(red: 0.74, green: 0.84, blue: 0.96), Color(red: 0.58, green: 0.68, blue: 0.84), .white]
        case .illustration:
            [Color(red: 1.0, green: 0.72, blue: 0.62), Color(red: 0.62, green: 0.94, blue: 0.80), Color(red: 0.80, green: 0.70, blue: 1.0),
             Color(red: 1.0, green: 0.92, blue: 0.62), Color(red: 0.62, green: 0.80, blue: 1.0)]
        case .specialIllustration:
            [Color(red: 1.0, green: 0.45, blue: 0.75), Color(red: 1.0, green: 0.85, blue: 0.35), Color(red: 0.40, green: 0.95, blue: 1.0),
             Color(red: 0.70, green: 0.45, blue: 1.0), .white]
        case .hyper:
            [Color(red: 1.0, green: 0.84, blue: 0.30), Color(red: 1.0, green: 0.64, blue: 0.15), Color(red: 1.0, green: 0.95, blue: 0.72),
             Color(red: 0.86, green: 0.60, blue: 0.10)]
        case .topChase:
            [.pink, .yellow, .green, .cyan, .purple, .white]
        default: extraColors
        }
    }

    /// How long the burst stays on the table, in seconds.
    var hold: Double {
        switch self {
        case .ex: 2.4
        case .ultraRare: 2.6
        case .illustration: 2.9
        case .specialIllustration, .hyper: 3.3
        case .topChase: 4.6
        case .blackWhite: 3.8
        case .vmax, .vstar, .rainbow, .futuristic: 2.9
        case .vintage: 2.3
        default: 2.6
        }
    }

    #if DEBUG
    /// The names for the `-hit` and `-flourish` screenshot aids.
    static func named(_ name: String) -> HitStyle? {
        switch name.lowercased() {
        case "ex": .ex
        case "ur", "ultra": .ultraRare
        case "ir": .illustration
        case "sir": .specialIllustration
        case "hr", "hyper": .hyper
        case "chase", "top": .topChase
        case "bwr": .blackWhite
        default: HitStyle(rawValue: name) ?? allCases.first { $0.rawValue.lowercased() == name.lowercased() }
        }
    }
    #endif
}

extension RipCard {
    /// The named flourish of the card, or nil for a hit with only the tier effects. The top chase comes first, then the
    /// family of its rarity.
    var hitStyle: HitStyle? {
        guard let print, isHit else { return nil }
        return print.isTopChase ? .topChase : familyStyle
    }

    /// The flourish of the card's rarity family. A top chase plays it before its celebration. The rarity comes before the
    /// name: a Black White Rare Zekrom ex is not a plain ex.
    var familyStyle: HitStyle? {
        guard let print, isHit else { return nil }
        if print.isBallHit { return print.variant.contains("Master Ball") ? .masterBall : .pokeBall }
        if CardFinish.isGallery(print), print.rarity != "Secret Rare" { return .illustration }
        switch print.rarity {
        case "Black White Rare": return .blackWhite
        case "Hyper rare", "Mega Hyper Rare": return .hyper
        case "Special illustration rare": return .specialIllustration
        case "Illustration rare": return .illustration
        case "Mega Attack Rare": return .megaAttack
        case "Futuristic Rare", "RGB Rare": return .futuristic
        case "Shiny rare", "Shiny rare V", "Shiny rare VMAX", "Shiny Ultra Rare": return .shiny
        case "Radiant Rare": return .radiant
        case "Amazing Rare": return .amazing
        case "ACE SPEC Rare": return .aceSpec
        case "Holo Rare V": return .v
        case "Holo Rare VMAX": return .vmax
        case "Holo Rare VSTAR": return .vstar
        case "Rare Holo LV.X", "Rare PRIME", "LEGEND": return .crest
        case "Secret Rare":
            switch CardFinish.of(print).kind {
            case .rainbow: return .rainbow
            case .gold, .hyper, .megaHyper: return .hyper
            default: return .ultraRare
            }
        case "Ultra Rare": return print.name.contains("BREAK") ? .crest : .ultraRare
        case "Full Art Trainer": return .ultraRare
        case "Double rare": return .ex
        case "Classic Collection": return .vintage
        case "Holo Rare", "Rare Holo":
            if print.typeWord != nil { return .ex }
            let era = print.setSlug.flatMap { SetLibrary.info($0)?.era } ?? ""
            return Self.vintageEras.contains(era) ? .vintage : nil
        case "Pikachu Rare": return .pikachu
        // The 30th Classic Collection has no rarity in its set file.
        case "None" where print.rarityName == "Classic Collection": return .vintage
        // A regular ex, EX, or GX that the set file lists as a Rare.
        default: return print.typeWord == nil ? nil : .ex
        }
    }

    /// The eras whose plain holo rare gets the slow cosmos flourish.
    static let vintageEras: Set<String> = ["wizards-of-the-coast", "e-card", "ex", "diamond-pearl-platinum", "heartgold-soulsilver"]

    /// The colors of the glow, the sparkles, and the banner: the flourish's colors, else the tier's.
    var flairColors: [Color] { hitStyle?.colors ?? hitTier.colors }
}

extension CardPrint {
    /// An ex or EX card of any era: "ex" or "EX" is a word of the name.
    var isExCard: Bool {
        name.split(separator: " ").contains { $0 == "ex" || $0 == "EX" }
    }

    /// The top chase of the set: the print with the highest base price of its set, and worth $20 or more. A promo has no set,
    /// so it is never a top chase.
    var isTopChase: Bool {
        guard let slug = setSlug, let mine = baseMarket, mine >= 20 else { return false }
        guard let top = MasterSet.slots(slug).max(by: { ($0.baseMarket ?? 0) < ($1.baseMarket ?? 0) }) else { return false }
        return MasterSet.key(top) == MasterSet.key(self) && top.name == name
    }
}

// MARK: - Haptics

extension Haptics {
    /// The haptic pattern of each flourish. The top chase plays its own pattern in `TopChaseCelebration`.
    @MainActor static func flourish(_ style: HitStyle) {
        switch style {
        case .ex:
            // Two sharp zaps, then a crackle.
            Task { @MainActor in
                tick(1)
                try? await Task.sleep(for: .milliseconds(70))
                tick(1)
                for i in 0..<6 {
                    try? await Task.sleep(for: .milliseconds(45 + (i * 17) % 50))
                    tick(0.35 + Double(i % 3) * 0.15)
                }
            }
        case .ultraRare:
            // A clean rise, then the success.
            Task { @MainActor in
                let generator = UIImpactFeedbackGenerator(style: .rigid)
                for intensity in [0.4, 0.6, 0.8, 1.0] {
                    generator.impactOccurred(intensity: intensity)
                    try? await Task.sleep(for: .milliseconds(70))
                }
                hit()
            }
        case .illustration:
            // Soft swells, like brush strokes.
            Task { @MainActor in
                let generator = UIImpactFeedbackGenerator(style: .soft)
                for intensity in [0.45, 0.7, 0.9, 0.55] {
                    generator.impactOccurred(intensity: intensity)
                    try? await Task.sleep(for: .milliseconds(170))
                }
            }
        case .specialIllustration:
            // A short rumble that grows, a strong peak, and two quick taps.
            crescendo(duration: 0.45, top: true)
        case .hyper:
            // A heavy fall, the frame locks with a thunk, then gold ticks like coins.
            Task { @MainActor in
                tap(.heavy)
                try? await Task.sleep(for: .milliseconds(330))
                thunk()
                hit()
                for i in 0..<6 {
                    try? await Task.sleep(for: .milliseconds(90 + i * 15))
                    tick(0.5 - Double(i) * 0.05)
                }
            }
        case .topChase:
            celebrate(.big)
        default:
            extraFlourish(style)
        }
    }

    /// The master set stamp: a light click as it lifts, and a firm press as it lands.
    @MainActor static func masterStamp() {
        Task { @MainActor in
            select()
            try? await Task.sleep(for: .milliseconds(180))
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.9)
            try? await Task.sleep(for: .milliseconds(80))
            UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.6)
        }
    }
}

// MARK: - The flourish views

/// The part of a flourish behind the card, or the part in front of it.
enum FlourishLayer {
    case back, front
}

/// The effect of one flourish around a card. The view is as big as its frame; the card sits at its middle.
struct HitFlourish: View {
    let style: HitStyle
    let layer: FlourishLayer
    let cardSize: CGSize
    let start: Date

    var body: some View {
        Group {
            if Anim.reduced {
                EmptyView()
            } else {
                switch (style, layer) {
                case (.ex, .back): ExPulse(cardSize: cardSize, start: start)
                case (.ex, .front): ExCrackle(cardSize: cardSize, start: start)
                case (.ultraRare, .back): SilverPillars(cardSize: cardSize, start: start)
                case (.ultraRare, .front): ChromeSweep(cardSize: cardSize, start: start)
                case (.illustration, .back): PaintBloom(cardSize: cardSize, start: start)
                case (.illustration, .front): PetalDrift(cardSize: cardSize, start: start)
                case (.specialIllustration, _): StarOrbit(cardSize: cardSize, start: start, layer: layer)
                case (.hyper, .back): GoldRays(cardSize: cardSize, start: start)
                case (.hyper, .front): GoldRain(cardSize: cardSize, start: start)
                case (.topChase, _): EmptyView()
                default: ExtraFlourish(style: style, layer: layer, cardSize: cardSize, start: start)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// The time since `start`, and a fade that ends the effect: 1 until `end - fade`, then down to 0 at `end`.
private func fadeOut(_ t: Double, end: Double, fade: Double = 0.5) -> Double {
    max(0, min(1, (end - t) / fade))
}

// MARK: ex: electric

/// A blue pulse behind an ex card that beats twice.
private struct ExPulse: View {
    let cardSize: CGSize
    let start: Date

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSince(start)
            let colors = HitStyle.ex.colors
            ZStack {
                ForEach(0..<2, id: \.self) { i in
                    let p = min(1, max(0, t - Double(i) * 0.35) / 0.8)
                    RoundedRectangle(cornerRadius: cardSize.width * 0.08)
                        .stroke(colors[0], lineWidth: 6)
                        .frame(width: cardSize.width, height: cardSize.height)
                        .scaleEffect(1 + p * 0.5)
                        .blur(radius: 4 + p * 8)
                        .opacity(p > 0 && p < 1 ? (1 - p) * 0.9 : 0)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// Bolts of lightning that crack out from the edges of an ex card. The "ex" is its rarity mark (Rip/RarityMark.swift).
private struct ExCrackle: View {
    let cardSize: CGSize
    let start: Date

    private static let bolts = 8
    private static let life = 1.5

    var body: some View {
        let colors = HitStyle.ex.colors
        ZStack {
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSince(start)
                Canvas { context, size in
                    guard t < Self.life else { return }
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    // The bolts change shape about 16 times a second.
                    let frame = Int(t * 16)
                    var random = SeededRandom(seed: UInt64(frame + 1) * 7919)
                    for b in 0..<Self.bolts {
                        // Each bolt shows in some frames and not in others, so the light flickers.
                        let on = random.next() < 0.7
                        let angle = Double(b) / Double(Self.bolts) * 2 * .pi + Double(random.next()) * 0.5
                        guard on else { continue }
                        let edge = CGPoint(x: center.x + cos(angle) * cardSize.width * 0.5,
                                           y: center.y + sin(angle) * cardSize.height * 0.5)
                        let reach = cardSize.width * (0.3 + random.next() * 0.4)
                        var path = Path()
                        path.move(to: edge)
                        var point = edge
                        for s in 1...6 {
                            let along = reach * CGFloat(s) / 6
                            let jitter = (random.next() - 0.5) * cardSize.width * 0.16
                            point = CGPoint(x: edge.x + cos(angle) * along - sin(angle) * jitter,
                                            y: edge.y + sin(angle) * along + cos(angle) * jitter)
                            path.addLine(to: point)
                        }
                        var glow = context
                        glow.opacity = 0.55 * fadeOut(t, end: Self.life)
                        glow.stroke(path, with: .color(colors[b % 2 == 0 ? 0 : 2]), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                        var core = context
                        core.opacity = fadeOut(t, end: Self.life)
                        core.stroke(path, with: .color(.white), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    }
                }
                .blendMode(.plusLighter)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: Ultra Rare: chrome

/// Three columns of silver light that rise behind an Ultra Rare.
private struct SilverPillars: View {
    let cardSize: CGSize
    let start: Date

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSince(start)
            let rise = min(1, t / 0.45)
            let fade = fadeOut(t, end: 2.4, fade: 0.7)
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    let x = CGFloat(i - 1) * cardSize.width * 0.42
                    let sway = sin(t * 2.2 + Double(i) * 1.7) * 6
                    LinearGradient(colors: [.clear, .white.opacity(0.5), Color(red: 0.74, green: 0.84, blue: 0.96).opacity(0.45), .clear],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(width: cardSize.width * (i == 1 ? 0.42 : 0.26), height: cardSize.height * 2.2)
                        .blur(radius: 10)
                        .scaleEffect(x: 1, y: rise, anchor: .bottom)
                        .offset(x: x + sway, y: -cardSize.height * 0.25)
                        .opacity(fade * (i == 1 ? 0.6 : 0.4))
                }
                // A thin line of light across the card, like a lens flare.
                Capsule()
                    .fill(LinearGradient(colors: [.clear, .white.opacity(0.9), .clear], startPoint: .leading, endPoint: .trailing))
                    .frame(width: cardSize.width * 2.6 * rise, height: 3)
                    .blur(radius: 1.5)
                    .opacity(fade)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .blendMode(.plusLighter)
        }
    }
}

/// A band of chrome light that runs across an Ultra Rare twice, and glints that twinkle at its corners.
private struct ChromeSweep: View {
    let cardSize: CGSize
    let start: Date

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSince(start)
            ZStack {
                ForEach(0..<2, id: \.self) { i in
                    let p = (t - 0.1 - Double(i) * 0.75) / 0.6
                    if p > 0, p < 1 {
                        LinearGradient(stops: [.init(color: .clear, location: 0.35), .init(color: .white.opacity(0.85), location: 0.5),
                                               .init(color: .clear, location: 0.65)],
                                       startPoint: UnitPoint(x: -1 + p * 2.2, y: 0), endPoint: UnitPoint(x: p * 2.2, y: 1))
                            .frame(width: cardSize.width, height: cardSize.height)
                            .clipShape(RoundedRectangle(cornerRadius: cardSize.width * 0.05))
                    }
                }
                Canvas { context, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let corners = [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)]
                    for (i, c) in corners.enumerated() {
                        let local = t - 0.25 - Double(i) * 0.18
                        guard local > 0, local < 0.9 else { continue }
                        let s = sin(local / 0.9 * .pi)
                        let point = CGPoint(x: center.x + c.0 * cardSize.width * 0.5, y: center.y + c.1 * cardSize.height * 0.5)
                        context.opacity = s
                        context.fill(starPath(at: point, r: 16 * s), with: .color(.white))
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .blendMode(.plusLighter)
        }
    }
}

// MARK: Illustration rare: paint

/// Soft blooms of watercolor that spread behind an Illustration rare.
private struct PaintBloom: View {
    let cardSize: CGSize
    let start: Date

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSince(start)
            let colors = HitStyle.illustration.colors
            let fade = fadeOut(t, end: 2.8, fade: 0.9)
            ZStack {
                ForEach(0..<6, id: \.self) { i in
                    let angle = Double(i) / 6 * 2 * .pi + t * 0.25
                    let grow = 1 - pow(1 - min(1, max(0, t - Double(i) * 0.08) / 0.9), 3)
                    Circle()
                        .fill(colors[i % colors.count])
                        .frame(width: cardSize.width * 1.0 * grow, height: cardSize.width * 1.0 * grow)
                        .blur(radius: 28)
                        .offset(x: cos(angle) * cardSize.width * 0.55, y: sin(angle) * cardSize.height * 0.42)
                        .opacity(0.75 * fade)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// Petals and dabs of paint that drift out slowly from an Illustration rare and turn as they fall.
private struct PetalDrift: View {
    let cardSize: CGSize
    let start: Date

    private struct Petal {
        let angle: Double
        let reach: Double
        let delay: Double
        let spin: Double
        let size: Double
        let color: Int
    }

    private let petals: [Petal] = {
        var random = SeededRandom(seed: 4242)
        return (0..<30).map { _ in
            Petal(angle: Double(random.next()) * 2 * .pi, reach: 110 + Double(random.next()) * 150, delay: Double(random.next()) * 0.5,
                  spin: (Double(random.next()) - 0.5) * 6, size: 7 + Double(random.next()) * 7, color: Int(random.next() * 5))
        }
    }()

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSince(start)
            let colors = HitStyle.illustration.colors
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                for p in petals {
                    let progress = min(1, max(0, t - p.delay) / 2.3)
                    guard progress > 0, progress < 1 else { continue }
                    let ease = 1 - pow(1 - progress, 2)
                    var c = context
                    c.opacity = sin(progress * .pi) * 0.95
                    c.translateBy(x: center.x + cos(p.angle) * p.reach * ease + sin(progress * 6 + p.spin) * 10,
                                  y: center.y + sin(p.angle) * p.reach * ease + 70 * progress * progress)
                    c.rotate(by: .radians(p.spin * progress * 3))
                    let flip = max(0.25, abs(cos(progress * 5 + p.spin)))
                    let petal = Path(ellipseIn: CGRect(x: -p.size / 2, y: -p.size * flip / 4, width: p.size, height: p.size * flip / 2))
                    c.fill(petal, with: .color(colors[p.color % colors.count]))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: Special illustration rare: orbit

/// Ribbons of aurora behind a Special illustration rare, and a ring of stars that turns around the card and then bursts.
/// The back layer draws the ribbons and the stars behind the card; the front layer draws the stars in front of it.
private struct StarOrbit: View {
    let cardSize: CGSize
    let start: Date
    let layer: FlourishLayer

    private static let stars = 14

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSince(start)
            let colors = HitStyle.specialIllustration.colors
            ZStack {
                if layer == .back {
                    Canvas { context, size in
                        let fade = fadeOut(t, end: 3.1, fade: 0.8) * min(1, t / 0.4)
                        for r in 0..<3 {
                            var path = Path()
                            let baseY = size.height / 2 + CGFloat(r - 1) * cardSize.height * 0.32
                            for step in 0...40 {
                                let x = CGFloat(step) / 40 * size.width
                                let y = baseY + sin(Double(step) / 40 * 4 * .pi + t * 1.6 + Double(r) * 2) * cardSize.height * 0.12
                                if step == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
                            }
                            var c = context
                            c.opacity = 0.5 * fade
                            c.addFilter(.blur(radius: 14))
                            c.stroke(path, with: .linearGradient(Gradient(colors: [.clear, colors[r], colors[(r + 2) % colors.count], .clear]),
                                                                  startPoint: CGPoint(x: 0, y: baseY), endPoint: CGPoint(x: size.width, y: baseY)),
                                     lineWidth: 30)
                        }
                    }
                    .blendMode(.plusLighter)
                }
                Canvas { context, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let appear = min(1, t / 0.35)
                    // After 1.4 seconds, the ring opens out and the stars fly away.
                    let burst = max(0, t - 1.4)
                    let open = 1 + burst * burst * 5
                    let fade = max(0, 1 - burst / 0.9)
                    guard fade > 0 else { return }
                    for i in 0..<Self.stars {
                        let angle = Double(i) / Double(Self.stars) * 2 * .pi + t * 2.4
                        let depth = sin(angle)
                        // A star with a depth below zero is behind the card.
                        guard (depth >= 0) == (layer == .front) else { continue }
                        let point = CGPoint(x: center.x + cos(angle) * cardSize.width * 0.78 * open,
                                            y: center.y + depth * cardSize.height * 0.16 * open - cardSize.height * 0.05)
                        let r = (7 + 5 * (depth + 1) / 2) * appear
                        var c = context
                        c.opacity = (0.55 + 0.45 * (depth + 1) / 2) * fade
                        c.fill(starPath(at: point, r: r * 1.6), with: .color(colors[i % colors.count]))
                        c.fill(Path(ellipseIn: CGRect(x: point.x - r * 0.3, y: point.y - r * 0.3, width: r * 0.6, height: r * 0.6)),
                               with: .color(.white))
                    }
                }
                .blendMode(.plusLighter)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: Hyper rare: gold

/// Turning gold rays behind a Hyper rare.
private struct GoldRays: View {
    let cardSize: CGSize
    let start: Date

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSince(start)
            let colors = HitStyle.hyper.colors
            let fade = fadeOut(t, end: 3.2, fade: 0.8) * min(1, t / 0.35)
            AngularGradient(colors: (0..<36).map { $0.isMultiple(of: 2) ? colors[($0 / 2) % colors.count] : .clear }, center: .center)
                .rotationEffect(.degrees(-t * 30))
                .mask(RadialGradient(colors: [.white, .white.opacity(0)], center: .center,
                                     startRadius: cardSize.width * 0.3, endRadius: cardSize.width * 1.5))
                .frame(width: cardSize.width * 3.2, height: cardSize.width * 3.2)
                .opacity(0.8 * fade)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// A gold frame that drops onto a Hyper rare and locks in place, then gold coins and dust that rain down past it.
private struct GoldRain: View {
    let cardSize: CGSize
    let start: Date

    private struct Coin {
        let x: Double
        let delay: Double
        let speed: Double
        let spin: Double
        let size: Double
        let dust: Bool
    }

    private let coins: [Coin] = {
        var random = SeededRandom(seed: 777)
        return (0..<56).map { i in
            Coin(x: Double(random.next()) * 2 - 1, delay: 0.3 + Double(random.next()) * 1.1, speed: 320 + Double(random.next()) * 260,
                 spin: 4 + Double(random.next()) * 8, size: 7 + Double(random.next()) * 7, dust: i % 3 == 0)
        }
    }()

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSince(start)
            let colors = HitStyle.hyper.colors
            ZStack {
                // The frame drops from 1.6 times the card to the card's edge in 0.33 seconds, then glows and fades.
                let drop = min(1, t / 0.33)
                let scale = 1.6 - 0.58 * (drop * drop)
                let glow = t > 0.33 ? max(0, 1 - (t - 0.33) / 1.4) : 0.7
                RoundedRectangle(cornerRadius: cardSize.width * 0.06)
                    .stroke(LinearGradient(colors: [colors[2], colors[0], colors[3], colors[0]], startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 5)
                    .frame(width: cardSize.width, height: cardSize.height)
                    .scaleEffect(scale)
                    .shadow(color: colors[0], radius: 12 * glow)
                    .opacity(glow)
                Canvas { context, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    for coin in coins {
                        let age = t - coin.delay
                        guard age > 0, age < 1.9 else { continue }
                        let y = center.y - cardSize.height * 1.3 + coin.speed * age + 90 * age * age
                        let x = center.x + coin.x * cardSize.width * 1.3 + sin(age * 3 + coin.spin) * 8
                        var c = context
                        c.opacity = min(1, (1.9 - age) / 0.5)
                        if coin.dust {
                            let r = coin.size * 0.35
                            c.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(colors[2]))
                        } else {
                            // The coin turns over as it falls: its width follows the turn.
                            let turn = max(0.12, abs(cos(age * coin.spin)))
                            let rect = CGRect(x: x - coin.size * turn / 2, y: y - coin.size / 2, width: coin.size * turn, height: coin.size)
                            c.fill(Path(ellipseIn: rect), with: .linearGradient(Gradient(colors: [colors[2], colors[0], colors[3]]),
                                                                              startPoint: CGPoint(x: rect.minX, y: rect.minY),
                                                                              endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - The master set stamp

/// The stamp on a hit that an active master set still needs: a ribbon that stamps down over the top edge of the card,
/// a star that flies up from the card into it, and a ring of the binder's color.
struct MasterSetStamp: View {
    let cardSize: CGSize
    let start: Date
    /// The stamp waits for the rarity flourish to land first.
    var delay = 0.45

    @State private var down = false

    private static let colors = [Color(red: 0.30, green: 0.95, blue: 0.72), Color(red: 0.25, green: 0.78, blue: 1.0)]

    var body: some View {
        let colors = Self.colors
        ZStack {
            if !Anim.reduced {
                TimelineView(.animation) { timeline in
                    let t = timeline.date.timeIntervalSince(start) - delay
                    Canvas { context, size in
                        let center = CGPoint(x: size.width / 2, y: size.height / 2)
                        // The ring grows from the card's edge.
                        let ring = min(1, max(0, t - 0.15) / 0.8)
                        if ring > 0, ring < 1 {
                            let w = cardSize.width * (1 + ring * 0.35)
                            let h = cardSize.height * (1 + ring * 0.25)
                            var c = context
                            c.opacity = (1 - ring) * 0.9
                            c.stroke(Path(roundedRect: CGRect(x: center.x - w / 2, y: center.y - h / 2, width: w, height: h),
                                          cornerRadius: cardSize.width * 0.08),
                                     with: .color(colors[0]), lineWidth: 4)
                        }
                        // The star flies from the middle of the card to the stamp.
                        let fly = min(1, max(0, t) / 0.35)
                        if t > 0, t < 0.5 {
                            let ease = 1 - pow(1 - fly, 2)
                            let point = CGPoint(x: center.x, y: center.y - cardSize.height * 0.5 * ease)
                            var c = context
                            c.opacity = 1 - max(0, t - 0.35) / 0.15
                            c.fill(starPath(at: point, r: 14), with: .color(.white))
                        }
                    }
                    .blendMode(.plusLighter)
                }
            }
            HStack(spacing: 6) {
                Image(systemName: "star.fill")
                    .font(.system(size: 12, weight: .black))
                Text("NEW FOR YOUR MASTER SET")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .kerning(0.8)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .foregroundStyle(.black.opacity(0.85))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.8), lineWidth: 1.5))
            .shadow(color: colors[0].opacity(0.8), radius: 10)
            .frame(maxWidth: cardSize.width * 1.3)
            .scaleEffect(down ? 1 : 2.2)
            .rotationEffect(.degrees(down ? -4 : -14))
            .opacity(down ? 1 : 0)
            .offset(y: -cardSize.height / 2 + 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
        .task {
            try? await Task.sleep(for: .seconds(delay))
            withAnimation(Anim.of(.spring(response: 0.26, dampingFraction: 0.62)) ?? .linear(duration: 0)) { down = true }
            Haptics.masterStamp()
        }
    }
}

// MARK: - The top chase

/// The top chase of a set: the screen darkens, rays turn, a crown and the title slam in, and the card rises up close with
/// its price. Gold and rainbow confetti falls. A tap goes on; it also goes on by itself after a while.
struct TopChaseCelebration: View {
    let card: RipCard
    /// The card is also new for an active master set.
    var newForMaster = false
    let onDone: () -> Void

    @State private var start = Date()
    @State private var slam = false
    @State private var rise = false
    @State private var price = 0.0
    @State private var confetti: [Piece] = []

    private struct Piece {
        let x: CGFloat
        let delay: Double
        let speed: CGFloat
        let sway: CGFloat
        let spin: Double
        let hue: Double
        let gold: Bool
        let size: CGSize
    }

    private static let gold = Color(red: 1.0, green: 0.84, blue: 0.30)

    private var setName: String { card.print?.setName() ?? "the set" }

    var body: some View {
        GeometryReader { geo in
            let width = min(geo.size.width * 0.6, 300)
            let size = CGSize(width: width, height: width * 88 / 63)
            TimelineView(.animation(paused: Anim.reduced)) { timeline in
                let t = timeline.date.timeIntervalSince(start)
                let fade = min(1, t / 0.3)
                let colors = (0..<7).map { Color(hue: (Double($0) / 7 + t * 0.15).truncatingRemainder(dividingBy: 1), saturation: 0.7, brightness: 1) }
                let landed = max(0, 1 - max(0, t - 0.7) * 3.5)
                let shake = t > 0.7 && !Anim.reduced ? sin(t * 70) * 8 * landed : 0
                ZStack {
                    Color.black.opacity(0.9 * fade)
                    AngularGradient(colors: (0..<40).map { $0.isMultiple(of: 2) ? (($0 / 2) % 3 == 0 ? Self.gold : colors[($0 / 2) % colors.count]) : .clear },
                                    center: .center)
                        .rotationEffect(.degrees(t * 18))
                        .mask(RadialGradient(colors: [.white, .white.opacity(0)], center: .center, startRadius: 40, endRadius: 560))
                        .frame(width: 1300, height: 1300)
                        .blendMode(.plusLighter)
                        .opacity(0.4 * fade)
                        .position(x: geo.size.width / 2, y: geo.size.height * 0.5)
                    Canvas { context, canvas in
                        for piece in confetti {
                            let age = t - piece.delay
                            guard age > 0 else { continue }
                            let y = -30 + piece.speed * age
                            guard y < canvas.height + 30 else { continue }
                            var c = context
                            c.translateBy(x: piece.x * canvas.width + sin(age * 3 + piece.spin) * piece.sway, y: y)
                            c.rotate(by: .radians(age * piece.spin))
                            let turn = max(0.15, abs(cos(age * piece.spin * 1.3)))
                            let color = piece.gold ? Self.gold : Color(hue: (piece.hue + t * 0.2).truncatingRemainder(dividingBy: 1), saturation: 0.7, brightness: 1)
                            c.fill(Path(CGRect(x: -piece.size.width * turn / 2, y: -piece.size.height / 2,
                                               width: piece.size.width * turn, height: piece.size.height)),
                                   with: .color(color))
                        }
                    }
                    VStack(spacing: 14) {
                        VStack(spacing: 2) {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 34, weight: .black))
                                .foregroundStyle(LinearGradient(colors: [Color(red: 1, green: 0.95, blue: 0.7), Self.gold, Color(red: 0.86, green: 0.6, blue: 0.1)],
                                                                startPoint: .top, endPoint: .bottom))
                                .shadow(color: Self.gold, radius: 12)
                            Text("TOP CHASE")
                                .font(.system(size: 46, weight: .black, design: .rounded))
                                .kerning(2)
                                .foregroundStyle(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                                .shadow(color: .white.opacity(0.9), radius: 2)
                                .shadow(color: colors[0].opacity(0.9), radius: 16)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                            Text("The best card in \(setName)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.85))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .scaleEffect(slam ? 1 : 3)
                        .opacity(slam ? 1 : 0)
                        .offset(x: shake, y: shake * 0.4)

                        CardFace(card: card)
                            .frame(width: size.width, height: size.height)
                            .background {
                                HitGlow(tier: .big, cardSize: size, colors: [Self.gold] + colors)
                            }
                            .background {
                                if !Anim.reduced {
                                    // A ring pulses out from the card every 1.2 seconds.
                                    let pulse = (max(0, t - 0.9)).truncatingRemainder(dividingBy: 1.2) / 1.2
                                    RoundedRectangle(cornerRadius: size.width * 0.06)
                                        .stroke(AngularGradient(colors: [Self.gold] + colors + [Self.gold], center: .center), lineWidth: 4)
                                        .frame(width: size.width, height: size.height)
                                        .scaleEffect(1 + pulse * 0.6)
                                        .opacity(t > 0.9 ? (1 - pulse) * 0.8 : 0)
                                        .blur(radius: pulse * 5)
                                }
                            }
                            .rotation3DEffect(.degrees(rise ? sin(t * 1.3) * 6 : 70), axis: (x: 0.2, y: 1, z: 0), perspective: 0.5)
                            .scaleEffect(rise ? 1 : 0.4)
                            .offset(y: rise ? 0 : geo.size.height * 0.5)

                        VStack(spacing: 4) {
                            Text(card.name)
                                .font(.headline)
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            RollingQuote(value: price, spread: card.quoteSpread)
                                .font(.system(size: 26, weight: .black, design: .monospaced))
                                .foregroundStyle(LinearGradient(colors: [Color(red: 1, green: 0.95, blue: 0.7), Self.gold], startPoint: .top, endPoint: .bottom))
                            if newForMaster {
                                Label("NEW FOR YOUR MASTER SET", systemImage: "star.fill")
                                    .font(.system(size: 12, weight: .black, design: .rounded))
                                    .foregroundStyle(Color(red: 0.30, green: 0.95, blue: 0.72))
                            }
                            Text("Tap to keep going")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.7))
                                .opacity(t > 2.4 ? 1 : 0)
                                .padding(.top, 4)
                        }
                        .opacity(rise ? 1 : 0)
                    }
                    .padding(.horizontal, 20)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .onAppear {
                confetti = (0..<200).map { i in
                    Piece(x: .random(in: 0...1), delay: 0.6 + .random(in: 0...2.0), speed: .random(in: 200...440),
                          sway: .random(in: 8...36), spin: .random(in: -9...9), hue: .random(in: 0..<1), gold: i % 3 == 0,
                          size: CGSize(width: .random(in: 6...10), height: .random(in: 9...15)))
                }
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture(perform: onDone)
        .task {
            // A long build of clicks that speeds up, then the title slams, then the card rises.
            if !Anim.reduced {
                for i in 0..<14 {
                    Haptics.tick(0.25 + Double(i) * 0.05)
                    try? await Task.sleep(for: .milliseconds(max(18, 55 - i * 3)))
                }
            }
            withAnimation(Anim.of(.spring(response: 0.32, dampingFraction: 0.55)) ?? .linear(duration: 0)) { slam = true }
            Haptics.thunk()
            try? await Task.sleep(for: .milliseconds(90))
            Haptics.tap(.heavy)
            try? await Task.sleep(for: .milliseconds(90))
            Haptics.hit()
            try? await Task.sleep(for: .milliseconds(200))
            withAnimation(Anim.of(.spring(response: 0.6, dampingFraction: 0.72)) ?? .linear(duration: 0)) { rise = true }
            Haptics.crescendo(duration: 0.5, top: true)
            try? await Task.sleep(for: .milliseconds(650))
            if Anim.reduced {
                price = card.seen
            } else {
                withAnimation(.countUp(1.2)) { price = card.seen }
                Haptics.countUp(duration: 1.2, ticks: 10)
            }
            try? await Task.sleep(for: .seconds(5.5))
            onDone()
        }
    }
}

/// A four-point sparkle star.
func starPath(at c: CGPoint, r: Double) -> Path {
    let k = r * 0.22
    var path = Path()
    path.move(to: CGPoint(x: c.x, y: c.y - r))
    path.addLine(to: CGPoint(x: c.x + k, y: c.y - k))
    path.addLine(to: CGPoint(x: c.x + r, y: c.y))
    path.addLine(to: CGPoint(x: c.x + k, y: c.y + k))
    path.addLine(to: CGPoint(x: c.x, y: c.y + r))
    path.addLine(to: CGPoint(x: c.x - k, y: c.y + k))
    path.addLine(to: CGPoint(x: c.x - r, y: c.y))
    path.addLine(to: CGPoint(x: c.x - k, y: c.y - k))
    path.closeSubpath()
    return path
}
