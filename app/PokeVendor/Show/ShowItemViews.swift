import SwiftUI

struct ItemLine: View {
    @Environment(GameStore.self) private var store
    let item: ShowItem
    /// False on the store's own screen, where every item is store stock.
    var storeTag = true
    /// The copies in a stack. More than 1 puts a count badge on the image.
    var count = 1
    /// What the player gets for one copy on this screen. It shows the gain or the loss.
    var offer: Double? = nil

    var body: some View {
        HStack(spacing: 10) {
            ItemImage(item: item).frame(width: 34, height: 47)
                .overlay(alignment: .bottomTrailing) { CountBadge(count: count).offset(x: 8, y: 4) }
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(item.name).font(.subheadline).lineLimit(2)
                    if item.pc || item.showcase { Tag(text: item.showcase ? "DISPLAY CASE" : "PC", color: Theme.green) }
                    // Store stock away from the store: it goes back unsold, and its sale pays the business (docs/42).
                    if storeTag, item.fromStore, store.counterSession == nil { Tag(text: "STORE", color: Theme.cyan) }
                    if item.fromStorage == true { Tag(text: item.fromBackRoom == true ? "IN THE BACK ROOM" : "IN STORAGE", color: Theme.orange) }
                }
                if let c = item.condition {
                    RawLooks(condition: c)
                } else {
                    Text(item.detail).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted).lineLimit(1)
                }
                CostLine(item.id, offer: offer)
            }
        }
    }
}

struct ItemImage: View {
    @Environment(GameStore.self) private var store
    let item: ShowItem

    var body: some View {
        Group {
            if item.kind == .sealed {
                // The player's own box: its real packs.
                let owned = store.data.sealed.first { $0.id == item.id && $0.brokenFrom == nil }
                ProductImage(url: item.image, setName: item.name).clipShape(RoundedRectangle(cornerRadius: 3))
                    .looksInside(owned.flatMap { SetLibrary.product($0.productID) }) { owned.map { store.packSlugs(of: $0) } }
            } else {
                CardOrSlab(image: item.image, name: item.name, grade: item.grade, subgrades: item.subgrades, certID: item.id)
            }
        }
    }
}
