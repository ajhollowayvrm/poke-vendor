import Foundation

// Callouts from influencers (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 8). This file extends the callout system
// of Model/Callouts.swift. It does not make a second system: an influencer callout is a `Callout` with an influencer
// accuser, a `legit` value, and the followers of the accuser at the start.
//
// The parts: the tier table, the six causes, the rumor stage, the start heat, the pile-on and the defense, the costs
// (followers, pack sales, store sales), the replies, the sponsor rules, and perks 10, 11 and 12.
// A callout from a person or from a flipper rival keeps the rules of Model/Callouts.swift.

/// The numbers of one reach tier of the accuser. One row for each tier, in `Balance.calloutTierRule`.
struct CalloutTierRule: Hashable, Sendable {
    /// The multiplier of the start heat.
    let heatFactor: Double
    /// The multiplier of the daily decay. A small value makes a long callout.
    let decayMult: Double
    /// The pile-on rolls, and the same number of defense rolls, in the first days.
    let rolls: Int
    /// The multiplier of the chance of each roll.
    let chanceMult: Double
    /// The most influencers that join the accuser.
    let maxAttackers: Int
    /// The pile-on also tests each influencer with a relationship below this value.
    let attackBelow: Int
    /// Sponsors: no new offer at this heat, an active deal pauses at this heat (nil: never), and it ends at this heat.
    let offerStop: Double
    let pause: Double?
    let end: Double
    /// A pause and an end need this much `legit`. 0: no rule.
    let sponsorLegit: Double
}

/// A warning before a callout. The player can fix the cause before `dueDay`.
struct CalloutRumor: Codable, Identifiable, Hashable {
    var id = UUID()
    let influencerID: String
    let type: CalloutType
    let startDay: Int
    /// The night on which the rumor becomes a callout.
    var dueDay: Int
    let text: String
    let legit: Double
    /// The pack of the player that the rumor is about.
    var sourceID: UUID?
    /// The hidden act that the rumor is about (a lie on a listing).
    var actID: UUID?
    var actKind: HiddenActKind?

    static func causeKey(_ influencerID: String, _ type: CalloutType) -> String { "\(influencerID)|\(type.rawValue)" }
}

/// What the player can do about a rumor.
struct RumorFix: Hashable {
    enum Kind: Hashable { case refund, closeRun, talk }
    let kind: Kind
    let label: String
    let cost: Double
    let detail: String
    let hours: Double
    /// Why the player cannot do it now. Nil: the player can.
    let block: String?
}

extension Balance {
    static func calloutTierRule(_ tier: ReachTier) -> CalloutTierRule {
        switch tier {
        case .micro: CalloutTierRule(heatFactor: 0.6, decayMult: 1.3, rolls: 1, chanceMult: 0.5, maxAttackers: 1, attackBelow: -20,
                                     offerStop: 60, pause: nil, end: 80, sponsorLegit: 0)
        case .mid: CalloutTierRule(heatFactor: 1.0, decayMult: 1.0, rolls: 2, chanceMult: 1.0, maxAttackers: 2, attackBelow: -20,
                                   offerStop: 60, pause: nil, end: 80, sponsorLegit: 0)
        case .macro: CalloutTierRule(heatFactor: 1.8, decayMult: 0.7, rolls: 4, chanceMult: 1.4, maxAttackers: 3, attackBelow: 0,
                                     offerStop: 50, pause: 55, end: 75, sponsorLegit: 0.7)
        case .mega: CalloutTierRule(heatFactor: 3.0, decayMult: 0.45, rolls: 8, chanceMult: 2.0, maxAttackers: 5, attackBelow: 20,
                                    offerStop: 40, pause: 45, end: 65, sponsorLegit: 0.7)
        }
    }

    /// `legit` of each cause.
    static let legitBadPacks = 1.0
    static let legitMisleadingOdds = 1.0
    static let legitPriceGouging = 0.7
    static let legitSnub = 0.5
    static let legitSidedWithRival = 0.3
    static let legitRandomBeef = 0.1
    /// A complaint in public about the pack of an influencer (the `complain` choice): the `legit` of the rumor.
    static let legitComplaint = 0.3
    /// A claim with this much `legit` is a true callout.
    static let calloutTrueLegit = 0.5
    /// The start heat stays in this range.
    static let influencerHeatRange = 10.0...100.0
    /// Scam price: the pack gives less than this share of the price, and the price is above this value. The run needs
    /// this many sales before an influencer sees it.
    static let scamPriceRatio = 0.4
    static let scamPriceMin = 20.0
    static let scamPriceSales = 5
    /// Bad packs: the mean stars of the run are below this value (`packBadRunMinReviews` reviews or more).
    static let badPacksStars = 2.5
    /// The daily chance of a random callout from an influencer with a relationship below `randomBeefRelationship`,
    /// times the volatility.
    static let randomBeefDaily = 0.004
    static let randomBeefRelationship = 20
    /// The drama bait of a gambling backlash multiplies the random chance by 1 + bait x this value.
    static let randomBeefBait = 2.0
    /// An influencer with this relationship or more does not call the player out for packs.
    static let calloutFriendRelationship = 40
    /// An influencer sees the player when they met, or when the followers of the player times this value reach the
    /// floor of the tier of the influencer.
    static let calloutNoticeFactor = 100
    /// A rumor waits this many days. Perk 12 (Tilly, `PerkID.rumorWarning`): this many days.
    static let rumorDays = 2
    static let rumorDaysWarned = 4
    /// One influencer starts the same cause again only after this many days.
    static let rumorCooldownDays = 30
    /// A private talk fixes a rumor about a snub, a side, or a mood: the hours, and the gift as a share of the base
    /// collab price of the influencer, with its limits.
    static let rumorTalkHours = 1.0
    static let rumorTalkGiftShare = 0.1
    static let rumorTalkGift = 20.0...400.0
    static let rumorFixRelationship = 2
    /// Perk 11 (Rex, `PerkID.buryRumor`): the fee as a share of his base collab price, and the days between two uses.
    static let buryRumorFeeShare = 0.5
    static let buryRumorDays = 30
    /// The pile-on and the defense run in this many nights after the start. A successful attack adds this heat, and
    /// a successful defense removes this heat. The chance of one roll is never above the cap.
    static let pileOnDays = 3
    static let pileOnHeat = 8.0
    static let defenseHeat = 10.0
    static let pileOnChanceCap = 0.9
    /// A defender needs this relationship and this trust.
    static let defenseRelationship = 40
    static let defenseTrust = 50.0
    /// Perk 10 (Pia, `PerkID.kidDefense`): her defense in a callout about kids removes this heat.
    static let kidDefenseHeat = 20.0
    /// The follower loss at the end, and the sales penalties while the callout is open.
    static let calloutLossBase = 0.01
    static let calloutLossCap = 0.30
    static let calloutPackPenalty = 0.20
    static let calloutPackPenaltyCap = 0.60
    static let calloutStoreShare = 0.5
    static let calloutStorePenaltyCap = 0.30
    static let punchRange = 0.5...3.5
    static let vulnRange = 0.5...1.5
    /// The follower count of the player in the two formulas is never below this value.
    static let calloutFollowerFloor = 500.0
    /// The replies. Apologize: the heat factor and the follower share on a true callout, the heat factor and the
    /// authenticity on a false one.
    static let apologyTrueFactor = 0.6
    static let apologyFollowerShare = 0.002
    static let apologyFalseFactor = 0.9
    static let apologyFalseAuthenticity = 0.05
    /// Ignore: the heat that a true callout from a Macro or Mega accuser gains, one time.
    static let ignoreHeat = 10.0
    /// Clap back: the heat factor and the authenticity on a true callout with proof, and the heat factor on a false one.
    static let clapBackTrueFactor = 1.3
    static let clapBackAuthenticity = 0.1
    static let clapBackFalseFactor = 0.6
    static let clapBackRelationship = -5
    /// Make it right: the heat factor and the relationship for a full refund and for a part refund, and the heat
    /// factor on a false callout.
    static let makeRightFactor = 0.4
    static let makeRightRelationship = 5
    static let makeRightPartFactor = 0.7
    static let makeRightPartRelationship = 2
    static let makeRightFalseFactor = 0.9
    /// A paused sponsor deal starts again below this heat.
    static let sponsorResumeHeat = 35.0
    /// A callout whose accuser retired loses this share of its heat each night.
    static let calloutRetiredDecay = 0.5
}

