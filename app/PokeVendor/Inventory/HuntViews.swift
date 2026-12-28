import SwiftUI

// The hunt list, the Add button of one card, and the offer after a buy (docs/60-master-set-challenges.md, Hunting). Each
// fill here runs `applyFill`, so it is the same fill as a rip, with the same review.

/// The empty slots of one binder, or of every started binder when `ref` is nil.
struct HuntListView: View {
    @Environment(GameStore.self) private var store
    let ref: BinderRef?
    @State private var byBinder = false
    @State private var fill: BinderFill?

    private struct Held: Identifiable {
        let slot: HuntSlot
        let copy: HeldCopy
        var id: String { slot.id }
    }

    var body: some View {
        let hunt = store.masterHunt
        let held = hunt.held.filter { ref == nil || $0.slot.ref == ref }.map { Held(slot: $0.slot, copy: $0.copy) }
        let missing = hunt.missing.filter { ref == nil || $0.ref == ref }.sorted { $0.market != $1.market ? $0.market > $1.market : $0.key < $1.key }
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                Text("\(missing.count) to go ·\u{00A0}~\(money(missing.reduce(0) { $0 + $1.market })) at market")
                    .font(.title3.monospacedDigit().weight(.semibold))
                if held.isEmpty && missing.isEmpty {
                    Text(ref == nil ? "No started binder has an empty slot. Start a master set to hunt for cards."
                         : "Every slot of this binder is filled.")
                        .font(.subheadline).foregroundStyle(Theme.muted)
                }
                if !held.isEmpty {
                    TitledGroup(title: "In inventory", count: held.count, list: "hunt") {
                        ForEach(held) { one in heldRow(one) }
                    }
                }
                if ref == nil && !missing.isEmpty {
                    Picker("Sort", selection: $byBinder) {
                        Text("By price").tag(false)
                        Text("By binder").tag(true)
                    }
                    .adaptiveSegmented()
                }
                if byBinder && ref == nil {
                    ForEach(binders(missing), id: \.0) { name, slots in
                        TitledGroup(title: name, count: slots.count, list: "hunt") {
                            ForEach(slots) { row($0) }
                        }
                    }
                } else {
                    // A product promo is in no set, so it has its own group.
                    SetSections(items: missing.filter { !$0.slug.isEmpty }, list: "hunt.sets", slug: \.slug) { row($0) }
                    let promos = missing.filter(\.slug.isEmpty)
                    if !promos.isEmpty {
                        TitledGroup(title: "Promos", count: promos.count, list: "hunt") { ForEach(promos) { row($0) } }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(ref == nil ? "Hunt list" : "Missing")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $fill) { done in
            ScrollView { MasterFillReview(fills: [done]).padding(16) }
                .background(Theme.background.ignoresSafeArea())
                .presentationDetents([.medium, .large])
        }
    }

    private func binders(_ slots: [HuntSlot]) -> [(String, [HuntSlot])] {
        var order: [String] = []
        var groups: [String: [HuntSlot]] = [:]
        for slot in slots {
            if groups[slot.binder] == nil { order.append(slot.binder) }
            groups[slot.binder, default: []].append(slot)
        }
        return order.sorted().map { ($0, groups[$0] ?? []) }
    }

    private func row(_ slot: HuntSlot) -> some View {
        HStack(spacing: 10) {
            RemoteCardImage(url: slot.print.image.flatMap(URL.init(string:)), name: "")
                .frame(width: 32, height: 45)
                .clipShape(RoundedRectangle(cornerRadius: 2))
            VStack(alignment: .leading, spacing: 1) {
                Text(slot.print.name).font(.subheadline).lineLimit(1)
                Text("\(slot.print.num) ·\u{00A0}\(slot.print.shownVariant)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                if ref == nil { Text(slot.binder).font(.caption2).foregroundStyle(MasterHitStyle.color).lineLimit(1) }
            }
            Spacer(minLength: 4)
            Text(money(slot.market)).font(.subheadline.monospaced())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func heldRow(_ one: Held) -> some View {
        VStack(spacing: 0) {
            row(one.slot)
            if store.canFill(one.slot, with: one.copy) {
                Button {
                    fill = store.fill(one.slot, with: one.copy)
                } label: {
                    Label("Add to \(one.slot.binder)", systemImage: MasterHitStyle.icon).frame(maxWidth: .infinity)
                }
                .buttonStyle(PillStyle(prominent: true))
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
            } else {
                Text("The copy is not free: on the way, listed, at a grader, kept, or in a case.")
                    .font(.caption).foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
            }
        }
    }
}

/// "Missing list" on a binder's screen.
struct BinderMissingRow: View {
    @Environment(GameStore.self) private var store
    let ref: BinderRef

    var body: some View {
        let hunt = store.masterHunt
        let missing = hunt.missing.filter { $0.ref == ref }
        let held = hunt.held.filter { $0.slot.ref == ref }.count
        if !missing.isEmpty || held > 0 {
            ZoomLink(to: .huntList(ref)) {
                ChevronRow(icon: "scope", title: "Missing list",
                           detail: "\(missing.count) to go · ~\(money(missing.reduce(0) { $0 + $1.market })) at market" + (held == 0 ? "" : " · \(held) in inventory"))
                    .padding(12)
                    .background(Theme.surface)
                    .framed()
            }
            .buttonStyle(.plain)
        }
    }
}

/// "Add to <master set>" on the detail of a free card that fills an empty slot.
struct CardFillButton: View {
    @Environment(GameStore.self) private var store
    let id: UUID
    @State private var fill: BinderFill?

    var body: some View {
        if let fill {
            MasterFillReview(fills: [fill])
        } else if let slot = store.fillOffer(id) {
            VStack(spacing: 6) {
                MasterHitBadge(slot: slot).frame(maxWidth: .infinity, alignment: .leading)
                Button {
                    fill = store.fill(slot, with: .card(id))
                } label: {
                    Label("Add to \(slot.binder)", systemImage: MasterHitStyle.icon).frame(maxWidth: .infinity)
                }
                .primaryButton()
                .controlSize(.large)
            }
        }
    }
}

/// After a buy: "Put in <binder>" for each bought card that fills an empty slot. Skip keeps the card in Inventory.
private struct BinderOfferModifier: ViewModifier {
    @Environment(GameStore.self) private var store
    let active: Bool
    @State private var fills: [BinderFill] = []

    func body(content: Content) -> some View {
        let offers = active && store.receipts.isEmpty ? store.readyBinderOffers : []
        let shows = active && (!offers.isEmpty || !fills.isEmpty)
        content.overlay {
            if shows {
                ZStack {
                    Color.black.opacity(0.65).ignoresSafeArea()
                    panel(offers)
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: shows)
    }

    private func panel(_ offers: [(card: OwnedCard, slot: HuntSlot)]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(offers.isEmpty ? "In the binder" : "Master set hit").font(.title3.bold())
            ScrollView {
                VStack(spacing: 12) {
                    // One binder for each master set, however many cards went in.
                    ForEach(fills.map(\.ref).reduce(into: [BinderRef]()) { if !$0.contains($1) { $0.append($1) } }, id: \.self) { ref in
                        MasterFillReview(fills: fills.filter { $0.ref == ref })
                    }
                    ForEach(offers, id: \.card.id) { offer in
                        HStack(alignment: .top, spacing: 10) {
                            RemoteCardImage(url: offer.card.print.image.flatMap(URL.init(string:)), name: "")
                                .frame(width: 44, height: 61)
                                .clipShape(RoundedRectangle(cornerRadius: 3))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(offer.card.print.name).font(.subheadline.weight(.semibold))
                                MasterHitBadge(slot: offer.slot)
                                Button("Put in \(offer.slot.binder)") {
                                    if let fill = store.fill(offer.slot, with: .card(offer.card.id)) { fills.append(fill) }
                                    store.dropBinderOffers([offer.card.id])
                                }
                                .buttonStyle(PillStyle(prominent: true))
                            }
                            Spacer(minLength: 0)
                        }
                    }
                }
            }
            .frame(maxHeight: 560)
            .fixedSize(horizontal: false, vertical: true)
            Button {
                store.dropBinderOffers(Set(offers.map(\.card.id)))
                fills = []
            } label: {
                Text(offers.isEmpty ? "Done" : "Skip").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedTap)
            .controlSize(.large)
        }
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14))
        .padding(20)
    }
}

extension View {
    /// Offers the binder after a buy. `active` is false while something else covers this view.
    func binderOffers(active: Bool = true) -> some View { modifier(BinderOfferModifier(active: active)) }
}
