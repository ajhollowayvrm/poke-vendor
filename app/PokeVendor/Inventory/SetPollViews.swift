import SwiftUI

// The set poll screens (docs/66-inventory-by-place.md, Part 7).

/// The row in the Store place that opens the poll: the last result or the live count, and the open asks.
struct SetPollRow: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let polls = store.storePolls
        let summary: String = {
            guard let poll = polls.poll else { return "Ask customers which set to stock next" }
            if store.pollRunning { return store.pollRunningLine(poll) }
            guard let top = poll.ranked.first else { return "The last poll got no votes" }
            return "Last poll: \(SetLibrary.set(top.slug).name) won · \(poll.total) votes"
        }()
        ZoomLink(to: .setPoll) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("SET POLL").font(.caption.weight(.semibold)).tracking(1.2).foregroundStyle(Theme.muted)
                    Text(summary).font(.subheadline).foregroundStyle(Theme.text)
                    // Each ask with its days left, so the Buying tab shows what the customers want.
                    ForEach(polls.asks.prefix(Balance.askMax)) { ask in
                        let left = max(0, ask.deadline - store.day)
                        Text("Ask: \(SetLibrary.product(ask.productID)?.name ?? "A product") · \(left) day\(left == 1 ? "" : "s") left")
                            .font(.caption).foregroundStyle(Theme.orange)
                    }
                }
                Spacer()
                if !polls.asks.isEmpty {
                    Text("\(polls.asks.count) ASK\(polls.asks.count == 1 ? "" : "S")")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Theme.orange.opacity(0.2))
                        .foregroundStyle(Theme.orange)
                        .clipShape(Capsule())
                }
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
            }
            .padding(12)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .background(Theme.surface)
        .framed()
    }
}

/// The Set poll screen: the votes of each set, what the player has of it, the counter asks, and a new poll.
struct SetPollView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @State private var setup = false
    @State private var move: MoveRequest?
    @State private var split: CaseSplitRequest?

    var body: some View {
        let polls = store.storePolls
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Customers vote at the counter for the set they want to see next. One vote each.")
                    .font(.subheadline).foregroundStyle(Theme.muted)
                DetailBox(title: "Set poll") {
                    VStack(alignment: .leading, spacing: 10) {
                        if let poll = polls.poll {
                            Text(store.pollRunning ? "Poll is out · ends on day \(poll.endDay) · \(poll.total) votes so far"
                                                   : "Ended on day \(poll.endDay) · \(poll.total) votes")
                                .font(.subheadline.monospacedDigit()).foregroundStyle(Theme.text)
                            let ranked = poll.ranked
                            let top = max(1, ranked.first?.votes ?? 1)
                            // One scan of the sealed items for every row.
                            let statuses = store.pollStatuses(ranked.map(\.slug))
                            let topTwo = Set(ranked.prefix(2).map(\.slug))
                            if ranked.isEmpty { Text("No votes yet.").font(.subheadline).foregroundStyle(Theme.muted) }
                            ForEach(Array(ranked.enumerated()), id: \.element.slug) { k, row in
                                let status = statuses[row.slug] ?? ("", false, false)
                                // Orange only where it calls for action: a top-2 set that is not out.
                                let urgent = topTwo.contains(row.slug) && !status.onFloor
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(SetLibrary.set(row.slug).name).font(.subheadline.weight(k == 0 ? .semibold : .regular))
                                        if k == 0 { Text(store.pollRunning ? "LEADING" : "WON").font(.caption2.weight(.bold)).foregroundStyle(Theme.cyan) }
                                        if !poll.sets.contains(row.slug) { Text("WRITE-IN").font(.caption2.weight(.bold)).foregroundStyle(Theme.muted) }
                                        Spacer()
                                        Text("\(row.votes) · \(poll.total > 0 ? row.votes * 100 / poll.total : 0)%").font(.subheadline.monospacedDigit())
                                    }
                                    GeometryReader { g in
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(Theme.line)
                                            Capsule().fill(Theme.cyan).frame(width: g.size.width * CGFloat(row.votes) / CGFloat(top))
                                        }
                                    }
                                    .frame(height: 6)
                                    Text(status.text).font(.caption)
                                        .foregroundStyle(status.onFloor ? Theme.green : urgent ? Theme.orange : Theme.muted)
                                }
                                .accessibilityElement(children: .combine)
                            }
                        } else {
                            Text("No poll yet.").font(.subheadline).foregroundStyle(Theme.muted)
                        }
                        // While a poll runs, the line above says when it ends. The button shows only when no poll runs.
                        if !store.pollRunning {
                            Button { setup = true } label: {
                                Text("Put out a new poll · \(Balance.pollDays) days").frame(maxWidth: .infinity)
                            }
                            .primaryButton()
                        }
                        Text("A set from the top 2 on the floor within \(Balance.pollRewardDays) days after the poll gives a little loyalty.")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                }
                if !polls.asks.isEmpty {
                    DetailBox(title: "Asked at the counter") {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(polls.asks) { ask in askRow(ask) }
                            Text("A customer waits \(Balance.askDays) days. An ask that nobody fills costs a little loyalty.")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Set poll")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $setup) { PollSetupSheet() }
        .sheet(item: $move) { MoveSheet(request: $0) }
        .sheet(item: $split) { CaseSplitSheet(caseID: $0.id) }
        .walkerMarker("route:setPoll")
    }

    @ViewBuilder private func askRow(_ ask: ProductAsk) -> some View {
        let name = SetLibrary.product(ask.productID)?.name ?? "A product"
        let stock = store.askStock(ask)
        let box = store.askCase(ask)
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.subheadline.weight(.semibold))
                Text(askNote(ask, stock: stock, box: box)).font(.caption).foregroundStyle(Theme.muted)
            }
            Spacer()
            if let stock, store.moveSource(stock.id) != nil, store.placement(of: stock).place != .store || store.placement(of: stock).area == .backRoom {
                Button("Move") { move = MoveRequest(ids: [stock.id], startCount: 1) }.buttonStyle(PillStyle())
            } else if stock == nil, let box, store.canSplitCase(box) {
                Button("Open") { split = CaseSplitRequest(id: box.id) }.buttonStyle(PillStyle())
            } else if stock == nil, let box, store.moveSource(box.id) != nil {
                Button("Move") { move = MoveRequest(ids: [box.id], startCount: 1) }.buttonStyle(PillStyle())
            } else if stock == nil {
                Button("Order") { nav.zoom(to: .buy) }.buttonStyle(PillStyle())
            }
        }
    }

    private func askNote(_ ask: ProductAsk, stock: SealedItem?, box: SealedItem?) -> String {
        let left = max(0, ask.deadline - store.day)
        let wait = "\(left) day\(left == 1 ? "" : "s") left"
        if let stock {
            let at = store.placement(of: stock)
            if at.place == .store, at.area != .backRoom { return "On the floor. The customer comes back for it · \(wait)" }
            return "You have one: \(at.word.lowercased()) · \(wait)"
        }
        if let box { return "You have a case: \(store.placement(of: box).word.lowercased()) · \(wait)" }
        return "You have none · \(wait)"
    }
}

