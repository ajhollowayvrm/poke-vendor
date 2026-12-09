import SwiftUI

/// Pick a contact from the book to find a card (Model/ContactAsks.swift). The list shows the specialty, the interests, and
/// the level. It does not show the fit: reading the contact is the skill.
struct AskContactSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let request: AskRequest
    @State private var filter = ContactFilter()
    @State private var useOwed = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Who can find a \(request.print.name) from \(SetLibrary.set(request.slug).name)?")
                        .font(.subheadline.weight(.semibold))
                    Text("A contact who knows the product answers sooner and finds it more often. A poor choice costs the relationship. The answer can take days, and the request ends on day \(request.deadline + 1).")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                    if store.askableContacts.contains(where: { store.owes($0.id) }) {
                        Toggle("A contact who owes you covers a poor choice for free. The favor is spent only if the choice is poor.", isOn: $useOwed)
                            .font(.caption)
                            .tint(Theme.green)
                    }
                    ContactFilterBar(filter: $filter)
                    let list = store.filtered(store.askableContacts, by: filter)
                    if list.isEmpty {
                        Text(store.askableContacts.isEmpty ? "Your contact book is empty." : "No contact matches.")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                    LazyVStack(spacing: 0) {
                        ForEach(list) { c in row(c) }
                    }
                    .background(Theme.surface)
                    .framed()
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Ask a contact")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }

    private func row(_ c: Contact) -> some View {
        let recent = store.asks.filter { $0.contactID == c.id && store.day - $0.sentDay < 7 }.count
        return Button {
            if store.askContact(c.id, for: request, useOwed: useOwed) != nil { dismiss() }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Image(systemName: c.kind.icon).foregroundStyle(Theme.cyan).frame(width: 18)
                    Text(c.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                    LevelBadge(level: StandingLevel(points: store.points(of: c)))
                    Text(c.specialtyValue.label).font(.caption2.weight(.semibold)).foregroundStyle(Theme.cyan)
                        .padding(.horizontal, 6).padding(.vertical, 2).overlay(Capsule().stroke(Theme.cyan.opacity(0.5)))
                    Spacer()
                }
                Text(c.kind.label + (c.interests.isEmpty ? "" : " ·\u{00A0}Into " + c.interests.map(\.label).joined(separator: ", ")))
                    .font(.caption).foregroundStyle(Theme.muted).lineLimit(2)
                if store.owes(c.id) {
                    Text("Owes you a favor.").font(.caption2.weight(.semibold)).foregroundStyle(Theme.green)
                }
                if recent > 0 {
                    Text("Asked \(recent) time\(recent == 1 ? "" : "s") in the last week.").font(.caption2).foregroundStyle(Theme.muted)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 1) }
        }
        .buttonStyle(RowPressStyle())
    }
}

/// The line under a request that shows the asks the player sent for it.
struct AskStatusLine: View {
    @Environment(GameStore.self) private var store
    let source: AskSource

    var body: some View {
        let asks = store.asks(for: source)
        if !asks.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(asks) { a in
                    let name = store.contact(a.contactID)?.name ?? "A contact"
                    Text(statusText(a, name: name))
                        .font(.caption)
                        .foregroundStyle(Theme.cyan)
                }
            }
        }
    }

    /// What happened to the ask. A found card shows what became of the offer.
    private func statusText(_ a: ContactAsk, name: String) -> String {
        guard a.resolved else { return "Asked \(name). No answer yet." }
        guard a.found else { return "\(name) had no luck." }
        if a.boughtDay != nil { return "\(name) found it. You bought it." }
        guard let offer = store.data.messages.first(where: { $0.askID == a.id }) else { return "\(name) found it." }
        if offer.answered { return "\(name) found it. You said no." }
        return offer.expiresDay < store.day ? "\(name) found it. The offer ended." : "\(name) found it. See the offer in Messages."
    }
}
