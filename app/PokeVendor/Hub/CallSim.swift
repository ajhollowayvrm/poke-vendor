#if DEBUG
import Foundation

/// Balance aid: `-callsim` (docs/74-market-calls.md). It takes random targets on random days in many runs and counts how a
/// call ends. It writes Documents/test-result.txt and replaces the save.
@MainActor
struct CallSim {
    let store: GameStore

    func run() {
        var out: [String] = []
        // By kind and days: up moves, down moves, even.
        var counts: [String: [Int]] = [:]
        var rng = SeededRandom(seed: 99)
        for run in 0..<24 {
            PriceCycle.sync(seed: UInt64(run + 1) &* 0x9E37_79B9_7F4A_7C15, day: 0, events: [], boosts: [])
            for _ in 0..<60 {
                guard let target = GameStore.randomCallTarget(&rng) else { continue }
                let kind = switch target { case .card: "card"; case .sealed: "sealed"; case .set: "set" }
                let day = rng.int(10...700)
                let start = target.price(day: day)
                guard start > 0 else { continue }
                for days in Balance.callDays {
                    let change = target.price(day: day + days) / start - 1
                    let i = change >= Balance.callMove ? 0 : change <= -Balance.callMove ? 1 : 2
                    counts["\(kind) \(days)", default: [0, 0, 0]][i] += 1
                }
            }
        }
        for (key, c) in counts.sorted(by: { $0.key < $1.key }) {
            let n = Double(max(1, c.reduce(0, +)))
            out.append(String(format: "%@ days: up %.0f%%, down %.0f%%, even %.0f%% of %.0f", key, Double(c[0]) / n * 100, Double(c[1]) / n * 100, Double(c[2]) / n * 100, n))
        }
        out.append("TEST OK: callsim")
        let text = out.joined(separator: "\n")
        print(text)
        try? text.write(to: URL.documentsDirectory.appending(path: "test-result.txt"), atomically: true, encoding: .utf8)
    }
}
#endif
