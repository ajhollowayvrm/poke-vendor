import SwiftUI

// The mystery packs that the player owns and did not open, as Inventory shows them: the units of the mystery shop, of
// an influencer, and of a show vendor (`PackOrder`), and the free packs of a sponsor (`SponsorPacks`). The packs that
// the player makes to sell stay in the Pack Studio.

enum HeldPack: Identifiable {
    case order(PackOrder)
    case sponsor(SponsorPacks)

    var id: UUID {
        switch self {
        case .order(let o): o.id
        case .sponsor(let p): p.id
        }
    }

    var arrivalDay: Int {
        switch self {
        case .order(let o): o.arrivalDay
        case .sponsor(let p): p.arrivalDay
        }
    }

    var count: Int {
        if case .sponsor(let p) = self { return p.left }
        return 1
    }

    var name: String {
        switch self {
        case .order(let o): o.title
        case .sponsor(let p): p.pack.name
        }
    }

    var seller: String {
        switch self {
        case .order(let o): o.sellerName
        case .sponsor(let p): Sponsor.id(p.sponsorID)?.name ?? "Sponsor"
        }
    }
}

extension GameStore {
    /// Newest first.
    var heldPacks: [HeldPack] {
        data.creator.orders.reversed().map { .order($0) } + sponsorBook.packs.filter { $0.left > 0 }.map { .sponsor($0) }
    }
}

/// The group of unopened packs in Inventory, with the screens that open one.
struct HeldPackRows: View {
    @Environment(GameStore.self) private var store
    let packs: [HeldPack]
    @State private var box: PackOrder?
    @State private var drop: PackOrder?
    @State private var reveal: MysteryReveal?

    var body: some View {
        VStack(spacing: 0) {
            if !packs.isEmpty {
                TitledGroup(title: "Mystery packs", count: packs.reduce(0) { $0 + $1.count }, list: "inventory.packs") {
                    ForEach(packs) { row($0) }
                }
                .background(Theme.surface)
                .framed()
            }
        }
        // The sheets stay on this view when the last pack leaves the list, so the view is always in Inventory.
        .sheet(item: $box) { MysteryOpenView(order: $0) }
        .sheet(item: $drop) { PackOpenView(order: $0) }
        .sheet(item: $reveal) { MysteryRevealView(reveal: $0) }
        #if DEBUG
        // Screenshot aid: `-packopen` opens the first pack.
        .task(id: packs.isEmpty) { if ProcessInfo.processInfo.arguments.contains("-packopen"), let first = packs.first { open(first) } }
        #endif
    }

    private func row(_ pack: HeldPack) -> some View {
        let days = pack.arrivalDay - store.day
        return HStack(alignment: .top, spacing: 12) {
            art(pack).frame(width: 40, height: 56)
            VStack(alignment: .leading, spacing: 3) {
                Text(pack.count > 1 ? "\(pack.name) × \(pack.count)" : pack.name).font(.subheadline.weight(.semibold))
                Text(pack.seller).font(.caption).foregroundStyle(Theme.muted)
                if case .order(let order) = pack {
                    Text(order.sponsorOfferID == nil ? "Paid \(money(order.price))" : "Sent by a sponsor")
                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                } else {
                    Text("Free").font(.caption).foregroundStyle(Theme.muted)
                }
                Text(days > 0 ? "Arrives in \(days) \(days == 1 ? "day" : "days")" : "Unopened")
                    .font(.caption).foregroundStyle(days > 0 ? Theme.muted : Theme.green)
            }
            Spacer(minLength: 0)
            if days <= 0 {
                VStack(alignment: .trailing, spacing: 6) {
                    Button("Open") { open(pack) }.buttonStyle(PillStyle(prominent: true))
                    // A bought pack posts its video from the opening screen. A sponsor pack is filmed as it opens.
                    if case .sponsor(let p) = pack, store.hasAccount {
                        Button("Open on camera") { reveal = store.openSponsorPack(p.id, onCamera: true) }.buttonStyle(PillStyle())
                    }
                }
            }
        }
        .padding(12)
    }

    @ViewBuilder private func art(_ pack: HeldPack) -> some View {
        switch pack {
        case .order(let order):
            if case .vendor(let key) = order.seller, let line = MysteryPack.line(key) {
                MysteryPackArt(pack: line)
            } else {
                Image(systemName: "shippingbox.fill").font(.title2).foregroundStyle(Theme.cyan)
            }
        case .sponsor(let p):
            MysteryPackArt(pack: p.pack)
        }
    }

    private func open(_ pack: HeldPack) {
        switch pack {
        case .sponsor(let p): reveal = store.openSponsorPack(p.id, onCamera: false)
        case .order(let order):
            switch order.seller {
            case .vendor: reveal = store.revealRepack(order)
            case .influencer: drop = order
            case .shop, .player: box = order
            }
        }
    }
}
