import SwiftUI

/// The price of one item in a rented space, with a field to change it (Model/RentedSpace.swift).
struct RentalPriceRow: View {
    @Environment(GameStore.self) private var store
    let id: UUID
    let item: RentedItem
    var market: Double? = nil
    @State private var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            priceRow
            CostLine(id, offer: item.price * (1 - item.spot.cut))
        }
    }

    private var priceRow: some View {
        HStack(spacing: 8) {
            Text("Price").font(.caption).foregroundStyle(Theme.muted)
            TextField(money(item.price), text: $text)
                .keyboardType(.decimalPad)
                .font(.subheadline.monospaced())
                .frame(width: 90)
                .textFieldStyle(.roundedBorder)
            Button("Set") {
                if let value = Double(text.replacingOccurrences(of: "$", with: "")), value > 0 {
                    store.setRentalPrice(id, value)
                    text = ""
                }
            }
            .buttonStyle(PillStyle())
            .disabled(Double(text.replacingOccurrences(of: "$", with: "")) == nil)
            if let market, market > 0 {
                Text("\(Int((item.price / market * 100).rounded()))% of mkt").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
        }
    }
}

/// A rented space on the host's screen: rent it, stock it, or open the full screen.
struct RentalBox: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    let spot: RentSpot
    /// True inside the store run cover, where the nav stack is not there.
    var inRun = false
    @State private var stocking = false

    var body: some View {
        DetailBox(title: spot == .booth ? "Rent a booth" : "Rent a showcase") {
            if let r = store.rental(spot) {
                Text("\(store.rentedCount(spot)) of \(spot.room) spaces used ·\u{00A0}rent \(money(spot.rent)) on \(GameCalendar.date(r.nextRentDay).text)")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                Text("Sold \(r.sold) for \(money(r.revenue)) so far.").font(.caption).foregroundStyle(Theme.muted)
                HStack {
                    Button("Stock items") { stocking = true }
                        .buttonStyle(.borderedTap)
                        .disabled(store.restockBlock(spot) != nil)
                    if !inRun { ZoomLink(to: .rentals) { Text("Prices and items") }.buttonStyle(.borderedTap) }
                }
                if let block = store.restockBlock(spot) { Text(block).font(.caption).foregroundStyle(Theme.muted) }
            } else {
                Text(RentalTerms.text(spot)).font(.caption).foregroundStyle(Theme.muted)
                Button("Rent ·\u{00A0}\(money(spot.rent)) for 4 weeks") { store.rent(spot) }
                    .primaryButton()
                    .disabled(store.rentBlock(spot) != nil)
                if let block = store.rentBlock(spot) { Text(block).font(.caption).foregroundStyle(Theme.orange) }
            }
        }
        .sheet(isPresented: $stocking) { RentalStockSheet(spot: spot) }
    }
}

enum RentalTerms {
    static func text(_ spot: RentSpot) -> String {
        let what = spot.holdsSealed ? "\(spot.room) items, sealed product too" : "\(spot.room) cards or slabs"
        let buyers = spot == .booth ? "Casual buyers and collectors, more on weekends." : "Players and collectors walk in to the shop."
        return "Room for \(what). You set each price, and the host takes \(Int(spot.cut * 100))% of a sale. The rent is due every 4 weeks, even with no sales. An unpaid rent ends the rental. \(buyers)"
    }
}

/// Picks items in hand to put in a space. They go in at their market price.
struct RentalStockSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let spot: RentSpot
    @State private var picked: Set<UUID> = []

    var body: some View {
        let rows = store.rentableRows(spot).sorted(byKey: { store.seenPrice(ofItem: $0.id, market: $0.market) }, by: >)
        let room = spot.room - store.rentedCount(spot)
        NavigationStack {
            List {
                Section {
                    Text("\(room) spaces free. Each item goes in at its market price. Change a price later from any place.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                ForEach(rows, id: \.id) { row in
                    Button {
                        if picked.contains(row.id) { picked.remove(row.id) } else if picked.count < room { picked.insert(row.id) }
                    } label: {
                        HStack {
                            Image(systemName: picked.contains(row.id) ? "checkmark.circle.fill" : "circle").foregroundStyle(Theme.cyan)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(row.name).font(.subheadline).lineLimit(1)
                                CostLine(row.id)
                            }
                            Spacer()
                            Text(quoteText(store.seenPrice(ofItem: row.id, market: row.market), spread: store.quoteSpread(ofItem: row.id))).font(.caption.monospaced()).foregroundStyle(Theme.muted)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .listRowBackground(Theme.surface)
            }
            .navyForm()
            .navigationTitle("Stock \(spot == .booth ? "the booth" : "the showcase")")
            .navigationBarTitleDisplayMode(.inline)
            .hintBar(picked.isEmpty ? "Pick at least one item." : nil)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Put \(picked.count) in") {
                        store.placeInRental(picked, spot: spot)
                        dismiss()
                    }
                    .disabled(picked.isEmpty)
                }
            }
        }
    }
}

