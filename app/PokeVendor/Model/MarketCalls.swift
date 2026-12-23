import Foundation

// Market calls (docs/74-market-calls.md). The player posts an opinion on the market: a card, a sealed product, or a set
// goes up or down in 14, 28, or 56 days. The true market decides. A record builds up, and with followers a call moves the
// price a little. Three other channels make calls too, and each one has a hidden accuracy.

/// What a call is about.
enum CallTarget: Codable, Hashable {
    case card(CardPrint, String)
    /// A sealed product, by catalog ID.
    case sealed(String)
    /// The dearest cards of a set, as a group.
    case set(String)
}

enum CallConviction: Int, Codable, CaseIterable, Hashable {
    case watching = 0, confident, allIn

    var label: String { ["Watching", "Confident", "All in"][rawValue] }
    /// The size of the gain and the loss.
    var stake: Double { [0.5, 1, 2][rawValue] }
}

enum CallResult: String, Codable, Hashable {
    case hit, push, miss
}

struct MarketCall: Codable, Identifiable, Hashable {
    var id = UUID()
    let target: CallTarget
    let name: String
    let up: Bool
    let day: Int
    let days: Int
    let conviction: CallConviction
    /// The true price on the day of the call. The screens show only the change.
    let startPrice: Double
    var video = false
    /// The items the player owned of this target on the day of the call.
    var owned: [UUID] = []
    /// The player said that they own it. Nil when they owned none.
    var disclosed: Bool?
    /// An undisclosed holder sold into their own call. It counts once.
    var dumped = false
    /// How much the player's own call moves the price at its top.
    var pull = 0.0
    var result: CallResult?
    /// The change that counted, without the player's own pull.
    var change: Double?
    var followers = 0
    /// The authenticity that a miss cost, for "Own the miss".
    var lost = 0.0
    /// The player posted a victory lap, or owned the miss.
    var answered = false

    var endDay: Int { day + days }
}

/// A call of another channel.
struct ChannelCall: Codable, Identifiable, Hashable {
    var id = UUID()
    let channel: Int
    let target: CallTarget
    let name: String
    let up: Bool
    let day: Int
    let days: Int
    let startPrice: Double
    var result: CallResult?
    var change: Double?

    var endDay: Int { day + days }
}

struct MarketCallState: Codable, Hashable {
    var calls: [MarketCall] = []
    var channelCalls: [ChannelCall] = []
    /// The record of the player: it keeps counting after old calls leave the list.
    var hits = 0
    var misses = 0
    var pushes = 0
    var best: Double?
    var bestName: String?
    var worst: Double?
    var worstName: String?
    /// The hits and misses of each channel.
    var channelHits = [0, 0, 0]
    var channelMisses = [0, 0, 0]
}

/// The topic of the day, with two opposite opinions.
struct MorningTalk: Hashable {
    let day: Int
    let target: CallTarget
    let name: String
    let bull: String
    let bear: String
}

extension Balance {
    static let callDays = [14, 28, 56]
    static let callsPerDay = 3
    static let callsOpen = 10
    static let callMinPrice = 5.0
    /// A move of this size in the called direction is a hit. The same size the other way is a miss.
    static let callMove = 0.05
    /// How much a call moves the price at its top, by follower tier, and how long the move lasts.
    static let callPull = [0.0, 0.01, 0.03, 0.07, 0.12]
    static let callPullDays = 14
    static let callVideoReach = 1.6
    /// A hit brings this share of the followers, and at least the floor, times the conviction.
    static let callHitShare = 0.004
    static let callHitFloor = 8.0
    static let callMissShare = 0.003
    static let callHitAuthenticity = 0.015
    static let callMissAuthenticity = 0.02
    /// A holder who does not say so gets this much more reach.
    static let callUndisclosedReach = 1.25
    /// A sale in this many days of an undisclosed call is a pump and dump.
    static let callDumpDays = 7
    /// The days to answer a finished call.
    static let callAnswerDays = 3
    static let callKeepDays = 84
    static let channelNames = ["BoxHoldBrad", "Slab Street", "The PokéInvestor"]
    /// The hidden shares of right calls. The seed of the run deals them to the channels.
    static let channelAccuracy = [0.75, 0.5, 0.3]
    static let channelCallChance = 0.2
}

