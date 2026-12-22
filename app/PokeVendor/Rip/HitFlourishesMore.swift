import SwiftUI

// The flourishes of the other rarity families (docs/18-ripping.md, Hit flourishes): Black White Rare, Mega Attack,
// Futuristic, the shiny rarities, V, VMAX, VSTAR, rainbow, Radiant, Amazing, ACE SPEC, the ball reverses, the crest
// cards (LV.X, Prime, LEGEND, BREAK), and the vintage holo. Each one is a Canvas with one clock. No effect brightens the
// whole screen.

/// The time, the middle, and the size of the card for one frame of a flourish.
private struct Frame {
    let t: Double
    let center: CGPoint
    let card: CGSize

    /// 0 to 1 from `from` over `length` seconds, slow at the end.
    func ease(_ from: Double = 0, _ length: Double) -> Double { 1 - pow(1 - min(1, max(0, (t - from) / length)), 3) }
    /// 1, then down to 0 over the last `fade` seconds before `end`.
    func fade(end: Double, _ fade: Double = 0.6) -> Double { max(0, min(1, (end - t) / fade)) }
    func at(_ angle: Double, _ reach: Double) -> CGPoint { CGPoint(x: center.x + cos(angle) * reach, y: center.y + sin(angle) * reach) }
    func rect(_ scale: Double) -> CGRect {
        CGRect(x: center.x - card.width * scale / 2, y: center.y - card.height * scale / 2, width: card.width * scale, height: card.height * scale)
    }
}

