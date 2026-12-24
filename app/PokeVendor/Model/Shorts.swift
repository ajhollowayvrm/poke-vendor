import Foundation

// Short-form video (docs/32-short-form-video.md). A short is a post made from something that happened: a rip, a day
// of a P&L challenge, a show visit, or a grading return. Most shorts are episodes of a series. A series builds
// momentum, and it ends with a finale. Views pay a little. Followers bring the real money: sponsors and viewers.

extension Balance {
    /// Editing time, in hours: a normal episode, and a long video (a finale or a vlog). No short after 11 PM.
    static let shortEditHours = 20.0 / 60.0
    static let longEditHours = 45.0 / 60.0
    /// Scheduled (daily-format) series at a time. Vlogs and reveals do not count (docs/52-series-update.md).
    static let maxSeries = 4
    static let momentumStep = 0.1
    static let momentumMax = 2.0
    static let momentumMissed = 0.15
    static let momentumWeekly = 0.1
    static let seriesDeadAfter = 3
    static let seriesDeadFollowers = 0.01
    static let seriesDeadAuthenticity = 0.05
    static let seriesQuitAuthenticity = 0.05
    static let ripTargets: [Double] = [100, 250, 500, 1_000, 5_000]
    static let nearMissShare = 0.7
    static let nearMissBonus = 0.3
    static let packsBonusStep = 25
    static let packsBonusMax = 0.5
    static let ripFinaleBonus = 0.5
    static let shortGiveawayGainFactor = 3.0
    static let shortGiveawayAuthenticity = 0.10
    static let shortGiveawayReputation = 2
    static let gamblingSpend = 1_000.0
    static let gamblingChance = 0.2
    static let gamblingAuthenticity = 0.03
    static let pnlDayLimits = [14, 30, 60, 90]
    static let pnlWinBonus = 1.0
    /// Master set chase: quality for each new card since the last episode, for a set near done (at 100%), and the finale.
    static let chaseCardStep = 0.15
    /// A bought card adds less to a master set episode than a pull (docs/52-series-update.md).
    static let chaseBoughtStep = 0.07
    static let chaseNearDone = 0.4
    static let chaseFinaleBonus = 1.0
    static let revealDays = 7
    static let revealBigBatch = 10
    static let shortBurnout = 0.05
    static let shortBaseReach = 200.0
    static let shortReachPerFollower = 0.25
    static let shortViralChance = 0.04
    /// A show vlog keeps through the next day, for a show that ends late. A day-old vlog has this share
    /// of its quality (docs/32-short-form-video.md, Show vlogs).
    static let vlogNextDayQuality = 0.85
    static let shortViralRange = 8.0...30.0
    static let finaleReach = 2.0
    static let finaleGain = 2.0
    /// View pay: from 10,000 followers, per 1,000 views, paid every 7 days.
    static let viewPayFollowers = 10_000
    static let viewPayShort = 0.06
    static let viewPayLong = 0.60
    static let viewPayDays = 7
    static let seriesSponsorFactor = 1.5
    static let streamBoostViews = 5_000
    static let streamBoostDays = 3
    static let streamBoost = 1.10
}

enum SeriesFormat: String, Codable, CaseIterable, Hashable {
    case ripUntil, pnl, vlog, reveal
    /// Master set chase: a daily episode on the progress of one master set. The finale is the completed set.
    case masterSet
    /// The Pokédex challenge and Opening Cool Stuff (docs/52-series-update.md).
    case pokedex, coolStuff
    /// Chase a Card (docs/84-chase-a-card.md).
    case chase

    var label: String {
        switch self {
        case .ripUntil: "Rip until I hit"
        case .pnl: "P&L challenge"
        case .vlog: "Card show vlogs"
        case .reveal: "Grading reveals"
        case .masterSet: "Master set chase"
        case .pokedex: "Pokédex challenge"
        case .coolStuff: "Opening Cool Stuff"
        case .chase: "Chase a card"
        }
    }

    /// A scheduled format expects an episode on each day of its schedule. An event format (a vlog, a reveal) posts
    /// when something happens.
    var scheduled: Bool { self != .vlog && self != .reveal }
}

struct ShortSeries: Codable, Identifiable, Hashable {
    var id = UUID()
    let format: SeriesFormat
    let name: String
    let startDay: Int
    var momentum = 1.0
    var episodes = 0
    var lastEpisodeDay: Int?
    /// Scheduled days in a row with no episode, for a scheduled format.
    var missed = 0
    var views = 0
    var followers = 0
    // Rip until I hit: the packs and the spend of the series. The P&L uses `spent` for its costs.
    var target = 0.0
    var packs = 0
    var spent = 0.0
    var bestValue = 0.0
    var bestName: String?
    // P&L challenge.
    /// The start amount of a P&L challenge from an old save. Not used now.
    var start = 0.0
    var dayLimit = 0
    /// The challenge sales: the money after fees of the challenge items that sold. A book number, not a second wallet.
    var cash = 0.0
    /// The P&L at the last episode, or the binder market at the last master set episode.
    var lastValue: Double?
    /// The challenge items: cards, sealed products, and bulk groups, by ID.
    var items: [UUID] = []
    // Master set chase. Optional, so old saves still load.
    /// The set the series chases.
    var setSlug: String?
    /// The cards in the binder at the last episode, or at the start.
    var lastHave: Int?
    // Added on 2026-12-02 (docs/52-series-update.md). Optional, so old saves still load.
    /// The days a daily format expects an episode. Nil: every day.
    var schedule: SeriesSchedule?
    /// P&L: challenge cards that went to a grader, at their raw market on that day. A card counts at this value until
    /// the player posts the grade reveal of its submission.
    var gradeHold: [UUID: Double]?
    /// Master set chase: the binder cards at the last episode. Nil on an old series.
    var binderIDs: [UUID]?
    /// Pokédex challenge: the goal (a region or the National Dex), the rule, the Pokémon got (true: pulled), and the
    /// Pokémon that are new since the last episode.
    var dexGoal: String?
    /// The Pokédex rule of a series from before the rules (Model/ChallengeRules.swift). `rules` replaces it.
    var dexIRPlus: Bool?
    var dexGot: [Int: Bool]?
    var dexNew: [Int]?
    /// Opening Cool Stuff: the items that had a "keep it sealed" video.
    var keptIDs: [UUID]?
    /// Master set chase: the packs of the set opened since the last episode.
    var packsSinceEpisode: Int?
    /// The sealed market and the pulls of the packs since the last episode, for the verdict line of the next one
    /// (Model/OpeningVerdict.swift).
    var opened: OpenedTally?
    // Added on 2026-12-07 (docs/59-wheel-challenges.md). Optional, so old saves still load.
    /// The rules of a Pokédex challenge or a master set chase. Nil on an old series: `challengeRules` derives them.
    var rules: ChallengeRules?
    /// Pokémon master set (a master set chase with no set): the Pokémon, the slots got by key (true: pulled), and the
    /// slots that are new since the last episode.
    var dexPokemon: Int?
    var slotGot: [String: Bool]?
    var slotNew: [String]?
    /// Theme master set challenge: the theme key (Model/ThemeBinders.swift). It uses `slotGot` and `slotNew` as a Pokémon master
    /// set does. Optional, so old saves still load.
    var themeBinder: String?
    /// Wheel mode: the spin of the day (Model/WheelChallenge.swift). Optional, so old saves still load.
    var spin: WheelSpin?
    /// The giveaway pile: the pulled cards that matched the rules but filled no slot (Model/GiveawayPile.swift). Optional,
    /// so old saves still load.
    var pile: [UUID]?
    /// Chase a Card: the target and the state of the hunt (Model/ChaseCard.swift). Optional, so old saves still load.
    var chase: ChaseState?

