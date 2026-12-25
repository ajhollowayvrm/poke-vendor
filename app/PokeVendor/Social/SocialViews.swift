import SwiftUI

/// The social media hub (docs/08-ui-direction.md, Social media hub).
struct SocialHubView: View {
    @Environment(GameStore.self) private var store
    @State private var handle = ""
    @State private var newPost: NewPostRequest?
    @State private var goLive = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if store.hasAccount {
                    header
                    Button {
                        newPost = NewPostRequest(type: nil, subject: nil)
                    } label: {
                        Label("New post", systemImage: "square.and.pencil").frame(maxWidth: .infinity)
                    }
                    .primaryButton()
                    .controlSize(.large)
                    Button { goLive = true } label: {
                        Label(store.streamToday == nil ? "Go live" : "Your scheduled stream", systemImage: "dot.radiowaves.left.and.right").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedTap)
                    .tint(.red)
                    .controlSize(.large)
                    ZoomLink(to: .breaks) {
                        ChevronRow(icon: "square.grid.3x3", title: "Run a break",
                                   detail: !store.breaksOpen ? "Opens at 1,000 followers, with Whatnot."
                                       : store.liveBreaks.isEmpty ? "Sell the slots of one sealed product"
                                       : "\(store.liveBreaks.count) open",
                                   accent: store.liveBreaks.contains { $0.day <= store.day })
                    }
                    .buttonStyle(RowPressStyle())
                    ZoomLink(to: .breakBoard) {
                        ChevronRow(icon: "list.bullet.rectangle", title: "Break board",
                                   detail: store.waitingBreaks.isEmpty ? "Buy slots in other sellers' breaks" : "\(store.waitingBreaks.count) with your slots",
                                   accent: store.breakResults.contains { !$0.seen })
                    }
                    .buttonStyle(RowPressStyle())
                    if !store.data.ripShip.orders.isEmpty || store.recentStrikes > 0 {
                        ZoomLink(to: .shipQueue) {
                            Label("Rip & Ship queue ·\u{00A0}\(store.ordersToShip.count) to ship", systemImage: "shippingbox")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedTap)
                        .controlSize(.large)
                    }
                    ZoomLink(to: .marketCalls) {
                        ChevronRow(icon: "chart.line.uptrend.xyaxis", title: "Market calls",
                                   detail: "\(store.callRank) ·\u{00A0}\(store.openCalls.count) open\(store.callsToAnswer.isEmpty ? "" : " ·\u{00A0}\(store.callsToAnswer.count) finished to answer")",
                                   accent: !store.callsToAnswer.isEmpty)
                    }
                    .buttonStyle(RowPressStyle())
                    ZoomLink(to: .sponsors) {
                        ChevronRow(icon: "megaphone", title: "Sponsor directory", detail: sponsorDetail)
                    }
                    .buttonStyle(RowPressStyle())
                    ZoomLink(to: .influencers) {
                        ChevronRow(icon: "person.2.wave.2", title: "Influencers",
                                   detail: "\(Influencer.catalog.count) creators ·\u{00A0}\(store.followedInfluencers.count) followed")
                    }
                    .buttonStyle(RowPressStyle())
                    ForEach(store.episodePiles) { EpisodePileCard(pile: $0) }
                    ForEach(store.allGiveaways, id: \.itemID) { GiveawayCard(giveaway: $0) }
                    ShortsSection()
                    if !store.data.callouts.open.isEmpty || !store.activeRecords.isEmpty || !store.calloutRumors.isEmpty { CalloutsSection() }
                    inbox
                    if !store.saleTips.isEmpty { tips }
                    if let name = store.data.businessName {
                        Text("Posting as \(name)").font(.caption).foregroundStyle(Theme.muted).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if !store.social.analytics { analyticsOffer }
                    recentPosts
                } else {
                    createAccount
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(store.social.handle ?? "Social media")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $newPost) { NewPostSheet(request: $0) }
        .sheet(isPresented: $goLive) { StreamSetupView(plan: store.streamToday) }
    }

