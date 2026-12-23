import SwiftUI

struct TableStage: View {
    @Environment(GameStore.self) private var store
    let session: ShowSession

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 14) {
                    if let visitor = session.visitor {
                        VisitorCard(visitor: visitor, asking: visitor.item == nil ? nil : session.askingTotal(visitor), tool: store.data.centeringTool)
                            .id(visitor.id)
                            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                    removal: .move(edge: .leading).combined(with: .opacity)))
                        if let event = visitor.event {
                            CounterEventPanel(session: session, visitor: visitor, event: event).id(visitor.id)
                        } else if visitor.collection != nil {
                            CollectionPanel(session: session, visitor: visitor).id(visitor.id)
                            KeepOnBuyRow(session: session)
                        } else {
                            StashPanel(session: session, visitor: visitor)
                        }
                        if visitor.event == nil, visitor.advice == nil, visitor.collection == nil {
                            DealButtons(session: session, visitor: visitor, part: .more)
                        }
                    } else {
                        Text("No one at your table.").font(.subheadline).foregroundStyle(Theme.muted).padding(.top, 40)
                    }
                    NewItemsButton(session: session)
                    BoothPackStack(session: session)
                    Text("\(session.table.count) item\(session.table.count == 1 ? "" : "s") out ·\u{00A0}\(session.missed) visitor\(session.missed == 1 ? "" : "s") missed")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.muted)
                }
                .padding(16)
                .animation(.spring(response: 0.4, dampingFraction: 0.85), value: session.visitor?.id)
            }
            // A pinned footer must not cover the last control: the scroll ends 24 pt above it.
            .contentMargins(.bottom, 24, for: .scrollContent)
            .safeAreaInset(edge: .bottom, spacing: 0) { footer }
        }
    }

    /// The deal buttons and the exit row. The scroll above ends clear of them (safeAreaInset).
    private var footer: some View {
        VStack(spacing: 0) {
            if let visitor = session.visitor {
                if visitor.event != nil {
                    // The answers are in the event panel above.
                    EmptyView()
                } else if visitor.advice != nil {
                    AdviceButtons(session: session, visitor: visitor)
                } else if visitor.collection != nil {
                    // The collection deal is in the panel above. Here the player can only pass.
                    Button { withAnimation { session.decline() } } label: { Text("Pass").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedTap)
                        .controlSize(.large)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 10)
                } else {
                    DealButtons(session: session, visitor: visitor, part: .pinned)
                }
            }
            HStack(spacing: 10) {
                if let visitor = session.visitor, visitor.event == nil, visitor.advice == nil, visitor.collection == nil {
                    Button(visitor.intent == .sell ? "Pass" : "Decline") { withAnimation { session.decline() } }
                        .buttonStyle(.borderedTap)
                }
                if session.venue.hasFloor {
                    Button("Walk the floor") { withAnimation { session.walkFloor() } }
                        .buttonStyle(.borderedTap)
                }
                // At the store: ring up the routine buyers until someone needs you (Model/QuickShift.swift).
                if session.venue.kind == .store {
                    Button("Quick shift") { _ = withAnimation { session.quickShift() } }
                        .buttonStyle(.borderedTap)
                        .disabled(!quickShiftReady)
                }
                Button(session.venue.isShow ? "Pack up" : "Leave") { withAnimation { session.packUp() } }
                    .buttonStyle(.borderedTap)
                    .tint(Theme.orange)
            }
            .controlSize(.regular)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .padding(.bottom, session.venue.kind == .store && !quickShiftReady ? 0 : 8)
            if session.venue.kind == .store, !quickShiftReady {
                Text("Quick shift is off. " + (session.quickShiftBlock ?? "A buyer needs a choice from you."))
                    .font(.caption).foregroundStyle(Theme.muted)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .pinnedFooter()
    }

    private var quickShiftReady: Bool { session.current.map(session.isRoutine) ?? false }
}

/// A slider over a list of round deal numbers (`Money.dealPrices`). It clicks at each one. With fewer than two numbers,
/// there is nothing to pick and it shows no slider.
struct DealSlider: View {
    let prices: [Double]
    @Binding var index: Int

