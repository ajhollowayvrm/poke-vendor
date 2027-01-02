import SwiftUI

// The opening of a unit of an influencer pack (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 7). The tier shows first,
// then the items (Rip/MysteryOpening.swift).

struct PackOpenView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GameStore.self) private var store
    let order: PackOrder

    var body: some View {
        MysteryOpening(title: order.title, seller: order.sellerName, paid: order.sponsorOfferID == nil ? "You paid \(money(order.price))" : "A sponsor sent it", cost: order.price,
                       colors: store.dropSeller(order.seller).map { ThemeArt.colors($0.id) } ?? [Theme.cyan, Theme.green],
                       items: MysteryItem.unit(order.contents, store: store),
                       tier: order.tierName ?? "Unit \(order.unit + 1)", tierFirst: true, keep: { store.keepMystery(order.id) },
                       recap: store.packRecap(run: store.packRun(order.runID), seller: order.seller)) {
            PackVideoBox(order: order)
            Button { store.keepMystery(order.id); dismiss() } label: {
                Text(store.packOrders.contains { $0.id == order.id } ? "Keep" : "Done").frame(maxWidth: .infinity)
            }
                .primaryButton()
                .controlSize(.large)
        }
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