// MARK: - The numbers of one callout

@MainActor
extension GameStore {
    /// The reach tier of the influencer accuser, fixed at the start. Nil: a person or a rival, with the old rules.
    func calloutTier(_ c: Callout) -> ReachTier? {
        c.accuserFollowers > 0 ? ReachTier.of(followers: c.accuserFollowers) : nil
    }

    func calloutLegit(_ c: Callout) -> Double { c.legit ?? (c.truth ? 1 : 0) }

    /// The share of the heat that the callout loses each night.
    func calloutDecayRate(_ c: Callout) -> Double {
        guard let tier = calloutTier(c) else { return Balance.calloutDecay }
        let rate = Balance.calloutDecay * Balance.calloutTierRule(tier).decayMult
        // The accuser left: nobody keeps the callout going.
        if case .influencer(let id) = c.accuser, influencerState(id).phase == .retired { return max(rate, Balance.calloutRetiredDecay) }
        return rate
    }

    private var calloutPlayerFollowers: Double { max(Balance.calloutFollowerFloor, Double(data.social.followers)) }

    /// How hard the accuser hits: larger when the accuser is larger than the player.
    func calloutPunch(_ c: Callout) -> Double {
        let raw = 1 + log10(Double(max(1, c.accuserFollowers)) / calloutPlayerFollowers)
        return min(Balance.punchRange.upperBound, max(Balance.punchRange.lowerBound, raw))
    }

    /// How open the player is to a hit: a small account loses a larger share.
    var calloutVulnerability: Double {
        min(Balance.vulnRange.upperBound, max(Balance.vulnRange.lowerBound, 2.2 - 0.3 * log10(calloutPlayerFollowers)))
    }

    /// The share of the followers that the player loses when the callout ends. "Make it right" halves it. A part
    /// refund takes a quarter off.
    func calloutFollowerLoss(_ c: Callout) -> Double {
        guard calloutTier(c) != nil else { return 0 }
        let punch = calloutPunch(c)
        var loss = min(Balance.calloutLossCap,
                       Balance.calloutLossBase * punch * punch * calloutVulnerability * (0.4 + 0.6 * calloutLegit(c)) * c.peak / 100)
        if c.madeRight { loss *= c.partRefund ? 0.75 : 0.5 }
        return loss
    }

    /// The share of the pack sales that one callout takes now.
    func calloutPackPenalty(_ c: Callout) -> Double {
        guard c.target == .player, calloutTier(c) != nil else { return 0 }
        return min(Balance.calloutPackPenaltyCap, c.heat / 100 * Balance.calloutPackPenalty * calloutPunch(c) * calloutVulnerability)
    }

    /// The share of the pack sales of the player that the open influencer callouts take. The largest one counts.
    var packCalloutPenalty: Double { data.callouts.open.map { calloutPackPenalty($0) }.max() ?? 0 }

    /// The share of the store sales and of the listing sales that the open influencer callouts take.
    var storeCalloutPenalty: Double { min(Balance.calloutStorePenaltyCap, packCalloutPenalty * Balance.calloutStoreShare) }

    /// The start heat of a callout from this influencer.
    func influencerStartHeat(_ type: CalloutType, influencerID id: String, legit: Double) -> Double {
        let state = influencerState(id)
        let rule = Balance.calloutTierRule(ReachTier.of(followers: state.followers))
        let heat = type.startHeat * rule.heatFactor * (0.5 + state.trust / 100) * (0.4 + 0.6 * legit)
        return min(Balance.influencerHeatRange.upperBound, max(Balance.influencerHeatRange.lowerBound, heat))
    }

    /// The open callouts about the player with an influencer accuser, hottest first.
    var influencerCallouts: [Callout] {
        data.callouts.open.filter { $0.target == .player && calloutTier($0) != nil }.sorted { $0.heat > $1.heat }
    }
}

// MARK: - The start of a callout, and the rumors

