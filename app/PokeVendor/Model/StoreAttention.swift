import Foundation

// A store brings the player more attention (docs/63-store-ties.md, part 3). The store level adds to notoriety, a good
// store earns reputation each week, the store name on a show table draws people and spreads the word, posts reach more
// people, and a store event is a post subject of its own.

extension Balance {
    /// More visitors at a show table with a store: this much at New store, and this much again for each store level.
    static let storeShowDrawStep = 0.05
    /// Store awareness from a show day with a table. A regional show counts double.
    static let storeShowAwareness = 0.5
    /// A good store week: a rating and an awareness at these values or higher give reputation.
    static let storeRepRating = 4.3
    static let storeRepAwareness = 50.0
    static let storeRepWeekly = 1
    /// Post reach and follower gain with a store: this much at New store, and this much again for each store level.
    static let storeSocialStep = 0.10
    /// A store event post brings more players to that event.
    static let storeEventPromoPlayers = 1.15
    /// The days ahead that a store event can get a post.
    static let storeEventPromoDays = 7
}

@MainActor
extension GameStore {
    /// True for a store that gets the attention factors: a store with business state that is not legacy. A legacy store,
    /// and a store from an older save with no business state yet, keep the old rules (the store business rule).
    var storeAttentionOn: Bool { data.cardStore?.business.map { !$0.legacy } ?? false }

    /// The store's part of notoriety: 1 at Local favorite, and 2 at Destination store.
    var storeNotoriety: Int { storeAttentionOn ? storeLevel.rawValue : 0 }

    /// The step count of a store for the attention factors: 1 at New store, 2 at Local favorite, 3 at Destination. 0 with
    /// no store.
    private var storeSteps: Double { storeAttentionOn ? Double(1 + storeLevel.rawValue) : 0 }

    /// The factor on the visitors at a show table: the store name on the table.
    var storeShowDraw: Double { 1 + Balance.storeShowDrawStep * storeSteps }

    /// The factor on the reach and the follower gain of a post.
    var storeSocialFactor: Double { 1 + Balance.storeSocialStep * storeSteps }

    /// A show day with a table: people learn about the store. Once each day. Returns the line, or nil.
    @discardableResult
    func noteShowForStore(regional: Bool) -> String? {
        guard let s = data.cardStore, storeAttentionOn, business.lastShowDay != data.day else { return nil }
        let today = data.day
        let lift = Balance.storeShowAwareness * (regional ? 2 : 1)
        updateBusiness { b in
            b.lastShowDay = today
            b.awareness = min(100, b.awareness + lift)
        }
        let line = "People at your table took cards for \(s.name). Store awareness +\(lift.formatted())."
        log(line)
        return line
    }

    /// Each week: a good store earns reputation. A legacy store keeps the old rules, so it earns none.
    func storeWeekReputation() -> String? {
        guard let s = data.cardStore, storeAttentionOn, storeRating >= Balance.storeRepRating,
              business.awareness >= Balance.storeRepAwareness else { return nil }
        addReputation(Balance.storeRepWeekly)
        return "\(s.name) had a good week: \(String(format: "%.1f", storeRating)) stars, and people know it. Reputation +\(Balance.storeRepWeekly)."
    }

    /// The next store event in the coming days that a post can promote, or nil.
    var nextStoreEvent: (day: Int, kind: StoreEventKind)? {
        guard let s = data.cardStore else { return nil }
        for d in data.day..<(data.day + Balance.storeEventPromoDays) {
            guard storeSells(on: d), s.openDays.contains(d % 7), plannedClosure(on: d) == nil,
                  let kind = storeEvent(onWeekday: d % 7, in: s) else { continue }
            return (d, kind)
        }
        return nil
    }

    /// The post subject for the next store event.
    var storeEventSubject: String? {
        guard storeAttentionOn, let next = nextStoreEvent, let s = data.cardStore else { return nil }
        return "\(next.kind.name) at \(s.name)"
    }

    /// A store event post: the event on that day gets more players.
    func promoteStoreEvent() {
        guard storeAttentionOn, let next = nextStoreEvent, var s = data.cardStore else { return }
        var plan = s.eventPlan
        plan.promoDay = next.day
        s.events = plan
        data.cardStore = s
    }
}
