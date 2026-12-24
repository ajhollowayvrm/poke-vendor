import SwiftUI

/// "Record today's episode" on a daily series: the player picks sealed product from Inventory, and the rip records for
/// this series (docs/32-short-form-video.md, Record today's episode). The last pack's summary posts the episode.
struct RecordEpisodeSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let format: SeriesFormat
    /// The master set challenge to record for. Nil with several challenges: the sheet asks.
    var challenge: UUID?
    /// Runs after the sheet closes, with the items to rip, whether the rip is Hits only, and the challenge.
    /// The last value is true when the player promised to give away everything.
    let onRecord: ([SealedItem], Bool, UUID?, Bool) -> Void
    @State private var giveAll = false
    /// The P&L challenge can record a Hits only rip. The episode posts at full quality.
    @State private var hitsOnly = false
    /// How many of each stack the player picked.
    @State private var picked: [String: Int] = [:]
    /// The master set challenge that the sheet records for.
    @State private var chosenChallenge: UUID?

    /// One row for each product: the free copies, cheapest join first.
    private struct Stack: Identifiable {
        let id: String
        let name: String
        let image: String?
        let items: [SealedItem]
    }

    /// The challenges that can record today.
    private var challenges: [ShortSeries] { store.masterSetChallenges.filter { $0.lastEpisodeDay != store.day } }
    private var challengeID: UUID? { chosenChallenge ?? challenge ?? challenges.first?.id }

    private var series: ShortSeries? {
        format == .masterSet ? challengeID.flatMap(store.series(id:)) : store.series(format)
    }

    /// Wheel mode: the series is in wheel mode, so the sheet shows the spin and lists only the products that count.
    private var wheel: Bool { series.map(store.isWheel) ?? false }
    /// A master set challenge lists only the products that count for it, in wheel mode or not.
    private var counting: Bool { wheel || format == .masterSet }
    private var spin: WheelSpin? { series.flatMap(store.currentSpin) }
    private var wheelSets: Set<String> {
        guard let series else { return [] }
        return format == .masterSet ? store.challengeSets(series) : store.wheelSets(series, spin)
    }

    /// The packs that count in the items picked.
    private var pickedPacks: Int { chosen.reduce(0) { $0 + store.wheelPackCount($1, sets: wheelSets) } }

    /// The card of a Chase a Card hunt: the sheet lists only product that can pull it.
    private var target: ChaseTarget? { format == .chase ? series?.chase?.target : nil }

    /// Sealed items that can be in the rip: no status, not in the PC. For the P&L challenge, only items that are in
    /// it or can join it.
    private var stacks: [Stack] {
        let sets = wheelSets
        let free = store.data.sealed.filter { $0.status == nil && !$0.setAside }
            .filter { format != .pnl || store.isChallengeItem($0.id) || store.challengeBlock($0.id) == nil }
            .filter { !counting || store.wheelPackCount($0, sets: sets) > 0 }
            .filter { item in target.map { ChasePool.canPull(item, $0) } ?? (format != .chase) }
        let groups = Dictionary(grouping: free) { "\($0.productID ?? $0.setSlug)|\($0.name)" }
        return groups.map { key, items in
            Stack(id: key, name: items[0].name, image: SetLibrary.product(items[0].productID)?.image,
                  items: items.sorted { cost($0) < cost($1) })
        }
        .sorted { $0.name < $1.name }
    }

    /// What an item adds to the challenge costs: what the player paid. Zero outside the P&L challenge, and for an item
    /// already in it.
    private func cost(_ item: SealedItem) -> Double {
        format == .pnl && !store.isChallengeItem(item.id) ? store.joinCost(item.id) : 0
    }

    /// Rip till you hit: the episode opens every counting pack in hand, so the sheet picks every product and the player
    /// cannot pick fewer.
    private var everything: Bool { wheel && series?.challengeRules.wheel == .tillHit }

    private var chosen: [SealedItem] {
        everything ? stacks.flatMap(\.items) : stacks.flatMap { Array($0.items.prefix(picked[$0.id] ?? 0)) }
    }

    private var canPromise: Bool { chosen.isEmpty || store.canPromiseEpisode(chosen, formats: [format]) }

    private var total: Double { chosen.reduce(0) { $0 + cost($1) } }

    private var block: String? {
        guard let series else { return "The series ended." }
        if series.lastEpisodeDay == store.day { return "Today's episode is up." }
        if store.burnedOut { return "You burned out. You can record again on \(store.burnoutEndText)." }
        if wheel, !store.wheelReady(series) { return "Spin the wheel first." }
        if chosen.isEmpty { return "Pick something to rip." }
        if format == .coolStuff, chosen.count != 1 { return "Opening Cool Stuff features one item. Pick one." }
        return nil
    }

    var body: some View {
        NavigationStack {
            List {
                if format == .masterSet, challenge == nil, challenges.count > 1 {
                    Section {
                        Picker("Challenge", selection: Binding(get: { challengeID }, set: { chosenChallenge = $0; picked = [:] })) {
                            ForEach(challenges) { Text($0.name).tag(Optional($0.id)) }
                        }
                        .pickerStyle(.menu)
                    } footer: {
                        Text("Pick the challenge to record for. The list shows only the product that counts for it.")
                    }
                    .listRowBackground(Theme.surface)
                }
                if wheel, let series { wheelSection(series) }
                if format == .pnl {
                    Section {
                        Toggle("Hits only", isOn: $hitsOnly)
                    } footer: {
                        Text("One tear opens every pack. Only the hits show. The pulls and the bulk join the challenge at market, as in a normal rip. The episode has full quality.")
                    }
                }
                if format == .ripUntil || format == .coolStuff {
                    Section {
                        Toggle("Give away everything", isOn: $giveAll)
                            .disabled(!canPromise)
                            .accessibilityIdentifier("giveAll")
                    } footer: {
                        Text(canPromise
                             ? "You promise on camera that every card of this rip goes to viewers. The episode reaches \(Balance.episodePromiseReach.formatted()) times as far. Post the giveaway within \(Balance.episodePromiseDays) days."
                             : "Product in the P&L challenge cannot be given away.")
                    }
                    .listRowBackground(Theme.surface)
                }
                Section {
                    if stacks.isEmpty {
                        Text(format == .chase ? "You have no sealed product that can pull the card." : counting ? "You have no sealed product with packs that count." : "You have no sealed product to rip.").foregroundStyle(Theme.muted)
                    }
                    ForEach(stacks) { stack in row(stack) }
                } footer: {
                    Text(everything
                         ? "The rip is Hits only: one tear opens every pack. The episode opens every pack in hand that counts. The cards are yours, and the series counts them."
                         : wheel
                         ? "The rip is Hits only: one tear opens every pack. The cards are yours, and the series counts them. Whole products open. Packs over the wheel lower the quality a little. Fewer packs make a weaker episode."
                         : format == .pnl
                         ? "Items join the challenge before the rip. What you paid for each one is a cost of the challenge. The pulls and the bulk join too, at market."
                         : format == .masterSet
                         ? "The rip is filmed in Normal or Fast mode. Only product with packs that count for the challenge shows here. Each card that fills an empty slot of the binder goes in by itself. Then post the episode from the summary."
                         : format == .chase
                         ? "Only product that can pull the card shows here. The rip is filmed in Normal or Fast mode. When the last pack is done, post the episode from the summary."
                         : format == .coolStuff
                         ? "Pick one sealed item to open on camera. When the last pack is done, post the verdict from the summary: the pulls against the sealed price."
                         : "The rip is filmed in Normal or Fast mode. When the last pack is done, post the episode from the summary.")
                }
            }
            .navyForm()
            .navigationTitle(series?.name ?? format.label)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            // A pinned footer must not cover the last control: the scroll ends 24 pt above it.
            .contentMargins(.bottom, 24, for: .scrollContent)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 6) {
                    if format == .pnl, let series {
                        Text("Spent so far \(money(series.spent)) ·\u{00A0}this rip \(money(total))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Theme.muted)
                    }
                    if wheel, !chosen.isEmpty { Text(packLine).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted) }
                    if let block { Text(block).font(.caption).foregroundStyle(Theme.orange) }
                    Button {
                        let items = chosen
                        dismiss()
                        onRecord(items, format == .pnl && hitsOnly, format == .masterSet ? challengeID : nil, giveAll && canPromise)
                    } label: {
                        Label("Record & Rip\(chosen.isEmpty ? "" : " · \(chosen.count)")", systemImage: "record.circle")
                            .frame(maxWidth: .infinity)
                    }
                    // White text: the black text of `primaryButton` does not show on red, or on the disabled fill.
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .foregroundStyle(.white)
                    .disabled(block != nil)
                }
                .padding(16)
                .pinnedFooter()
            }
        }
    }

    /// For example "5 packs of 8: a weaker episode". A wheel with no number has no match line.
    private var packLine: String {
        let picked = pickedPacks
        guard let needed = spin?.packs, needed > 0 else { return "\(WheelChallenge.packs(picked)) to open: every pack in hand that counts." }
        if picked < needed { return "\(picked) of \(needed) packs: a weaker episode (x\(String(format: "%.2f", max(Balance.wheelMinShare, Double(picked) / Double(needed)))))." }
        if picked > needed { return "\(picked) of \(needed) packs: \(picked - needed) over, -\(String(format: "%.2f", Double(picked - needed) * Balance.wheelOverPack)) quality." }
        return "\(picked) of \(needed) packs: it matches the wheel."
    }

    /// The spin result, the packs in hand that count, and the shortfall.
    private func wheelSection(_ series: ShortSeries) -> some View {
        Section {
            if let spin {
                Text("The wheel says \(store.spinText(series, spin)).").font(.headline).foregroundStyle(Theme.cyan)
                let have = store.wheelPacksInHand(series, spin)
                if spin.packs > 0 {
                    let short = store.wheelShortfall(series, spin)
                    Text("Packs in hand that count: \(have) of \(spin.packs)").font(.caption.monospacedDigit())
                    if short > 0 {
                        Text("\(short) short. Buy packs: a store, a game shop, a show, or an online order. The spin holds until the end of today. Or record fewer packs: the episode is weaker.")
                            .font(.caption).foregroundStyle(Theme.orange)
                    }
                } else {
                    Text("Rip till you hit. The rip opens every pack in hand that counts: \(have)").font(.caption.monospacedDigit())
                }
            } else if store.needsSpin(series) {
                Text("Spin the wheel on the series card first.").foregroundStyle(Theme.orange)
            } else {
                Text("Rip till you hit: the rip opens every pack in hand that counts: \(store.wheelPacksInHand(series, nil)). It finds the first card that fills an empty slot.")
                    .font(.caption)
            }
        }
    }

    private func row(_ stack: Stack) -> some View {
        let n = picked[stack.id] ?? 0
        return HStack(spacing: 12) {
            ProductImage(url: stack.image, setName: stack.name)
                .frame(width: 40, height: 52)
            VStack(alignment: .leading, spacing: 2) {
                Text(stack.name).font(.subheadline).lineLimit(3)
                Text("\(stack.items.count) in Inventory\(counting ? " · \(store.wheelPackCount(stack.items[0], sets: wheelSets)) packs each" : "")\(format == .pnl && n > 0 ? " · \(money(stack.items.prefix(n).reduce(0) { $0 + cost($1) }))" : "")")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            // Opening Cool Stuff features one item: picking one clears the other picks.
            if everything {
                Text("all \(stack.items.count)").font(.subheadline.monospacedDigit()).foregroundStyle(Theme.cyan)
            } else {
                Stepper(value: Binding(get: { picked[stack.id] ?? 0 }, set: { n in
                    if format == .coolStuff, n > 0 { picked = [:] }
                    picked[stack.id] = n
                }), in: 0...(format == .coolStuff ? min(1, stack.items.count) : stack.items.count)) {
                    Text("\(n)").font(.subheadline.monospaced()).foregroundStyle(n > 0 ? Theme.cyan : Theme.muted)
                }
                .fixedSize()
            }
        }
    }
}
