import SwiftUI

/// The back room of the player's store (Model/StoreBackRoom.swift, docs/64-store-back-room-and-upgrades.md): the space
/// and its tiers, a stop at the store, and the player's own items, in and out.
struct BackRoomView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                spaceBox
                visitBox
                if store.hasBackRoom {
                    group(title: "Your items in the back room", sealed: store.stockroomItems.sealed, cards: store.stockroomItems.cards,
                          move: "Take home", second: "To shelf") { store.moveItems($0, to: .home) } secondAction: { store.moveItems($0, to: .floor) }
                    if store.atStoreToday {
                        let home = homeItems
                        group(title: "At home", sealed: home.sealed, cards: home.cards, move: "Move in") { store.moveItems($0, to: .backRoom) }
                        if store.atStorageToday {
                            let unit = unitItems
                            group(title: "In your storage unit", sealed: unit.sealed, cards: unit.cards, move: "Move in") { store.moveItems($0, to: .backRoom) }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Back room")
        .navigationBarTitleDisplayMode(.inline)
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

    // MARK: - Items

    private var homeItems: (cards: [OwnedCard], sealed: [SealedItem]) {
        ((store.data.raw + store.data.slabs).filter { $0.status == nil && !$0.inCollection && $0.onlineListing == nil },
         store.data.sealed.filter { $0.status == nil && !$0.pc && $0.onlineListing == nil })
    }

    private var unitItems: (cards: [OwnedCard], sealed: [SealedItem]) {
        ((store.data.raw + store.data.slabs).filter { $0.status == .inStorage && $0.onlineListing == nil },
         store.data.sealed.filter { $0.status == .inStorage && !$0.pc && $0.onlineListing == nil })
    }

    private struct Row: Identifiable {
        let id: String
        let name: String
        let detail: String
        let ids: [UUID]
        let slug: String
    }

    /// Sealed product stacks by product. Slabs one row each. Raw cards one row for each set.
    private func rows(sealed: [SealedItem], cards: [OwnedCard]) -> [Row] {
        let stacks = Dictionary(grouping: sealed, by: { $0.productID ?? $0.name })
            .map { key, items in Row(id: "s:\(key)", name: items[0].name, detail: "Sealed", ids: items.map(\.id), slug: items[0].setSlug) }
            .sorted { $0.name < $1.name }
        let slabs = cards.filter { $0.grade != nil }.map { c in
            Row(id: c.id.uuidString, name: c.print.name + (c.grade.map { " " + $0.label } ?? ""), detail: "Slab", ids: [c.id], slug: c.setSlug)
        }
        let rawRows = SetLibrary.grouped(cards.filter { $0.grade == nil }, by: \.setSlug).map { group in
            Row(id: "raw:\(group.slug)", name: "\(group.items.count) raw card\(group.items.count == 1 ? "" : "s")", detail: "Raw", ids: group.items.map(\.id), slug: group.slug)
        }
        return stacks + slabs + rawRows
    }

    private func group(title: String, sealed: [SealedItem], cards: [OwnedCard], move: String, second: String? = nil,
                       action: @escaping (Set<UUID>) -> String, secondAction: ((Set<UUID>) -> String)? = nil) -> some View {
        let list = rows(sealed: sealed, cards: cards)
        return DetailBox(title: "\(title) ·\u{00A0}\(sealed.count + cards.count)") {
            if list.isEmpty { Text("Nothing here.").font(.subheadline).foregroundStyle(Theme.muted) }
            if store.atStoreToday, list.count > 1 {
                Button("\(move) all") { _ = action(Set(list.flatMap(\.ids))) }
                    .buttonStyle(.borderedTap)
                    .font(.caption)
            }
            // A plain stack: SetSections keeps the rows lazy in each set group. A LazyVStack here nests lazy stacks, and the last groups stay blank until the page scrolls.
            VStack(alignment: .leading, spacing: 6) {
                SetSections(items: list, list: "backroom.\(title)", slug: \.slug, count: { $0.ids.count }) { row in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.ids.count > 1 && row.detail != "Raw" ? "\(row.name) ×\(row.ids.count)" : row.name).font(.subheadline).lineLimit(1)
                            Text(row.detail + (row.ids.first.flatMap { store.keepTag(store.card($0)?.savedFor ?? store.sealedItem($0)?.savedFor) }.map { " · " + $0 } ?? ""))
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        KeepMenu(ids: Set(row.ids), compact: true)
                        if store.atStoreToday {
                            if let second, let secondAction, store.canStock(Set(row.ids)) {
                                Button(second) { _ = secondAction(Set(row.ids)) }.buttonStyle(PillStyle())
                            }
                            Button(move) { _ = action(Set(row.ids)) }.buttonStyle(PillStyle())
                        }
                    }
                }
            }
        }
    }
}
