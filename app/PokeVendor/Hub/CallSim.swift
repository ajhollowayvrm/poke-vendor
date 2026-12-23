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

    /// The change in cash plus market value from each answer, averaged over many tries, and the average of a day.
    func runScenes() {
        var out: [String] = []
        let tries = 14
        func worth() -> Double {
            store.data.cash + store.data.raw.reduce(0) { $0 + $1.market } + store.data.slabs.reduce(0) { $0 + $1.market }
                + store.data.sealed.reduce(0) { $0 + store.market(of: $1) }
        }
        var bestSum = 0.0, anySum = 0.0, kinds = 0.0
        for tier in [0, 1_200] {
            bestSum = 0; anySum = 0; kinds = 0
            for kind in DailySceneKind.allCases {
                Self.sceneState(store)
                store.data.reputation = tier
                if kind == .interview { store.data.reputation = 1_200 }
                let start = store.data
                var value: [String: (sum: Double, n: Int, rep: Int)] = [:]
                for _ in 0..<tries {
                    store.data = start
                    guard let scene = store.makeDailyScene(kind) else { continue }
                    for choice in store.dailyChoices(scene) where choice.block == nil {
                        store.data = start
                        store.data.dailyScenes.today = scene
                        let before = worth()
                        store.answerDailyScene(choice.id)
                        let v = value[choice.id] ?? (0, 0, 0)
                        value[choice.id] = (v.sum + worth() - before, v.n + 1, v.rep + store.data.reputation - start.reputation)
                    }
                }
                let means = value.mapValues { $0.sum / Double(max(1, $0.n)) }
                guard !means.isEmpty else { continue }
                kinds += 1
                bestSum += means.values.max() ?? 0
                anySum += means.values.reduce(0, +) / Double(means.count)
                out.append("rep \(tier) \(kind.rawValue): " + value.keys.sorted().map { String(format: "%@ $%.0f/%+.1fr", $0, means[$0] ?? 0, Double(value[$0]?.rep ?? 0) / Double(max(1, value[$0]?.n ?? 1))) }.joined(separator: ", "))
            }
            out.append(String(format: "rep %d: the best answer $%.1f a day, a random answer $%.1f a day", tier, bestSum / kinds, anySum / kinds))
        }
        out.append("TEST OK: scenesim")
        try? out.joined(separator: "\n").write(to: URL.documentsDirectory.appending(path: "test-result.txt"), atomically: true, encoding: .utf8)
    }
}

extension CallSim {
    /// A full save for the daily scene and event aids.
    static func sceneState(_ store: GameStore) {
        store.startRun()
        store.addTestCash(5_000)
        store.data.reputation = 1_200
        store.testFollowers(1_200)
        if !store.hasAccount { store.createAccount("scenes") }
        store.post(.hotTake, subject: nil, value: 0)
        let prints = SetLibrary.set("prismatic-evolutions").prints
        for p in prints.filter({ (4...60).contains($0.market ?? 0) }).prefix(14) { store.addTestCard(p) }
        if let p = prints.first(where: { (60...200).contains($0.gradedPrice("psa9") ?? 0) }) { _ = store.addTestSlab(p, grade: SlabGrade(company: .psa, grade: 9)) }
        store.data.bulk.append(BulkGroup(ripID: UUID(), setSlug: "prismatic-evolutions", date: .now, cards: Array(prints.filter { ($0.market ?? 9) < 0.6 }.prefix(60))))
    }

    static func anyScene(_ kind: DailySceneKind, _ store: GameStore) -> DailyScene? {
        for _ in 0..<30 { if let scene = store.makeDailyScene(kind) { return scene } }
        return nil
    }
}
#endif
