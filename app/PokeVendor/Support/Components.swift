import SwiftUI

extension View {
    /// The main button of a screen: a filled button with black text. Add `.tint` for another color.
    func primaryButton() -> some View { modifier(PrimaryButtonStyle()) }

    /// A bar pinned to the bottom edge. It fills the full width with the page color and has a hairline on top.
    /// Use it as the content of `safeAreaInset(edge: .bottom)`: the content above gets an inset of the bar height.
    func pinnedFooter() -> some View {
        frame(maxWidth: .infinity)
            .background(Theme.background.ignoresSafeArea(edges: .bottom))
            .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    /// Disables the control and shows one muted line under it that says why. A nil reason leaves the control on.
    func disabledWhy(_ reason: String?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            disabled(reason != nil)
            if let reason {
                Text(reason).font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    /// One muted line under the navigation bar. A nil text shows nothing. A sheet uses it to say why its action is off.
    func hintBar(_ text: String?) -> some View {
        safeAreaInset(edge: .top, spacing: 0) {
            if let text {
                Text(text)
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .background(Theme.background)
            }
        }
    }

    /// The navy look for a `Form` or a `List`: the page color behind and a line color between rows.
    /// Use it on every grouped list. Each row or section needs `.listRowBackground(Theme.surface)`, so no screen shows the system grey.
    func navyForm() -> some View {
        scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .listRowSeparatorTint(Theme.line)
    }

    /// A square frame in the line color. Cards and boxes use it.
    func framed() -> some View {
        overlay(Rectangle().stroke(Theme.line))
    }
}

/// The main button. A disabled one keeps a light label, so the label stays readable on the dim fill.
private struct PrimaryButtonStyle: ViewModifier {
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content
            .buttonStyle(.borderedProminent)
            .foregroundStyle(isEnabled ? Color.black : Theme.muted)
    }
}

/// The bordered button with a hit area of at least 44 pt high (50 pt at the large control size). It takes the color from `.tint`
/// and shows a destructive role in red.
struct BorderedTapStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.controlSize) private var controlSize

    func makeBody(configuration: Configuration) -> some View {
        let large = controlSize == .large
        configuration.label
            .padding(.horizontal, large ? 20 : 14)
            .frame(minWidth: 44, minHeight: large ? 50 : 44)
            .foregroundStyle(configuration.role == .destructive ? AnyShapeStyle(Color.red) : AnyShapeStyle(.tint))
            .background(Capsule().fill(configuration.role == .destructive ? AnyShapeStyle(Color.red.opacity(0.2)) : AnyShapeStyle(.tint.opacity(0.2))))
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.45)
            .contentShape(Rectangle())
    }
}

extension ButtonStyle where Self == BorderedTapStyle {
    static var borderedTap: BorderedTapStyle { BorderedTapStyle() }
}

/// A segmented picker that becomes a menu picker at accessibility text sizes, where segments do not fit.
private struct AdaptiveSegmented: ViewModifier {
    @Environment(\.dynamicTypeSize) private var size

    func body(content: Content) -> some View {
        if size.isAccessibilitySize {
            content.pickerStyle(.menu)
        } else {
            content.pickerStyle(.segmented)
        }
    }
}

extension View {
    func adaptiveSegmented() -> some View { modifier(AdaptiveSegmented()) }
}

/// A small pill button. It looks small, and its hit area is at least 44 pt high and wide.
/// It takes the color from `.tint`. `prominent` fills the pill and sets black text.
struct PillStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var prominent = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .foregroundStyle(prominent ? AnyShapeStyle(Color.black) : AnyShapeStyle(.tint))
            .background(Capsule().fill(prominent ? AnyShapeStyle(.tint) : AnyShapeStyle(.tint.opacity(0.2))))
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.55)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
    }
}

extension View {
    /// UI walker aid. In a DEBUG build started with `-uiwalk`, this adds a tiny element with the identifier `id`.
    /// The walker waits for it before it takes a shot, so a screenshot proves the screen is the one it expects.
    func walkerMarker(_ id: String) -> some View {
        #if DEBUG
        overlay(alignment: .topLeading) {
            if ProcessInfo.processInfo.arguments.contains("-uiwalk") {
                Color.clear
                    .frame(width: 2, height: 2)
                    .accessibilityElement()
                    .accessibilityLabel(id)
                    .accessibilityIdentifier(id)
            }
        }
        #else
        self
        #endif
    }
}

extension Binding where Value == Bool {
    /// True while `item` holds a value. Setting it to false clears `item`.
    init<Item: Sendable>(isPresent item: Binding<Item?>) {
        self.init(get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } })
    }
}

extension View {
    /// A fixed width for the icon at the start of a row, so the titles line up. It grows with the text size.
    func iconColumn(_ base: CGFloat = 28) -> some View { modifier(IconColumn(base: base)) }
}

private struct IconColumn: ViewModifier {
    @ScaledMetric(relativeTo: .body) private var width: CGFloat = 28

    init(base: CGFloat) {
        _width = ScaledMetric(wrappedValue: base, relativeTo: .body)
    }

    func body(content: Content) -> some View {
        content.frame(width: width)
    }
}