/// Put out a poll: up to 6 sets, the write-in switch, and the card that customers see.
struct PollSetupSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var picked: [String] = []
    @State private var writeIn = true
    @State private var started = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("SETS ON THE POLL · \(picked.count) OF \(Balance.pollMaxSets)")
                        .font(.caption.weight(.semibold)).tracking(1.2).foregroundStyle(Theme.muted)
                    FlowRows(spacing: 6) {
                        ForEach(store.pollCandidates.prefix(14), id: \.self) { slug in
                            let on = picked.contains(slug)
                            let full = !on && picked.count >= Balance.pollMaxSets
                            Button {
                                if on { picked.removeAll { $0 == slug } } else if picked.count < Balance.pollMaxSets { picked.append(slug) }
                                Haptics.select()
                            } label: {
                                Label(SetLibrary.set(slug).name, systemImage: on ? "checkmark" : "plus")
                                    .font(.footnote)
                                    .labelStyle(.titleAndIcon)
                                    .padding(.horizontal, 10)
                                    .frame(minHeight: 44)
                                    .background(on ? Theme.cyan.opacity(0.18) : .clear)
                                    .overlay(Capsule().stroke(on ? Theme.cyan : Theme.line, lineWidth: on ? 1.5 : 1))
                                    .clipShape(Capsule())
                                    .foregroundStyle(on ? Theme.text : Theme.muted)
                                    .opacity(full ? 0.4 : 1)
                            }
                            .buttonStyle(.plain)
                            .disabled(full)
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                    if picked.count >= Balance.pollMaxSets {
                        Text("The card holds \(Balance.pollMaxSets) sets. Take one off to add another.").font(.caption).foregroundStyle(Theme.muted)
                    }
                    Toggle("Customers can write in a set", isOn: $writeIn).font(.subheadline)
                    Text("A customer can add a set that is not on the card.").font(.caption).foregroundStyle(Theme.muted)
                    Text("AT THE COUNTER").font(.caption.weight(.semibold)).tracking(1.2).foregroundStyle(Theme.muted)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Which set should we stock next?").font(.headline)
                        ForEach(picked, id: \.self) { slug in Text("○  \(SetLibrary.set(slug).name)").font(.subheadline) }
                        if writeIn { Text("○  Other: ________").font(.subheadline) }
                    }
                    .foregroundStyle(Color(red: 0.11, green: 0.11, blue: 0.10))
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(red: 0.96, green: 0.94, blue: 0.89))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    Text("The poll runs \(Balance.pollDays) days. Each customer votes once.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) {
                Button {
                    store.startPoll(sets: picked, writeIn: writeIn)
                    Haptics.tap(.medium)
                    dismiss()
                } label: { Text("Put out the poll").frame(maxWidth: .infinity) }
                .primaryButton()
                .controlSize(.large)
                .disabled(picked.isEmpty || store.pollRunning)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Theme.background)
            }
            .navigationTitle("Put out a poll")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onAppear {
                guard !started else { return }
                started = true
                picked = store.defaultPollSets
            }
        }
        .presentationDetents([.large])
        .walkerMarker("sheet:pollSetup")
    }
}
