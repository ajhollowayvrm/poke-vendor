import SwiftUI

/// The odds of one print run (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 3). All numbers come from the tier data
/// of the run, the same data that makes the draws (Model/OddsEngine.swift).
struct OddsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GameStore.self) private var store
    let runID: UUID
    /// A perk can show the expected value of the unsold units.
    var showUnsoldEV = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if let run = store.packRun(runID) { content(run) } else {
                        Text("This run is not on sale now.").font(.subheadline).foregroundStyle(Theme.muted)
                    }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Odds")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.large])
    }

    @ViewBuilder
    private func content(_ run: PackRun) -> some View {
        let tiers = run.shownTiers
        let shownSize = tiers.reduce(0) { $0 + $1.count }
        DetailBox(title: run.title) {
            row("Price", money(run.price))
            if run.disclosure.showsOdds {
                row("Run", "#\(run.serial) · \(run.size) units\(run.limited ? " · limited" : "")")
                row("Units sold", "\(run.sold) of \(run.size)")
            }
        }
        switch run.disclosure {
        case .none:
            DetailBox(title: "Tiers") {
                Text("This seller does not publish the odds.").font(.subheadline).foregroundStyle(Theme.muted)
            }
        case .tiers:
            DetailBox(title: "Tiers") {
                ForEach(tiers) { tier in row(tier.name, band(tier, run.price)) }
                Text("This seller does not publish the count of each tier.").font(.caption).foregroundStyle(Theme.muted)
            }
        case .fullOdds, .fullOddsLive:
            let live = run.disclosure == .fullOddsLive
            // The left counts are the real counts. A listing that is not honest has no true live count.
            let left = live && run.claimed == nil ? run.remaining : nil
            DetailBox(title: "Tiers") {
                ForEach(Array(tiers.enumerated()), id: \.element.id) { i, tier in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(tier.name).font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("1:\(OddsEngine.oneIn(tier, size: shownSize))").font(.subheadline.monospacedDigit())
                        }
                        HStack {
                            Text(band(tier, run.price))
                            Spacer()
                            if let left, i < left.count {
                                Text("\(left[i]) of \(tier.count) left")
                            } else {
                                Text("\(tier.count) of \(shownSize) units")
                            }
                        }
                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                }
            }
            DetailBox(title: "Expected value") {
                let ev = run.shownEV
                row("One unit of the full run", "\(money(ev * run.price)) · \(percent(ev)) of the price")
                // Perk 8 (Priya): the expected value of the unsold units of any pack (Model/Perks.swift).
                if showUnsoldEV || store.perkActive(.packEV), run.claimed == nil, run.unsold > 0 {
                    let now = run.evUnsold
                    row("One of the unsold units", "\(money(now * run.price)) · \(percent(now)) of the price")
                }
                if let grail = run.grail, run.claimed == nil {
                    Text(grail.text + ".").font(.subheadline.weight(.semibold))
                        .foregroundStyle(grail.remaining > 0 ? Theme.green : Theme.orange)
                }
                Text("The run is finite. A unit that sold does not come back, so 1:\(shownSize) means exactly one unit.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(Theme.muted)
            Spacer()
            Text(value).monospacedDigit().multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }

    private func band(_ tier: PackTier, _ price: Double) -> String {
        "\(money(tier.low * price)) to \(money(tier.high * price))"
    }

    private func percent(_ share: Double) -> String { "\(Int((share * 100).rounded()))%" }
}