    /// A master set challenge that records slots by key: a Pokémon master set or a theme master set.
    var isSlotSet: Bool { dexPokemon != nil || themeBinder != nil }

    /// The last day of a P&L challenge.
    var lastDay: Int { startDay + dayLimit - 1 }

    /// The binder that a master set challenge runs on: a set, or a Pokémon.
    var binder: BinderRef? {
        guard format == .masterSet else { return nil }
        if let dexPokemon { return .pokemon(dexPokemon) }
        if let themeBinder { return .theme(themeBinder) }
        return setSlug.map { .set($0) }
    }
}

/// A grading submission that came back, for a reveal short.
struct GradingReveal: Codable, Identifiable, Hashable {
    let id: UUID
    let day: Int
    let company: String
    var cards = 0
    var tens = 0
    /// Black Labels and Pristine 10s.
    var special = 0
    /// The market of the cards raw, and as slabs.
    var before = 0.0
    var after = 0.0
    var best: String?
    var bestValue = 0.0
    var posted = false
    /// The cards of the submission. Optional, so old saves still load.
    var cardIDs: [UUID]?
}

/// A show or meet visit, for a vlog short.
struct ShowVlog: Codable, Hashable {
    let day: Int
    let venue: String
    let deals: Int
    let volume: Double
    let showcase: Bool
    let showcaseSales: Int
    let stashBuys: Int
    var posted = false
}

struct ShortsState: Codable, Hashable {
    var series: [ShortSeries] = []
    /// View pay that waits for the next payout.
    var pendingPay = 0.0
    var lastPayDay = 0
    var reveals: [GradingReveal] = []
    var vlog: ShowVlog?
    /// The next stream before this day gets more viewers.
    var streamBoostUntil: Int?
    /// Creator fatigue, 0 to 100, and the first day after a burnout (Model/SeriesSchedule.swift). Optional for old saves.
    var fatigue: Double?
    var burnedOutUntil: Int?
    /// The first day of the burnout: the day after the episode that reached 100. Nil on an old save: the burnout runs
    /// to `burnedOutUntil`.
    var burnedOutFrom: Int?
    /// The item of a recorded Opening Cool Stuff rip (Model/CoolStuff.swift).
    var coolPending: CoolPending?
    /// The sealed market of a recorded Chase a Card rip (Model/ChaseCard.swift).
    var chasePending: ChasePending?
    /// The giveaway piles of series that ended before the pile was given away (Model/GiveawayPile.swift). Optional for
    /// old saves.
    var leftoverPiles: [LeftoverPile]?
    /// The rips that wait for their giveaway post (Model/EpisodeGiveaway.swift).
    var episodePiles: [EpisodePile]?
}

/// What a filmed rip gives a Rip until I hit episode.
struct RipEpisode {
    let packs: Int
    let spent: Double
    let bestValue: Double
    let bestName: String
    /// The card that hit the target: the one a giveaway gives away.
    let hitCardID: UUID?
    /// The market of all the pulls: the Opening Cool Stuff verdict.
    var pullValue = 0.0
    /// The sealed market of the items of the rip, read when the rip started.
    var sealed = 0.0
    var tally: OpenedTally { OpenedTally(sealed: sealed, pulls: pullValue, packs: packs) }
    /// The pulls of each pack in queue order, the promos of the products, and what the series had before the rip. Wheel
    /// mode reads them (Model/WheelChallenge.swift).
    var pulls: [RipPackPulls] = []
    var extras: [CardPrint] = []
    var known: Set<String> = []
    /// The rip, for its episode giveaway.
    var ripID: UUID? = nil
}

/// The prints that one pack gave, with the set of the pack.
struct RipPackPulls {
    let slug: String
    let prints: [CardPrint]
}

@MainActor
extension GameStore {
    var shorts: ShortsState { data.shorts }

    func series(_ format: SeriesFormat) -> ShortSeries? { data.shorts.series.first { $0.format == format } }

    func seriesIndex(_ format: SeriesFormat) -> Int? { data.shorts.series.firstIndex { $0.format == format } }

    func series(id: UUID) -> ShortSeries? { data.shorts.series.first { $0.id == id } }

    /// The running master set challenges. Several run at once: one for each binder (docs/60-master-set-challenges.md).
    var masterSetChallenges: [ShortSeries] { data.shorts.series.filter { $0.format == .masterSet } }

    /// The challenge that runs on a binder, if any.
    func masterSetSeries(for ref: BinderRef) -> ShortSeries? { data.shorts.series.first { $0.binder == ref } }

    var scheduledSeriesCount: Int { data.shorts.series.filter(\.format.scheduled).count }

    // MARK: Series

