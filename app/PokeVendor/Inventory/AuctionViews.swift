import SwiftUI

/// The request to consign one slab or sealed item to an auction house.
struct AuctionRequest: Identifiable {
    let id: UUID
}

/// Consign a slab or a sealed item to an auction house (docs/15-selling.md, Auction houses): pick the house and the
/// reserve, see the auction day, the fees, and the expected payout.
struct AuctionConsignSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let cardID: UUID
    @State private var house: AuctionHouse = .fanatics
    @State private var reserveShare: Double?

    /// The item to consign: a slab, or a sealed item.
    private struct Target {
        let name: String
        let market: Double
        let spread: Double
        let sealed: Bool
    }

    private var target: Target? {
        if let card = store.data.slabs.first(where: { $0.id == cardID }) {
            return Target(name: "\(card.print.name) \(card.grade?.label ?? "")", market: card.seenRealPrice, spread: card.quoteSpread, sealed: false)
        }
        if let item = store.data.sealed.first(where: { $0.id == cardID }) {
            return Target(name: item.name, market: store.seenRealPrice(of: item), spread: item.quoteSpread, sealed: true)
        }
        return nil
    }

    private func block(_ h: AuctionHouse) -> String? {
        if let card = store.data.slabs.first(where: { $0.id == cardID }) { return store.auctionBlock(h, card: card) }
        if let item = store.data.sealed.first(where: { $0.id == cardID }) { return store.auctionBlock(h, sealed: item) }
        return "The item is gone."
    }

    var body: some View {
        NavigationStack {
            if let target {
                content(target)
            } else {
                GoneView()
            }
        }
        .presentationDetents([.large])
        .onAppear {
            // Start on the first house that takes the item.
            if let open = AuctionHouse.allCases.first(where: { block($0) == nil }) { house = open }
        }
    }

    private func content(_ t: Target) -> some View {
        let market = t.market
        let block = block(house)
        let fee = store.auctionSellerFee(house, value: market)
        let hammer = store.expectedHammer(house, market: market, sealed: t.sealed)
        let net = hammer * (1 - fee)
        let day = store.nextAuctionDay(house, after: store.day)
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                DetailBox(title: t.sealed ? "The sealed item" : "The slab") {
                    Text(t.name).font(.subheadline.weight(.semibold))
                    Text("Market \(quoteText(market, spread: t.spread))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    CostLine(cardID, offer: net)
                }
                DetailBox(title: "House") {
                    ForEach(AuctionHouse.allCases) { h in
                        let hBlock = self.block(h)
                        Button { house = h } label: {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: house == h ? "largecircle.fill.circle" : "circle")
                                    .foregroundStyle(house == h ? Theme.cyan : Theme.muted)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(h.rawValue).font(.subheadline.weight(.semibold))
                                    Text(h.blurb).font(.caption).foregroundStyle(Theme.muted)
                                    Text("Seller fee \(percent(store.auctionSellerFee(h, value: market))) ·\u{00A0}buyer's premium \(percent(h.buyerPremium)) ·\u{00A0}auction day \(store.nextAuctionDay(h, after: store.day) + 1)")
                                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                                    if let hBlock { Text(hBlock).font(.caption).foregroundStyle(Theme.orange) }
                                }
                                Spacer()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                DetailBox(title: "Reserve") {
                    Picker("Reserve", selection: $reserveShare) {
                        Text("None").tag(Double?.none)
                        ForEach(Balance.auctionReserveShares, id: \.self) { share in
                            Text("\(Int(share * 100))%").tag(Double?.some(share))
                        }
                    }
                    .adaptiveSegmented()
                    Text(reserveShare.map { "It sells only at \(money(market * $0)) or more. If no bid gets there, it comes back, and you pay \(Int(Balance.auctionReserveFee * 100))% of the reserve." }
                         ?? "With no reserve, it sells to the top bid.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                DetailBox(title: "Expected") {
                    HStack(spacing: 0) {
                        StatCell(label: "Hammer", value: money(hammer))
                        StatCell(label: "You get", value: money(net))
                    }
                    Text("The buyers pay the hammer plus the \(percent(house.buyerPremium)) premium, so the premium lowers the bids. The top bid can land about \(Int(Balance.auctionBidSpread * 100))% either way. The house pays \(Balance.auctionPayoutDays) days after the auction. Shipping costs \(money(Balance.auctionShipping)) now. The \(t.sealed ? "item" : "slab") cannot come back before its auction on day \(day + 1).\(t.sealed ? " The house checks the seals when it arrives. A resealed item comes back, and the house refuses you for \(Balance.auctionBanDays) days." : "")")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                Button("Send to \(house.rawValue)") {
                    if t.sealed {
                        store.consignSealedToAuction(cardID, house: house, reserveShare: reserveShare)
                    } else {
                        store.consignToAuction(cardID, house: house, reserveShare: reserveShare)
                    }
                    dismiss()
                }
                .primaryButton()
                .controlSize(.large)
                .frame(maxWidth: .infinity)
                .disabled(block != nil || !store.canAfford(Balance.auctionShipping))
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Auction house")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
    }
}

/// Consign many items at once: the slabs and the sealed items that the house takes, one house, one reserve
/// (docs/69-ui-audit.md, phase 4). The Auctions screen opens it.
struct AuctionConsignManySheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var house: AuctionHouse = .fanatics
    @State private var reserveShare: Double?
    @State private var picked: Set<UUID> = []
    @State private var started = false

    var body: some View {
        NavigationStack {
            // One scan for the list. The rows read it.
            let items = store.auctionCandidates(house)
            let chosen = items.filter { picked.contains($0.id) }
            let shipping = Double(chosen.count) * Balance.auctionShipping
            let day = store.nextAuctionDay(house, after: store.day)
            ScrollView {
                // A plain stack: SetSections keeps the rows lazy in each set group. A LazyVStack here nests lazy stacks, and the last groups stay blank until the page scrolls.
                VStack(alignment: .leading, spacing: 12) {
                    Picker("House", selection: $house) {
                        ForEach(AuctionHouse.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .adaptiveSegmented()
                    Text("\(house.rawValue) takes slabs and sealed product worth \(money(Balance.auctionMinValue)) or more. Its next auction is on day \(day + 1). Shipping costs \(money(Balance.auctionShipping)) for each item, now.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    Text(reserveShare.map { "Reserve \(Int($0 * 100))% of market: an item sells only at that price or more. If no bid gets there, it comes back and you pay \(Int(Balance.auctionReserveFee * 100))% of the reserve." }
                         ?? "No reserve: each item sells to the top bid.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    Picker("Reserve", selection: $reserveShare) {
                        Text("None").tag(Double?.none)
                        ForEach(Balance.auctionReserveShares, id: \.self) { Text("\(Int($0 * 100))%").tag(Double?.some($0)) }
                    }
                    .adaptiveSegmented()
                    if items.isEmpty {
                        Text(store.reputationTier < house.minReputationTier
                             ? "\(house.rawValue) works with \(ReputationTier.names[house.minReputationTier]) sellers and up."
                             : "No slab or sealed item qualifies now. A house takes an item of \(money(Balance.auctionMinValue)) or more that has no other job.")
                            .font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    SetSections(items: items, list: "auction", slug: \.setSlug) { item in
                        let on = picked.contains(item.id)
                        Button {
                            if on { picked.remove(item.id) } else { picked.insert(item.id) }
                            Haptics.select()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: on ? "checkmark.circle.fill" : "circle").foregroundStyle(on ? Theme.cyan : Theme.muted)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.name).font(.subheadline.weight(.medium)).foregroundStyle(Theme.text).lineLimit(2)
                                    Text(item.sealed ? "Sealed" : "Slab").font(.caption).foregroundStyle(Theme.muted)
                                    CostLine(item.id)
                                }
                                Spacer()
                                Text("mkt \(money(item.market))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                            }
                            .padding(.vertical, 6)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 4) {
                    CostLine(ids: chosen.map(\.id))
                    Button {
                        store.consignManyToAuction(picked, house: house, reserveShare: reserveShare)
                        dismiss()
                    } label: {
                        Text(chosen.isEmpty ? "Pick at least one item" : "Send \(chosen.count) to \(house.rawValue) ·\u{00A0}shipping \(money(shipping))")
                            .frame(maxWidth: .infinity)
                    }
                    .primaryButton()
                    .controlSize(.large)
                    .disabled(chosen.isEmpty || !store.canAfford(shipping))
                    if !chosen.isEmpty, !store.canAfford(shipping) {
                        Text("You need \(money(shipping)) for the shipping.").font(.caption).foregroundStyle(Theme.orange)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Theme.background)
            }
            .navigationTitle("Consign to a house")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            // A new house has its own list, so the picks that it does not take drop out.
            .onChange(of: house) { _, _ in picked.formIntersection(Set(store.auctionCandidates(house).map(\.id))) }
            .onAppear {
                guard !started else { return }
                started = true
                if let open = AuctionHouse.allCases.first(where: { !store.auctionCandidates($0).isEmpty }) { house = open }
            }
        }
        .presentationDetents([.large])
        .walkerMarker("sheet:consignMany")
    }
}
