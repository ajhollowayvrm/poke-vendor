import Foundation

// The other sales channels of a player pack, and the marketing (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 9,
// Sales channels and Marketing). The sale itself, the reviews and the money are in Model/PlayerPacks.swift.

extension Balance {
    // MARK: Social campaign
    static let packSocialMinFollowers = 1_000
    /// The share of the followers that see the pack on each day of the campaign.
    static let packSocialReach = 0.02
    static let packSocialDays = 5
    /// A bad social review costs this share of the followers, and this many at least.
    static let packSocialBadLoss: [Int: Double] = [1: 0.002, 2: 0.001]
    static let packSocialBadLossMin = 3

    // MARK: Convention booth
    static let packBoothMax = 40
    /// This many 1-star opens at the table stop the pack sales of the show.
    static let packBoothAngryStop = 2
    /// The people who walk past the pack stack between two visitors.
    static let packBoothPassers = 8.0
    static let packBoothChanceMax = 0.9

    // MARK: Own storefront
    /// The share of the store customers that look at the packs.
    static let packStoreLook = 0.5
    /// The loyalty adds to the look share: 0 at loyalty 0, this value at loyalty 100.
    static let packStoreLoyaltyLook = 0.5
    /// The loyalty change of one store pack sale, by stars. A sale with no entry changes nothing.
    static let packStoreLoyalty: [Int: Double] = [1: -0.5, 2: -0.25, 4: 0.1, 5: 0.2]
    /// The most local reviews from pack sales in one day.
    static let packStoreReviewsPerDay = 3

    // MARK: Marketing
    static let packPostHours = 1.0
    /// The post of the player lifts the sales of the run by this factor, for `packPostHypeDays` days.
    static let packPostHype = 1.3
    static let packPostHypeDays = 3
    /// The fee of a pack promotion, as a share of the collab fee.
    static let packPromoFeeShare = 0.6
    /// The share of the followers of the influencer that the promotion reaches, before the overlap.
    static let packPromoReach = 0.01
    static let packPromoDays = 7
    /// An influencer with this trust or more refuses a pack whose mean unit is below this share of the price.
    static let packPromoTrust = 70.0
    static let packPromoMinRatio = 0.5
    /// A gift for a video: the relationship or the Trust Score that the player needs.
    static let packGiftRelationship = 0
    static let packGiftTrust = 70.0
    static let packGiftDays = 5
    /// The value of the gifted unit as a share of the price: at or above `good` the video is good, below `bad` it is bad.
    static let packGiftGood = 0.8
    static let packGiftBad = 0.45
    /// A good video: its reach as a share of a paid promotion, and the hype of the run.
    static let packGiftReachShare = 0.5
    static let packGiftGoodHype = 1.1
    /// A bad video: the hype falls by this much for each 10,000 viewers, down to the floor. The player loses this
    /// share of the viewers as followers, and this much authenticity.
    static let packGiftBadHypeStep = 0.1
    static let packGiftBadHypeFloor = 0.5
    static let packGiftBadFollowers = 0.02
    static let packGiftBadAuth = 0.02
    static let packGiftRelGood = 4
    static let packGiftRelBad = -6
    /// Perk 23 (`PerkID.softBadPacks`): a bad gifted pull on a video costs this share.
    static let perkSoftBadPacks = 0.7
}

/// The result of a gifted pack on a video.
struct PackGiftResult: Hashable {
    let influencer: String
    let got: Double
    let price: Double
    let good: Bool
    let bad: Bool
    let reach: Double
    let followersLost: Int
    var text: String {
        let pull = "\(influencer) opened the pack on video and pulled \(money(got)) from a \(money(price)) pack."
        if good { return pull + " The video is good for the run." }
        if bad { return pull + " The video is bad for the run.\(followersLost > 0 ? " You lost \(followersLost.formatted()) followers." : "")" }
        return pull + " The video changed little."
    }
}

@MainActor
extension GameStore {
    // MARK: Channels

    /// The reason why the player cannot sell packs on a channel that is not the online listing. Nil: the channel is open.
    func packOtherChannelLock(_ channel: PackChannel) -> String? {
        switch channel {
        case .online:
            return nil
        case .social:
            if !hasAccount { return "You have no social account." }
            let need = Balance.packSocialMinFollowers
            return data.social.followers >= need ? nil : "You need \(need.formatted()) followers."
        case .booth:
            return data.creator.packSeller.boothBanned ? "A venue banned your packs for the next large show." : nil
        case .store:
            guard let s = data.cardStore else { return "You have no store." }
            return s.has(.packDisplay) ? nil : "Your store needs the \(StoreFixture.packDisplay.name.lowercased())."
        }
    }

