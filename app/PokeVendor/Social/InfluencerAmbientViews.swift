import SwiftUI

// The views of the ambient influencer loop (Model/InfluencerAmbient.swift): the creators at an event, the news of
// the world, and the side of the player in a feud. The views write no state while they draw.

/// The creators who are at an event today, each with "Say hello", "Talk", and their pack. It draws nothing when no
/// creator is there. `session` is the visit of the player. Nil: the card auction, before the first lot.
struct AppearanceBox: View {
    @Environment(GameStore.self) private var store
    let spot: String
    var session: ShowSession?
    @State private var message: String?

    var body: some View {
        let people = store.influencersHere(spot: spot)
        if !people.isEmpty {
            DetailBox(title: "Creators here today") {
                ForEach(people) { person in row(person) }
                if let message {
                    Text(message).font(.caption).foregroundStyle(Theme.cyan).transition(.opacity)
                }
            }
            .padding(12)
            .background(Theme.surface)
            .overlay(Rectangle().stroke(Theme.cyan.opacity(0.5)))
        }
    }

    /// Why the action cannot start now, or nil.
    private func block(_ person: Influencer, talk: Bool) -> String? {
        if let wait = store.helloBlock(person.id) { return wait }
        let hours = talk ? Balance.talkHours : Balance.helloHours
        if let session {
            return session.closeMinute - session.minute >= hours * 60 ? nil : "The event is too near its end."
        }
        return store.data.hour + hours <= MeetKind.cardAuction.close ? nil : "The auction is too near its end."
    }

    private func meet(_ person: Influencer, talk: Bool) {
        let line: String
        if let session {
            session.spend((talk ? Balance.talkHours : Balance.helloHours) * 60)
            line = store.meetInfluencer(person.id, talk: talk)
        } else {
            line = store.meetAtAuction(person.id, talk: talk)
        }
        Haptics.tick()
        withAnimation { message = line }
    }

