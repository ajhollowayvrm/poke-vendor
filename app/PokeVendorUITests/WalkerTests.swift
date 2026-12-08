import XCTest

/// One screen of the walk. The list is `tools/ui-walk/checklist.json`.
struct WalkEntry: Decodable {
    let id: String
    let group: String
    let launch: [String]
    let steps: [String]?
    let wait: Double?
    let large: Bool?
    let skip: String?
    /// The element that must be on screen before the shot. `route:wallet` is an identifier. `~Text` is a label prefix,
    /// `*Text` a label part, and any other text an identifier or a label.
    let expect: String?
}

/// Walks the app screen by screen and saves a named screenshot of each one (tools/ui-walk/run.sh).
/// A screen that the walker cannot reach gets a "NOTREACHED" attachment with the reason.
final class WalkerTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
    }

    private func entries(group: String) throws -> [WalkEntry] {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "checklist", withExtension: "json"))
        let all = try JSONDecoder().decode([WalkEntry].self, from: Data(contentsOf: url))
        // `TEST_RUNNER_UIWALK_ONLY=prefix,prefix` limits a run to entries whose ID starts with a prefix.
        let only = ProcessInfo.processInfo.environment["UIWALK_ONLY"]?.split(separator: ",").map(String.init) ?? []
        return all.filter { entry in
            entry.group == group && entry.skip == nil && (only.isEmpty || only.contains { entry.id.hasPrefix($0) })
        }
    }

    func testRoutes() throws { try walk("route") }
    func testSheets() throws { try walk("sheet") }
    func testCovers() throws { try walk("cover") }
    func testDialogs() throws { try walk("dialog") }
    func testOverlays() throws { try walk("overlay") }
    func testStates() throws { try walk("state") }
    func testLargeText() throws { try walk("large") }

    private func walk(_ group: String) throws {
        for entry in try entries(group: group) {
            XCTContext.runActivity(named: entry.id) { _ in visit(entry) }
        }
    }

    private func visit(_ entry: WalkEntry) {
        let app = XCUIApplication()
        app.launchArguments = ["-uiwalk"] + entry.launch
        if entry.large == true { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
        Thread.sleep(forTimeInterval: entry.wait ?? 3)
        for step in entry.steps ?? [] {
            if let reason = perform(step, in: app) {
                attach(name: "NOTREACHED-\(entry.id)", text: "step \"\(step)\": \(reason)")
                shoot(app, name: "NOTREACHED-\(entry.id)-last")
                app.terminate()
                return
            }
        }
        if let problem = verify(entry, in: app) {
            attach(name: "NOTREACHED-\(entry.id)", text: "walker problem: \(problem)")
            shoot(app, name: "NOTREACHED-\(entry.id)-last")
            app.terminate()
            return
        }
        shoot(app, name: entry.id)
        app.terminate()
    }

    /// The shot counts only when the app runs, the screen is not the "item is gone" view, and the expected element is on screen.
    /// Returns the problem, or nil when the screen is right.
    private func verify(_ entry: WalkEntry, in app: XCUIApplication) -> String? {
        guard app.state == .runningForeground else { return "the app is not in the foreground (a crash?)" }
        if app.descendants(matching: .any).matching(identifier: "gone").firstMatch.exists {
            return "the screen shows the \"item is no longer in Inventory\" view: the fixture item is missing"
        }
        guard let expect = entry.expect else { return "no expected element is defined for this entry" }
        guard appears(expect, in: app, timeout: 10) else { return "the expected element \"\(expect)\" is not on screen" }
        // Let a slide or a fade end, then check the element again.
        Thread.sleep(forTimeInterval: 0.8)
        guard appears(expect, in: app, timeout: 1) else { return "the expected element \"\(expect)\" went away" }
        return nil
    }

    private func appears(_ text: String, in app: XCUIApplication, timeout: Double) -> Bool {
        let prefix = text.hasPrefix("~")
        let contains = text.hasPrefix("*")
        let value = prefix || contains ? String(text.dropFirst()) : text
        let predicate = contains
            ? NSPredicate(format: "label CONTAINS %@", value)
            : prefix
            ? NSPredicate(format: "label BEGINSWITH %@ OR identifier BEGINSWITH %@", value, value)
            : NSPredicate(format: "identifier == %@ OR label == %@", value, value)
        return app.descendants(matching: .any).matching(predicate).firstMatch.waitForExistence(timeout: timeout)
    }

    /// Runs one step. Returns a reason when the step fails.
    private func perform(_ step: String, in app: XCUIApplication) -> String? {
        let parts = step.split(separator: ":", maxSplits: 1).map(String.init)
        let arg = parts.count > 1 ? parts[1] : ""
        switch parts[0] {
        case "wait":
            Thread.sleep(forTimeInterval: Double(arg) ?? 1)
        case "swipeup":
            for _ in 0..<(Int(arg) ?? 1) { app.swipeUp() }
        case "swipedown":
            app.swipeDown()
        case "tap", "tapif":
            guard let element = find(arg, in: app) else { return parts[0] == "tapif" ? nil : "no element \"\(arg)\"" }
            element.tap()
            Thread.sleep(forTimeInterval: 1)
        case "tapat":
            // tapat:x,y taps a point of the screen, as a share of its width and height.
            let xy = arg.split(separator: ",").compactMap { Double($0) }
            guard xy.count == 2 else { return "bad point" }
            app.coordinate(withNormalizedOffset: CGVector(dx: xy[0], dy: xy[1])).tap()
            Thread.sleep(forTimeInterval: 1)
        case "hold":
            guard let element = find(arg, in: app) else { return "no element \"\(arg)\"" }
            element.press(forDuration: 1.2)
            Thread.sleep(forTimeInterval: 1)
        case "expect":
            if find(arg, in: app) == nil { return "no element \"\(arg)\"" }
        default:
            return "unknown step"
        }
        return nil
    }

    /// Finds an element by identifier or label. A leading `~` matches a label prefix. It scrolls down to look.
    private func find(_ text: String, in app: XCUIApplication) -> XCUIElement? {
        let prefix = text.hasPrefix("~")
        let contains = text.hasPrefix("*")
        let value = prefix || contains ? String(text.dropFirst()) : text
        let predicate = contains
            ? NSPredicate(format: "label CONTAINS %@", value)
            : prefix
            ? NSPredicate(format: "label BEGINSWITH %@ OR identifier BEGINSWITH %@", value, value)
            : NSPredicate(format: "identifier == %@ OR label == %@", value, value)
        let query = app.descendants(matching: .any).matching(predicate)
        for attempt in 0..<6 {
            let element = query.firstMatch
            if element.waitForExistence(timeout: attempt == 0 ? 4 : 0.5), element.isHittable { return element }
            app.swipeUp()
        }
        return nil
    }

    private func shoot(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func attach(name: String, text: String) {
        let attachment = XCTAttachment(string: text)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