    /// True while the channel sells the pack at End Day.
    func packChannelActive(_ pack: PlayerPack, channel: PackChannel) -> Bool {
        switch channel {
        case .online: return true
        case .social:
            guard let start = pack.socialStart else { return false }
            return data.day < start + Balance.packSocialDays
        // The booth sells in the show session (`boothPackVisit`), not at End Day.
        case .booth: return false
        case .store: return data.cardStore?.has(.packDisplay) == true
        }
    }

    /// The shoppers of a channel that is not the online listing, for one day.
    func packOtherShoppers(_ pack: PlayerPack, channel: PackChannel) -> Double {
        switch channel {
        case .online, .booth:
            return 0
        case .social:
            return Double(data.social.followers) * Balance.packSocialReach
        case .store:
            // Loyal customers look at the packs of the store more often.
            let look = Balance.packStoreLook + Balance.packStoreLoyaltyLook * business.loyalty / 100
            return expectedCustomers(day: data.day) * look
        }
    }

    // MARK: Promotions

    /// The promotions of a run that are active today.
    func packPromos(_ runID: UUID) -> [PackPromo] {
        data.creator.promos.filter { $0.runID == runID && $0.startDay <= data.day && data.day < $0.endDay }
    }

    /// The hype of the active promotions of a run. 1 with none.
    func packPromoHype(_ runID: UUID) -> Double {
        packPromos(runID).reduce(1) { $0 * $1.hype }
    }

    /// The extra shoppers of the online listing today, from the active promotions of a run.
    func packPromoShoppers(_ runID: UUID) -> Double {
        packPromos(runID).reduce(0) { $0 + ($1.reach ?? 0) / Double(max(1, $1.endDay - $1.startDay)) }
    }

    /// The viewers of an influencer that a pack of the player can reach: their followers × 0.01 × the overlap.
    func packPromoReach(_ influencerID: String) -> Double {
        Double(max(0, influencerState(influencerID).followers)) * Balance.packPromoReach * audienceOverlap(influencerID)
    }

    /// The open runs that a promotion can sell, newest first.
    var packPromoChoices: [PlayerPack] {
        openPlayerPacks.filter { ($0.publishedDay ?? 0) <= data.day && (packRun($0.runID)?.unsold ?? 0) > 0 }
            .sorted { ($0.publishedDay ?? 0) > ($1.publishedDay ?? 0) }
    }

    /// The open run that a promotion sells: the pack that the player selected, when its run is still on sale. If not,
    /// the newest open run of the player with units left.
    func packPromoTarget(_ packID: UUID? = nil) -> PlayerPack? {
        let choices = packPromoChoices
        return choices.first { $0.id == packID } ?? choices.first
    }

    /// True when the influencer refuses the pack promotion: an influencer with high trust does not promote a pack
    /// that gives the buyers too little.
    func packPromoRefused(_ influencerID: String, packID: UUID? = nil) -> Bool {
        guard influencerState(influencerID).trust >= Balance.packPromoTrust, let pack = packPromoTarget(packID) else { return false }
        return packStats(pack).ratio < Balance.packPromoMinRatio
    }

    /// A paid pack promotion ran (`finishCollab`, Model/Collabs.swift). The run gets the viewers of the influencer for
    /// the next days, and the player gets the promotion aura (Model/Auras.swift).
    func startPackPromo(influencerID: String, packID: UUID? = nil) {
        startAura(of: influencerID, source: .promo)
        guard let pack = packPromoTarget(packID), let runID = pack.runID else { return }
        var promo = PackPromo(runID: runID, influencerID: influencerID, startDay: data.day, endDay: data.day + Balance.packPromoDays)
        promo.reach = packPromoReach(influencerID)
        data.creator.promos.append(promo)
        let name = Influencer.id(influencerID)?.name ?? "The influencer"
        log("\(name) promoted \(pack.name). About \(Int(promo.reach ?? 0).formatted()) viewers see the pack in the next \(Balance.packPromoDays) days.")
    }

    // MARK: The post of the player

    /// Nil: the player can post about the run now. If not, the reason.
    func packPostLock(_ packID: UUID) -> String? {
        guard let pack = playerPack(packID), packRun(pack.runID)?.closed == false else { return "The run is not on sale." }
        if !hasAccount { return "You have no social account." }
        if pack.hypeUntil != nil { return "You posted about this run already." }
        return nil
    }

