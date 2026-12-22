import SwiftUI

/// The choice for new items at a show or a meet: they go on the player's own table, or they stay in hand
/// (docs/20-card-shows.md, Selling to vendors). The choice stays for the next show.
struct NewItemsToggle: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        Toggle("Put new items on my table", isOn: Binding(get: { store.data.settings.newItemsInHand != true },
                                                          set: { store.data.settings.newItemsInHand = $0 ? nil : true; store.save() }))
            .font(.subheadline)
            .tint(Theme.cyan)
    }
}

/// The button that opens the list of new items. It shows when the player has a table and got something at this visit.
struct NewItemsButton: View {
    let session: ShowSession
    @State private var open = false

    var body: some View {
        let items = session.newItems
        if session.hasTable, session.venue.kind != .store, !items.isEmpty {
            let out = items.filter { session.isOut($0.id) }.count
            Button { open = true } label: {
                Label("New items ·\u{00A0}\(out) of \(items.count) on your table", systemImage: "tray.and.arrow.down").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedTap)
            .sheet(isPresented: $open) { NewItemsSheet(session: session) }
            #if DEBUG
            .task {
                // Screenshot aid: `-uishow newitems listopen` opens the list.
                if ProcessInfo.processInfo.arguments.contains("listopen") { open = true }
            }
            #endif
        }
    }
}

/// Every item that the player got at this visit, with a check mark for the ones on the table. A tap moves an item.
struct NewItemsSheet: View {
    @Environment(\.dismiss) private var dismiss
    let session: ShowSession
    @State private var problem: String?

    var body: some View {
        let items = session.newItems
        VStack(spacing: 0) {
            ZStack {
                Text("New items").font(.title3.bold())
                HStack {
                    Spacer()
                    Button("Done") { dismiss() }
                }
            }
            .padding(16)
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    NewItemsToggle()
                    Text("A checked item is on your table, and buyers can see it. The others stay in hand. You can sell each of them to a vendor.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    if let problem { Text(problem).font(.caption.weight(.semibold)).foregroundStyle(Theme.orange) }
                    SetSections(items: items, list: "show.new", slug: \.setSlug) { item in
                        Button {
                            withAnimation { problem = session.setOut(item.id, !session.isOut(item.id)) }
                            Haptics.tap()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: session.isOut(item.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(session.isOut(item.id) ? Theme.cyan : Theme.muted)
                                ItemLine(item: item)
                                Spacer(minLength: 0)
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(quoteText(item.quoted, spread: item.shownSpread ?? 0)).font(.subheadline.monospaced())
                                    if let paid = item.paid {
                                        Text("paid \(money(paid))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                                    }
                                }
                            }
                            .padding(12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
        .background(Theme.background)
    }
}
