import SwiftUI

// Callouts (docs/35-callouts.md). The views never show the hidden truth of a callout. They write no state while they draw.

/// The sheet needs an identity for the callout that it answers.
struct CalloutReplyTarget: Identifiable {
    let id: UUID
}

/// One open callout: the type, the accuser, the post, the heat, and a Reply button.
struct CalloutCard: View {
    @Environment(GameStore.self) private var store
    let callout: Callout
    var onReply: ((UUID) -> Void)? = nil

    private var heatColor: Color { callout.heat >= 70 ? .red : callout.heat >= 30 ? Theme.orange : Theme.green }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: callout.type.icon).foregroundStyle(Theme.orange)
                Text(callout.type.label).font(.subheadline.weight(.semibold))
                Spacer()
                if callout.receipts { Tag(text: "RECEIPTS", color: Theme.orange) } else { Tag(text: "NO PROOF YET", color: Theme.muted) }
            }
            Text(store.name(of: callout.accuser)).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            if let tier = store.calloutTier(callout) { CalloutAccuserProfile(callout: callout, tier: tier) }
            Text(callout.text).font(.subheadline)
            ProgressView(value: min(100, max(0, callout.heat)), total: 100)
                .tint(heatColor)
                .animation(.easeOut(duration: 0.4), value: callout.heat)
            Text("Heat \(Int(callout.heat)) ·\u{00A0}\(callout.reason)").font(.caption).foregroundStyle(Theme.muted)
            if store.calloutTier(callout) != nil { CalloutCrowd(callout: callout) }
            if let reply = callout.reply, let day = callout.replyDay {
                Text("\(reply.label) ·\u{00A0}day \(day + 1)").font(.caption.monospacedDigit()).foregroundStyle(Theme.cyan)
            }
            if callout.target != .player { FeudSideButtons(callout: callout) }
            if callout.fallFrom == nil, let onReply {
                Button { onReply(callout.id) } label: { Text("Reply").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedTap)
                    .tint(Theme.orange)
            }
        }
        .padding(10)
        .background(Theme.surface)
        .overlay(Rectangle().stroke(Theme.line))
    }
}

/// A record shows while a serious true callout still counts against new contacts.
struct RecordBadge: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let records = store.activeRecords
        if let last = records.max(by: { $0.untilDay < $1.untilDay }) {
            VStack(alignment: .leading, spacing: 4) {
                Tag(text: "BUSTED THREAD ·\u{00A0}\(max(0, last.untilDay - store.day + 1)) DAYS", color: Theme.orange)
                Text("New contacts start \(Balance.calloutRecordContactCost) points lower for each record.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }
}

/// The open callouts about the player, the player's own callouts, and the last three that ended.
struct CalloutsSection: View {
    @Environment(GameStore.self) private var store
    @State private var reply: CalloutReplyTarget?

    var body: some View {
        let mine = store.openCallouts
        let others = store.data.callouts.open.filter { $0.target != .player }
        let closed = Array(store.data.callouts.closed.suffix(3).reversed())
        DetailBox(title: "Callouts") {
            RecordBadge()
            ForEach(store.calloutRumors) { RumorBanner(rumor: $0) }
            if mine.isEmpty && others.isEmpty && closed.isEmpty && store.calloutRumors.isEmpty {
                Text("Nobody is talking about you.").font(.subheadline).foregroundStyle(Theme.muted)
            }
            ForEach(mine) { c in CalloutCard(callout: c) { reply = CalloutReplyTarget(id: $0) } }
            ForEach(others) { c in CalloutCard(callout: c) }
            ForEach(closed) { c in
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.text).font(.caption)
                    if let outcome = c.outcome { Text(outcome).font(.caption).foregroundStyle(Theme.muted) }
                }
            }
        }
        .sheet(item: $reply) { CalloutReplySheet(calloutID: $0.id) }
    }
}

/// The page for callouts. It works with no social account.
struct CalloutsView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                CalloutsSection()
                if store.hasAccount { RivalCalloutBox() }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Callouts")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The replies. A blocked reply shows why. For a person or a rival the text never says whether the claim is true.