    /// The player posts about the run: 1 hour, a for-sale post, and more sales for 3 days.
    @discardableResult
    func postPack(_ packID: UUID) -> Bool {
        guard packPostLock(packID) == nil, let pack = playerPack(packID), let run = packRun(pack.runID),
              spendHours(Balance.packPostHours) else { return false }
        guard post(.forSale, subject: pack.name, value: pack.price * Double(run.unsold)) != nil else { return false }
        let until = data.day + Balance.packPostHypeDays - 1
        updatePack(packID) { $0.hypeUntil = until }
        log("You posted about \(pack.name). The run sells faster for \(Balance.packPostHypeDays) days.")
        saveNow()
        return true
    }

    // MARK: A free pack for a video

    /// The influencers who take a free pack of this run for a video.
    func packGiftCandidates(_ packID: UUID) -> [Influencer] {
        guard let pack = playerPack(packID), let runID = pack.runID, packRun(runID)?.closed == false else { return [] }
        let done = Set(data.creator.promos.filter { $0.runID == runID }.compactMap(\.influencerID))
        let trusted = packTrust >= Balance.packGiftTrust
        return Influencer.catalog.filter { person in
            let state = influencerState(person.id)
            guard !done.contains(person.id), state.followers > 0 else { return false }
            // A stranger takes a pack only from a seller with high trust.
            return trusted || (state.followed && state.relationship >= Balance.packGiftRelationship)
        }
        .sorted { influencerState($0.id).relationship > influencerState($1.id).relationship }
    }

    /// Sends one unit of the run to an influencer. The unit is a real draw of the run, with no payment. The video
    /// follows the value of the unit. Nil: no unit went out.
    @discardableResult
    func giftPackForVideo(_ packID: UUID, to influencerID: String) -> PackGiftResult? {
        guard packGiftCandidates(packID).contains(where: { $0.id == influencerID }), let pack = playerPack(packID),
              let runID = pack.runID, let person = Influencer.id(influencerID),
              let sale = sellPackUnit(packID, channel: .online, gift: true) else { return nil }
        let ratio = pack.price > 0 ? sale.got / pack.price : 0
        let good = ratio >= Balance.packGiftGood
        let bad = ratio < Balance.packGiftBad
        let full = packPromoReach(influencerID)
        var promo = PackPromo(runID: runID, influencerID: influencerID, startDay: data.day, endDay: data.day + Balance.packGiftDays)
        var lost = 0
        if good {
            promo.reach = full * Balance.packGiftReachShare
            promo.hype = Balance.packGiftGoodHype
            changeRelationship(influencerID, by: Balance.packGiftRelGood, note: "They pulled well from your pack on video.")
        } else if bad {
            // Perk 23 (Wes, `PerkID.softBadPacks`): the losses of a bad pull on video are 30% less.
            let soft = perkActive(.softBadPacks) ? Balance.perkSoftBadPacks : 1
            promo.hype = max(Balance.packGiftBadHypeFloor, 1 - Balance.packGiftBadHypeStep * full / 10_000 * soft)
            lost = min(data.social.followers, Int((full * Balance.packGiftBadFollowers * soft).rounded()))
            data.social.followers -= lost
            data.social.authenticity = max(0, data.social.authenticity - Balance.packGiftBadAuth * soft)
            changeRelationship(influencerID, by: Balance.packGiftRelBad, note: "Your pack gave them a bad video.")
        }
        data.creator.promos.append(promo)
        let result = PackGiftResult(influencer: person.name, got: sale.got, price: pack.price, good: good, bad: bad,
                                    reach: full, followersLost: lost)
        log(result.text)
        saveNow()
        return result
    }

    // MARK: Convention booth

    /// The packs that are on the table at a large show, with the units that the booth can still sell.
    func boothPacks(at show: CardShow) -> [(pack: PlayerPack, left: Int)] {
        guard show.size == .regional, boothOpen(at: show, write: false) else { return [] }
        return openPlayerPacks.compactMap { pack in
            guard pack.channels.contains(.booth), let run = packRun(pack.runID) else { return nil }
            let sold = pack.boothShow == show.id ? pack.boothSold : 0
            let angry = pack.boothShow == show.id ? pack.boothAngry : 0
            guard angry < Balance.packBoothAngryStop else { return nil }
            let left = min(run.unsold, Balance.packBoothMax - sold)
            return left > 0 ? (pack, left) : nil
        }
    }

