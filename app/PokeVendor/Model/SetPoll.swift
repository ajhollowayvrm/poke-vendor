import Foundation

// The set poll and the counter asks (docs/66-inventory-by-place.md, Part 7). The player puts a poll at the counter for 7
// days. Each customer on an open day can vote once for the set that they want to see next. A set from the top 2 on the
// floor within 14 days after the poll gives a little loyalty. A rare smart customer asks for one product. An ask that
// nobody fills costs a little loyalty.

/// A poll at the counter, running or done.
struct SetPoll: Codable, Hashable {
    /// The set slugs on the card, at most 6.
    var sets: [String]
    var writeIn: Bool
    let startDay: Int
    var endDay: Int { startDay + Balance.pollDays }
    /// The votes of each set slug, write-ins too.
    var votes: [String: Int] = [:]
    /// True once a top set went on the floor and the loyalty came.
    var rewarded: Bool?

    var total: Int { votes.values.reduce(0, +) }
    /// The sets by votes, the most first.
    var ranked: [(slug: String, votes: Int)] {
        votes.map { ($0.key, $0.value) }.sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0 < $1.0 }
    }
}

/// One customer's ask for a product.
struct ProductAsk: Codable, Hashable, Identifiable {
    var id = UUID()
    let productID: String
    let day: Int
    var deadline: Int { day + Balance.askDays }
}

/// The poll and the asks of the store. Optional in `CardStoreState`, so old saves still load.
struct StorePolls: Codable, Hashable {
    var poll: SetPoll?
    var asks: [ProductAsk] = []
}

extension Balance {
    static let pollDays = 7
    static let pollMaxSets = 6
    /// The share of a day's customers that vote.
    static let pollVoteShare = 0.6
    /// The days after a poll in which a top set on the floor gives loyalty, and the loyalty.
    static let pollRewardDays = 14
    static let pollLoyalty = 2.0
    /// A smart customer asks for one product on this share of open days.
    static let askChance = 0.15
    static let askDays = 7
    static let askLoyaltyLoss = 1.0
    static let askMax = 3
}

@MainActor
extension GameStore {
    var storePolls: StorePolls { data.cardStore?.polls ?? StorePolls() }

    private func updatePolls(_ change: (inout StorePolls) -> Void) {
        guard var s = data.cardStore else { return }
        var p = s.polls ?? StorePolls()
        change(&p)
        s.polls = p
        data.cardStore = s
    }

    /// The sets that customers know: the newest sets with loose packs, newest first.
    var pollCandidates: [String] {
        SetLibrary.index.filter { SetLibrary.loosePack($0.slug) != nil }
            .sorted { ($0.release ?? "") > ($1.release ?? "") }
            .prefix(24).map(\.slug)
    }

    /// The weight of a set in a vote: the newer, the more.
    func pollWeight(_ slug: String) -> Double {
        guard let rank = pollCandidates.firstIndex(of: slug) else { return 0.05 }
        return pow(0.82, Double(rank))
    }

    /// The default sets of a new poll: the 6 that customers want most.
    var defaultPollSets: [String] { Array(pollCandidates.prefix(Balance.pollMaxSets)) }

    /// The state of a poll that runs: "Poll open · ends day 7 · Delta Reign leads".
    func pollRunningLine(_ poll: SetPoll) -> String {
        let lead = poll.ranked.first.map { " · \(SetLibrary.set($0.slug).name) leads" } ?? " · no votes yet"
        return "Poll open · ends day \(poll.endDay)" + lead
    }

    var pollRunning: Bool { storePolls.poll.map { data.day < $0.endDay } ?? false }

    /// Puts a new poll at the counter. A running poll blocks a new one.
    func startPoll(sets: [String], writeIn: Bool) {
        guard data.cardStore != nil, !pollRunning, !sets.isEmpty else { return }
        let today = data.day
        updatePolls { $0.poll = SetPoll(sets: Array(sets.prefix(Balance.pollMaxSets)), writeIn: writeIn, startDay: today) }
        log("Put a set poll at the counter for \(Balance.pollDays) days.")
        save()
    }

    /// The status of many sets with one scan of the sealed items, for the poll screen.
    func pollStatuses(_ slugs: [String]) -> [String: (text: String, onFloor: Bool, have: Bool)] {
        let wanted = Set(slugs)
        var best: [String: Int] = [:]   // 0 floor, 1 back room, 2 home, 3 unit
        for item in data.sealed where wanted.contains(item.setSlug) && !item.setAside && !item.isMissing {
            let at = placement(of: item)
            let rank: Int? = switch at.place {
            case .store: at.area == .backRoom ? 1 : 0
            case .home: 2
            case .unit: 3
            case .away: nil
            }
            if let rank { best[item.setSlug] = min(best[item.setSlug] ?? 9, rank) }
        }
        let words = [1: "in the back room", 2: "at home", 3: "in the unit"]
        return Dictionary(uniqueKeysWithValues: slugs.map { slug in
            switch best[slug] {
            case 0: (slug, ("On the floor", true, true))
            case let r?: (slug, ("Not out · you have some \(words[r] ?? "")", false, true))
            case nil: (slug, ("Not out · you have none", false, false))
            }
        })
    }