    private var sponsorDetail: String {
        let waits = store.sponsorPitches.count
        let companies = "\(Sponsor.catalog.count) companies"
        return waits == 0 ? companies : "\(companies) ·\u{00A0}\(waits) pitch\(waits == 1 ? "" : "es") out"
    }

    private var createAccount: some View {
        DetailBox(title: "Start an account") {
            Text("Social media is optional. Posting is free, and a stream costs time. Followers bring sponsors, tips, and buyers.")
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
            TextField("Handle", text: $handle)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(10)
                .background(Theme.background)
                .framed()
            Button("Create account") { store.createAccount(handle) }
                .primaryButton()
                .disabled(handle.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    private var header: some View {
        let s = store.social
        let tier = store.followerTier
        return DetailBox(title: "Followers") {
            HStack(alignment: .firstTextBaseline) {
                Text(s.followers.formatted()).font(.system(size: 30, weight: .semibold, design: .monospaced))
                Spacer()
                Text("Tier \(tier)").font(.headline).foregroundStyle(Theme.cyan)
            }
            if tier + 1 < FollowerTier.thresholds.count {
                let next = FollowerTier.thresholds[tier + 1]
                ProgressView(value: Double(s.followers - FollowerTier.thresholds[tier]),
                             total: Double(next - FollowerTier.thresholds[tier]))
                Text("Next at \(next.formatted()): \(FollowerTier.unlocks[tier + 1])").font(.caption).foregroundStyle(Theme.muted)
            }
            if s.analytics {
                meter("Burnout", s.burnout, bad: true)
                Text("Posts, episodes, and live streams add burnout. A new day removes 10%.").font(.caption2).foregroundStyle(Theme.muted)
                ForEach(Array((s.burnoutLog ?? []).suffix(5).enumerated().reversed()), id: \.offset) { _, change in
                    HStack {
                        Text("\(change.amount > 0 ? "+" : "−")\(Int((abs(change.amount) * 100).rounded()))% · \(change.cause)")
                            .foregroundStyle(change.amount > 0 ? Theme.orange : Theme.green)
                        Spacer()
                        Text(GameCalendar.date(change.day).text).foregroundStyle(Theme.muted)
                    }
                    .font(.caption2)
                }
                meter("Authenticity", s.authenticity, bad: false)
            }
        }
    }

    private func meter(_ label: String, _ value: Double, bad: Bool) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label).font(.caption)
                Spacer()
                Text("\(Int(value * 100))%").font(.caption.monospaced())
            }
            ProgressView(value: value).tint(bad ? Theme.orange : Theme.green)
        }
    }

    private var inbox: some View {
        SponsorInbox { newPost = NewPostRequest(type: .sponsored, subject: nil) }
    }

    /// Hidden garage sales that followers tipped (docs/17-calendar-and-events.md, Hidden garage sales).
    private var tips: some View {
        DetailBox(title: "Follower tips") {
            ForEach(store.saleTips) { sale in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Garage sale ·\u{00A0}\(sale.address)").font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(sale.startDay == store.day ? "Today" : sale.startDay == store.day + 1 ? "Tomorrow" : GameStore.weekdays[sale.startDay % 7])
                            .font(.caption.monospacedDigit()).foregroundStyle(Theme.cyan)
                    }
                    Text("“\(sale.hint).” \(sale.hoursText)\(sale.far ? " · far" : "")").font(.caption).foregroundStyle(Theme.muted)
                    HStack {
                        Button("Add to calendar") { store.answerTip(sale.id, add: true) }
                            .buttonStyle(PillStyle(prominent: true))
                        Button("Ignore") { store.answerTip(sale.id, add: false) }.buttonStyle(PillStyle())
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var analyticsOffer: some View {
        DetailBox(title: "Analytics upgrade") {
            Text("See the likes and the reach factors of each post, plus burnout and authenticity meters. Without it, you only see falling reach.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
            Button("Buy ·\u{00A0}\(money(Balance.analyticsUpgradeCost))") { store.buyAnalytics() }
                .buttonStyle(.borderedTap)
                .disabled(!store.canAfford(Balance.analyticsUpgradeCost))
        }
    }

    private var recentPosts: some View {
        DetailBox(title: "Recent posts") {
            if store.social.posts.isEmpty {
                Text("No posts yet.").font(.subheadline).foregroundStyle(Theme.muted)
            }
            ForEach(store.social.posts.reversed()) { post in
                PostRow(post: post, analytics: store.social.analytics)
            }
        }
    }
}

struct PostRow: View {
    let post: SocialPost
    let analytics: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(post.type.rawValue).font(.subheadline.weight(.medium))
                if let subject = post.subject { Text(subject).font(.subheadline).foregroundStyle(Theme.muted).lineLimit(4) }
                Spacer()
                Text("day \(post.day + 1)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            if let note = post.note { Text(note).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted) }
            HStack(spacing: 12) {
                Text("\(post.views.formatted()) views").font(.caption.monospacedDigit())
                Text("\(post.followerChange >= 0 ? "+" : "")\(post.followerChange) followers")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(post.followerChange >= 0 ? Theme.green : Theme.orange)
                if analytics { Text("\(post.likes.formatted()) likes").font(.caption.monospacedDigit()) }
                switch post.sale {
                case .sold(let price): Tag(text: "SOLD \(money(price))", color: Theme.green)
                case .noSale: Tag(text: "NO SALE", color: Theme.muted)
                case .open(_, let price): Tag(text: "FOR SALE \(money(price))", color: Theme.orange)
                case nil: EmptyView()
                }
            }
            if analytics {
                Text(String(format: "Quality %.1f ·\u{00A0}timing %.1f ·\u{00A0}luck %.1f", post.quality, post.timing, post.luck))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(Theme.muted)
            }
        }
        .padding(.vertical, 4)
    }
}

struct NewPostRequest: Identifiable {
    let id = UUID()
    let type: PostType?
    let subject: PostSubject?
}

struct PostSubject: Identifiable, Hashable {
    let id: UUID
    let name: String
    /// The true market, for the post. `seen` is the quote, for the list and the sale price.
    let value: Double
    let seen: Double
    let spread: Double
    let isCard: Bool
    let pulled: Bool
    let free: Bool
    let image: String?
}

/// New post: pick a type, then an item, then confirm (docs/08-ui-direction.md, Social media hub).
struct NewPostSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let request: NewPostRequest
    @State private var type: PostType?
    @State private var subject: PostSubject?
    @State private var percent: Double = 100
    @State private var result: SocialPost?

    init(request: NewPostRequest) {
        self.request = request
        _type = State(initialValue: request.type)
        _subject = State(initialValue: request.subject)
    }

    /// Shows the player can promote: coming up, and not over (docs/20-card-shows.md, the show promo).
    private var shows: [CardShow] { store.upcomingShows.filter { $0.promoted != true } }
    @State private var show: CardShow?

    private var subjects: [PostSubject] {
        let cards = (store.data.raw + store.data.slabs).map { c in
            PostSubject(id: c.id, name: c.grade.map { "\(c.print.name) \($0.label)" } ?? c.print.name, value: c.market, seen: store.seenPrice(of: c), spread: c.quoteSpread, isCard: true,
                        pulled: c.isPulled, free: c.status == nil && !c.setAside, image: c.print.image)
        }
        let sealed = store.data.sealed.filter { $0.status == nil }.map { s in
            PostSubject(id: s.id, name: s.name, value: store.market(of: s), seen: store.seenPrice(of: s), spread: s.quoteSpread, isCard: false, pulled: false, free: false,
                        image: SetLibrary.product(s.productID, in: s.setSlug)?.image)
        }
        switch type {
        case .pullReveal: return cards.filter(\.pulled).sorted { $0.seen > $1.seen }
        case .collectionFlex: return (cards + sealed).sorted { $0.seen > $1.seen }
        case .forSale: return cards.filter(\.free).sorted { $0.seen > $1.seen }
        case .giveaway: return store.giveawayCandidates
        default: return []
        }
    }

    private var salePrice: Double { ((subject?.seen ?? 0) * percent / 100 * 100).rounded() / 100 }

    var body: some View {
        NavigationStack {
            Form {
                if let result {
                    Section("Posted") {
                        PostedResult(post: result)
                        Button("Done") { dismiss() }
                    }
                    .listRowBackground(Theme.surface)
                } else if type == nil {
                    Section("Type") {
                        ForEach([PostType.pullReveal, .collectionFlex, .hotTake, .forSale], id: \.self) { t in
                            Button(t.rawValue) { type = t }
                        }
                        if !shows.isEmpty {
                            Button(PostType.showPromo.rawValue) { type = .showPromo }
                        }
                        // The next event at the player's store (Model/StoreAttention.swift).
                        if store.storeEventSubject != nil {
                            Button(PostType.storeEvent.rawValue) { type = .storeEvent }
                        }
                        // A deal with goods needs a video (docs/79-sponsors.md).
                        if let deal = store.activeDeal, !deal.hasGoods {
                            Button(PostType.sponsored.rawValue) { type = .sponsored }
                        }
                        if store.giveawayBlock == nil {
                            Button(PostType.giveaway.rawValue) { type = .giveaway }
                        }
                    }
                    .listRowBackground(Theme.surface)
                } else if let t = type, t.needsShow, show == nil {
                    Section("Pick a show") {
                        ForEach(shows) { s in
                            Button { show = s } label: {
                                HStack {
                                    Text(s.name).foregroundStyle(Theme.text)
                                    Spacer()
                                    Text(s.startDay == store.day ? "today" : "in \(s.startDay - store.day) day\(s.startDay - store.day == 1 ? "" : "s")")
                                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                                }
                            }
                        }
                    }
                    .listRowBackground(Theme.surface)
                } else if let t = type, t.needsItem, subject == nil {
                    Section("Pick an item") {
                        if subjects.isEmpty { Text("You have nothing that fits this post.").foregroundStyle(Theme.muted) }
                        ForEach(subjects) { s in
                            Button { subject = s } label: {
                                HStack {
                                    Text(s.name).foregroundStyle(Theme.text)
                                    Spacer()
                                    Text(quoteText(s.seen, spread: s.spread)).font(.caption.monospaced()).foregroundStyle(Theme.muted)
                                }
                            }
                        }
                    }
                    .listRowBackground(Theme.surface)
                } else if let t = type {
                    Section("Confirm") {
                        Text(t.rawValue).font(.headline)
                        if let subject { Text(subject.name) }
                        if t == .storeEvent, let event = store.storeEventSubject {
                            Text(event)
                            Text("More players come to that event.").font(.caption).foregroundStyle(Theme.muted)
                        }
                        if let show {
                            Text(show.name)
                            Text("More people come to your table at that show. Book a table there to make it count.")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                        if t == .giveaway, let subject {
                            GiveawayTerms(prize: subject.value, sealed: !subject.isCard)
                        }
                        if t == .forSale {
                            HStack {
                                Slider(value: $percent, in: 70...140, step: 1)
                                Text(money(salePrice)).font(.body.monospaced()).frame(width: 90, alignment: .trailing)
                            }
                            Text("No fees, but you pay shipping. With a small audience, nothing sells. The post stays up \(Balance.listingDays) days.")
                                .font(.caption)
                                .foregroundStyle(Theme.muted)
                        }
                        Button(t == .giveaway ? "Post the giveaway" : "Post") {
                            if t == .giveaway {
                                result = subject.flatMap { store.startGiveaway($0.id) }
                                return
                            }
                            result = store.post(t, subject: subject?.name ?? show?.name ?? (t == .storeEvent ? store.storeEventSubject : nil), value: subject?.value ?? 0,
                                                saleCardID: t == .forSale ? subject?.id : nil,
                                                salePrice: t == .forSale ? salePrice : nil, showID: show?.id)
                        }
                    }
                    .listRowBackground(Theme.surface)
                }
            }
            .navyForm()
            .navigationTitle("New post")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(result == nil ? "Cancel" : "Close") { dismiss() } }
            }
        }
    }
}

