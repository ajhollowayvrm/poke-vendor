import SwiftUI

/// List the selected items on TCGplayer or eBay (docs/15-selling.md).
struct SellSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let ids: Set<UUID>
    /// True: each stack starts at its full count. False: each stack starts at 1 (a sale from a detail screen).
    var startAll = true
    /// True: the items are in the player's store or the storage unit and stay there. The listing is online too
    /// (docs/22-own-store.md, docs/37-storage.md).
    var alsoOnline = false
    /// The channel the sheet starts on. Nil: TCGplayer when every item is raw, or eBay.
    var startChannel: Listing.Channel?
    /// Raw singles go on TCGplayer, and slabs and sealed on eBay Buy It Now (List all online in the store).
    var splitRawSlabs = false
    @State private var channel: Listing.Channel = .tcgplayer
    /// How many items of each stack to list, by the stack's first item.
    @State private var quantity: [UUID: Int] = [:]
    @State private var percent: Double = 100
    @State private var auctionDays = 7
    /// The starting bid of an auction, as a share of the expected price. 0: $0.99.
    @State private var startShare: Double = 0
    @State private var insured = false
    /// The condition to list each raw stack at, by the stack's first item. The default is the condition the player sees.
    @State private var listedWear: [UUID: Wear] = [:]
    /// The price the player typed for a stack, by the stack's first item. A typed price wins over the slider.
    @State private var customPrice: [UUID: Double] = [:]
    /// The text in each price field. Each keystroke sets the price, so a price typed with the keyboard still open counts.
    @State private var priceText: [UUID: String] = [:]
    @State private var acceptOffers = false
    @State private var autoAcceptOn = false
    @State private var autoDeclineOn = false
    @State private var autoAccept = Balance.autoAcceptDefault * 100
    @State private var autoDecline = Balance.autoDeclineDefault * 100

    /// True when the items wait in the storage unit.
    private var fromStorage: Bool {
        alsoOnline && (store.data.sealed.contains { ids.contains($0.id) && GameStore.listsAway($0.status) }
                       || (store.data.raw + store.data.slabs).contains { ids.contains($0.id) && GameStore.listsAway($0.status) })
    }

    /// One stack of identical items.
    private struct Line: Identifiable {
        let id: UUID
        let ids: [UUID]
        let name: String
        let reference: Double
        let sealed: Bool
        let isRaw: Bool
        let slug: String
    }

    /// The prices are what a real copy sells for: a buyer does not know a fake until they look (docs/14).
    private var lines: [Line] {
        var out: [Line] = []
        for st in stacks(store.data.raw.filter { ids.contains($0.id) }, key: store.stackKey) {
            out.append(Line(id: st.id, ids: st.items.map(\.id), name: st.items[0].print.name, reference: 0, sealed: false, isRaw: true, slug: st.items[0].setSlug))
        }
        for st in stacks(store.data.slabs.filter { ids.contains($0.id) }, key: store.stackKey) {
            let c = st.items[0]
            out.append(Line(id: st.id, ids: st.items.map(\.id), name: "\(c.print.name) \(c.grade?.label ?? "")", reference: c.seenRealPrice,
                            sealed: false, isRaw: false, slug: c.setSlug))
        }
        for st in stacks(store.data.sealed.filter { ids.contains($0.id) }, key: store.stackKey) {
            let s = st.items[0]
            out.append(Line(id: st.id, ids: st.items.map(\.id), name: s.name, reference: store.seenRealPrice(of: s), sealed: true, isRaw: false, slug: s.setSlug))
        }
        return out
    }

    /// True when any item to list is a fake that the player knows about.
    private var sellingKnownFake: Bool {
        (store.data.raw + store.data.slabs).contains { ids.contains($0.id) && $0.isKnownFake }
            || store.data.sealed.contains { ids.contains($0.id) && $0.isKnownFake }
    }

    private func count(_ line: Line) -> Int {
        min(line.ids.count, max(1, quantity[line.id] ?? (startAll ? line.ids.count : 1)))
    }

    private func quantityBinding(_ line: Line) -> Binding<Int> {
        Binding(get: { count(line) }, set: { quantity[line.id] = $0 })
    }

    /// The items to list: the chosen number from each stack.
    private var chosenIDs: [UUID] { lines.flatMap { Array($0.ids.prefix(count($0))) } }

    /// The channel of a line: the picked channel, or TCGplayer for raw and eBay for the rest in the split.
    private func lineChannel(_ line: Line) -> Listing.Channel {
        splitRawSlabs ? (line.isRaw ? .tcgplayer : .ebay) : channel
    }

    /// TCGplayer prices against the lowest listing. eBay prices against the market price. Both are quotes (docs/55-quotes.md).
    private func reference(_ line: Line) -> Double {
        guard line.isRaw, let card = store.card(line.id) else { return line.reference }
        return store.listingReference(card, channel: lineChannel(line), wear: wear(line))
    }

    /// The share of the reference price before the slider: the locked price of the item, or the online pricing rule.
    private func rule(_ line: Line) -> Double {
        let market = store.card(line.id)?.seenRealPrice ?? line.reference
        return store.priceFactor(.online, id: line.id, market: market, sealed: line.sealed, pack: store.sealedItem(line.id)?.isLoosePack == true)
    }

    /// The condition that a raw stack lists at.
    private func wear(_ line: Line) -> Wear {
        listedWear[line.id] ?? store.card(line.id)?.condition.wear ?? .nearMint
    }

    private func wearBinding(_ line: Line) -> Binding<Wear> {
        Binding(get: { wear(line) }, set: { listedWear[line.id] = $0 })
    }

    private func price(_ line: Line) -> Double {
        if let typed = customPrice[line.id] { return typed }
        // The slider moves each stack with no locked price.
        let slide = store.priceLock(line.id) == nil ? percent / 100 : 1
        return GameStore.listingPrice(reference(line), rule(line) * slide)
    }

    private func priceBinding(_ line: Line) -> Binding<String> {
        Binding(get: { priceText[line.id] ?? String(format: "%.2f", price(line)) },
                set: { text in
                    priceText[line.id] = text
                    let digits = text.filter { $0.isNumber || $0 == "." }
                    if let value = Double(digits), value > 0 {
                        customPrice[line.id] = max(0.05, (value * 100).rounded() / 100)
                    } else {
                        customPrice[line.id] = nil
                    }
                })
    }

    private var tcgAllowed: Bool { lines.allSatisfy(\.isRaw) }

    /// What the player paid for each chosen item of a stack, on average. Nil when every one was pulled from a pack.
    private func paidEach(_ line: Line) -> Double? {
        let paid = line.ids.prefix(count(line)).map { store.paidFor($0) }
        guard paid.contains(where: { $0 != nil }) else { return nil }
        return paid.reduce(0) { $0 + ($1 ?? 0) } / Double(paid.count)
    }

    /// The profit on every chosen item, after fees and shipping.
    private var totalProfit: Double {
        lines.reduce(0) { sum, line in
            let p = channel == .ebayAuction ? reference(line) : price(line)
            let costs = store.saleCosts(price: p, channel: lineChannel(line), sealed: line.sealed, insured: insured)
            let net = p + costs.shippingPaid - costs.fees - costs.shipping - costs.insurance
            return sum + (net - (paidEach(line) ?? 0)) * Double(count(line))
        }
    }

    /// What the player gets for every chosen item, after fees and shipping, before what they paid.
    var totalNet: Double {
        lines.reduce(0) { sum, line in
            let p = channel == .ebayAuction ? reference(line) : price(line)
            let costs = store.saleCosts(price: p, channel: lineChannel(line), sealed: line.sealed, insured: insured)
            return sum + (p + costs.shippingPaid - costs.fees - costs.shipping - costs.insurance) * Double(count(line))
        }
    }

    /// The supplies that the chosen items use when they sell.
    private var supplyUses: [(SupplyItem, Int)] {
        // The shipping desk packs an online sale of store stock (`listedNeeds`).
        let desk = alsoOnline && store.data.cardStore?.has(.shippingDesk) == true && !fromStorage
        guard !desk else { return [] }
        return lines.flatMap { line -> [(SupplyItem, Int)] in
            guard lineChannel(line).ships else { return [] }
            let p = channel == .ebayAuction ? reference(line) : price(line)
            return line.ids.prefix(count(line)).flatMap { id in
                store.shippingSupplies(price: p, slab: !line.isRaw && !line.sealed, sealed: line.sealed,
                                       holder: store.card(id)?.holder,
                                       box: store.sealedItem(id).flatMap(GameStore.shipBox(for:)))
            }
        }
    }

    /// Lists the chosen items and closes the sheet.
    private func listChosen() {
        var snapshot: [UUID: Double] = [:]
        for line in lines {
            let p = channel == .ebayAuction ? reference(line) : price(line)
            for id in line.ids { snapshot[id] = p }
        }
        let days = channel == .ebayAuction ? auctionDays : nil
        var wears: [UUID: Wear] = [:]
        for line in lines where line.isRaw { for id in line.ids { wears[id] = wear(line) } }
        // The starting bid of each item: a share of its expected price, rounded to the cent.
        let share = startShare / 100
        // A typed price is a lock on its listing: a sweep does not change it.
        let typed = Set(lines.filter { customPrice[$0.id] != nil }.flatMap(\.ids))
        let start: (UUID) -> Double? = { id in share > 0 ? snapshot[id].map { ($0 * share * 100).rounded() / 100 } : nil }
        if alsoOnline, splitRawSlabs {
            let rawIDs = Set(lines.filter(\.isRaw).flatMap { Array($0.ids.prefix(count($0))) })
            store.listOnline(rawIDs, channel: .tcgplayer, price: { snapshot[$0] ?? 0 }, auctionDays: nil,
                             insured: insured, wear: { wears[$0] }, locked: typed)
            store.listOnline(Set(chosenIDs).subtracting(rawIDs), channel: .ebay, price: { snapshot[$0] ?? 0 }, auctionDays: nil,
                             insured: insured, wear: { wears[$0] }, locked: typed)
        } else if alsoOnline {
            store.listOnline(Set(chosenIDs), channel: channel, price: { snapshot[$0] ?? 0 }, auctionDays: days,
                             insured: insured, wear: { wears[$0] }, auctionStart: start, locked: typed)
        } else {
            store.list(Set(chosenIDs), channel: channel, price: { snapshot[$0] ?? 0 }, auctionDays: days,
                       insured: insured, wear: { wears[$0] }, auctionStart: start, locked: typed)
            if channel == .ebay, acceptOffers {
                store.setOfferTerms(Set(chosenIDs), OfferTerms(autoAccept: autoAcceptOn ? autoAccept / 100 : nil,
                                                               autoDecline: autoDeclineOn ? min(autoDecline, autoAccept - 1) / 100 : nil))
            }
        }
        dismiss()
    }

    var body: some View {
        NavigationStack {
            Form {
                if sellingKnownFake {
                    Section {
                        Label("You know this is a fake. If the buyer finds out, it is a scam: a refund, a hit to your reputation, and maybe a public accusation.",
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(Theme.orange)
                    }
                    .listRowBackground(Theme.surface)
                }
                if alsoOnline, fromStorage {
                    Section {
                        Text("The items stay where they are. From the store's back room, the store ships a sale at once. From the storage unit, visit the unit within \(Balance.storageShipDays) days to ship it. Later, the buyer cancels, you pay the money back, and your seller rating takes a hit.")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                    .listRowBackground(Theme.surface)
                } else if alsoOnline {
                    Section {
                        Text("The items stay in your store. If one sells online, it leaves the store. If it sells in the store first, the listing goes away. On rare days both happen: you cancel the online order, and your reputation goes down.")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                    .listRowBackground(Theme.surface)
                }
                if splitRawSlabs {
                    Section("Channel") {
                        Text("Raw singles on TCGplayer. Slabs on eBay Buy It Now.").font(.subheadline)
                        Text("Fees: TCGplayer \(Balance.tcgFeeRate.formatted(.percent.precision(.fractionLength(2)))) + \(Balance.tcgProcessingRate.formatted(.percent.precision(.fractionLength(1)))) + \(money(Balance.tcgFeeFlat)) of the order. eBay \(Balance.ebayFeeRate.formatted(.percent.precision(.fractionLength(2)))) of the order + \(money(Balance.ebayFeeFlatSmall)) to \(money(Balance.ebayFeeFlat)). The buyer pays the shipping on both.")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                    .listRowBackground(Theme.surface)
                } else {
                Section("Channel") {
                    Picker("Channel", selection: $channel) {
                        if tcgAllowed { Text("TCGplayer").tag(Listing.Channel.tcgplayer) }
                        Text("eBay Buy It Now").tag(Listing.Channel.ebay)
                        Text("eBay auction").tag(Listing.Channel.ebayAuction)
                        if !alsoOnline { Text("Facebook Marketplace").tag(Listing.Channel.facebook) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                    Text(channelNote).font(.caption).foregroundStyle(Theme.muted)
                    if let platform = SellerPlatform(channel) { SellerLevelLine(platform: platform) }
                }
                .listRowBackground(Theme.surface)
                }
                if channel == .ebayAuction {
                    Section("Auction length") {
                        Picker("Days", selection: $auctionDays) {
                            ForEach(Balance.auctionLengths, id: \.self) { Text("\($0) d").tag($0) }
                        }
                        .adaptiveSegmented()
                    }
                    .listRowBackground(Theme.surface)
                    Section("Starting bid") {
                        HStack {
                            Slider(value: $startShare, in: 0...100, step: 5)
                            Text(startShare == 0 ? "$0.99" : "\(Int(startShare))%").font(.body.monospaced()).frame(width: 64, alignment: .trailing)
                        }
                        Text(startShare == 0
                             ? "The bids start at $0.99. Any price can win."
                             : "The bids start at \(Int(startShare))% of the expected price. If the bids do not reach it, the auction ends with no sale.")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                    .listRowBackground(Theme.surface)
                } else {
                    Section("Price vs. your pricing rules") {
                        HStack {
                            Slider(value: $percent, in: 70...140, step: 1)
                            Text("\(Int(percent))%").font(.body.monospaced()).frame(width: 56, alignment: .trailing)
                        }
                        Text((channel == .tcgplayer
                             ? "At or under the lowest listing sells fast. Each step above it sells far less."
                             : "A price above market waits longer. Listings end after \(Balance.listingDays) days.")
                             + " The first price comes from your pricing rules. The slider moves every item with no typed or locked price. Type a price under an item to set it alone.")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                    .listRowBackground(Theme.surface)
                }
                if channel == .ebay, !alsoOnline {
                    BestOfferSection(acceptOffers: $acceptOffers, autoAcceptOn: $autoAcceptOn, autoDeclineOn: $autoDeclineOn,
                                     autoAccept: $autoAccept, autoDecline: $autoDecline)
                }
                if channel.ships {
                    Section {
                        Toggle("Shipping insurance", isOn: $insured)
                    }
                    .listRowBackground(Theme.surface)
                }
                SupplyWarning(uses: supplyUses)
                if store.hasSalesAnalytics {
                    Section("Sales analytics") {
                        let total = totalProfit
                        HStack {
                            Text(total >= 0 ? "You make money" : "You lose money")
                            Spacer()
                            Text(signedMoney(total))
                                .font(.title3.monospaced().weight(.semibold))
                                .foregroundStyle(total >= 0 ? Theme.green : Theme.orange)
                        }
                        Text("The profit on all \(chosenIDs.count) item\(chosenIDs.count == 1 ? "" : "s") at this price, after fees and shipping, against what you paid. A pulled card counts as free.")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                    .listRowBackground(Theme.surface)
                }
                SetListSections(title: "Items", items: lines, list: "sell", slug: \.slug, count: { $0.ids.count }) { line in
                        let p = channel == .ebayAuction ? reference(line) : price(line)
                        let costs = store.saleCosts(price: p, channel: lineChannel(line), sealed: line.sealed, insured: insured)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(line.name).font(.subheadline.weight(.medium))
                            if line.isRaw, let card = store.card(line.id) {
                                Picker("Condition", selection: wearBinding(line)) {
                                    ForEach(Wear.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                                }
                                .font(.subheadline)
                                if wear(line).rank < card.condition.wear.rank {
                                    Text("Better than the card looks. A buyer who finds out can send it back.")
                                        .font(.caption)
                                        .foregroundStyle(Theme.orange)
                                } else {
                                    Text("\(card.condition.wear.label) as you see it. \(wear(line).rawValue) pays \(Int(wear(line).valueFactor * 100))% of Near Mint.")
                                        .font(.caption)
                                        .foregroundStyle(Theme.muted)
                                }
                            }
                            if line.ids.count > 1 {
                                Stepper("Quantity \(count(line)) of \(line.ids.count)", value: quantityBinding(line), in: 1...line.ids.count)
                                    .font(.subheadline)
                            }
                            let each = line.ids.count > 1 ? " each" : ""
                            if channel != .ebayAuction {
                                // The player can type a price for each stack. The slider sets the stacks with no typed price.
                                HStack {
                                    Text("Price\(each)").font(.subheadline)
                                    Text("$").font(.subheadline.monospaced()).foregroundStyle(Theme.muted)
                                    TextField("Price", text: priceBinding(line))
                                        .keyboardType(.decimalPad)
                                        .multilineTextAlignment(.trailing)
                                        .font(.subheadline.monospaced())
                                    if customPrice[line.id] != nil {
                                        Button("Reset") { customPrice[line.id] = nil; priceText[line.id] = nil }
                                            .font(.caption)
                                            .buttonStyle(.borderless)
                                    }
                                }
                                let ref = reference(line)
                                if ref > 0 {
                                    Text("\(Int((p / ref * 100).rounded()))% of \(lineChannel(line) == .tcgplayer ? "the lowest listing" : "market") (\(money(ref)))\(customPrice[line.id] != nil ? " · your price" : "")")
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(customPrice[line.id] != nil ? Theme.cyan : Theme.muted)
                                }
                            }
                            HStack {
                                if channel == .ebayAuction { Text("Expected \(money(p))\(each)") }
                                Spacer()
                                Text("You get about \(money(p + costs.shippingPaid - costs.fees - costs.shipping - costs.insurance))\(each)")
                                    .foregroundStyle(Theme.green)
                            }
                            .font(.caption.monospacedDigit())
                            Text("\(costs.shippingPaid > 0 ? "Buyer pays \(money(costs.shippingPaid)) shipping ·\u{00A0}" : "")fees \(money(costs.fees)) ·\u{00A0}postage \(money(costs.shipping))\(insured ? " · insurance \(money(costs.insurance))" : "")")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(Theme.muted)
                            let chosen = Array(line.ids.prefix(count(line)))
                            CostLine(ids: chosen, offer: (p + costs.shippingPaid - costs.fees - costs.shipping - costs.insurance) * Double(chosen.count))
                        }
                }
            }
            .navyForm()
            .navigationTitle(fromStorage ? "List from storage" : alsoOnline ? "List online too" : "Sell")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            // The list button sits at the bottom, in reach of the thumb, with what the player gets (docs/69-ui-audit.md).
            // A pinned footer must not cover the last control: the scroll ends 24 pt above it.
            .contentMargins(.bottom, 24, for: .scrollContent)
            .safeAreaInset(edge: .bottom) {
                Button(action: listChosen) {
                    Text(chosenIDs.isEmpty ? "Pick at least one item"
                         : "List \(chosenIDs.count) item\(chosenIDs.count == 1 ? "" : "s") ·\u{00A0}net \(money(totalNet))")
                        .frame(maxWidth: .infinity)
                }
                .primaryButton()
                .controlSize(.large)
                .disabled(chosenIDs.isEmpty)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .pinnedFooter()
            }
            .onAppear {
                if splitRawSlabs { return }
                if let startChannel, startChannel != .tcgplayer || tcgAllowed { channel = startChannel }
                if !tcgAllowed, channel == .tcgplayer { channel = .ebay }
            }
            .onChange(of: channel) { _, _ in customPrice = [:]; priceText = [:] }
            .onChange(of: percent) { _, _ in
                // The slider redraws the prices that the player did not type.
                for id in priceText.keys where customPrice[id] == nil { priceText[id] = nil }
            }
        }
    }

    private var channelNote: String {
        switch channel {
        case .tcgplayer: "Raw singles. The lowest listing sells first. The buyer pays the shipping. Fees \((Balance.tcgFeeRate + Balance.tcgProcessingRate).formatted(.percent.precision(.fractionLength(2)))) + \(money(Balance.tcgFeeFlat)) of the order."
        case .ebay: "A fixed price. Slower, but the price is known. The buyer pays the shipping. A card of $20 or less ships in an eBay Standard Envelope."
        case .ebayAuction: "The bids set the price. It can end high or well below value."
        case .social: "Post it for sale on the social media hub. The buyer pays with PayPal Goods and Services: 2.99%."
        case .whatnot: "Sold live on a stream."
        case .facebook: "Local buyers, cash, no fees, no shipping. Buyers offer low, and the meetup takes 1 hour. Some do not show up."
        case .website: "Your store website. Every single and slab on the shelves is on it at its shelf price."
        }
    }
}

/// Send raw cards to a grading company (docs/10-grading.md). Slabs go back in their cases: the same company reviews
/// the grade, and another company crosses the card over (docs/10-grading.md, Crack and resubmit).
struct GradeSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let ids: Set<UUID>
    @State private var company: GradingCompany = .psa
    @State private var tierIndex: Int
    /// The service of one card, when it is not the service of the sheet. The game makes one order for each service.
    @State private var cardTier: [UUID: Int] = [:]

    /// `bulk`: the grading box can go as a Value Bulk order, so the sheet opens on Value Bulk. Otherwise it opens on PSA Regular: a
    /// selection is not a Value Bulk order unless the player picks it.
    /// `fromStore`: the cards can be on the store shelf. They come off the shelf when the order goes.
    let fromStore: Bool

    init(ids: Set<UUID>, bulk: Bool = false, fromStore: Bool = false) {
        self.ids = ids
        self.fromStore = fromStore
        let tiers = Balance.gradingTiers[.psa] ?? []
        let start = bulk ? tiers.firstIndex { $0.minCards > 1 } : tiers.firstIndex { $0.name == GradingTier.psaStandard.name }
        _tierIndex = State(initialValue: start ?? 0)
    }

    /// The slabs to resubmit. Empty when the sheet sends raw cards.
    private var slabs: [OwnedCard] { store.data.slabs.filter { ids.contains($0.id) && store.canResubmit($0) } }

    var body: some View {
        let resubmit = !slabs.isEmpty
        let cards = resubmit ? slabs : store.data.raw.filter { ids.contains($0.id) && (GameStore.gradable($0.status) || (fromStore && store.shelfGradable($0))) }
        let tiers = Balance.gradingTiers[company] ?? []
        let orders = orders(cards, tiers: tiers)
        // The PSA membership lowers the fee and the turnaround.
        let total = orders.reduce(0) { $0 + store.gradingFee($1.tier, company) * Double($1.cards.count) }
        let days = orders.map { store.gradingDays($0.tier, company) }.max() ?? 0
        let block = orders.lazy.compactMap { tierBlock($0.tier, cards: $0.cards.count) }.first
        let upcharges = company == .psa ? cards.reduce(0) { $0 + (store.psaUpcharge(tier: service($1, tiers).name, value: tenValue($1))?.fee ?? 0) } : 0
        NavigationStack {
            Form {
                Section("Company") {
                    Picker("Company", selection: $company) {
                        ForEach(GradingCompany.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .adaptiveSegmented()
                    Text(companyNote).font(.caption).foregroundStyle(Theme.muted)
                    if resubmit {
                        Text(resubmitNote(cards)).font(.caption).foregroundStyle(Theme.cyan)
                    }
                }
                .listRowBackground(Theme.surface)
                Section("Service") {
                    Picker("Service", selection: $tierIndex) {
                        ForEach(tiers.indices, id: \.self) { i in
                            let t = tiers[i]
                            let cap = t.maxValue.map { " ·\u{00A0}up to \($0.formatted(.currency(code: "USD").precision(.fractionLength(0))))" } ?? ""
                            Text("\(t.name) ·\u{00A0}\(money(store.gradingFee(t, company)))\(cap) ·\u{00A0}\(store.gradingDays(t, company)) days\(t.minCards > 1 ? " · \(t.minCards)+ cards" : "")").tag(i)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                    if cards.count > 1 {
                        Text("Each card uses this service. Change one card in its row. Each service is its own order.").font(.caption).foregroundStyle(Theme.muted)
                    }
                    ForEach(orders, id: \.tier) { order in
                        VStack(alignment: .leading, spacing: 2) {
                            if orders.count > 1 {
                                Text("\(order.tier.name) ·\u{00A0}\(order.cards.count) card\(order.cards.count == 1 ? "" : "s")").font(.caption.weight(.semibold))
                            }
                            ForEach(store.deadlineLines(back: store.day + store.gradingDays(order.tier, company)), id: \.self) {
                                Text($0).font(.caption).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                }
                .listRowBackground(Theme.surface)
                SetListSections(title: "Cards", items: cards, list: "grade", slug: \.setSlug) { card in
                        VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(card.print.name).font(.subheadline)
                                if let g = card.grade {
                                    Text(g.company == company ? "Now \(g.label). Review: the grade goes up or stays."
                                         : "Now \(g.label). Crosses at \(company.rawValue) \(g.grade.formatted()) or better, or stays.")
                                        .font(.caption)
                                        .foregroundStyle(Theme.muted)
                                } else {
                                    RawLooks(condition: card.condition)
                                }
                                if store.hasUpgrade(.gradeEstimate) {
                                    // The grade estimate service (docs/09-upgrades.md).
                                    let f = GradeForecast(card.condition, company: company)
                                    let top = f.top > 0 ? f.topName.map { " ·\u{00A0}\($0) \(chanceText(f.top))" } ?? "" : ""
                                    Text("Likely \(company.rawValue) \(f.range) ·\u{00A0}10 \(chanceText(f.ten))\(top)")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(Theme.cyan)
                                    if GradeForecast.blackLabelCandidate(card.condition) { BlackLabelTag() }
                                }
                                HStack(spacing: 4) {
                                    Text("Back").font(.caption).foregroundStyle(Theme.muted)
                                    CutLine(reading: .back(card.condition.cut, tool: store.data.centeringTool))
                                }
                            }
                            Spacer()
                            VStack(alignment: .trailing) {
                                if card.grade != nil {
                                    Text("now \(quoteText(card.seen, spread: card.quoteSpread))\(card.seenEstimated ? " est." : "")").font(.caption.monospacedDigit())
                                } else {
                                    Text("raw \(quoteText(card.seen, spread: card.quoteSpread))\(card.seenEstimated ? " est." : "")").font(.caption.monospacedDigit())
                                }
                                let tenKey = "\(company.rawValue.lowercased())10"
                                let ten = card.scoped { p in Quotes.price(of: p, graded: tenKey).map { quoteText($0, spread: p.quoteSpread(graded: tenKey)) } ?? "—" }
                                Text("\(company.rawValue) 10 \(ten)\(card.scoped { $0.seenGradedEstimated(tenKey) } ? " est." : "")").font(.caption.monospaced()).foregroundStyle(Theme.muted)
                                if company == .bgs {
                                    Text("Black Label \(card.scoped { p in p.seenBlackLabelPrice.map { quoteText($0, spread: p.quoteSpread(graded: "bgs10")) } ?? "—" }) est.").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                                }
                            }
                        }
                        let tier = service(card, tiers)
                        if cards.count > 1 {
                            Picker("Service", selection: Binding(get: { min(cardTier[card.id] ?? tierIndex, tiers.count - 1) },
                                                                 set: { cardTier[card.id] = $0 == tierIndex ? nil : $0 })) {
                                ForEach(tiers.indices, id: \.self) { Text("\(tiers[$0].name) ·\u{00A0}\(money(store.gradingFee(tiers[$0], company)))").tag($0) }
                            }
                            .font(.subheadline)
                        }
                        // A PSA card worth more than the level's cap after grading costs an upcharge. Full width, under the row.
                        if company == .psa, let up = store.psaUpcharge(tier: tier.name, value: tenValue(card)) {
                            Text("Upcharge if PSA 10: est. +\(money(up.fee)), to \(up.tier.name). The bill can differ.").font(.caption.monospacedDigit()).foregroundStyle(Theme.orange)
                        }
                        if company == .psa, let nine = card.scoped({ Quotes.price(of: $0, graded: "psa9") }), let up = store.psaUpcharge(tier: tier.name, value: nine) {
                            Text("Upcharge if PSA 9: est. +\(money(up.fee)), to \(up.tier.name). The bill can differ.").font(.caption.monospacedDigit()).foregroundStyle(Theme.orange)
                        }
                        }
                }
                Section {
                    HStack {
                        Text(company.billsOnReturn ? "Bill when the grades come back" : "Total fee")
                        Spacer()
                        Text(money(total)).font(.body.monospaced().weight(.semibold))
                    }
                    if let block { Text(block).font(.caption).foregroundStyle(Theme.orange) }
                    if upcharges > 0 {
                        Text("If every card gets a PSA 10, PSA adds \(money(upcharges)) in upcharges. A card worth more than its level's cap after grading moves up to the level that covers it, for the fee difference.")
                            .font(.caption).foregroundStyle(Theme.orange)
                    }
                    if company.billsOnReturn {
                        // PSA bills when the grades come back (docs/10-grading.md, Paying PSA).
                        Text("You pay nothing now. In \(days) day\(days == 1 ? "" : "s"), PSA charges your cash. If the cash does not cover the bill, PSA holds the slabs until you pay.")
                            .font(.caption).foregroundStyle(Theme.muted)
                        if store.unpaidGradingTotal > 0 {
                            Text("Unpaid PSA bills: \(money(store.unpaidGradingTotal)).").font(.caption).foregroundStyle(Theme.orange)
                        }
                    }
                    if !resubmit {
                    Text("Card savers: \(cards.count) needed, \(store.supplyCount(.cardSaver)) in hand. Missing ones cost \(money(SupplyItem.cardSaver.rushPrice)) each.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    }
                    if store.hasBusinessAccount {
                        Text("Charged to \(store.gradingAccount == .business ? "the business account" : store.gradingAccount == .card ? "your credit card" : "your own account") (Finances, Bills).")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                    if !company.billsOnReturn, store.balance(store.gradingAccount) < total - 0.001 {
                        Text("You have \(money(store.balance(store.gradingAccount))) there. That is not enough.").foregroundStyle(Theme.orange)
                    }
                }
                .listRowBackground(Theme.surface)
            }
            .navyForm()
            .navigationTitle(resubmit ? "Resubmit" : "Grade")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: company) { _, _ in cardTier = [:]; tierIndex = firstUsable(cards: cards.count) }
            .onAppear {
                // A resubmit starts at the slabs' own company: a review.
                if resubmit, let first = cards.first?.grade?.company, cards.allSatisfy({ $0.grade?.company == first }) { company = first }
                tierIndex = firstUsable(cards: cards.count)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Submit") {
                        for order in orders {
                            let ids = Set(order.cards.map(\.id))
                            if resubmit {
                                store.resubmit(ids, to: company, tier: order.tier)
                            } else if fromStore {
                                store.submitFromStore(ids, to: company, tier: order.tier)
                            } else {
                                store.submit(ids, to: company, tier: order.tier)
                            }
                        }
                        dismiss()
                    }
                    .disabled(cards.isEmpty || block != nil || (!company.billsOnReturn && store.balance(store.gradingAccount) < total - 0.001))
                }
            }
        }
    }

    /// The PSA 10 value of a card: what an upcharge would follow if it gets the top grade.
    private func tenValue(_ card: OwnedCard) -> Double { card.scoped { Quotes.price(of: $0, graded: "psa10") } ?? card.seen }

    /// The service of a card: its own, or the service of the sheet.
    private func service(_ card: OwnedCard, _ tiers: [GradingTier]) -> GradingTier { tiers[min(cardTier[card.id] ?? tierIndex, tiers.count - 1)] }

    /// One order for each service that a card uses, the slowest first.
    private func orders(_ cards: [OwnedCard], tiers: [GradingTier]) -> [(tier: GradingTier, cards: [OwnedCard])] {
        tiers.compactMap { tier in
            let mine = cards.filter { service($0, tiers) == tier }
            return mine.isEmpty ? nil : (tier, mine)
        }
    }

    /// Why the player cannot use this level now, or nil.
    private func tierBlock(_ tier: GradingTier, cards: Int) -> String? {
        if cards < tier.minCards { return "\(tier.name) needs \(tier.minCards) cards or more. You picked \(cards)." }
        return nil
    }

    /// The first level of the company that the player can use.
    private func firstUsable(cards: Int) -> Int {
        (Balance.gradingTiers[company] ?? []).firstIndex { tierBlock($0, cards: cards) == nil } ?? 0
    }

    /// What a resubmit to this company does to the slabs.
    private func resubmitNote(_ cards: [OwnedCard]) -> String {
        let same = cards.filter { $0.grade?.company == company }.count
        if same == cards.count {
            return "Review: \(company.rawValue) looks at the card again in its slab. The grade goes up or stays. It never goes down. You pay the fee either way."
        }
        if same == 0 {
            return "Crossover: \(company.rawValue) grades the card in its old slab. At the same grade or better, it moves to a \(company.rawValue) slab. If not, it comes back in its old slab. You pay the fee either way."
        }
        return "\(same) slab\(same == 1 ? " is" : "s are") \(company.rawValue): a review. The others cross over at the same grade or better. You pay the fee either way."
    }

    private var companyNote: String {
        switch company {
        case .psa: "The most expensive, and the highest resale value for the same grade. Each level has a value cap: a card that grades above it costs an upcharge. You pay when the grades come back."
        case .bgs: "Mid speed and cost. Prints all four subgrades. All 10s is a Black Label."
        case .cgc: "Fastest and cheapest. Less resale value for the same grade. The best 10s are Pristine."
        }
    }
}

/// Warns before a listing that the stock cannot ship it, with a button to buy the packs at the normal price.
struct SupplyWarning: View {
    @Environment(GameStore.self) private var store
    let uses: [(SupplyItem, Int)]
    @State private var problem: String?

    var body: some View {
        let short = store.listingShortfall(uses)
        if !short.isEmpty {
            Section("Supplies") {
                Text("You do not have the supplies to ship all of this and your other listings. A sale with missing supplies buys them at a rush price, and often ships late.")
                    .font(.caption)
                    .foregroundStyle(Theme.orange)
                ForEach(short, id: \.item) { row in
                    LabeledContent(row.item.name, value: "need \(row.need), have \(row.have)")
                        .font(.caption.monospacedDigit())
                }
                Button("Buy the missing packs ·\u{00A0}\(money(store.shortfallCost(short)))") { problem = store.buy(short) }
                    .font(.subheadline.weight(.medium))
                    .buttonStyle(.borderless)
                if let problem { Text(problem).font(.caption).foregroundStyle(Theme.orange) }
            }
            .listRowBackground(Theme.surface)
        }
    }
}
