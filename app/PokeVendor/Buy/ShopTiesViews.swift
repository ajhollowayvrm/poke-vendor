import SwiftUI

/// Shop to shop: the player's store and this game shop (Model/ShopTies.swift, docs/63-store-ties.md part 5).
struct ShopTiesBox: View {
    @Environment(GameStore.self) private var store
    let shop: LocalStore

    var body: some View {
        if store.cardStore != nil, shop.isGameShop {
            DetailBox(title: "Shop to shop") {
                Text("\(shop.rawValue) works with your store at \(Balance.shopTieLevel.rawValue): referrals, a stock swap, consignment, and a rented case. At Friend, it co-hosts events and sells a case when your distributor is short.")
                    .font(.caption).foregroundStyle(Theme.muted)
                referrals
                Divider().overlay(Theme.line)
                swap
                Divider().overlay(Theme.line)
                cohost
                Divider().overlay(Theme.line)
                emergencyCase
            }
        }
    }

    @ViewBuilder private var referrals: some View {
        let on = store.shop(shop).referrals == true
        Text("Referrals").font(.subheadline.weight(.semibold))
        Text(on ? "On. About \(Balance.referralCustomers.formatted()) more customers a day come to your store for singles. Each week: store awareness +\(Balance.referralAwareness.formatted()) and standing +\(Balance.referralStanding) for the players you send to the shop's events."
                : "The shop sends singles buyers to your store. Your store sends players to the shop's events.")
            .font(.caption).foregroundStyle(Theme.muted)
        if on {
            Button("End the referrals") { store.setReferrals(shop, on: false) }
                .buttonStyle(.borderedTap)
        } else {
            Button("Start referrals") { store.setReferrals(shop, on: true) }
                .buttonStyle(.borderedTap)
                .disabledWhy(store.referralBlock(shop))
        }
    }

    @ViewBuilder private var swap: some View {
        let left = store.swapLeft(shop)
        Text("Stock swap ·\u{00A0}\(money(left)) left this week").font(.subheadline.weight(.semibold))
        Text("The shop takes sealed stock from your store at market, as store credit here. Use the credit on the shelf or in the case.")
            .font(.caption).foregroundStyle(Theme.muted)
        if let block = store.swapBlock(shop) {
            Text(block).font(.caption).foregroundStyle(Theme.muted)
        } else {
            let items = Array(store.swappable.prefix(12))
            if items.isEmpty { Text("Your store has no sealed stock to swap.").font(.caption).foregroundStyle(Theme.muted) }
            SetSections(items: items, list: "shop.swap", slug: \.setSlug) { item in
                // The screen shows the quote. The shop pays the true market (Model/Quotes.swift).
                HStack {
                    Text(item.name).font(.subheadline).lineLimit(1)
                    Spacer()
                    Button(quoteText(store.seenPrice(of: item), spread: item.quoteSpread)) { store.swapToShop(item.id, at: shop) }
                        .buttonStyle(PillStyle())
                        .disabled(store.swapBlock(shop, item: item) != nil)
                }
            }
        }
    }

    @ViewBuilder private var cohost: some View {
        Text("Co-host an event").font(.subheadline.weight(.semibold))
        if let next = store.nextStoreEvent {
            Text("Your next event: the \(next.kind.name) on day \(next.day + 1). With \(shop.rawValue), \(Int(((Balance.cohostPlayers - 1) * 100).rounded()))% more players come, the shop gives half the prizes, and standing goes up \(Balance.cohostStanding).")
                .font(.caption).foregroundStyle(Theme.muted)
        }
        Button("Co-host the next event") { store.cohost(shop) }
            .buttonStyle(.borderedTap)
            .disabledWhy(store.cohostBlock(shop))
    }

    @ViewBuilder private var emergencyCase: some View {
        Text("A case from the shop's allocation").font(.subheadline.weight(.semibold))
        let offers = store.shopCaseOffers
        if offers.isEmpty {
            Text("Your distributor is not short on any product this week.").font(.caption).foregroundStyle(Theme.muted)
        } else if let block = store.shopCaseBlock(shop) {
            Text(block).font(.caption).foregroundStyle(Theme.muted)
        } else {
            Text("Hot product that your distributor is short on. The shop sells one case at its cost plus \(Int(((Balance.shopCaseMarkup - 1) * 100).rounded()))%. The business account pays.")
                .font(.caption).foregroundStyle(Theme.muted)
            ForEach(offers) { offer in
                HStack {
                    Text("\(offer.product.name) ·\u{00A0}\(offer.caseSize)").font(.subheadline).lineLimit(1)
                    Spacer()
                    Button(money(store.shopCasePrice(offer))) { store.buyShopCase(offer, at: shop) }
                        .buttonStyle(PillStyle(prominent: true))
                        .disabled(store.shopCaseBlock(shop, offer: offer) != nil)
                }
            }
        }
    }
}