/// Every rented space: the terms, the items, and their prices (docs/proposals/early-game.md, section 1).
struct RentalsView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @State private var endSpot: RentSpot?
    @State private var tripMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text("Rent selling space in someone else's shop before you have your own. Sign up and move items at the place. Change a price from anywhere.")
                    .font(.caption).foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                ForEach(RentSpot.all, id: \.self) { spot in
                    DetailBox(title: spot.title) {
                        if let r = store.rental(spot) {
                            Text("\(store.rentedCount(spot)) of \(spot.room) spaces ·\u{00A0}rent \(money(spot.rent)) on \(GameCalendar.date(r.nextRentDay).text) ·\u{00A0}cut \(Int(spot.cut * 100))%")
                                .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                            Text("Sold \(r.sold) for \(money(r.revenue)) since \(GameCalendar.date(r.startDay).text).").font(.caption).foregroundStyle(Theme.muted)
                            ForEach(store.rentedRows(spot).sorted(byKey: { store.seenPrice(ofItem: $0.id, market: $0.market) }, by: >)) { row in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(row.name).font(.subheadline).lineLimit(1)
                                        Spacer()
                                        Text("mkt \(quoteText(store.seenPrice(ofItem: row.id, market: row.market), spread: store.quoteSpread(ofItem: row.id)))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                                    }
                                    HStack {
                                        RentalPriceRow(id: row.id, item: row.item, market: store.seenPrice(ofItem: row.id, market: row.market))
                                        Spacer()
                                        if store.restockBlock(spot) == nil {
                                            Button("Take back") { store.takeFromRental([row.id], spot: spot) }
                                                .buttonStyle(PillStyle())
                                        }
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                            if let block = store.restockBlock(spot) { Text(block + ".").font(.caption).foregroundStyle(Theme.muted) }
                            if store.restockBlock(spot) == nil {
                                Button("End the rental") { endSpot = spot }
                                    .buttonStyle(.borderedTap)
                                    .tint(Theme.orange)
                            }
                        } else {
                            Text(RentalTerms.text(spot)).font(.caption).foregroundStyle(Theme.muted)
                            if store.rentNeedsTrip(spot) {
                                goButton(spot)
                            } else {
                                Text(store.rentBlock(spot) ?? "Rent it from the stop at \(spot.host.rawValue).").font(.caption).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Rented space")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("End the rental at \(endSpot?.title ?? "this stop")?", isPresented: Binding(isPresent: $endSpot), titleVisibility: .visible, presenting: endSpot) { spot in
            Button("End the rental", role: .destructive) { store.endRental(spot) }
            Button("Cancel") {}
        } message: { spot in
            Text("\(store.rentedCount(spot)) items come home. You stop paying \(money(spot.rent)) rent every 4 weeks.")
        }
    }
}


extension RentalsView {
    /// A button that drives to the host, with the trip time. The store run opens there, and the rent box shows in it.
    fileprivate func goButton(_ spot: RentSpot) -> some View {
        let shop = spot.host
        let d = store.drive(from: store.location, to: .store(shop), hour: store.data.hour, knowsEvents: store.hasUpgrade(.routePlanner))
        let block = store.departureBlock(to: .store(shop))
        return VStack(alignment: .leading, spacing: 4) {
            ZoomButton(action: {
                if store.startStoreTrip(to: shop) {
                    tripMessage = nil
                    nav.storeRun = StoreRunSession()
                } else {
                    tripMessage = block ?? "You cannot go now."
                }
            }) {
                Text("Go to \(shop.rawValue) ·\u{00A0}\(Int(d.minutes.rounded())) min").frame(maxWidth: .infinity)
            }
            .primaryButton()
            .disabled(block != nil)
            if let reason = block ?? tripMessage { Text(reason).font(.caption).foregroundStyle(Theme.orange) }
        }
    }
}
