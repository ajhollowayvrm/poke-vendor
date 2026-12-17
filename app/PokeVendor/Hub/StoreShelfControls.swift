import SwiftUI

/// The shelf price of a slab and the online listing of one item in the player's store, in the item's Status box
/// (docs/22-own-store.md). The parent shows the sell sheet for `sheet`.
struct StoreShelfControls: View {
    @Environment(GameStore.self) private var store
    let id: UUID
    /// The copies that List online too lists: `id` alone, or a quantity of its stack.
    var ids: [UUID] = []
    @Binding var sheet: SellRequest?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let slab = store.data.slabs.first(where: { $0.id == id }) {
                HStack {
                    Text("Shelf price \(money(store.storePrice(card: slab)))").font(.subheadline)
                    Spacer()
                    Menu {
                        Button("Singles price") { store.setSlabPrice(id, nil) }
                        ForEach(Balance.storeSlabPrices, id: \.self) { p in
                            Button(CardStoreView.percent(p)) { store.setSlabPrice(id, p) }
                        }
                    } label: {
                        Text(store.slabPrice(id).map(CardStoreView.percent) ?? "Singles price")
                            .font(.caption.monospacedDigit())
                    }
                }
            }
            if let listing = store.onlineListing(of: id) {
                if let end = listing.auctionEndDay {
                    Text("Also on eBay auction ·\u{00A0}ends day \(end + 1) ·\u{00A0}expected near \(money(listing.price))").font(.subheadline)
                } else {
                    Text("Also listed on \(listing.channel.rawValue) for \(money(listing.price))").font(.subheadline)
                    Text("Day \(store.day - listing.dayListed + 1) of \(Balance.listingDays)\(listing.insured ? " · insured" : "")")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.muted)
                }
                // A running auction cannot come down, as on eBay.
                if listing.auctionEndDay == nil {
                    Button("Remove online listing") { store.removeOnlineListing(id) }
                        .buttonStyle(.borderedTap)
                }
            } else if store.card(id)?.inShowcase == true || store.sealedItem(id)?.inShowcase == true {
                // A store showcase card sells at the store only (Model/Showcase.swift).
                Text("In the store showcase. It sells at the store at its showcase price.").font(.caption).foregroundStyle(Theme.muted)
            } else {
                if let card = (store.data.raw + store.data.slabs).first(where: { $0.id == id }), let web = store.websiteListing(card) {
                    Text("On your website for \(money(web.price))").font(.subheadline)
                    Text("Listing it on TCGplayer or eBay takes it off the website.").font(.caption).foregroundStyle(Theme.muted)
                }
                let list = ids.isEmpty ? [id] : ids
                Button(list.count > 1 ? "List \(list.count) online too" : "List online too") { sheet = SellRequest(ids: Set(list), startAll: false) }
                    .buttonStyle(.borderedTap)
            }
        }
    }
}
