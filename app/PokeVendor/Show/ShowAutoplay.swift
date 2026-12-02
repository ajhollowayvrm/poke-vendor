import SwiftUI

#if DEBUG
/// Speed aid: `-showbench` fills a big save, opens a regional show, and plays it with this script. Profile the run with
/// Instruments. Each step prints its main-thread time, from the action to the end of the next frame.
@MainActor
enum ShowAutoplay {
    static func run(_ session: ShowSession) async {
        var times: [Double] = []
        var log = ""
        func out(_ line: String) {
            print(line)
            log += line + "\n"
        }
        for step in 0..<80 {
            try? await Task.sleep(for: .milliseconds(400))
            let start = CACurrentMediaTime()
            switch session.phase {
            case .setup:
                session.openTable()
            case .table:
                if step % 10 == 9 {
                    session.walkFloor()
                } else if session.visitor != nil {
                    if step % 2 == 0 { session.accept() } else { session.decline() }
                    // An accept can leave the same visitor (a fake check, or no cash). Decline to move on.
                    if session.visitor != nil, session.phase == .table { session.decline() }
                } else {
                    session.nextVisitor()
                }
            case .floor:
                if let open = session.openVendor {
                    if let item = open.items.min(by: { $0.price < $1.price }), session.store.canAfford(item.price) {
                        session.buy(item, from: open)
                        session.justBought = nil
                    }
                    session.backToTable()
                } else if let vendor = session.vendors.randomElement() {
                    session.visit(vendor)
                }
            case .summary:
                break
            }
            // Wait for the next frame, so the time includes the SwiftUI update.
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(1))
            let ms = (CACurrentMediaTime() - start) * 1000
            times.append(ms)
            out("SHOWBENCH step \(step) \(session.phase) \(String(format: "%.1f", ms)) ms")
            if session.phase == .summary { break }
        }
        let sorted = times.sorted()
        let mid = sorted.isEmpty ? 0 : sorted[sorted.count / 2]
        out("SHOWBENCH DONE steps \(times.count) median \(String(format: "%.1f", mid)) ms max \(String(format: "%.1f", sorted.last ?? 0)) ms")
        fflush(stdout)
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("showbench.txt")
        try? log.write(to: url, atomically: true, encoding: .utf8)
    }

    /// Changes the cash by a cent 30 times, and writes the time of each change with its SwiftUI update to
    /// `Documents/churn.txt`. Run it with `-route` to measure one screen.
    static func churn(_ store: GameStore) async {
        try? await Task.sleep(for: .seconds(3))
        var times: [Double] = []
        for i in 0..<30 {
            try? await Task.sleep(for: .milliseconds(400))
            let start = CACurrentMediaTime()
            store.addTestCash(i % 2 == 0 ? 0.01 : -0.01)
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(1))
            times.append((CACurrentMediaTime() - start) * 1000)
        }
        let sorted = times.sorted()
        let line = "CHURN median \(String(format: "%.1f", sorted[sorted.count / 2])) ms max \(String(format: "%.1f", sorted.last ?? 0)) ms\n"
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("churn.txt")
        try? line.write(to: url, atomically: true, encoding: .utf8)
    }
}
#endif