@MainActor
extension GameStore {
    /// Opens a callout from an influencer about the player. Returns the report line. Nil: the callout did not open.
    /// Phase 9 calls this function for a scandal that names the player. It never calls `save()`.
    @discardableResult
    func startInfluencerCallout(_ id: String, type: CalloutType, legit: Double, text: String? = nil, sourceID: UUID? = nil,
                                actID: UUID? = nil, actKind: HiddenActKind? = nil, force: Bool = false) -> String? {
        guard let person = Influencer.id(id), influencerState(id).phase != .retired else { return nil }
        let legit = min(1, max(0, legit))
        let heat = influencerStartHeat(type, influencerID: id, legit: legit)
        let followers = max(1, influencerState(id).followers)
        let truth = legit >= Balance.calloutTrueLegit
        let line = startCallout(type, truth: truth, receipts: legit >= Balance.legitPriceGouging, heat: heat, accuser: .influencer(id),
                                text: text ?? calloutText(type, who: person.name), force: force, actID: actID, actKind: actKind,
                                sourceID: sourceID, legit: legit, accuserFollowers: followers)
        guard line != nil else { return nil }
        data.callouts.causeDay[CalloutRumor.causeKey(id, type)] = data.day
        sentimentCalloutStart(influencerID: id, legit: legit)
        updateInfluencer(id) { $0.met = true }
        rememberInfluencer(id, "They called you out: \(type.label.lowercased()).")
        return line
    }

    /// Opens a callout from one influencer about another one. The player is not the target: the callout has no cost
    /// for the player, and it ends with the tier rules. Phase 9 calls this function from the ambient loop.
    @discardableResult
    func startInfluencerFeud(accuser: String, target: String, type: CalloutType, legit: Double, text: String) -> UUID? {
        guard Influencer.id(accuser) != nil, Influencer.id(target) != nil, accuser != target else { return nil }
        let legit = min(1, max(0, legit))
        let heat = influencerStartHeat(type, influencerID: accuser, legit: legit)
        var c = Callout(type: type, accuser: .influencer(accuser), target: .influencer(target), startDay: data.day, text: text,
                        truth: legit >= Balance.calloutTrueLegit, receipts: false, heat: heat, peak: heat, reason: "It is spreading.", refund: 0)
        c.legit = legit
        c.accuserFollowers = max(1, influencerState(accuser).followers)
        c.acknowledged = true
        data.callouts.open.append(c)
        return c.id
    }

    func calloutText(_ type: CalloutType, who: String) -> String {
        switch type {
        case .badPacks: "\(who) opened your mystery packs on camera. They say the packs are bad."
        case .misleadingOdds: "\(who) counted the pulls of your mystery pack run. They say the odds on the listing are false."
        case .priceGouging: "\(who) says your mystery pack gives almost nothing for its price."
        case .snub: "\(who) says you let them down, and they tell their audience."
        case .sidedWithRival: "\(who) says you took a side against them."
        case .randomBeef: "\(who) is in a bad mood, and you are the subject of the video."
        case .kids: "\(who) says you take advantage of kids."
        case .productIntegrity: "\(who) says your product is not what you say it is."
        case .fairness: "\(who) says you do not play fair."
        case .greed: "\(who) says you clear the shelves for profit."
        case .forbidden: "\(who) says you sell product that you must not sell."
        case .smear: "\(who) says you start drama for views."
        }
    }

    var calloutRumors: [CalloutRumor] { data.callouts.rumors.sorted { $0.dueDay < $1.dueDay } }

    /// The days from a rumor to its callout. Perk 12 gives more warning.
    var rumorWarningDays: Int { perkActive(.rumorWarning) ? Balance.rumorDaysWarned : Balance.rumorDays }

    /// Starts a rumor: the warning before a callout. Returns the report line. Nil: no rumor (the influencer left, the
    /// same cause ran in the last 30 days, or the same rumor is open). It never calls `save()`.
    @discardableResult
    func startRumor(_ id: String, type: CalloutType, legit: Double, text: String? = nil, sourceID: UUID? = nil,
                    actID: UUID? = nil, actKind: HiddenActKind? = nil) -> String? {
        guard let person = Influencer.id(id), influencerState(id).phase != .retired else { return nil }
        let today = data.day
        let key = CalloutRumor.causeKey(id, type)
        if actID == nil, let last = data.callouts.causeDay[key], today - last < Balance.rumorCooldownDays { return nil }
        if data.callouts.rumors.contains(where: { $0.influencerID == id && $0.type == type }) { return nil }
        if data.callouts.open.contains(where: { $0.accuser == .influencer(id) && $0.type == type && $0.target == .player }) { return nil }
        let days = rumorWarningDays
        let rumor = CalloutRumor(influencerID: id, type: type, startDay: today, dueDay: today + days,
                                 text: text ?? calloutText(type, who: person.name), legit: min(1, max(0, legit)),
                                 sourceID: sourceID, actID: actID, actKind: actKind)
        data.callouts.rumors.append(rumor)
        data.callouts.causeDay[key] = today
        updateInfluencer(id) { $0.met = true }
        return "Rumor: \(person.name) plans a video about you (\(type.label.lowercased())). You have \(days) days to fix it."
    }

    /// The unhappy buyers of a pack that a rumor or a callout is about: each paid sale that is not refunded.
    /// Bad packs: 2 stars or fewer. Odds and price: the buyer got less than the price.
    func calloutAffectedSales(type: CalloutType, packID: UUID?) -> (packID: UUID, indexes: [Int], total: Double)? {
        guard let packID, let pack = playerPack(packID) else { return nil }
        let hit = pack.sales.filter { sale in
            guard !sale.refunded, !sale.returned, sale.paid > 0 else { return false }
            switch type {
            case .badPacks: return sale.stars <= 2
            case .misleadingOdds, .priceGouging, .fairness: return sale.got < sale.paid
            default: return false
            }
        }
        guard !hit.isEmpty else { return nil }
        return (packID, hit.map(\.index), hit.reduce(0) { $0 + $1.paid })
    }

    /// The gift of a private talk with this influencer.
    private func rumorTalkGift(_ id: String) -> Double {
        guard let person = Influencer.id(id) else { return Balance.rumorTalkGift.lowerBound }
        let base = (person.priceRange.lowerBound + person.priceRange.upperBound) / 2
        return min(Balance.rumorTalkGift.upperBound, max(Balance.rumorTalkGift.lowerBound, (base * Balance.rumorTalkGiftShare).rounded()))
    }