extension CallTarget {
    /// The key of the target in a market event.
    var event: (subject: String, num: String?, slug: String?) {
        switch self {
        case .card(let p, let slug): (p.name, p.num, slug)
        case .sealed(let id): (id, nil, nil)
        case .set(let slug): ("", nil, slug)
        }
    }

    var image: String? {
        switch self {
        case .card(let p, _): p.image
        case .sealed(let id): SetLibrary.product(id)?.image
        case .set(let slug): SetLibrary.set(slug).packImage
        }
    }

    var kindText: String {
        switch self {
        case .card(let p, let slug): p.listLine(slug)
        case .sealed(let id): SetLibrary.product(id)?.kind ?? "Sealed"
        case .set: "The top cards of the set"
        }
    }

    /// The cards that stand for a set: the 10 dearest by the real price.
    private static let leaders = LockedCache<String, [CardPrint]>()

    static func leaders(_ slug: String) -> [CardPrint] {
        leaders.value(slug) { Array(SetLibrary.set(slug).prints.sorted(byKey: { $0.baseMarket ?? 0 }, by: >).prefix(10)) }
    }

    /// The true price on a day. Nil: today.
    func price(day: Int? = nil) -> Double {
        switch self {
        case .card(let p, _): return p.market(day: day) ?? 0
        case .sealed(let id):
            guard let p = SetLibrary.product(id) else { return 0 }
            return PriceCycle.price(p.baseMarket, p.marketFactor(day: day))
        case .set(let slug): return Self.leaders(slug).reduce(0) { $0 + ($1.market(day: day) ?? 0) }
        }
    }

    /// The price that the player sees.
    var seen: Double {
        switch self {
        case .card(let p, _): Quotes.price(of: p)
        case .sealed(let id): SetLibrary.product(id).map { Quotes.price(of: $0) } ?? 0
        case .set(let slug): Self.leaders(slug).reduce(0) { $0 + Quotes.price(of: $1) }
        }
    }

    /// The shape of the last days, oldest first, from the prices of 2 days ago, as a quote (docs/55-quotes.md).
    func history(days: Int = 28) -> [Double] {
        let last = PriceCycle.today - Balance.quoteLagDays
        return stride(from: days, through: 0, by: -2).map { price(day: last - $0) }
    }
}

@MainActor
extension GameStore {
    var marketCalls: MarketCallState { data.marketCalls }
    var openCalls: [MarketCall] { data.marketCalls.calls.filter { $0.result == nil } }
    var finishedCalls: [MarketCall] { data.marketCalls.calls.filter { $0.result != nil }.reversed() }
    /// The finished calls that the player can still answer with a post.
    var callsToAnswer: [MarketCall] {
        let today = data.day
        return finishedCalls.filter { $0.result != .push && !$0.answered && today - $0.endDay <= Balance.callAnswerDays }
    }

    /// The share of right calls. Nil with no hit and no miss.
    var callRate: Double? {
        let s = data.marketCalls
        return s.hits + s.misses == 0 ? nil : Double(s.hits) / Double(s.hits + s.misses)
    }

    /// How much people trust the calls, 0 to 1: 0.4 at the start, and the rate counts more with each finished call.
    var callTrust: Double {
        let s = data.marketCalls
        return (Double(s.hits) + 2) / Double(s.hits + s.misses + 5)
    }

    var callRank: String {
        let s = data.marketCalls
        let done = s.hits + s.misses
        let rate = callRate ?? 0
        switch true {
        case done >= 5 && rate < 0.35: return "Do the opposite"
        case done >= 25 && rate >= 0.7: return "Market oracle"
        case done >= 12 && rate >= 0.6: return "Respected voice"
        case done >= 5 && rate >= 0.5: return "Known investor"
        case done >= 3: return "Small investor"
        default: return "Random guy"
        }
    }

    func callName(_ target: CallTarget) -> String {
        switch target {
        case .card(let p, _): "\(p.name) \(p.isBallHit ? (p.variant.contains("Master Ball") ? "Master Ball" : "Poké Ball") : p.rarityCode)"
        case .sealed(let id): SetLibrary.product(id)?.name ?? "A sealed product"
        case .set(let slug): SetLibrary.info(slug)?.name ?? slug
        }
    }

