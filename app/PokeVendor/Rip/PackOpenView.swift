import SwiftUI

// The opening of a unit of an influencer pack (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 7). The tier shows first,
// then the items. The view has no sound and no flash on the full screen. It uses the glow and the sparkles of the
// pack opening (Rip/HitEffects.swift) and haptics.

struct PackOpenView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(GameStore.self) private var store
    let order: PackOrder
    @State private var tierShown = false
    @State private var shown = 0

    private struct Row: Identifiable {
        let id: UUID
        var print: CardPrint?
        var image: String?
        var setName = ""
        let name: String
        let detail: String
        let value: Double
    }

    private var rows: [Row] {
        let cards = order.contents.cards.map {
            Row(id: $0.id, print: $0.print, name: $0.print.name, detail: $0.grade?.label ?? "Raw card", value: store.seenPrice(of: $0))
        }
        let sealed = order.contents.sealed.map { item in
            Row(id: item.id, image: SetLibrary.product(item.productID)?.image, setName: item.name, name: item.name,
                detail: "Sealed", value: store.seenPrice(of: item))
        }
        return (cards + sealed).sorted { $0.value < $1.value }
    }

    /// The effect of the tier: the position of the tier in the run gives the strength.
    private var effect: HitTier {
        switch store.dropTierIndex(order) {
        case ..<2: .none
        case 2: .small
        case 3: .medium
        default: .big
        }
    }

    private var colors: [Color] {
        store.dropSeller(order.seller).map { ThemeArt.colors($0.id) } ?? [Theme.cyan, Theme.green]
    }

    var body: some View {
        let rows = self.rows
        let done = tierShown && shown >= rows.count
        VStack(spacing: 12) {
            Text("\(order.sellerName) ·\u{00A0}\(order.title)").font(.title3.bold()).padding(.top, 28)
            Text("You paid \(money(order.price)).").font(.subheadline).foregroundStyle(Theme.muted)
            ScrollView {
                VStack(spacing: 14) {
                    tierCard
                    ForEach(rows.prefix(shown)) { row in
                        VStack(spacing: 6) {
                            if let print = row.print {
                                CardFace(card: RipCard(print: print, energy: nil)).frame(width: 150, height: 209)
                            } else {
                                ProductImage(url: row.image, setName: row.setName).frame(width: 150, height: 200)
                            }
                            Text(row.name).font(.headline).multilineTextAlignment(.center)
                            Text("\(row.detail) ·\u{00A0}worth about \(money(row.value))")
                                .font(.subheadline.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                        .transition(.scale(scale: 0.7).combined(with: .opacity))
                    }
                    if done { result(total: rows.reduce(0) { $0 + $1.value }) }
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
            }
            .defaultScrollAnchor(.bottom, for: .sizeChanges)
            VStack(spacing: 8) {
                if !done {
                    Button { tierShown = true; shown = rows.count } label: { Text("Skip").frame(maxWidth: .infinity) }.primaryButton()
                } else {
                    Button { store.keepMystery(order.id); dismiss() } label: { Text("Keep").frame(maxWidth: .infinity) }
                        .primaryButton()
                    if order.buyback != nil {
                        let back = store.mysteryBuybackPrice(order)
                        Button { store.sellBackMystery(order.id); dismiss() } label: {
                            Text("Sell back ·\u{00A0}\(money(back))").frame(maxWidth: .infinity)
                        }
                        // The cost of the unit and the result of the sale, as on each sell surface.
                        HStack(spacing: 4) {
                            Text("Cost \(money(order.price))").foregroundStyle(Theme.muted)
                            Text(signedMoney(back - order.price)).foregroundStyle(back - order.price >= -0.005 ? Theme.green : Theme.orange)
                        }
                        .font(.caption.monospacedDigit())
                    }
                }
            }
            .controlSize(.large)
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .interactiveDismissDisabled(!done)
        .task {
            if !tierShown {
                try? await Task.sleep(for: .milliseconds(900))
                if !tierShown {
                    withAnimation(.spring(duration: 0.5)) { tierShown = true }
                    Haptics.tap(effect >= .medium ? .heavy : .light)
                    if effect == .big { Haptics.hit() }
                }
                try? await Task.sleep(for: .milliseconds(effect >= .medium ? 1400 : 800))
            }
            while shown < rows.count {
                try? await Task.sleep(for: .milliseconds(shown == rows.count - 1 ? 1100 : 600))
                guard shown < rows.count else { break }
                withAnimation(.spring(duration: 0.4)) { shown += 1 }
                Haptics.tap(shown == rows.count ? .heavy : .light)
            }
        }
    }

    /// The tier of the unit. Before the reveal, it shows a closed pack.
    private var tierCard: some View {
        let size = CGSize(width: 220, height: 96)
        return ZStack {
            if tierShown, effect > .none {
                HitGlow(tier: effect, cardSize: size, colors: colors)
                if effect >= .medium, !reduceMotion { SparkleBurst(tier: effect, colors: colors) }
            }
            VStack(spacing: 4) {
                if tierShown {
                    Text("TIER").font(.caption2.weight(.semibold)).foregroundStyle(Theme.muted)
                    Text(order.tierName ?? "Unit \(order.unit + 1)").font(.title.bold()).multilineTextAlignment(.center)
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                } else {
                    Image(systemName: "shippingbox.fill").font(.largeTitle).foregroundStyle(Theme.muted)
                    Text("Opening…").font(.caption).foregroundStyle(Theme.muted)
                }
            }
            .frame(width: size.width, height: size.height)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(tierShown ? colors[0] : Theme.line, lineWidth: 2) }
        }
        .frame(height: 150)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func result(total: Double) -> some View {
        Text("Total about \(money(total))").font(.title3.monospacedDigit().weight(.semibold))
            .foregroundStyle(total >= order.price ? Theme.green : Theme.orange)
        PackVideoBox(order: order)
    }
}

/// The opening video of one unit: the buttons that post it, and then its views.
struct PackVideoBox: View {
    @Environment(GameStore.self) private var store
    let order: PackOrder
    @State private var video: PackVideoResult?

    var body: some View {
        if let video {
            DetailBox(title: "Your video") {
                Text("\(video.views.formatted()) views ·\u{00A0}\(video.followerChange >= 0 ? "+" : "")\(video.followerChange.formatted()) followers")
                    .font(.subheadline.monospacedDigit())
                let tier = "Tier: ×\(video.tierMult.formatted(.number.precision(.fractionLength(1))))."
                Text(store.dropSeller(order.seller) == nil ? tier
                     : video.usedReach ? "Reach of \(order.sellerName): ×\(video.reachMult.formatted(.number.precision(.fractionLength(2)))). \(tier)"
                     : "The reach of \(order.sellerName) counts one time each \(Balance.packVideoEvery) days. \(tier)")
                    .font(.caption).foregroundStyle(Theme.muted)
                if video.reply == .complain {
                    Text("Relationship \(Balance.complainRelationship). People talk about your complaint.").font(.caption).foregroundStyle(Theme.orange)
                } else if video.reply == .laughItOff {
                    Text("Relationship +\(Balance.laughRelationship).").font(.caption).foregroundStyle(Theme.green)
                }
            }
        } else if order.filmed != true {
            DetailBox(title: "Opening video") {
                let block = store.packVideoBlock(order)
                if store.dropSeller(order.seller) != nil, store.isBadPack(order) {
                    Text("This unit is worth less than half of the price. Select your reply on video.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    HStack {
                        Button("Complain") { post(.complain) }.buttonStyle(.borderedTap).disabledWhy(block)
                        Button("Laugh it off") { post(.laughItOff) }.buttonStyle(.borderedTap).disabledWhy(block)
                    }
                    Text("Complain: relationship \(Balance.complainRelationship), more views, and a rumor starts. Laugh it off: relationship +\(Balance.laughRelationship).")
                        .font(.caption).foregroundStyle(Theme.muted)
                } else {
                    Text("Post the opening as a short. A better tier gets more views.").font(.caption).foregroundStyle(Theme.muted)
                    Button("Post the video") { post(nil) }.buttonStyle(.borderedTap).disabledWhy(block)
                }
            }
        }
    }

    private func post(_ reply: BadPackReply?) {
        guard let result = store.postPackVideo(order: order, reply: reply) else { return }
        withAnimation { video = result }
        Haptics.tap(.light)
    }
}