    /// The way to fix the cause of a rumor, with its cost.
    func rumorFix(_ rumor: CalloutRumor) -> RumorFix {
        let name = Influencer.id(rumor.influencerID)?.name ?? "The influencer"
        if rumor.type == .priceGouging, let pack = rumor.sourceID.flatMap({ playerPack($0) }), packRun(pack.runID)?.closed == false {
            return RumorFix(kind: .closeRun, label: "Close the run", cost: 0,
                            detail: "Take \(pack.name) off sale. The unsold items come back to you.", hours: 0, block: nil)
        }
        if let hit = calloutAffectedSales(type: rumor.type, packID: rumor.sourceID) {
            return RumorFix(kind: .refund, label: "Refund \(hit.indexes.count) \(hit.indexes.count == 1 ? "buyer" : "buyers") · \(money(hit.total))",
                            cost: hit.total, detail: "Give each unhappy buyer the money back. \(name) drops the video.",
                            hours: 0, block: canAfford(hit.total) ? nil : "You need \(money(hit.total)).")
        }
        let gift = rumorTalkGift(rumor.influencerID)
        var block: String?
        if !canAfford(gift) { block = "You need \(money(gift))." }
        else if hoursLeft < Balance.rumorTalkHours { block = "You need \(Int(Balance.rumorTalkHours)) hour today." }
        return RumorFix(kind: .talk, label: "Talk in private · \(money(gift))", cost: gift,
                        detail: "Call \(name) and send a gift. It takes \(Int(Balance.rumorTalkHours)) hour.",
                        hours: Balance.rumorTalkHours, block: block)
    }

    /// The player fixes the cause of a rumor. Returns one line for the screen.
    @discardableResult
    func fixRumor(_ rumorID: UUID) -> String {
        guard let rumor = data.callouts.rumors.first(where: { $0.id == rumorID }) else { return "" }
        let fix = rumorFix(rumor)
        if let block = fix.block { return block }
        let name = Influencer.id(rumor.influencerID)?.name ?? "The influencer"
        let out: String
        switch fix.kind {
        case .closeRun:
            if let packID = rumor.sourceID { closePlayerPack(packID) }
            out = "You took the pack off sale. \(name) dropped the video."
        case .refund:
            if let hit = calloutAffectedSales(type: rumor.type, packID: rumor.sourceID) {
                for index in hit.indexes { refundPackSale(hit.packID, index: index) }
            }
            out = "You gave the buyers \(money(fix.cost)) back. \(name) dropped the video."
        case .talk:
            guard spendHours(fix.hours) else { return "You have no time today." }
            addLedger(-fix.cost, .creatorPayouts, "Gift · \(name)")
            touchInfluencer(rumor.influencerID)
            out = "You talked to \(name) in private. They dropped the video."
        }
        data.callouts.rumors.removeAll { $0.id == rumorID }
        changeRelationship(rumor.influencerID, by: Balance.rumorFixRelationship, note: "You fixed a problem before they posted about it.")
        log(out, cash: fix.kind == .talk ? -fix.cost : nil)
        saveNow()
        return out
    }

    // MARK: Perk 11 (Rex, `PerkID.buryRumor`)

    /// The fee to bury one rumor: half of the base collab price of the owner of the perk.
    var buryRumorFee: Double {
        guard let owner = Influencer.catalog.first(where: { $0.perk.id == .buryRumor }) else { return 0 }
        return ((owner.priceRange.lowerBound + owner.priceRange.upperBound) / 2 * Balance.buryRumorFeeShare).rounded()
    }

    /// The owner of the perk, when the perk is active. Nil: the rumor screen shows no button.
    var buryRumorOwner: Influencer? {
        perkActive(.buryRumor) ? Influencer.catalog.first { $0.perk.id == .buryRumor } : nil
    }

    /// Why the player cannot bury a rumor now. Nil: the player can.
    func buryRumorBlock(_ rumor: CalloutRumor) -> String? {
        guard let owner = buryRumorOwner else { return "You do not have this perk." }
        if rumor.influencerID == owner.id { return "\(owner.name) does not bury their own video." }
        let wait = data.callouts.buryDay + Balance.buryRumorDays - data.day
        if wait > 0 { return "\(owner.name) buries one rumor each \(Balance.buryRumorDays) days. \(wait) \(wait == 1 ? "day" : "days") left." }
        if !canAfford(buryRumorFee) { return "You need \(money(buryRumorFee))." }
        return nil
    }

    /// Pays the owner of the perk to cancel one rumor. The hidden act stays: a lie on a listing is hidden again, and
    /// it can come out one more time. The cooldown of the influencer and of the run stays, so the same influencer
    /// does not start the same rumor the next night.
    @discardableResult
    func buryRumor(_ rumorID: UUID) -> String {
        guard let rumor = data.callouts.rumors.first(where: { $0.id == rumorID }) else { return "" }
        if let block = buryRumorBlock(rumor) { return block }
        guard let owner = buryRumorOwner else { return "" }
        let fee = buryRumorFee
        addLedger(-fee, .creatorPayouts, "Bury a rumor · \(owner.name)")
        data.callouts.buryDay = data.day
        data.callouts.rumors.removeAll { $0.id == rumorID }
        // The hidden act is hidden again. The daily roll of the pack can find the lie one more time.
        if let actID = rumor.actID {
            if let i = data.hiddenActs.firstIndex(where: { $0.id == actID }) {
                data.hiddenActs[i].exposed = false
                data.hiddenActs[i].revealDay = nil
            }
            if let packID = rumor.sourceID {
                updatePack(packID) { pack in
                    for l in pack.lies.indices where pack.lies[l].actID == actID { pack.lies[l].discoveredDay = nil }
                }
            }
        }
        let out = "\(owner.name) buried the rumor for \(money(fee)). The cause is still there."
        log(out, cash: -fee)
        saveNow()
        return out
    }
}

// MARK: - The causes, each night

@MainActor
extension GameStore {
    /// An influencer who can call the player out: not retired, not a friend, and they see the player.
    private func calloutCandidates(friendBelow: Int = Balance.calloutFriendRelationship) -> [Influencer] {
        let reach = data.social.followers * Balance.calloutNoticeFactor
        return Influencer.catalog.filter { person in
            let state = influencerState(person.id)
            guard state.phase != .retired, state.relationship < friendBelow else { return false }
            return state.met || ReachTier.of(followers: state.followers).floor <= reach
        }.sorted { $0.id < $1.id }
    }

    /// One accuser for a cause with no fixed influencer. A volatile influencer with a bad relationship is more likely.
    private func pickAccuser(type: CalloutType, seed: UInt64) -> Influencer? {
        let today = data.day
        let pool = calloutCandidates().filter { person in
            if let last = data.callouts.causeDay[CalloutRumor.causeKey(person.id, type)], today - last < Balance.rumorCooldownDays { return false }
            return true
        }
        guard !pool.isEmpty else { return nil }
        let weights = pool.map { max(0.05, $0.volatility) * (1 - Double(influencerState($0.id).relationship) / 100) }
        var rng = SplitMix64(seed: seed)
        var roll = rng.unit() * weights.reduce(0, +)
        for (person, weight) in zip(pool, weights) {
            roll -= weight
            if roll <= 0 { return person }
        }
        return pool.last
    }

