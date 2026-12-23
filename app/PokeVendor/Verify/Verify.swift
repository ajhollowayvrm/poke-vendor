#if DEBUG
import SwiftUI

/// Verify mode (`-verify <run id>`): it runs the registry of checks on the real game code and writes a results file.
/// `tools/dev/verify.sh` is the runner. It is not a test target. See docs/INFLUENCER_PACK_IMPLEMENTATION_NOTES.md.
///
/// Save isolation: in this mode each `GameStore()` uses a new file in a scratch folder under tmp (`GameStore.init`).
/// No screen of the game opens. The check `save-isolation` fails if the live save changes during the run.
///
/// The results file is Documents/verify-results.txt, as plain text. The game writes it one time, when all checks ran:
///
///     VERIFY run=<id>
///     PASS <check> <seconds>s covers: <guardrail items>
///       . <a number that the check observed>
///     FAIL <check> <seconds>s covers: <guardrail items>
///       x <the invariant that broke, with its values>
///     TOTAL passed=<n> failed=<n> seconds=<s>
///     END
enum Verify {
    static let isOn = ProcessInfo.processInfo.arguments.contains("-verify")

    /// The text after an argument.
    static func argument(_ name: String) -> String? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
        return args[i + 1]
    }

    // MARK: Scratch files

    static let scratch = URL.temporaryDirectory.appending(path: "verify", directoryHint: .isDirectory)

    static func newSaveURL() -> URL { scratch.appending(path: "game-\(UUID().uuidString).json") }

    static func isScratch(_ url: URL) -> Bool { url.standardizedFileURL.path.hasPrefix(scratch.standardizedFileURL.path) }

    /// The size and the change date of the live save. It reads the file attributes only, never the content.
    static func liveSaveStamp() -> String {
        guard let a = try? FileManager.default.attributesOfItem(atPath: GameStore.liveSaveURL.path) else { return "no file" }
        return "\(a[.size] as? Int ?? -1) bytes, changed \((a[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0)"
    }

    // MARK: Worlds

    /// A new game in memory with a fixed market seed, so two runs of a check see the same world.
    @MainActor
    static func world(seed: UInt64 = 0x5EED_0001) -> GameStore {
        let store = GameStore()
        store.data.marketSeed = seed
        store.data.creator.influencers = [:]
        store.seedInfluencers()
        // The flipper rivals roll with the system generator. The creator checks do not use them.
        store.data.rivals = []
        store.syncMarket()
        return store
    }
}

/// What one check saw.
@MainActor
final class VerifyLog {
    private(set) var notes: [String] = []
    private(set) var failures: [String] = []
    private var dropped = 0

    var passed: Bool { failures.isEmpty }

    func note(_ text: String) { notes.append(text) }

    func fail(_ text: String) {
        if failures.count < 25 { failures.append(text) } else { dropped += 1 }
    }

    func expect(_ ok: Bool, _ text: @autoclosure () -> String) {
        if !ok { fail(text()) }
    }

    var lines: [String] {
        notes.map { "  . " + $0 } + failures.map { "  x " + $0 } + (dropped > 0 ? ["  x and \(dropped) more failures"] : [])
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
        [.saveIsolation, .catalogLint, .packFill, .determinism, .escrow]
    }

    static var resultsFile: URL { URL.documentsDirectory.appending(path: "verify-results.txt") }

    /// Runs each check and writes the results file. `say` shows one line for each check on the screen.
    static func run(say: (String) -> Void) async {
        let runID = Verify.argument("-verify") ?? "none"
        try? FileManager.default.removeItem(at: resultsFile)
        try? FileManager.default.removeItem(at: Verify.scratch)
        try? FileManager.default.createDirectory(at: Verify.scratch, withIntermediateDirectories: true)
        print("VERIFY results file: \(resultsFile.path)")
        VerifyRunner.liveSaveAtStart = Verify.liveSaveStamp()

        var out = ["VERIFY run=\(runID)"]
        var passed = 0, failed = 0
        let start = Date()
        // `-only <name>` runs one check, for work on a check. The runner script never passes it.
        for check in checks where Verify.argument("-only").map({ $0 == check.name || check.name == "save-isolation" }) ?? true {
            say("Running \(check.name)")
            await Task.yield()
            let log = VerifyLog()
            let t = Date()
            await check.run(log)
            let head = String(format: "%@ %@ %.2fs covers: %@", log.passed ? "PASS" : "FAIL", check.name, Date().timeIntervalSince(t), check.covers)
            if log.passed { passed += 1 } else { failed += 1 }
            let block = [head] + log.lines
            out += block
            block.forEach { print($0) }
        }
        let end = Verify.liveSaveStamp()
        if end != liveSaveAtStart {
            failed += 1
            out += ["FAIL save-isolation-end 0.00s covers: rule zero", "  x the live save changed during the run: \(liveSaveAtStart) -> \(end)"]
        }
        out.append(String(format: "TOTAL passed=%d failed=%d seconds=%.2f", passed, failed, Date().timeIntervalSince(start)))
        out.append("END")
        try? (out.joined(separator: "\n") + "\n").write(to: resultsFile, atomically: true, encoding: .utf8)
        say(out[out.count - 2])
    }

    static var liveSaveAtStart = ""
}

extension VerifyCheck {
    /// Rule zero: a store of verify mode uses a scratch file only.
    static let saveIsolation = VerifyCheck(name: "save-isolation", covers: "rule zero") { log in
        let store = Verify.world()
        log.expect(Verify.isScratch(store.saveFile), "a new store uses \(store.saveFile.path), not a scratch file")
        log.expect(store.saveFile != GameStore.liveSaveURL, "a new store uses the live save")
        store.saveNow()
        GameStore.flushSaves()
        log.expect(FileManager.default.fileExists(atPath: store.saveFile.path), "the scratch save did not write")
        log.note("scratch save: tmp/verify, live save: \(VerifyRunner.liveSaveAtStart)")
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