    /// Why a new scheduled series cannot start, or nil when it can.
    /// A master set challenge needs a binder that has no challenge yet. Other formats run one at a time.
    func seriesBlock(_ format: SeriesFormat, binder: BinderRef? = nil) -> String? {
        if !hasAccount { return "Start a social account first." }
        if format == .masterSet {
            if let binder, masterSetSeries(for: binder) != nil { return "A challenge runs on this master set." }
        } else if series(format) != nil {
            return "A \(format.label) series is running."
        }
        if scheduledSeriesCount >= Balance.maxSeries { return "You run \(Balance.maxSeries) series already." }
        return nil
    }

    /// Starts a scheduled series: the block check, the schedule, the log line, and the save. Every start uses it.
    @discardableResult
    func beginSeries(_ series: ShortSeries, schedule: SeriesSchedule, log line: String? = nil) -> Bool {
        guard seriesBlock(series.format, binder: series.binder) == nil, schedule.isValid else { return false }
        var s = series
        s.schedule = schedule
        data.shorts.series.append(s)
        log(line ?? "Started a series: \(s.name).")
        save()
        return true
    }

    func startRipSeries(target: Double, schedule: SeriesSchedule = SeriesSchedule()) {
        var s = ShortSeries(format: .ripUntil, name: "Rip until I hit \(money(target))", startDay: data.day)
        s.target = target
        beginSeries(s, schedule: schedule)
    }

    /// A P&L challenge starts at $0. It shows the true gain or loss of ripping (docs/52-series-update.md).
    func startPnL(days: Int, schedule: SeriesSchedule = SeriesSchedule()) {
        var s = ShortSeries(format: .pnl, name: "P&L from $0 in \(days) days", startDay: data.day)
        s.dayLimit = days
        beginSeries(s, schedule: schedule, log: "Started a P&L challenge: \(s.name).")
    }

    /// The sets a master set chase can start on: started in the Master sets tab, and not complete.
    var chaseableMasterSets: [MasterSetProgress] { startedMasterSets.filter { !$0.complete } }

    /// Starts a chase on a set. With a rarity floor, the chase counts only the slots at or above the floor. A set with no
    /// slot under the floor cannot start. Promos do not apply to a set, so the rules keep them off.
    func startMasterSetSeries(_ slug: String, rules: ChallengeRules = ChallengeRules(), schedule: SeriesSchedule = SeriesSchedule()) {
        guard chaseableMasterSets.contains(where: { $0.slug == slug }), chaseSlotCount(slug, floor: rules.floor) > 0 else { return }
        var s = ShortSeries(format: .masterSet, name: "Completing the \(SetLibrary.set(slug).name) master set\(rules.suffix)", startDay: data.day)
        s.setSlug = slug
        s.rules = rules
        let progress = chaseProgress(s, slug: slug)
        s.binderIDs = chaseCards(s, slug: slug).map(\.id)
        s.lastHave = progress.have
        s.lastValue = progress.value
        beginSeries(s, schedule: schedule, log: "Started a series: \(s.name). \(progress.have) of \(progress.total) to start.")
    }

    /// The master set chase's finale is ready when the set is complete under the rules, or the Pokémon master set is.
    func masterSetFinaleReady(_ s: ShortSeries) -> Bool {
        if s.isSlotSet { return pokemonSetFinaleReady(s) }
        return s.setSlug.map { chaseProgress(s, slug: $0).complete } ?? false
    }

    /// Posts today's master set episode. New cards since the last episode and their value make a better episode, and so
    /// does a set that is close to done. The completed set is the finale, a long video, and the series ends.
    @discardableResult
    func postMasterSetEpisode(seriesID: UUID? = nil, sponsored: Bool = false, rip: RipEpisode? = nil) -> SocialPost? {
        guard let s = seriesID.flatMap(series(id:)) ?? masterSetChallenges.first, s.format == .masterSet else { return nil }
        if s.isSlotSet { return postPokemonSetEpisode(seriesID: s.id, sponsored: sponsored, rip: rip) }
        guard let slug = s.setSlug, let si = data.shorts.series.firstIndex(where: { $0.id == s.id }), finaleWait(s) == nil else { return nil }
        let finale = masterSetFinaleReady(s)
        let p = chaseProgress(s, slug: slug)
        let added = max(0, p.have - (s.lastHave ?? p.have))
        let addedValue = max(0, p.value - (s.lastValue ?? p.value))
        let share = p.total > 0 ? Double(p.have) / Double(p.total) : 0
        // A pulled card makes a stronger episode than a bought one. An old series with no binder list counts pulls.
        let binder = chaseCards(s, slug: slug)
        let known = Set(s.binderIDs ?? binder.map(\.id))
        let newCards = binder.filter { !known.contains($0.id) }
        let pulledNew = s.binderIDs == nil ? added : newCards.filter(\.isPulled).count
        let boughtNew = s.binderIDs == nil ? 0 : newCards.count - pulledNew
        let cardsQuality = Double(pulledNew) * Balance.chaseCardStep + Double(boughtNew) * Balance.chaseBoughtStep
        var quality = 0.5 + min(1.0, cardsQuality) + min(0.6, log10(addedValue + 1) * 0.25) + share * Balance.chaseNearDone
        if finale { quality += Balance.chaseFinaleBonus }
        let day = data.day - s.startDay + 1
        let opened = s.packsSinceEpisode ?? 0
        let packs = opened > 0 ? ", \(opened) pack\(opened == 1 ? "" : "s")" : ""
        let detail = added > 0 ? ", +\(added) card\(added == 1 ? "" : "s") (\(pulledNew) pulled)" : ", no new cards"
        var subject = finale ? "\(s.name): complete, \(p.total) of \(p.total)" : "\(s.name), day \(day): \(p.have) of \(p.total)\(detail)\(packs)"
        if let wheel = rip.flatMap({ wheelOutcome(s, rip: $0) }) {
            quality = wheel.quality(quality)
            if !finale { subject = "\(s.name), day \(day): \(wheel.says). \(p.have) of \(p.total)\(detail)\(packs). \(wheel.tail)" }
        }
        // The line is text only. It changes no number of the episode.
        if let line = episodeOpenings(s, rip: rip)?.line { subject += " · \(line)" }
        let post = postShort(seriesID: s.id, subject: subject, quality: quality, long: finale, finale: finale, sponsored: sponsored)
        guard post != nil else { return nil }
        // The episode's counts reset only after it is up, so a failed post loses nothing.
        data.shorts.series[si].lastHave = p.have
        data.shorts.series[si].lastValue = p.value
        data.shorts.series[si].binderIDs = binder.map(\.id)
        data.shorts.series[si].packsSinceEpisode = 0
        data.shorts.series[si].opened = nil
        if finale {
            data.shorts.series.removeAll { $0.id == s.id }
            log("The master set chase is over: the \(SetLibrary.set(slug).name) master set is complete.")
        }
        save()
        return post
    }

