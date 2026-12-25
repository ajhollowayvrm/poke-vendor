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
    /// The spotter's marks on the items of this group (Model/Spotter.swift). The header shows them, folded or not.
    var marks: [SpotterMark] = []
    /// The master set needs of the items of this group (Model/MasterHunt.swift).
    var hits = 0
    @ViewBuilder let content: () -> Content

    var body: some View {
        let info = SetLibrary.info(slug)
        FoldingGroup(key: FoldKey.set(slug), list: list,
                     title: info?.name ?? SetLibrary.set(slug).name,
                     detail: [info?.series, info?.year].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " ·\u{00A0}"),
                     count: count, marks: marks, hits: hits, content: content)
    }
}

/// A list of items in set sections, newest set first, with "Collapse all". The items keep their order inside each set, so
/// the sort of the caller holds in each section. A list of one or two items has no sections. Grouping is one pass over the
/// items, and the rows are lazy (`FoldingGroup`).
struct SetSections<Item: Identifiable, Row: View>: View {
    let items: [Item]
    let list: String
    let slug: (Item) -> String
    /// How many items a row stands for, for the count in the section header. A stack counts its items.
    var count: (Item) -> Int = { _ in 1 }
    /// The spotter's marks on the items of one group, for its header.
    var marks: ([Item]) -> [SpotterMark] = { _ in [] }
    /// The master set needs of the items of one group, for its header.
    var hits: ([Item]) -> Int = { _ in 0 }
    @ViewBuilder let row: (Item) -> Row

    /// A list this short shows its rows with no section header.
    static var minItems: Int { 3 }

    var body: some View {
        if items.reduce(0, { $0 + count($1) }) < Self.minItems {
            ForEach(items) { row($0) }
        } else {
            let groups = SetLibrary.grouped(items, by: slug)
            FoldAllButton(list: list, keys: groups.map { FoldKey.set($0.slug) })
            ForEach(groups, id: \.slug) { group in
                SetGroup(slug: group.slug, count: group.items.reduce(0) { $0 + count($1) }, list: list, marks: marks(group.items), hits: hits(group.items)) {
                    ForEach(group.items) { row($0) }
                }
            }
        }
    }
}

/// The same as `SetSections`, for a `List` or a `Form`: each set is a `Section` with a header that folds its rows. A list
/// of one or two items is one plain section with the given title.
struct SetListSections<Item: Identifiable, Row: View>: View {
    let title: String
    let items: [Item]
    let list: String
    let slug: (Item) -> String
    var count: (Item) -> Int = { _ in 1 }
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        if items.reduce(0, { $0 + count($1) }) < 3 {
            Section(title) { ForEach(items) { row($0) } }
                .listRowBackground(Theme.surface)
        } else {
            let groups = SetLibrary.grouped(items, by: slug)
            if groups.count > 1 {
                Section(title) {
                    foldAll(groups.map { FoldKey.set($0.slug) })
                }
                .listRowBackground(Theme.surface)
            }
            ForEach(groups, id: \.slug) { group in
                let key = FoldKey.set(group.slug)
                let folded = FoldedGroups.shared.isFolded(key, in: list)
                let info = SetLibrary.info(group.slug)
                Section {
                    if !folded { ForEach(group.items) { row($0) } }
                } header: {
                    Button {
                        withAnimation(.easeInOut(duration: 0.25)) { FoldedGroups.shared.toggle(key, in: list) }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "chevron.down").font(.caption.weight(.semibold)).foregroundStyle(Theme.cyan)
                                .rotationEffect(.degrees(folded ? -90 : 0))
                            Text(info?.name ?? SetLibrary.set(group.slug).name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                            Spacer()
                            Text("\(group.items.reduce(0) { $0 + count($1) })").font(.caption.monospaced()).foregroundStyle(Theme.muted)
                        }
                        .tapTarget()
                    }
                    .buttonStyle(.plain)
                    .textCase(nil)
                    .accessibilityLabel("\(info?.name ?? group.slug), \(folded ? "folded" : "open")")
                }
                .listRowBackground(Theme.surface)
            }
        }
    }

    private func foldAll(_ keys: [String]) -> some View {
        let all = FoldedGroups.shared.allFolded(keys, in: list)
        return Button {
            withAnimation(.easeInOut(duration: 0.25)) { FoldedGroups.shared.setFolded(keys, in: list, !all) }
        } label: {
            Label(all ? "Expand all" : "Collapse all", systemImage: all ? "chevron.down.2" : "chevron.up.2")
                .font(.caption.weight(.semibold))
                .tapTarget()
        }
        .buttonStyle(.borderless)
    }
}

/// A titled group in a list that has no set, for example mystery packs.
struct TitledGroup<Content: View>: View {
    let title: String
    var count: Int?
    let list: String
    var marks: [SpotterMark] = []
    var hits = 0
    @ViewBuilder let content: () -> Content

    var body: some View {
        FoldingGroup(key: FoldKey.title(title), list: list, title: title, detail: "", count: count, marks: marks, hits: hits, content: content)
    }
}

private struct FoldingGroup<Content: View>: View {
    let key: String
    let list: String
    let title: String
    let detail: String
    let count: Int?
    let marks: [SpotterMark]
    let hits: Int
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
                    if !marks.isEmpty {
                        SpotterTag(marks: marks)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.bottom, 6)
                    }
                    if hits > 0 {
                        MasterCountTag(count: hits)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.bottom, 6)
                    }
                    Rectangle().fill(Theme.cyan.opacity(0.35)).frame(height: 1)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(title), \(folded ? "folded" : "open")\(marks.isEmpty ? "" : ", deal spotted")\(hits == 0 ? "" : ", \(hits) master set cards needed")")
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
