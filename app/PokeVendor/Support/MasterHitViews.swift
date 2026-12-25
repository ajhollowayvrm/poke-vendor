import SwiftUI

// The master set hit marks (docs/60-master-set-challenges.md, Hunting). One color and one set of words on every surface.
// The data comes from `GameStore.masterHunt` (Model/MasterHunt.swift), except in the rip.

enum MasterHitStyle {
    static let color = Color(red: 0.30, green: 0.95, blue: 0.72)
    static let icon = "books.vertical.fill"
}

/// The badge of one item: "Master set hit · <binder>" and the slot that it fills.
struct MasterHitBadge: View {
    let slot: HuntSlot

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Label("Master set hit ·\u{00A0}\(slot.binder)", systemImage: MasterHitStyle.icon)
                .font(.caption.weight(.bold))
            Text(slot.fillLine).font(.caption2.monospacedDigit())
        }
        .foregroundStyle(MasterHitStyle.color)
    }
}

/// The badge of something for sale. It shows nothing when the goods are not a hit.
struct MasterHitLine: View {
    @Environment(GameStore.self) private var store
    let goods: VendorGoods

    var body: some View {
        if let slot = store.masterHunt.mark(goods) { MasterHitBadge(slot: slot) }
    }
}

/// The count line of a place: a floor row or a lot of goods.
struct MasterCountTag: View {
    let count: Int

    var body: some View {
        if count > 0 {
            Label("Master set ·\u{00A0}\(count) needed here", systemImage: MasterHitStyle.icon)
                .font(.caption2.weight(.bold))
                .foregroundStyle(MasterHitStyle.color)
        }
    }
}

/// The banner on a pulled card that fills a slot. It is static: the card carries the motion.
struct MasterHitBanner: View {
    let binder: String

    var body: some View {
        Label("MASTER SET HIT ·\u{00A0}\(binder)", systemImage: MasterHitStyle.icon)
            .font(.system(size: 12, weight: .black, design: .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(MasterHitStyle.color, in: Capsule())
            .foregroundStyle(Color(red: 0.02, green: 0.16, blue: 0.14))
    }
}

/// "Contains 4 master set hits (~$86 of the asking price)": the share of the price by market value.
struct MasterHitSummary: View {
    @Environment(GameStore.self) private var store
    let lot: CollectionLot
    let price: Double

    var body: some View {
        let hunt = store.masterHunt
        let count = hunt.count(lot.pieces.map(\.goods))
        if count > 0 {
            let share = share(hunt)
            Label("Contains \(count) master set hit\(count == 1 ? "" : "s") (~\(money(share)) of the asking price)",
                  systemImage: MasterHitStyle.icon)
                .font(.caption.weight(.bold))
                .foregroundStyle(MasterHitStyle.color)
        }
    }

    private func share(_ hunt: MasterHunt) -> Double {
        // One piece for each slot: the dearest copy of each.
        var best: [String: Double] = [:]
        for piece in lot.pieces {
            if let slot = hunt.mark(piece.goods) { best[slot.id] = max(best[slot.id] ?? 0, piece.seen) }
        }
        let all = lot.pieces.reduce(0) { $0 + $1.seen } + lot.bulkValue
        return all > 0 ? price * best.values.reduce(0, +) / all : 0
    }
}
