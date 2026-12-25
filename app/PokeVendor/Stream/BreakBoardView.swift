import SwiftUI

// The join side of breaks (docs/85-breaks.md, The board): the board, one break to buy into, and the results card.

/// What the player's slots pulled, against what they cost. A purchase is judged against its price.
struct BreakResultCard: View {
    @Environment(GameStore.self) private var store
    let joined: JoinedBreak

    private func open(_ card: RipCard) -> HuntSlot? {
        card.print.flatMap { store.masterHunt.openSlot($0, slug: SetLibrary.cardSlug(joined.board.setSlug)) }
    }

    var body: some View {
        let value = joined.value ?? 0
        let difference = value - joined.cost
        let hits = joined.cards.filter { $0.card.isHit }.sorted(byKey: \.card.market, by: >)
        let bulk = joined.cards.filter { !$0.card.isHit }
        DetailBox(title: "Break results ·\u{00A0}\(joined.board.hostName)") {
            Text(joined.board.productName).font(.subheadline.weight(.medium))
            Text("Your slots: \(joined.board.slots.filter(\.mine).map(\.label).joined(separator: ", "))")
                .font(.caption).foregroundStyle(Theme.muted)
            let needed = Set(joined.cards.compactMap { open($0.card)?.id }).count
            if needed > 0 {
                Label("Master set hits: \(needed)", systemImage: MasterHitStyle.icon)
                    .font(.caption.weight(.bold)).foregroundStyle(MasterHitStyle.color)
            }
            ForEach(hits.prefix(8)) { c in
                HStack(spacing: 8) {
                    CardView(card: c.card, faceUp: true, shine: false).frame(width: 34, height: 47)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(c.card.name).font(.caption).lineLimit(1)
                        Text(c.card.subtitle).font(.caption2).foregroundStyle(Theme.muted).lineLimit(1)
                        // The cards that land in Inventory fill a slot or wait for one, so this reads the empty slots.
                        if let slot = open(c.card) { MasterHitBadge(slot: slot) }
                    }
                    Spacer()
                    Text(money(c.card.market)).font(.caption.monospaced())
                }
            }
            if hits.count > 8 { Text("and \(hits.count - 8) more hits").font(.caption).foregroundStyle(Theme.muted) }
            if hits.isEmpty { Text("No hit in your slots.").font(.caption).foregroundStyle(Theme.orange) }
            if !bulk.isEmpty {
                Text("\(bulk.count) bulk card\(bulk.count == 1 ? "" : "s"), \(money(bulk.reduce(0) { $0 + $1.card.market }))")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            Text("Cards \(money(value)) vs slots \(money(joined.cost)) (\(signedMoney(difference)))")
                .font(.subheadline.monospacedDigit().weight(.semibold))
                .foregroundStyle(difference >= 0 ? Theme.green : Theme.orange)
            if let name = joined.missedName, let top = joined.missedValue, let slot = joined.missedSlot, top > value {
                Text("The top card of the rip, \(name) (\(money(top))), went to \(slot).")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            if joined.surfaced {
                Text("Word is out: this product was resealed.").font(.caption).foregroundStyle(.red)
            }
            if !joined.seen {
                Button("Done") { store.closeBreakResult(joined.id) }.buttonStyle(PillStyle())
            }
        }
    }
}

struct BreakBoardView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(store.breakResults.filter { !$0.seen }) { BreakResultCard(joined: $0) }
                if !store.waitingBreaks.isEmpty {
                    DetailBox(title: "Your slots") {
                        ForEach(store.waitingBreaks) { joined in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(joined.board.hostName) ·\u{00A0}\(joined.board.productName)").font(.caption).lineLimit(2)
                                    Text(joined.arrivesDay.map { "Ripped. Your cards arrive on day \($0 + 1)." } ?? "Rips on day \(joined.board.day + 1).")
                                        .font(.caption2).foregroundStyle(Theme.muted)
                                }
                                Spacer()
                                Text(money(joined.cost)).font(.caption.monospaced())
                            }
                        }
                    }
                }
                ForEach(store.data.breaks.board) { posted in
                    ZoomLink(to: .boardBreak(posted.id)) { row(posted) }
                        .buttonStyle(RowPressStyle())
                }
                if store.data.breaks.board.isEmpty {
                    Text("No breaks on the board today.").font(.caption).foregroundStyle(Theme.muted)
                }
                ForEach(store.breakResults.filter(\.seen).prefix(3)) { BreakResultCard(joined: $0) }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Break board")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { store.refreshBreakBoard() }
    }

    private func row(_ posted: BoardBreak) -> some View {
        let open = posted.slots.filter { !$0.taken }
        let ratios = open.map(\.ratio)
        return DetailBox(title: "\(posted.hostName)\(posted.influencer ? " ·\u{00A0}creator" : "")") {
            HStack(alignment: .top) {
                ProductImage(url: SetLibrary.product(posted.productID)?.image, setName: posted.productName).frame(width: 48, height: 48)
                VStack(alignment: .leading, spacing: 3) {
                    Text(posted.productName).font(.subheadline.weight(.medium)).multilineTextAlignment(.leading)
                    Text("\(posted.scheme.label) ·\u{00A0}\(posted.openSlots) of \(posted.slots.count) left ·\u{00A0}day \(posted.day + 1)")
                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    if let low = ratios.min(), let high = ratios.max() {
                        Text("Market \(money(posted.market)) ·\u{00A0}slots \(Int((low * 100).rounded()))–\(Int((high * 100).rounded()))% of fair")
                            .font(.caption.monospacedDigit()).foregroundStyle(low <= 1 ? Theme.green : Theme.muted)
                    }
                    if posted.slots.contains(where: \.mine) { Tag(text: "YOU HAVE SLOTS", color: Theme.cyan) }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
            }
        }
    }
}

