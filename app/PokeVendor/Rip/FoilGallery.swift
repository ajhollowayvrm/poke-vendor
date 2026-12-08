#if DEBUG
import SwiftUI

/// Screenshot aid: `-foils <page> [roll pitch]` shows one real card for each finish, 6 to a page, at a fixed tilt
/// (the simulator has no motion). It replaces the game screen.
struct FoilGallery: View {
    let page: Int
    let tilt: (Double, Double)
    @State private var samples: [(CardFinish.Kind, CardPrint)] = []

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(Array(samples.dropFirst(page * 6).prefix(6).enumerated()), id: \.offset) { _, sample in
                    VStack(spacing: 2) {
                        CardFace(card: RipCard(print: sample.1, energy: nil))
                            .aspectRatio(63.0 / 88.0, contentMode: .fit)
                        Text(String(describing: sample.0)).font(.caption.bold())
                        Text("\(sample.1.name) ·\u{00A0}\(sample.1.rarity) ·\u{00A0}\(sample.1.variant)").font(.system(size: 8)).lineLimit(1)
                    }
                }
            }
            .padding(8)
        }
        .background(Color.black)
        .task {
            Motion.shared.roll = tilt.0
            Motion.shared.pitch = tilt.1
            var found: [CardFinish.Kind: CardPrint] = [:]
            for info in SetLibrary.index.reversed() {
                for p in SetLibrary.set(info.slug).prints where p.image != nil {
                    let kind = CardFinish.of(p).kind
                    if kind != .none, found[kind] == nil { found[kind] = p }
                }
                if found.count >= 28 { break }
            }
            samples = found.sorted { $0.key.rawValue < $1.key.rawValue }.map { ($0.key, $0.value) }
            ImageStore.shared.prefetch(samples.compactMap { $0.1.image.flatMap(URL.init(string:)) }, upright: true)
        }
    }
}
#endif