/// What a giveaway costs and brings, before the player posts it (docs/58-social-giveaway.md).
private struct GiveawayTerms: View {
    @Environment(GameStore.self) private var store
    let prize: Double
    let sealed: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("People enter for \(Balance.giveawayDays) days. The draw is at End Day on day \(store.day + Balance.giveawayDays). Until then, the item cannot sell.")
            Text("You give the item away and pay about \(money(Balance.shippingCost(for: prize, sealed: sealed))) to ship it.")
            Text("About \(Int(GameStore.hunterShare(prize: prize) * 100))% of the new followers are giveaway hunters. They unfollow after the draw.")
            if prize < Balance.giveawayMinPrize {
                Text("A prize under \(money(Balance.giveawayMinPrize)) gets almost no entries.").foregroundStyle(Theme.orange)
            }
            if store.giveawayFatigued {
                Text("Your last giveaway was less than \(Balance.giveawayFatigueDays) days ago. Your followers are tired of giveaways, so this one reaches fewer people.")
                    .foregroundStyle(Theme.orange)
            }
            if !store.allGiveaways.isEmpty {
                Text("Other giveaways run now, so this one reaches \(Int((store.giveawayRunningFactor * 100).rounded()))% as far.")
                    .foregroundStyle(Theme.orange)
            }
        }
        .font(.caption)
        .foregroundStyle(Theme.muted)
    }
}

