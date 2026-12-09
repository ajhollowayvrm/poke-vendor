import SwiftUI
import Observation

/// Which groups the player folded, for each list. It is only a convenience, so it lives in UserDefaults.
@MainActor @Observable
final class FoldedGroups {
    static let shared = FoldedGroups()
    private var folded: [String: Set<String>] = [:]

    func isFolded(_ group: String, in list: String) -> Bool { load(list).contains(group) }

    func toggle(_ group: String, in list: String) {
        var groups = load(list)
        if groups.contains(group) { groups.remove(group) } else { groups.insert(group) }
        folded[list] = groups
        UserDefaults.standard.set(Array(groups), forKey: "folded.\(list)")
    }

    /// True when every one of the groups is folded.
    func allFolded(_ groups: [String], in list: String) -> Bool {
        let folded = load(list)
        return groups.allSatisfy { folded.contains($0) }
    }

    /// Folds or unfolds all of the groups. The other groups of the list keep their folds.
    func setFolded(_ groups: [String], in list: String, _ on: Bool) {
        var current = load(list)
        if on { current.formUnion(groups) } else { current.subtract(groups) }
        folded[list] = current
        UserDefaults.standard.set(Array(current), forKey: "folded.\(list)")
    }

    private func load(_ list: String) -> Set<String> {
        if let groups = folded[list] { return groups }
        let groups = Set(UserDefaults.standard.stringArray(forKey: "folded.\(list)") ?? [])
        folded[list] = groups
        return groups
    }
}

/// The fold key of a group. `SetGroup` uses the set slug, and `TitledGroup` uses its title.
enum FoldKey {
    static func set(_ slug: String) -> String { slug }
    static func title(_ title: String) -> String { "title:" + title }
}

/// "Collapse all" folds every group of a list on the screen. When all of them are folded, it reads "Expand all".
/// It shows only when the list has two groups or more.
struct FoldAllButton: View {
    let list: String
    /// The fold keys of the groups on the screen (`FoldKey`).
    let keys: [String]

    var body: some View {
        if keys.count > 1 {
            let all = FoldedGroups.shared.allFolded(keys, in: list)
            HStack {
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) { FoldedGroups.shared.setFolded(keys, in: list, !all) }
                } label: {
                    Label(all ? "Expand all" : "Collapse all", systemImage: all ? "chevron.down.2" : "chevron.up.2")
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.borderless)
            }
            .padding(.horizontal, 12)
            .padding(.top, 6)
        }
    }
}

/// One set's items in a list, under a title that folds and unfolds them.
struct SetGroup<Content: View>: View {
    let slug: String
    var count: Int?
    /// The list this group is in, so each list keeps its own folds.
    let list: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        let info = SetLibrary.info(slug)
        FoldingGroup(key: FoldKey.set(slug), list: list,
                     title: info?.name ?? SetLibrary.set(slug).name,
                     detail: [info?.series, info?.year].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " ·\u{00A0}"),
                     count: count, content: content)
    }
}

/// A titled group in a list that has no set, for example mystery packs.
struct TitledGroup<Content: View>: View {
    let title: String
    var count: Int?
    let list: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        FoldingGroup(key: FoldKey.title(title), list: list, title: title, detail: "", count: count, content: content)
    }
}

private struct FoldingGroup<Content: View>: View {
    let key: String
    let list: String
    let title: String
    let detail: String
    let count: Int?
    @ViewBuilder let content: () -> Content

    var body: some View {
        let folded = FoldedGroups.shared.isFolded(key, in: list)
        VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) { FoldedGroups.shared.toggle(key, in: list) }
            } label: {
                VStack(spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: "chevron.down")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.cyan)
                            .rotationEffect(.degrees(folded ? -90 : 0))
                        Text(title).font(.subheadline.weight(.semibold))
                        if !detail.isEmpty {
                            Text(detail).font(.caption).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        if let count {
                            Text("\(count)").font(.caption.monospaced()).foregroundStyle(Theme.muted)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 14)
                    .padding(.bottom, 6)
                    Rectangle().fill(Theme.cyan.opacity(0.35)).frame(height: 1)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(title), \(folded ? "folded" : "open")")
            if !folded {
                // Lazy: a group can hold thousands of rows, and only the rows on the screen are built.
                LazyVStack(spacing: 0) { content() }
                    // Fade only. A slide leaves the closed rows over the header above, where `.clipped()` hides them
                    // but does not stop their taps.
                    .transition(.opacity)
            }
        }
    }
}

/// A contact's relationship level, as a small tag.
struct LevelBadge: View {
    let level: StandingLevel

    var body: some View {
        let color: Color = switch level {
        case .stranger: Theme.muted
        case .familiar: Theme.cyan
        case .regular: Theme.green
        case .trusted: Color(red: 0.7, green: 0.55, blue: 1)
        case .friend: Color(red: 1, green: 0.8, blue: 0.3)
        }
        Text(level.rawValue.uppercased())
            .font(.system(size: 9, weight: .bold))
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(color.opacity(0.18))
            .foregroundStyle(color)
    }
}