/// For an influencer the sheet shows the cause, and the cost of each reply before the player selects it.
struct CalloutReplySheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let calloutID: UUID
    @State private var result: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let c = store.callout(calloutID) {
                        Text(c.text).font(.subheadline)
                        if let tier = store.calloutTier(c) {
                            CalloutAccuserProfile(callout: c, tier: tier)
                            CalloutCrowd(callout: c)
                        }
                        ForEach(replies(c), id: \.self) { reply in
                            row(c, reply)
                        }
                    } else {
                        Text("This callout is over.").foregroundStyle(Theme.muted)
                    }
                    if let result {
                        Text(result).font(.subheadline).foregroundStyle(Theme.cyan)
                            .transition(.opacity)
                    }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Reply")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }

    /// A creator cannot be denied: that reply does not show for a callout from an influencer.
    private func replies(_ c: Callout) -> [CalloutReply] {
        store.calloutTier(c) == nil ? CalloutReply.allCases.filter { $0 != .apologize || c.target == .player }
                                    : CalloutReply.allCases.filter { $0 != .deny }
    }

    private func effect(_ c: Callout, _ reply: CalloutReply) -> String {
        if store.calloutTier(c) != nil { return store.influencerReplyEffect(c, reply) }
        switch reply {
        case .apologize: return "Say sorry. The heat falls at once. It costs a little if the claim is false."
        case .silent: return "Let it fade. It loses \(Int(Balance.calloutDecay * 100))% of its heat each night."
        case .deny: return "Works if the claim is false. If it is true and people find proof, it gets worse."
        case .makeRight:
            return c.actKind == .unshippedOrder && !c.sourceSettled && c.sourceID.map(store.ripShipOrderOpen) == true
                ? "Ship it now and pay \(money(store.makeRightCost(c))) for the wait."
                : "Pay \(money(store.makeRightCost(c))). It ends tomorrow, and the damage is smaller."
        case .counter: return "Hit back. You gain a few followers, but the heat goes up on both sides."
        }
    }

    private func row(_ c: Callout, _ reply: CalloutReply) -> some View {
        let block = store.replyBlock(c, reply)
        return Button {
            let line = store.replyToCallout(c.id, reply)
            Haptics.tick()
            withAnimation { result = line }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.replyLabel(c, reply)).font(.subheadline.weight(.semibold))
                Text(block ?? effect(c, reply)).font(.caption).foregroundStyle(block == nil ? Theme.muted : Theme.orange)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(Theme.surface)
            .overlay(Rectangle().stroke(Theme.line))
        }
        .buttonStyle(.plain)
        .disabled(block != nil)
    }
}

/// The named rivals, and a button to call each one out. A game shop never shows here.
struct RivalCalloutBox: View {
    @Environment(GameStore.self) private var store
    @State private var target: UUID?
    @State private var message: String?

    var body: some View {
        DetailBox(title: "Call out a rival") {
            if !store.data.rivals.contains(where: { $0.lastSeenDay >= 0 }) {
                Text("No rival to call out yet.").font(.subheadline).foregroundStyle(Theme.muted)
            }
            ForEach(store.data.rivals.filter { $0.lastSeenDay >= 0 }) { r in
                let block = store.playerCalloutBlock(r.id)
                let proof = store.receipts(against: r.id).count
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(r.name).font(.subheadline.weight(.medium))
                        Text("Flipper").font(.caption).foregroundStyle(Theme.muted)
                        Spacer()
                        Text("Proof: \(proof)").font(.caption.monospacedDigit()).foregroundStyle(proof > 0 ? Theme.green : Theme.muted)
                    }
                    Button("Call out") { target = r.id }
                        .buttonStyle(PillStyle())
                        .disabled(block != nil)
                    if let block { Text(block).font(.caption).foregroundStyle(Theme.muted) }
                }
            }
            if let message { Text(message).font(.caption).foregroundStyle(Theme.cyan) }
        }
        .confirmationDialog("Call out \(target.flatMap { store.rival($0)?.name } ?? "this rival")?",
                            isPresented: Binding(get: { target != nil }, set: { if !$0 { target = nil } }),
                            titleVisibility: .visible) {
            if let id = target {
                Button("Call out") { message = store.calloutRival(id); target = nil }
            }
            Button("Cancel") { target = nil }
        } message: {
            if let id = target, store.receipts(against: id).isEmpty {
                Text("You have no proof. The heat lands on you.")
            } else {
                Text("You have proof. You cannot call this rival out again for \(Balance.playerCalloutCooldown) days.")
            }
        }
    }
}

