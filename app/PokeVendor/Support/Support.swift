import SwiftUI
import UIKit
import CoreMotion
import Observation
import Synchronization
import CoreHaptics

enum Theme {
    static let background = Color(red: 0.04, green: 0.06, blue: 0.08)
    static let surface = Color(red: 0.06, green: 0.09, blue: 0.13)
    static let line = Color(red: 0.12, green: 0.17, blue: 0.22)
    static let text = Color(red: 0.90, green: 0.93, blue: 0.95)
    static let muted = Color(red: 0.56, green: 0.63, blue: 0.70)
    static let cyan = Color(red: 0.13, green: 0.83, blue: 0.93)
    static let green = Color(red: 0.20, green: 0.83, blue: 0.60)
    static let orange = Color(red: 0.98, green: 0.57, blue: 0.24)
}

/// A cache that any thread can read and fill. A lock guards the table. `make` runs outside the lock, so a `make` that
/// reads another cache cannot lock up. Two threads can make the same value at the same time: the last one stays.
final class LockedCache<Key: Hashable & Sendable, Value: Sendable>: Sendable {
    private let table = Mutex<[Key: Value]>([:])

    func value(_ key: Key, make: () -> Value) -> Value {
        if let found = table.withLock({ $0[key] }) { return found }
        let made = make()
        table.withLock { $0[key] = made }
        return made
    }
}

/// A short amount for a small label: "$58.6K", "$1.2M", or "$412" under a thousand.
func shortMoney(_ value: Double) -> String {
    let sign = value < 0 ? "−" : ""
    let v = abs(value)
    if v >= 999_950 { return "\(sign)$\(String(format: "%.1f", v / 1_000_000))M" }
    if v >= 999.5 { return "\(sign)$\(String(format: "%.1f", v / 1_000))K" }
    return "\(sign)$\(Int(v.rounded()))"
}

func money(_ value: Double) -> String {
    value.formatted(.currency(code: "USD"))
}

func signedMoney(_ value: Double) -> String {
    (value < 0 ? "−" : "+") + money(abs(value))
}

@MainActor
enum Haptics {
    static func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    /// A small, sharp tick while a tear or a peel moves under the finger.
    static func tick(_ intensity: CGFloat = 0.55) {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: intensity)
    }

    static func hit() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// A loss or a new warning: the warning notification.
    static func loss() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    /// A pick in a list, a tab change, or a toggle.
    static func select() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    /// Three quick taps, the first a success: a goal, a level, or a new tier.
    static func celebrate() {
        hit()
        Task { @MainActor in
            let generator = UIImpactFeedbackGenerator(style: .rigid)
            for intensity in [0.8, 0.6] {
                try? await Task.sleep(for: .seconds(0.12))
                generator.impactOccurred(intensity: intensity)
            }
        }
    }

    /// A warm pattern that rises: a new introduction. It must feel like luck.
    static func rising() {
        Task { @MainActor in
            let generator = UIImpactFeedbackGenerator(style: .soft)
            for intensity in [0.3, 0.5, 0.7, 0.9] {
                generator.impactOccurred(intensity: intensity)
                try? await Task.sleep(for: .seconds(0.11))
            }
            hit()
        }
    }

    /// One heavy, low tap: End Day starts, or a slab lands.
    static func thunk() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 1)
    }

    /// A soft tap when a tile or a card button is tapped.
    static func press() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.6)
    }

    /// Ticks that follow a number as it counts up with an ease-out curve: close together at the start, farther apart
    /// at the end, as the number slows. `end` runs when the count stops. With Reduce Motion, only `end` runs.
    static func countUp(duration: Double, ticks: Int = 10, end: (@MainActor () -> Void)? = nil) {
        guard !Anim.reduced, ticks > 0 else { end?(); return }
        Task { @MainActor in
            let generator = UIImpactFeedbackGenerator(style: .rigid)
            generator.prepare()
            var last = 0.0
            for i in 1...ticks {
                // The ease-out curve 1 - (1 - t)^2 reaches i/ticks of the value at this time.
                let at = duration * (1 - (1 - Double(i) / Double(ticks)).squareRoot())
                try? await Task.sleep(for: .seconds(at - last))
                last = at
                generator.impactOccurred(intensity: 0.3 + 0.4 * Double(i) / Double(ticks))
            }
            end?()
        }
    }
}