    /// Why the player cannot make this call now, or nil.
    func callBlock(_ target: CallTarget? = nil) -> String? {
        if !hasAccount { return "Start a social account first." }
        if data.marketCalls.calls.filter({ $0.day == data.day }).count >= Balance.callsPerDay { return "You made \(Balance.callsPerDay) calls today." }
        // Perk 7 (Sterling): one more open call (Model/Perks.swift).
        let limit = Balance.callsOpen + (perkActive(.extraCall) ? Balance.perkExtraCalls : 0)
        if openCalls.count >= limit { return "You have \(limit) open calls. Wait for one to finish." }
        if let target {
            if openCalls.contains(where: { $0.target == target }) { return "You have an open call on this." }
            if target.price() < Balance.callMinPrice { return "It is worth less than \(money(Balance.callMinPrice))." }
        }
        return nil
    }

    /// The items of a target that the player owns.
    func ownedItems(_ target: CallTarget) -> [UUID] {
        switch target {
        case .card(let p, let slug):
            (data.raw + data.slabs).filter { $0.setSlug == slug && $0.print.num == p.num && $0.print.name == p.name && $0.print.variant == p.variant }.map(\.id)
        case .sealed(let id): data.sealed.filter { $0.productID == id }.map(\.id)
        case .set(let slug): (data.raw + data.slabs).filter { $0.setSlug == slug && $0.market >= Balance.callMinPrice }.map(\.id)
        }
    }

    // MARK: Making a call

    /// Posts a call. A quick post is free. A video takes the edit time and reaches more people. Returns the post.
    @discardableResult
    func makeCall(_ target: CallTarget, up: Bool, days: Int, conviction: CallConviction, video: Bool, disclose: Bool = true) -> SocialPost? {
        guard callBlock(target) == nil else { return nil }
        if video {
            guard !burnedOut else { return nil }
            spendEditHours(editHours(long: false))
        }
        let owned = ownedItems(target)
        let hidden = !owned.isEmpty && !disclose
        let name = callName(target)
        var call = MarketCall(target: target, name: name, up: up, day: data.day, days: days, conviction: conviction, startPrice: target.price())
        call.video = video
        call.owned = owned
        call.disclosed = owned.isEmpty ? nil : disclose
        let reach = (video ? Balance.callVideoReach : 1) * (hidden ? Balance.callUndisclosedReach : 1)
        let post = post(.marketCall, subject: "\(name) \(up ? "goes up" : "goes down")", value: callTrust + Double(conviction.rawValue) * 0.15,
                        reachFactor: reach)
        // With an audience, the call itself moves the price. The move starts tomorrow and fades.
        let pull = Balance.callPull[min(followerTier, Balance.callPull.count - 1)] * [0.6, 1, 1.4][conviction.rawValue] * (video ? 1.2 : 1)
        if pull > 0 {
            call.pull = pull
            let key = target.event
            var event = MarketEvent(kind: .playerCall, subject: key.subject, title: "Your call on \(name) \(up ? "lifts" : "pushes down") its price.",
                                    startDay: data.day, days: Balance.callPullDays, peak: up ? pull : -pull)
            event.num = key.num
            event.slug = key.slug
            event.callID = call.id
            data.marketEvents.append(event)
            syncMarket()
        }
        data.marketCalls.calls.append(call)
        save()
        return post
    }

    /// The change of a target since a call, without the pull of the player's own call.
    func callChange(_ call: MarketCall) -> Double {
        guard call.startPrice > 0 else { return 0 }
        let day = data.day
        let own = data.marketEvents.first { $0.callID == call.id }?.factor(day: day) ?? 1
        return call.target.price() / own / call.startPrice - 1
    }

    static func callResult(change: Double, up: Bool) -> CallResult {
        let move = up ? change : -change
        return move >= Balance.callMove ? .hit : move <= -Balance.callMove ? .miss : .push
    }

    /// The victory lap after a hit, or owning a miss. A victory lap is a strong post. An owned miss gives back half of the
    /// authenticity that the miss cost.
    @discardableResult
    func answerCall(_ id: UUID) -> SocialPost? {
        guard hasAccount, let i = data.marketCalls.calls.firstIndex(where: { $0.id == id }) else { return nil }
        let call = data.marketCalls.calls[i]
        guard callsToAnswer.contains(where: { $0.id == id }) else { return nil }
        data.marketCalls.calls[i].answered = true
        if call.result == .miss { data.social.authenticity = min(1, data.social.authenticity + call.lost / 2) }
        return post(.marketCall, subject: call.result == .hit ? "Called it: \(call.name)" : "I was wrong: \(call.name)",
                    value: call.result == .hit ? 0.8 + min(0.6, abs(call.change ?? 0)) : 0.7)
    }

