import SwiftUI

/// The sponsor inbox of the social hub: offers, the open deal, and the packs of a sponsor (docs/79-sponsors.md).
struct SponsorInbox: View {
    @Environment(GameStore.self) private var store
    /// Opens the new post sheet for a paid post.
    let paidPost: () -> Void
    @State private var reveal: MysteryReveal?
    @State private var dropping: SponsorOffer?

    var body: some View {
        let offers = store.social.offers
        let packs = store.sponsorBook.packs.filter { $0.left > 0 }
        let pitches = store.sponsorPitches
        DetailBox(title: "Inbox") {
            if offers.isEmpty && packs.isEmpty && pitches.isEmpty {
                Text(store.followerTier >= 1 ? "No offers right now." : "Sponsor offers start at 1,000 followers.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
            }
            ForEach(offers) { offerRow($0) }
            ForEach(packs) { packRow($0) }
            ForEach(pitches, id: \.sponsorID) { pitch in
                Text("Your pitch to \(Sponsor.id(pitch.sponsorID)?.name ?? "a sponsor") waits for an answer.")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
        }
        .sheet(item: $reveal) { MysteryRevealView(reveal: $0) }
        .confirmationDialog("Drop the \(dropping?.brand ?? "sponsor") deal?",
                            isPresented: Binding(get: { dropping != nil }, set: { if !$0 { dropping = nil } }),
                            titleVisibility: .visible) {
            Button("Drop the deal", role: .destructive) { if let dropping { store.dropSponsor(dropping.id) } }
        } message: {
            Text("You lose the posts that are not paid yet. With no post up, unused product goes back. Product that you used with no video costs authenticity.")
        }
    }

    private func offerRow(_ offer: SponsorOffer) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(offer.brand).font(.subheadline.weight(.semibold))
                Spacer()
                if let category = Sponsor.of(offer)?.category {
                    Text(category.rawValue).font(.caption).foregroundStyle(Theme.muted)
                }
            }
            Text(store.sponsorOfferText(offer)).font(.subheadline.monospacedDigit()).foregroundStyle(Theme.green)
            if offer.accepted, offer.pausedDay != nil {
                Tag(text: "PAUSED", color: Theme.orange)
                Text("A callout about you is too hot. The deal gives no pay and no gifts. The deadline moves with each paused day. The deal starts again when the heat is below \(Int(Balance.sponsorResumeHeat)).")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                Button("Drop sponsor") { dropping = offer }.buttonStyle(PillStyle())
            } else if offer.accepted, let end = offer.deadlineDay {
                Text("\(offer.postsDone) of \(offer.posts) paid posts ·\u{00A0}due day \(end + 1)").font(.caption.monospacedDigit())
                if offer.hasGoods {
                    Text(offer.sendsBoxes
                         ? "Their boxes are in Inventory, under Mystery packs. Post the opening video, or open one on a live stream. Do not open one off camera."
                         : "Post it from the summary of a rip. Do not sell their product or rip it off camera.")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
                HStack {
                    if !offer.hasGoods { Button("Make a paid post", action: paidPost).buttonStyle(PillStyle(prominent: true)) }
                    Button("Drop sponsor") { dropping = offer }.buttonStyle(PillStyle())
                }
            } else {
                Text("\(offer.posts) paid post\(offer.posts == 1 ? "" : "s") in \(offer.days) day\(offer.days == 1 ? "" : "s")\(offer.hasGoods ? " after it arrives" : "") ·\u{00A0}a missed deadline costs authenticity")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                HStack {
                    Button("Accept") { store.acceptOffer(offer.id) }
                        .buttonStyle(PillStyle(prominent: true))
                        .disabled(store.activeDeal != nil)
                    Button("Decline") { store.declineOffer(offer.id) }.buttonStyle(PillStyle())
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func packRow(_ packs: SponsorPacks) -> some View {
        let brand = Sponsor.id(packs.sponsorID)?.name ?? "Sponsor"
        let here = store.data.day >= packs.arrivalDay
        return VStack(alignment: .leading, spacing: 6) {
            Text("\(packs.left) of \(packs.total) \(packs.pack.name.lowercased())s from \(brand)")
                .font(.subheadline.weight(.semibold))
            if here {
                HStack {
                    if store.hasAccount {
                        Button("Open on camera") { reveal = store.openSponsorPack(packs.id, onCamera: true) }
                            .buttonStyle(PillStyle(prominent: true))
                    }
                    Button("Open") { reveal = store.openSponsorPack(packs.id, onCamera: false) }.buttonStyle(PillStyle())
                    Button("Sell one ·\u{00A0}\(money(store.sponsorPackSalePrice(packs)))") { store.sellSponsorPack(packs.id) }
                        .buttonStyle(PillStyle())
                }
            } else {
                Text("They arrive on day \(packs.arrivalDay + 1).").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
        }
        .padding(.vertical, 4)
    }
}
