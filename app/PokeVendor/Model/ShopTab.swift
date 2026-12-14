import Foundation

// A tab at a game shop (docs/proposals/business-funding.md, 3C). With a store, a game shop at Trusted or Friend sells to the
// player on a tab: buy now, pay in 14 or 30 days. The tab covers the shelf, the case, the buy-ins, and the emergency case.
// It never goes to collections. A local shop uses standing, not a collector.

extension Balance {
    /// The tab limit and the days to pay, by the player's standing with the shop.
    static let tabLimitTrusted = 500.0
    static let tabLimitFriend = 1_500.0
    static let tabDaysTrusted = 14
    static let tabDaysFriend = 30
    /// A late tab: standing falls, and the tab closes for this many days.
    static let tabLateStanding = 10
    static let tabClosedDays = 56
    /// At this many days late the shop takes its store credit from the player, standing falls again, and the tab closes for the run.
    static let tabDefaultDays = 30
    static let tabDefaultStanding = 25
}

@MainActor
extension GameStore {
    /// The most that the shop lets the tab hold. Zero below Trusted, or with no store.
    func tabLimit(_ shop: LocalStore) -> Double {
        guard data.cardStore != nil, shop.isGameShop else { return 0 }
        switch standing(shop) {
        case .friend: return Balance.tabLimitFriend
        case .trusted: return Balance.tabLimitTrusted
        default: return 0
        }
    }

    func tabDays(_ shop: LocalStore) -> Int { standing(shop) == .friend ? Balance.tabDaysFriend : Balance.tabDaysTrusted }

    func tabOwed(_ shop: LocalStore) -> Double { self.shop(shop).tab ?? 0 }

    /// What the player owes every game shop on tabs.
    var shopTabsOwed: Double { data.shops.values.reduce(0) { $0 + ($1.tab ?? 0) } }

    func tabRoom(_ shop: LocalStore) -> Double { max(0, tabLimit(shop) - tabOwed(shop)) }

    /// Why a charge cannot go on the tab, or nil. With `amount` 0 it checks only whether the tab is open.
    func tabBlock(_ shop: LocalStore, amount: Double = 0) -> String? {
        if data.cardStore == nil { return "A tab needs a store of your own." }
        guard shop.isGameShop else { return "Only a game shop gives a tab." }
        if standing(shop).rank < StandingLevel.trusted.rank { return "\(shop.rawValue) gives a tab at \(StandingLevel.trusted.rawValue) standing." }
        let state = self.shop(shop)
        if state.tabClosedForRun == true { return "\(shop.rawValue) closed your tab for the rest of the run." }
        if let until = state.tabClosedUntil, data.day < until { return "\(shop.rawValue) closed your tab until day \(until + 1)." }
        if amount > tabRoom(shop) + 0.005 { return "The tab has \(money(tabRoom(shop))) left." }
        return nil
    }

    /// True when the next buy at this shop goes on the tab.
    func tabOn(_ shop: LocalStore) -> Bool { payOnTab && tabBlock(shop) == nil }

    /// Puts a charge on the tab. The purchase posts to the business account in its own category, and the shop's credit posts
    /// back, so the business account does not move. Paying the tab posts the money (the same way as a distributor bill).
    func chargeTab(_ amount: Double, at shop: LocalStore, category: LedgerEntry.Category, label: String) {
        bizLedger(-amount, category, label + " · on the tab")
        bizLedger(amount, .wholesale, "Shop tab · \(shop.rawValue)")
        var state = self.shop(shop)
        if (state.tab ?? 0) < 0.005 { state.tabDueDay = data.day + tabDays(shop) }
        state.tab = (((state.tab ?? 0) + amount) * 100).rounded() / 100
        data.shops[shop.rawValue] = state
    }

    /// Pays the whole tab from the business account (the player's own account with no store).
    @discardableResult
    func payTab(_ shop: LocalStore, quiet: Bool = false, endDay: Bool = false) -> Bool {
        let owed = tabOwed(shop)
        guard owed >= 0.005, endDay ? bizAffordBeforeRent(owed, dayMoved: true) : bizAfford(owed) else { return false }
        bizLedger(-owed, .wholesale, "Shop tab paid · \(shop.rawValue)")
        var state = self.shop(shop)
        state.tab = nil
        state.tabDueDay = nil
        state.tabLateDay = nil
        data.shops[shop.rawValue] = state
        if !quiet {
            log("Paid the tab at \(shop.rawValue): \(money(owed)).", cash: -owed)
            save()
        }
        return true
    }

    /// The words for the next late step, for the Inbox and the screen.
    func tabLateText(_ shop: LocalStore) -> String {
        let state = self.shop(shop)
        guard let due = state.tabDueDay else { return "" }
        let past = data.day - due
        if past <= 0 { return "Due on day \(due + 1)." }
        if state.tabClosedForRun == true { return "The shop closed your tab for the run." }
        let left = Balance.tabDefaultDays - past
        return "Late. Standing fell \(Balance.tabLateStanding). In \(max(0, left)) days the shop takes your store credit and your standing falls \(Balance.tabDefaultStanding) more."
    }

    /// Each End Day: a tab that comes due is paid when the business account can pay it. A tab that is unpaid after its due day
    /// costs standing and closes (docs/proposals/business-funding.md, 3C).
    func shopTabEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        for shop in gameShops {
            var state = self.shop(shop)
            guard let tab = state.tab, tab >= 0.005, let due = state.tabDueDay else { continue }
            if today >= due, payTab(shop, quiet: true, endDay: true) {
                lines.append("Paid the tab at \(shop.rawValue): \(money(tab)).")
                continue
            }
            let past = today - due
            guard past > 0 else { continue }
            state = self.shop(shop)
            if state.tabLateDay == nil {
                state.tabLateDay = today
                state.points = max(0, state.points - Balance.tabLateStanding)
                state.tabClosedUntil = today + Balance.tabClosedDays
                data.shops[shop.rawValue] = state
                lines.append("Your tab at \(shop.rawValue) is late. Standing −\(Balance.tabLateStanding), and the tab is closed until day \(today + Balance.tabClosedDays + 1).")
            }
            if past >= Balance.tabDefaultDays, state.tabClosedForRun != true {
                state = self.shop(shop)
                let taken = min(state.credit, tab)
                state.credit -= taken
                state.tab = max(0, tab - taken)
                state.points = max(0, state.points - Balance.tabDefaultStanding)
                state.tabClosedForRun = true
                if (state.tab ?? 0) < 0.005 { state.tab = nil; state.tabDueDay = nil }
                data.shops[shop.rawValue] = state
                lines.append("\(shop.rawValue) took \(money(taken)) of your store credit for the tab. Standing −\(Balance.tabDefaultStanding). The tab is closed for the rest of the run."
                             + ((state.tab ?? 0) >= 0.005 ? " You still owe \(money(state.tab ?? 0))." : ""))
            }
        }
        return lines
    }
}