extension Haptics {
    /// A rumble that grows for `duration`, then a sharp peak: a grade reveal. `top` (a 10, a Pristine, or a Black Label)
    /// ends with a stronger peak and two quick taps. With no Core Haptics, ticks that slow down take its place.
    static func crescendo(duration: Double, top: Bool) {
        func value(_ id: CHHapticEvent.ParameterID, _ v: Float) -> CHHapticEventParameter { .init(parameterID: id, value: v) }
        func point(_ t: Double, _ v: Float) -> CHHapticParameterCurve.ControlPoint { .init(relativeTime: t, value: v) }
        var events = [
            CHHapticEvent(eventType: .hapticContinuous, parameters: [value(.hapticIntensity, 0.8), value(.hapticSharpness, 0.3)],
                          relativeTime: 0, duration: duration),
            CHHapticEvent(eventType: .hapticTransient, parameters: [value(.hapticIntensity, 1), value(.hapticSharpness, top ? 1 : 0.6)],
                          relativeTime: duration),
        ]
        if top {
            for delay in [0.12, 0.24] {
                events.append(CHHapticEvent(eventType: .hapticTransient, parameters: [value(.hapticIntensity, 0.8), value(.hapticSharpness, 0.9)],
                                            relativeTime: duration + delay))
            }
        }
        let curves = [
            CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: [point(0, 0.15), point(duration, 1)], relativeTime: 0),
            CHHapticParameterCurve(parameterID: .hapticSharpnessControl, controlPoints: [point(0, 0.1), point(duration, 0.7)], relativeTime: 0),
        ]
        guard !HapticPlayer.shared.play(events, curves: curves) else { return }
        countUp(duration: duration, ticks: 8) { top ? hit() : tap(.heavy) }
    }
}

/// Plays Core Haptics patterns. The engine stops by itself when it is idle, and each pattern starts it again.
@MainActor
final class HapticPlayer {
    static let shared = HapticPlayer()
    private let engine: CHHapticEngine?

    private init() {
        if CHHapticEngine.capabilitiesForHardware().supportsHaptics, let made = try? CHHapticEngine() {
            made.isAutoShutdownEnabled = true
            engine = made
        } else {
            engine = nil
        }
    }

    /// Plays the pattern now. False when the device has no Core Haptics or the pattern fails.
    func play(_ events: [CHHapticEvent], curves: [CHHapticParameterCurve] = []) -> Bool {
        guard let engine else { return false }
        do {
            let pattern = try CHHapticPattern(events: events, parameterCurves: curves)
            try engine.start()
            try engine.makePlayer(with: pattern).start(atTime: CHHapticTimeImmediate)
            return true
        } catch {
            return false
        }
    }
}

/// The animations of the screens outside the rip and the show. Each one is off with Reduce Motion.
@MainActor
enum Anim {
    static var reduced: Bool { UIAccessibility.isReduceMotionEnabled }

    /// The animation, or nil with Reduce Motion. Nil makes `withAnimation` and `.animation` change at once.
    static func of(_ animation: Animation) -> Animation? { reduced ? nil : animation }

    /// The delay for row `index` in a list that comes in one row at a time. Rows after the tenth come in with the tenth.
    static func stagger(_ index: Int, step: Double = 0.04) -> Double { Double(min(index, 10)) * step }
}

/// The ease-out curve that `Haptics.countUp` follows.
extension Animation {
    static func countUp(_ duration: Double) -> Animation { .timingCurve(0.33, 0.67, 0.67, 1, duration: duration) }
}

/// A money amount that counts to its value when the value changes inside an animation.
struct RollingMoney: View, Animatable {
    var value: Double
    /// Shows "+" or "−" in front of the amount.
    var signed = false

    nonisolated var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(signed ? signedMoney(value) : money(value))
    }
}