    /// Ends a series. A scheduled series that ends before its finale costs authenticity.
    func endSeries(_ id: UUID, quit: Bool = true) {
        guard let s = data.shorts.series.first(where: { $0.id == id }) else { return }
        keepPile(s)
        data.shorts.series.removeAll { $0.id == id }
        let freeEnd = endsFree(s)
        if quit, s.format.scheduled, !freeEnd, hasAccount {
            data.social.authenticity = max(0, data.social.authenticity - Balance.seriesQuitAuthenticity)
            log("You ended \(s.name) before the finale. Your followers noticed.")
        }
        save()
    }

    /// Opening Cool Stuff has no finale, and a long hunt was a series: after enough episodes, each ends with no penalty.
    func endsFree(_ s: ShortSeries) -> Bool {
        (s.format == .coolStuff && s.episodes >= Balance.coolFreeEnd) || (s.format == .chase && s.episodes >= Balance.chaseFreeEnd)
    }

    /// The event series for vlogs and reveals start the first time the player posts one.
    private func eventSeries(_ format: SeriesFormat) -> ShortSeries {
        if let s = series(format) { return s }
        let s = ShortSeries(format: format, name: format.label, startDay: data.day)
        data.shorts.series.append(s)
        return s
    }

    // MARK: Posting

    /// Why a short cannot go up now, or nil when it can: an account, an episode a day, and burnout.
    /// The hour never blocks a post: an edit with no free slot costs sleep (`spendEditHours`).
    func shortBlock(_ series: ShortSeries?, long: Bool) -> String? {
        if !hasAccount { return "Start a social account first." }
        if burnedOut { return "You burned out. You can record again on \(burnoutEndText)." }
        if let series, series.lastEpisodeDay == data.day { return "This series has an episode today." }
        return nil
    }

    /// Spends the edit hours of a video. Editing is at home: the drive home comes first (docs/proposals/travel.md).
    /// With a free slot, the hours come off the day, and hours past 11 PM come out of sleep (docs/16, Late nights).
    /// With no free slot (a visit, a stream, a shift at the store, or past 2 AM), the clock stays and the hours
    /// count as lost sleep tonight. `endDay` adds them to `lateHours`.
    func spendEditHours(_ hours: Double) {
        if spendHours(hours, at: .home) { return }
        data.editLostHours = (data.editLostHours ?? 0) + hours
        save()
    }

    /// Posts a short. `quality` is the content quality. A long video pays more for each view. A finale reaches 2 times
    /// as far. `gainFactor` raises the follower limit (a giveaway). `reachFactor` changes the reach only, not the
    /// quality (a "keep it sealed" video). Returns the post.
    /// A nil `seriesID` is a video outside a series (a pack opening, Model/InfluencerPacks.swift): no series momentum,
    /// no size factor, and no series update. `viralFactor` multiplies the viral chance (perk 1, Model/Perks.swift).
    /// `gainReach` is the part of `reachFactor` that also counts for the follower gain. Nil: all of it.
    /// `guestID` is the influencer who is the guest of the video (Model/Collabs.swift).
    @discardableResult
    func postShort(seriesID: UUID?, subject: String, quality: Double, long: Bool, finale: Bool,
                   gainFactor: Double = 1, reachFactor: Double = 1, sponsored: Bool = false, viralFactor: Double = 1,
                   gainReach: Double? = nil, guestID: String? = nil) -> SocialPost? {
        let si = seriesID.flatMap { id in data.shorts.series.firstIndex { $0.id == id } }
        guard seriesID == nil || si != nil, shortBlock(si.map { data.shorts.series[$0] }, long: long) == nil else { return nil }
        spendEditHours(editHours(long: long))
        var s = data.social
        let today = data.day
        let series = si.map { data.shorts.series[$0] }
        let momentum = series?.momentum ?? 1
        let timing = postTiming
        var luck = exp((Double.random(in: -1...1) + Double.random(in: -1...1)) / 2 * 0.5)
        // Perk 1 (Maxx): two times the viral chance on a video with Maxx as guest, or on a Tear Storm opening.
        let viral = Double.random(in: 0..<1) < Balance.shortViralChance * viralFactor
        if viral { luck *= Double.random(in: Balance.shortViralRange) }
        // A tired creator makes weaker episodes. A big challenge reaches further (docs/52-series-update.md).
        let quality = quality * (creatorTired ? Balance.fatigueTiredQuality : 1)
        let size = series.map { sizeFactor($0) } ?? 1
        let base = Balance.shortBaseReach + Double(s.followers) * Balance.shortReachPerFollower
        let reach = base * quality * size * reachFactor * momentum * timing * luck * (finale ? Balance.finaleReach : 1)
            * (1 - s.burnout * 0.7) * (0.4 + s.authenticity) * productionQuality
        let views = max(1, Int(reach))
        let gainRate = 0.02 * (quality - 0.7) * (0.5 + s.authenticity)
        let postsToday = s.posts.filter { $0.day == today }.count
        let gainLimit = max(Balance.postGainFloor, Double(s.followers) * Balance.postGainShare) * (viral ? Balance.postViralGain : 1)
            * (finale ? Balance.finaleGain : 1) * gainFactor
        let gainViews = gainReach.map { reachFactor > 0 ? Double(views) / reachFactor * $0 : 0 } ?? Double(views)
        let gain = postsToday >= Balance.postsWithGain ? 0 : min(gainLimit, gainViews * max(0, gainRate))
        let change = Int(gain.rounded()) - (s.burnout > 0.8 ? Int(Double(s.followers) * 0.01) : 0)
        let likes = Int(Double(views) * Double.random(in: 0.04...0.12) * min(2, quality))
        s.followers = max(0, s.followers + change)
        // A series is planned content, not spam: a short adds less burnout than a post. Two series with an episode each
        // day add 0.1 a day, the same as the daily recovery.
        s.addBurnout(Balance.shortBurnout, day: today, cause: series.map { "Episode: \($0.name)" } ?? "Video: \(subject)")
        s.lastPostDay = today
        var post = SocialPost(day: today, type: .short, subject: subject, views: views, followerChange: change,
                              likes: likes, quality: quality * momentum, timing: timing, luck: luck)
        post.guestID = guestID
        s.posts.append(post)
        data.social = s
        if let series { noteAudienceEpisode(series) }
        // View pay from 10,000 followers. A long video qualifies for the better rate.
        if data.social.followers >= Balance.viewPayFollowers {
            data.shorts.pendingPay += Double(views) / 1_000 * (long ? Balance.viewPayLong : Balance.viewPayShort)
        }
        if views >= Balance.streamBoostViews { data.shorts.streamBoostUntil = today + Balance.streamBoostDays }
        if sponsored { fillSponsorDeal(video: true, views: views) }
        addFatigue(long: long, factor: size)
        if let si {
            var updated = data.shorts.series[si]
            updated.episodes += 1
            updated.momentum = min(Balance.momentumMax, updated.momentum + Balance.momentumStep)
            updated.lastEpisodeDay = today
            updated.missed = 0
            updated.views += views
            updated.followers += change
            data.shorts.series[si] = updated
        }
        log("Posted a short: \(subject). \(views.formatted()) views, \(change >= 0 ? "+" : "")\(change) followers.\(viral ? " It went viral." : "")")
        save()
        return post
    }

