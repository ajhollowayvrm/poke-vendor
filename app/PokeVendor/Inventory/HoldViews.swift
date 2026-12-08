import SwiftUI

/// The Hold section (docs/50-hold.md): items that the player holds to wait for a better price. Each row shows the
/// market price on the day the hold started, the market price now, and the change. The header adds them up.
struct HoldSection: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let selecting: Bool
    @Binding var selection: Set<UUID>

    var body: some View {
        let cards = store.onHoldCards
        let sealed = store.onHoldSealed
        let all = store.onHoldItems
        VStack(spacing: 14) {
            if !all.isEmpty { summary(all) }
            VStack(spacing: 0) {
                if cards.isEmpty && sealed.isEmpty {
                    EmptyTab(text: "Nothing is on hold. Select items in Inventory and tap Hold to wait for a better price. "
                                 + "Items on hold stay home, out of the regular tabs. Nothing sells them until you tap Leave hold.")
                }
                FoldAllButton(list: "hold", keys: (cards.isEmpty ? [] : [FoldKey.title("Cards")]) + (sealed.isEmpty ? [] : [FoldKey.title("Sealed")]))
                if !cards.isEmpty {
                    TitledGroup(title: "Cards", count: cards.count, list: "hold") {
                        ForEach(stacks(cards, key: store.stackKey)) { stack in
                            row(stack.ids, route: .card(stack.id)) { CardRow(card: stack.items[0], count: stack.items.count) }
                        }
                    }
                }
                if !sealed.isEmpty {
                    TitledGroup(title: "Sealed", count: sealed.count, list: "hold") {
                        ForEach(stacks(sealed, key: store.stackKey)) { stack in
                            row(stack.ids, route: .sealed(stack.id)) {
                                SealedRow(item: stack.items[0], market: store.seenPrice(of: stack.items[0]), count: stack.items.count,
                                          paid: stack.items.reduce(0) { $0 + $1.paid })
                            }
                        }
                    }
                }
            }
            .background(Theme.surface)
            .framed()
        }
    }

    /// The value at the start of each hold, the value now, and the change.
    private func summary(_ items: [HoldEntry]) -> some View {
        let start = items.reduce(0) { $0 + $1.start }
        let now = items.reduce(0) { $0 + $1.now }
        return HStack(spacing: 0) {
            StatCell(label: "At hold", value: money(start))
            StatCell(label: "Now", value: money(now))
            StatCell(label: "Change", value: HoldChange.text(now - start, share: start > 0 ? (now - start) / start : 0),
                     color: HoldChange.color(now - start))
        }
        .padding(12)
        .background(Theme.surface)
        .framed()
    }

    private func row<Content: View>(_ ids: Set<UUID>, route: AppRoute, @ViewBuilder content: () -> Content) -> some View {
        let chosen = ids.isSubset(of: selection)
        let entries = ids.compactMap { store.holdEntry($0) }
        let start = entries.reduce(0) { $0 + $1.start }
        let now = entries.reduce(0) { $0 + $1.now }
        let since = entries.map(\.since).min() ?? store.day
        return ZoomButton(action: {
            if selecting {
                if chosen { selection.subtract(ids) } else { selection.formUnion(ids) }
            } else {
                nav.path.append(route)
            }
        }) {
            HStack(spacing: 10) {
                if selecting {
                    Image(systemName: chosen ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(chosen ? Theme.cyan : Theme.muted)
                }
                VStack(alignment: .leading, spacing: 6) {
                    content()
                    HStack {
                        Text("Since day \(since + 1) ·\u{00A0}\(money(start)) → \(money(now))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Theme.muted)
                        Spacer()
                        Text(HoldChange.text(now - start, share: start > 0 ? (now - start) / start : 0))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(HoldChange.color(now - start))
                    }
                }
            }
            .padding(12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }
}

/// The change text and color of a hold.
enum HoldChange {
    static func text(_ change: Double, share: Double) -> String {
        let pct = Int((share * 100).rounded())
        return "\(signedMoney(change)) (\(pct >= 0 ? "+" : "")\(pct)%)"
    }

    static func color(_ change: Double) -> Color {
        change > 0.004 ? Theme.green : change < -0.004 ? Theme.orange : Theme.muted
    }
}
