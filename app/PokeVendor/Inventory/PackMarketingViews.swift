import SwiftUI

/// The marketing of a run that is on sale: the post of the player, a free pack for a video, and the promotions that
/// run now (Model/PackChannels.swift). A paid promotion starts from the page of an influencer, as a collab.
struct PackMarketingBox: View {
    @Environment(GameStore.self) private var store
    let packID: UUID
    @State private var result: String?
    @State private var giftTo: Influencer?

    var body: some View {
        if let pack = store.playerPack(packID), let runID = pack.runID {
            DetailBox(title: "Marketing") {
                let hype = store.playerPackHype(runID)
                if hype != 1 {
                    Text("Sales speed now: \(packPercent(hype)) of normal.").font(.caption)
                        .foregroundStyle(hype > 1 ? Theme.green : Theme.orange)
                }
                post(pack)
                Divider().overlay(Theme.line)
                gift(pack)
                Divider().overlay(Theme.line)
                promos(runID)
                channels(pack)
                if let result { Text(result).font(.caption).foregroundStyle(Theme.muted) }
            }
            .confirmationDialog("Send a free pack?", isPresented: Binding(get: { giftTo != nil }, set: { if !$0 { giftTo = nil } }),
                                titleVisibility: .visible, presenting: giftTo) { person in
                Button("Send one pack to \(person.name)") {
                    result = store.giftPackForVideo(packID, to: person.id)?.text ?? "The pack did not go out."
                }
                Button("Cancel", role: .cancel) {}
            } message: { person in
                Text("\(person.name) opens a real unit of this run on video. You get no money for the unit. A bad pull gives a bad video.")
            }
        }
    }

    @ViewBuilder
    private func post(_ pack: PlayerPack) -> some View {
        let lock = store.packPostLock(packID)
        Button("Post about this run") {
            result = store.postPack(packID) ? nil : "You have no time for a post now."
        }
        .buttonStyle(.borderedTap)
        .disabled(lock != nil)
        Text(lock ?? "\(Int(Balance.packPostHours)) hour. The run sells \(packPercent(Balance.packPostHype - 1)) faster for \(Balance.packPostHypeDays) days.")
            .font(.caption).foregroundStyle(Theme.muted)
    }

    @ViewBuilder
    private func gift(_ pack: PlayerPack) -> some View {
        let people = store.packGiftCandidates(packID)
        Text("Free pack for a video").font(.subheadline.weight(.semibold))
        if people.isEmpty {
            Text("No influencer takes a free pack now. Follow an influencer with a relationship of \(Balance.packGiftRelationship) or more, or get a Trust Score of \(Int(Balance.packGiftTrust)).")
                .font(.caption).foregroundStyle(Theme.muted)
        } else {
            ForEach(people.prefix(6)) { person in
                Button { giftTo = person } label: {
                    HStack {
                        Text(person.name).font(.subheadline)
                        Spacer()
                        Text("About \(Int(store.packPromoReach(person.id)).formatted()) viewers").font(.caption.monospacedDigit())
                            .foregroundStyle(Theme.muted)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(RowPressStyle())
            }
        }
    }

    @ViewBuilder
    private func promos(_ runID: UUID) -> some View {
        let active = store.packPromos(runID)
        Text("Promotions").font(.subheadline.weight(.semibold))
        if active.isEmpty {
            Text("None. To buy a promotion, pitch a pack promotion to an influencer. The fee is \(packPercent(Balance.packPromoFeeShare)) of the collab fee.")
                .font(.caption).foregroundStyle(Theme.muted)
        } else {
            ForEach(active) { promo in
                let name = promo.influencerID.flatMap { Influencer.id($0)?.name } ?? "Influencer"
                packLine(name, "until \(GameCalendar.date(promo.endDay).shortText)")
            }
        }
    }

    @ViewBuilder
    private func channels(_ pack: PlayerPack) -> some View {
        if pack.channels.contains(.social), let start = pack.socialStart {
            let left = start + Balance.packSocialDays - store.data.day
            packLine("Social campaign", left > 0 ? "\(left) \(left == 1 ? "day" : "days") left" : "Ended")
        }
        if pack.channels.contains(.booth) {
            Text(store.data.creator.packSeller.boothBanned ? "A venue banned your packs for the next large show."
                 : "Booth: the pack is on your table at each large show that you book. At most \(Balance.packBoothMax) units at one show.")
                .font(.caption).foregroundStyle(store.data.creator.packSeller.boothBanned ? Theme.orange : Theme.muted)
        }
    }
}