    private func calloutSeed(_ parts: UInt64...) -> UInt64 {
        parts.reduce(SplitMix64.mix(data.marketSeed, UInt64(max(0, data.day)), 0xCA11_0075)) { SplitMix64.mix($0, $1) }
    }

    /// A lie on a pack listing came out. An influencer who sees the player starts a rumor in place of the buyer
    /// callout. Nil: no influencer sees it, and the buyer callout opens with the old rules.
    func packLieRumor(_ a: HiddenAct) -> String? {
        guard a.kind == .falseOdds || a.kind == .falseChase || a.kind == .pulledChase else { return nil }
        guard let person = pickAccuser(type: .misleadingOdds, seed: calloutSeed(SplitMix64.hash(a.id.uuidString), 0x0DD5)) else { return nil }
        let text = a.kind.calloutText.replacingOccurrences(of: "{who}", with: person.name)
        return startRumor(person.id, type: .misleadingOdds, legit: Balance.legitMisleadingOdds, text: text, sourceID: a.sourceID,
                          actID: a.id, actKind: a.kind)
    }

    /// The player refused or missed a deal with this influencer. A volatile influencer starts a rumor.
    /// Model/Collabs.swift calls this function.
    @discardableResult
    func snubInfluencer(_ id: String, what: String) -> String? {
        guard let person = Influencer.id(id) else { return nil }
        var rng = SplitMix64(seed: calloutSeed(SplitMix64.hash(id), 0x5_10B))
        guard rng.chance(min(Balance.pileOnChanceCap, person.volatility)) else { return nil }
        return startRumor(id, type: .snub, legit: Balance.legitSnub, text: "\(person.name) says \(what), and they plan to tell their audience.")
    }

    /// The player made a collab with this influencer. One rival of the influencer can start a rumor.
    /// Model/Collabs.swift calls this function.
    @discardableResult
    func sidedWith(_ id: String) -> String? {
        guard let person = Influencer.id(id) else { return nil }
        let rivals = Set(person.rivals + Influencer.catalog.filter { $0.rivals.contains(id) }.map(\.id)).sorted()
        for rival in rivals {
            guard let other = Influencer.id(rival) else { continue }
            let state = influencerState(rival)
            guard state.phase != .retired, state.relationship < Balance.calloutFriendRelationship else { continue }
            var rng = SplitMix64(seed: calloutSeed(SplitMix64.hash(rival), SplitMix64.hash(id), 0x51DE))
            guard rng.chance(min(Balance.pileOnChanceCap, other.volatility)) else { continue }
            if let line = startRumor(rival, type: .sidedWithRival, legit: Balance.legitSidedWithRival,
                                     text: "\(other.name) saw your collab with \(person.name). They say you took a side.") {
                return line
            }
        }
        return nil
    }

    /// Runs at End Day, before the heat moves: the causes that start a rumor, and the rumors that are due.
    func influencerCalloutsEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        // A rumor from an influencer who left goes away.
        let gone = Set(data.callouts.rumors.map(\.influencerID).filter { influencerState($0).phase == .retired })
        data.callouts.rumors.removeAll { gone.contains($0.influencerID) }

        // The complaint of the `complain` choice (Model/InfluencerPacks.swift).
        for person in Influencer.catalog {
            guard let day = influencerState(person.id).complaintDay else { continue }
            let key = "\(person.id)|complaint"
            guard data.callouts.causeDay[key] != day else { continue }
            data.callouts.causeDay[key] = day
            if let line = startRumor(person.id, type: .randomBeef, legit: Balance.legitComplaint,
                                     text: "\(person.name) did not like your complaint about their pack. They plan an answer.") {
                lines.append(line)
            }
        }

        // The packs of the player: bad packs and a scam price. One time for each run.
        for pack in playerPacks where !pack.isDraft {
            guard let runID = pack.runID, let run = packRun(runID) else { continue }
            if let closed = pack.closedDay, today - closed > 7 { continue }
            let reviews = packReviews(runID: runID)
            let badKey = "run|\(runID.uuidString)|\(CalloutType.badPacks.rawValue)"
            if data.callouts.causeDay[badKey] == nil, reviews.count >= Balance.packBadRunMinReviews,
               Double(reviews.reduce(0) { $0 + $1.stars }) / Double(reviews.count) < Balance.badPacksStars,
               let person = pickAccuser(type: .badPacks, seed: calloutSeed(SplitMix64.hash(runID.uuidString), 0xBAD)),
               let line = startRumor(person.id, type: .badPacks, legit: Balance.legitBadPacks,
                                     text: "\(person.name) read the reviews of \(pack.name). They plan a video about bad packs.", sourceID: pack.id) {
                data.callouts.causeDay[badKey] = today
                lines.append(line)
            }
            let scamKey = "run|\(runID.uuidString)|\(CalloutType.priceGouging.rawValue)"
            if data.callouts.causeDay[scamKey] == nil, !run.closed, pack.price > Balance.scamPriceMin,
               pack.sales.count >= Balance.scamPriceSales, packStats(pack).ratio < Balance.scamPriceRatio,
               let person = pickAccuser(type: .priceGouging, seed: calloutSeed(SplitMix64.hash(runID.uuidString), 0x5CA)),
               let line = startRumor(person.id, type: .priceGouging, legit: Balance.legitPriceGouging,
                                     text: "\(person.name) did the math on \(pack.name). They plan a video about the price.", sourceID: pack.id) {
                data.callouts.causeDay[scamKey] = today
                lines.append(line)
            }
        }

        // An invitation that the player did not answer by the last day of the week is a refused deal.
        if today % 7 == 6, let invite = collabInvite, let line = snubInfluencer(invite, what: "you did not answer their invitation") {
            lines.append(line)
        }

        // A random callout: a volatile influencer with a low relationship.
        let bait = 1 + data.callouts.dramaBait * Balance.randomBeefBait
        let drama = auraMultiplier(.dramaRisk)
        for person in calloutCandidates(friendBelow: Balance.randomBeefRelationship) {
            var rng = SplitMix64(seed: calloutSeed(SplitMix64.hash(person.id), 0xBEEF))
            guard rng.chance(Balance.randomBeefDaily * person.volatility * bait * drama) else { continue }
            if let line = startRumor(person.id, type: .randomBeef, legit: Balance.legitRandomBeef) { lines.append(line) }
        }

