#if DEBUG
import SwiftUI

/// Screenshot aid: `-marks <page>` shows one real card for each rarity mark, 6 to a page, with its flourish. Each one
/// plays again every 4 seconds. It replaces the game screen.
struct MarkGallery: View {
    let page: Int
    @State private var samples: [RipCard] = []
    @State private var round = 0

    static let perPage = 6

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width / 2 * 0.52
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 0), GridItem(.flexible(), spacing: 0)], spacing: 0) {
                ForEach(samples) { card in
                    cell(card, size: CGSize(width: w, height: w * 88 / 63))
                        .frame(height: geo.size.height / 3)
                        .clipped()
                }
            }
        }
        .background(Color(white: 0.08))
        .task {
            samples = Array(Self.all().dropFirst(page * Self.perPage).prefix(Self.perPage))
            ImageStore.shared.prefetch(samples.compactMap(\.imageURL), upright: true)
            try? await Task.sleep(for: .seconds(2))
            while !Task.isCancelled {
                round += 1
                try? await Task.sleep(for: .seconds(4))
            }
        }
    }

    private func cell(_ card: RipCard, size: CGSize) -> some View {
        let burst = HitBurst(card: card, style: card.hitStyle)
        return ZStack {
            if let style = burst.shownStyle {
                HitFlourish(style: style, layer: .back, cardSize: size, start: burst.start)
            }
            CardFace(card: card).frame(width: size.width, height: size.height)
            if let style = burst.shownStyle {
                HitFlourish(style: style, layer: .front, cardSize: size, start: burst.start)
            }
            if let mark = card.rarityMark { RarityMarkView(mark: mark, cardSize: size) }
            Text("\(card.name) · \(card.print?.rarity ?? "") · \(card.familyStyle?.rawValue ?? "no style")")
                .font(.system(size: 8)).foregroundStyle(.white).lineLimit(1)
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .id("\(card.id)\(round)")
    }

    /// One card for each pair of a mark and a flourish.
    private static func all() -> [RipCard] {
        var found: [String: RipCard] = [:]
        for info in SetLibrary.index.reversed() {
            for p in SetLibrary.set(info.slug).prints where p.image != nil {
                let card = RipCard(print: p, energy: nil)
                guard let mark = card.rarityMark else { continue }
                let key = "\(mark.text)|\(card.familyStyle?.rawValue ?? "")"
                if found[key] == nil { found[key] = card }
            }
        }
        let cards = found.sorted { $0.key < $1.key }
        try? cards.map(\.key).joined(separator: "\n").write(to: .documentsDirectory.appending(path: "marks.txt"), atomically: true, encoding: .utf8)
        print("MARKS \(cards.count): \(cards.map(\.key).joined(separator: ", "))")
        return cards.map(\.value)
    }
}
#endif