// MARK: - Influencer callouts (Model/InfluencerCallouts.swift)

/// The accuser of an influencer callout: the reach tier, the followers at the start, the cause, the decay rate of this
/// callout, and the cost for the player with the heat that the callout has now.
struct CalloutAccuserProfile: View {
    @Environment(GameStore.self) private var store
    let callout: Callout
    let tier: ReachTier

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Tag(text: tier.label.uppercased(), color: tier == .macro || tier == .mega ? .red : Theme.orange)
                Text("\(callout.accuserFollowers.formatted()) followers").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                if case .influencer(let id) = callout.accuser, let person = Influencer.id(id) {
                    Text("·\u{00A0}\(person.calloutStyle.label)").font(.caption).foregroundStyle(Theme.muted)
                }
            }
            Text("Cause: \(callout.type.label) ·\u{00A0}\(strength)").font(.caption)
            Text("It loses \(Int((store.calloutDecayRate(callout) * 100).rounded()))% of its heat each day.")
                .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            if callout.target == .player {
                let pack = Int((store.calloutPackPenalty(callout) * 100).rounded())
                let shop = Int((min(Balance.calloutStorePenaltyCap, store.calloutPackPenalty(callout) * Balance.calloutStoreShare) * 100).rounded())
                Text("Now: pack sales -\(pack)% ·\u{00A0}store and listings -\(shop)%").font(.caption.monospacedDigit()).foregroundStyle(Theme.orange)
                if store.hasAccount {
                    Text("At the end: about \(store.calloutLossPreview(callout).formatted()) followers leave.")
                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.orange)
                }
            }
        }
    }

    /// How much of the claim is true, in words.
    private var strength: String {
        let legit = store.calloutLegit(callout)
        return legit >= 0.9 ? "the claim is true" : legit >= 0.6 ? "the claim is mostly true"
            : legit >= 0.4 ? "the claim is half true" : "the claim is weak"
    }
}

/// The influencers who joined the attack, and those who defended the player.
struct CalloutCrowd: View {
    let callout: Callout

    var body: some View {
        if !callout.attackers.isEmpty { line("Attack", callout.attackers, .red) }
        if !callout.allies.isEmpty { line("Defense", callout.allies, Theme.green) }
    }

    private func line(_ title: String, _ ids: [String], _ color: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Tag(text: title.uppercased(), color: color)
            Text(ids.map { Influencer.id($0)?.name ?? $0 }.joined(separator: ", ")).font(.caption)
        }
    }
}

/// A rumor: the warning before a callout, the days left, the way to fix the cause, and the perk that buries it.
struct RumorBanner: View {
    @Environment(GameStore.self) private var store
    let rumor: CalloutRumor
    @State private var result: String?

    var body: some View {
        let fix = store.rumorFix(rumor)
        let days = max(0, rumor.dueDay - store.day)
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "ear.trianglebadge.exclamationmark").foregroundStyle(Theme.orange)
                Text("Rumor ·\u{00A0}\(rumor.type.label)").font(.subheadline.weight(.semibold))
                Spacer()
                Tag(text: days == 0 ? "TONIGHT" : "\(days) \(days == 1 ? "DAY" : "DAYS")", color: Theme.orange)
            }
            Text(rumor.text).font(.subheadline)
            Text(fix.detail).font(.caption).foregroundStyle(Theme.muted)
            Button {
                Haptics.tick()
                result = store.fixRumor(rumor.id)
            } label: { Text(fix.label).frame(maxWidth: .infinity) }
                .buttonStyle(.borderedTap)
                .tint(Theme.orange)
                .disabledWhy(fix.block)
            if let owner = store.buryRumorOwner {
                Button {
                    Haptics.tick()
                    result = store.buryRumor(rumor.id)
                } label: { Text("\(owner.name) buries it ·\u{00A0}\(money(store.buryRumorFee))").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedTap)
                    .disabledWhy(store.buryRumorBlock(rumor))
                Text("The cause stays. It can come out again.").font(.caption).foregroundStyle(Theme.muted)
            }
            if let result { Text(result).font(.caption).foregroundStyle(Theme.cyan) }
        }
        .padding(10)
        .background(Theme.surface)
        .overlay(Rectangle().stroke(Theme.orange))
    }
}
