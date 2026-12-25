import SwiftUI

// The rip of a break on its own stream (docs/85-breaks.md, Running it): pack by pack, and each card goes to the owner of
// its slot as it shows. There is no Palm it and no opening verdict: the product is the buyers'.

/// The break on the stream screen, above the chat.
struct BreakStreamPanel: View {
    @Environment(GameStore.self) private var store
    let breakID: UUID
    let onRip: () -> Void

    var body: some View {
        if let b = store.hostedBreak(breakID) {
            DetailBox(title: "Break ·\u{00A0}\(b.itemName)") {
                HStack(spacing: 0) {
                    StatCell(label: "Slots sold", value: "\(b.soldCount) / \(b.slots.count)")
                    StatCell(label: "Gross", value: money(b.grossSold), color: Theme.green)
                    StatCell(label: "Packs", value: b.state == .ripping ? "\(b.shown) / \(b.packCount)" : "\(b.packs)")
                }
                if b.state == .done {
                    Text("Every card is sorted. The orders are in the ship queue.").font(.caption)
                } else if b.state != .cancelled {
                    if b.soldCount < b.slots.count {
                        Text("Unsold slots are yours, and chat knows it.").font(.caption).foregroundStyle(Theme.muted)
                    }
                    Button(action: onRip) { Text(b.state == .ripping ? "Keep ripping" : "Rip the break").frame(maxWidth: .infinity) }
                        .primaryButton()
                        .controlSize(.large)
                }
            }
        }
    }
}

struct BreakRipView: View {
    @Environment(GameStore.self) private var store
    let session: StreamSession
    let breakID: UUID
    let onClose: () -> Void
    @State private var auto = false
    /// The break as it was on the last screen, so the board stays while the cover closes after the finish.
    @State private var last: HostedBreak?

