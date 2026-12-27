#if DEBUG
import SwiftUI

/// Verify mode (`-verify <run id>`): it runs the registry of checks on the real game code and writes a results file.
/// `tools/dev/verify.sh` is the runner. It is not a test target. See docs/INFLUENCER_PACK_IMPLEMENTATION_NOTES.md.
/// No screen of the game opens.
///
/// Verify mode does not protect the save of the player. AJ ruled on 2026-12-23 that his saves are disposable. Do not
/// add a protection again. Each test world has its own file only so that two worlds do not write to one file.
///
/// The results file is Documents/verify-results.txt, as plain text. The game writes it again after each check. The line
/// `END` is the last line of a complete file. While a check runs, the file has `BEGIN <check>`. When the app crashes,
/// `verify.sh` starts it again with `-verifyresume`: the check gets a FAIL with the crash, and the next checks run.
///
///     VERIFY run=<id>
///     PASS <check> <seconds>s covers: <guardrail items>
///       . <a number that the check observed>
///     FAIL <check> <seconds>s covers: <guardrail items>
///       x <the invariant that broke, with its values>
///     KNOWN <check> <seconds>s covers: <guardrail items>
///       k <an accepted failure>
///     TIME seconds=<s>
///     <n> checks: <n> passed, <n> failed, <n> known (<check names>)
///     END
enum Verify {
    static let isOn = ProcessInfo.processInfo.arguments.contains("-verify")

    /// The text after an argument.
    static func argument(_ name: String) -> String? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
        return args[i + 1]
    }

    /// The part of a list of cases that this run has: all of them, or every n-th one with `-only <name>#<k>/<n>`.
    static func slice<T>(_ cases: [T]) -> [T] {
        let parts = argument("-only")?.split(separator: "#").last?.split(separator: "/").compactMap { Int($0) } ?? []
        guard parts.count == 2, parts[1] > 0 else { return cases }
        return cases.enumerated().filter { $0.offset % parts[1] == parts[0] % parts[1] }.map(\.element)
    }

    // MARK: Files

    /// The folder of the save files of the test worlds. Each run empties it.
    static let scratch = URL.temporaryDirectory.appending(path: "verify", directoryHint: .isDirectory)

    static func newSaveURL() -> URL { scratch.appending(path: "game-\(UUID().uuidString).json") }

    // MARK: Worlds

    /// A new game in memory with a fixed market seed, so two runs of a check see the same world.
    @MainActor
    static func world(seed: UInt64 = 0x5EED_0001) -> GameStore {
        let store = GameStore(at: newSaveURL())
        store.data.marketSeed = seed
        store.data.creator.influencers = [:]
        store.seedInfluencers()
        // The flipper rivals roll with the system generator. The creator checks do not use them.
        store.data.rivals = []
        // The market events of a new game come from the system generator, and they move the prices.
        store.data.marketEvents = []
        store.data.houseRules = HouseRuleState(picked: rules.reduce(into: [:]) { $0[$1.key.rawValue] = $1.value })
        store.applyHouseRules()
        store.syncMarket()
        return store
    }

    /// The house rules of each new world. Only the `house-rules` check sets them. All other checks run with the defaults.
    @MainActor static var rules: [HouseRule: Double] = [:]
}

/// What one check saw.
@MainActor
final class VerifyLog {
    static var progressFile: URL { URL.documentsDirectory.appending(path: "verify-progress.txt") }

    /// Writes where the check is now. After a crash, the results file shows this line.
    func step(_ text: String) { try? text.write(to: Self.progressFile, atomically: true, encoding: .utf8) }

    private(set) var notes: [String] = []
    private(set) var failures: [String] = []
    private var dropped = 0

    /// The failures that AJ accepted (`VerifyRunner.knownFailures`). Each other failure still fails the check.
    private(set) var accepted: [String] = []

    var passed: Bool { failures.isEmpty }

    /// A failure that AJ accepted. It counts only in a check of `VerifyRunner.knownFailures`.
    func known(_ text: String) { accepted.append(text) }

    func note(_ text: String) { notes.append(text) }

    func fail(_ text: String) {
        if failures.count < 25 { failures.append(text) } else { dropped += 1 }
    }

    func expect(_ ok: Bool, _ text: @autoclosure () -> String) {
        if !ok { fail(text()) }
    }