    var body: some View {
        if prices.count > 1 {
            Slider(value: Binding(get: { Double(index) }, set: { index = Int($0.rounded()) }), in: 0...Double(prices.count - 1), step: 1)
                .padding(.vertical, -4)
                .onChange(of: index) { _, _ in Haptics.tick(0.35) }
        }
    }
}

/// A counter as a price near market. It moves in round deal numbers and clicks at each one (docs/30, Round numbers).
struct CounterSlider: View {
    let market: Double
    let offer: Double
    let range: ClosedRange<Double>
    /// True to start above the offer (a buyer), false to start below it (a seller).
    let startAbove: Bool
    let verb: String
    /// The final offer at the slider price, once for each visitor (docs/30-haggling-and-deal-reputation.md). Nil: none.
    var final: ((Double) -> Void)? = nil
    let send: (Double) -> Void
    @State private var index = 0

    private var prices: [Double] {
        let all = Money.dealPrices(from: market * range.lowerBound / 100, to: market * range.upperBound / 100).filter { $0 >= 1 }
        return all.isEmpty ? [max(1, Money.dealRound(offer))] : all
    }

    var body: some View {
        let prices = prices
        let price = prices[min(index, prices.count - 1)]
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(market > 0 ? Int((price / market * 100).rounded()) : 100)% of market").font(.subheadline.monospacedDigit())
                Spacer()
                Text(money(price)).font(.headline.monospaced()).contentTransition(.numericText())
            }
            DealSlider(prices: prices, index: $index)
            Button { withAnimation { send(price) } } label: {
                Text("\(verb) \(money(price))").frame(maxWidth: .infinity)
            }
            .primaryButton()
            .tint(Theme.cyan)
            if let final {
                Button { withAnimation { final(price) } } label: {
                    Text("Final offer ·\u{00A0}\(money(price))").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
                .tint(Theme.orange)
            }
        }
        .padding(10)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 10))
        .onAppear {
            // Start about 10% past the offer, in the player's favor.
            index = Money.nearest(prices, to: offer * (startAbove ? 1.1 : 0.9))
        }
    }
}

/// A trade counter: the player sets what the trader's cards are worth to them, and the cash follows.
struct TradeSlider: View {
    @Environment(GameStore.self) private var store
    let session: ShowSession
    let visitor: Visitor
    @State private var percent: Double = 80
    /// At the player's store: the player's part of the trade is store credit, not cash.
    @State private var credit = false
    /// "Your side" starts collapsed. A tap opens it (AJ, 2026-12-13).
    @State private var sideOpen = false