    /// A pack of the chased set counts for the master set chase episode (docs/52-series-update.md).
    func notePackOpened(_ setSlug: String) {
        guard let i = data.shorts.series.firstIndex(where: { $0.format == .masterSet && $0.setSlug == setSlug }) else { return }
        data.shorts.series[i].packsSinceEpisode = (data.shorts.series[i].packsSinceEpisode ?? 0) + 1
    }

    /// The sponsor deal can pay for an episode.
    var canSponsorEpisode: Bool { activeDeal != nil }

    /// A bigger challenge reaches further and tires the creator more. The Pokédex challenge has the region size and the
    /// rule factors. Both master set goals have the rule factors only (docs/59-wheel-challenges.md).
    func sizeFactor(_ s: ShortSeries) -> Double {
        switch s.format {
        case .pokedex: pokedexSizeFactor(s)
        case .masterSet: s.challengeRules.sizeFactor
        default: 1
        }
    }

    // MARK: Rip until I hit

    /// A filmed rip: Normal or Fast mode, not Hits only, while the series runs.
    func canFilmRip(mode: RipMode, hitsOnly: Bool) -> Bool {
        guard let s = series(.ripUntil) else { return false }
        return !hitsOnly && mode != .sift && s.lastEpisodeDay != data.day
    }

    /// Posts a rip as an episode. A card at or above the target makes it the finale. `giveAway` gives the hit away.
    @discardableResult
    func postRipEpisode(_ rip: RipEpisode, giveAway: Bool = false, sponsored: Bool = false) -> SocialPost? {
        guard var s = series(.ripUntil), let si = data.shorts.series.firstIndex(where: { $0.id == s.id }) else { return nil }
        let finale = rip.bestValue >= s.target
        guard shortBlock(s, long: finale) == nil else { return nil }
        s.packs += rip.packs
        s.spent += rip.spent
        if rip.bestValue > s.bestValue {
            s.bestValue = rip.bestValue
            s.bestName = rip.bestName
        }
        data.shorts.series[si] = s
        var quality = Self.contentQuality(type: .pullReveal, value: rip.bestValue)
        if !finale, rip.bestValue >= s.target * Balance.nearMissShare { quality += Balance.nearMissBonus }
        quality += min(Balance.packsBonusMax, Double(s.packs / Balance.packsBonusStep) * 0.1)
        if finale { quality += Balance.ripFinaleBonus + min(0.5, Double(s.packs) / 100) }
        var subject = finale ? "\(s.name): the finale, \(rip.bestName)" : "\(s.name), episode \(s.episodes + 1)"
        if let line = rip.tally.line { subject += " · \(line)" }
        // A hit that is in a giveaway pile already cannot go to a second viewer.
        let gives = giveAway && finale && rip.hitCardID.flatMap(card)?.status == nil
        let post = postShort(seriesID: s.id, subject: subject, quality: quality, long: finale, finale: finale,
                             gainFactor: gives ? Balance.shortGiveawayGainFactor : 1, reachFactor: episodeReach(rip.ripID),
                             sponsored: sponsored)
        guard let posted = post else { return nil }
        noteEpisodeViews(rip.ripID, posted.views)
        if !finale { gamblingBacklash(spent: s.spent) }
        if finale {
            if gives, let id = rip.hitCardID, let card = card(id) { giveAwayFinaleCard(card) }
            data.shorts.series.removeAll { $0.id == s.id }
            log("\(s.name) is done: \(s.packs) packs, \(money(s.spent)) spent.")
        }
        save()
        return post
    }

    /// The gambling backlash: a long series with no hit (docs/32-short-form-video.md).
    func gamblingBacklash(spent: Double) {
        guard spent >= Balance.gamblingSpend, Double.random(in: 0..<1) < Balance.gamblingChance else { return }
        data.social.authenticity = max(0, data.social.authenticity - Balance.gamblingAuthenticity)
        data.callouts.dramaBait = min(Balance.dramaBaitMax, data.callouts.dramaBait + Balance.dramaBaitGambling)
        log("Comments on your rip short say \"this is just gambling\". It cost you authenticity.")
    }

    /// The card of a finale goes to a viewer.
    func giveAwayFinaleCard(_ card: OwnedCard) {
        data.raw.removeAll { $0.id == card.id }
        data.slabs.removeAll { $0.id == card.id }
        rewardFinaleGiveaway()
        log("You gave the \(card.print.name) (\(quoteText(card.seen, spread: card.quoteSpread))) to a viewer. The comments loved it.")
    }

    func rewardFinaleGiveaway() {
        data.social.authenticity = min(1, data.social.authenticity + Balance.shortGiveawayAuthenticity)
        addReputation(Balance.shortGiveawayReputation)
    }

    // MARK: Record & Rip