/// A row that lays out side by side, and stacks at accessibility text sizes so no part wraps one letter at a time.
/// Use `Spacer(minLength: 0)` between the parts: the spacer shrinks in the stack.
struct AdaptiveRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var size
    var alignment: VerticalAlignment = .center
    var spacing: CGFloat = 8
    @ViewBuilder let content: Content

    var body: some View {
        if size.isAccessibilitySize {
            VStack(alignment: .leading, spacing: spacing) { content }
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: alignment, spacing: spacing) { content }
        }
    }
}

/// A row with an icon, a title, a detail line, and a chevron. It sits inside a button.
struct ChevronRow: View {
    let icon: String
    let title: String
    let detail: String
    var accent = false

    var body: some View {
        HStack {
            Image(systemName: icon).foregroundStyle(Theme.cyan).iconColumn()
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.medium)).foregroundStyle(accent ? Theme.cyan : Theme.text)
                Text(detail).font(.caption).foregroundStyle(Theme.muted)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
        }
        .contentShape(Rectangle())
    }
}

/// The late-night choice: start tired, or sleep in (docs/16-time-and-day.md, Late nights).
struct LateNightChoice: View {
    @Environment(GameStore.self) private var store
    let lateHours: Double
    let message: String

    var body: some View {
        DetailBox(title: "You were up until \(GameStore.clock(Balance.dayEnd + lateHours))") {
            Text(message).font(.caption).foregroundStyle(Theme.muted)
            HStack(spacing: 8) {
                Button("Start tired") { store.chooseMorning(sleepIn: false) }
                    .buttonStyle(.borderedTap)
                    .tint(Theme.orange)
                Button("Sleep in until \(GameStore.clock(Balance.dayStart + lateHours))") { store.chooseMorning(sleepIn: true) }
                    .primaryButton()
            }
            .controlSize(.regular)
        }
    }
}

/// A square action button: an icon over a one-line label. The label never wraps. It shrinks to fit the tile.
/// A filled tile is the main action of its grid. A disabled tile dims.
struct ActionTile: View {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dynamicTypeSize) private var size
    let title: String
    let icon: String
    var tint: Color = Theme.cyan
    var filled = false
    /// The icon wiggles every few seconds while something waits here, for example unread messages.
    var attention = false
    /// A short line under the title, for a tile that is not open yet. It says what the tile is.
    var caption: String? = nil
    var minHeight: CGFloat = 64
    let action: () -> Void

    var body: some View {
        ZoomButton(action: {
            Haptics.press()
            action()
        }) {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.title3)
                    .frame(height: 24)
                    .symbolEffect(.wiggle, options: .repeat(.periodic(delay: 6)), isActive: attention && !Anim.reduced)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(size.isAccessibilitySize ? 2 : 1)
                    .minimumScaleFactor(size.isAccessibilitySize ? 0.6 : 0.7)
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 16, alignment: .top)
                if let caption {
                    Text(caption)
                        .font(.caption2)
                        .foregroundStyle(filled ? .black : Theme.muted)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 4)
            .padding(.vertical, size.isAccessibilitySize ? 8 : 0)
            .frame(maxWidth: .infinity, minHeight: minHeight, maxHeight: size.isAccessibilitySize ? CGFloat.infinity : nil, alignment: .center)
            .foregroundStyle(filled ? .black : tint)
            .background(filled ? tint : Theme.surface)
            .overlay(Rectangle().stroke(filled ? tint : Theme.line))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
        // A tile is a compact control: its text grows with the text size, up to a cap, and the label wraps to two lines.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .opacity(isEnabled ? 1 : 0.35)
    }
}

/// Action tiles in rows of four, all the same size.
struct ActionGrid<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
            content()
        }
    }
}

/// A card that an active master set still needs (GameStore.isNewForMasterSet).
struct MasterSetTag: View {
    var body: some View { Tag(text: "MASTER SET", color: Theme.cyan) }
}

extension String {
    /// True when the text holds a word of three letters or more, for example "Steady" or "Look sharp". Numbers and
    /// prices ("$12.00", "PSA 10", "5 / 8") hold none.
    var hasWords: Bool { range(of: #"\p{L}{3,}"#, options: .regularExpression) != nil }
}

extension Font {
    /// Only numbers and prices use the monospaced font. A value with words uses the proportional font with
    /// monospaced digits.
    func value(_ text: String) -> Font { text.hasWords ? monospacedDigit() : monospaced() }
}

extension String {
    /// Joins each clock time and each time range with no-break spaces, so a line break never splits "11 AM – 7 PM".
    var keepingTimesTogether: String {
        let pattern = #"\d{1,2}(?::\d\d)? [AP]M(?: [–—-] \d{1,2}(?::\d\d)? [AP]M)?"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return self }
        var out = self
        for match in regex.matches(in: self, range: NSRange(startIndex..., in: self)).reversed() {
            guard let range = Range(match.range, in: out) else { continue }
            out.replaceSubrange(range, with: out[range].replacingOccurrences(of: " ", with: "\u{00A0}"))
        }
        return out
    }
}

/// "1 day" or "3 days".
func dayCount(_ n: Int) -> String { "\(n) day\(n == 1 ? "" : "s")" }