struct BoardBreakView: View {
    @Environment(GameStore.self) private var store
    let id: UUID
    @State private var picked: Set<Int> = []
    @State private var count = 1
    @State private var message: String?

    var body: some View {
        let posted = store.data.breaks.board.first { $0.id == id }
        ScrollView {
            VStack(spacing: 12) {
                if let posted {
                    DetailBox(title: posted.hostName) {
                        Text(posted.productName).font(.subheadline.weight(.medium))
                        HStack(spacing: 0) {
                            StatCell(label: "Market", value: money(posted.market))
                            StatCell(label: "Slots", value: "\(posted.slots.count)")
                            StatCell(label: "Left", value: "\(posted.openSlots)")
                            StatCell(label: "Rips", value: "Day \(posted.day + 1)")
                        }
                    }
                    reputation(posted)
                    if let message { Banner(text: message, color: Theme.orange) }
                    if posted.scheme == .pack { packs(posted) } else { types(posted) }
                    Text("The rip happens at its time, with or without you. Your cards ship and arrive 1 or 2 days later.")
                        .font(.caption).foregroundStyle(Theme.muted)
                } else {
                    Text("That break is over.").foregroundStyle(Theme.muted)
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("\(posted?.scheme.label ?? "Break")")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func reputation(_ posted: BoardBreak) -> some View {
        let notes = store.data.breaks.hostNotes[posted.hostID] ?? []
        return DetailBox(title: "Reputation") {
            if let person = Influencer.id(posted.hostID) {
                Text("\(person.archetype.label) ·\u{00A0}\(person.calloutStyle.label)").font(.caption).foregroundStyle(Theme.muted)
                let open = store.data.callouts.open.filter { $0.target == .influencer(person.id) }
                if !open.isEmpty { Text("In a callout now.").font(.caption).foregroundStyle(Theme.orange) }
            } else if let seller = BreakSeller.all.first(where: { $0.id == posted.hostID }) {
                Text(seller.line).font(.caption).foregroundStyle(Theme.muted)
            }
            if notes.isEmpty { Text("No past breaks seen yet.").font(.caption).foregroundStyle(Theme.muted) }
            ForEach(notes, id: \.self) { note in
                Text("Day \(note.day + 1): \(note.text)").font(.caption).foregroundStyle(note.bad ? Theme.orange : Theme.text)
            }
        }
    }

    private func packs(_ posted: BoardBreak) -> some View {
        let open = posted.slots.indices.filter { !posted.slots[$0].taken }
        let take = Array(open.prefix(min(count, open.count)))
        let total = take.reduce(0) { $0 + posted.slots[$1].price }
        let mine = posted.slots.filter(\.mine)
        return DetailBox(title: "Pack slots") {
            if let first = open.first {
                let slot = posted.slots[first]
                Text("Fair share: \(money(posted.market)) ÷ \(posted.slots.count) packs = \(money(slot.fair)) a pack.")
                    .font(.caption).foregroundStyle(Theme.muted)
                // Each slot has its own price: show the next ones that the player would take.
                ForEach(take.prefix(6), id: \.self) { i in
                    HStack {
                        Text(posted.slots[i].label).font(.caption)
                        Spacer()
                        Text(money(posted.slots[i].price)).font(.caption.monospaced())
                        FairShareText(ratio: posted.slots[i].ratio)
                    }
                }
                if take.count > 6 { Text("and \(take.count - 6) more").font(.caption).foregroundStyle(Theme.muted) }
                Stepper("\(take.count) slot\(take.count == 1 ? "" : "s") ·\u{00A0}\(money(total))", value: $count, in: 1...max(1, open.count))
                    .font(.subheadline)
                buy(take, total: total)
            } else {
                Text("Every slot is taken.").font(.caption).foregroundStyle(Theme.muted)
            }
            if !mine.isEmpty { Text("You have: \(mine.map(\.label).joined(separator: ", "))").font(.caption).foregroundStyle(Theme.cyan) }
        }
    }

    private func types(_ posted: BoardBreak) -> some View {
        let take = picked.filter { posted.slots.indices.contains($0) && !posted.slots[$0].taken }.sorted()
        let total = take.reduce(0) { $0 + posted.slots[$1].price }
        return DetailBox(title: "Type slots ·\u{00A0}pick yours") {
            ForEach(posted.slots.indices, id: \.self) { i in
                let slot = posted.slots[i]
                Button {
                    if picked.contains(i) { picked.remove(i) } else { picked.insert(i) }
                    Haptics.select()
                } label: {
                    HStack {
                        Image(systemName: slot.mine ? "person.crop.circle.fill" : slot.taken ? "lock.fill"
                              : picked.contains(i) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(slot.mine || picked.contains(i) ? Theme.cyan : Theme.muted)
                        Text(slot.label).font(.subheadline).foregroundStyle(slot.taken && !slot.mine ? Theme.muted : Theme.text)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(slot.mine ? "yours" : slot.taken ? "taken" : money(slot.price)).font(.caption.monospaced()).foregroundStyle(Theme.text)
                            Text("fair \(money(slot.fair))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                        FairShareText(ratio: slot.ratio).frame(width: 90, alignment: .trailing)
                    }
                    .frame(minHeight: 40)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(slot.taken)
            }
            buy(take, total: total)
        }
    }

    private func buy(_ take: [Int], total: Double) -> some View {
        Button {
            message = store.joinBreak(id, slots: take)
            if message == nil {
                picked = []
                count = 1
                Haptics.hit()
            }
        } label: {
            Text(take.isEmpty ? "Pick a slot" : "Buy \(take.count) ·\u{00A0}\(money(total))").frame(maxWidth: .infinity)
        }
        .primaryButton()
        .controlSize(.large)
        .disabled(take.isEmpty)
    }
}
