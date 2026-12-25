import SwiftUI

// The collection and grading advice panels at the table, and the eBay collection lots (docs/33-collections.md).

/// What a collection seller brought: the kind, the counts, the market, and the best items.
struct CollectionSummary: View {
    @Environment(GameStore.self) private var store
    let lot: CollectionLot

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("THEY BROUGHT ·\u{00A0}\(lot.theme.label.uppercased())").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
            Text(lot.summary).font(.subheadline)
            MasterCountTag(count: store.masterHunt.count(lot.pieces.map(\.goods)))
            Text(lot.bulkCount == 0 ? "worth \(money(lot.seenDealValue)) at market"
                 : "worth \(money(lot.seenDealValue)) to a dealer ·\u{00A0}bulk at \(Int(Balance.collectionBulkShare * 100))% of its \(money(lot.bulkValue))")
                .font(.caption.monospacedDigit())
                .foregroundStyle(Theme.muted)
            HStack(spacing: 6) {
                ForEach(lot.pieces.prefix(4)) { piece in
                    GoodsThumb(goods: piece.goods).frame(width: 48, height: 67)
                }
            }
        }
    }
}

/// Every good item in the collection, with picks, an offer slider, and the ways to pay. With nothing picked, the
/// offer is for all of it, bulk included. With picks, it is a cherry-pick.
struct CollectionPanel: View {
    @Environment(GameStore.self) private var store
    let session: ShowSession
    let visitor: Visitor
    @State private var picked: Set<UUID> = []
    @State private var percent: Double = 50
    @State private var credit = false
    @State private var trading = false