/// A whole number that counts to its value when the value changes inside an animation. `signed` shows "+" or "-".
struct RollingCount: View, Animatable {
    var value: Double
    var signed = false
    var suffix = ""

    nonisolated var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        let n = Int(value.rounded())
        Text((signed && n >= 0 ? "+" : "") + n.formatted() + suffix)
    }
}

/// A short side-to-side shake. Each change of `trigger` shakes the view once. With Reduce Motion it does not move.
struct ShakeOnChange: ViewModifier {
    let trigger: Int

    func body(content: Content) -> some View {
        let still = Anim.reduced
        return content.keyframeAnimator(initialValue: 0.0, trigger: trigger) { view, x in
            view.offset(x: still ? 0 : x)
        } keyframes: { _ in
            KeyframeTrack {
                LinearKeyframe(-8, duration: 0.06)
                LinearKeyframe(7, duration: 0.08)
                LinearKeyframe(-5, duration: 0.08)
                LinearKeyframe(3, duration: 0.07)
                SpringKeyframe(0, duration: 0.15)
            }
        }
    }
}

/// A full-width row (a ChevronRow) that sinks a very little and shows a faint highlight while the finger holds it.
struct RowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Theme.cyan.opacity(configuration.isPressed ? 0.07 : 0))
            .scaleEffect(configuration.isPressed && !Anim.reduced ? 0.985 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// A tile or a card button that sinks a little while the finger holds it.
struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !Anim.reduced ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Loads card images once and keeps them in memory.
/// Every image source shows the 1st Edition scan for the WOTC sets with two print runs (Jungle to Neo Destiny). The
/// Unlimited prints of those sets have "#destamp" on their image URL, and a small patch in Resources/destamp.json covers
/// the stamp (tools/images/destamp.py). The 1st Edition prints keep the stamp.
enum Destamp {
    private struct Patch: Decodable {
        let x, y, w, h, iw, ih: Double
        let jpg: String
    }

    private static let patches: [String: Patch] = {
        guard let url = Bundle.main.url(forResource: "destamp", withExtension: "json"), let data = try? Data(contentsOf: url),
              let patches = try? JSONDecoder().decode([String: Patch].self, from: data) else { return [:] }
        return patches
    }()

    static func hasPatch(_ image: String?) -> Bool {
        guard let image, let url = URL(string: image), let id = url.lastPathComponent.split(separator: "_").first else { return false }
        return patches[String(id)] != nil
    }

    /// A card from a save made before the patches: an Unlimited print with a patch gets "#destamp".
    static func migrate(_ card: inout OwnedCard) {
        guard let image = card.print.image, !image.contains("#"), !card.print.variant.contains("1st Edition"),
              !SetLibrary.isFirstEdition(card.setSlug), hasPatch(image) else { return }
        card.print.image = image + "#destamp"
    }

    /// The image with its patch over the stamp, when the URL asks for one and a patch exists.
    static func apply(_ image: UIImage, url: URL) -> UIImage {
        guard url.fragment == "destamp", let id = url.lastPathComponent.split(separator: "_").first,
              let patch = patches[String(id)], let data = Data(base64Encoded: patch.jpg), let piece = UIImage(data: data),
              patch.iw > 0, patch.ih > 0 else { return image }
        let sx = image.size.width / patch.iw, sy = image.size.height / patch.ih
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = image.scale
        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in
            image.draw(at: .zero)
            piece.draw(in: CGRect(x: patch.x * sx, y: patch.y * sy, width: patch.w * sx, height: patch.h * sy))
        }
    }
}

final class ImageStore: @unchecked Sendable {
    static let shared = ImageStore()
    /// The decoded images, up to about 150 MB. Each image costs its decoded size, so the cache drops the oldest
    /// images when the player scrolls through thousands of cards.
    private let cache: NSCache<NSURL, UIImage> = {
        let cache = NSCache<NSURL, UIImage>()
        cache.totalCostLimit = 150 * 1024 * 1024
        return cache
    }()

    private static func cost(_ image: UIImage) -> Int {
        Int(image.size.width * image.scale * image.size.height * image.scale * 4)
    }