    /// The running series that a recorded rip of these items can post to. Rip until I hit takes any rip. The P&L
    /// challenge takes a rip of items that are in the challenge or can all join it. A series with an episode today
    /// takes no more.
    func recordableSeries(_ items: [SealedItem]) -> [SeriesFormat] {
        guard hasAccount, !items.isEmpty, !burnedOut else { return [] }
        var formats: [SeriesFormat] = []
        if let s = series(.ripUntil), s.lastEpisodeDay != data.day { formats.append(.ripUntil) }
        if let s = series(.pnl), s.lastEpisodeDay != data.day,
           items.allSatisfy({ s.items.contains($0.id) || challengeBlock($0.id) == nil }) {
            formats.append(.pnl)
        }
        // Opening Cool Stuff features one item in each episode.
        if let s = series(.coolStuff), s.lastEpisodeDay != data.day, items.count == 1 { formats.append(.coolStuff) }
        // Chase a Card takes only product that can pull the target.
        if let s = series(.chase), let target = s.chase?.target, s.lastEpisodeDay != data.day,
           items.allSatisfy({ ChasePool.canPull($0, target) }) {
            formats.append(.chase)
        }
        // A wheel series takes a rip of packs that count for today's spin (Model/WheelChallenge.swift).
        if let s = series(.pokedex), wheelRecordable(s, items) { formats.append(.pokedex) }
        // A master set challenge takes a rip of packs that count for it, in wheel mode or not (docs/60-master-set-challenges.md).
        if !recordableMasterSets(items).isEmpty { formats.append(.masterSet) }
        return formats
    }

    /// The sets whose packs count for a master set challenge. A wheel challenge counts the packs of today's spin. Any other
    /// challenge counts the packs of its binder (`binderSets`).
    func challengeSets(_ s: ShortSeries) -> Set<String> {
        if isWheel(s) { return wheelSets(s, currentSpin(s)) }
        return s.binder.map(binderSets) ?? []
    }

    /// True when a rip of these items can be this challenge's episode today: it has no episode yet, and every item holds
    /// packs that count for it. A wheel challenge follows the wheel rules (`wheelRecordable`).
    func masterSetRecordable(_ s: ShortSeries, _ items: [SealedItem]) -> Bool {
        guard s.format == .masterSet, s.lastEpisodeDay != data.day, !items.isEmpty else { return false }
        if isWheel(s) { return wheelRecordable(s, items) }
        let sets = challengeSets(s)
        return items.allSatisfy { wheelPackCount($0, sets: sets) > 0 }
    }

    /// The running master set challenges that can take a rip of these items.
    func recordableMasterSets(_ items: [SealedItem]) -> [ShortSeries] {
        masterSetChallenges.filter { masterSetRecordable($0, items) }
    }

    /// True when a rip for these formats is a wheel rip: always Hits only. A Pokédex challenge or a master set challenge in
    /// wheel mode is a wheel series. A master set challenge with no wheel mode records a normal rip.
    func recordingIsWheel(_ formats: [SeriesFormat], challengeID: UUID?) -> Bool {
        if formats.contains(.pokedex) { return true }
        guard formats.contains(.masterSet) else { return false }
        return challengeID.flatMap(series(id:)).map(isWheel) ?? false
    }

    /// True when a series is running that a recorded rip could join. Without one, Inventory shows no Record & Rip tile.
    var canRecordSomething: Bool { hasAccount && !data.shorts.series.isEmpty }

    /// Why no running series takes a rip of these items (`recordableSeries` is empty).
    func recordBlock(_ items: [SealedItem]) -> String {
        if burnedOut { return "You burned out. You can record again on \(burnoutEndText)." }
        if items.isEmpty { return "Pick an item to record." }
        let running = data.shorts.series
        if running.allSatisfy({ $0.lastEpisodeDay == data.day }) { return "Today's episode is up." }
        for s in running where isWheel(s) && s.lastEpisodeDay != data.day {
            if !wheelReady(s) { return "Spin the wheel on the series card first." }
            if s.challengeRules.wheel == .tillHit {
                return "Pick all \(wheelPacksInHand(s, currentSpin(s))) counting packs."
            }
        }
        return "No running series takes this item."
    }

    /// What a sealed item costs the challenge when it joins with its rip: what the player paid (AJ, 2026-12-02).
    func joinCost(_ id: UUID) -> Double {
        data.sealed.first(where: { $0.id == id })?.paid ?? 0
    }

    /// Readies a recorded rip. For the P&L challenge, the items join it first, so the pulls and the bulk join too.
    func prepareRecording(_ items: [SealedItem], for formats: [SeriesFormat]) {
        if formats.contains(.coolStuff) { prepareCoolStuff(items) }
        if formats.contains(.chase) {
            data.shorts.chasePending = ChasePending(sealed: items.reduce(0) { $0 + market(of: $1) }, day: data.day)
        }
        guard formats.contains(.pnl) else { return }
        addToChallenge(Set(items.map(\.id)).filter { !isChallengeItem($0) })
    }

    // MARK: P&L challenge

    /// What the challenge holds: the sales, plus the market of the challenge items in hand. A graded card counts at
    /// its raw market until its reveal (`gradeHold`).
    func challengeWorth(_ s: ShortSeries) -> Double {
        let ids = Set(s.items)
        let hold = s.gradeHold ?? [:]
        return s.cash
            // A fake that a grader caught is worth nothing, even while it waits for a reveal.
            + (data.raw + data.slabs).filter { ids.contains($0.id) }.reduce(0) { $0 + ($1.isKnownFake ? 0 : hold[$1.id] ?? $1.market) }
            + data.sealed.filter { ids.contains($0.id) }.reduce(0) { $0 + market(of: $1) }
            + data.bulk.filter { ids.contains($0.id) }.reduce(0) { $0 + $1.value }
    }

    /// The P&L of the challenge: what it holds, less the costs (the rips and the grading fees). It starts at $0.
    func challengePnL(_ s: ShortSeries) -> Double { challengeWorth(s) - s.spent }

    func isChallengeItem(_ id: UUID) -> Bool { series(.pnl)?.items.contains(id) == true }

