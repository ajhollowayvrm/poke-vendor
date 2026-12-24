import SwiftUI

/// The products of the catalog that can pull a card, by name.
enum ChaseProducts {
    static func names(_ target: ChaseTarget) -> [String] {
        guard let index = ChasePool.index(of: target) else { return [] }
        return SetLibrary.catalog
            .filter { ChasePool.canPull(packKinds: ChasePool.packKinds($0), slug: target.slug, index: index) }
            .map(\.name)
    }
}

/// The picker of a Chase a Card target: the set first, then the card.
struct ChaseSetList: View {
    let onPick: (ChaseTarget) -> Void
    @State private var search = ""

    var body: some View {
        List {
            ForEach(SetLibrary.index.reversed().filter { ChasePool.setsWithProduct.contains($0.slug) && (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search)) }, id: \.slug) { info in
                NavigationLink(info.name) { ChaseCardList(info: info, onPick: onPick) }
                    .listRowBackground(Theme.surface)
            }
        }
        .navyForm()
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Set")
        .navigationTitle("Pick the set")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The cards of one set that a product can pull, most expensive first.
struct ChaseCardList: View {
    let info: SetInfo
    let onPick: (ChaseTarget) -> Void
    @State private var search = ""
    @State private var rows: [Row] = []

    private struct Row: Identifiable {
        let id: Int
        let card: CardPrint
        let price: Double
        let products: String
    }

    private var shown: [Row] {
        let words = search.split(separator: " ")
        return rows.filter { row in words.allSatisfy { "\(row.card.name) \(row.card.num) \(row.card.rarity) \(row.card.variantShort)".localizedCaseInsensitiveContains($0) } }
    }

    var body: some View {
        List {
            ForEach(shown) { row in
                Button { onPick(ChaseTarget(slug: info.slug, print: row.card)) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(row.card.name).font(.subheadline).foregroundStyle(Theme.text).lineLimit(2)
                            Spacer()
                            Text(money(row.price)).font(.caption.monospacedDigit()).foregroundStyle(Theme.cyan)
                        }
                        Text("\(info.name) ·\u{00A0}\(row.card.rarityName(in: info.slug)) \(row.card.variantShort) ·\u{00A0}#\(row.card.num)")
                            .font(.caption).foregroundStyle(Theme.muted)
                        Text(row.products).font(.caption2).foregroundStyle(Theme.muted).lineLimit(2)
                    }
                }
                .listRowBackground(Theme.surface)
            }
        }
        .navyForm()
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Card")
        .navigationTitle(info.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { load() }
    }

    private func load() {
        guard rows.isEmpty else { return }
        // The products of this set, each with the prints that its packs of this set can give.
        let sources: [(name: String, prints: Set<Int>)] = SetLibrary.catalog.compactMap { product in
            let kinds = ChasePool.packKinds(product).filter { SetLibrary.cardSlug($0) == info.slug }
            guard !kinds.isEmpty else { return nil }
            return (product.name, kinds.reduce(into: []) { $0.formUnion(ChasePool.reachable($1)) })
        }
        rows = SetLibrary.set(info.slug).prints.enumerated().compactMap { index, card -> Row? in
            let names = sources.filter { $0.prints.contains(index) }.map(\.name)
            guard !names.isEmpty else { return nil }
            let more = names.count > 2 ? " +\(names.count - 2) more" : ""
            return Row(id: index, card: card, price: Quotes.price(of: card),
                       products: "\(names.count) product\(names.count == 1 ? "" : "s"): \(names.prefix(2).joined(separator: ", "))\(more)")
        }
        .sorted { $0.price > $1.price }
    }
}