    func cached(_ url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }

    /// `upright` turns a sideways card scan to portrait. Pass it only for card images, never for product images.
    func load(_ url: URL, upright: Bool = false) async -> UIImage? {
        if let image = cached(url) { return image }
        // The fragment is for the app, not the server. "#destamp" covers a 1st Edition stamp (Destamp below).
        var request = URLComponents(url: url, resolvingAgainstBaseURL: false)
        request?.fragment = nil
        guard let (data, _) = try? await URLSession.shared.data(from: request?.url ?? url),
              let loaded = UIImage(data: data) else { return nil }
        let fixed = Destamp.apply(loaded, url: url)
        let image = upright ? Self.upright(fixed) : fixed
        let prepared = await image.byPreparingForDisplay() ?? image
        cache.setObject(prepared, forKey: url as NSURL, cost: Self.cost(prepared))
        return prepared
    }

    /// A sideways card, for example a BREAK card, has a landscape scan. This turns it 90° counterclockwise so it
    /// fills a portrait card frame. The ratio test keeps square product images as they are.
    static func upright(_ image: UIImage) -> UIImage {
        let w = image.size.width, h = image.size.height
        guard h > 0, (1.25...1.55).contains(w / h) else { return image }
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = image.scale
        return UIGraphicsImageRenderer(size: CGSize(width: h, height: w), format: format).image { ctx in
            ctx.cgContext.translateBy(x: 0, y: w)
            ctx.cgContext.rotate(by: -.pi / 2)
            image.draw(in: CGRect(x: 0, y: 0, width: w, height: h))
        }
    }

    /// A booster pack photo (the set file's `packImage`): the white margin is cropped, and the white background at the
    /// crimped edges turns transparent, so the pack sits on the dark screen. It has its own cache key.
    func loadPack(_ url: URL) async -> UIImage? {
        guard let key = Self.packKey(url) else { return nil }
        if let image = cached(key) { return image }
        guard let (data, _) = try? await URLSession.shared.data(from: url), let loaded = UIImage(data: data),
              let cut = Self.cutOut(loaded) else { return nil }
        let prepared = await cut.byPreparingForDisplay() ?? cut
        cache.setObject(prepared, forKey: key as NSURL, cost: Self.cost(prepared))
        return prepared
    }

    func cachedPack(_ url: URL) -> UIImage? { Self.packKey(url).flatMap(cached) }

    private static func packKey(_ url: URL) -> URL? {
        var parts = URLComponents(url: url, resolvingAgainstBaseURL: false)
        parts?.fragment = "pack"
        return parts?.url
    }

    /// Crops to the rows and columns where most pixels are not white, then clears the white pixels that touch the edge,
    /// only in a thin band along the edge. The band keeps white art inside the pack whole.
    static func cutOut(_ image: UIImage) -> UIImage? {
        guard let cg = image.cgImage else { return nil }
        let w = cg.width, h = cg.height
        var px = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        func white(_ i: Int) -> Bool {
            let r = px[i * 4], g = px[i * 4 + 1], b = px[i * 4 + 2]
            let lo = min(r, g, b), hi = max(r, g, b)
            return lo >= 243 && hi - lo < 14
        }
        var colFull = [Int](repeating: 0, count: w), rowFull = [Int](repeating: 0, count: h)
        for y in 0..<h {
            for x in 0..<w where !white(y * w + x) {
                colFull[x] += 1
                rowFull[y] += 1
            }
        }
        guard let x0 = colFull.firstIndex(where: { Double($0) > 0.3 * Double(h) }),
              let x1 = colFull.lastIndex(where: { Double($0) > 0.3 * Double(h) }),
              let y0 = rowFull.firstIndex(where: { Double($0) > 0.3 * Double(w) }),
              let y1 = rowFull.lastIndex(where: { Double($0) > 0.3 * Double(w) }) else { return nil }
        // The flood fill clears white pixels from the crop edge inward, no deeper than the band.
        let band = max(4, Int(0.03 * Double(min(x1 - x0, y1 - y0))))
        var seen = [Bool](repeating: false, count: w * h)
        var stack: [(Int, Int)] = []
        for x in x0...x1 { stack += [(x, y0), (x, y1)] }
        for y in y0...y1 { stack += [(x0, y), (x1, y)] }
        while let (x, y) = stack.popLast() {
            let i = y * w + x
            guard !seen[i] else { continue }
            seen[i] = true
            guard min(x - x0, y - y0, x1 - x, y1 - y) <= band, white(i) else { continue }
            px[i * 4] = 0; px[i * 4 + 1] = 0; px[i * 4 + 2] = 0; px[i * 4 + 3] = 0
            if x > x0 { stack.append((x - 1, y)) }
            if x < x1 { stack.append((x + 1, y)) }
            if y > y0 { stack.append((x, y - 1)) }
            if y < y1 { stack.append((x, y + 1)) }
        }
        guard let full = ctx.makeImage(),
              let cropped = full.cropping(to: CGRect(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1)) else { return nil }
        return UIImage(cgImage: cropped, scale: image.scale, orientation: .up)
    }