    /// A sale of an item that the player called up without saying that they own it (docs/35-callouts.md).
    func noteCallSale(_ ids: [UUID]) {
        let today = data.day
        guard !ids.isEmpty, let i = data.marketCalls.calls.firstIndex(where: { c in
            c.up && c.disclosed == false && !c.dumped && today - c.day <= Balance.callDumpDays && c.owned.contains { ids.contains($0) }
        }) else { return }
        data.marketCalls.calls[i].dumped = true
        let call = data.marketCalls.calls[i]
        recordHiddenAct(.pumpAndDump, weight: 0.6 + call.conviction.stake * 0.4 + Double(followerTier) * 0.2, note: "Sold \(call.name) into your own call.",
                        witnesses: followerTier * 4)
    }

    // MARK: End Day

    /// Finishes the calls that end today, the player's and the channels', and rolls new channel calls.
    func marketCallsEndDay() -> [String] {
        let today = data.day
        var lines: [String] = []
        for i in data.marketCalls.calls.indices where data.marketCalls.calls[i].result == nil && data.marketCalls.calls[i].endDay <= today {
            lines.append(finishCall(i))
        }
        for i in data.marketCalls.channelCalls.indices {
            let c = data.marketCalls.channelCalls[i]
            guard c.result == nil, c.endDay <= today, c.startPrice > 0 else { continue }
            let change = c.target.price() / c.startPrice - 1
            let result = Self.callResult(change: change, up: c.up)
            data.marketCalls.channelCalls[i].result = result
            data.marketCalls.channelCalls[i].change = change
            if result == .hit { data.marketCalls.channelHits[c.channel] += 1 }
            if result == .miss { data.marketCalls.channelMisses[c.channel] += 1 }
        }
        data.marketCalls.calls.removeAll { $0.result != nil && today - $0.endDay > Balance.callKeepDays }
        data.marketCalls.channelCalls.removeAll { $0.result != nil && today - $0.endDay > Balance.callKeepDays / 3 }
        for channel in Balance.channelNames.indices where Double.random(in: 0..<1) < Balance.channelCallChance {
            if let c = rollChannelCall(channel) { data.marketCalls.channelCalls.append(c) }
        }
        return lines
    }

    private func finishCall(_ i: Int) -> String {
        let call = data.marketCalls.calls[i]
        let change = callChange(call)
        let result = Self.callResult(change: change, up: call.up)
        let followers = Double(data.social.followers)
        // A bigger move counts more, up to twice.
        let size = min(2, max(1, abs(change) / 0.15)) * call.conviction.stake * Double(call.days).squareRoot() / 28.0.squareRoot()
        var gain = 0, lost = 0.0
        switch result {
        case .hit:
            gain = Int((max(Balance.callHitFloor, followers * Balance.callHitShare) * size).rounded())
            data.marketCalls.hits += 1
            data.social.authenticity = min(1, data.social.authenticity + Balance.callHitAuthenticity * call.conviction.stake)
        case .miss:
            gain = -Int((followers * Balance.callMissShare * size).rounded())
            lost = min(data.social.authenticity, Balance.callMissAuthenticity * call.conviction.stake)
            data.marketCalls.misses += 1
            data.social.authenticity -= lost
        case .push:
            data.marketCalls.pushes += 1
        }
        data.social.followers = max(0, data.social.followers + gain)
        data.marketCalls.calls[i].result = result
        data.marketCalls.calls[i].change = change
        data.marketCalls.calls[i].followers = gain
        data.marketCalls.calls[i].lost = lost
        // The best and the worst call, by the move in the called direction.
        let move = call.up ? change : -change
        if result == .hit, move > data.marketCalls.best ?? 0 {
            data.marketCalls.best = move
            data.marketCalls.bestName = call.name
        }
        if result == .miss, move < data.marketCalls.worst ?? 0 {
            data.marketCalls.worst = move
            data.marketCalls.worstName = call.name
        }
        let moved = "\(call.name) went \(abs(change) < 0.005 ? "nowhere" : "\(change > 0 ? "up" : "down") \(Int((abs(change) * 100).rounded()))%")"
        switch result {
        case .hit: return "Your market call was right: \(moved) in \(call.days) days. +\(gain) followers. Post a victory lap from Market calls."
        case .miss: return "Your market call was wrong: \(moved) in \(call.days) days.\(gain < 0 ? " \(gain) followers." : "") You can own the miss from Market calls."
        case .push: return "Your market call ended even: \(moved) in \(call.days) days."
        }
    }