    var body: some View {
        if let lot = visitor.collection {
            let chosen = picked.intersection(Set(lot.pieces.map(\.id)))
            let target: Set<UUID>? = chosen.isEmpty ? nil : chosen
            let market = session.collectionSeen(visitor, target)
            let ask = session.collectionAsk(visitor, target)
            let counter = target != nil && visitor.stashCounterFor == chosen ? visitor.stashCounter : nil
            let prices = Money.dealPrices(from: market * 0.2, to: market * 1.1).filter { $0 >= 1 }
            let price = prices.isEmpty ? max(1, Money.dealRound(market)) : prices[Money.nearest(prices, to: market * percent / 100)]
            VStack(alignment: .leading, spacing: 8) {
                Text("THE COLLECTION ·\u{00A0}TAP TO CHERRY-PICK").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
                SetSections(items: lot.pieces, list: "collection", slug: { $0.goods.setSlug }, hits: { store.masterHunt.count($0.map(\.goods)) }) { piece in row(piece, on: chosen.contains(piece.id)) }
                MasterHitSummary(lot: lot, price: ask)
                if lot.bulkCount > 0 {
                    HStack {
                        Image(systemName: "square.stack.3d.down.right").foregroundStyle(Theme.muted)
                        Text("Bulk ·\u{00A0}\(lot.bulkCount) cards").font(.caption)
                        Spacer()
                        Text("\(money(lot.bulkValue * Balance.collectionBulkShare)) of \(money(lot.bulkValue))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                    .opacity(target == nil ? 1 : 0.4)
                }
                Divider().overlay(Theme.line)
                HStack(alignment: .firstTextBaseline) {
                    Text(target == nil ? "All of it" : "\(chosen.count) picked").font(.subheadline.weight(.semibold))
                    Spacer()
                    Text("worth \(money(market))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
                HStack(alignment: .firstTextBaseline) {
                    Text("\(market > 0 ? Int((price / market * 100).rounded()) : 100)% of worth").font(.subheadline.monospacedDigit())
                    Spacer()
                    Text(money(price)).font(.headline.monospaced()).contentTransition(.numericText())
                }
                DealSlider(prices: prices, index: Binding(
                    get: { Money.nearest(prices, to: price) },
                    set: { i in if prices.indices.contains(i), market > 0 { percent = prices[i] / market * 100 } }))
                if session.canPayCredit {
                    Toggle("Pay in store credit ·\u{00A0}\(money(store.storeCreditOffer(cash: price)))", isOn: $credit)
                        .font(.caption)
                }
                HStack(spacing: 8) {
                    Button { withAnimation { session.offerOnCollection(target, price: price, credit: credit) } } label: {
                        Text("Offer \(money(price))").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.line)
                    .disabled(!credit && !store.canAfford(price))
                    Button { withAnimation { session.offerOnCollection(target, price: counter ?? ask, credit: credit) } } label: {
                        Text("Pay \(money(counter ?? ask))").frame(maxWidth: .infinity)
                    }
                    .primaryButton()
                    .disabled(!credit && !store.canAfford(counter ?? ask))
                }
                .controlSize(.large)
                if session.hasTable, !session.table.isEmpty {
                    Button { trading = true } label: {
                        Text("Offer a trade from your table").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedTap)
                    .tint(Color(red: 0.7, green: 0.55, blue: 1))
                }
                Text(footnote(lot, chosen: chosen, ask: ask, counter: counter))
                    .font(.caption2)
                    .foregroundStyle(Theme.muted)
            }
            .padding(10)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 10))
            .onAppear {
                // Start one step under the seller's price for all of it.
                let worth = session.collectionSeen(visitor, nil)
                if worth > 0 { percent = min(110, max(20, visitor.offer / worth * 100 * 0.95)) }
            }
            .sheet(isPresented: $trading) {
                CollectionTradeSheet(session: session, visitor: visitor, picked: target)
            }
        }
    }

    private func row(_ piece: CollectionPiece, on: Bool) -> some View {
        // A tap on the row picks the piece. Only the chevron opens the details, so the two taps do not compete.
        HStack(spacing: 4) {
        Button {
            if on { picked.remove(piece.id) } else { picked.insert(piece.id) }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle").foregroundStyle(on ? Theme.cyan : Theme.muted)
                GoodsThumb(goods: piece.goods).frame(width: 32, height: 45)
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 4) {
                        Text(piece.name).font(.caption.weight(.semibold)).lineLimit(1)
                        if piece.looksOff { Tag(text: "LOOKS OFF", color: Theme.orange) }
                    }
                    GoodsDetail(goods: piece.goods, tool: store.data.centeringTool)
                }
                Spacer()
                Text(quoteText(piece.seen, spread: piece.quoteSpread)).font(.caption.monospaced())
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        GoodsChevron(goods: piece.goods)
            .padding(.vertical, 8)
            .padding(.horizontal, 6)
            .goodsDetailTap(item: VendorItem(goods: piece.goods, price: 0, market: piece.market, looksOff: piece.looksOff))
        }
    }

    private func footnote(_ lot: CollectionLot, chosen: Set<UUID>, ask: Double, counter: Double?) -> String {
        var parts = [chosen.isEmpty ? "Their price for all of it, bulk included: \(money(ask))."
                                    : "Their price for the picks: \(money(ask)). Sellers charge more when you cherry-pick, and the bulk stays with them."]
        if let counter { parts.append("They countered at \(money(counter)).") }
        if visitor.cherryOK == false { parts.append("They will not split it up.") }
        parts.append(visitor.want.line)
        return parts.joined(separator: " ")
    }
}

/// Pick items from the table to trade for the collection. Each counts at 110% of market, a PC item at its PC price.
struct CollectionTradeSheet: View {
    @Environment(\.dismiss) private var dismiss
    let session: ShowSession
    let visitor: Visitor
    let picked: Set<UUID>?
    @State private var give: Set<UUID> = []
    @State private var cash: Double = 0

    /// The seller gives no change: the cash goes up to the part of the ask that the items do not cover.
    private var cashCap: Double {
        Money.dealRoundUp(max(0, session.collectionAsk(visitor, picked) - session.tradeValue(session.table.filter { give.contains($0.id) })))
    }

    var body: some View {
        let items = session.table.filter { give.contains($0.id) }
        let value = session.tradeValue(items) + cash
        let ask = session.collectionAsk(visitor, picked)
        NavigationStack {
            List {
                SetListSections(title: "From your table", items: session.table, list: "collection.trade", slug: \.setSlug) { item in
                    Button {
                        if give.contains(item.id) { give.remove(item.id) } else { give.insert(item.id) }
                    } label: {
                        HStack {
                            Image(systemName: give.contains(item.id) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(give.contains(item.id) ? Theme.cyan : Theme.muted)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name).font(.subheadline)
                                Text(item.detail).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                                CostLine(item.id, offer: session.tradeInsteadValue(item))
                            }
                            Spacer()
                            Text(money(session.tradeInsteadValue(item))).font(.caption.monospaced())
                        }
                    }
                    .buttonStyle(.plain)
                }
                Section {
                    Text("Your items count at 110% of market to them. Their price for \(picked == nil ? "all of it" : "the picks") is \(money(ask)) in cash.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                .listRowBackground(Theme.surface)
                // Cash on top of the items (ShowSession.tradeForCollection).
                Section("Cash") {
                    HStack {
                        Text(money(cash)).font(.title3.monospaced())
                        Spacer()
                        // The seller gives no change: the cash goes up to the part of the ask that the items do not cover.
                        Stepper("", onIncrement: { cash = min(Money.dealUp(cash), cashCap) }, onDecrement: { cash = Money.dealDown(cash) }).labelsHidden()
                    }
                    HStack {
                        ForEach([0.0, 0.25, 0.5], id: \.self) { share in
                            Button(share == 0 ? "None" : "\(Int(share * 100))% of ask") { cash = min(Money.dealRound(ask * share), cashCap) }
                                .buttonStyle(PillStyle())
                        }
                    }
                }
                .listRowBackground(Theme.surface)
            }
            .navyForm()
            .navigationTitle("Trade \(money(value))")
            .navigationBarTitleDisplayMode(.inline)
            .hintBar(give.isEmpty ? "Pick at least one item from your table." : nil)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Propose") {
                        session.tradeForCollection(give, picked: picked, cash: cash)
                        dismiss()
                    }
                    .disabled(give.isEmpty)
                }
            }
        }
    }
}