        // The rumors that are due become callouts, unless the cause is gone.
        let due = data.callouts.rumors.filter { $0.dueDay <= today }
        data.callouts.rumors.removeAll { $0.dueDay <= today }
        for rumor in due {
            let name = Influencer.id(rumor.influencerID)?.name ?? "The influencer"
            if rumorCauseGone(rumor) {
                lines.append("\(name) dropped the video about you. The cause is gone.")
                continue
            }
            if let line = startInfluencerCallout(rumor.influencerID, type: rumor.type, legit: rumor.legit, text: rumor.text,
                                                 sourceID: rumor.sourceID, actID: rumor.actID, actKind: rumor.actKind) {
                lines.append(line)
            }
        }
        return lines
    }

    /// The cause of a rumor about a pack is gone: the run is closed or its price is fair, or each unhappy buyer has
    /// the money back.
    private func rumorCauseGone(_ rumor: CalloutRumor) -> Bool {
        switch rumor.type {
        case .priceGouging:
            guard let pack = rumor.sourceID.flatMap({ playerPack($0) }), let run = packRun(pack.runID) else { return true }
            return run.closed || pack.price <= Balance.scamPriceMin || packStats(pack).ratio >= Balance.scamPriceRatio
        case .badPacks:
            return rumor.sourceID != nil && calloutAffectedSales(type: .badPacks, packID: rumor.sourceID) == nil
        default:
            return false
        }
    }
}

// MARK: - The pile-on and the defense

@MainActor
extension GameStore {
    /// The rolls of one night. In the first 3 nights after the start, other influencers join the accuser or defend the
    /// player. Each roll tests one influencer who is not in the callout yet. Returns the report lines. It changes only
    /// the callout that it gets, and the memory of the influencers.
    func calloutCrowdRolls(_ c: inout Callout, today: Int) -> [String] {
        guard c.target == .player, c.fallFrom == nil else { return [] }
        let night = today - c.startDay
        guard night >= 1, night <= Balance.pileOnDays else { return [] }
        var lines: [String] = []
        var accuserID: String?
        if case .influencer(let id) = c.accuser { accuserID = id }
        func free(_ id: String) -> Bool {
            id != accuserID && !c.allies.contains(id) && !c.attackers.contains(id) && influencerState(id).phase != .retired
        }

        // Perk 10: the owner defends the player in each callout about kids, one time.
        if night == 1, c.type == .kids, perkActive(.kidDefense),
           let owner = Influencer.catalog.first(where: { $0.perk.id == .kidDefense }), free(owner.id) {
            c.heat = max(0, c.heat - Balance.kidDefenseHeat)
            c.allies.append(owner.id)
            c.reason = "\(owner.name) defended you."
            rememberInfluencer(owner.id, "They defended you in a callout.")
            lines.append("\(owner.name) defended you. The heat fell \(Int(Balance.kidDefenseHeat)).")
        }

        guard let tier = calloutTier(c) else { return lines }
        let rule = Balance.calloutTierRule(tier)
        let legit = calloutLegit(c)
        // The rolls of the tier, spread over the nights.
        func share(_ k: Int) -> Int { Int((Double(rule.rolls * k) / Double(Balance.pileOnDays)).rounded(.up)) }
        let count = share(night) - share(night - 1)
        guard count > 0 else { return lines }
        let circle = Set(accuserID.flatMap { Influencer.id($0)?.circle } ?? [])
        var rng = SplitMix64(seed: SplitMix64.mix(data.marketSeed, SplitMix64.hash(c.id.uuidString), UInt64(max(0, today)), 0xF11E))
        for _ in 0..<count {
            // The attack.
            c.attackRolls += 1
            let attackPool = Influencer.catalog.filter { person in
                free(person.id) && (circle.contains(person.id) || influencerState(person.id).relationship < rule.attackBelow)
            }.sorted { $0.id < $1.id }
            if c.attackers.count < rule.maxAttackers, !attackPool.isEmpty {
                let person = attackPool[rng.below(attackPool.count)]
                if rng.chance(min(Balance.pileOnChanceCap, person.volatility * legit * rule.chanceMult)) {
                    c.heat = min(100, c.heat + Balance.pileOnHeat)
                    c.attackers.append(person.id)
                    c.reason = "\(person.name) joined in."
                    rememberInfluencer(person.id, "They joined a callout about you.")
                    lines.append("\(person.name) joined the callout about you. Heat +\(Int(Balance.pileOnHeat)).")
                }
            }
            // The defense.
            c.defenseRolls += 1
            let defensePool = Influencer.catalog.filter { person in
                let state = influencerState(person.id)
                return free(person.id) && state.relationship >= Balance.defenseRelationship && state.trust >= Balance.defenseTrust
            }.sorted { $0.id < $1.id }
            if !defensePool.isEmpty {
                let person = defensePool[rng.below(defensePool.count)]
                let rel = Double(influencerState(person.id).relationship)
                if rng.chance(min(Balance.pileOnChanceCap, rel / 100 * (1 - legit) * rule.chanceMult)) {
                    let kid = c.type == .kids && person.perk.id == .kidDefense && perkActive(of: person)
                    let cool = kid ? Balance.kidDefenseHeat : Balance.defenseHeat
                    c.heat = max(0, c.heat - cool)
                    c.allies.append(person.id)
                    c.reason = "\(person.name) defended you."
                    rememberInfluencer(person.id, "They defended you in a callout.")
                    lines.append("\(person.name) defended you. Heat -\(Int(cool)).")
                }
            }
        }
        c.peak = max(c.peak, c.heat)
        return lines
    }
}

// MARK: - The replies

@MainActor
extension GameStore {
    /// The apology, for each callout. True: the heat falls much, and some followers leave. False: the heat falls
    /// little, and the player looks weak.
    func apologyResult(_ callout: Callout) -> (Callout, String) {
        var c = callout
        c.reply = .apologize
        c.replyDay = data.day
        if c.truth {
            c.heat *= Balance.apologyTrueFactor
            let loss = Int((Double(data.social.followers) * Balance.apologyFollowerShare).rounded())
            data.social.followers = max(0, data.social.followers - loss)
            c.reason = "You apologized. Most people accept it."
            return (c, "You apologized. The heat fell to \(Int(c.heat)). \(loss.formatted()) followers left.")
        }
        c.heat *= Balance.apologyFalseFactor
        data.social.authenticity = max(0, data.social.authenticity - Balance.apologyFalseAuthenticity)
        c.reason = "You apologized for a thing that you did not do."
        return (c, "You apologized for a claim that is not true. The heat fell little, and it cost you authenticity.")
    }

