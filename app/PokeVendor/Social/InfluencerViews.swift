import SwiftUI

// The influencer screens (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 4, UI screens). Each value that these views
// show comes from `Influencer.catalog` and from `creator.influencers`. The views hold no influencer data.

/// A bar for a relationship of -100 to +100. The middle is zero.
struct RelationshipBar: View {
    let value: Int

    var body: some View {
        GeometryReader { geo in
            let half = geo.size.width / 2
            let length = half * CGFloat(min(100, abs(value))) / 100
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.line)
                Capsule().fill(value >= 0 ? Theme.green : Theme.orange)
                    .frame(width: max(2, length))
                    .offset(x: value >= 0 ? half : half - max(2, length))
                Rectangle().fill(Theme.muted).frame(width: 1).offset(x: half)
            }
        }
        .frame(height: 6)
        .accessibilityLabel("Relationship \(value)")
    }
}

extension GameStore {
    /// One word for a relationship value.
    static func relationshipWord(_ value: Int) -> String {
        switch value {
        case ..<(-40): "Hostile"
        case ..<(-10): "Cold"
        case ...10: "Neutral"
        case ...39: "Friendly"
        default: "Close"
        }
    }
}

/// All influencers: name, tier, niche, relationship, overlap, with filters.
struct InfluencerDirectoryView: View {
    @Environment(GameStore.self) private var store
    @State private var tier: ReachTier?
    @State private var segment: Segment?
    @State private var followedOnly = false

    private var list: [Influencer] {
        Influencer.catalog.filter { person in
            (tier == nil || store.influencerTier(person.id) == tier)
                && (segment == nil || person.mainSegments.contains { $0 == segment })
                && (!followedOnly || store.influencerState(person.id).followed)
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                filters
                ZoomLink(to: .network) {
                    ChevronRow(icon: "point.3.connected.trianglepath.dotted", title: "Network",
                               detail: "Circles, rivalries, and the favors that people owe you")
                }
                .buttonStyle(RowPressStyle())
                ZoomLink(to: .worldNews) {
                    ChevronRow(icon: "newspaper", title: "Creator news",
                               detail: store.worldNews.first?.text ?? "What the creators do while you work")
                }
                .buttonStyle(RowPressStyle())
                if list.isEmpty {
                    Text("No creator fits these filters.").font(.subheadline).foregroundStyle(Theme.muted)
                }
                ForEach(list) { person in
                    ZoomLink(to: .influencer(person.id)) { card(person) }
                        .buttonStyle(RowPressStyle())
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Influencers")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var filters: some View {
        VStack(alignment: .leading, spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    chip("All tiers", on: tier == nil) { tier = nil }
                    ForEach(ReachTier.allCases, id: \.self) { t in chip(t.label, on: tier == t) { tier = tier == t ? nil : t } }
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    chip("Followed", on: followedOnly) { followedOnly.toggle() }
                    ForEach(Segment.allCases, id: \.self) { s in chip(s.label, on: segment == s) { segment = segment == s ? nil : s } }
                }
            }
        }
    }

    private func chip(_ text: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(text, action: action).buttonStyle(PillStyle(prominent: on)).tint(Theme.cyan)
    }

    private func card(_ person: Influencer) -> some View {
        let state = store.influencerState(person.id)
        let overlap = Int((store.audienceOverlap(person.id) * 100).rounded())
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(person.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                if state.followed { Tag(text: "FOLLOWED") }
                if state.phase == .retired { Tag(text: "RETIRED", color: Theme.muted) }
                if state.phase == .scandal { Tag(text: "SCANDAL", color: Theme.orange) }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
            }
            Text("\(store.influencerTier(person.id).label) ·\u{00A0}\(state.followers.formatted(.number.notation(.compactName))) followers ·\u{00A0}\(person.nicheText)")
                .font(.caption).foregroundStyle(Theme.muted)
            RelationshipBar(value: state.relationship)
            HStack {
                Text("\(GameStore.relationshipWord(state.relationship)) ·\u{00A0}\(state.relationship)").font(.caption).foregroundStyle(Theme.muted)
                Spacer()
                Text("Audience overlap \(overlap)%").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.surface)
        .framed()
        .contentShape(Rectangle())
    }
}