    var body: some View {
        let cards = session.tradeCardsQuoted(visitor)
        let cash = session.tradeCash(visitor, valuing: percent)
        let give = session.giveValue(visitor)
        let cardsValue = session.tradeCardsValue(visitor)
        // The cash moves in round deal numbers. The valuation follows the cash (docs/30, Round numbers).
        let cashPrices = Money.dealPrices(from: give - cardsValue * 1.2, to: give - cardsValue * 0.5)
        let needs = store.masterSetNeeds(Set(visitor.binder.map(\.setSlug)))
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("Their cards at \(Int(percent.rounded()))%").font(.subheadline.monospacedDigit())
                Spacer()
                Text(money(Money.dealRound(cards * percent / 100))).font(.headline.monospaced()).contentTransition(.numericText())
            }
            if visitor.binder.count > visitor.tradeCards.count || visitor.binder.count > 1 {
                // Their binder: tap a card to add it to the trade or take it out.
                VStack(alignment: .leading, spacing: 4) {
                    Text("THEIR BINDER ·\u{00A0}TAP TO PICK").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
                    SetSections(items: visitor.binder, list: "trade.binder", slug: \.setSlug) { card in
                        let inTrade = visitor.tradeCards.contains { $0.id == card.id }
                        let goods = VendorGoods.single(card.print, slug: card.setSlug, condition: card.condition)
                        let pick = { withAnimation { session.toggleTradeCard(card.id) } }
                        HStack(spacing: 8) {
                            Button(action: pick) {
                                Image(systemName: inTrade ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(inTrade ? Color(red: 0.7, green: 0.55, blue: 1) : Theme.muted)
                            }
                            .buttonStyle(.plain)
                            .frame(minWidth: 44)
                            .tapTarget()
                            .disabled(inTrade && visitor.tradeCards.count == 1)
                            // A tap on the picture opens the details of the card. A tap on the rest of the row picks it.
                            RemoteCardImage(url: card.print.image.flatMap(URL.init(string:)), name: "")
                                .clipShape(RoundedRectangle(cornerRadius: 2))
                                .frame(width: 44, height: 61)
                                .goodsDetailTap(item: VendorItem(goods: goods, price: 0, market: card.market, looksOff: card.looksOff))
                            Button(action: pick) {
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 4) {
                                            Text(card.print.name).font(.caption.weight(.semibold))
                                            if card.pc { Tag(text: "PC", color: Theme.green) }
                                            if GameStore.needed(needs, card.print, slug: card.setSlug) { MasterSetTag() }
                                        }
                                        GoodsDetail(goods: goods, tool: store.data.centeringTool)
                                        GoodsValueLines(goods: goods, market: card.seenDeal)
                                        if card.looksOff { LooksOffLine(sealed: false) }
                                    }
                                    Spacer(minLength: 4)
                                    Text(quoteText(card.seenDeal, spread: card.quoteSpread)).font(.caption.monospaced()).foregroundStyle(Theme.muted)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .disabled(inTrade && visitor.tradeCards.count == 1)
                        }
                    }
                }
            }
            // Your side: more of your table items, on top of the one they asked for (ShowSession.toggleGiveItem).
            let others = session.table.filter { $0.id != visitor.item?.id && !store.isChallengeItem($0.id) }
            if !others.isEmpty {
                DisclosureGroup(isExpanded: $sideOpen) {
                    VStack(alignment: .leading, spacing: 4) {
                        SetSections(items: others, list: "trade.side", slug: \.setSlug) { item in
                            let on = visitor.extraGive?.contains(item.id) == true
                            Button { withAnimation { session.toggleGiveItem(item.id) } } label: {
                                HStack {
                                    Image(systemName: on ? "checkmark.circle.fill" : "circle").foregroundStyle(on ? Theme.cyan : Theme.muted)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(item.name).font(.caption).lineLimit(1)
                                        if let c = item.condition { ConditionLine(condition: c, tool: store.data.centeringTool) }
                                        CostLine(item.id, offer: session.extraQuoted(item))
                                    }
                                    Spacer()
                                    Text(money(session.extraQuoted(item))).font(.caption.monospaced()).foregroundStyle(Theme.muted)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } label: {
                    Text("YOUR SIDE ·\u{00A0}ADD FROM YOUR TABLE\((visitor.extraGive ?? []).isEmpty ? "" : " · \(visitor.extraGive?.count ?? 0)")")
                        .font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
                }
                .tint(Theme.muted)
            }
            DealSlider(prices: cashPrices, index: Binding(
                get: { Money.nearest(cashPrices, to: cash) },
                set: { i in
                    guard cashPrices.indices.contains(i), cardsValue > 0 else { return }
                    percent = (give - cashPrices[i]) / cardsValue * 100
                }))
                .tint(Color(red: 0.7, green: 0.55, blue: 1))
            HStack {
                Text(cash > 0 ? "They add \(money(cash))" : cash < 0 ? "You add \(money(-cash))" : "Straight across")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(cash >= 0 ? Theme.green : Theme.orange)
                Spacer()
                let given = session.giveItems(visitor)
                Text(given.count == 1 ? "for your \(money(session.giveQuoted(visitor))) item" : "for your \(given.count) items ·\u{00A0}\(money(session.giveQuoted(visitor)))")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            CostLine(ids: session.giveItems(visitor).map(\.id), offer: cardsValue + cash)
                .frame(maxWidth: .infinity, alignment: .trailing)
            if session.canPayCredit, cash < 0 {
                Toggle("Add store credit instead ·\u{00A0}\(money(store.storeCreditOffer(cash: -cash)))", isOn: $credit)
                    .font(.caption)
            }
            Button { withAnimation { session.proposeTrade(valuing: percent, credit: credit && cash < 0) } } label: {
                Text("Propose").frame(maxWidth: .infinity)
            }
            .primaryButton()
            .tint(Theme.cyan)
        }
        .padding(10)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 10))
    }
}