    /// Why an item cannot join the challenge, or nil when it can. The challenge counts rips: only sealed product joins,
    /// and its cards join with the rip.
    func challengeBlock(_ id: UUID) -> String? {
        guard let s = series(.pnl) else { return "No P&L challenge runs." }
        if s.items.contains(id) { return "The item is in the challenge." }
        if let c = card(id) { return c.isPulled ? "A pulled card joins only with its rip." : "Only sealed product joins. Its pulls join with the rip." }
        guard let item = data.sealed.first(where: { $0.id == id }) else { return "The item is not in Inventory." }
        if item.status != nil { return "The item has a status." }
        if item.pc { return "The item is in the PC." }
        if item.inShowcase { return "The item is in the display case." }
        return nil
    }

    /// Adds sealed items to the challenge. Each one adds what the player paid to the costs (`joinCost`). Returns the count.
    @discardableResult
    func addToChallenge(_ ids: Set<UUID>) -> Int {
        var added = 0
        for id in ids.sorted(by: { $0.uuidString < $1.uuidString }) {
            guard challengeBlock(id) == nil, let i = data.shorts.series.firstIndex(where: { $0.format == .pnl }) else { continue }
            data.shorts.series[i].spent += joinCost(id)
            data.shorts.series[i].items.append(id)
            added += 1
        }
        if added > 0 { save() }
        return added
    }

    /// New items that come out of a challenge item join the challenge: the cards and the bulk of its rip, and the
    /// loose packs of a broken product.
    func inheritChallenge(from sourceID: UUID, _ newIDs: [UUID]) {
        guard !newIDs.isEmpty, let i = data.shorts.series.firstIndex(where: { $0.format == .pnl && $0.items.contains(sourceID) })
        else { return }
        let have = Set(data.shorts.series[i].items)
        data.shorts.series[i].items += newIDs.filter { !have.contains($0) }
    }

    /// A sale puts its money after fees into the challenge sales, for the share of challenge items. `markets` splits a
    /// lot by the market of each item. Without it, every item counts the same.
    func creditChallenge(_ ids: [UUID], net: Double, markets: [UUID: Double]? = nil) {
        guard !ids.isEmpty, let i = data.shorts.series.firstIndex(where: { $0.format == .pnl }) else { return }
        let inChallenge = Set(data.shorts.series[i].items)
        let mine = ids.filter { inChallenge.contains($0) }
        guard !mine.isEmpty else { return }
        let share: Double
        if let markets {
            let total = ids.reduce(0) { $0 + (markets[$1] ?? 0) }
            share = total > 0 ? mine.reduce(0) { $0 + (markets[$1] ?? 0) } / total : Double(mine.count) / Double(ids.count)
        } else {
            share = Double(mine.count) / Double(ids.count)
        }
        data.shorts.series[i].cash += net * share
        data.shorts.series[i].items.removeAll { mine.contains($0) }
        for id in mine { data.shorts.series[i].gradeHold?[id] = nil }
    }

    /// Challenge cards that go to a grader: the fee of each one is a cost, and each one counts at its value now until
    /// the grade reveal. `fee` is the fee of one card. Cards that are not in the challenge are skipped.
    func chargeChallengeGrading(_ ids: [UUID], fee: Double) {
        guard let i = seriesIndex(.pnl) else { return }
        let s = data.shorts.series[i]
        let mine = ids.filter { s.items.contains($0) }
        guard !mine.isEmpty else { return }
        var hold = s.gradeHold ?? [:]
        for id in mine where hold[id] == nil { hold[id] = card(id)?.market ?? 0 }
        data.shorts.series[i].spent += fee * Double(mine.count)
        data.shorts.series[i].gradeHold = hold
    }

    /// A posted grade reveal adds the grades of its challenge cards to the P&L.
    func revealChallengeGrades(_ ids: [UUID]) {
        guard let i = data.shorts.series.firstIndex(where: { $0.format == .pnl }), data.shorts.series[i].gradeHold != nil else { return }
        for id in ids { data.shorts.series[i].gradeHold?[id] = nil }
    }

    /// The P&L finale is the last day.
    func pnlFinaleReady(_ s: ShortSeries) -> Bool { data.day >= s.lastDay }

    /// Posts today's P&L episode. `rip` is a recorded rip of challenge items: the episode shows the rip, so its
    /// quality is the better of the P&L story and the best pull.
    @discardableResult
    func postPnLEpisode(sponsored: Bool = false, rip: RipEpisode? = nil) -> SocialPost? {
        guard let s = series(.pnl), let si = data.shorts.series.firstIndex(where: { $0.id == s.id }) else { return nil }
        let finale = pnlFinaleReady(s)
        guard shortBlock(s, long: finale) == nil else { return nil }
        let pnl = challengePnL(s)
        let worth = challengeWorth(s)
        // A big swing since the last episode, up or down, makes a better episode.
        let change = abs(pnl - (s.lastValue ?? 0)) / max(s.spent, 50)
        var quality = 0.6 + min(1.6, change * 3) + (pnl > 0 ? 0.2 : 0)
        if let rip { quality = max(quality, Self.contentQuality(type: .pullReveal, value: rip.bestValue)) }
        let won = pnl > 0
        if finale, won { quality += Balance.pnlWinBonus }
        let day = data.day - s.startDay + 1
        let ripped = rip.map { ", rip of \($0.packs) pack\($0.packs == 1 ? "" : "s"), best \($0.bestName)" } ?? ""
        var subject = "\(s.name), day \(day): spent \(money(s.spent)), worth \(money(worth)) (\(signedMoney(pnl)))\(ripped)\(finale ? ", the result" : "")"
        // A second line for the second question. The P&L stays against cost.
        if let line = s.opened?.line { subject += "\n\(line)" }
        let post = postShort(seriesID: s.id, subject: subject, quality: quality, long: finale, finale: finale, sponsored: sponsored)
        // The last value changes only after the episode is up, so a failed post loses nothing.
        if post != nil {
            data.shorts.series[si].lastValue = pnl
            data.shorts.series[si].opened = nil
        }
        if post != nil, finale {
            data.shorts.series.removeAll { $0.id == s.id }
            log("The P&L challenge is over: \(money(s.spent)) spent, worth \(money(worth)), \(signedMoney(pnl)).")
            save()
        }
        return post
    }

    // MARK: Show vlogs and grading reveals

    /// Records a visit for a vlog. The player can post it until the end of the day.
    func recordVlog(_ vlog: ShowVlog) {
        guard hasAccount else { return }
        data.shorts.vlog = vlog
    }