    @ViewBuilder
    private func row(_ person: Influencer) -> some View {
        let state = store.influencerState(person.id)
        let wait = store.helloBlock(person.id)
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(person.name).font(.subheadline.weight(.semibold))
                Tag(text: store.influencerTier(person.id).label.uppercased(), color: Theme.cyan)
                Spacer()
                Text("Relationship \(state.relationship)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            HStack(spacing: 8) {
                Button { meet(person, talk: false) } label: {
                    Text("Say hello ·\u{00A0}\(formatHours(Balance.helloHours))").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
                .disabled(block(person, talk: false) != nil)
                Button { meet(person, talk: true) } label: {
                    Text("Talk ·\u{00A0}\(formatHours(Balance.talkHours))").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
                .disabled(block(person, talk: true) != nil)
            }
            if let wait { Text(wait).font(.caption).foregroundStyle(Theme.muted) }
            if let run = store.influencerRun(person.id), !run.closed {
                let reason = store.dropBlock(run.id)
                Button {
                    let result = store.buyDrop(runID: run.id, atEvent: true)
                    Haptics.tick()
                    withAnimation { message = result.message }
                } label: {
                    Text("Buy \(run.editionTitle) ·\u{00A0}\(money(run.price)) ·\u{00A0}take it home today").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
                .tint(Theme.green)
                .disabledWhy(reason)
            }
        }
        .padding(.vertical, 4)
    }
}

/// The news of the creators: the open openings, then the last lines, newest first.
struct WorldNewsView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                let open = store.openings
                if !open.isEmpty {
                    DetailBox(title: "Openings for you") {
                        ForEach(open, id: \.self) { o in
                            ZoomLink(to: .influencer(o.influencerID)) {
                                HStack(alignment: .top) {
                                    Text(store.openingText(o)).font(.subheadline).foregroundStyle(Theme.text)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                                }
                                .padding(.vertical, 4)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(RowPressStyle())
                        }
                    }
                }
                SentimentBox()
                DetailBox(title: "News") {
                    let news = store.worldNews
                    if news.isEmpty {
                        Text("No news yet. Follow a creator, or meet one at an event.").font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    ForEach(Array(news.enumerated()), id: \.offset) { _, line in
                        row(line)
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Creator news")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func row(_ line: WorldNews) -> some View {
        let label = HStack(alignment: .top, spacing: 8) {
            Text(GameCalendar.date(line.day).shortText).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                .frame(width: 52, alignment: .leading)
            Text(line.text).font(.subheadline).foregroundStyle(Theme.text).frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
        if let first = line.influencerIDs.first {
            ZoomLink(to: .influencer(first)) { label }.buttonStyle(RowPressStyle())
        } else {
            label
        }
    }
}

/// The two sides of a feud between creators. The player can take one side, one time.
struct FeudSideButtons: View {
    @Environment(GameStore.self) private var store
    let callout: Callout
    @State private var message: String?

    var body: some View {
        if let sides = store.feudSides(callout) {
            if let taken = store.feudSide(callout.id), let person = Influencer.id(taken) {
                Text("You took the side of \(person.name).").font(.caption).foregroundStyle(Theme.cyan)
            } else if store.canTakeFeudSide(callout) {
                let block = store.feudSideBlock(callout)
                let askers = store.feudAskers(accuser: sides.accuser.id, target: sides.target.id).compactMap { Influencer.id($0)?.name }
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(askers.joined(separator: " and ")) ask\(askers.count == 1 ? "s" : "") for your support.")
                        .font(.caption.weight(.semibold))
                    ForEach([sides.target, sides.accuser]) { person in
                        Button {
                            let line = store.takeFeudSide(callout.id, side: person.id)
                            withAnimation { message = line }
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(person.id == sides.target.id ? "Defend \(person.name)" : "Back \(person.name)")
                                    .font(.subheadline.weight(.semibold))
                                Text(store.feudSideText(callout, side: person.id)).font(.caption).foregroundStyle(Theme.muted)
                                    .multilineTextAlignment(.leading)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .overlay(Rectangle().stroke(Theme.line))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(block != nil)
                    }
                    if let block { Text(block).font(.caption).foregroundStyle(Theme.orange) }
                }
            }
            if let message { Text(message).font(.caption).foregroundStyle(Theme.cyan) }
        }
    }
}

/// The parts of the detail screen of one creator that come from the ambient loop: the openings, the next appearance
/// of a followed creator, and the offer of the private buyer.
struct InfluencerAmbientSection: View {
    @Environment(GameStore.self) private var store
    let id: String
    @State private var message: String?

    var body: some View {
        let open = store.openings.filter { $0.influencerID == id }
        let state = store.influencerState(id)
        let next = state.followed ? store.nextAppearance(id) : nil
        let offer = store.buyerOffer.flatMap { $0.influencerID == id ? $0 : nil }
        if !open.isEmpty || next != nil || offer != nil || message != nil {
            DetailBox(title: "Now") {
                ForEach(open, id: \.self) { o in
                    Text(store.openingText(o)).font(.subheadline)
                }
                if let next {
                    Text(next.day == store.day ? "At \(next.venue) today. Go there to say hello or to talk."
                         : "Will be at \(next.venue) on \(GameCalendar.date(next.day).shortText).")
                        .font(.subheadline)
                }
                if let offer {
                    Text("A private buyer offers \(money(offer.price)) for your \(offer.cardName). It is \(Balance.perkBuyerFactor.formatted()) times market.")
                        .font(.subheadline)
                    HStack(spacing: 8) {
                        Button {
                            let line = store.acceptBuyerOffer()
                            withAnimation { message = line }
                        } label: { Text("Sell").frame(maxWidth: .infinity) }
                            .buttonStyle(.borderedTap)
                            .tint(Theme.green)
                        Button { store.declineBuyerOffer() } label: { Text("Decline").frame(maxWidth: .infinity) }
                            .buttonStyle(.borderedTap)
                    }
                }
                if let message { Text(message).font(.caption).foregroundStyle(Theme.cyan) }
            }
        }
    }
}