/// Accept, counter, or decline, for a buyer, a trader, or a seller.
struct DealButtons: View {
    @Environment(GameStore.self) private var store
    let session: ShowSession
    let visitor: Visitor
    @State private var buildingPackage = false

    /// The kid gift (docs/35-callouts.md). A straight buyer can be a kid too.
    @ViewBuilder private var giveToKidButton: some View {
        if session.canGiveToKid {
            Button { withAnimation { session.giveToKid() } } label: {
                Text("Give it to them").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedTap)
            Text("Free. Once a day. Word can get around.").font(.caption).foregroundStyle(Theme.muted)
        }
    }

    /// `pinned`: the main button, in the footer. `more`: the other offers, in the scrolling content.
    enum Part { case pinned, more }
    let part: Part

    @ViewBuilder var body: some View {
        if part == .pinned {
            pinnedBody
        } else if visitor.intent == .buy, visitor.straight, !session.canGiveToKid {
            // A straight buy has nothing to haggle and no gift, so it has no more offers.
            EmptyView()
        } else {
            moreBody
        }
    }

    private var pinnedBody: some View {
        VStack(spacing: 8) {
            switch visitor.intent {
            case .buy:
                if visitor.straight {
                    // A straight buy: they pay the price on the item, and there is nothing to haggle (docs/38).
                    primary("Ring it up ·\u{00A0}\(money(visitor.offer))", color: Theme.green) { session.accept() }
                } else {
                    primary("Sell for \(money(visitor.offer))", color: Theme.green) { session.accept() }
                }
            case .trade:
                primary("Accept the trade", color: Theme.green) { session.accept() }
            case .sell:
                primary("Buy for \(money(visitor.offer))", color: Theme.cyan) { session.accept() }
                    .disabledWhy(store.canAfford(visitor.offer) ? nil : "Not enough cash for this offer.")
            }
        }
        .controlSize(.large)
        .padding(.horizontal, 16)
        .padding(.top, 10)
    }

