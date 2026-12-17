import SwiftUI

/// The back room of the player's store (Model/StoreBackRoom.swift, docs/64-store-back-room-and-upgrades.md): the space
/// and its tiers, a stop at the store, and the player's own items, in and out.
struct BackRoomView: View {
    var body: some View {
        // A full inventory screen of the back room: search, sort, filters, select, and every item action (AJ, 2026-12-15).
        InventoryView(area: .backRoom)
    }
}

/// The top of the back room screen: the space and its tiers, and a stop at the store.
struct BackRoomTop: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            spaceBox
            visitBox
        }
    }

    // MARK: - Boxes

    private var spaceBox: some View {
        DetailBox(title: "Space") {
            if store.hasBackRoom {
                let cap = store.backRoomSpaceCapacity
                let used = store.backRoomSpaceUsed
                HStack {
                    Text("\(used) of \(cap) spaces").font(.subheadline.monospacedDigit())
                    Spacer()
                    Text("\(store.backRoomCases.count) store case\(store.backRoomCases.count == 1 ? "" : "s")").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
                SpaceBar(used: used, capacity: cap)
                Text("The store's cases and back stock share the room with your own items. Items here take no space at home and pay no unit rent.")
                    .font(.caption).foregroundStyle(Theme.muted)
            } else {
                Text("Buy the back room on the store's Setup tab.").font(.subheadline).foregroundStyle(Theme.muted)
            }
            // The next tier.
            if let next = [StoreFixture.backRoom, .backRoomShelving, .backRoomRacking, .backRoomAnnex].first(where: { store.cardStore?.has($0) != true }) {
                Button("\(next.name) ·\u{00A0}\(money(next.cost))") { store.buyFixture(next) }
                    .buttonStyle(.borderedTap)
                    .disabledWhy(store.canBuyFixture(next) ? nil : "The business account needs \(money(next.cost)).")
                Text(next.detail).font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    private var visitBox: some View {
        DetailBox(title: "A day at the store") {
            if store.atStoreToday {
                Text("You are at the store today. Move items in and out until the day ends.").font(.subheadline)
            } else {
                Text("Moving items needs a day at the store: the counter, being there, or a stop.").font(.subheadline)
                Button("Stop at the store ·\u{00A0}\(store.driveNote(to: .ownStore)) + \(Int(Balance.backRoomVisitHours * 60)) min") { store.visitBackRoom() }
                    .buttonStyle(.borderedTap)
                    .disabledWhy(store.backRoomVisitBlock)
            }
        }
    }

}
