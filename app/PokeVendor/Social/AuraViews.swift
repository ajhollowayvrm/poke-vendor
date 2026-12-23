import SwiftUI

// The aura strip of the Hub and the aura sheet (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 6, UI). Each number
// comes from `auraValue` and `auraParts` (Model/Auras.swift), which `auraMultiplier` also uses.

private func auraColor(_ axis: AuraAxis, _ value: Double) -> Color {
    (value > 0) != axis.positiveIsBad ? Theme.green : Theme.orange
}

/// The auras that apply today, on the Hub: one chip for each axis with a total, and the days left. It shows nothing
/// with no aura.
struct AuraStrip: View {
    @Environment(GameStore.self) private var store
    @State private var open = false

    var body: some View {
        let auras = store.activeAuras
        if !auras.isEmpty {
            let totals = store.auraTotals
            let days = auras.map { store.auraDaysLeft($0) }.max() ?? 0
            Button {
                Haptics.tap(.light)
                open = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles").font(.caption).foregroundStyle(Theme.cyan)
                    if totals.isEmpty {
                        Text("Aura: no effect today").font(.caption).foregroundStyle(Theme.muted)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(totals, id: \.axis) { total in
                                    Tag(text: "\(total.axis.label) \(AuraAxis.percent(total.value))", color: auraColor(total.axis, total.value))
                                }
                            }
                        }
                    }
                    Spacer(minLength: 4)
                    Text("\(days) day\(days == 1 ? "" : "s")").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    Image(systemName: "chevron.right").font(.caption2).foregroundStyle(Theme.muted)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .framed()
                .contentShape(Rectangle())
            }
            .buttonStyle(RowPressStyle())
            .accessibilityLabel(label(totals, days: days))
            .sheet(isPresented: $open) { AuraSheet() }
        }
    }

    private func label(_ totals: [(axis: AuraAxis, value: Double)], days: Int) -> String {
        let parts = totals.map { "\($0.axis.label) \(AuraAxis.percent($0.value))" }.joined(separator: ", ")
        return "Aura. \(parts.isEmpty ? "No effect today" : parts). \(days) days left. Open the details."
    }
}

/// Each source, each axis, and the stacked total.
struct AuraSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(GameStore.self) private var store

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    totals
                    ForEach(store.activeAuras, id: \.influencerID) { source($0) }
                    DetailBox(title: "The rules") {
                        Text("An aura starts at a collab or a promotion. It loses strength each day. A higher tier and a better relationship make it stronger.")
                        Text("On one axis, the strongest source counts in full, the second counts 50%, and the third counts 25%. No axis goes past \(AuraAxis.percent(Balance.auraClamp)) or \(AuraAxis.percent(-Balance.auraClamp)).")
                        Text("A new collab with the same creator starts their aura again. It does not add. A scandal of a creator turns their good effects into bad effects.")
                    }
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Aura")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.large])
    }

    private var totals: some View {
        DetailBox(title: "Total today") {
            ForEach(AuraAxis.allCases, id: \.self) { axis in
                let parts = store.auraParts(axis)
                let value = store.auraValue(axis)
                if !parts.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(axis.label).font(.subheadline.weight(.semibold))
                            Spacer()
                            Text(AuraAxis.percent(value)).font(.subheadline.monospacedDigit().weight(.semibold))
                                .foregroundStyle(abs(value) < 0.005 ? Theme.muted : auraColor(axis, value))
                        }
                        Text(axis.detail).font(.caption).foregroundStyle(Theme.muted)
                        ForEach(parts) { part in
                            HStack {
                                Text(Influencer.id(part.influencerID)?.name ?? part.influencerID)
                                Spacer()
                                Text(String(format: "%+.1f%% × %.0f%%", part.value * 100, part.share * 100))
                            }
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(part.share > 0 ? Theme.text : Theme.muted)
                        }
                        let sum = parts.reduce(0) { $0 + $1.counted }
                        if abs(sum) > Balance.auraClamp {
                            Text("The sum is \(String(format: "%+.1f%%", sum * 100)). The limit holds it at \(AuraAxis.percent(value)).")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                    .padding(.vertical, 3)
                }
            }
            if AuraAxis.allCases.allSatisfy({ store.auraParts($0).isEmpty }) {
                Text("No aura has an effect today.").font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    private func source(_ aura: ActiveAura) -> some View {
        let person = Influencer.id(aura.influencerID)
        let left = store.auraDaysLeft(aura)
        return DetailBox(title: "\(person?.name ?? aura.influencerID) · \(aura.source.label)") {
            HStack {
                Text("\(left) of \(aura.endDay - aura.startDay) days left").font(.caption).foregroundStyle(Theme.muted)
                Spacer()
                Text("Strength \(Int((store.auraStrength(aura) * 100).rounded()))%").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            ForEach(AuraAxis.allCases.filter { aura.effects[$0] != nil }, id: \.self) { axis in
                let value = store.auraValue(aura, axis)
                HStack {
                    Text(axis.label).font(.caption)
                    Spacer()
                    Text(String(format: "%+.1f%%", value * 100)).font(.caption.monospacedDigit())
                        .foregroundStyle(value == 0 ? Theme.muted : auraColor(axis, value))
                }
            }
            if store.auraWaits(aura), let needs = person?.auraNeeds {
                Text("This aura applies only at a relationship of \(needs) or more.").font(.caption).foregroundStyle(Theme.orange)
            }
            if aura.flipped == true {
                Text("A scandal turned the good effects of this aura into bad effects.").font(.caption).foregroundStyle(Theme.orange)
            }
        }
    }
}
