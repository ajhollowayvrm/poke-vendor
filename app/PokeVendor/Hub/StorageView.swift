import SwiftUI

/// The storage unit (docs/37-storage.md): the home's space, the rental, and on a visit day, moving items in and out.
struct StorageView: View {
    @Environment(GameStore.self) private var store
    @State private var confirmEnd = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                homeBox
                unitBox
                backRoomLink
                if store.storageSize != nil { visitBox }
                if !shipOrders.isEmpty { shipBox }
                if store.storageSize != nil {
                    itemsBox(title: "In the unit", items: unitItems, move: "Take home", toStore: true) { store.moveItems($0, to: .home) }
                }
                if !storedHolds.isEmpty { holdBox }
                if store.atStorageToday {
                    itemsBox(title: "At home", items: homeItems, move: "Move in") { store.moveItems($0, to: .unit) }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Storage")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Boxes

    /// The back room of the player's store holds items too (Hub/BackRoomView.swift).
    @ViewBuilder private var backRoomLink: some View {
        if let s = store.cardStore {
            DetailBox(title: "Back room at \(s.name)") {
                if store.hasBackRoom {
                    HStack {
                        Text("\(store.backRoomSpaceUsed) of \(store.backRoomSpaceCapacity) spaces").font(.subheadline.monospacedDigit())
                        Spacer()
                    }
                    SpaceBar(used: store.backRoomSpaceUsed, capacity: store.backRoomSpaceCapacity)
                    ZoomLink(to: .backRoom) {
                        Label("Open the back room", systemImage: "shippingbox").font(.subheadline)
                    }
                } else if !store.storeIsBuilt, s.has(.backRoom) {
                    Text("The back room opens when the store's build-out is done.").font(.caption).foregroundStyle(Theme.muted)
                } else {
                    Text("Buy the back room on the store's Setup tab: room for your own items with no unit rent.").font(.caption).foregroundStyle(Theme.muted)
                }
            }
        }
    }

    private var homeBox: some View {
        DetailBox(title: "Home") {
            let used = store.homeSpaceUsed
            HStack {
                Text(store.homeSpaceLimit.map { "\(used) of \($0) spaces" } ?? "\(used) spaces ·\u{00A0}no limit").font(.subheadline.monospacedDigit())
                Spacer()
                if store.homeOverflow > 0 { Tag(text: "\(store.homeOverflow) OVER", color: Theme.orange) }
            }
            if let limit = store.homeSpaceLimit { SpaceBar(used: used, capacity: limit) }
            if store.homeOverflow > 0 {
                Text("Each night you pay \(money(Double(store.homeOverflow) * Balance.clutterFeePerSpace)) for the boxes in the hall and the car: \(money(Balance.clutterFeePerSpace)) a space over the limit.")
                    .font(.caption).foregroundStyle(Theme.orange)
            }
            Text("Sealed product takes its real size. A slab takes \(Balance.slabSpace.formatted()) space, and a raw card \(Balance.rawSpace.formatted()). A big stock of sealed product at home draws thieves.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private var unitBox: some View {
        DetailBox(title: "Storage unit") {
            if let size = store.storageSize {
                HStack {
                    Text("\(size.rawValue) ·\u{00A0}\(money(size.rent)) a month").font(.subheadline)
                    Spacer()
                    Text("\(store.storageUsed) of \(size.capacity)").font(.subheadline.monospacedDigit())
                }
                SpaceBar(used: store.storageUsed, capacity: size.capacity)
                Toggle("Send sealed deliveries here", isOn: Binding(get: { store.data.storage.deliverHere },
                                                                    set: { store.setDeliverToStorage($0) }))
                    .font(.subheadline)
                Text("A delivery goes to the unit when it has room. You still need a visit to take it home.")
                    .font(.caption).foregroundStyle(Theme.muted)
            } else {
                Text("Rent a unit for stock you hold a long time: cases, big boxes, and slabs. It is safe from home theft and water. To move items in or out, you drive there.")
                    .font(.subheadline).foregroundStyle(Theme.muted)
            }
            ForEach(StorageSize.allCases) { size in
                if size != store.storageSize {
                    Button {
                        store.rentStorage(size)
                    } label: {
                        HStack {
                            Text("\(store.storageSize == nil ? "Rent" : "Change to") \(size.rawValue)")
                            Spacer()
                            Text("\(size.capacity) spaces ·\u{00A0}\(money(size.rent)) a month").font(.caption.monospacedDigit())
                        }
                    }
                    .buttonStyle(.borderedTap)
                    .disabledWhy(store.storageUsed > size.capacity ? "Your \(store.storageUsed) items do not fit in \(size.capacity) spaces." : nil)
                }
            }
            if store.storageSize != nil {
                Button("End the rental", role: .destructive) { confirmEnd = true }
                    .buttonStyle(.borderedTap)
                    .tint(.red)
                    .disabled(store.hasItemsInStorage)
                if store.hasItemsInStorage {
                    Text("Empty the unit first.").font(.caption).foregroundStyle(Theme.muted)
                }
            }
        }
        .confirmationDialog("End the rental?", isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("End it", role: .destructive) { store.endStorage() }
            Button("Cancel") {}
        } message: {
            Text("The unit holds \(store.storageUsed) items. You stop paying \(money(store.storageSize?.rent ?? 0)) a month.")
        }
    }

    private var visitBox: some View {
        DetailBox(title: "Visit") {
            if store.atStorageToday {
                Label("You are at the unit today. Move items in and out until the day ends.", systemImage: "checkmark.circle.fill")
                    .font(.subheadline).foregroundStyle(Theme.green)
            } else {
                Button {
                    store.visitStorage()
                } label: {
                    Text("Drive to the unit (\(Int(Balance.storageVisitHours * 60)) min)").frame(maxWidth: .infinity)
                }
                .primaryButton()
                .disabled(store.visitBlock != nil)
                Text(store.visitBlock ?? "Now \(GameStore.clock(store.data.hour)). A visit lets you move items in and out for the rest of the day.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    // MARK: - Items

    /// One row of a list: a stack of the same items.
    private struct Row: Identifiable {
        let id: UUID
        let ids: [UUID]
        let name: String
        let detail: String
        let value: Double
        let spread: Double
        let route: AppRoute
        /// The online listing of a stored item, for its row.
        var listed: String?
    }

    private func rows(sealed: [SealedItem], cards: [OwnedCard]) -> [Row] {
        var out: [Row] = []
        for st in stacks(sealed, key: store.stackKey) {
            let item = st.items[0]
            out.append(Row(id: st.id, ids: st.items.map(\.id), name: item.name,
                           detail: (GameStore.isOnHold(item.status) ? "On hold ·\u{00A0}" : "") + "\(store.space(of: item)) space\(store.space(of: item) == 1 ? "" : "s") each",
                           value: store.seenRealPrice(of: item), spread: item.quoteSpread, route: .sealed(st.id),
                           listed: item.onlineListing.map { "Listed on \($0.channel.rawValue) for \(money($0.price))" }))
        }
        for st in stacks(cards, key: store.stackKey) {
            let card = st.items[0]
            out.append(Row(id: st.id, ids: st.items.map(\.id), name: card.print.name + (card.grade.map { " \($0.label)" } ?? ""),
                           detail: (GameStore.isOnHold(card.status) ? "On hold ·\u{00A0}" : "") + (card.grade == nil ? "Raw" : "Slab"),
                           value: card.seen, spread: card.quoteSpread, route: .card(st.id),
                           listed: card.onlineListing.map { "Listed on \($0.channel.rawValue) for \(money($0.price))" }))
        }
        return out.sorted { $0.value * Double($0.ids.count) > $1.value * Double($1.ids.count) }
    }

    /// The items in the unit that come home on a visit: stored, and on hold there. A sold order ships, so it is not here.
    private var unitItems: [Row] {
        func here(_ status: ItemStatus?) -> Bool { GameStore.isStored(status) && !GameStore.isSoldFromStorage(status) }
        return rows(sealed: store.data.sealed.filter { here($0.status) },
                    cards: (store.data.slabs + store.data.raw).filter { here($0.status) })
    }

    /// The items at home that can go to the unit: no status or on hold at home, and not set aside.
    private var homeItems: [Row] {
        func movable(_ status: ItemStatus?) -> Bool { status == nil || GameStore.freeOrOnHold(status) }
        return rows(sealed: store.data.sealed.filter { movable($0.status) && !$0.setAside },
                    cards: (store.data.slabs + store.data.raw).filter { movable($0.status) && !$0.setAside })
    }

    /// The orders that sold online from the unit and wait for a visit to ship.
    private var shipOrders: [(id: UUID, name: String, due: Int, channel: Listing.Channel)] {
        func order(_ status: ItemStatus?) -> (Int, Listing.Channel)? {
            if case .shipFromStorage(let due, _, let channel) = status { return (due, channel) }
            return nil
        }
        let sealed = store.data.sealed.compactMap { s in order(s.status).map { (s.id, s.name, $0.0, $0.1) } }
        let cards = (store.data.slabs + store.data.raw).compactMap { c in
            order(c.status).map { (c.id, c.print.name + (c.grade.map { " \($0.label)" } ?? ""), $0.0, $0.1) }
        }
        return (sealed + cards).sorted { $0.2 < $1.2 }.map { (id: $0.0, name: $0.1, due: $0.2, channel: $0.3) }
    }

    /// The items on hold in the unit, with their prices, the dearest first.
    private var storedHolds: [HoldEntry] { store.onHoldItems.filter(\.stored) }

    private var shipBox: some View {
        DetailBox(title: "To ship ·\u{00A0}\(shipOrders.count)") {
            ForEach(shipOrders, id: \.id) { o in
                let late = o.due <= store.day
                HStack {
                    Text(o.name).font(.subheadline).lineLimit(1)
                    Spacer()
                    Text("\(o.channel.rawValue) ·\u{00A0}by day \(o.due + 1)").font(.caption.monospacedDigit())
                        .foregroundStyle(late ? Theme.orange : Theme.muted)
                }
            }
            Text(store.atStorageToday ? "Shipped on today's visit." : "Your next visit ships them. After the day shown, the buyer cancels, you pay the money back, and your seller rating takes a hit.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private var holdBox: some View {
        DetailBox(title: "Long-term holds ·\u{00A0}\(storedHolds.count)") {
            ForEach(storedHolds) { e in
                let name = store.card(e.id).map { $0.print.name + ($0.grade.map { " \($0.label)" } ?? "") }
                    ?? store.sealedItem(e.id)?.name ?? ""
                ZoomLink(to: store.card(e.id) != nil ? .card(e.id) : .sealed(e.id)) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(name).font(.subheadline).lineLimit(1)
                            Text("Since day \(e.since + 1)\(e.paid.map { " ·\u{00A0}paid \(money($0))" } ?? "") ·\u{00A0}\(money(e.start)) at hold")
                                .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(money(e.now)).font(.subheadline.monospacedDigit())
                            Text(HoldChange.text(e.change, share: e.changeShare)).font(.caption.monospacedDigit())
                                .foregroundStyle(HoldChange.color(e.change))
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            let start = storedHolds.reduce(0) { $0 + $1.start }, now = storedHolds.reduce(0) { $0 + $1.now }
            Text("Total \(money(start)) at hold → \(money(now)) now ·\u{00A0}\(HoldChange.text(now - start, share: start > 0 ? (now - start) / start : 0))")
                .font(.caption.monospacedDigit()).foregroundStyle(HoldChange.color(now - start))
            Text("No sale path offers an item on hold. Leave the hold on the item to sell it.\(store.atStorageToday ? " Take it home in the unit list." : "")")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private func itemsBox(title: String, items: [Row], move: String, toStore: Bool = false,
                          action: @escaping (Set<UUID>) -> String) -> some View {
        DetailBox(title: "\(title) ·\u{00A0}\(items.reduce(0) { $0 + $1.ids.count })") {
            if items.isEmpty {
                Text("Nothing here.").font(.subheadline).foregroundStyle(Theme.muted)
            }
            if store.atStorageToday, items.count > 1 {
                Button("\(move) all") { _ = action(Set(items.flatMap(\.ids))) }
                    .buttonStyle(.borderedTap)
                    .font(.caption)
            }
            ForEach(items) { row in
                HStack {
                    // A tap on the name opens the item: list it online, or put it on hold.
                    ZoomLink(to: row.route) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.ids.count > 1 ? "\(row.name) ×\(row.ids.count)" : row.name).font(.subheadline).lineLimit(1)
                            Text("\(row.detail) ·\u{00A0}\(quoteText(row.value, spread: row.spread))").font(.caption.monospaced()).foregroundStyle(Theme.muted)
                            if let listed = row.listed { Text(listed).font(.caption).foregroundStyle(Theme.cyan) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    if store.atStorageToday {
                        // On a visit day, an item in the unit can go straight to the player's store (Model/CardStore.swift).
                        if toStore, store.canStock(Set(row.ids)) {
                            Button("To store") { store.moveItems(Set(row.ids), to: .floor) }
                                .buttonStyle(PillStyle())
                        }
                        Button(move) { _ = action(Set(row.ids)) }
                            .buttonStyle(PillStyle())
                    }
                }
            }
        }
    }
}

/// A bar of used space against the capacity.
struct SpaceBar: View {
    let used: Int
    let capacity: Int

    var body: some View {
        GeometryReader { geo in
            let share = capacity > 0 ? min(1, Double(used) / Double(capacity)) : 0
            ZStack(alignment: .leading) {
                Rectangle().fill(Theme.line)
                Rectangle().fill(used > capacity ? Theme.orange : Theme.cyan).frame(width: geo.size.width * share)
            }
        }
        .frame(height: 6)
    }
}
