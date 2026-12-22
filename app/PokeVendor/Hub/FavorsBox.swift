import SwiftUI

/// The favors that contacts ask, and the ones that the player said yes to (Model/ContactFavors.swift).
struct FavorsBox: View {
    @Environment(GameStore.self) private var store
    @State private var result: String?

    var body: some View {
        let open = store.openFavors
        if !open.isEmpty {
            DetailBox(title: "Favors · \(open.count)") {
                ForEach(open) { f in
                    FavorRow(favor: f, result: $result)
                }
                Text("A favor done in time gives +6 and an owed favor. Saying no is safe. A yes that you do not do costs 8.")
                    .font(.caption).foregroundStyle(Theme.muted)
                if let result, !result.isEmpty { Text(result).font(.caption).foregroundStyle(Theme.cyan) }
            }
        }
    }
}

/// One favor: the ask, its last day, and the buttons. FavorsBox and the Inbox show it.
struct FavorRow: View {
    @Environment(GameStore.self) private var store
    let favor: Favor
    @Binding var result: String?

    var body: some View {
        let f = favor
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                Image(systemName: "hand.raised").foregroundStyle(Theme.cyan)
                Text(store.favorText(f)).font(.subheadline)
            }
            Text(f.state == .offered ? "Answer by day \(f.dueDay + 1)" : "Do it by day \(f.dueDay + 1)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(f.dueDay - store.day <= 1 ? Theme.orange : Theme.muted)
            if f.state == .offered {
                AdaptiveRow(spacing: 8) {
                    Button("Yes") { result = store.answerFavor(f.id, yes: true) }
                        .buttonStyle(PillStyle(prominent: true))
                        .tint(Theme.green)
                    Button("No") { result = store.answerFavor(f.id, yes: false) }
                        .buttonStyle(PillStyle())
                }
            } else {
                action(f)
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func action(_ f: Favor) -> some View {
        switch f.kind {
        case .watchTable:
            Text("Visit their table at the show, and tap Watch their table.").font(.caption).foregroundStyle(Theme.muted)
        case .findThis:
            if let card = store.favorCard(f) { CostLine(card.id, offer: min(f.price ?? 0, ShowSession.round(card.market))) }
            Button("Hand over the card ·\u{00A0}\(money(f.price ?? 0))") { result = store.completeFavor(f.id) }
                .buttonStyle(PillStyle(prominent: true))
                .tint(Theme.green)
        case .pickUp:
            Button("Go there ·\u{00A0}\(store.placeName(f.place))") { result = store.completeFavor(f.id) }
                .buttonStyle(PillStyle(prominent: true))
                .tint(Theme.green)
        case .vouch:
            Button("Share a post ·\u{00A0}15 min") { result = store.completeFavor(f.id) }
                .buttonStyle(PillStyle(prominent: true))
                .tint(Theme.green)
        case .lendProduct:
            EmptyView()
        }
    }
}
