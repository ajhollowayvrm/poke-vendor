import SwiftUI

/// The store list (docs/08-ui-direction.md, Buy screen).
struct BuyView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @State private var local: Bool

    init(local: Bool = false) {
        _local = State(initialValue: local)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Picker("Where", selection: $local) {
                    Text("Online").tag(false)
                    Text("Local").tag(true)
                }
                .adaptiveSegmented()
                // The account that online buys and auction bids pay from (Model/BusinessAccount.swift, buyAccount).
                if !local, store.hasBusinessAccount || store.hasCard {
                    VStack(alignment: .leading, spacing: 6) {
                        Picker("Pay from", selection: Binding(get: { store.buyAccount }, set: { store.setBuyAccount($0) })) {
                            Text("Cash").tag(MoneyAccount.personal)
                            if store.hasBusinessAccount {
                                Text("Business").tag(MoneyAccount.business)
                            }
                            if store.card != nil {
                                Text("Card").tag(MoneyAccount.card)
                            }
                        }
                        .adaptiveSegmented()
                        // The amounts sit under the picker: three amounts do not fit in the segments.
                        Text("Cash \(money(store.personalCash))"
                             + (store.hasBusinessAccount ? " ·\u{00A0}Business \(money(store.businessCash))" : "")
                             + (store.card.map { " ·\u{00A0}Card \(money($0.available))" } ?? ""))
                            .font(.caption.monospacedDigit()).foregroundStyle(Theme.text)
                        Text("Online buys, case splits, supplies, and auction bids pay from this account.\(store.hasBusinessAccount ? " The distributor always bills the business account." : "")\(store.hasCard ? " The card shows the credit that is left." : "")")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                }
                if local {
                    StoreTripPicker()
                } else {
                    VStack(spacing: 0) {
                        ForEach(Storefront.allCases, id: \.self) { s in
                            channelRow(title: s.title, detail: status(s)) { nav.path.append(.store(s)) }
                        }
                        channelRow(title: "Big-store sites", detail: sitesDetail) { nav.path.append(.chainSites) }
                        channelRow(title: "Supplies", detail: store.suppliesSummary) { nav.path.append(.supplies) }
                        channelRow(title: "Auctions", detail: store.auctionSummary) { nav.path.append(.auctions) }
                        // Locked channels do not show (docs/12, Distributor / wholesale; Case splits).
                        // The plug opens at reputation Known, so the row shows for a player with no wholesale yet.
                        if store.wholesaleOpen || store.plugOpen {
                            channelRow(title: store.wholesaleOpen ? "Distributor" : "Gray market",
                                       detail: store.wholesaleOpen
                                           ? "\(store.distributorTier.name) ·\u{00A0}cases at \(Int((store.wholesaleDiscountNow * 100).rounded()))% of MSRP ·\u{00A0}\(store.wholesaleOffers.count) this week"
                                               + (store.distributorApplicationLine.map { " ·\u{00A0}\($0)" } ?? "")
                                           : "\(store.data.plug.name ?? "The plug") ·\u{00A0}cash up front") {
                                nav.path.append(.wholesale)
                            }
                        }
                        if store.wholesaleOpen {
                            channelRow(title: "Case splits", detail: store.openSplits.isEmpty ? "No invites right now" : "\(store.openSplits.count) open") {
                                nav.path.append(.caseSplits)
                            }
                        }
                    }
                    .background(Theme.surface)
                    .framed()
                }
                Text(local ? "A store visit costs time: the trip there, and more when you buy more. You learn what a store has only when you get there."
                           : "Buying online is a free action. You pay now, and the item arrives after its delivery time.")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Buy")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func channelRow(title: String, detail: String, action: @escaping () -> Void) -> some View {
        ZoomButton(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.headline)
                    Text(detail).font(.caption).foregroundStyle(Theme.muted)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
            }
            .padding(14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    /// The live state of the Walmart drawing and the Target.com drop.
    private var sitesDetail: String {
        let drawing: String
        if let offer = store.walmartDrawing {
            drawing = store.entry(for: offer) != nil ? "Walmart drawing: entered" : "Walmart drawing open"
        } else {
            drawing = "Walmart drawing: next Monday"
        }
        return drawing + " ·\u{00A0}" + (store.targetDrop(day: store.day) != nil ? "Target.com drop today" : "No Target.com drop")
    }

    private func status(_ s: Storefront) -> String {
        let offers = Market.offers(for: s, day: store.day)
        switch s {
        case .pokemonCenter:
            guard store.isPokemonCenterDropLive, let o = offers.first else { return "No drop live" }
            return store.data.pokemonCenterAttempted ? "Drop live ·\u{00A0}you already tried" : "Drop live: \(o.title)"
        case .amazon: return "\(offers.count) items in stock ·\u{00A0}\(Balance.deliveryDays[s] ?? 0)-day delivery"
        case .reseller: return "Always in stock ·\u{00A0}2x market or more"
        case .ebay: return "\(offers.count) listings today ·\u{00A0}sealed and singles"
        case .facebook: return "\(offers.count) listings nearby ·\u{00A0}pickup or shipped"
        }
    }
}

struct StoreView: View {
    @Environment(GameStore.self) private var store
    let store_: Storefront
    @State private var confirm: StoreOffer?
    @State private var message: String?

    init(store: Storefront) {
        store_ = store
    }

    var body: some View {
        let offers = store_ == .pokemonCenter && !store.isPokemonCenterDropLive ? [] : Market.offers(for: store_, day: store.day)
        ScrollView {
            VStack(spacing: 12) {
                HStack {
                    Text(header).font(.caption).foregroundStyle(Theme.muted)
                    Spacer()
                    Text(store.buyCashLabel).font(.caption.monospacedDigit())
                }
                if let message {
                    Banner(text: message, color: Theme.cyan)
                }
                // Blind collection lots (docs/33-collections.md, eBay collection lots).
                if store_ == .ebay { EbayLotsSection() }
                if offers.isEmpty {
                    EmptyTab(text: store_ == .pokemonCenter ? "No drop live. Drops come with no notice." : "Nothing for sale today.")
                        .background(Theme.surface)
                        .framed()
                }
                VStack(spacing: 0) {
                    let groups = SetLibrary.grouped(offers, by: { $0.setSlug })
                    FoldAllButton(list: "store", keys: groups.map { FoldKey.set($0.slug) })
                    ForEach(groups, id: \.slug) { group in
                        SetGroup(slug: group.slug, count: group.items.count, list: "store") {
                            ForEach(group.items) { offer in
                                OfferRow(offer: offer, bought: store.data.boughtToday.contains(offer.id),
                                         locked: store_ == .pokemonCenter && store.data.pokemonCenterAttempted) {
                                    confirm = offer
                                }
                            }
                        }
                    }
                }
                .background(Theme.surface)
                .framed()
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(store_.title)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(confirm?.title ?? "", isPresented: Binding(isPresent: $confirm),
                            titleVisibility: .visible, presenting: confirm) { offer in
            Button(buttonTitle(offer)) { purchase(offer) }
            if store_ == .pokemonCenter, store.hasUpgrade(.checkoutBot) {
                Button("Try with the bot ·\u{00A0}\(money(offer.price + offer.shipping))") { purchase(offer, bot: true) }
            }
            Button("Cancel") {}
        } message: { offer in
            Text(confirmText(offer))
        }
    }

    private var header: String {
        switch store_ {
        case .pokemonCenter: "MSRP ·\u{00A0}drops only ·\u{00A0}one attempt ·\u{00A0}the hotter the product, the lower the chance ·\u{00A0}5-day delivery ·\u{00A0}orders can be cancelled"
        case .amazon: "At or over market, sometimes far over ·\u{00A0}2‑day delivery"
        case .reseller: "Always in stock at 2x market or more ·\u{00A0}3-day delivery"
        case .ebay: "Individual sellers ·\u{00A0}check the seller rating ·\u{00A0}4-day delivery"
        case .facebook: "Local sellers ·\u{00A0}pickups cost 1 hour today"
        }
    }

    private func buttonTitle(_ offer: StoreOffer) -> String {
        let total = money(offer.price + offer.shipping)
        if store_ == .pokemonCenter { return "Try the drop ·\u{00A0}\(total)" }
        return offer.pickup ? "Pick up ·\u{00A0}\(total)" : "Buy ·\u{00A0}\(total)"
    }

    private func confirmText(_ offer: StoreOffer) -> String {
        var parts = ["Market price \(quoteText(offer.seen, spread: offer.quoteSpread))."]
        if store_ == .pokemonCenter {
            let chance = store.dropChance(offer, bot: false)
            var line = "Your chance: about \(Int((chance * 100).rounded()))%"
            if store.hasUpgrade(.checkoutBot) { line += ", or \(Int((store.dropChance(offer, bot: true) * 100).rounded()))% with the bot" }
            parts.append(line + ".")
        }
        if offer.shipping > 0 { parts.append("Shipping \(money(offer.shipping)).") }
        if let day = offer.pickupDay, day > store.day {
            parts.append("The seller can meet on day \(day + 1). You pay now, and the pickup takes 1 hour that day.")
        } else if offer.pickup {
            if let start = store.slot(for: Balance.facebookPickupHours, at: .pickup(offer.id)) {
                parts.append("You meet the seller at \(GameStore.clock(start)) (\(store.driveNote(to: .pickup(offer.id)))). The pickup takes 15 minutes there.")
            } else {
                parts.append("There is no time left today for a pickup.")
            }
        } else {
            parts.append("It arrives in \(offer.deliveryDays) days.")
        }
        return parts.joined(separator: " ")
    }

    private func purchase(_ offer: StoreOffer, bot: Bool = false) {
        let total = offer.price + offer.shipping
        guard store.canAffordBuy(total) else {
            message = "You need \(money(total)). You can spend \(money(store.spendable(from: store.buyAccount)))."
            return
        }
        if store_ == .pokemonCenter {
            message = store.attemptDrop(offer, bot: bot) ? "You got it! It arrives in \(offer.deliveryDays) days." : "Missed. The drop sold out before your checkout went through."
            return
        }
        let later = (offer.pickupDay ?? store.day) > store.day
        if offer.pickup && !later && store.slot(for: Balance.facebookPickupHours, at: .pickup(offer.id)) == nil {
            message = "There is no time left today for this pickup."
            return
        }
        if store.buy(offer) {
            message = later ? "Paid. The pickup is on your calendar." : offer.pickup ? "Picked up. It is in your Inventory now." : "Bought. It arrives in \(offer.deliveryDays) days."
        }
    }
}

struct OfferRow: View {
    @Environment(GameStore.self) private var store
    let offer: StoreOffer
    let bought: Bool
    let locked: Bool
    let onBuy: () -> Void
    @State private var checked = false

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if offer.isSingle {
                    RemoteCardImage(url: offer.imageURL, name: "")
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                } else {
                    RemoteCardImage(url: offer.imageURL, name: "", upright: false)
                        .aspectRatio(contentMode: .fit)
                        .padding(2)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                }
            }
            .frame(width: 50, height: 64)
            // An online listing: the player cannot hold the box, so only the odds show.
            .looksInside(offer.caseUnits == nil ? offer.product : nil) { nil }
            VStack(alignment: .leading, spacing: 3) {
                Text(offer.title).font(.subheadline.weight(.medium)).lineLimit(3)
                Text("mkt \(quoteText(offer.seen, spread: offer.quoteSpread))\(offer.shipping > 0 ? " · ship \(money(offer.shipping))" : "")")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.muted)
                if let rating = offer.sellerRating, let sales = offer.sellerSales {
                    Text("Seller \(String(format: "%.1f", rating))% ·\u{00A0}\(sales) sales")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(rating < 97 ? Theme.orange : Theme.muted)
                }
                if let note = offer.note {
                    Text(note).font(.caption2).foregroundStyle(Theme.cyan)
                }
                // A stranger's case: a free check of the tape and label. The listing is seeded by day, so a second look reads the same.
                if offer.caseUnits != nil || (!offer.isSingle && store.hasUpgrade(.sealInspectionKit)) {
                    if checked {
                        CaseCheckResult(fake: offer.fake, key: offer.id)
                    } else {
                        Button("Check the tape and label") { checked = true }.buttonStyle(PillStyle())
                    }
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                Text(money(offer.price)).font(.subheadline.monospaced().weight(.semibold))
                Button(bought ? "Bought" : offer.store == .pokemonCenter || offer.id.hasPrefix("tgt-") ? "Try" : "Buy", action: onBuy)
                    .buttonStyle(PillStyle(prominent: true))
                    .disabled(bought || locked)
                    .accessibilityIdentifier("offerBuy")
            }
        }
        .padding(12)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }
}