    /// What "make it right" pays on an influencer callout: the refunds of the unhappy buyers, or goodwill.
    func influencerMakeRightCost(_ c: Callout) -> Double {
        if c.truth, let hit = calloutAffectedSales(type: c.type, packID: c.sourceID) { return hit.total }
        return goodwill(heat: c.heat)
    }

    /// What each reply needs on a callout from an influencer.
    func influencerReplyBlock(_ c: Callout, _ reply: CalloutReply) -> String? {
        switch reply {
        case .silent:
            return nil
        case .apologize:
            if !hasAccount { return "You need a social account to post a reply." }
            if c.reply != nil { return "You already answered in public." }
            return nil
        case .deny:
            return "A plain denial does not work against a creator with an audience. Apologize, clap back, or make it right."
        case .makeRight:
            if c.madeRight, !c.partRefund { return "You already made it right." }
            if !c.truth, c.partRefund { return "You already paid. It changed little." }
            if c.truth, let hit = calloutAffectedSales(type: c.type, packID: c.sourceID) {
                let least = playerPack(hit.packID)?.sales.filter { hit.indexes.contains($0.index) }.map(\.paid).min() ?? hit.total
                return canAfford(least) ? nil : "You need \(money(least)) for one refund."
            }
            if c.madeRight { return "You already made it right." }
            let cost = goodwill(heat: c.heat)
            return canAfford(cost) ? nil : "You need \(money(cost))."
        case .counter:
            if !hasAccount { return "You need a social account to post a reply." }
            if c.reply == .counter { return "You already hit back." }
            if c.reply == .apologize { return "You already apologized. Hitting back now looks false." }
            return nil
        }
    }

    /// The label of a reply. An influencer callout has its own words for two replies.
    func replyLabel(_ c: Callout, _ reply: CalloutReply) -> String {
        guard calloutTier(c) != nil else { return reply.label }
        switch reply {
        case .silent: return "Ignore"
        case .counter: return "Clap back"
        default: return reply.label
        }
    }

    /// The cost of a reply on an influencer callout, for the sheet, before the player selects it.
    func influencerReplyEffect(_ c: Callout, _ reply: CalloutReply) -> String {
        let tier = calloutTier(c) ?? .micro
        let daily = Int((calloutDecayRate(c) * 100).rounded())
        switch reply {
        case .silent:
            if c.truth, tier == .macro || tier == .mega, !c.ignored {
                return "The audience of a \(tier.label) creator reads silence as guilt: heat +\(Int(Balance.ignoreHeat)). Then the heat falls \(daily)% each day."
            }
            return "No cost now. The heat falls \(daily)% each day."
        case .apologize:
            let loss = Int((Double(data.social.followers) * Balance.apologyFollowerShare).rounded())
            return c.truth ? "Heat \(Int(c.heat)) to \(Int(c.heat * Balance.apologyTrueFactor)). About \(loss.formatted()) followers leave."
                           : "Heat \(Int(c.heat)) to \(Int(c.heat * Balance.apologyFalseFactor)). It costs \(Int(Balance.apologyFalseAuthenticity * 100)) points of authenticity."
        case .deny:
            return "Not possible against a creator."
        case .makeRight:
            let cost = influencerMakeRightCost(c)
            if !c.truth {
                return "You pay \(money(cost)) in goodwill. Heat \(Int(c.heat)) to \(Int(c.heat * Balance.makeRightFalseFactor)). The claim is not true, so the money changes little."
            }
            if let hit = calloutAffectedSales(type: c.type, packID: c.sourceID) {
                let all = canAfford(hit.total)
                let factor = all ? Balance.makeRightFactor : Balance.makeRightPartFactor
                return "Refund \(hit.indexes.count) \(hit.indexes.count == 1 ? "buyer" : "buyers"): \(money(hit.total)). "
                    + (all ? "" : "You cannot pay all of it now: a part refund has half of the effect. ")
                    + "Heat \(Int(c.heat)) to \(Int(c.heat * factor)). The follower loss at the end is \(all ? "half" : "a quarter less")."
            }
            return "You pay \(money(cost)) in goodwill. Heat \(Int(c.heat)) to \(Int(c.heat * Balance.makeRightFactor)). The follower loss at the end is half."
        case .counter:
            if c.truth {
                return "Heat \(Int(c.heat)) to \(Int(min(100, c.heat * Balance.clapBackTrueFactor)))."
                    + (c.receipts ? " They have proof: it also costs \(Int(Balance.clapBackAuthenticity * 100)) points of authenticity." : "")
                    + " The relationship falls \(-Balance.clapBackRelationship)."
            }
            return "You show your receipts. Heat \(Int(c.heat)) to \(Int(c.heat * Balance.clapBackFalseFactor)). The callout fails and costs nothing at the end."
        }
    }

    /// The followers that the callout costs at the end, with the heat it has now.
    func calloutLossPreview(_ c: Callout) -> Int {
        Int((Double(data.social.followers) * calloutFollowerLoss(c)).rounded())
    }