    // MARK: Other channels

    /// The hidden accuracy of a channel in this run.
    static func channelAccuracy(_ channel: Int, seed: UInt64) -> Double {
        let n = Balance.channelAccuracy.count
        return Balance.channelAccuracy[(channel + Int(seed % UInt64(n))) % n]
    }

    /// A call of a channel. It looks at the coming price, and tells the truth as often as its accuracy says. News that has
    /// not come yet can still prove it wrong.
    func rollChannelCall(_ channel: Int) -> ChannelCall? {
        for _ in 0..<12 {
            var rng = SeededRandom(seed: UInt64.random(in: 1...UInt64.max))
            guard let target = Self.randomCallTarget(&rng) else { continue }
            let now = target.price()
            let days = Balance.callDays.randomElement() ?? 28
            let change = target.price(day: data.day + days) / max(now, 0.01) - 1
            guard abs(change) >= Balance.callMove else { continue }
            let right = Double.random(in: 0..<1) < Self.channelAccuracy(channel, seed: data.marketSeed)
            return ChannelCall(channel: channel, target: target, name: callName(target), up: (change > 0) == right, day: data.day, days: days, startPrice: now)
        }
        return nil
    }

    // MARK: Morning talk

    /// A card, a sealed product, or a set that people talk about.
    static func randomCallTarget(_ r: inout SeededRandom) -> CallTarget? {
        let slugs = Balance.modernSets + Balance.olderSets + Balance.vintageSets
        guard !slugs.isEmpty else { return nil }
        let roll = r.double(0...1)
        // Modern sets come up most often.
        let pool = r.double(0...1) < 0.6 ? Balance.modernSets : slugs
        let slug = pool[r.int(0...(pool.count - 1))]
        if roll < 0.45 {
            let prints = SetLibrary.set(slug).prints.filter { ($0.baseMarket ?? 0) >= 15 }
            guard !prints.isEmpty else { return nil }
            return .card(prints[r.int(0...(prints.count - 1))], slug)
        }
        if roll < 0.85 {
            let kinds: Set<String> = ["Booster box", "Elite Trainer Box", "Booster bundle", "Collection", "Tin", "Blister"]
            let products = SetLibrary.catalog.filter { $0.homeSlug == slug && $0.baseMarket >= 20 && kinds.contains($0.kind) }
            guard !products.isEmpty else { return nil }
            return .sealed(products[r.int(0...(products.count - 1))].id)
        }
        return .set(slug)
    }

    /// The topic of the day. The seed and the day make it, so a save keeps none.
    var morningTalk: MorningTalk? {
        let key = "\(data.marketSeed)|\(data.day)"
        if let hit = morningTalkCache, hit.key == key { return hit.talk }
        var r = SeededRandom(seed: (data.marketSeed &+ UInt64(data.day + 1) &* 0x9E37_79B9) | 1)
        var talk: MorningTalk?
        for _ in 0..<20 where talk == nil {
            guard let target = Self.randomCallTarget(&r) else { continue }
            let name = callName(target)
            let bulls = ["\(name) is the easiest hold right now. Nobody wants to sell.", "I bought every \(name) I could find this week.",
                         "Supply of \(name) is drying up. Give it a month.", "\(name) looks cheap next to everything around it.",
                         "Every collector I know still needs \(name).", "\(name) sat still for too long. It moves next."]
            let bears = ["Everyone who wants \(name) already has it.", "I sold all my \(name). The top is in.",
                         "\(name) gets cheaper every time I look. Wait.", "People only talk about \(name) because they are stuck with it.",
                         "There are too many \(name) listings and no buyers.", "Hype. \(name) falls back like the last one did."]
            talk = MorningTalk(day: data.day, target: target, name: name, bull: bulls[r.int(0...(bulls.count - 1))], bear: bears[r.int(0...(bears.count - 1))])
        }
        morningTalkCache = (key, talk)
        return talk
    }

    /// The player already made a call on the topic today.
    var calledMorningTalk: Bool {
        guard let talk = morningTalk else { return false }
        return data.marketCalls.calls.contains { $0.target == talk.target && $0.result == nil }
    }
}