    func prefetch(_ urls: [URL], upright: Bool = false) {
        for url in urls {
            Task.detached(priority: .userInitiated) { _ = await self.load(url, upright: upright) }
        }
    }
}

/// The tilt of the phone, from -1 to 1 on each axis. It moves the reflections. The full range is about 20° from the level
/// point. The reading is smoothed, and the level point follows how the player holds the phone over about 8 seconds, so a
/// small tilt always moves the light (AJ, 2026-12-14).
@MainActor @Observable
final class Motion {
    static let shared = Motion()
    var roll: Double = 0
    var pitch: Double = 0
    private let manager = CMMotionManager()
    private var baseline: (roll: Double, pitch: Double)?
    /// The tilt in radians for the full range.
    private static let range = 0.35
    /// The share of each new reading in the smoothed tilt (60 readings a second).
    private static let smoothing = 0.3
    /// The share of the gap that the level point closes on each reading: about 8 seconds to follow the hold.
    private static let follow = 0.002

    /// The screens that use the tilt now. The updates stop when the last one goes.
    private var users = 0

    private init() {}

    /// Starts the updates for one more screen. Each start needs a `stop` when that screen goes.
    func start() {
        users += 1
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 60
        manager.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let attitude = data?.attitude else { return }
            MainActor.assumeIsolated {
                guard let self else { return }
                var base = self.baseline ?? (attitude.roll, attitude.pitch)
                base.roll += (attitude.roll - base.roll) * Self.follow
                base.pitch += (attitude.pitch - base.pitch) * Self.follow
                self.baseline = base
                let roll = max(-1, min(1, (attitude.roll - base.roll) / Self.range))
                let pitch = max(-1, min(1, (attitude.pitch - base.pitch) / Self.range))
                self.roll += (roll - self.roll) * Self.smoothing
                self.pitch += (pitch - self.pitch) * Self.smoothing
            }
        }
    }

    /// One screen no longer uses the tilt. With no screen left, the updates stop, and the tilt goes back to level.
    func stop() {
        users = max(0, users - 1)
        guard users == 0, manager.isDeviceMotionActive else { return }
        manager.stopDeviceMotionUpdates()
        baseline = nil
        roll = 0
        pitch = 0
    }
}

/// A repeatable random sequence, so the pack art looks the same every time.
struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((state >> 33) % 10_000) / 10_000
    }
}

extension Sequence {
    /// Sorts by a key. The sort computes the key once for each element. Use it when the key is slow, as a market price
    /// is: a comparator that computes the key runs it about 2·n·log n times. Equal keys keep their order.
    func sorted<Key>(byKey key: (Element) -> Key, by areInIncreasingOrder: (Key, Key) -> Bool) -> [Element] {
        // The sort moves positions, not elements: an element such as OwnedCard is large to copy.
        let items = Array(self)
        let keys = items.map(key)
        return items.indices
            .sorted { areInIncreasingOrder(keys[$0], keys[$1]) || (!areInIncreasingOrder(keys[$1], keys[$0]) && $0 < $1) }
            .map { items[$0] }
    }
}