    /// The player answers a callout from an influencer. `replyBlock` ran before. Returns one line for the sheet.
    func replyToInfluencerCallout(_ id: UUID, _ reply: CalloutReply) -> String {
        guard let first = callout(id) else { return "" }
        let tier = calloutTier(first) ?? .micro
        var accuserID: String?
        if case .influencer(let who) = first.accuser { accuserID = who }
        let who = name(of: first.accuser)
        // The money moves first, because a refund changes the packs and the ledger.
        var paid = 0.0
        var full = true
        if reply == .makeRight {
            if first.truth, let hit = calloutAffectedSales(type: first.type, packID: first.sourceID), let pack = playerPack(hit.packID) {
                // The oldest sales first. A sale that the player cannot pay stays open.
                for sale in pack.sales where hit.indexes.contains(sale.index) {
                    if canAfford(sale.paid) {
                        refundPackSale(hit.packID, index: sale.index)
                        paid += sale.paid
                    } else {
                        full = false
                    }
                }
            } else {
                paid = goodwill(heat: first.heat)
                addLedger(-paid, .refund, "Goodwill · \(who)")
            }
        }
        guard let i = data.callouts.open.firstIndex(where: { $0.id == id }) else { return "" }
        var c = data.callouts.open[i]
        var out: String
        var relationship = 0
        switch reply {
        case .silent:
            if c.truth, tier == .macro || tier == .mega, !c.ignored {
                c.heat = min(100, c.heat + Balance.ignoreHeat)
                c.peak = max(c.peak, c.heat)
                c.ignored = true
                c.reason = "You said nothing. People read it as guilt."
                out = "You said nothing. The audience of \(who) read it as guilt. Heat \(Int(c.heat))."
            } else {
                c.ignored = true
                c.reason = "You ignored it. It fades on its own."
                out = "You ignored it. The heat falls \(Int((calloutDecayRate(c) * 100).rounded()))% each day."
            }
        case .apologize:
            (c, out) = apologyResult(c)
        case .deny:
            return influencerReplyBlock(c, .deny) ?? ""
        case .makeRight:
            if !c.truth {
                c.heat *= Balance.makeRightFalseFactor
                c.partRefund = true
                c.reason = "You paid, but the claim was not about money."
                out = "You paid \(money(paid)). The claim is not true, so it changed little. Heat \(Int(c.heat))."
            } else if full {
                // A full refund after a part refund gives the rest of the effect.
                c.heat *= c.partRefund ? Balance.makeRightFactor / Balance.makeRightPartFactor : Balance.makeRightFactor
                relationship = c.partRefund ? Balance.makeRightRelationship - Balance.makeRightPartRelationship : Balance.makeRightRelationship
                c.madeRight = true
                c.partRefund = false
                c.sourceSettled = true
                c.reason = "You made it right."
                out = "You paid \(money(paid)) and made it right. Heat \(Int(c.heat))."
            } else {
                if !c.partRefund {
                    c.heat *= Balance.makeRightPartFactor
                    relationship = Balance.makeRightPartRelationship
                }
                c.madeRight = true
                c.partRefund = true
                c.reason = "You paid a part of the refunds."
                out = "You paid \(money(paid)). It is a part of the refunds, so it has half of the effect. Heat \(Int(c.heat))."
            }
            if c.reply == nil { c.replyDay = data.day }
        case .counter:
            c.reply = .counter
            c.replyDay = data.day
            relationship = Balance.clapBackRelationship
            if c.truth {
                c.heat = min(100, c.heat * Balance.clapBackTrueFactor)
                c.peak = max(c.peak, c.heat)
                if c.receipts { data.social.authenticity = max(0, data.social.authenticity - Balance.clapBackAuthenticity) }
                c.reason = "You hit back. People are watching."
                out = "You hit back at \(who). The claim is true, so the heat rose to \(Int(c.heat))."
                    + (c.receipts ? " They posted proof, and it cost you authenticity." : "")
            } else {
                c.heat *= Balance.clapBackFalseFactor
                c.reason = "You showed your receipts."
                out = "You showed your receipts. The claim of \(who) fell apart. Heat \(Int(c.heat))."
            }
        }
        c.acknowledged = true
        data.callouts.open[i] = c
        if let accuserID, relationship != 0 {
            changeRelationship(accuserID, by: relationship, note: reply == .counter ? "You hit back in public." : "You made it right.")
        }
        if hasAccount, reply != .silent { postResponse(subject: "\(replyLabel(c, reply)) · \(who)", heat: c.heat) }
        log(out, cash: paid > 0 ? -paid : nil)
        save()
        return out
    }
}

// MARK: - Sponsors

@MainActor
extension GameStore {
    /// No new sponsor offer at this heat or more. It replaces `Balance.calloutSponsorBlockHeat` at each place that
    /// tests `hottestCallout`. A callout from a Macro or Mega influencer stops the offers at a lower heat.
    var sponsorBlockHeat: Double {
        let stops = influencerCallouts.compactMap { c -> Double? in
            guard let tier = calloutTier(c) else { return nil }
            let stop = Balance.calloutTierRule(tier).offerStop
            return c.heat >= stop ? stop : nil
        }
        return min(Balance.calloutSponsorBlockHeat, stops.min() ?? Balance.calloutSponsorBlockHeat)
    }

    /// The sponsor deal that a callout paused. It gives no pay and no gifts until the heat falls.
    var pausedDeal: SponsorOffer? { data.social.offers.first { $0.accepted && $0.pausedDay != nil } }

    /// Runs at End Day, after the heat moved: a hot influencer callout pauses or ends the active sponsor deal, and a
    /// paused deal starts again below `sponsorResumeHeat`.
    func sponsorCalloutEndDay() -> [String] {
        guard let i = data.social.offers.firstIndex(where: { $0.accepted }) else { return [] }
        let offer = data.social.offers[i]
        let today = data.day
        let hot = influencerCallouts.first
        var lines: [String] = []
        if let c = hot, let tier = calloutTier(c) {
            let rule = Balance.calloutTierRule(tier)
            let proven = calloutLegit(c) >= rule.sponsorLegit
            if proven, c.heat >= rule.end {
                data.social.offers.remove(at: i)
                if let sponsor = Sponsor.of(offer) { noteSponsor(sponsor.id, "They ended a deal during a callout about you.") }
                return ["\(offer.brand) ended your deal. The callout from \(name(of: c.accuser)) is too hot for them."]
            }
            if offer.pausedDay == nil, proven, let pause = rule.pause, c.heat >= pause {
                data.social.offers[i].pausedDay = today
                lines.append("\(offer.brand) paused your deal during the callout. It pays nothing until the heat is below \(Int(Balance.sponsorResumeHeat)).")
            }
        }
        guard data.social.offers.indices.contains(i), let pausedDay = data.social.offers[i].pausedDay else { return lines }
        if pausedDay != today {
            // Each paused day moves the deadline, and the goods that did not arrive yet.
            if let end = data.social.offers[i].deadlineDay { data.social.offers[i].deadlineDay = end + 1 }
            if var book = data.social.sponsorBook {
                for p in book.packs.indices where book.packs[p].offerID == offer.id && book.packs[p].arrivalDay > today {
                    book.packs[p].arrivalDay += 1
                }
                data.social.sponsorBook = book
            }
        }
        if (hot?.heat ?? 0) < Balance.sponsorResumeHeat {
            data.social.offers[i].pausedDay = nil
            lines.append("\(offer.brand) started your deal again.")
        }
        return lines
    }
}