/// One influencer: stats, aura, pack, circle, rivals, history, and the actions.
struct InfluencerDetailView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let id: String
    @State private var pitching = false
    @State private var favors = false
    @State private var resultID: CollabResultID?
    @State private var sealResult: String?

    /// The collab whose result the sheet shows.
    private struct CollabResultID: Identifiable { let id: UUID }

    var body: some View {
        ScrollView {
            if let person = Influencer.id(id) {
                let state = store.influencerState(id)
                VStack(spacing: 14) {
                    stats(person, state)
                    InfluencerAmbientSection(id: id)
                    aura(person, state)
                    pack(person)
                    perk(person)
                    people(title: "Circle", ids: person.circle, empty: "No circle.")
                    people(title: "Rivals", ids: person.rivals, empty: "No rivals.")
                    LoanDamageBox(influencerID: id)
                    collabs
                    history(state)
                    actions
                }
                .padding(16)
            } else {
                Text("This creator is not in the directory.").font(.subheadline).foregroundStyle(Theme.muted).padding(16)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(Influencer.id(id)?.name ?? "Influencer")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $pitching) { CollabPitchSheet(id: id) }
        .sheet(isPresented: $favors) { FavorLedgerView(focus: id) }
        .sheet(item: $resultID) { CollabResultView(dealID: $0.id) }
        .alert("Verified Odds", isPresented: Binding(get: { sealResult != nil }, set: { if !$0 { sealResult = nil } })) {
            Button("OK") { sealResult = nil }
        } message: {
            Text(sealResult ?? "")
        }
    }

    /// The collabs with this influencer: the one on the calendar, and the results of the old ones.
    @ViewBuilder
    private var collabs: some View {
        let deals = store.collabs(with: id)
        if !deals.isEmpty {
            DetailBox(title: "Collabs") {
                ForEach(deals.prefix(5)) { deal in
                    Button {
                        if deal.result != nil { resultID = CollabResultID(id: deal.id) }
                    } label: {
                        HStack {
                            Text("\(GameCalendar.date(deal.day).shortText) ·\u{00A0}\(deal.format.label)").font(.caption).foregroundStyle(Theme.text)
                            Spacer()
                            Text(dealText(deal)).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                            if deal.result != nil { Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted) }
                        }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(RowPressStyle())
                    .disabled(deal.result == nil)
                }
                let cooldown = store.collabCooldown(id)
                if cooldown > 0 {
                    Text("The next collab is possible in \(cooldown) day\(cooldown == 1 ? "" : "s").").font(.caption).foregroundStyle(Theme.muted)
                }
            }
        }
    }

    private func dealText(_ deal: CollabDeal) -> String {
        switch deal.state {
        case .scheduled: deal.day == store.day ? "Today" : "On the calendar"
        case .done: "+\((deal.result?.followers ?? 0).formatted()) followers"
        case .missed: "Missed"
        case .cancelled: "Called off"
        }
    }

    private func stats(_ person: Influencer, _ state: InfluencerState) -> some View {
        DetailBox(title: person.archetype.label) {
            Text("\(person.handle) ·\u{00A0}\(person.personality)").font(.subheadline)
            line("Reach", "\(store.influencerTier(id).label) ·\u{00A0}\(state.followers.formatted()) followers")
            line("Niche", person.nicheText)
            line("Trust", "\(Int(state.trust.rounded())) of 100")
            line("Career", state.phase.rawValue.capitalized)
            line("Appears at", person.archetype.venues.joined(separator: ", "))
            line("Collab fee", person.priceRange.upperBound > 0 ? "\(money(store.collabFee(id))) today ·\u{00A0}\(person.feeText)" : person.feeText)
            line("Callout style", person.calloutStyle.label)
            line("Audience overlap", "\(Int((store.audienceOverlap(id) * 100).rounded()))%")
            RelationshipBar(value: state.relationship)
            Text("Relationship: \(GameStore.relationshipWord(state.relationship)) (\(state.relationship)). It moves 1 toward 0 each \(Balance.relationshipDecayEvery) days after \(Balance.relationshipIdleDays) days with no contact.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private func line(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.caption).foregroundStyle(Theme.muted)
            Spacer()
            Text(value).font(.caption).multilineTextAlignment(.trailing)
        }
    }

    private func aura(_ person: Influencer, _ state: InfluencerState) -> some View {
        DetailBox(title: "Aura") {
            ForEach(AuraAxis.allCases, id: \.self) { axis in
                let value = person.aura.first { $0.axis == axis }?.value ?? 0
                HStack {
                    Text(axis.label).font(.caption)
                    Spacer()
                    Text(value == 0 ? "0" : String(format: "%+.2f", value))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(value == 0 ? Theme.muted : ((value > 0) != axis.positiveIsBad ? Theme.green : Theme.orange))
                }
            }
            if let needs = person.auraNeeds {
                Text(state.relationship >= needs ? "The aura applies: your relationship is \(needs) or more."
                                                 : "The aura applies only at a relationship of \(needs) or more.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            Text("An aura applies when you work with this creator. A positive Drama risk is bad for you.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private func pack(_ person: Influencer) -> some View {
        let theme = person.pack
        return DetailBox(title: "Mystery pack") {
            // An open run has the price of its edition. Without one, the box shows the next run.
            Text(store.influencerRun(person.id).map { "\($0.editionTitle) ·\u{00A0}\(money($0.price))" } ?? store.comingDropTitle(person))
                .font(.subheadline.weight(.semibold))
            if let history = store.influencerRun(person.id)?.editionHistory { Text(history).font(.caption).foregroundStyle(Theme.muted) }
            Text(theme.blurb).font(.caption).foregroundStyle(Theme.muted)
            Text("\(PackLadder.named(theme.ladder)?.name ?? theme.ladder) odds ·\u{00A0}\(theme.runSize.formatted()) units a run\(theme.limited ? " ·\u{00A0}limited" : "")")
                .font(.caption).foregroundStyle(Theme.muted)
            Text(theme.tierNames.joined(separator: " → ")).font(.caption)
        }
    }

    private func perk(_ person: Influencer) -> some View {
        DetailBox(title: person.perk.flavor ? "Known for" : "Perk") {
            Text(person.perk.label).font(.subheadline.weight(.semibold))
            Text(person.perk.detail).font(.caption).foregroundStyle(Theme.muted)
            if !person.perk.flavor {
                Text(store.perkStatusText(person)).font(.caption).foregroundStyle(store.perkActive(of: person) ? Theme.green : Theme.muted)
            }
        }
    }

    private func people(title: String, ids: [String], empty: String) -> some View {
        DetailBox(title: title) {
            if ids.isEmpty { Text(empty).font(.caption).foregroundStyle(Theme.muted) }
            ForEach(ids.compactMap { Influencer.id($0) }) { other in
                ZoomLink(to: .influencer(other.id)) {
                    HStack {
                        Text(other.name).font(.subheadline).foregroundStyle(Theme.text)
                        Spacer()
                        Text("\(store.influencerState(other.id).relationship)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                    }
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(RowPressStyle())
            }
        }
    }

    private func history(_ state: InfluencerState) -> some View {
        DetailBox(title: "History") {
            if state.memory.isEmpty {
                Text(state.met ? "Nothing to remember yet." : "You have not met yet.").font(.caption).foregroundStyle(Theme.muted)
            }
            ForEach(Array(state.memory.reversed().enumerated()), id: \.offset) { Text($0.element).font(.caption) }
        }
    }

    private var actions: some View {
        DetailBox(title: "Actions") {
            ForEach(store.influencerActions(id)) { action in
                Button { run(action) } label: {
                    Label(action.title, systemImage: action.icon).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
                .controlSize(.large)
                .disabledWhy(action.reason)
            }
        }
    }

    private func run(_ action: InfluencerAction) {
        Haptics.tap(.light)
        switch action.kind {
        case .follow: store.followInfluencer(id)
        case .unfollow: store.unfollowInfluencer(id)
        case .packDrop:
            if let run = store.influencerRun(id) { nav.path.append(.packDrop(run.id)) }
        case .collab: pitching = true
        case .filmCollab:
            if let deal = store.scheduledCollab(id), store.runCollab(deal.id) != nil { resultID = CollabResultID(id: deal.id) }
        case .cancelCollab:
            if let deal = store.scheduledCollab(id) { store.cancelCollab(deal.id) }
        case .favors: favors = true
        case .oddsSeal: sealResult = store.requestOddsSeal()
        }
    }
}

/// The graph of circles and rivalries, and the favors that people owe the player.
struct NetworkView: View {
    @Environment(GameStore.self) private var store
    @State private var ledger = false

    /// Each link one time, with the IDs in alphabetical order.
    private func links(_ list: (Influencer) -> [String]) -> [(a: String, b: String)] {
        var seen = Set<String>()
        var out: [(a: String, b: String)] = []
        for person in Influencer.catalog {
            for other in list(person) where Influencer.id(other) != nil {
                let pair = [person.id, other].sorted()
                if seen.insert(pair.joined(separator: "|")).inserted { out.append((pair[0], pair[1])) }
            }
        }
        return out
    }

    private var favors: [FavorEntry] {
        store.data.creator.favors.filter { !$0.spent && $0.expiresDay >= store.day }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                DetailBox(title: "Circles and rivalries") {
                    graph
                    HStack(spacing: 12) {
                        legend(Theme.cyan, "Circle")
                        legend(Theme.orange, "Rivals")
                        legend(Theme.green, "Followed")
                    }
                    Text("A favor for a person also helps each member of that person's circle. The help goes one step only.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                DetailBox(title: "Favors owed to you") {
                    if favors.isEmpty {
                        Text("Nobody owes you a favor.").font(.caption).foregroundStyle(Theme.muted)
                    }
                    ForEach(favors) { favor in
                        HStack {
                            Text(Influencer.id(favor.influencerID)?.name ?? favor.influencerID).font(.subheadline)
                            Spacer()
                            Text("Value \(favor.value) ·\u{00A0}\(max(0, favor.expiresDay - store.day)) days left")
                                .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                    }
                    Button { ledger = true } label: {
                        Label("Open the favor ledger", systemImage: "hand.raised").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedTap)
                }
                pairs(title: "Circles", links: links(\.circle))
                pairs(title: "Rivalries", links: links(\.rivals))
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Network")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $ledger) { FavorLedgerView() }
    }

    private func legend(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text).font(.caption).foregroundStyle(Theme.muted)
        }
    }

    /// The people on a ring. A circle link is a solid line. A rivalry is a dashed line.
    private var graph: some View {
        let people = Influencer.catalog
        let circles = links(\.circle)
        let rivals = links(\.rivals)
        let followed = Set(store.followedInfluencers.map(\.id))
        return Canvas { context, size in
            guard !people.isEmpty else { return }
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) / 2 - 34
            var points: [String: CGPoint] = [:]
            for (i, person) in people.enumerated() {
                let angle = Double(i) / Double(people.count) * 2 * .pi - .pi / 2
                points[person.id] = CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
            }
            func line(_ link: (a: String, b: String)) -> Path? {
                guard let a = points[link.a], let b = points[link.b] else { return nil }
                var path = Path()
                path.move(to: a)
                path.addLine(to: b)
                return path
            }
            for link in circles {
                if let path = line(link) { context.stroke(path, with: .color(Theme.cyan.opacity(0.8)), lineWidth: 1.5) }
            }
            for link in rivals {
                if let path = line(link) {
                    context.stroke(path, with: .color(Theme.orange.opacity(0.8)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                }
            }
            for (i, person) in people.enumerated() {
                guard let point = points[person.id] else { continue }
                let dot = CGRect(x: point.x - 4, y: point.y - 4, width: 8, height: 8)
                context.fill(Path(ellipseIn: dot), with: .color(followed.contains(person.id) ? Theme.green : Theme.text))
                let angle = Double(i) / Double(people.count) * 2 * .pi - .pi / 2
                let label = CGPoint(x: center.x + (radius + 18) * cos(angle), y: center.y + (radius + 18) * sin(angle))
                let first = person.name.replacingOccurrences(of: "The ", with: "").split(separator: " ").first.map(String.init) ?? person.name
                context.draw(Text(first).font(.system(size: 8)).foregroundStyle(Theme.muted), at: label)
            }
        }
        .frame(height: 320)
        .accessibilityLabel("A graph of the circles and the rivalries. The lists below have the same links.")
    }

    private func pairs(title: String, links: [(a: String, b: String)]) -> some View {
        DetailBox(title: title) {
            ForEach(Array(links.enumerated()), id: \.offset) { _, link in
                HStack(spacing: 6) {
                    name(link.a)
                    Image(systemName: "arrow.left.and.right").font(.caption2).foregroundStyle(Theme.muted)
                    name(link.b)
                    Spacer()
                }
            }
        }
    }

    private func name(_ id: String) -> some View {
        ZoomLink(to: .influencer(id)) {
            Text(Influencer.id(id)?.name ?? id).font(.caption).foregroundStyle(Theme.cyan).padding(.vertical, 4)
        }
        .buttonStyle(RowPressStyle())
    }
}
