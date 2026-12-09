import SwiftUI

/// The path to an introduction: a contact that owes the player a favor (Model/Introductions.swift).
struct IntroBox: View {
    @Environment(GameStore.self) private var store
    @State private var asking = false

    var body: some View {
        let owing = store.bookContacts.filter { $0.owedFavor == true }
        if !owing.isEmpty {
            DetailBox(title: "Introductions") {
                Text(owing.map(\.name).joined(separator: ", ") + (owing.count == 1 ? " owes" : " owe") + " you a favor. Spend it on an introduction, a free ask, or a hold that does not run out.")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                if store.data.contacts.count >= Balance.maxContacts {
                    Text("Your roster is full. Nobody new can come.").font(.caption2).foregroundStyle(Theme.muted)
                } else if store.introducers.isEmpty {
                    Text("No contact can introduce someone now. Each contact brings one person in 30 days, and only the kinds that their influence allows.")
                        .font(.caption2).foregroundStyle(Theme.muted)
                } else {
                    Button { asking = true } label: { Label("Ask for an introduction", systemImage: "person.badge.plus").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedTap)
                }
            }
            .sheet(isPresented: $asking) { IntroSheet() }
        }
    }
}

/// Pick the contact, then the kind of person. The contact's influence and kind set what is on offer.
struct IntroSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var filter = ContactFilter()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Who can open the door?").font(.subheadline.weight(.semibold))
                    Text("The person always comes. The first meeting can go well or badly. A contact at a higher level and a better reputation make a good meeting more likely.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    ContactFilterBar(filter: $filter)
                    LazyVStack(spacing: 0) {
                        ForEach(store.filtered(store.introducers, by: filter)) { c in row(c) }
                    }
                    .background(Theme.surface)
                    .framed()
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Introduction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }

    private func row(_ c: Contact) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: c.kind.icon).foregroundStyle(Theme.cyan).frame(width: 18)
                Text(c.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                LevelBadge(level: StandingLevel(points: store.points(of: c)))
                Spacer()
            }
            Text("\(c.kind.label) ·\u{00A0}influence \(c.influenceTier) (\(Influence.name(c.influenceTier)))")
                .font(.caption).foregroundStyle(Theme.muted)
            ForEach(store.introducible(by: c), id: \.self) { kind in
                Button {
                    if store.askIntroduction(from: c.id, kind: kind) != nil { dismiss() }
                } label: {
                    Label("Ask for \(kind.label)", systemImage: "person.badge.plus").font(.caption.weight(.semibold)).frame(minHeight: 44)
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 1) }
    }
}