    /// Where the player has a set: "On the floor", in the back room, at home, in the unit, or none.
    func pollStatus(_ slug: String) -> (text: String, onFloor: Bool, have: Bool) {
        let sealed = data.sealed.filter { $0.setSlug == slug && !$0.setAside && !$0.isMissing }
        if sealed.contains(where: { placement(of: $0).place == .store && placement(of: $0).area != .backRoom }) {
            return ("On the floor", true, true)
        }
        for (place, words) in [(ItemPlace.store, "in the back room"), (.home, "at home"), (.unit, "in the unit")] {
            if sealed.contains(where: { placement(of: $0).place == place }) { return ("Not out · you have some \(words)", false, true) }
        }
        return ("Not out · you have none", false, false)
    }

    /// End Day: the votes of the day, the end of a poll, the loyalty for a top set, and the asks.
    func pollsDayEnd() -> [String] {
        guard let s = data.cardStore else { return [] }
        let today = data.day
        var lines: [String] = []
        let customers = s.history.last { $0.day == today }?.customers ?? 0
        if var poll = s.polls?.poll {
            // The votes: each customer on an open day, while the poll runs.
            if today < poll.endDay, storeSells(on: today), customers > 0 {
                var options = poll.sets
                if poll.writeIn { options += pollCandidates.filter { !poll.sets.contains($0) }.prefix(8) }
                let weights = options.map { pollWeight($0) * (poll.sets.contains($0) ? 1 : 0.35) * Double.random(in: 0.7...1.3) }
                let sum = weights.reduce(0, +)
                for _ in 0..<customers where Double.random(in: 0..<1) < Balance.pollVoteShare && sum > 0 {
                    var roll = Double.random(in: 0..<sum)
                    for (k, w) in weights.enumerated() {
                        if roll < w { poll.votes[options[k], default: 0] += 1; break }
                        roll -= w
                    }
                }
                if today + 1 == poll.endDay, let top = poll.ranked.first {
                    lines.append("The set poll at \(s.name) ended: \(SetLibrary.set(top.slug).name) won with \(top.votes) of \(poll.total) votes.")
                }
            }
            // A top-2 set on the floor within the reward window gives loyalty once.
            if poll.rewarded != true, today >= poll.endDay - 1, today <= poll.endDay + Balance.pollRewardDays {
                let top = poll.ranked.prefix(2).map(\.slug)
                if let hit = top.first(where: { pollStatus($0).onFloor }) {
                    poll.rewarded = true
                    updateBusiness { $0.loyalty = min(100, $0.loyalty + Balance.pollLoyalty) }
                    lines.append("Customers saw \(SetLibrary.set(hit).name) on the floor after they voted for it. Loyalty went up.")
                }
            }
            let done = poll
            updatePolls { $0.poll = done }
        }
        // The asks: a filled ask sells, an old one costs loyalty, and a new one can come.
        var asks = s.polls?.asks ?? []
        var keep: [ProductAsk] = []
        for ask in asks {
            // A customer comes back only on an open day, so the sale counts in the day's record.
            if storeSells(on: today), customers > 0,
               let item = storeShelf().first(where: { !$0.isCard && $0.productKey == ask.productID }) {
                let price = shelfPrice(item)
                let cogsBefore = storeCogsMeter
                sellFromStore(item, price: price, storeName: s.name)
                let cogs = storeCogsMeter - cogsBefore
                // The sale counts in today's store record.
                if var st = data.cardStore, let r = st.history.lastIndex(where: { $0.day == today }) {
                    st.history[r].sold += 1
                    st.history[r].revenue += price
                    st.history[r].cogs = (st.history[r].cogs ?? 0) + cogs
                    data.cardStore = st
                }
                lines.append("A customer came back for the \(item.name) that they asked for, and bought it for \(money(price)).")
            } else if today >= ask.deadline {
                updateBusiness { $0.loyalty = max(0, $0.loyalty - Balance.askLoyaltyLoss) }
                lines.append("A customer gave up on the \(SetLibrary.product(ask.productID)?.name ?? "product") they asked for.")
            } else {
                keep.append(ask)
            }
        }
        asks = keep
        if storeSells(on: today), customers > 0, asks.count < Balance.askMax, Double.random(in: 0..<1) < Balance.askChance,
           let product = askProduct() {
            asks.append(ProductAsk(productID: product.id, day: today))
            lines.append("A regular at \(s.name) asked for a \(product.name).")
        }
        let final = asks
        updatePolls { $0.asks = final }
        return lines
    }

    /// The product that a smart customer asks for: a booster box, an ETB, or a bundle of a set that customers want.
    private func askProduct() -> Product? {
        let slugs = Array(pollCandidates.prefix(10))
        let kinds = ["Booster Box", "Elite Trainer Box", "Booster Bundle"]
        let pool = SetLibrary.catalog.filter { p in slugs.contains(p.homeSlug) && kinds.contains(p.kind) && p.market > 0 && !p.isStoreExclusive }
        return pool.randomElement()
    }

    /// Where the player has the product of an ask, for its row: the item and its place, or nil.
    func askStock(_ ask: ProductAsk) -> SealedItem? {
        let items = data.sealed.filter { !$0.setAside && !$0.isMissing && ($0.productID == ask.productID) }
        return items.first { placement(of: $0).place == .store } ?? items.first { placement(of: $0).canMove }
    }

    /// The asks for a product that a case holds: the case, when the player has no single unit.
    func askCase(_ ask: ProductAsk) -> SealedItem? {
        data.sealed.first { $0.isCase && $0.productID == ask.productID && !$0.setAside && $0.status != .inMysteryPool }
    }
}
