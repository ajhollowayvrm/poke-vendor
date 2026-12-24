import SwiftUI

/// The House Rules screen: the balance values that the player can tune (Model/HouseRules.swift).
struct HouseRulesView: View {
    @Environment(GameStore.self) private var store
    @State private var resetting = false

    var body: some View {
        Form {
            Section {
                Text("A change applies from the next End Day. Starting cash applies to a new run only.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            .listRowBackground(Theme.surface)
            ForEach(HouseRule.Group.allCases) { group in
                Section(group.rawValue) {
                    ForEach(group.rules) { HouseRuleRow(rule: $0) }
                }
                .listRowBackground(Theme.surface)
            }
            Section {
                Button("Reset all", role: .destructive) { resetting = true }
                    .disabled(store.data.houseRules.picked.isEmpty)
            }
            .listRowBackground(Theme.surface)
        }
        .navyForm()
        .confirmationDialog("Reset all House Rules?", isPresented: $resetting, titleVisibility: .visible) {
            Button("Reset all", role: .destructive) { store.resetHouseRules() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Each rule goes back to its default from the next End Day.")
        }
        .navigationTitle("House Rules")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct HouseRuleRow: View {
    @Environment(GameStore.self) private var store
    let rule: HouseRule
    /// The value while the finger moves the slider. The save gets it one time, at the end.
    @State private var drag: Double?

    var body: some View {
        let picked = store.data.houseRules.value(rule)
        let value = drag ?? picked
        let isDefault = abs(value - rule.standard) < 1e-9
        VStack(alignment: .leading, spacing: 6) {
            AdaptiveRow {
                Text(rule.label)
                Spacer(minLength: 0)
                HStack {
                    Text(rule.text(value)).font(.body.monospacedDigit()).foregroundStyle(isDefault ? Theme.text : Theme.cyan)
                    if isDefault {
                        Text("default").font(.caption).foregroundStyle(Theme.muted)
                    } else {
                        Button("Reset") { store.setHouseRule(rule, rule.standard) }.buttonStyle(PillStyle()).font(.caption)
                            .accessibilityLabel("Reset \(rule.label)")
                    }
                }
            }
            if rule.format == .toggle {
                Toggle(rule.label, isOn: Binding(get: { value >= 0.5 }, set: { store.setHouseRule(rule, $0 ? 1 : 0) })).labelsHidden()
            } else {
            Slider(value: Binding(get: { value }, set: { drag = rule.legal($0) }), in: rule.range, step: rule.step) {
                Text(rule.label)
            } onEditingChanged: { editing in
                guard !editing, let final = drag else { return }
                store.setHouseRule(rule, final)
                drag = nil
            }
            }
            Text("\(rule.text(rule.range.lowerBound)) to \(rule.text(rule.range.upperBound)) ·\u{00A0}default \(rule.text(rule.standard))")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }
}
