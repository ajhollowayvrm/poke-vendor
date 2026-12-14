import SwiftUI

/// Ask to see a trader's binder or a seller's stash, and make an offer on stash items (docs/20-card-shows.md, Stashes).
/// A trader's binder cards go into the trade with the trade slider. A seller's stash items sell for cash, apart from
/// the main deal.
struct StashPanel: View {
    @Environment(GameStore.self) private var store
    let session: ShowSession
    let visitor: Visitor
    @State private var picked: Set<UUID> = []
    @State private var percent: Double = 80
    /// At the player's store: pay in store credit.
    @State private var credit = false

    var body: some View {
        if session.canAskStash(visitor) {
            Button {
                withAnimation { session.askToSeeStash() }
            } label: {
                Label(visitor.intent == .trade ? "Ask to see their binder" : "Ask what else they have",
                      systemImage: "rectangle.stack.badge.person.crop")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedTap)
        } else if visitor.intent == .sell, !visitor.stash.isEmpty {
            stash
        }
    }

    private var stash: some View {
        let chosen = picked.intersection(Set(visitor.stash.map(\.id)))
        let ask = session.stashAsk(visitor, chosen)
        let market = session.stashMarket(visitor, chosen)
        let prices = Money.dealPrices(from: market * 0.3, to: market * 1.3).filter { $0 >= 1 }
        let price = prices.isEmpty ? max(1, Money.dealRound(market)) : prices[Money.nearest(prices, to: market * percent / 100)]
        let counter = visitor.stashCounterFor == chosen ? visitor.stashCounter : nil
        return VStack(alignment: .leading, spacing: 6) {
            Text("THEIR STASH ·\u{00A0}TAP TO PICK").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
            let needs = store.masterSetNeeds(Set(visitor.stash.compactMap(\.item.goods.cardSlug)))
            SetSections(items: visitor.stash, list: "trade.stash", slug: \.setSlug) { one in
                let on = chosen.contains(one.id)
                let pick = { if on { picked.remove(one.id) } else { picked.insert(one.id) } }
                HStack(spacing: 8) {
                    Button(action: pick) {
                        Image(systemName: on ? "checkmark.circle.fill" : "circle").foregroundStyle(on ? Theme.cyan : Theme.muted)
                    }
                    .buttonStyle(.plain)
                    .frame(minWidth: 44)
                    .tapTarget()
                    // A tap on the picture opens the details of the item. A tap on the rest of the row picks it.
                    GoodsImage(item: one.item).frame(width: 44, height: 61)
                        .goodsDetailTap(item: one.item)
                    Button(action: pick) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 1) {
                                HStack(spacing: 4) {
                                    Text(one.item.name).font(.caption).lineLimit(1)
                                    if one.pc { Tag(text: "PC", color: Theme.green) }
                                    if one.item.looksOff { Tag(text: "LOOKS OFF", color: Theme.orange) }
                                    if GameStore.needed(needs, one.item.goods) { MasterSetTag() }
                                }
                                GoodsDetail(goods: one.item.goods, tool: store.data.centeringTool)
                                Text("market \(quoteText(one.item.goods.seen(one.market), spread: one.item.goods.quoteSpread))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                                GoodsValueLines(goods: one.item.goods, market: one.item.goods.seen(one.market))
                            }
                            Spacer(minLength: 4)
                            Text(money(one.item.price)).font(.caption.monospaced())
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            if !chosen.isEmpty {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(market > 0 ? Int((price / market * 100).rounded()) : 100)% of market").font(.subheadline.monospacedDigit())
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
                    Button { withAnimation { session.offerOnStash(chosen, price: price, credit: credit) } } label: {
                        Text("Offer \(money(price))").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.line)
                    .disabled(!credit && !store.canAfford(price))
                    Button { withAnimation { session.offerOnStash(chosen, price: counter ?? ask, credit: credit) } } label: {
                        Text("Pay \(money(credit ? store.storeCreditOffer(cash: counter ?? ask) : counter ?? ask))").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedTap)
                    .disabled(!credit && !store.canAfford(counter ?? ask))
                }
                Text("Their price \(money(ask)) for \(chosen.count) item\(chosen.count == 1 ? "" : "s")."
                     + (credit ? " They judge the cash price, and take store credit worth \(Int(((Balance.creditBonus - 1) * 100).rounded()))% more." : "")
                     + (counter != nil ? " They countered at \(money(counter ?? 0))." : ""))
                    .font(.caption2)
                    .foregroundStyle(Theme.muted)
            }
        }
        .padding(10)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 10))
        .onChange(of: visitor.stash.count) { _, _ in picked = picked.intersection(Set(visitor.stash.map(\.id))) }
    }
}