    var body: some View {
        let b = store.hostedBreak(breakID).flatMap { $0.state == .ripping ? $0 : nil } ?? last
        ZStack {
            Theme.background.ignoresSafeArea()
            if let b {
                VStack(spacing: 0) {
                    header(b)
                    ScrollView {
                        VStack(spacing: 12) {
                            pack(b)
                            slotBoard(b)
                        }
                        .padding(16)
                    }
                    controls(b)
                }
            }
        }
        #if DEBUG
        // Screenshot aid: `-breakpacks 5` rips 5 packs at once.
        .onAppear {
            let args = ProcessInfo.processInfo.arguments
            if let i = args.firstIndex(of: "-breakpacks"), i + 1 < args.count, let n = Int(args[i + 1]) {
                for _ in 0..<n { next() }
            }
        }
        #endif
        .task(id: auto) {
            while auto, !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1.2))
                if auto, !Task.isCancelled { next() }
            }
        }
    }

    private func owner(_ b: HostedBreak, _ slot: Int) -> String {
        b.slots.indices.contains(slot) ? b.slots[slot].buyer ?? "You" : "You"
    }

    private func header(_ b: HostedBreak) -> some View {
        VStack(spacing: 4) {
            HStack {
                Circle().fill(.red).frame(width: 8, height: 8)
                Text("LIVE BREAK ·\u{00A0}\(session.viewerCount) watching").font(.caption.weight(.black)).foregroundStyle(.red)
                Spacer()
                Button("Close", action: onClose).buttonStyle(PillStyle())
            }
            Text(b.shown == 0 ? "\(b.itemName) ·\u{00A0}\(b.packCount) packs" : "Pack \(b.shown) of \(b.packCount)")
                .font(.headline)
            if b.resealed, b.shown > 0 {
                Text("This product was resealed. There are no real hits in it.").font(.caption).foregroundStyle(.red)
            }
        }
        .padding(12)
        .background(Theme.surface)
    }

    @ViewBuilder private func pack(_ b: HostedBreak) -> some View {
        if b.shown == 0 {
            ProductImage(url: SetLibrary.product(b.productID)?.image, setName: b.itemName)
                .frame(height: 220)
        } else {
            let cards = b.cards.filter { $0.pack == b.shown - 1 }
            VStack(alignment: .leading, spacing: 8) {
                if b.scheme == .pack, let slot = cards.first?.slot {
                    Text("\(b.slots[slot].label) → \(owner(b, slot))").font(.title3.weight(.semibold)).foregroundStyle(Theme.cyan)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 8) {
                    ForEach(cards) { c in
                        VStack(spacing: 2) {
                            CardView(card: c.card, faceUp: true, shine: c.card.isHit)
                                .aspectRatio(0.716, contentMode: .fit)
                                .overlay { if c.card.isHit { RoundedRectangle(cornerRadius: 5).stroke(Theme.green, lineWidth: 2) } }
                            if b.scheme == .type {
                                Text("\(b.slots[c.slot].label)").font(.caption2.weight(.semibold)).foregroundStyle(Theme.cyan).lineLimit(1)
                            }
                            Text(b.scheme == .type ? owner(b, c.slot) : money(c.card.market))
                                .font(.caption2).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.7)
                            if b.scheme == .type, c.card.isHit { Text(money(c.card.market)).font(.caption2.monospaced()).foregroundStyle(Theme.green) }
                        }
                    }
                }
            }
            .id(b.shown)
            .transition(.opacity)
        }
    }

    private func slotBoard(_ b: HostedBreak) -> some View {
        let seen = b.cards.filter { $0.pack < b.shown }
        // A pack break shows the slots that have cards. A type break shows every type.
        let filled = Set(seen.map(\.slot))
        let rows = b.slots.indices.filter { b.scheme == .type || filled.contains($0) }
        return DetailBox(title: "Slots") {
            if rows.isEmpty { Text("Each card goes to its slot as it shows.").font(.caption).foregroundStyle(Theme.muted) }
            ForEach(b.scheme == .pack ? Array(rows.reversed()) : rows, id: \.self) { i in
                let mine = seen.filter { $0.slot == i }
                let hits = mine.filter { $0.card.isHit }.count
                HStack {
                    Text(b.slots[i].label).font(.caption.weight(.semibold))
                    Text(owner(b, i)).font(.caption).foregroundStyle(b.slots[i].sold ? Theme.text : Theme.muted).lineLimit(1)
                    Spacer()
                    Text("\(mine.count) cards ·\u{00A0}\(hits) hit\(hits == 1 ? "" : "s") ·\u{00A0}\(money(mine.reduce(0) { $0 + $1.card.market }))")
                        .font(.caption.monospacedDigit()).foregroundStyle(hits > 0 ? Theme.green : Theme.muted)
                }
            }
        }
    }

    private func controls(_ b: HostedBreak) -> some View {
        HStack(spacing: 10) {
            if b.shown < b.packCount {
                Button(auto ? "Stop" : "Auto") { auto.toggle() }.buttonStyle(PillStyle())
                Button(action: next) { Text(b.shown == 0 ? "Rip pack 1" : "Next pack").frame(maxWidth: .infinity) }
                    .primaryButton()
                    .controlSize(.large)
            } else {
                Button(action: finish) { Text("Finish the break").frame(maxWidth: .infinity) }
                    .primaryButton()
                    .controlSize(.large)
            }
        }
        .padding(12)
        .background(Theme.surface)
    }

    private func next() {
        guard let b = store.hostedBreak(breakID), b.state == .ripping, b.shown < b.packCount else {
            auto = false
            return
        }
        let cards = b.cards.filter { $0.pack == b.shown }
        withAnimation(Anim.of(.easeOut(duration: 0.25))) { store.showBreakPack(breakID) }
        session.breakPack(cards, owners: b.slots.indices.map { owner(b, $0) }, minutes: store.breakRipMinutes(b) / Double(max(1, b.packCount)))
        let best = cards.map(\.card.hitTier).max() ?? .none
        if best == .big {
            Haptics.celebrate()
            auto = false
        } else if best >= .small {
            Haptics.hit()
        } else {
            Haptics.tap(.light)
        }
    }

    private func finish() {
        last = store.hostedBreak(breakID)
        store.finishBreakRip(breakID)
        onClose()
    }
}
