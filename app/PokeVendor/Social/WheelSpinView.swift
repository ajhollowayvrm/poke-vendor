import SwiftUI

/// What a spin screen opens for: the series, and whether it is a re-spin of wheel 1.
struct SpinRequest: Identifiable {
    let id = UUID()
    let seriesID: UUID
    let respin: Bool
}

/// One wheel: its labels and the slice that wins.
private struct WheelFace {
    let labels: [String]
    let winner: Int
}

/// The pie slice of one label. The wheel has no shape that the system draws, so the slice is a list of points.
private struct WheelSlice: Shape {
    let index: Int
    let count: Int

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        let step = 2 * Double.pi / Double(count)
        var path = Path()
        path.move(to: center)
        for k in 0...8 {
            // Angle 0 is the top. It grows clockwise.
            let a = (Double(index) + Double(k) / 8) * step
            path.addLine(to: CGPoint(x: center.x + radius * CGFloat(sin(a)), y: center.y - radius * CGFloat(cos(a))))
        }
        path.closeSubpath()
        return path
    }
}

private struct SpinWheel: View {
    let face: WheelFace
    let angle: Double

    private static let colors: [Color] = [Theme.cyan, Theme.orange, Theme.green, .purple, .pink, .yellow]
    private let size: CGFloat = 300

    var body: some View {
        let n = face.labels.count
        let step = 360 / Double(n)
        ZStack {
            ForEach(0..<n, id: \.self) { i in
                WheelSlice(index: i, count: n)
                    .fill(Self.colors[i % Self.colors.count].opacity(0.32))
                WheelSlice(index: i, count: n).stroke(Theme.background, lineWidth: 2)
                Text(face.labels[i])
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(width: 96)
                    .offset(x: 98)
                    .rotationEffect(.degrees((Double(i) + 0.5) * step - 90))
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(angle))
        .overlay(alignment: .top) {
            Image(systemName: "arrowtriangle.down.fill")
                .font(.title)
                .foregroundStyle(.red)
                .offset(y: -18)
        }
    }
}

/// The spin: a full-screen moment. The wheel turns, slows, and lands, with haptic ticks that slow down and a hit haptic
/// on the result. It has no sound. With Reduce Motion, the wheel lands at once. The result is saved before the wheel
/// turns, so leaving the screen does not roll again (docs/59-wheel-challenges.md, The wheels).
struct WheelSpinView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let request: SpinRequest
    @State private var face: WheelFace?
    @State private var angle = 0.0
    @State private var title = "Spin the wheel"
    @State private var lines: [String] = []
    @State private var finished = false
    @State private var failed = false

    private static let duration = 4.2

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Text(title).font(.title2.bold())
            if let face {
                SpinWheel(face: face, angle: angle)
            } else if !failed {
                ProgressView()
            }
            VStack(spacing: 4) {
                ForEach(lines, id: \.self) { Text($0).font(.headline.monospaced()).foregroundStyle(Theme.cyan) }
                if failed { Text("There is nothing to spin.").foregroundStyle(Theme.orange) }
            }
            Spacer()
            if finished || failed {
                Button("Done") { dismiss() }
                    .primaryButton()
                    .tint(Theme.cyan)
                    .controlSize(.large)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background.ignoresSafeArea())
        .foregroundStyle(Theme.text)
        .interactiveDismissDisabled(!finished && !failed)
        .task { await run() }
    }

    private func run() async {
        guard let s = store.data.shorts.series.first(where: { $0.id == request.seriesID }) else { return failed = true }
        let input = store.wheelInput(s)
        let options = store.hasTargetWheel(s) ? await Task.detached { WheelChallenge.options(input) }.value : WheelOptions()
        guard let spin = store.spinWheel(request.seriesID, options: options, respin: request.respin) else { return failed = true }
        if store.hasTargetWheel(s) {
            title = request.respin ? "Re-spin" : "Who is it?"
            let names = s.format == .pokedex ? options.pokemon.map(Pokedex.name) : options.sets.map { SetLibrary.set($0).name }
            let name = store.wheelTargetName(s, spin)
            await turn(label: name, from: names)
            lines.append(name)
        }
        if !request.respin, let bounds = s.challengeRules.wheel?.bounds {
            title = "How many packs?"
            await turn(label: String(spin.packs), from: bounds.map { String($0) })
            lines.append(WheelChallenge.packs(spin.packs))
        } else if request.respin, spin.packs > 0 {
            lines.append("The packs stay at \(spin.packs).")
        }
        title = "The wheel says"
        Haptics.hit()
        finished = true
    }

    /// Turns one wheel to its winner: 12 slices at most, the winner and random others.
    private func turn(label: String, from pool: [String]) async {
        let others = Array(pool.filter { $0 != label }.shuffled().prefix(11))
        var labels = others
        let winner = Int.random(in: 0...labels.count)
        labels.insert(label, at: winner)
        face = WheelFace(labels: labels, winner: winner)
        angle = 0
        let step = 360 / Double(labels.count)
        let jitter = Double.random(in: -0.3...0.3)
        let total = 360 * 4 + 360 - (Double(winner) + 0.5 + jitter) * step
        guard !Anim.reduced else {
            angle = total
            try? await Task.sleep(for: .milliseconds(400))
            return
        }
        // The slice under the pointer at the top.
        func slice(_ a: Double) -> Int {
            let back = (360 - a.truncatingRemainder(dividingBy: 360)).truncatingRemainder(dividingBy: 360)
            return Int(back / step) % labels.count
        }
        let start = Date()
        var last = slice(0)
        var lastTick = 0.0
        while true {
            let t = Date().timeIntervalSince(start)
            let u = min(1, t / Self.duration)
            // The wheel slows down with a cubic ease-out. The ticks follow the slices, so they slow down with it.
            angle = total * (1 - pow(1 - u, 3))
            let now = slice(angle)
            if now != last {
                last = now
                if t - lastTick >= 0.045 {
                    lastTick = t
                    Haptics.tick(0.3 + 0.45 * (1 - u))
                }
            }
            if u >= 1 { break }
            try? await Task.sleep(for: .milliseconds(16))
        }
        try? await Task.sleep(for: .milliseconds(500))
    }
}