    static func vlogQuality(_ v: ShowVlog) -> Double {
        0.5 + min(1.0, Double(v.deals) * 0.08) + min(0.6, log10(v.volume + 1) * 0.2) + (v.showcase ? 0.3 : 0)
            + Double(v.showcaseSales) * 0.3 + min(0.3, Double(v.stashBuys) * 0.1)
    }

    /// The vlog that the player can still post: today's, or yesterday's. A show can end late, so the vlog keeps one more day.
    var openVlog: ShowVlog? {
        guard let v = data.shorts.vlog, !v.posted, data.day - v.day <= 1 else { return nil }
        return v
    }

    @discardableResult
    func postVlog(sponsored: Bool = false) -> SocialPost? {
        guard let v = openVlog else { return nil }
        let s = eventSeries(.vlog)
        guard shortBlock(s, long: true) == nil else { return nil }
        // A day-old vlog is a little less fresh.
        let quality = Self.vlogQuality(v) * (v.day < data.day ? Balance.vlogNextDayQuality : 1)
        let post = postShort(seriesID: s.id, subject: "Card show vlog: \(v.venue)", quality: quality, long: true,
                             finale: false, sponsored: sponsored)
        if post != nil { data.shorts.vlog?.posted = true; save() }
        return post
    }

    /// Adds a returned slab to its submission's reveal.
    func noteGradeReturn(ledgerID: UUID, company: String, card: OwnedCard, before: Double) {
        guard hasAccount else { return }
        var r = data.shorts.reveals.first { $0.id == ledgerID } ?? GradingReveal(id: ledgerID, day: data.day, company: company)
        r.cards += 1
        r.cardIDs = (r.cardIDs ?? []) + [card.id]
        if card.grade?.grade == 10 { r.tens += 1 }
        if card.grade?.blackLabel == true || card.grade?.pristine == true { r.special += 1 }
        r.before += before
        r.after += card.market
        if card.market > r.bestValue {
            r.bestValue = card.market
            r.best = "\(card.print.name) \(card.grade?.label ?? "")"
        }
        data.shorts.reveals.removeAll { $0.id == ledgerID }
        data.shorts.reveals.append(r)
    }

    var openReveals: [GradingReveal] { data.shorts.reveals.filter { !$0.posted && data.day - $0.day < Balance.revealDays } }

    static func revealQuality(_ r: GradingReveal) -> Double {
        0.5 + min(0.8, Double(r.tens) * 0.2) + Double(r.special) * 0.5 + min(0.6, log10(max(0, r.after - r.before) + 1) * 0.2)
            + (r.cards >= Balance.revealBigBatch ? 0.2 : 0)
    }

    @discardableResult
    func postReveal(_ id: UUID, sponsored: Bool = false) -> SocialPost? {
        guard let r = openReveals.first(where: { $0.id == id }) else { return nil }
        let s = eventSeries(.reveal)
        guard shortBlock(s, long: false) == nil else { return nil }
        let post = postShort(seriesID: s.id, subject: "Grading reveal: \(r.cards) \(r.company) slab\(r.cards == 1 ? "" : "s"), \(r.tens) ten\(r.tens == 1 ? "" : "s")",
                             quality: Self.revealQuality(r), long: false, finale: false, sponsored: sponsored)
        if post != nil, let i = data.shorts.reveals.firstIndex(where: { $0.id == id }) {
            data.shorts.reveals[i].posted = true
            revealChallengeGrades(r.cardIDs ?? [])
            save()
        }
        return post
    }

    // MARK: End Day

    /// Momentum, dead series, and the view payout. Runs at End Day, before the day changes.
    func shortsEndDay() -> [String] {
        var lines: [String] = []
        registerPokedex()
        let today = data.day
        var kept: [ShortSeries] = []
        for var s in data.shorts.series {
            if s.format.scheduled {
                // The start day with no episode yet is not a missed day. A day that is not scheduled is not missed.
                if s.lastEpisodeDay != today && s.startDay != today && isScheduled(s, day: today) {
                    s.missed += 1
                    s.momentum = max(1, s.momentum - Balance.momentumMissed)
                }
                if s.missed >= Balance.seriesDeadAfter {
                    if hasAccount {
                        let lost = Int(Double(data.social.followers) * Balance.seriesDeadFollowers)
                        data.social.followers = max(0, data.social.followers - lost)
                        data.social.authenticity = max(0, data.social.authenticity - Balance.seriesDeadAuthenticity)
                    }
                    keepPile(s)
                    lines.append("\(s.name) died after \(Balance.seriesDeadAfter) scheduled days with no episode. Followers and authenticity dropped.")
                    continue
                }
            } else if let last = s.lastEpisodeDay, today > last, (today - last) % 7 == 0 {
                s.momentum = max(1, s.momentum - Balance.momentumWeekly)
            }
            kept.append(s)
        }
        data.shorts.series = kept
        lines += fatigueEndDay()
        data.shorts.reveals.removeAll { today - $0.day >= Balance.revealDays }
        // A vlog keeps through the day after its visit.
        if let v = data.shorts.vlog, v.posted || v.day < today { data.shorts.vlog = nil }
        if today - data.shorts.lastPayDay >= Balance.viewPayDays {
            data.shorts.lastPayDay = today
            let pay = (data.shorts.pendingPay * 100).rounded() / 100
            if pay >= 0.01 {
                data.shorts.pendingPay = 0
                addLedger(pay, .creatorPayouts, "Creator payouts · short-form views")
                lines.append("Creator payouts: \(money(pay)) for your short-form views.")
            }
        }
        return lines
    }
}

@MainActor
extension ShowSession {
    /// A show or a meet can be a vlog.
    var canVlog: Bool { venue.kind == .show || venue.kind == .meet }

    var vlogInfo: ShowVlog {
        ShowVlog(day: store.day, venue: venue.name, deals: sold.count + bought.count + trades.count, volume: soldTotal + boughtTotal,
                 showcase: showcasePaid, showcaseSales: showcaseSales, stashBuys: stashBuys)
    }

    /// Posts the vlog of this visit from the summary.
    @discardableResult
    func postVlog(sponsored: Bool = false) -> SocialPost? {
        store.recordVlog(vlogInfo)
        let post = store.postVlog(sponsored: sponsored)
        if post != nil { vlogPosted = true }
        return post
    }
}