/// The card someone asks about: what the player can read by eye, the raw price, and the graded prices.
struct AdviceCardView: View {
    @Environment(GameStore.self) private var store
    let ask: AdviceAsk

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("SHOULD THEY GRADE IT?").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
            HStack(alignment: .top, spacing: 12) {
                RemoteCardImage(url: ask.print.image.flatMap(URL.init(string:)), name: ask.print.name)
                    .aspectRatio(63.0 / 88.0, contentMode: .fit)
                    .frame(width: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                VStack(alignment: .leading, spacing: 4) {
                    Text(ask.print.name).font(.subheadline.weight(.semibold))
                    Text(ask.print.listLine(ask.slug)).font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
                    RawLooks(condition: ask.condition)
                    Text("raw \(quoteText(Quotes.price(of: ask.print, wear: ask.condition.wear), spread: ask.print.quoteSpread(wear: ask.condition.wear))) ·\u{00A0}PSA 10 \(Quotes.price(of: ask.print, graded: "psa10").map { quoteText($0, spread: ask.print.quoteSpread(graded: "psa10")) } ?? "—") ·\u{00A0}PSA 9 \(Quotes.price(of: ask.print, graded: "psa9").map { quoteText($0, spread: ask.print.quoteSpread(graded: "psa9")) } ?? "—")")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.muted)
                    if let tier = Optional(GradingTier.psaStandard) {
                        Text("PSA \(tier.name): \(money(tier.fee)), \(tier.days) day\(tier.days == 1 ? "" : "s")").font(.caption2).foregroundStyle(Theme.muted)
                    }
                    if store.hasUpgrade(.gradeEstimate) {
                        GradeForecastLines(condition: ask.condition)
                    }
                }
            }
        }
    }
}

/// The answers to a grading question. "Keep it raw. I'll buy it." works now, but it is a lie when the card was worth
/// grading, and the person can find out.
struct AdviceButtons: View {
    @Environment(GameStore.self) private var store
    let session: ShowSession
    let visitor: Visitor

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button { withAnimation { session.advise(grade: true) } } label: {
                    Text("Grade it").frame(maxWidth: .infinity)
                }
                .primaryButton()
                Button { withAnimation { session.advise(grade: false) } } label: {
                    Text("Keep it raw").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
            }
            let price = session.adviceBuyPrice(visitor)
            Button { withAnimation { session.adviseAndBuy() } } label: {
                Text("Keep it raw. I'll buy it for \(money(price))").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedTap)
            .tint(Theme.orange)
            .disabled(!store.canAfford(price))
            Button("I'm not sure") { withAnimation { session.decline() } }
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
        }
        .controlSize(.large)
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }
}

