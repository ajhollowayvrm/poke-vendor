import SwiftUI

/// One chat line in the live layer of a stream rip.
struct LiveLine: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let text: String
    let loud: Bool
}

/// The reactions that float up the right side for one hit.
struct ReactionBurst: Identifiable {
    let id = UUID()
    let count: Int
    let start = Date()
    let seed = UInt64.random(in: 1...1_000_000)
}

/// The live layer of a rip on a live stream (docs/18-ripping.md, Ripping on a live stream). The viewer count, chat that
/// reacts to each card, and hearts and flames that float up on a hit. It is only a look: the stream's own chat, tips,
/// and followers come from `StreamSession.ripDone` when the rip ends.
extension RipView {
    private static let pools: [HitTier: [String]] = [
        .none: ["next", "keep going", "bulk lol", "come on", "pack is cold", "nope", "ok next"],
        .small: ["nice", "ok ok", "{card}", "not bad", "I'll take it", "solid"],
        .medium: ["W PULL", "{card}!!", "LETS GO", "clean", "grade it", "W", "nice hit", "that's the one"],
        .big: ["NO WAY", "WWWW", "{card}!!!", "insane", "GRADE IT", "how much??", "chat is going crazy", "I'm shaking",
               "LETS GOOO", "biggest pull of the stream"],
    ]

    func liveLayer(_ layout: TableLayout) -> some View {
        ZStack(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Circle().fill(.red).frame(width: 7, height: 7)
                    Text("LIVE").font(.system(size: 11, weight: .black)).foregroundStyle(.red)
                    Image(systemName: "eye.fill").font(.system(size: 9)).foregroundStyle(Theme.muted)
                    RollingCount(value: Double(liveViewers))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Theme.text)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.black.opacity(0.55), in: Capsule())
                ForEach(liveLines) { line in
                    (Text(line.name).foregroundStyle(Theme.cyan).fontWeight(.semibold) + Text(" " + line.text))
                        .font(.system(size: line.loud ? 13 : 11, weight: line.loud ? .bold : .regular))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.black.opacity(0.5), in: Capsule())
                        .transition(.asymmetric(insertion: .move(edge: .leading).combined(with: .opacity), removal: .opacity))
                }
            }
            .frame(maxWidth: layout.size.width * 0.42, alignment: .leading)
            .padding(.leading, 12)
            .padding(.top, layout.topInset)
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: liveLines)
            FloatingReactions(bursts: liveBursts)
                .frame(width: 70, height: layout.size.height * 0.6)
                .position(x: layout.size.width - 36, y: layout.size.height - layout.bottomInset - layout.size.height * 0.3)
        }
        .frame(width: layout.size.width, height: layout.size.height, alignment: .topLeading)
        .allowsHitTesting(false)
    }

    /// Chat reacts to a card that turned face up. A hit brings more lines, floating reactions, and new viewers.
    func liveReact(to card: RipCard) {
        guard live != nil else { return }
        let tier = card.hitTier
        switch tier {
        case .none:
            if Double.random(in: 0..<1) < 0.3 { liveSay(Self.pools[.none] ?? [], count: 1, card: card) }
        case .small:
            liveSay(Self.pools[.small] ?? [], count: 1, card: card)
        case .medium:
            liveSay(Self.pools[.medium] ?? [], count: 3, card: card, loud: true)
            liveBursts.append(ReactionBurst(count: 14))
            withAnimation(.countUp(0.8)) { liveViewers += max(1, Int(Double(liveViewers) * .random(in: 0.03...0.07))) }
        case .big:
            liveSay(Self.pools[.big] ?? [], count: 6, card: card, loud: true)
            liveBursts.append(ReactionBurst(count: 34))
            withAnimation(.countUp(1.2)) { liveViewers += max(3, Int(Double(liveViewers) * .random(in: 0.1...0.2))) }
        }
        let now = Date()
        liveBursts.removeAll { now.timeIntervalSince($0.start) > FloatingReactions.life + 1 }
    }

    /// Adds `count` chat lines from `pool`, one after the other. Each line leaves after a few seconds; at most four show.
    func liveSay(_ pool: [String], count: Int, card: RipCard? = nil, loud: Bool = false) {
        guard live != nil, !pool.isEmpty else { return }
        Task {
            for k in 0..<count {
                if k > 0 { try? await Task.sleep(for: .milliseconds(Int.random(in: 160...420))) }
                let text = (pool.randomElement() ?? "").replacingOccurrences(of: "{card}", with: card?.name ?? "that")
                let line = LiveLine(name: StreamSession.names.randomElement() ?? "viewer", text: text, loud: loud)
                liveLines.append(line)
                if liveLines.count > 4 { liveLines.removeFirst(liveLines.count - 4) }
                Task {
                    try? await Task.sleep(for: .seconds(4.5))
                    liveLines.removeAll { $0.id == line.id }
                }
            }
        }
    }
}

/// Hearts, flames, claps, and stars that float up and sway, like the reactions on a live video.
struct FloatingReactions: View {
    let bursts: [ReactionBurst]
    static let life = 2.6

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: bursts.isEmpty)) { timeline in
            let now = timeline.date
            Canvas { context, size in
                let icons = (0..<4).compactMap { context.resolveSymbol(id: $0) }
                guard icons.count == 4 else { return }
                for burst in bursts {
                    var random = SeededRandom(seed: burst.seed)
                    for _ in 0..<burst.count {
                        let delay = Double(random.next()) * 1.2
                        let t = now.timeIntervalSince(burst.start) - delay
                        let kind = Int(random.next() * 4) % 4
                        let sway = (random.next() - 0.5) * 30
                        let speed = 0.75 + random.next() * 0.5
                        let scale = 0.7 + random.next() * 0.6
                        guard t > 0, t < Self.life else { continue }
                        let p = t / Self.life
                        let y = size.height * (1 - CGFloat(p * speed))
                        let x = size.width / 2 + sway + sin(t * 3 + Double(sway)) * 10
                        var c = context
                        c.opacity = p < 0.15 ? p / 0.15 : 1 - max(0, (p - 0.6) / 0.4)
                        c.translateBy(x: x, y: y)
                        c.scaleBy(x: scale * (p < 0.1 ? p * 10 : 1), y: scale * (p < 0.1 ? p * 10 : 1))
                        c.draw(icons[kind], at: .zero)
                    }
                }
            } symbols: {
                Image(systemName: "heart.fill").font(.title3).foregroundStyle(.pink).tag(0)
                Image(systemName: "flame.fill").font(.title3).foregroundStyle(.orange).tag(1)
                Image(systemName: "hands.clap.fill").font(.title3).foregroundStyle(.yellow).tag(2)
                Image(systemName: "star.fill").font(.title3).foregroundStyle(Theme.cyan).tag(3)
            }
        }
        .allowsHitTesting(false)
    }
}