    private var moreBody: some View {
        VStack(spacing: 8) {
            HStack {
                Text("MORE OFFERS").font(.system(size: 10, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                Spacer()
            }
            switch visitor.intent {
            case .buy:
                let market = visitor.item == nil ? visitor.offer : visitor.buyItems.reduce(0) { $0 + $1.dealQuoted }
                keepRows
                if visitor.straight {
                    giveToKidButton
                } else {
                    flipRow
                    giveToKidButton
                    CounterSlider(market: market, offer: visitor.offer, range: 50...150, startAbove: true, verb: "Counter",
                                  final: visitor.finalUsed ? nil : { session.finalOffer($0) }) { session.counter($0) }
                        .id(visitor.id)
                }
            case .trade:
                TradeSlider(session: session, visitor: visitor).id(visitor.id)
            case .sell:
                flipRow
                KeepOnBuyRow(session: session)
                if session.canPayCredit {
                    Button { withAnimation { session.acceptWithCredit() } } label: {
                        Text("Pay in store credit ·\u{00A0}\(money(session.creditOffer(visitor)))").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedTap)
                }
                if visitor.naive {
                    // They do not know what they have. The player chooses how to deal with that.
                    HStack(spacing: 8) {
                        Button { withAnimation { session.payFair() } } label: {
                            Text("Pay fair ·\u{00A0}\(money(session.fairPrice(visitor)))").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedTap)
                        .tint(Theme.green)
                        .disabled(!store.canAfford(session.fairPrice(visitor)))
                        Button { withAnimation { session.lieAboutValue() } } label: {
                            Text("Say it's not worth much").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedTap)
                        .tint(Theme.orange)
                    }
                }
                if session.canOfferPackage {
                    // At the player's store: stock from the counter and cash, in one offer (docs/39-store-shift.md).
                    Button { buildingPackage = true } label: {
                        Text("Offer trade + cash").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedTap)
                    .tint(Color(red: 0.7, green: 0.55, blue: 1))
                    .sheet(isPresented: $buildingPackage) { PackageOfferSheet(session: session, visitor: visitor) }
                } else if session.hasTable, !session.table.isEmpty, !visitor.tradeAsked {
                    // Offer an item from the table instead of cash, at 110% of its market (docs/30).
                    Menu {
                        ForEach(session.table) { item in
                            Button("\(item.name) ·\u{00A0}worth \(money(session.tradeInsteadValue(item))) to them\(store.paidFor(item.id).map { " · paid \(money($0))" } ?? "")") { withAnimation { session.offerTradeForGoods(item.id) } }
                        }
                    } label: {
                        Text("Offer a trade instead").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedTap)
                    .tint(Color(red: 0.7, green: 0.55, blue: 1))
                }
                CounterSlider(market: visitor.seenGoodsMarket, offer: visitor.offer, range: 30...110, startAbove: false, verb: "Offer",
                              final: visitor.finalUsed ? nil : { session.finalOffer($0) }) { session.counter($0) }
                    .id(visitor.id)
            }
        }
        .controlSize(.large)
    }

    /// Keep what the buyer asks for: for grading when it is a candidate, or for a contact (docs/70-keep-tags.md).
    @ViewBuilder private var keepRows: some View {
        if let item = visitor.item, visitor.buyItems.count == 1, !item.pc, !item.showcase {
            if session.gradeCandidateTen(visitor) != nil, store.canBox([item.id]) {
                Button { withAnimation { session.keepForGrading() } } label: {
                    Label("Keep for grading", systemImage: "checkmark.seal").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
                .tint(Theme.orange)
            }
            KeepMenu(ids: [item.id], perform: { choice in withAnimation { session.keepAsked(choice) } })
        }
    }

    /// A coin flip for the deal: the visitor's offer to flip, or the player's offer (docs/20-card-shows.md, Coin flips).
    @ViewBuilder private var flipRow: some View {
        if session.canFlip, let full = session.flipFull(visitor) {
            let half = session.flipHalf(full)
            let selling = visitor.intent == .buy
            let short = !selling && !store.canAfford(full)
            VStack(spacing: 4) {
                Button { withAnimation { visitor.flipPrice != nil ? session.takeFlip() : session.offerFlip() } } label: {
                    Label(visitor.flipPrice != nil ? "Flip for it" : "Offer a flip", systemImage: "circle.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedTap)
                .tint(Theme.orange)
                .disabled(visitor.flipAsked || short)
                Text(selling ? "You win: they pay \(money(full)). They win: they pay \(money(half))."
                             : "You win: you pay \(money(half)). They win: you pay \(money(full)).")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    private func primary(_ title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button { withAnimation { action() } } label: { Text(title).frame(maxWidth: .infinity) }
            .primaryButton()
            .tint(color)
    }

    private func secondary(_ title: String, action: @escaping () -> Void) -> some View {
        Button { withAnimation { action() } } label: { Text(title).frame(maxWidth: .infinity) }
            .buttonStyle(.borderedTap)
    }
}

struct VisitorCard: View {
    @Environment(GameStore.self) private var store
    let visitor: Visitor
    let asking: Double?
    let tool: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: visitor.type.icon)
                    .font(.title3)
                    .frame(width: 40, height: 40)
                    .background(accent.opacity(0.15), in: Circle())
                    .foregroundStyle(accent)
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 6) {
                        Text(visitor.name).font(.headline)
                        if let c = store.contact(visitor.contactID) {
                            LevelBadge(level: store.level(c.id))
                        }
                    }
                    Text(visitor.type.label).font(.caption).foregroundStyle(Theme.muted)
                    // Both opinions, and why a regular haggles (docs/38-loose-packs-and-straight-buys.md).
                    if let c = store.contact(visitor.contactID), c.shop == nil {
                        let rapport = Int(store.rapport(c.id))
                        Text("You rate them \(Int(store.opinion(of: c.id))) of 100. You know each other \(rapport) of 100."
                             + (visitor.intent == .buy && !visitor.straight && rapport >= 40 ? " They know you, so they ask for a deal." : ""))
                            .font(.caption2).foregroundStyle(Theme.muted).lineLimit(2)
                    }
                    if let memory = store.contact(visitor.contactID)?.memory.first {
                        Text("Last time: \(memory)").font(.caption2).foregroundStyle(Theme.muted).lineLimit(1)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text(intentLabel)
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(accent.opacity(0.18))
                        .foregroundStyle(accent)
                    HStack(spacing: 3) {
                        ForEach(0..<3, id: \.self) { i in
                            Circle().fill(i <= visitor.patience ? Theme.orange : Theme.line).frame(width: 6, height: 6)
                        }
                    }
                    .accessibilityHidden(true)
                    // The dots lit: a buyer with no patience left shows one dot, and the next miss ends the visit.
                    Text("Patience \(min(3, visitor.patience + 1)) of 3")
                        .font(.system(size: 9).monospacedDigit())
                        .foregroundStyle(Theme.muted)
                }
            }
            if let item = visitor.item {
                if visitor.intent == .trade { Text("THEY WANT").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted) }
                HStack(alignment: .top, spacing: 12) {
                    ItemImage(item: item).frame(width: 64, height: 89)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 4) {
                            Text(item.name).font(.subheadline.weight(.semibold))
                            if item.pc || item.showcase { Tag(text: item.showcase ? "DISPLAY CASE" : "PC", color: Theme.green) }
                        }
                        Text(item.detail).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        if let c = item.condition {
                            ConditionLine(condition: c, tool: tool)
                        }
                        Text("\(asking.map { "Your price \(money($0)) · " } ?? "")market \(item.quotedText)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Theme.muted)
                        OwnedItemLines(item: item, offer: offer(for: item))
                        // A raw card with a big PSA 10 price: a warning, so the player can keep it for grading
                        // (docs/70-keep-tags.md). Quote prices, as the rest of the screen.
                        if visitor.intent == .buy, visitor.buyItems.count == 1, !item.graded, item.kind == .card,
                           let card = store.card(item.id), let ten = card.gradeCandidateTen(against: asking ?? item.quoted) {
                            Text("Grading candidate · PSA 10 ~\(money(ten))")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(Theme.orange)
                        }
                    }
                }
                if !visitor.extraPacks.isEmpty {
                    Text("AND \(visitor.extraPacks.count) MORE OF THE SAME PACK")
                        .font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
                }
                if let extra = visitor.extra {
                    HStack(alignment: .top, spacing: 12) {
                        ItemImage(item: extra).frame(width: 64, height: 89)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("AND").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
                            Text(extra.name).font(.subheadline.weight(.semibold))
                            Text(extra.detail).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                            Text("market \(extra.quotedText)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                            CostLine(extra.id)
                        }
                    }
                }
            }
            if visitor.intent == .buy, visitor.buyItems.count > 1 {
                CostLine(ids: visitor.buyItems.map(\.id), offer: visitor.offer)
            }
            if let lot = visitor.collection { CollectionSummary(lot: lot) }
            if let ask = visitor.advice { AdviceCardView(ask: ask) }
            if let goods = visitor.goods {
                Text("THEY'RE SELLING").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
                HStack(alignment: .top, spacing: 12) {
                    GoodsThumb(goods: goods, contentsKey: visitor.id.uuidString).frame(width: 64, height: 89)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(VendorItem(goods: goods, price: 0, market: nil).name).font(.subheadline.weight(.semibold))
                        GoodsDetail(goods: goods, tool: tool)
                        Text("market \(quoteText(visitor.seenGoodsMarket, spread: goods.quoteSpread))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        GoodsValueLines(goods: goods, market: visitor.seenGoodsMarket)
                        if visitor.goodsLooksOff {
                            LooksOffLine(sealed: { if case .sealed = goods { return true }; return false }())
                        }
                    }
                    Spacer(minLength: 0)
                    GoodsChevron(goods: goods)
                }
                .goodsDetailTap(item: VendorItem(goods: goods, price: 0, market: visitor.seenGoodsMarket, looksOff: visitor.goodsLooksOff))
            }
            if !visitor.line.isEmpty {
                Text("“\(visitor.line)”")
                    .font(.body.italic())
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.background, in: RoundedRectangle(cornerRadius: 10))
            }
            switch visitor.event == nil ? visitor.intent : nil {
            case .trade:
                Text("THEY OFFER").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
                let offerNeeds = store.masterSetNeeds(Set(visitor.tradeCards.map(\.setSlug)))
                ForEach(visitor.tradeCards) { card in
                    HStack(spacing: 12) {
                        RemoteCardImage(url: card.print.image.flatMap(URL.init(string:)), name: "")
                            .frame(width: 44, height: 61)
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(card.print.name).font(.subheadline.weight(.semibold))
                                if GameStore.needed(offerNeeds, card.print, slug: card.setSlug) { MasterSetTag() }
                            }
                            Text(SetLibrary.set(card.setSlug).name).font(.caption).foregroundStyle(Theme.muted)
                            HStack(spacing: 6) {
                                WearText(wear: card.condition.wear)
                                Text("worth \(card.seenText)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                }
                HStack {
                    // A negative amount is cash that the player adds.
                    Text(visitor.tradeCash > 0 ? "Plus \(money(visitor.tradeCash)) cash"
                         : visitor.tradeCash < 0 ? "You add \(money(-visitor.tradeCash)) cash" : "No cash").font(.subheadline.monospacedDigit())
                        .foregroundStyle(visitor.tradeCash > 0 ? Theme.green : visitor.tradeCash < 0 ? Theme.orange : Theme.muted)
                    Spacer()
                    Text("Total \(money(visitor.tradeCards.reduce(visitor.tradeCash) { $0 + $1.seenDeal }))").font(.subheadline.monospacedDigit().weight(.semibold))
                        .contentTransition(.numericText())
                }
            default:
                if visitor.advice == nil && visitor.event == nil {
                HStack(alignment: .firstTextBaseline) {
                    Text(visitor.collection != nil ? "THEIR PRICE FOR ALL" : visitor.intent == .sell ? "THEIR PRICE" : "OFFER")
                        .font(.system(size: 11, weight: .semibold)).kerning(0.8).foregroundStyle(Theme.muted)
                    Spacer()
                    Text(money(visitor.offer)).font(.system(size: 28, weight: .bold, design: .monospaced))
                        .foregroundStyle(good ? Theme.green : Theme.text)
                        .contentTransition(.numericText())
                }
                }
            }
        }
        .padding(16)
        .background(Theme.surface)
        .framed()
    }

    /// What the visitor gives for this one item. Nil when the deal covers more than one item.
    private func offer(for item: ShowItem) -> Double? {
        switch visitor.intent {
        case .buy: visitor.buyItems.count == 1 ? visitor.offer : nil
        case .trade: (visitor.extraGive ?? []).isEmpty ? visitor.tradeCards.reduce(visitor.tradeCash) { $0 + $1.seenDeal } : nil
        case .sell: nil
        }
    }

    private var good: Bool {
        switch visitor.intent {
        case .buy: visitor.offer >= (asking ?? .infinity)
        case .sell: visitor.offer < visitor.seenGoodsMarket
        case .trade: false
        }
    }

    private var intentLabel: String {
        if let event = visitor.event { return event.scene?.title ?? event.kind.title }
        return switch visitor.intent {
        case .buy: "WANTS TO BUY"
        case .trade: "WANTS TO TRADE"
        case .sell: visitor.collection != nil ? "SELLING A COLLECTION" : visitor.advice != nil ? "ASKS ABOUT GRADING" : "WANTS TO SELL"
        }
    }

    private var accent: Color {
        switch visitor.intent {
        case .buy: Theme.green
        case .trade: Color(red: 0.7, green: 0.55, blue: 1)
        case .sell: Theme.cyan
        }
    }
}

/// A package offer to a seller at the player's store: stock from the counter plus cash (ShowSession.proposePackage).
struct PackageOfferSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let session: ShowSession
    let visitor: Visitor
    @State private var picked: Set<UUID> = []
    @State private var cash: Double = 0

    var body: some View {
        // A P&L challenge item cannot go in a trade (ShowSession.proposePackage).
        let items = session.table.filter { !store.isChallengeItem($0.id) }.sorted { $0.quoted > $1.quoted }
        let goodsPart = items.filter { picked.contains($0.id) }.reduce(0) { $0 + session.packageValue($1, for: visitor) }
        let total = goodsPart + cash
        let cashShort = cash > 0 && !store.canAfford(cash)
        NavigationStack {
            VStack(spacing: 0) {
                List {
                    Section {
                        HStack {
                            Text(visitor.goods.map { VendorItem(goods: $0, price: visitor.offer, market: visitor.goodsMarket).name } ?? "Their item").font(.subheadline.weight(.medium))
                            Spacer()
                            Text("asks \(money(visitor.offer))").font(.subheadline.monospacedDigit())
                        }
                        Text("Market \(quoteText(visitor.seenGoodsMarket, spread: visitor.goods?.quoteSpread ?? 0)). Your stock counts at \(Int(Balance.tradeInstead * 100))% of market to them\(visitor.type == .closetCleaner ? ", less to someone who wants cash" : "").")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                    .listRowBackground(Theme.surface)
                    Section("Cash") {
                        HStack {
                            Text(money(cash)).font(.title3.monospaced())
                            Spacer()
                            Stepper("", onIncrement: { cash = min(Money.dealUp(cash), max(0, visitor.offer * 2)) }, onDecrement: { cash = Money.dealDown(cash) }).labelsHidden()
                        }
                        HStack {
                            ForEach([0.0, 0.25, 0.5, 1.0], id: \.self) { share in
                                Button(share == 0 ? "None" : "\(Int(share * 100))%") { cash = Money.dealRound(visitor.offer * share) }
                                    .buttonStyle(PillStyle())
                            }
                        }
                        Text("\(store.activeAccount == .business ? "Business" : "Cash") \(money(store.cash))")
                            .font(.caption.monospacedDigit()).foregroundStyle(cashShort ? Theme.orange : Theme.muted)
                    }
                    .listRowBackground(Theme.surface)
                    SetListSections(title: "Stock from the counter", items: items, list: "package", slug: \.setSlug) { item in
                        Button {
                            if picked.contains(item.id) { picked.remove(item.id) } else { picked.insert(item.id) }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: picked.contains(item.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(picked.contains(item.id) ? Theme.cyan : Theme.muted)
                                ItemLine(item: item, storeTag: false, offer: session.packageValue(item, for: visitor))
                                Spacer()
                                Text(money(session.packageValue(item, for: visitor))).font(.subheadline.monospaced())
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .navyForm()
                VStack(spacing: 6) {
                    HStack {
                        Text("Your offer").font(.subheadline)
                        Spacer()
                        Text(money(total)).font(.headline.monospaced())
                            .foregroundStyle(total >= visitor.offer - 0.001 ? Theme.green : Theme.text)
                    }
                    Button {
                        session.proposePackage(items: picked, cash: cash)
                        dismiss()
                    } label: {
                        Text(picked.isEmpty ? "Offer \(money(cash)) cash" : "Offer \(picked.count) item\(picked.count == 1 ? "" : "s")\(cash > 0 ? " + \(money(cash))" : "")")
                            .frame(maxWidth: .infinity)
                    }
                    .primaryButton()
                    .disabledWhy(cashShort ? "You need more cash for this offer." : total <= 0 ? "Pick an item or add cash." : nil)
                }
                .padding(16)
                .background(Theme.background)
            }
            .navigationTitle("Trade + cash")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}

/// The mystery packs of the player on the table of a regional show (Model/PackChannels.swift). The stack shows the
/// units that the booth can still sell at this show. It shows nothing when the booth sells no pack.
struct BoothPackStack: View {
    @Environment(GameStore.self) private var store
    let session: ShowSession

    var body: some View {
        if session.hasTable, let show = session.show {
            let packs = store.boothPacks(at: show)
            if !packs.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(packs, id: \.pack.id) { entry in
                        let sold = entry.pack.boothShow == show.id ? entry.pack.boothSold : 0
                        HStack(spacing: 10) {
                            stack(entry.pack, left: entry.left)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.pack.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                                Text("\(money(entry.pack.price)) ·\u{00A0}\(entry.left) left at this show ·\u{00A0}\(sold) sold")
                                    .font(.caption).monospacedDigit().foregroundStyle(Theme.muted)
                            }
                            Spacer(minLength: 0)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// One pack image for each 8 units left, to a maximum of 5 images.
    private func stack(_ pack: PlayerPack, left: Int) -> some View {
        let layers = min(5, max(1, (left + 7) / 8))
        return ZStack(alignment: .bottomLeading) {
            ForEach(0..<layers, id: \.self) { i in
                PlayerPackArt(style: pack.style, size: 34)
                    .offset(x: CGFloat(i) * 4, y: CGFloat(-i) * 3)
            }
        }
        .frame(width: 34 + 16, height: 34 + 12, alignment: .bottomLeading)
    }
}
