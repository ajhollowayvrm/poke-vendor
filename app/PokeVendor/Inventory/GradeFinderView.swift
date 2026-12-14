import SwiftUI

/// The grading finder (docs/73-grading-finder.md, Model/GradeFinder.swift): the raw cards that could grade a PSA 10, from
/// what the player can see, in two steps. A tap on a row opens the card page, as in Inventory. Select mode picks cards, and
/// the bar adds them to the grading box.
struct GradeFinderView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @State private var selecting = false
    /// The lowest PSA 10 quote that the finder shows. A view setting, so it lives in UserDefaults.
    @AppStorage("gradeFinder.minTen") private var minTen = 100.0
    @State private var tab: FinderTab = .likelyTen
    @State private var selection: Set<UUID> = []
    @State private var note: String?

    static let minChoices: [Double] = [0, 25, 50, 100, 250, 500, 1000]

    var body: some View {
        // One scan for the page.
        let all = store.gradeCandidates(minTen: minTen)
        let estimate = store.hasUpgrade(.gradeEstimate)
        let current = !estimate && tab == .blackLabel ? .likelyTen : tab
        let shown = all.filter { current.holds($0) }
        let picked = selection.intersection(all.map(\.id))
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Raw cards that could grade a PSA 10, from what you can see. Tap a card to see it. Tap Select to add cards to the grading box.")
                    .font(.subheadline).foregroundStyle(Theme.muted)
                toolsBox
                HStack {
                    Text("PSA 10 at least").font(.subheadline)
                    Spacer()
                    Picker("PSA 10 at least", selection: $minTen) {
                        ForEach(Self.minChoices, id: \.self) { Text($0 == 0 ? "Any value" : money($0)).tag($0) }
                    }
                    .pickerStyle(.menu)
                }
                Picker("Odds", selection: Binding(get: { current }, set: { tab = $0 })) {
                    ForEach(FinderTab.allCases.filter { estimate || $0 != .blackLabel }, id: \.self) { t in
                        Text("\(t.title) \(all.filter { t.holds($0) }.count)").tag(t)
                    }
                }
                .adaptiveSegmented()
                Text(current.note).font(.caption).foregroundStyle(Theme.muted)
                if let note {
                    Text(note).font(.caption).foregroundStyle(Theme.cyan)
                }
                if shown.isEmpty {
                    Text(minTen > 0 ? "No card here has a PSA 10 of \(money(minTen)) or more." : "No card here.")
                        .font(.subheadline).foregroundStyle(Theme.muted)
                        .padding(.vertical, 20)
                } else {
                    Text("\(shown.count) card\(shown.count == 1 ? "" : "s") ·\u{00A0}PSA 10 total \(money(shown.reduce(0) { $0 + ($1.ten ?? 0) }))")
                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    VStack(spacing: 0) {
                        SetSections(items: shown, list: "gradeFinder.\(current.rawValue)", slug: \.card.setSlug) { row($0) }
                    }
                    .background(Theme.surface)
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            if selecting { actionBar(shown: Set(shown.map(\.id)), picked: picked) }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(selecting ? "Done" : "Select") {
                    selecting.toggle()
                    selection = []
                    note = nil
                }
            }
        }
        // A tab or a filter change leaves the old Add line behind.
        .onChange(of: tab) { _, _ in selection = []; note = nil }
        .onChange(of: minTen) { _, _ in note = nil }
        .navigationTitle("Grading finder")
        .navigationBarTitleDisplayMode(.inline)
        .walkerMarker("route:gradeFinder")
    }

    /// The bulk actions of select mode: select all, and add to the grading box.
    private func actionBar(shown: Set<UUID>, picked: Set<UUID>) -> some View {
        let all = !shown.isEmpty && shown.isSubset(of: selection)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(picked.count) selected").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                Spacer()
                Button(all ? "Clear" : "Select all") {
                    if all { selection.subtract(shown) } else { selection.formUnion(shown) }
                    Haptics.select()
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.borderless)
                .disabled(shown.isEmpty)
            }
            if let trip = store.gradeFinderTrip(picked) {
                Text("Cards away from home come home first: \(trip)").font(.caption).foregroundStyle(Theme.orange)
            }
            if store.finderTakesStoreStock(picked) {
                Text("Store stock comes back to you. A sale then pays you, not the business account.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            Button {
                let before = store.psaBox.count
                note = store.addCandidatesToBox(picked)
                selection = []
                selecting = false
                // A success only when a card went in the box.
                if store.psaBox.count > before { Haptics.hit() } else { Haptics.loss() }
            } label: {
                Text(picked.isEmpty ? "Add to the grading box" : "Add \(picked.count) to the grading box").frame(maxWidth: .infinity)
            }
            .primaryButton()
            .controlSize(.large)
            .disabled(picked.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Theme.background)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    /// What the player's tools can read, and the tools that would show more.
    private var toolsBox: some View {
        let tool = store.data.centeringTool
        let missing = [(Upgrade.cornerLoupe, "corners"), (.edgeLight, "edges"), (.surfaceLamp, "surface")]
            .filter { !store.hasUpgrade($0.0) }
        return DetailBox(title: "Grading box ·\u{00A0}\(store.psaBox.count) card\(store.psaBox.count == 1 ? "" : "s")") {
            Text("Centering: \(centeringToolName(tool).lowercased())\(tool == 0 ? ". The back cannot be read by eye" : "").")
                .font(.caption).foregroundStyle(Theme.muted)
            if !missing.isEmpty {
                Text("Not checked: \(missing.map(\.1).joined(separator: ", ")). A Near Mint card counts as a 10 there. The reveal tools in Upgrades show the numbers.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    private func row(_ c: GradeCandidate) -> some View {
        let chosen = selection.contains(c.id)
        let card = c.card
        let route = AppRoute.card(c.id)
        return Button {
            if selecting {
                if chosen { selection.remove(c.id) } else { selection.insert(c.id) }
                Haptics.select()
            } else {
                // The same card page as a tap in Inventory.
                nav.zoom(to: route)
            }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top, spacing: 10) {
                if selecting {
                    Image(systemName: chosen ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(chosen ? Theme.cyan : Theme.muted)
                }
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(card.print.name).font(.subheadline).foregroundStyle(Theme.text)
                        if c.place != .home {
                            Text(c.place.title.uppercased())
                                .font(.system(size: 9, weight: .bold))
                                .padding(.horizontal, 5).padding(.vertical, 2)
                                .background(Theme.orange.opacity(0.18))
                                .foregroundStyle(Theme.orange)
                        }
                    }
                    // The chance from what the player can see. A Black Label row with a misread cut has none.
                    if c.odds != nil {
                        Text("PSA 10 chance ~\(chanceText(c.chance))")
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .foregroundStyle(c.odds == .likelyTen ? Theme.green : Theme.text)
                    }
                    RawLooks(condition: card.condition)
                    HStack(spacing: 4) {
                        Text("Back").font(.caption).foregroundStyle(Theme.muted)
                        CutLine(reading: .back(card.condition.cut, tool: store.data.centeringTool))
                    }
                    if !c.short.isEmpty {
                        Text(c.short.joined(separator: " ·\u{00A0}")).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                    // The Back line above already says when the back cannot be read.
                    let unread = c.unknown.filter { $0 != "Back" }
                    if !unread.isEmpty {
                        Text("Not checked: \(unread.joined(separator: ", ").lowercased())").font(.caption).foregroundStyle(Theme.muted)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    let tenText = card.scoped { p in Quotes.price(of: p, graded: "psa10").map { quoteText($0, spread: p.quoteSpread(graded: "psa10")) } ?? "—" }
                    Text("PSA 10 \(tenText)").font(.caption.monospacedDigit().weight(.semibold)).foregroundStyle(Theme.text)
                    Text("raw \(quoteText(card.seen, spread: card.quoteSpread))\(card.seenEstimated ? " est." : "")")
                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
            }
            // The grade estimate service, at every grader: full width under the row.
            if store.hasUpgrade(.gradeEstimate) {
                GradeForecastLines(condition: card.condition).padding(.leading, selecting ? 34 : 0)
            }
            }
            .padding(12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
        // The card page zooms out of the row.
        .zoomSource(route)
    }
}

/// The tabs of the finder. Black Label needs the grade estimate service: it reads the true subgrades.
enum FinderTab: Int, CaseIterable {
    case likelyTen, possibleTen, blackLabel

    var title: String {
        switch self {
        case .likelyTen: "Likely 10"
        case .possibleTen: "Possible 10"
        case .blackLabel: "Black Label"
        }
    }

    var note: String {
        switch self {
        case .likelyTen: "A PSA 10 in half of the grades or more, from what you can see. One 9.5 subgrade, for example a 56/44 front, still gives about 59%."
        case .possibleTen: "A PSA 10 in 1 of 4 to 1 of 2 grades, from what you can see. One 9 subgrade gives about 33%."
        case .blackLabel: "The grade estimate service says all four subgrades are 10. BGS gives a Black Label to about 1 card in 23 of these."
        }
    }

    func holds(_ c: GradeCandidate) -> Bool {
        switch self {
        case .likelyTen: c.odds == .likelyTen
        case .possibleTen: c.odds == .possibleTen
        case .blackLabel: c.blackLabel
        }
    }
}

/// The way into the grading finder from Inventory: the count of cards that could grade a PSA 10.
struct GradeFinderRow: View {
    @Environment(GameStore.self) private var store
    @AppStorage("gradeFinder.minTen") private var minTen = 100.0

    var body: some View {
        let counts = store.gradeCandidateCounts(minTen: minTen)
        ZoomLink(to: .gradeFinder) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("GRADING FINDER").font(.caption.weight(.semibold)).tracking(1.2).foregroundStyle(Theme.muted)
                    Text(counts.likely + counts.possible == 0 ? "No raw card looks like a PSA 10"
                                         : "\(counts.likely) likely 10\(counts.likely == 1 ? "" : "s") ·\u{00A0}\(counts.possible) possible")
                        .font(.subheadline).foregroundStyle(Theme.text)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(Theme.muted)
            }
            .padding(12)
            .background(Theme.surface)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