/// One layer of a flourish from this file.
struct ExtraFlourish: View {
    let style: HitStyle
    let layer: FlourishLayer
    let cardSize: CGSize
    let start: Date

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let f = Frame(t: max(0, timeline.date.timeIntervalSince(start)), center: CGPoint(x: size.width / 2, y: size.height / 2), card: cardSize)
                guard f.t < style.hold else { return }
                let back = layer == .back
                switch style {
                case .blackWhite: back ? inkAndLight(context, f) : inkDrops(context, f)
                case .megaAttack: back ? speedLines(context, f) : cracks(context, f)
                case .futuristic: back ? neonGrid(context, f) : scanLines(context, f)
                case .shiny: shinyRing(context, f, back: back)
                case .v: if back { vOfLight(context, f) } else { sparks(context, f, count: 14) }
                case .vmax: back ? storm(context, f) : sparks(context, f, count: 26)
                case .vstar: back ? whiteStar(context, f) : sparks(context, f, count: 20)
                case .rainbow: back ? prism(context, f) : prismSweep(context, f)
                case .radiant: back ? facets(context, f) : sparks(context, f, count: 18)
                case .amazing: back ? splash(context, f) : splashDrops(context, f)
                case .aceSpec: if !back { techFrame(context, f) } else { frameGlow(context, f) }
                case .pokeBall, .masterBall: if back { ball(context, f) } else { sparks(context, f, count: 18) }
                case .crest: back ? crest(context, f) : crestFrame(context, f)
                case .pikachu: if back { lightning(context, f, count: 9) } else { sparks(context, f, count: 14) }
                case .vintage: cosmos(context, f, back: back)
                default: break
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var colors: [Color] { style.colors }

    // MARK: Black White Rare

    /// Two halves turn around each other behind the card: ink and light, each with an arm that swirls out.
    private func inkAndLight(_ context: GraphicsContext, _ f: Frame) {
        let fade = f.fade(end: style.hold, 0.9)
        let grow = f.ease(0, 0.6)
        let r = f.card.width * 1.15 * grow
        var c = context
        c.translateBy(x: f.center.x, y: f.center.y)
        c.rotate(by: .radians(f.t * 0.9))
        // A soft edge of light, so the ink half shows on the dark table.
        var glow = c
        glow.opacity = 0.55 * fade
        glow.addFilter(.blur(radius: 22))
        glow.stroke(Path(ellipseIn: CGRect(x: -r, y: -r, width: r * 2, height: r * 2)), with: .color(.white), lineWidth: 16)
        c.opacity = fade
        c.addFilter(.blur(radius: 1.2))
        for half in 0..<2 {
            var h = c
            h.rotate(by: .radians(Double(half) * .pi))
            let color: Color = half == 0 ? Color(white: 0.02) : Color(white: 0.6)
            // Half of the disk with an S edge, as two arcs of half the size.
            var path = Path()
            path.addArc(center: .zero, radius: r, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
            path.addArc(center: CGPoint(x: 0, y: r / 2), radius: r / 2, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: false)
            path.addArc(center: CGPoint(x: 0, y: -r / 2), radius: r / 2, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
            path.closeSubpath()
            h.fill(path, with: .color(color.opacity(half == 0 ? 1 : 0.7)))
            // Three arms that trail behind the turn.
            for arm in 0..<3 {
                var a = Path()
                let from = Double(arm) * 0.55 - 0.9
                for s in 0...24 {
                    let u = Double(s) / 24
                    let reach = r * (1 + u * 0.55 * f.ease(0.25, 1.1))
                    let point = CGPoint(x: cos(from - u * 1.5) * reach, y: sin(from - u * 1.5) * reach)
                    if s == 0 { a.move(to: point) } else { a.addLine(to: point) }
                }
                h.stroke(a, with: .color(color.opacity(0.85)), style: StrokeStyle(lineWidth: 10 - Double(arm) * 2.5, lineCap: .round))
            }
        }
    }

    /// Drops of ink and drops of light that fly out from the card, and a frame that is half black and half white.
    private func inkDrops(_ context: GraphicsContext, _ f: Frame) {
        var random = SeededRandom(seed: 1717)
        for i in 0..<64 {
            let angle = Double(random.next()) * 2 * .pi
            let reach = f.card.width * (0.7 + Double(random.next()) * 1.0)
            let delay = Double(random.next()) * 0.5
            let size = 4 + Double(random.next()) * 11
            let p = min(1, max(0, (f.t - delay) / 1.7))
            guard p > 0, p < 1 else { continue }
            let point = f.at(angle + p * 0.7, f.card.width * 0.45 + reach * (1 - pow(1 - p, 3)))
            let light = i.isMultiple(of: 2)
            var c = context
            c.opacity = min(1, (1 - p) * 1.8)
            let r = size * (1 - p * 0.5)
            let dot = CGRect(x: point.x - r / 2, y: point.y - r / 2, width: r, height: r)
            c.fill(light ? starPath(at: point, r: r) : Path(ellipseIn: dot), with: .color(light ? .white : .black))
            if !light { c.stroke(Path(ellipseIn: dot), with: .color(.white.opacity(0.7)), lineWidth: 1) }
        }
        let drop = f.ease(0.05, 0.35)
        let rect = f.rect(1.5 - 0.47 * drop)
        var c = context
        c.opacity = f.fade(end: 2.6, 1)
        c.stroke(Path(roundedRect: rect, cornerRadius: f.card.width * 0.06),
                 with: .linearGradient(Gradient(stops: [.init(color: .white, location: 0.5), .init(color: .black, location: 0.5)]),
                                       startPoint: CGPoint(x: rect.minX, y: rect.minY), endPoint: CGPoint(x: rect.maxX, y: rect.maxY)), lineWidth: 7)
    }

    // MARK: Mega Attack

    private func speedLines(_ context: GraphicsContext, _ f: Frame) {
        var random = SeededRandom(seed: UInt64(f.t * 14) &* 131 &+ 7)
        var c = context
        c.opacity = f.fade(end: 1.8)
        c.blendMode = .plusLighter
        for i in 0..<46 {
            let angle = Double(i) / 46 * 2 * .pi + Double(random.next()) * 0.1
            let from = f.card.width * (0.75 + Double(random.next()) * 0.3)
            let long = f.card.width * (0.3 + Double(random.next()) * 0.7)
            var line = Path()
            line.move(to: f.at(angle - 0.012, from + long))
            line.addLine(to: f.at(angle, from))
            line.addLine(to: f.at(angle + 0.012, from + long))
            c.fill(line, with: .color(colors[i % colors.count].opacity(0.8)))
        }
    }

    private func cracks(_ context: GraphicsContext, _ f: Frame) {
        // Cracks run out from the edges of the card, as if it hit the table.
        var random = SeededRandom(seed: 909)
        let grow = f.ease(0, 0.22)
        for i in 0..<11 {
            let angle = Double(i) / 11 * 2 * .pi + Double(random.next()) * 0.4
            var path = Path()
            let edge = CGPoint(x: f.center.x + cos(angle) * f.card.width * 0.5, y: f.center.y + sin(angle) * f.card.height * 0.5)
            path.move(to: edge)
            for s in 1...5 {
                let along = f.card.width * 0.12 * Double(s) * grow
                let side = (Double(random.next()) - 0.5) * 26
                path.addLine(to: CGPoint(x: edge.x + cos(angle) * along - sin(angle) * side, y: edge.y + sin(angle) * along + cos(angle) * side))
            }
            var glow = context
            glow.opacity = f.fade(end: 2.2, 1)
            glow.stroke(path, with: .color(colors[1]), style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .bevel))
            glow.stroke(path, with: .color(colors[2]), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .bevel))
        }
        rings(context, f, count: 2, length: 0.6, width: 9)
    }

    // MARK: Futuristic

    private func neonGrid(_ context: GraphicsContext, _ f: Frame) {
        var c = context
        c.opacity = f.fade(end: style.hold, 0.8) * f.ease(0, 0.3)
        c.blendMode = .plusLighter
        let w = f.card.width * 1.6, h = f.card.height * 0.95
        // A floor and a ceiling of lines that run to the middle, and cross lines that move toward the viewer.
        for side in [-1.0, 1.0] {
            for i in -7...7 {
                var path = Path()
                path.move(to: CGPoint(x: f.center.x + Double(i) * 14, y: f.center.y + side * h * 0.12))
                path.addLine(to: CGPoint(x: f.center.x + Double(i) * w * 0.2, y: f.center.y + side * h))
                c.stroke(path, with: .color(colors[0].opacity(0.7)), lineWidth: 1.6)
            }
            for i in 0..<8 {
                let u = (Double(i) / 8 + f.t * 0.35).truncatingRemainder(dividingBy: 1)
                let y = f.center.y + side * h * (0.12 + 0.88 * u * u)
                var path = Path()
                path.move(to: CGPoint(x: f.center.x - w * (0.2 + u), y: y))
                path.addLine(to: CGPoint(x: f.center.x + w * (0.2 + u), y: y))
                c.stroke(path, with: .color(colors[1].opacity(u)), lineWidth: 2)
            }
        }
    }

    private func scanLines(_ context: GraphicsContext, _ f: Frame) {
        let rect = f.rect(1)
        var c = context
        c.opacity = f.fade(end: 2.2)
        c.blendMode = .plusLighter
        // One bright bar passes over the card twice, with thin lines behind it.
        let u = (f.t / 0.8).truncatingRemainder(dividingBy: 1)
        if f.t < 1.6 {
            c.clip(to: Path(roundedRect: rect, cornerRadius: f.card.width * 0.05))
            for i in 0..<9 {
                let y = rect.minY + rect.height * u - Double(i) * 7
                c.fill(Path(CGRect(x: rect.minX, y: y, width: rect.width, height: i == 0 ? 4 : 1.5)),
                       with: .color(colors[0].opacity(i == 0 ? 0.9 : 0.5 - Double(i) * 0.05)))
            }
        }
        corners(context, f, scale: 1.12 + 0.3 * (1 - f.ease(0, 0.4)), end: 2.4)
    }

    /// Four corner brackets around the card.
    private func corners(_ context: GraphicsContext, _ f: Frame, scale: Double, end: Double) {
        let r = f.rect(scale)
        let arm = f.card.width * 0.18
        var path = Path()
        for (x, y, dx, dy) in [(r.minX, r.minY, 1.0, 1.0), (r.maxX, r.minY, -1.0, 1.0), (r.maxX, r.maxY, -1.0, -1.0), (r.minX, r.maxY, 1.0, -1.0)] {
            path.move(to: CGPoint(x: x + arm * dx, y: y))
            path.addLine(to: CGPoint(x: x, y: y))
            path.addLine(to: CGPoint(x: x, y: y + arm * dy))
        }
        var c = context
        c.opacity = f.fade(end: end)
        c.stroke(path, with: .color(colors[1].opacity(0.6)), lineWidth: 8)
        c.stroke(path, with: .color(colors[0]), lineWidth: 3)
    }

    // MARK: Shiny

    /// Stars burst out of the middle in a ring, one after the other, as a shiny Pokémon does in the games.
    private func shinyRing(_ context: GraphicsContext, _ f: Frame, back: Bool) {
        for wave in 0..<2 {
            let count = 12
            for i in 0..<count {
                guard i.isMultiple(of: 3) == back else { continue }
                let t = f.t - Double(wave) * 0.55 - Double(i) * 0.035
                guard t > 0, t < 1.2 else { continue }
                let p = t / 1.2
                let angle = Double(i) / Double(count) * 2 * .pi + Double(wave) * 0.26 + p * 0.8
                let point = CGPoint(x: f.center.x + cos(angle) * f.card.width * (0.25 + 0.65 * p), y: f.center.y + sin(angle) * f.card.height * (0.2 + 0.5 * p))
                var c = context
                c.blendMode = .plusLighter
                c.opacity = sin(p * .pi)
                let r = 22 * sin(min(1, p * 1.6) * .pi / 2) * (wave == 0 ? 1 : 0.75)
                c.fill(starPath(at: point, r: r * 1.5), with: .color(colors[i % colors.count].opacity(0.55)))
                c.fill(starPath(at: point, r: r), with: .color(.white))
            }
        }
        if back { rings(context, f, count: 2, length: 0.9, width: 5) }
    }

    // MARK: V, VMAX, VSTAR

    /// The shape of a V, wider than the card.
    private func vPath(_ f: Frame, grow: Double) -> Path {
        let w = f.card.width * 1.05 * grow, h = f.card.height * 0.72 * grow, arm = f.card.width * 0.34
        var path = Path()
        path.move(to: CGPoint(x: f.center.x - w, y: f.center.y - h))
        path.addLine(to: CGPoint(x: f.center.x - w + arm, y: f.center.y - h))
        path.addLine(to: CGPoint(x: f.center.x, y: f.center.y + h * 0.55))
        path.addLine(to: CGPoint(x: f.center.x + w - arm, y: f.center.y - h))
        path.addLine(to: CGPoint(x: f.center.x + w, y: f.center.y - h))
        path.addLine(to: CGPoint(x: f.center.x, y: f.center.y + h * 1.2))
        path.closeSubpath()
        return path
    }

    private func vOfLight(_ context: GraphicsContext, _ f: Frame) {
        let path = vPath(f, grow: f.ease(0, 0.35))
        var c = context
        c.opacity = f.fade(end: 2.2, 0.8)
        var glow = c
        glow.addFilter(.blur(radius: 18))
        glow.fill(path, with: .color(colors[0]))
        c.fill(path, with: .linearGradient(Gradient(colors: [colors[0], colors[1], colors[2]]), startPoint: CGPoint(x: f.center.x, y: f.center.y - f.card.height * 0.7),
                                           endPoint: CGPoint(x: f.center.x, y: f.center.y + f.card.height * 0.8)))
    }

    /// The red storm of a Dynamax: dark red clouds turn around the card, with lightning in them.
    private func storm(_ context: GraphicsContext, _ f: Frame) {
        let fade = f.fade(end: style.hold, 0.9) * f.ease(0, 0.35)
        for i in 0..<16 {
            let angle = Double(i) / 16 * 2 * .pi + f.t * (1.5 + Double(i % 3) * 0.3)
            let reach = f.card.width * (0.7 + 0.22 * sin(f.t * 2 + Double(i)))
            let point = CGPoint(x: f.center.x + cos(angle) * reach, y: f.center.y + sin(angle) * reach * 1.05)
            let r = f.card.width * (0.26 + 0.06 * Double(i % 4))
            var c = context
            c.opacity = 0.7 * fade
            c.addFilter(.blur(radius: 16))
            c.fill(Path(ellipseIn: CGRect(x: point.x - r, y: point.y - r * 0.7, width: r * 2, height: r * 1.4)), with: .color(colors[i % 3]))
        }
        lightning(context, f, count: 4)
    }

    /// Bolts that change shape about 11 times a second.
    private func lightning(_ context: GraphicsContext, _ f: Frame, count: Int) {
        var random = SeededRandom(seed: UInt64(f.t * 11) &* 7_919 &+ 3)
        var c = context
        c.opacity = f.fade(end: style.hold, 0.9)
        c.blendMode = .plusLighter
        for _ in 0..<count {
            let angle = Double(random.next()) * 2 * .pi
            var path = Path()
            path.move(to: f.at(angle, f.card.width * 0.6))
            for s in 1...5 {
                let turn: Double = (Double(random.next()) - 0.5) * 0.35
                path.addLine(to: f.at(angle + turn, f.card.width * (0.6 + Double(s) * 0.13)))
            }
            c.stroke(path, with: .color(colors[0].opacity(0.6)), style: StrokeStyle(lineWidth: 7, lineJoin: .round))
            c.stroke(path, with: .color(colors[style == .vmax ? 3 : 1]), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
        }
    }

    /// A large white star with a gold edge opens behind the card and turns slowly.
    private func whiteStar(_ context: GraphicsContext, _ f: Frame) {
        let fade = f.fade(end: style.hold, 0.8)
        var c = context
        c.translateBy(x: f.center.x, y: f.center.y)
        c.rotate(by: .radians(f.t * 0.35))
        let r = f.card.width * 1.35 * f.ease(0, 0.5)
        for (i, scale) in [1.0, 0.62].enumerated() {
            var s = c
            s.rotate(by: .radians(Double(i) * .pi / 4))
            s.opacity = fade * (i == 0 ? 0.85 : 0.65)
            var glow = s
            glow.addFilter(.blur(radius: 16))
            glow.fill(starPath(at: .zero, r: r * scale), with: .color(colors[1]))
            s.fill(starPath(at: .zero, r: r * scale), with: .radialGradient(Gradient(colors: [.white, colors[0], colors[1]]), center: .zero, startRadius: 0, endRadius: r * scale))
        }
    }

    // MARK: Rainbow

    /// Rings in the colors of a prism that open one after the other.
    private func prism(_ context: GraphicsContext, _ f: Frame) {
        for i in 0..<7 {
            let p = f.ease(Double(i) * 0.1, 1.6)
            guard p > 0 else { continue }
            var c = context
            c.opacity = f.fade(end: style.hold, 1) * 0.75
            c.addFilter(.blur(radius: 5))
            let r = f.card.width * (0.55 + (0.95 - Double(i) * 0.085) * p)
            c.stroke(Path(ellipseIn: CGRect(x: f.center.x - r, y: f.center.y - r, width: r * 2, height: r * 2)),
                     with: .color(Color(hue: Double(i) / 7, saturation: 0.55, brightness: 1)), lineWidth: f.card.width * 0.075)
        }
    }

    private func prismSweep(_ context: GraphicsContext, _ f: Frame) {
        let rect = f.rect(1)
        let p = (f.t - 0.15) / 0.9
        if p > 0, p < 1 {
            var c = context
            c.clip(to: Path(roundedRect: rect, cornerRadius: f.card.width * 0.05))
            c.blendMode = .plusLighter
            let x = rect.minX - rect.width * 0.6 + rect.width * 2.2 * p
            let hues: [Color] = (0...6).map { (i: Int) -> Color in
                let edge = i == 0 || i == 6
                return Color(hue: Double(i) / 7, saturation: 0.6, brightness: 1).opacity(edge ? 0 : 0.6)
            }
            c.fill(Path(rect), with: .linearGradient(Gradient(colors: hues), startPoint: CGPoint(x: x - 60, y: rect.minY), endPoint: CGPoint(x: x + 60, y: rect.minY + 50)))
        }
        sparks(context, f, count: 22)
    }

    // MARK: Radiant, Amazing

    /// Cut facets of light around the card that light up in turn.
    private func facets(_ context: GraphicsContext, _ f: Frame) {
        let count = 18
        let grow = f.ease(0, 0.45)
        for i in 0..<count {
            let a = Double(i) / Double(count) * 2 * .pi, step = 2 * .pi / Double(count)
            let long = f.card.width * (i.isMultiple(of: 2) ? 1.3 : 1.0) * grow
            var path = Path()
            path.move(to: f.at(a, f.card.width * 0.3))
            path.addLine(to: f.at(a + step * 0.5, long))
            path.addLine(to: f.at(a + step, f.card.width * 0.3))
            path.closeSubpath()
            var c = context
            c.opacity = f.fade(end: 2.5, 0.8) * (0.4 + 0.6 * pow(max(0, sin(f.t * 5 - a * 2)), 2))
            c.fill(path, with: .color(colors[i % colors.count]))
            c.stroke(path, with: .color(.white.opacity(0.7)), lineWidth: 1)
        }
    }

    /// Splashes of paint in full color that burst past the edge of the art.
    private func splash(_ context: GraphicsContext, _ f: Frame) {
        var random = SeededRandom(seed: 5150)
        for i in 0..<10 {
            let angle = Double(i) / 10 * 2 * .pi + Double(random.next()) * 0.4
            let grow = f.ease(Double(i) * 0.04, 0.5)
            let share: Double = 0.75 + Double(random.next()) * 0.5
            let long: Double = f.card.width * share * grow
            let wide: Double = 0.26 + Double(random.next()) * 0.16
            let root: Double = f.card.width * 0.3
            let bend: Double = long * 0.8
            var path = Path()
            path.move(to: f.at(angle - wide, root))
            path.addQuadCurve(to: f.at(angle, long), control: f.at(angle - wide * 0.7, bend))
            path.addQuadCurve(to: f.at(angle + wide, root), control: f.at(angle + wide * 0.7, bend))
            let tip: CGPoint = f.at(angle, long)
            let r: Double = f.card.width * (0.1 + 0.05 * Double(i % 3)) * grow
            path.addEllipse(in: CGRect(x: tip.x - r, y: tip.y - r, width: r * 2, height: r * 2))
            var c = context
            c.opacity = f.fade(end: 2.5, 0.8) * 0.9
            c.addFilter(.blur(radius: 1.5))
            c.fill(path, with: .color(colors[i % colors.count]))
        }
    }

    private func splashDrops(_ context: GraphicsContext, _ f: Frame) {
        var random = SeededRandom(seed: 616)
        for i in 0..<34 {
            let angle = Double(random.next()) * 2 * .pi, reach = 0.5 + Double(random.next()) * 0.9
            let p = min(1, max(0, (f.t - 0.1 - Double(random.next()) * 0.3) / 1.4))
            guard p > 0, p < 1 else { continue }
            var point = f.at(angle, f.card.width * (0.5 + reach * (1 - pow(1 - p, 3))))
            point.y += 80 * p * p
            let r = 3 + Double(random.next()) * 5
            var c = context
            c.opacity = 1 - p
            c.fill(Path(ellipseIn: CGRect(x: point.x - r, y: point.y - r, width: r * 2, height: r * 2)), with: .color(colors[i % colors.count]))
        }
    }

    // MARK: ACE SPEC

    private func frameGlow(_ context: GraphicsContext, _ f: Frame) {
        var c = context
        c.opacity = f.fade(end: 2.3) * (0.6 + 0.3 * sin(f.t * 8))
        c.addFilter(.blur(radius: 20))
        c.stroke(Path(roundedRect: f.rect(1.12), cornerRadius: 14), with: .color(colors[0]), lineWidth: 34)
    }

    /// Two frames that lock around the card, with a light that runs along each.
    private func techFrame(_ context: GraphicsContext, _ f: Frame) {
        for i in 0..<2 {
            let scale = 1.05 + Double(i) * 0.09 + 0.6 * (1 - f.ease(Double(i) * 0.12, 0.35))
            let path = Path(roundedRect: f.rect(scale), cornerRadius: 6)
            var c = context
            c.opacity = f.fade(end: 2.3) * f.ease(Double(i) * 0.12, 0.2)
            c.stroke(path, with: .color(colors[i]), lineWidth: i == 0 ? 4 : 2)
            let head = (f.t * 0.7 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1)
            c.stroke(path.trimmedPath(from: head, to: min(1, head + 0.12)), with: .color(.white), style: StrokeStyle(lineWidth: 6, lineCap: .round))
        }
        corners(context, f, scale: 1.26, end: 2.3)
    }

    // MARK: Ball reverse

    /// A ball behind the card that opens: the two halves move apart, and light shows between them.
    private func ball(_ context: GraphicsContext, _ f: Frame) {
        let fade = f.fade(end: style.hold, 0.7)
        let r = f.card.width * 0.98 * f.ease(0, 0.3)
        let gap = f.card.height * 0.2 * f.ease(0.35, 0.5)
        var light = context
        light.opacity = fade * f.ease(0.35, 0.3)
        light.addFilter(.blur(radius: 14))
        light.fill(Path(CGRect(x: f.center.x - r, y: f.center.y - gap, width: r * 2, height: gap * 2)), with: .color(colors[2]))
        for top in [true, false] {
            var c = context
            c.opacity = fade
            c.translateBy(x: f.center.x, y: f.center.y + (top ? -gap : gap))
            var half = Path()
            half.addArc(center: .zero, radius: r, startAngle: .degrees(top ? 180 : 0), endAngle: .degrees(top ? 360 : 180), clockwise: false)
            half.closeSubpath()
            c.fill(half, with: .linearGradient(Gradient(colors: top ? [colors[0], colors[1]] : [Color(white: 0.92), Color(white: 0.6)]),
                                               startPoint: CGPoint(x: -r, y: top ? -r : 0), endPoint: CGPoint(x: r, y: top ? 0 : r)))
            c.stroke(half, with: .color(Color(white: 0.08)), lineWidth: 7)
            if top, style == .masterBall {
                // The two pink spots and the M of a Master Ball.
                for x in [-0.62, 0.62] {
                    c.fill(Path(ellipseIn: CGRect(x: r * x - r * 0.17, y: -r * 0.72, width: r * 0.34, height: r * 0.34)), with: .color(Color(red: 0.95, green: 0.35, blue: 0.7)))
                }
                c.draw(Text("M").font(.system(size: r * 0.4, weight: .black, design: .rounded)).foregroundStyle(.white), at: CGPoint(x: 0, y: -r * 0.78))
            }
        }
    }

    // MARK: The crest cards

    /// Bars of gold and silver light in a fan, as a medal.
    private func crest(_ context: GraphicsContext, _ f: Frame) {
        let grow = f.ease(0, 0.5)
        for i in 0..<24 {
            let a = Double(i) / 24 * 2 * .pi + 0.13
            let long = f.card.width * (i.isMultiple(of: 2) ? 1.25 : 1.02) * grow
            var path = Path()
            path.move(to: f.at(a, f.card.width * 0.35))
            path.addLine(to: f.at(a, long))
            var c = context
            c.opacity = f.fade(end: 2.6, 0.8) * (0.6 + 0.4 * sin(f.t * 4 + Double(i)))
            c.stroke(path, with: .linearGradient(Gradient(colors: [colors[i % 2], colors[2]]), startPoint: f.center, endPoint: f.at(a, long)),
                     style: StrokeStyle(lineWidth: i.isMultiple(of: 2) ? 13 : 7, lineCap: .round))
        }
    }

    private func crestFrame(_ context: GraphicsContext, _ f: Frame) {
        let rect = f.rect(1.55 - 0.51 * f.ease(0, 0.35))
        var c = context
        c.opacity = f.fade(end: 2.2, 0.9)
        c.stroke(Path(roundedRect: rect, cornerRadius: f.card.width * 0.06),
                 with: .linearGradient(Gradient(colors: [colors[0], colors[2], colors[1], colors[2], colors[0]]), startPoint: CGPoint(x: rect.minX, y: rect.minY),
                                       endPoint: CGPoint(x: rect.maxX, y: rect.maxY)), lineWidth: 6)
        sparks(context, f, count: 16)
    }

    // MARK: Vintage holo

    /// Slow orbs and stars, as the cosmos foil of an old holo.
    private func cosmos(_ context: GraphicsContext, _ f: Frame, back: Bool) {
        var random = SeededRandom(seed: 1999)
        for i in 0..<30 {
            let angle = Double(random.next()) * 2 * .pi, reach = 0.55 + Double(random.next()) * 0.65
            let size = 5 + Double(random.next()) * 15, phase = Double(random.next()) * 6
            guard (i % 3 != 0) == back else { continue }
            let a = angle + f.t * 0.3
            let point = CGPoint(x: f.center.x + cos(a) * f.card.width * reach * f.ease(0, 0.9), y: f.center.y + sin(a) * f.card.height * reach * 0.8 * f.ease(0, 0.9))
            var c = context
            c.blendMode = .plusLighter
            c.opacity = f.fade(end: style.hold, 0.9) * (0.45 + 0.4 * sin(f.t * 3 + phase))
            if i % 4 == 0 {
                c.fill(starPath(at: point, r: size), with: .color(.white))
            } else {
                c.fill(Path(ellipseIn: CGRect(x: point.x - size, y: point.y - size, width: size * 2, height: size * 2)),
                       with: .radialGradient(Gradient(colors: [.white.opacity(0.9), colors[i % colors.count].opacity(0.7), .clear]), center: point, startRadius: 0, endRadius: size))
            }
        }
    }

    // MARK: Shared

    /// Sparks that fly out from the edge of the card.
    private func sparks(_ context: GraphicsContext, _ f: Frame, count: Int) {
        var random = SeededRandom(seed: 321)
        for i in 0..<count {
            let angle = Double(i) / Double(count) * 2 * .pi + Double(random.next()) * 0.3
            let p = min(1, max(0, (f.t - 0.1 - Double(random.next()) * 0.6) / 1.1))
            let reach = 0.35 + Double(random.next()) * 0.5
            guard p > 0, p < 1 else { continue }
            let far = reach * (1 - pow(1 - p, 2))
            let point = CGPoint(x: f.center.x + cos(angle) * f.card.width * (0.5 + far), y: f.center.y + sin(angle) * (f.card.height * 0.5 + f.card.width * far))
            var c = context
            c.blendMode = .plusLighter
            c.opacity = sin(p * .pi)
            c.fill(starPath(at: point, r: 7 + Double(i % 4) * 3), with: .color(colors[i % colors.count]))
        }
    }

    /// Rings with the shape of the card that grow and fade.
    private func rings(_ context: GraphicsContext, _ f: Frame, count: Int, length: Double, width: Double) {
        for i in 0..<count {
            let p = min(1, max(0, (f.t - Double(i) * 0.2) / length))
            guard p > 0, p < 1 else { continue }
            var c = context
            c.opacity = 1 - p
            c.stroke(Path(roundedRect: f.rect(1 + p * 0.5), cornerRadius: f.card.width * 0.08), with: .color(colors[i % colors.count]), lineWidth: width * (1 - p * 0.6))
        }
    }
}

extension HitStyle {
    /// The colors of the families in this file.
    var extraColors: [Color] {
        func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }
        return switch self {
        case .blackWhite: [.white, Color(white: 0.55), Color(white: 0.85), Color(white: 0.3)]
        case .megaAttack: [rgb(1, 0.55, 0.12), rgb(1, 0.25, 0.12), rgb(1, 0.92, 0.5), .white]
        case .futuristic: [rgb(0.25, 1, 0.95), rgb(1, 0.25, 0.85), rgb(0.5, 0.45, 1), .white]
        case .shiny: [rgb(0.65, 0.95, 1), rgb(1, 0.85, 0.45), rgb(0.85, 0.8, 1), .white]
        case .v: [rgb(1, 0.35, 0.35), rgb(1, 0.75, 0.75), rgb(0.55, 0.65, 1), .white]
        case .vmax: [rgb(0.95, 0.12, 0.3), rgb(0.6, 0.05, 0.3), rgb(1, 0.35, 0.5), rgb(1, 0.75, 0.85)]
        case .vstar: [rgb(1, 0.97, 0.85), rgb(1, 0.8, 0.35), .white, rgb(0.85, 0.9, 1)]
        case .rainbow: [rgb(1, 0.65, 0.8), rgb(1, 0.95, 0.65), rgb(0.65, 1, 0.85), rgb(0.65, 0.8, 1), rgb(0.85, 0.7, 1)]
        case .radiant: [rgb(1, 0.9, 0.45), rgb(0.55, 0.9, 1), rgb(1, 0.6, 0.85), .white]
        case .amazing: [rgb(1, 0.3, 0.35), rgb(1, 0.75, 0.2), rgb(0.3, 0.85, 0.45), rgb(0.25, 0.6, 1), rgb(0.7, 0.35, 1)]
        case .aceSpec: [rgb(1, 0.2, 0.7), rgb(1, 0.65, 0.9), rgb(0.7, 0.2, 1), .white]
        case .pokeBall: [rgb(1, 0.25, 0.22), rgb(0.75, 0.08, 0.1), rgb(1, 0.95, 0.8), .white]
        case .masterBall: [rgb(0.62, 0.3, 0.95), rgb(0.35, 0.12, 0.65), rgb(1, 0.75, 0.95), rgb(1, 0.45, 0.8)]
        case .crest: [rgb(1, 0.82, 0.35), rgb(0.82, 0.87, 0.95), .white, rgb(0.85, 0.62, 0.2)]
        case .pikachu: [rgb(1, 0.9, 0.25), rgb(1, 0.98, 0.7), rgb(0.95, 0.3, 0.2), rgb(1, 0.7, 0.1)]
        case .vintage: [rgb(0.55, 0.75, 1), rgb(0.8, 0.6, 1), rgb(1, 0.85, 0.6), rgb(0.6, 1, 0.85)]
        default: [.white, .white, .white, .white]
        }
    }
}

extension Haptics {
    /// The haptic patterns of the families in this file.
    @MainActor static func extraFlourish(_ style: HitStyle) {
        /// Ticks with a wait in milliseconds before each one.
        func ticks(_ beats: [(wait: Int, intensity: Double)], hitAt end: Bool = false) {
            Task { @MainActor in
                for beat in beats {
                    try? await Task.sleep(for: .milliseconds(beat.wait))
                    tick(beat.intensity)
                }
                if end { hit() }
            }
        }
        switch style {
        case .blackWhite:
            // Two heavy beats, one for each half, a long rumble that grows, and a strong end.
            Task { @MainActor in
                tap(.heavy)
                try? await Task.sleep(for: .milliseconds(160))
                tap(.heavy)
                try? await Task.sleep(for: .milliseconds(120))
                crescendo(duration: 0.8, top: true)
            }
        case .megaAttack:
            Task { @MainActor in
                thunk()
                try? await Task.sleep(for: .milliseconds(110))
                tap(.heavy)
                try? await Task.sleep(for: .milliseconds(80))
                tap(.heavy)
                hit()
            }
        case .futuristic: ticks((0..<12).map { (55, $0.isMultiple(of: 3) ? 0.9 : 0.35) }, hitAt: true)
        case .shiny: ticks((0..<9).map { (60, 0.3 + Double($0) * 0.07) })
        case .v: ticks([(0, 1), (90, 0.6), (90, 1)], hitAt: true)
        case .vmax: crescendo(duration: 0.6, top: true)
        case .vstar: ticks([(0, 0.4), (80, 0.6), (80, 0.8), (80, 1)], hitAt: true)
        case .rainbow: ticks((0..<7).map { (75, 0.35 + Double($0) * 0.09) }, hitAt: true)
        case .radiant: ticks([(0, 0.9), (120, 0.5), (60, 0.9), (120, 0.5), (60, 0.9)])
        case .amazing: ticks([(0, 1), (60, 0.8), (90, 0.6), (120, 0.4), (150, 0.3)])
        case .aceSpec:
            Task { @MainActor in
                tap(.rigid)
                try? await Task.sleep(for: .milliseconds(130))
                tap(.rigid)
                hit()
            }
        case .pokeBall, .masterBall:
            // Three shakes of the ball, then it opens.
            Task { @MainActor in
                for _ in 0..<(style == .masterBall ? 1 : 2) {
                    tap(.soft)
                    try? await Task.sleep(for: .milliseconds(130))
                }
                thunk()
                hit()
            }
        case .crest: ticks([(0, 0.6), (110, 0.8), (110, 1)], hitAt: true)
        case .pikachu: ticks([(0, 1), (60, 0.5), (60, 0.8), (60, 0.5)])
        case .vintage: ticks([(0, 0.5), (190, 0.4), (190, 0.3)])
        default: hit()
        }
    }
}