    /// False while a venue ban stops the packs at this show. The ban covers the rest of the show where it started
    /// and all of the next large show. `write`: record the show that uses the ban up, and clear a ban that is over.
    private func boothOpen(at show: CardShow, write: Bool) -> Bool {
        let seller = data.creator.packSeller
        guard seller.boothBanned else { return true }
        if seller.boothBanShow == show.id { return false }
        if seller.boothBanNext == nil {
            if write { data.creator.packSeller.boothBanNext = show.id }
            return false
        }
        if seller.boothBanNext == show.id { return false }
        if write {
            data.creator.packSeller.boothBanned = false
            data.creator.packSeller.boothBanShow = nil
            data.creator.packSeller.boothBanNext = nil
        }
        return write
    }

    /// The time between two visitors at the table of a large show: people who walk past can buy a pack from the
    /// stack. A buyer opens the pack at the table. The player gives the money back to a buyer with a 1-star pack.
    /// After two 1-star packs, the venue stops the pack sales and bans the packs at the next large show.
    /// Returns a note for the table. Nil: no pack sold.
    func boothPackVisit(at show: CardShow) -> String? {
        guard show.size == .regional, boothOpen(at: show, write: true) else { return nil }
        var notes: [String] = []
        for entry in boothPacks(at: show) {
            let id = entry.pack.id
            if entry.pack.boothShow != show.id {
                updatePack(id) { $0.boothShow = show.id; $0.boothSold = 0; $0.boothAngry = 0 }
            }
            guard let pack = playerPack(id), let run = packRun(pack.runID) else { continue }
            let chance = min(Balance.packBoothChanceMax, packConvert(pack, run: run, channel: .booth) * Balance.packBoothPassers
                             * packChannelDemand(.booth))
            // A draw of the session, not of the run: the slot that the buyer gets still comes from the run seed.
            guard Double.random(in: 0..<1) < chance, let sale = sellPackUnit(id, channel: .booth, cash: true) else { continue }
            updatePack(id) { $0.boothSold += 1 }
            var note = "A visitor bought \(pack.name) for \(money(pack.price)) and opened it at the table: \(money(sale.got)), \(sale.stars) \(sale.stars == 1 ? "star" : "stars")."
            if sale.stars == 1 {
                refundPackSale(id, index: sale.index)
                updatePack(id) { $0.boothAngry += 1 }
                note += " The buyer was angry. You gave the money back."
                if (playerPack(id)?.boothAngry ?? 0) >= Balance.packBoothAngryStop {
                    data.creator.packSeller.boothBanned = true
                    data.creator.packSeller.boothBanShow = show.id
                    data.creator.packSeller.boothBanNext = nil
                    note += " The venue stopped your pack sales. Your packs are banned at the next large show."
                    notes.append(note)
                    log(note)
                    break
                }
            }
            notes.append(note)
            log(note)
        }
        if !notes.isEmpty { save() }
        return notes.isEmpty ? nil : notes.joined(separator: "\n")
    }

    // MARK: End Day

    /// The channel effects of the pack sales of today: bad social reviews cost followers, and store sales make
    /// local reviews and move the loyalty. Old promotions go away.
    func packMarketingEndDay() -> [String] {
        var lines: [String] = []
        let today = data.day
        var lost = 0
        var storeReviews = 0
        for pack in data.creator.playerPacks where !pack.isDraft {
            for sale in pack.sales where sale.day == today && sale.paid > 0 {
                switch sale.channel {
                case .social:
                    if let share = Balance.packSocialBadLoss[sale.stars] {
                        lost += max(Balance.packSocialBadLossMin, Int((Double(data.social.followers) * share).rounded()))
                    }
                case .store:
                    guard data.cardStore != nil else { continue }
                    if let delta = Balance.packStoreLoyalty[sale.stars] { nudgeLoyalty(delta) }
                    if storeReviews < Balance.packStoreReviewsPerDay, sale.stars != 3 {
                        let texts = Balance.packReviewTexts[sale.stars] ?? [""]
                        counterReview(sale.stars, "\(pack.name): " + texts[sale.index % max(1, texts.count)])
                        storeReviews += 1
                    }
                case .online, .booth:
                    break
                }
            }
        }
        lost = min(lost, data.social.followers)
        if lost > 0 {
            data.social.followers -= lost
            lines.append("Bad reviews of your packs spread on social media. You lost \(lost.formatted()) followers.")
        }
        // Perk 20 (Hattie, `PerkID.storeLoyalty`): the loyalty of the store rises a little each week.
        if today % 7 == 0, data.cardStore != nil, perkActive(.storeLoyalty) { nudgeLoyalty(Balance.perkStoreLoyalty) }
        data.creator.promos.removeAll { $0.endDay + Balance.packKeepDays < today }
        return lines
    }
}
