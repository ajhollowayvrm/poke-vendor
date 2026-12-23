import SwiftUI

/// The pile of a rip that waits for its giveaway post, on the social hub (docs/58-social-giveaway.md).
struct EpisodePileCard: View {
    @Environment(GameStore.self) private var store
    let pile: EpisodePile
    @State private var posting = false
    @State private var confirmKeep = false

    var body: some View {
        let cards = store.episodeCards(pile)
        let block = store.episodeGiveawayBlock(pile)
        DetailBox(title: "Episode giveaway to post") {
            HStack {
                Text(pile.name).font(.subheadline.weight(.semibold))
                Spacer()
                if let deadline = pile.deadline {
                    Text(deadline == store.day ? "Post today" : "Post by day \(deadline + 1)")
                        .font(.caption.monospacedDigit()).foregroundStyle(deadline == store.day ? Theme.orange : Theme.cyan)
                }
            }
            Text("\(GameStore.episodeContents(cards: cards.count, bulk: pile.bulk)) ·\u{00A0}\(money(store.episodeValue(pile)))")
                .font(.caption.monospacedDigit())
            Text(pile.promised
                 ? "You promised it to your viewers. A missed post costs trust, and a card that you keep may come out."
                 : "No promise yet. You can keep any card with no cost until the post is up.")
                .font(.caption).foregroundStyle(Theme.muted)
            Button("Post the giveaway") { posting = true }
                .buttonStyle(.borderedProminent)
                .tint(Theme.cyan)
                .disabled(block != nil)
                .accessibilityIdentifier("episodePost")
            if let block { Text(block).font(.caption2).foregroundStyle(Theme.muted) }
            Button("Keep everything") {
                if pile.promised { confirmKeep = true } else { store.keepEpisodePile(pile.ripID) }
            }
            .buttonStyle(PillStyle())
            .tint(Theme.orange)
            .confirmationDialog("Keep everything?", isPresented: $confirmKeep, titleVisibility: .visible) {
                Button("Keep everything", role: .destructive) { store.keepEpisodePile(pile.ripID); Haptics.loss() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You promised these cards. Your viewers may notice.")
            }
        }
        .sheet(isPresented: $posting) { EpisodeGiveawaySheet(rip: pile.ripID) }
    }
}

/// The post of an episode giveaway: one winner or many winners, and what each costs.
struct EpisodeGiveawaySheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let rip: UUID
    @State private var many = false

    var body: some View {
        NavigationStack {
            List {
                if let pile = store.episodePile(rip: rip) {
                    let cards = store.episodeCards(pile)
                    let plan = store.episodePlan(pile, many: many)
                    Section {
                        Picker("Winners", selection: $many) {
                            Text("One winner").tag(false)
                            Text("Many winners").tag(true)
                        }
                        .pickerStyle(.segmented)
                        .disabled(cards.count < 2)
                    } footer: {
                        Text(many
                             ? "Each hit goes to a different winner, and the bulk goes with the first package. You pay postage and supplies for each. Entries rise by \(Int((Balance.manyWinnersEntries - 1) * 100))%, and fewer hunters unfollow."
                             : "Everything goes to one winner in one package.")
                    }
                    .listRowBackground(Theme.surface)
                    Section {
                        LabeledContent("Prize", value: "\(GameStore.episodeContents(cards: cards.count, bulk: pile.bulk)) · \(money(store.episodeValue(pile)))")
                        LabeledContent("Winners", value: "\(plan.winners)")
                        LabeledContent("Total postage", value: "about \(money(plan.postage))")
                        LabeledContent("Draw", value: "End Day on day \(plan.endDay + 1)")
                        LabeledContent("Hunters that unfollow", value: "about \(Int(plan.hunterShare * 100))%")
                    } footer: {
                        if !store.allGiveaways.isEmpty {
                            Text("\(store.allGiveaways.count) giveaway\(store.allGiveaways.count == 1 ? " runs" : "s run") now. This one reaches \(Int((store.giveawayRunningFactor * 100).rounded()))% as far.")
                                .foregroundStyle(Theme.orange)
                        }
                    }
                    .listRowBackground(Theme.surface)
                }
            }
            .navyForm()
            .navigationTitle("Episode giveaway")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    if store.startEpisodeGiveaway(rip, many: many) != nil { Haptics.hit() }
                    dismiss()
                } label: {
                    Label("Post the giveaway", systemImage: "gift").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.cyan)
                .disabled(store.episodePile(rip: rip).map { store.episodeGiveawayBlock($0) != nil } ?? true)
                .padding(16)
                .pinnedFooter()
            }
        }
        .walkerMarker("sheet:episodeGiveaway")
    }
}
