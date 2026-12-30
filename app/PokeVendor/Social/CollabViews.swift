import SwiftUI

// The screens of a collab and of the favors (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 5, UI screens).
// Each number comes from a function of Model/Collabs.swift or Model/FavorLedger.swift.

private func collabRow(_ title: String, _ value: String, color: Color = Theme.text) -> some View {
    HStack(alignment: .firstTextBaseline) {
        Text(title).font(.caption).foregroundStyle(Theme.muted)
        Spacer()
        Text(value).font(.caption.monospacedDigit()).foregroundStyle(color).multilineTextAlignment(.trailing)
    }
}

/// One option in a list of options: a path, a format, or a favor.
private struct OptionRow: View {
    let icon: String
    let title: String
    let detail: String
    let selected: Bool
    let reason: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(selected ? Theme.cyan : Theme.muted)
                VStack(alignment: .leading, spacing: 2) {
                    Label(title, systemImage: icon).font(.subheadline.weight(.semibold))
                        .foregroundStyle(reason == nil ? Theme.text : Theme.muted)
                    Text(reason ?? detail).font(.caption).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .disabled(reason != nil)
    }
}

/// The pitch for a collab: the path, the format, the cost, the forecast, the risks, and the answer.
struct CollabPitchSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GameStore.self) private var store
    let id: String
    @State private var pitch: CollabPitch
    @State private var answer: CollabAnswer?

    init(id: String) {
        self.id = id
        _pitch = State(initialValue: CollabPitch(influencerID: id))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if let person = Influencer.id(id) {
                        if let answer { result(person, answer) } else { form(person) }
                    }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Pitch a collab")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(answer == nil ? "Cancel" : "Done") { dismiss() } } }
            .onAppear(perform: firstChoice)
        }
        .presentationDetents([.large])
    }

    /// Starts on the first open path and the first open format.
    private func firstChoice() {
        if store.collabPathLock(id, pitch.path) != nil,
           let open = [UnlockPath.mutual, .favor, .payment].first(where: { store.collabPathLock(id, $0) == nil }) {
            pitch.path = open
        }
    }

    @ViewBuilder
    private func form(_ person: Influencer) -> some View {
        let tier = store.influencerTier(id)
        let quote = store.collabQuote(pitch)
        if store.collabInvite == id {
            DetailBox(title: "Invitation") {
                Text("\(person.name) asked you for a collab. They are not busy for you this week.").font(.subheadline)
            }
        }
        DetailBox(title: "Path") {
            ForEach([UnlockPath.mutual, .payment, .favor], id: \.self) { path in
                OptionRow(icon: icon(path), title: path.label, detail: detail(path), selected: pitch.path == path,
                          reason: store.collabPathLock(id, path)) { pitch.path = path }
            }
        }
        DetailBox(title: "Format") {
            ForEach(CollabFormat.allCases, id: \.self) { format in
                OptionRow(icon: format.icon, title: format.label, detail: format.detail, selected: pitch.format == format,
                          reason: store.collabFormatLock(id, format)) { pitch.format = format }
            }
        }
        if pitch.format == .packPromo {
            // The run that the promotion sells. With no selection, it is the newest open run.
            let choices = store.packPromoChoices
            let target = store.packPromoTarget(pitch.packID)
            DetailBox(title: "Pack to promote") {
                if choices.isEmpty { Text("You have no mystery pack on sale.").font(.subheadline).foregroundStyle(Theme.muted) }
                ForEach(choices) { pack in
                    let stats = store.packStats(pack)
                    let left = store.packRun(pack.runID)?.unsold ?? 0
                    OptionRow(icon: "shippingbox", title: "\(pack.name) ·\u{00A0}\(money(pack.price))",
                              detail: "\(left) of \(pack.size) units left ·\u{00A0}mean unit \(Int((stats.ratio * 100).rounded()))% of the price",
                              selected: target?.id == pack.id, reason: nil) { pitch.packID = pack.id }
                }
                if choices.count > 1 {
                    Text("If this run closes before the video day, the promotion goes to your newest open run.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
            }
        }
        DetailBox(title: "Terms") {
            if pitch.path == .payment {
                let split = store.collabSplit(id)
                Toggle(isOn: $pitch.split) {
                    Text("Pay \(Int((split.feePart * 100).rounded()))% of the fee and share \(Int((split.share * 100).rounded()))% of the revenue")
                        .font(.caption)
                }
                .tint(Theme.cyan)
            }
            collabRow("Flat fee, paid now", quote.fee > 0 ? money(quote.fee) : "None")
            collabRow("Revenue share", quote.share > 0 ? "\(Int((quote.share * 100).rounded()))%" : "None")
            if pitch.path == .favor {
                collabRow("Favors", "Spends a value of \(store.collabFavorNeed(id)) of your \(store.favorValue(for: id))")
            }
            Stepper(value: $pitch.daysAhead, in: 0...Balance.collabPlanDays) {
                Text("Video day: \(pitch.daysAhead == 0 ? "today" : GameCalendar.date(store.day + pitch.daysAhead).shortText)").font(.caption)
            }
            if tier == .macro || tier == .mega {
                Picker("Exclusivity", selection: $pitch.exclusivityDays) {
                    Text("Not exclusive").tag(0)
                    ForEach(Balance.collabExclusiveDays, id: \.self) { Text("\($0) days").tag($0) }
                }
                .pickerStyle(.segmented)
                Text("An exclusive deal gives 20% more reach, and its aura lasts 30 days. In that time, a collab with one of their rivals breaks the deal.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            if let broken = store.exclusivityBreak(id), let partner = Influencer.id(broken.influencerID) {
                Text("This collab breaks your exclusive deal with \(partner.name): \(Balance.collabRelBreak) relationship, and their aura ends.")
                    .font(.caption).foregroundStyle(Theme.orange)
            }
        }
        DetailBox(title: "Forecast") {
            let range = store.collabForecast(pitch)
            let rep = store.collabReputation(id)
            collabRow("Followers from their audience", "+\(range.lowerBound.formatted()) to +\(range.upperBound.formatted())")
            collabRow("Reputation", rep == 0 ? "0" : String(format: "%+d", rep), color: rep < 0 ? Theme.orange : Theme.text)
            collabRow("Audience overlap", "\(Int((store.audienceOverlap(id) * 100).rounded()))%")
            collabRow("Relationship", "+\(Balance.collabRelWeak) to +\(Balance.collabRelGood)")
            Text("The gain has a limit: \(Int(Balance.collabGainFloor)) followers, or \(Int(Balance.collabGainCapShare * 100))% of your followers, the larger of the two.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
        DetailBox(title: "Risks") {
            collabRow("Chance of a risk event", "\(Int((store.collabRiskChance(id) * 100).rounded()))%")
            Text("They can post late (reach × \(String(format: "%.1f", Balance.collabLateReach))), go off script (more drama risk in the aura), or have a scandal in the next \(Balance.collabScandalDays) days (you lose \(Balance.collabTierWeight[tier] ?? 2) reputation).")
                .font(.caption).foregroundStyle(Theme.muted)
            Text("If you miss the video day, they keep the fee, and you lose \(-Balance.collabRelMissed) relationship.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
        Button {
            Haptics.tap(.light)
            answer = store.sendPitch(pitch)
        } label: {
            Text("Send the pitch ·\u{00A0}\(formatHours(Balance.collabRequestHours))").frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedTap)
        .controlSize(.large)
        .disabledWhy(store.pitchLock(pitch))
        Text("The pitch costs the hour also when they say no.").font(.caption).foregroundStyle(Theme.muted)
    }

    @ViewBuilder
    private func result(_ person: Influencer, _ answer: CollabAnswer) -> some View {
        switch answer {
        case .accepted(let deal):
            DetailBox(title: "\(person.name) said yes") {
                collabRow("Format", deal.format.label)
                if deal.format == .packPromo, let pack = store.packPromoTarget(deal.packID) { collabRow("Pack", pack.name) }
                collabRow("Video day", deal.day == store.day ? "Today" : GameCalendar.date(deal.day).shortText)
                collabRow("Fee paid", deal.flatFee > 0 ? money(deal.flatFee) : "None")
                if deal.revenueShare > 0 { collabRow("Revenue share", "\(Int((deal.revenueShare * 100).rounded()))%") }
                if let until = deal.exclusivityUntil { collabRow("Exclusive until", GameCalendar.date(until).shortText) }
                Text(deal.format == .coStream ? "Go live on the video day. They join your stream." : "Open their page on the video day, and make the video.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
        case .rejected(let reason):
            DetailBox(title: "\(person.name) said no") {
                Text(reason.text).font(.subheadline)
                Text("The pitch used \(formatHours(Balance.collabRequestHours)).").font(.caption).foregroundStyle(Theme.muted)
            }
        case .blocked(let why):
            DetailBox(title: "The pitch was not sent") {
                Text(why).font(.subheadline)
            }
        }
    }

    private func icon(_ path: UnlockPath) -> String {
        switch path {
        case .mutual: "arrow.triangle.2.circlepath"
        case .payment: "dollarsign.circle"
        case .favor: "hand.raised"
        }
    }

    private func detail(_ path: UnlockPath) -> String {
        switch path {
        case .mutual: "No fee. They say yes when your audience, your size, and your trust help them."
        case .payment: "You pay the fee of \(money(store.collabFee(id))), or a part of it with a revenue share."
        case .favor: "No fee. It spends a favor value of \(store.collabFavorNeed(id))."
        }
    }
}

/// What one collab gave: followers, reputation, revenue, and relationship.
struct CollabResultView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GameStore.self) private var store
    let dealID: UUID

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if let deal = store.data.creator.collabs.first(where: { $0.id == dealID }), let result = deal.result {
                        content(deal, result)
                    } else {
                        Text("This collab has no result.").font(.subheadline).foregroundStyle(Theme.muted)
                    }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Collab result")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.large])
    }

    @ViewBuilder
    private func content(_ deal: CollabDeal, _ result: CollabResult) -> some View {
        let name = Influencer.id(deal.influencerID)?.name ?? "The influencer"
        DetailBox(title: "\(deal.format.label) with \(name)") {
            collabRow(deal.format == .coStream ? "Peak viewers" : "Views", result.views.formatted())
            collabRow("Followers from their audience", "+\(result.followers.formatted())", color: Theme.green)
            collabRow("Reputation", String(format: "%+d", result.reputation), color: result.reputation < 0 ? Theme.orange : Theme.text)
            collabRow("Relationship", String(format: "%+d", result.relationship), color: result.relationship < 0 ? Theme.orange : Theme.green)
        }
        DetailBox(title: "Money") {
            collabRow(deal.format == .coStream ? "Stream sales" : "View pay and direct sales", money(result.revenue))
            if result.share > 0 { collabRow("Revenue share to \(name)", "-" + money(result.share), color: Theme.orange) }
            if result.fee > 0 { collabRow("Flat fee, paid before", "-" + money(result.fee), color: Theme.orange) }
            Text("View pay goes to your next creator payout.").font(.caption).foregroundStyle(Theme.muted)
        }
        if let risk = result.risk {
            DetailBox(title: "Risk event") {
                Text(risk.text).font(.subheadline).foregroundStyle(Theme.orange)
            }
        }
        if result.fault == true {
            DetailBox(title: "Your callout") {
                Text("You had an open callout with much heat on the video day. \(name) did not like it.").font(.caption)
            }
        }
        if let until = deal.exclusivityUntil {
            DetailBox(title: "Exclusive deal") {
                Text("Until \(GameCalendar.date(until).shortText). A collab with one of their rivals breaks the deal.").font(.caption)
            }
        }
    }
}

/// The favors that the player did, what each one unlocks, and the favors that the player can do for one influencer.
struct FavorLedgerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GameStore.self) private var store
    /// The influencer whose favors the player can do here. Nil: the ledger only.
    var focus: String?
    @State private var picking: InfluencerFavorKind?
    @State private var showAllFavorCards = false
    @State private var done: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if let done {
                        DetailBox(title: "Done") { Text(done).font(.subheadline) }
                    }
                    if let focus, let person = Influencer.id(focus) { options(person) }
                    ledger
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Favors")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.large])
    }

    @ViewBuilder
    private func options(_ person: Influencer) -> some View {
        DetailBox(title: "A favor for \(person.name)") {
            collabRow("Your favor value with them", "\(store.favorValue(for: person.id)) of \(store.collabFavorNeed(person.id)) for a collab")
            ForEach(store.favorOptions(person.id)) { option in
                OptionRow(icon: option.kind.icon, title: "\(option.kind.label) ·\u{00A0}value \(option.value)\(option.asked ? " ·\u{00A0}they asked" : "")",
                          detail: option.detail, selected: picking == option.kind, reason: option.reason) {
                    Haptics.tap(.light)
                    if option.kind.needsCard {
                        picking = picking == option.kind ? nil : option.kind
                    } else {
                        picking = nil
                        done = store.doInfluencerFavor(person.id, option.kind)
                    }
                }
                if picking == option.kind, option.kind.needsCard { cards(person, option.kind) }
            }
            Text("A favor also gives half of its value to each member of their circle. Each of their rivals likes you less (\(Balance.influencerFavorRivalCost)).")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private func cards(_ person: Influencer, _ kind: InfluencerFavorKind) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(kind == .lendCard ? "Choose the card to lend:" : "Choose the card to hand over:").font(.caption).foregroundStyle(Theme.muted)
            let all = store.favorCards(person.id, kind)
            ForEach(all.prefix(showAllFavorCards ? all.count : 8)) { card in
                Button {
                    Haptics.tap(.light)
                    picking = nil
                    showAllFavorCards = false
                    done = store.doInfluencerFavor(person.id, kind, cardID: card.id)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(card.grade == nil ? card.print.name : "\(card.print.name) · slab").font(.caption).foregroundStyle(Theme.text)
                            if kind == .findCard { CostLine(card.id, offer: ShowSession.round(card.market)) }
                            if let note = GameStore.isInStore(card.status)
                                ? (store.storeHolds.contains { $0.itemID == card.id } ? "In your store, on hold. The deposit goes back." : "In your store. The business account gets the money.")
                                : card.status.listedNote {
                                Text(note).font(.caption2).foregroundStyle(Theme.orange)
                            }
                        }
                        Spacer()
                        Text(money(card.market)).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(RowPressStyle())
            }
            if all.count > 8, !showAllFavorCards {
                Button("Show all \(all.count)") { showAllFavorCards = true }
                    .font(.caption).foregroundStyle(Theme.cyan)
            }
        }
        .padding(.leading, 28)
    }

    private var ledger: some View {
        let open = store.openInfluencerFavors
        let old = store.data.creator.favors.filter { $0.spent || $0.expiresDay < store.day }
        return Group {
            DetailBox(title: "Favors you did") {
                if open.isEmpty { Text("You have no open favor.").font(.caption).foregroundStyle(Theme.muted) }
                ForEach(open) { entry in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(Influencer.id(entry.influencerID)?.name ?? entry.influencerID).font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("Value \(entry.value) ·\u{00A0}\(max(0, entry.expiresDay - store.day)) days left")
                                .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                        Text(entry.via.flatMap { Influencer.id($0) }.map { "From your favor for \($0.name): \(entry.kind.label.lowercased())." }
                             ?? "\(entry.kind.label).")
                            .font(.caption).foregroundStyle(Theme.muted)
                        Text(store.favorUnlockText(entry)).font(.caption)
                    }
                    .padding(.vertical, 2)
                }
            }
            if !old.isEmpty {
                DetailBox(title: "Spent or expired") {
                    ForEach(old) { entry in
                        collabRow("\(Influencer.id(entry.influencerID)?.name ?? entry.influencerID) ·\u{00A0}value \(entry.value)", entry.spent ? "Spent" : "Expired")
                    }
                }
            }
        }
    }
}