/// The giveaway that runs now, on the social hub.
struct GiveawayCard: View {
    @Environment(GameStore.self) private var store
    let giveaway: SocialGiveaway

    var body: some View {
        DetailBox(title: giveaway.ripID == nil ? "Giveaway" : "Episode giveaway") {
            HStack {
                Text(giveaway.name).font(.subheadline.weight(.semibold))
                Spacer()
                Text(giveaway.endDay == store.day ? "Draw tonight" : "Draw day \(giveaway.endDay + 1)")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.cyan)
            }
            Text("\(giveaway.entries.formatted()) entries ·\u{00A0}+\(giveaway.gained) followers so far")
                .font(.caption.monospacedDigit())
            if let winners = giveaway.winners, winners > 1 {
                Text("\(winners) winners").font(.caption.monospacedDigit())
            }
            Text("About \(Int(GameStore.hunterShare(prize: giveaway.value / Double(giveaway.winners ?? 1)) * 100))% of them unfollow after the draw.")
                .font(.caption).foregroundStyle(Theme.muted)
            Button("Cancel the giveaway") { store.cancelGiveaway(giveaway); Haptics.loss() }
                .buttonStyle(PillStyle())
                .tint(Theme.orange)
        }
    }
}

/// The result of a new post: the views and the follower change count up from 0 with ticks. A viral post ends with the
/// celebrate haptic and a pop of its line. Another post ends with a success tap.
struct PostedResult: View {
    let post: SocialPost
    @State private var views = 0.0
    @State private var followers = 0.0
    @State private var done = false

    private static let countTime = 1.2
    private var viral: Bool { post.luck > 5 }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            RollingCount(value: views, suffix: " views").font(.title2.monospaced())
            RollingCount(value: followers, signed: true, suffix: " followers")
                .foregroundStyle(post.followerChange >= 0 ? Theme.green : Theme.orange)
            if viral && done {
                Text("It went viral!")
                    .foregroundStyle(Theme.cyan)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
        .onAppear {
            withAnimation(Anim.of(.countUp(Self.countTime))) {
                views = Double(post.views)
                followers = Double(post.followerChange)
            }
            Haptics.countUp(duration: Self.countTime, ticks: 10) {
                viral ? Haptics.celebrate() : Haptics.hit()
                withAnimation(Anim.of(.spring(response: 0.3, dampingFraction: 0.55))) { done = true }
            }
        }
    }
}
