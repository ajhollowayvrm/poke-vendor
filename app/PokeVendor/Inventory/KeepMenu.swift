import SwiftUI

/// The Keep control (docs/70-keep-tags.md): keep an item for grading, or for one contact, or take the tag off. A kept
/// item stays in its list with a tag, and no buyer sees it. `ids` is one item or a stack. `perform` replaces the change,
/// for a screen that must do more, for example a show table that drops the item and ends the visit.
struct KeepMenu: View {
    @Environment(GameStore.self) private var store
    let ids: Set<UUID>
    var perform: ((KeepChoice) -> String)? = nil
    /// A small pill for a list row.
    var compact = false
    @State private var line: String?

    private var first: UUID? { ids.first }

    var body: some View {
        if let first {
            let choice = store.keepChoice(first)
            let canContact = store.keepBlock(first, .contact("")) == nil
            let canGrade = store.keepBlock(first, .grading) == nil
            if choice != .none || canContact || canGrade {
                VStack(alignment: .leading, spacing: 4) {
                    Menu {
                        Button("Not kept") { apply(.none) }
                        if canGrade || choice == .grading { Button("For grading") { apply(.grading) } }
                        if canContact {
                            Section("Save for") {
                                ForEach(store.keepContacts(for: first)) { c in
                                    Button(c.name + (store.keepWant(for: c.id, id: first) != nil ? " · wants it" : "")) { apply(.contact(c.id)) }
                                }
                            }
                        }
                    } label: {
                        if compact {
                            Text(choice == .none ? "Keep" : "Kept")
                        } else {
                            Label(title(choice), systemImage: choice == .none ? "tag" : "tag.fill").frame(maxWidth: .infinity)
                        }
                    }
                    .modifier(KeepButtonStyle(compact: compact))
                    .tint(choice == .none ? Theme.cyan : Theme.orange)
                    if let line { Text(line).font(.caption).foregroundStyle(Theme.muted) }
                }
            }
        }
    }

    private func title(_ choice: KeepChoice) -> String {
        switch choice {
        case .none: "Keep"
        case .grading: "Kept for grading"
        case .contact(let id): "Kept for " + (store.contact(id)?.name ?? "a contact")
        }
    }

    private func apply(_ choice: KeepChoice) {
        let result = perform?(choice) ?? store.keepItems(ids, choice)
        line = result == "Done." ? nil : result
        Haptics.tap()
    }
}

/// Keep what the player buys in this deal: for grading, or for a contact. It applies to the next purchase of the visit.
struct KeepOnBuyRow: View {
    @Environment(GameStore.self) private var store
    let session: ShowSession

    var body: some View {
        let choice = session.keepOnBuy
        Menu {
            Button("Not kept") { session.keepOnBuy = .none }
            Button("For grading") { session.keepOnBuy = .grading }
            Section("Save for") {
                ForEach(store.bookContacts.filter { !$0.kind.isSupplier }.prefix(12)) { c in
                    Button(c.name) { session.keepOnBuy = .contact(c.id) }
                }
            }
        } label: {
            Label(title(choice), systemImage: choice == .none ? "tag" : "tag.fill").frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedTap)
        .tint(choice == .none ? Theme.cyan : Theme.orange)
    }

    private func title(_ choice: KeepChoice) -> String {
        switch choice {
        case .none: "Keep what you buy"
        case .grading: "Keep it for grading"
        case .contact(let id): "Keep it for " + (store.contact(id)?.name ?? "a contact")
        }
    }
}

/// The compact Keep sits on a row next to other pills, so it uses the pill style. The full one is a bordered button.
private struct KeepButtonStyle: ViewModifier {
    let compact: Bool

    func body(content: Content) -> some View {
        if compact { content.buttonStyle(PillStyle()) } else { content.buttonStyle(.borderedTap) }
    }
}