/// The eBay collection lots, and the lots on their way. A tap opens the listing.
struct EbayLotsSection: View {
    @Environment(GameStore.self) private var store
    @State private var openID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("COLLECTION LOTS").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
            ForEach(store.data.ebayLots) { listing in
                Button { openID = listing.id } label: { EbayLotRow(listing: listing) }
                    .buttonStyle(.plain)
            }
            ForEach(store.data.lotOrders) { order in
                let days = max(0, order.arrivalDay - store.day)
                Text("On the way: \(order.listing.title) ·\u{00A0}arrives in \(days) day\(days == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
            let every = store.hasUpgrade(.savedSearch) ? "every day" : "every \(Balance.ebayLotDays) days"
            Text("Listings show nothing, a few photos, a card list, or every card. Some lots were already searched for the good cards, and some sellers say \"unsearched\" anyway. New lots come \(every).")
                .font(.caption2)
                .foregroundStyle(Theme.muted)
        }
        .padding(12)
        .background(Theme.surface)
        .framed()
        .onAppear {
            store.refreshEbayLots()
            #if DEBUG
            // Screenshot aid: `-openlot full` opens the first lot of that level, or `-openlot` the first lot.
            let args = ProcessInfo.processInfo.arguments
            if let i = args.firstIndex(of: "-openlot") {
                let want = i + 1 < args.count ? LotDocs(rawValue: args[i + 1]) : nil
                openID = store.data.ebayLots.first { want == nil || $0.docs == want }?.id ?? store.data.ebayLots.first?.id
            }
            #endif
        }
        .sheet(item: Binding(get: { openID.map(LotID.init) }, set: { openID = $0?.id })) { lot in
            EbayLotSheet(id: lot.id)
        }
    }

    private struct LotID: Identifiable { let id: UUID }
}

/// One listing in the list: the title, the price, what it shows, and the upgrade lines.
struct EbayLotRow: View {
    @Environment(GameStore.self) private var store
    let listing: EbayLot

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                Text("\(listing.title) ·\u{00A0}\(listing.listedCards)+ cards").font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(money(listing.price)).font(.subheadline.monospaced().weight(.semibold))
                    Text("+\(money(Balance.ebayLotShipping)) ship").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                }
            }
            LotBadges(listing: listing)
            MasterCountTag(count: store.masterHunt.count(listing.visiblePieces.map(\.goods)))
            if !listing.visiblePieces.isEmpty {
                HStack(spacing: 6) {
                    ForEach(listing.visiblePieces.prefix(5)) { piece in
                        GoodsThumb(goods: piece.goods).frame(width: 40, height: 56)
                    }
                    if listing.visiblePieces.count > 5 {
                        Text("+\(listing.visiblePieces.count - 5)").font(.caption.monospaced()).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                }
            }
            if store.hasUpgrade(.lotAppraisal) {
                let range = store.appraisal(listing)
                Text("Appraisal \(range.lowerBound == range.upperBound ? money(range.lowerBound) : "\(money(range.lowerBound)) to \(money(range.upperBound))")")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.cyan)
            }
        }
        .contentShape(Rectangle())
        .padding(.vertical, 6)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }
}

/// What a listing shows, its claim, and the seller research flag.
struct LotBadges: View {
    @Environment(GameStore.self) private var store
    let listing: EbayLot

    var body: some View {
        HStack(spacing: 6) {
            Tag(text: listing.docs == .photos ? "\(listing.shown.count) PHOTO\(listing.shown.count == 1 ? "" : "S")" : listing.docs.label,
                color: listing.docs == .full ? Theme.green : listing.docs == .blind ? Theme.orange : Theme.cyan)
            if listing.docs == .blind || listing.docs == .photos {
                Tag(text: listing.claimsUnsearched ? "SAYS UNSEARCHED" : "SEARCHED", color: listing.claimsUnsearched ? Theme.green : Theme.muted)
            }
            if store.hasUpgrade(.sellerResearch), listing.sellsSingles {
                Tag(text: "SELLS SINGLES", color: Theme.orange)
            }
        }
    }
}

