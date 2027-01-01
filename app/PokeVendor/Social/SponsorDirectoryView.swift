import SwiftUI

/// Every sponsor company, by category (docs/79-sponsors.md, The directory).
struct SponsorDirectoryView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ForEach(SponsorCategory.allCases, id: \.self) { category in
                    DetailBox(title: category.rawValue) {
                        ForEach(Sponsor.catalog.filter { $0.category == category }) { sponsor in
                            ZoomLink(to: .sponsor(sponsor.id)) { row(sponsor) }
                                .buttonStyle(RowPressStyle())
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Sponsors")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ sponsor: Sponsor) -> some View {
        let reached = store.social.followers >= sponsor.minFollowers
        let status = status(sponsor)
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(sponsor.name).font(.subheadline.weight(.semibold)).foregroundStyle(reached ? Color.primary : Theme.muted)
                Text("\(sponsor.minFollowers.formatted()) followers ·\u{00A0}\(store.sponsorStandingText(sponsor.id))")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            if let status { Text(status).font(.caption.weight(.semibold)).foregroundStyle(Theme.cyan) }
            Image(systemName: reached ? "chevron.right" : "lock").font(.caption).foregroundStyle(Theme.muted)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private func status(_ sponsor: Sponsor) -> String? {
        if let offer = store.social.offers.first(where: { Sponsor.of($0)?.id == sponsor.id }) { return offer.accepted ? "Deal" : "Offer" }
        return store.sponsorPitches.contains { $0.sponsorID == sponsor.id } ? "Pitched" : nil
    }
}

/// One company: what it sends, what viewers say, the history, and the pitch.
struct SponsorDetailView: View {
    @Environment(GameStore.self) private var store
    let id: String

    var body: some View {
        ScrollView {
            if let sponsor = Sponsor.id(id) {
                VStack(spacing: 14) {
                    about(sponsor)
                    DetailBox(title: "What viewers say") {
                        ForEach(sponsor.reviews, id: \.self) { Text("“\($0)”").font(.subheadline) }
                    }
                    history(sponsor)
                    pitch(sponsor)
                }
                .padding(16)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(Sponsor.id(id)?.name ?? "Sponsor")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func about(_ sponsor: Sponsor) -> some View {
        DetailBox(title: sponsor.category.rawValue) {
            Text(sponsor.blurb).font(.subheadline)
            Text("A deal pays \(sends(sponsor)). They want \(sponsor.minFollowers.formatted()) followers.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
    }

    private func sends(_ sponsor: Sponsor) -> String {
        if sponsor.sendsBoxes, sponsor.goods == .cashOnly { return "cash, their mystery boxes, or both" }
        return switch sponsor.goods {
        case .cashOnly: "cash"
        case .sealed: "cash, sealed product, or both"
        case .mystery(let tier): "cash, \(MysteryPack.of(tier).name.lowercased())s, or both"
        }
    }

    private func history(_ sponsor: Sponsor) -> some View {
        let notes = store.sponsorNotes(sponsor.id)
        return DetailBox(title: "Your history") {
            Text(store.sponsorStandingText(sponsor.id)).font(.subheadline.weight(.semibold))
            ForEach(Array(notes.prefix(8).enumerated()), id: \.offset) { _, note in
                HStack(alignment: .firstTextBaseline) {
                    Text(note.text)
                    Spacer()
                    Text("Day \(note.day + 1)").monospacedDigit().foregroundStyle(Theme.muted)
                }
                .font(.caption)
            }
        }
    }

    private func pitch(_ sponsor: Sponsor) -> some View {
        DetailBox(title: "Pitch") {
            if let refusal = store.sponsorPitchRefusal(sponsor) {
                Text(refusal).font(.subheadline).foregroundStyle(Theme.muted)
            } else {
                Text(store.sponsorChanceText(sponsor)).font(.subheadline.weight(.semibold))
                Text("A pitch is free. The answer comes in 1 to 3 days. A no closes this company for \(Balance.sponsorRefusalBlockDays) days.")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                HStack {
                    Text("Ask for").font(.subheadline)
                    ForEach(store.sponsorAsks(sponsor), id: \.self) { ask in
                        Button(ask.rawValue) { store.pitchSponsor(sponsor, ask: ask) }
                            .buttonStyle(PillStyle(prominent: true))
                    }
                }
            }
        }
    }
}