    var lines: [String] {
        notes.map { "  . " + $0 } + accepted.map { "  k " + $0 } + failures.map { "  x " + $0 } + (dropped > 0 ? ["  x and \(dropped) more failures"] : [])
    }
}

/// One entry of the registry. A check reads the content that exists, so new content needs no new check code.
struct VerifyCheck {
    let name: String
    /// The guardrail items of the implementation notes that the check covers.
    let covers: String
    let run: @MainActor (VerifyLog) async -> Void
}

@MainActor
enum VerifyRunner {
    /// The registry, in the order of the run.
    static var checks: [VerifyCheck] {
        [.catalogLint, .smokeAura, .smokeRumor, .smokeClosedRun, .smokePackPost, .packFill, .determinism, .escrow,
         .economy, .closeResolution, .highVariance, .calloutScaling, .ambient, .editions, .fuzz, .houseRules, .pricing, .gradingAgency, .customers, .staff, .storeGrowth, .seasons, .rhythm, .scenes, .rivals, .loans, .chapters, .spotter, .chase, .openingVerdict, .supplies, .firstPartner, .breaks, .masterHunting, .paidPrice, .todayList, .salesToday]
    }

    /// The checks with a failure that AJ accepted, and why. Such a check runs in full. It reports `KNOWN`, it is not in
    /// the pass or fail count, and it does not fail the run. Only the failures that the check gives to `VerifyLog.known`
    /// are accepted.
    static let knownFailures = [
        "determinism": "AJ, 2026-12-23: the items of an unsold unit can change, because the condition of a raw card has no seed. Not fixed.",
    ]

    static var resultsFile: URL { URL.documentsDirectory.appending(path: "verify-results.txt") }

    /// Runs each check and writes the results file. `say` shows one line for each check on the screen.
    static func run(say: (String) -> Void) async {
        let runID = Verify.argument("-verify") ?? "none"
        try? FileManager.default.removeItem(at: Verify.scratch)
        try? FileManager.default.createDirectory(at: Verify.scratch, withIntermediateDirectories: true)
        var out = resumed(runID) ?? ["VERIFY run=\(runID)"]
        let done = Set(out.filter { $0.hasPrefix("PASS ") || $0.hasPrefix("FAIL ") || $0.hasPrefix("KNOWN ") }.compactMap { $0.split(separator: " ").dropFirst().first.map(String.init) })
        write(out)
        print("VERIFY results file: \(resultsFile.path)")
        // `-only <name>` runs one check, for work on a check. `-only <name>#<k>/<n>` runs part k of n of a check that can
        // split its cases (`Verify.slice`), so n simulators can share a long check.
        let only = Verify.argument("-only")?.split(separator: "#").first.map(String.init)
        for check in checks where !done.contains(check.name) && (only == nil || only == check.name) {
            say("Running \(check.name)")
            await Task.yield()
            let log = VerifyLog()
            log.step("start")
            write(out + ["BEGIN \(check.name) covers: \(check.covers)"])
            let t = Date()
            await check.run(log)
            var status = log.passed ? "PASS" : "FAIL"
            if !log.accepted.isEmpty {
                if let reason = knownFailures[check.name] {
                    if log.passed { status = "KNOWN"; log.note("accepted: " + reason) }
                } else {
                    log.fail("the check gave a known failure and is not in knownFailures")
                    status = "FAIL"
                }
            }
            let head = String(format: "%@ %@ %.2fs covers: %@", status, check.name, Date().timeIntervalSince(t), check.covers)
            let block = [head] + log.lines
            out += block
            write(out)
            block.forEach { print($0) }
        }
        // The total of the check times, so a restart after a crash does not lose the time.
        let results = out.filter { $0.hasPrefix("PASS ") || $0.hasPrefix("FAIL ") || $0.hasPrefix("KNOWN ") }
        let seconds = results.compactMap { $0.split(separator: " ").dropFirst(2).first.flatMap { Double($0.dropLast()) } }.reduce(0, +)
        let known = results.filter { $0.hasPrefix("KNOWN ") }.compactMap { $0.split(separator: " ").dropFirst().first.map(String.init) }
        out.append(String(format: "TIME seconds=%.2f", seconds))
        out.append("\(results.count) checks: \(results.filter { $0.hasPrefix("PASS ") }.count) passed, "
                   + "\(results.filter { $0.hasPrefix("FAIL ") }.count) failed, \(known.count) known"
                   + (known.isEmpty ? "" : " (\(known.joined(separator: ", ")))"))
        out.append("END")
        write(out)
        say(out[out.count - 2])
    }