/// One listing in full: everything it shows, the seller, the appraisal, "Ask for more photos", and Buy.
struct EbayLotSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let id: UUID
    @State private var reply: String?
    @State private var problem: String?

    var body: some View {
        NavigationStack {
            if let listing = store.data.ebayLots.first(where: { $0.id == id }) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("\(listing.title) ·\u{00A0}\(listing.listedCards)+ cards").font(.headline)
                        LotBadges(listing: listing)
                        contents(listing)
                        if listing.docs == .full || listing.docs == .cardList { MasterHitSummary(lot: listing.lot, price: listing.total) }
                        seller(listing)
                        if store.hasUpgrade(.lotAppraisal) {
                            let range = store.appraisal(listing)
                            DetailBox(title: "Appraisal") {
                                Text(range.lowerBound == range.upperBound ? "Worth \(money(range.lowerBound)) to a dealer."
                                     : "Worth \(money(range.lowerBound)) to \(money(range.upperBound)) to a dealer, from what the listing shows.")
                                    .font(.subheadline)
                                Text("The app cannot tell whether someone searched the lot.").font(.caption).foregroundStyle(Theme.muted)
                            }
                        }
                        if let reply { Banner(text: reply, color: Theme.cyan) }
                        if let problem { Banner(text: problem, color: Theme.orange) }
                        if listing.docs != .full {
                            Button { reply = store.askForPhotos(id) } label: {
                                Label(listing.asked ? "You asked for more photos" : "Ask for more photos", systemImage: "envelope")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedTap)
                            .disabled(listing.asked)
                        }
                        Button {
                            if let issue = store.buyEbayLot(id) { problem = issue } else { dismiss() }
                        } label: {
                            Text("Buy ·\u{00A0}\(money(listing.total))").frame(maxWidth: .infinity)
                        }
                        .primaryButton()
                        .disabledWhy(store.canAffordBuy(listing.total) ? nil : "You need more cash for this lot.")
                        Text("\(money(listing.price)) and \(money(Balance.ebayLotShipping)) shipping. It arrives in \(Balance.ebayLotShipDays.lowerBound) to \(Balance.ebayLotShipDays.upperBound) days. You cannot return it.")
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                    .controlSize(.large)
                    .padding(16)
                }
                .background(Theme.background.ignoresSafeArea())
                .navigationTitle(money(listing.price))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            } else {
                Text("That lot sold.").foregroundStyle(Theme.muted)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            }
        }
    }

    @ViewBuilder private func contents(_ listing: EbayLot) -> some View {
        DetailBox(title: "The listing") {
            switch listing.docs {
            case .blind:
                Text(listing.claimsUnsearched ? "No photos. The seller says: \"Never looked through it.\"" : "No photos.")
                    .font(.subheadline)
            case .photos:
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 10, alignment: .top)], spacing: 12) {
                    ForEach(listing.shownPieces) { piece in
                        VStack(spacing: 4) {
                            // The photo keeps the shape of a card and stays inside its cell, so the name sits under it.
                            Color.clear
                                .aspectRatio(63.0 / 88.0, contentMode: .fit)
                                .overlay { GoodsThumb(goods: piece.goods) }
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                            Text(piece.name).font(.caption2).lineLimit(1)
                            MasterHitLine(goods: piece.goods)
                            Text(quoteText(piece.seen, spread: piece.quoteSpread)).font(.caption2.monospaced()).foregroundStyle(Theme.muted)
                        }
                    }
                }
                Text("The photos show no flaws. You see each card when the box arrives.").font(.caption).foregroundStyle(Theme.muted)
            case .cardList:
                SetSections(items: listing.lot.pieces, list: "ebaylot", slug: { $0.goods.setSlug }) { piece in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(piece.name).font(.subheadline).lineLimit(1)
                            MasterHitLine(goods: piece.goods)
                        }
                        Spacer()
                        Text("NM \(money(EbayLot.listedValue(piece)))").font(.caption.monospacedDigit())
                    }
                }
                Text("Bulk: \(listing.lot.bulkCount) cards. The seller does not state the conditions, and prices every card as Near Mint.")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            case .full:
                SetSections(items: listing.lot.pieces, list: "ebaylot", slug: { $0.goods.setSlug }) { piece in
                    HStack(alignment: .top, spacing: 8) {
                        GoodsThumb(goods: piece.goods).frame(width: 36, height: 50)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(piece.name).font(.subheadline).lineLimit(1)
                            GoodsDetail(goods: piece.goods, tool: store.data.centeringTool)
                        }
                        Spacer()
                        Text(quoteText(piece.seen, spread: piece.quoteSpread)).font(.caption.monospaced())
                        GoodsChevron(goods: piece.goods)
                    }
                    .goodsDetailTap(item: VendorItem(goods: piece.goods, price: 0, market: piece.market, looksOff: piece.looksOff))
                }
                Text("Bulk: \(listing.lot.bulkCount) cards. Front and back photos of every card.").font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    private func seller(_ listing: EbayLot) -> some View {
        DetailBox(title: "Seller") {
            Text("\(listing.feedback.formatted(.number.precision(.fractionLength(1))))% positive ·\u{00A0}\(listing.sales.formatted()) sales")
                .font(.subheadline.monospacedDigit())
            if store.hasUpgrade(.sellerResearch) {
                Text(listing.sellsSingles ? "Seller research: this seller also sells singles from their lots. \"Unsearched\" may not be true."
                     : "Seller research: nothing found.")
                    .font(.caption)
                    .foregroundStyle(listing.sellsSingles ? Theme.orange : Theme.muted)
            }
        }
    }
}
