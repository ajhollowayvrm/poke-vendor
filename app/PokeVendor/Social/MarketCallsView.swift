import SwiftUI

/// Market calls (docs/74-market-calls.md): the topic of the day, the player's record, the open and finished calls, and
/// the other channels.
struct MarketCallsView: View {
    @Environment(GameStore.self) private var store
    @State private var draft: CallDraft?
    @State private var searching = false
    @State private var posted: SocialPost?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if !store.hasAccount {
                    DetailBox(title: "Market calls") {
                        Text("Call a card, a product, or a set up or down, and build a record. You need a social account to post a call.")
                            .font(.subheadline).foregroundStyle(Theme.muted)
                        ZoomLink(to: .social) { Text("Start an account").frame(maxWidth: .infinity) }.buttonStyle(PillStyle(prominent: true))
                    }
                }
                if let talk = store.morningTalk { MorningTalkBox(talk: talk) { draft = CallDraft(target: talk.target, up: $0) } }
                if store.hasAccount {
                    record
                    Button { searching = true } label: {
                        Label("Call something else", systemImage: "magnifyingglass").frame(maxWidth: .infinity)
                    }
                    .primaryButton()
                    .controlSize(.large)
                    .disabled(store.callBlock() != nil)
                    if let block = store.callBlock() { Text(block).font(.caption).foregroundStyle(Theme.orange) }
                    answers
                    open
                }
                channels
                if store.hasAccount, !store.finishedCalls.isEmpty { finished }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Market calls")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $draft) { MakeCallSheet(draft: $0) }
        .sheet(isPresented: $searching) { CallSearchSheet() }
        .sheet(item: $posted) { post in
            NavigationStack {
                Form { Section("Posted") { PostedResult(post: post) }.listRowBackground(Theme.surface) }
                    .navyForm()
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { posted = nil } } }
            }
            .presentationDetents([.medium])
        }
    }

    private var record: some View {
        let s = store.marketCalls
        return DetailBox(title: "Your record") {
            HStack {
                Text(store.callRank).font(.headline)
                Spacer()
                if let rate = store.callRate {
                    Text("\(Int((rate * 100).rounded()))% right").font(.headline.monospacedDigit()).foregroundStyle(rate >= 0.5 ? Theme.green : Theme.orange)
                }
            }
            HStack(spacing: 0) {
                StatCell(label: "Right", value: "\(s.hits)", color: Theme.green)
                StatCell(label: "Wrong", value: "\(s.misses)", color: Theme.orange)
                StatCell(label: "Even", value: "\(s.pushes)")
            }
            if let best = s.best, let name = s.bestName {
                Text("Best call: \(name), \(Int((best * 100).rounded()))% your way").font(.caption).foregroundStyle(Theme.muted)
            }
            if let worst = s.worst, let name = s.worstName {
                Text("Worst call: \(name), \(Int((abs(worst) * 100).rounded()))% against you").font(.caption).foregroundStyle(Theme.muted)
            }
            Text("A move of \(Int(Balance.callMove * 100))% or more decides a call. A better record gives your posts more reach.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    /// The finished calls that a post can still answer.
    @ViewBuilder private var answers: some View {
        ForEach(store.callsToAnswer) { call in
            let hit = call.result == .hit
            DetailBox(title: hit ? "You called it" : "You missed it") {
                Text("\(call.name): \(marketPercent(call.change ?? 0)) in \(call.days) days. You said \(call.up ? "up" : "down").").font(.subheadline)
                Button {
                    Haptics.press()
                    posted = store.answerCall(call.id)
                } label: {
                    Text(hit ? "Post a victory lap" : "Own the miss").frame(maxWidth: .infinity)
                }
                .buttonStyle(PillStyle(prominent: true))
                Text(hit ? "People like a receipt. The post reaches more of them." : "It gives back half of the trust that the miss cost.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    private var open: some View {
        DetailBox(title: "Open calls") {
            if store.openCalls.isEmpty { Text("No open calls.").font(.subheadline).foregroundStyle(Theme.muted) }
            ForEach(store.openCalls.sorted { $0.endDay < $1.endDay }) { call in
                CallRow(name: call.name, up: call.up, change: store.callChange(call), detail: "\(call.conviction.label) ·\u{00A0}\(dayCount(call.endDay - store.day)) left\(call.disclosed == false ? " ·\u{00A0}you did not say that you own it" : "")")
            }
        }
    }

    private var finished: some View {
        DetailBox(title: "Finished calls") {
            ForEach(store.finishedCalls.prefix(12)) { call in
                CallRow(name: call.name, up: call.up, change: call.change ?? 0, result: call.result,
                        detail: "\(call.conviction.label) ·\u{00A0}\(call.days) days\(call.followers == 0 ? "" : " ·\u{00A0}\(call.followers > 0 ? "+" : "−")\(abs(call.followers)) followers")")
            }
        }
    }

    private var channels: some View {
        DetailBox(title: "Other channels") {
            Text("Some know the market, and some only talk. Watch the records, then follow them or bet against them.")
                .font(.caption).foregroundStyle(Theme.muted)
            let s = store.marketCalls
            ForEach(Balance.channelNames.indices, id: \.self) { i in
                let hits = s.channelHits[i], misses = s.channelMisses[i]
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(Balance.channelNames[i]).font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(hits + misses == 0 ? "No record yet" : "\(hits) right ·\u{00A0}\(misses) wrong").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                    ForEach(s.channelCalls.filter { $0.channel == i && $0.result == nil }.suffix(3).reversed()) { call in
                        Button { draft = CallDraft(target: call.target, up: call.up) } label: {
                            CallRow(name: call.name, up: call.up, change: call.target.price() / max(call.startPrice, 0.01) - 1,
                                    detail: "\(call.day == store.day ? "Today" : "\(dayCount(store.day - call.day)) ago") ·\u{00A0}\(dayCount(call.endDay - store.day)) left")
                        }
                        .buttonStyle(RowPressStyle())
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}

/// The topic of the day: the 28-day shape, and one opinion for each side.
private struct MorningTalkBox: View {
    @Environment(GameStore.self) private var store
    let talk: MorningTalk
    let call: (Bool) -> Void

    var body: some View {
        DetailBox(title: "Morning talk") {
            CallTargetHeader(target: talk.target, name: talk.name)
            opinion(talk.bull, up: true)
            opinion(talk.bear, up: false)
            if store.calledMorningTalk {
                Text("You have an open call on this.").font(.caption).foregroundStyle(Theme.cyan)
            } else {
                HStack(spacing: 10) {
                    side("It goes up", icon: "arrow.up.right", color: Theme.green, up: true)
                    side("It goes down", icon: "arrow.down.right", color: Theme.orange, up: false)
                }
                .disabled(store.callBlock(talk.target) != nil)
            }
        }
    }

    private func opinion(_ text: String, up: Bool) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: up ? "arrow.up.right.circle.fill" : "arrow.down.right.circle.fill").foregroundStyle(up ? Theme.green : Theme.orange)
            Text("“\(text)”").font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func side(_ title: String, icon: String, color: Color, up: Bool) -> some View {
        Button {
            Haptics.press()
            call(up)
        } label: {
            Label(title, systemImage: icon).frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedTap)
        .tint(color)
    }
}

/// The picture, the name, the price, and the last 28 days of a target.
private struct CallTargetHeader: View {
    let target: CallTarget
    let name: String
    @State private var values: [Double] = []

    var body: some View {
        HStack(spacing: 12) {
            ProductImage(url: target.image, setName: name).frame(width: 52, height: 72)
            VStack(alignment: .leading, spacing: 4) {
                Text(name).font(.headline).lineLimit(2)
                Text(target.kindText).font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
                Text("~\(money(target.seen))").font(.subheadline.monospacedDigit())
            }
            Spacer(minLength: 0)
            if let first = values.first, let last = values.last, first > 0 {
                let change = last / first - 1
                VStack(alignment: .trailing, spacing: 4) {
                    Sparkline(values: values, color: change >= 0 ? Theme.green : Theme.orange).frame(width: 84, height: 34)
                    Text("\(marketPercent(change)) in 28 days").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                }
            }
        }
        .task(id: target) { values = target.history() }
    }
}

private struct CallRow: View {
    let name: String
    let up: Bool
    let change: Double
    var result: CallResult?
    let detail: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: up ? "arrow.up.right" : "arrow.down.right").foregroundStyle(up ? Theme.green : Theme.orange).frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.subheadline).foregroundStyle(Theme.text).lineLimit(1)
                Text(detail).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 4)
            if let result {
                Tag(text: result == .hit ? "RIGHT" : result == .miss ? "WRONG" : "EVEN", color: result == .hit ? Theme.green : result == .miss ? Theme.orange : Theme.muted)
            }
            // The color shows if the call wins now, not if the price is up.
            Text(marketPercent(change)).font(.subheadline.monospacedDigit().weight(.semibold))
                .foregroundStyle(abs(change) < Balance.callMove ? Theme.muted : (change > 0) == up ? Theme.green : Theme.orange)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

struct CallDraft: Identifiable, Hashable {
    let id = UUID()
    let target: CallTarget
    var up = true
}

/// The terms of a call, then the post.
struct MakeCallSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let draft: CallDraft
    /// Runs after Done. The search sheet closes with it.
    var onDone: () -> Void = {}
    @State private var up: Bool
    @State private var days = 28
    @State private var conviction = CallConviction.confident
    @State private var video = false
    @State private var disclose = true
    @State private var result: SocialPost?

    init(draft: CallDraft, onDone: @escaping () -> Void = {}) {
        self.draft = draft
        self.onDone = onDone
        _up = State(initialValue: draft.up)
    }

    var body: some View {
        let owned = store.ownedItems(draft.target).count
        let block = result == nil ? store.callBlock(draft.target) : nil
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    DetailBox(title: result == nil ? "Your call" : "Posted") {
                        CallTargetHeader(target: draft.target, name: store.callName(draft.target))
                        if let result { PostedResult(post: result) }
                    }
                    if result == nil {
                        DetailBox(title: "The call") {
                            Picker("Direction", selection: $up) {
                                Text("Goes up").tag(true)
                                Text("Goes down").tag(false)
                            }
                            .pickerStyle(.segmented)
                            Picker("Days", selection: $days) { ForEach(Balance.callDays, id: \.self) { Text("\($0) days").tag($0) } }
                                .pickerStyle(.segmented)
                            Picker("Conviction", selection: $conviction) { ForEach(CallConviction.allCases, id: \.self) { Text($0.label).tag($0) } }
                                .pickerStyle(.segmented)
                            Text(conviction == .allIn ? "A right call brings twice the followers. A wrong one costs twice the trust."
                                 : conviction == .watching ? "Half the gain, and half the loss." : "The normal gain and loss.")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                        DetailBox(title: "The post") {
                            Picker("Format", selection: $video) {
                                Text("Quick post").tag(false)
                                Text("Video").tag(true)
                            }
                            .pickerStyle(.segmented)
                            Text(video ? "\(formatHours(store.editHours(long: false))) of editing at home. It reaches \(Int((Balance.callVideoReach - 1) * 100))% more people." : "Free.")
                                .font(.caption).foregroundStyle(Theme.muted)
                            if owned > 0 {
                                Toggle("Say that you own \(owned == 1 ? "it" : "\(owned) of them")", isOn: $disclose)
                                if !disclose {
                                    Text("A post with no disclosure reaches \(Int((Balance.callUndisclosedReach - 1) * 100))% more people. If you call it up and sell in the next \(Balance.callDumpDays) days, someone can find out.")
                                        .font(.caption).foregroundStyle(Theme.orange)
                                }
                            }
                        }
                        if store.followerTier >= 1 {
                            Text("You have an audience, so your call moves the price a little. That move does not count for the result.")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                        if let block { Text(block).font(.caption).foregroundStyle(Theme.orange) }
                        Button {
                            Haptics.press()
                            result = store.makeCall(draft.target, up: up, days: days, conviction: conviction, video: video, disclose: disclose)
                        } label: {
                            Text("Post the call").frame(maxWidth: .infinity)
                        }
                        .primaryButton()
                        .controlSize(.large)
                        .disabled(block != nil || (video && store.burnedOut))
                    }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Market call")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: result == nil ? .cancellationAction : .confirmationAction) {
                    Button(result == nil ? "Cancel" : "Done") {
                        dismiss()
                        if result != nil { onDone() }
                    }
                }
            }
        }
    }
}

/// Finds a sealed product, a set, or a card of a set to call.
struct CallSearchSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var sealed = true
    @State private var set: SetInfo?
    @State private var draft: CallDraft?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Kind", selection: $sealed) {
                        Text("Sealed").tag(true)
                        Text("Sets and cards").tag(false)
                    }
                    .pickerStyle(.segmented)
                }
                .listRowBackground(Color.clear)
                if sealed { products } else if let set { cards(set) } else { sets }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: sealed ? "Product" : set == nil ? "Set" : "Card")
            .navigationTitle("Find something to call")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onChange(of: sealed) { search = "" }
            .sheet(item: $draft) { MakeCallSheet(draft: $0) { dismiss() } }
        }
    }

    private func matches(_ text: String) -> Bool {
        search.split(separator: " ").allSatisfy { text.localizedCaseInsensitiveContains($0) }
    }

    /// With no search, the products that the player owns come first in the list by themselves.
    @ViewBuilder private var products: some View {
        let own = Set(store.data.sealed.compactMap(\.productID))
        let all = SetLibrary.catalog.filter { $0.baseMarket >= Balance.callMinPrice && (search.isEmpty ? own.contains($0.id) : matches($0.name)) }
        Section(search.isEmpty ? "You own" : "Products") {
            if all.isEmpty { Text(search.isEmpty ? "Search for any sealed product." : "Nothing found.").foregroundStyle(Theme.muted) }
            ForEach(all.prefix(40)) { p in row(p.name, price: Quotes.price(of: p), target: .sealed(p.id)) }
        }
        .listRowBackground(Theme.surface)
    }

    @ViewBuilder private var sets: some View {
        Section("Sets") {
            ForEach(SetLibrary.index.reversed().filter { search.isEmpty || matches($0.name) }, id: \.slug) { info in
                Button {
                    set = info
                    search = ""
                } label: {
                    HStack {
                        Text(info.name).foregroundStyle(Theme.text)
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                    }
                }
            }
        }
        .listRowBackground(Theme.surface)
    }

    @ViewBuilder private func cards(_ info: SetInfo) -> some View {
        Section {
            Button("All sets") { set = nil; search = "" }
            row("\(info.name), the top cards as a group", price: CallTarget.set(info.slug).seen, target: .set(info.slug))
        }
        .listRowBackground(Theme.surface)
        Section("Cards of \(money(Balance.callMinPrice)) or more") {
            let prints = SetLibrary.set(info.slug).prints.filter { ($0.baseMarket ?? 0) >= Balance.callMinPrice && matches($0.name) }
                .sorted(byKey: { Quotes.price(of: $0) }, by: >)
            ForEach(Array(prints.prefix(60).enumerated()), id: \.offset) { _, p in
                row("\(p.name) ·\u{00A0}\(p.rarityCode) \(p.variantShort)", price: Quotes.price(of: p), target: .card(p, info.slug))
            }
        }
        .listRowBackground(Theme.surface)
    }

    private func row(_ name: String, price: Double, target: CallTarget) -> some View {
        Button { draft = CallDraft(target: target) } label: {
            HStack {
                Text(name).foregroundStyle(Theme.text).lineLimit(2)
                Spacer()
                Text("~\(money(price))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
        }
    }
}