    private static func write(_ lines: [String]) {
        try? (lines.joined(separator: "\n") + "\n").write(to: resultsFile, atomically: true, encoding: .utf8)
    }

    /// After a crash: the results so far, with a FAIL for the check that did not end. Nil: a new run.
    private static func resumed(_ runID: String) -> [String]? {
        guard ProcessInfo.processInfo.arguments.contains("-verifyresume"),
              let text = try? String(contentsOf: resultsFile, encoding: .utf8) else { return nil }
        var lines = text.split(separator: "\n").map(String.init)
        guard lines.first == "VERIFY run=\(runID)", let last = lines.last, last.hasPrefix("BEGIN ") else { return nil }
        lines.removeLast()
        let parts = last.dropFirst("BEGIN ".count).components(separatedBy: " covers: ")
        let step = (try? String(contentsOf: VerifyLog.progressFile, encoding: .utf8)) ?? "unknown"
        lines.append("FAIL \(parts[0]) 0.00s covers: \(parts.last ?? "")")
        lines.append("  x the app crashed in this check. Last step: \(step)")
        if let crash = Verify.argument("-verifycrash") { lines.append("  x \(crash)") }
        return lines
    }

}

/// One small check for each path that changes a list of the save while a system is active. Each path ran no other
/// check, so a crash there shows as its own line.
extension VerifyCheck {
    static let smokeAura = VerifyCheck(name: "smoke-aura-end-day", covers: "part of 53") { log in
        let store = Verify.world()
        guard let person = Influencer.catalog.first else { return }
        store.startAura(of: person.id, source: .collab)
        log.expect(!store.data.creator.auras.isEmpty, "\(person.id): no aura starts")
        log.step("aurasEndDay with one active aura")
        for _ in 0..<(Balance.auraDays + 1) {
            store.data.day += 1
            store.aurasEndDay()
        }
        log.expect(store.data.creator.auras.isEmpty, "the aura did not end after its days")
    }

    static let smokeRumor = VerifyCheck(name: "smoke-rumor-end-day", covers: "part of 97") { log in
        let store = Verify.world()
        guard let person = Influencer.catalog.first else { return }
        log.expect(store.startRumor(person.id, type: .randomBeef, legit: 0.1) != nil, "\(person.id): no rumor starts")
        log.step("influencerCalloutsEndDay with one rumor")
        for _ in 0..<(Balance.rumorDays + 1) {
            _ = store.influencerCalloutsEndDay()
            store.data.day += 1
        }
        log.expect(store.data.callouts.open.contains { $0.accuser == .influencer(person.id) }, "the due rumor did not become a callout")
    }

    static let smokeClosedRun = VerifyCheck(name: "smoke-closed-run-end-day", covers: "part of 15") { log in
        let store = Verify.world()
        guard let seller = EditionTerms.sellers.first, let run = store.openEdition(seller) else {
            log.fail("no edition opens")
            return
        }
        store.closePackRun(run.id)
        log.step("packRunsEndDay with one closed run")
        store.data.day += 1
        _ = store.packRunsEndDay()
        log.expect(store.packRun(run.id)?.closed == true, "a run that closed yesterday left the save")
    }

    static let smokePackPost = VerifyCheck(name: "smoke-pack-post", covers: "none (a player action)") { log in
        let store = Verify.world()
        store.addTestCash(1_000)
        store.testFollowers(2_000)
        var taken = Set<Int>()
        guard let id = VerifyPacks.publish((0..<10).map { 5 + Double($0) }, price: 20, name: "Verify post", channels: [.online],
                                           store: store, taken: &taken, log: log) else { return }
        log.step("postPack on a run on sale")
        log.expect(store.postPack(id), "the post about the pack fails: \(store.packPostLock(id) ?? "no reason")")
    }
}

struct VerifyView: View {
    @State private var lines: [String] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading) {
                Text("Verify mode").font(.headline)
                ForEach(Array(lines.enumerated()), id: \.offset) { Text($0.element).font(.caption.monospaced()) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .task { await VerifyRunner.run { lines.append($0) } }
    }
}
#endif
