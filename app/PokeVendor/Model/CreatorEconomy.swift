import Foundation

// The state of the influencer and mystery pack systems (docs/INFLUENCER_MYSTERY_PACK_PLAN.md, section 2).
// `GameData.creator` holds all of it, so the save has one field for these systems.
//
// Phase 0 gives each type its saved shape. The phase that owns a type adds its rules in its own file with an
// extension. A phase that must add a saved field makes the field Optional or gives it a default in a lenient decoder.
// A phase that changes a field in a way that an old save cannot decode raises `GameData.currentSchema`.

struct CreatorEconomy: Codable {
    /// The state of each influencer. The key is the catalog ID. A catalog ID with no state gets the start state.
    var influencers: [String: InfluencerState] = [:]
    /// The favors that the player did for influencers.
    var favors: [FavorEntry] = []
    var collabs: [CollabDeal] = []
    var auras: [ActiveAura] = []
    /// The print runs of influencers, the shop, vendors, and the player (Model/PackRun.swift).
    var runs: [PackRun] = []
    /// The units that the player bought and did not open yet.
    var orders: [PackOrder] = []
    var playerPacks: [PlayerPack] = []
    var reviews: [PackReview] = []
    var promos: [PackPromo] = []
    var sentiment = AudienceSentiment()
    /// The ambient influencer loop (plan section 4A).
    var world = AmbientState()
    /// What the player posted and sold on each of the last 60 days, by audience segment (Model/Influencers.swift).
    var audience: [AudienceDay] = []
}

/// Each field decodes alone. A field that does not decode takes its default and the other fields stay.
extension CreatorEconomy {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T {
            (try? c.decodeIfPresent(T.self, forKey: key)) ?? fallback
        }
        influencers = v(.influencers, influencers)
        favors = v(.favors, favors)
        collabs = v(.collabs, collabs)
        auras = v(.auras, auras)
        runs = v(.runs, runs)
        orders = v(.orders, orders)
        playerPacks = v(.playerPacks, playerPacks)
        reviews = v(.reviews, reviews)
        promos = v(.promos, promos)
        sentiment = v(.sentiment, sentiment)
        world = v(.world, world)
        audience = v(.audience, audience)
    }
}

// MARK: - Influencers (phase 2)

enum CareerPhase: String, Codable, CaseIterable, Sendable { case rising, peak, fading, scandal, comeback, retired }

struct InfluencerState: Codable, Hashable {
    /// -100 to +100.
    var relationship = 0
    var followers = 0
    /// 0 to 100.
    var trust = 0.0
    var heat = 0.0
    var lastCollabDay: Int?
    var snubDay: Int?
    var met = false
    var memory: [String] = []
    var phase = CareerPhase.peak
    var followed = false
    /// -1 to +1.
    var momentum = 0.0
    var phaseDay = 0
    var nextRunDay = 0
    /// The last day with contact: a relationship change, a purchase of their pack, or a collab. Nil: no contact yet.
    var lastContactDay: Int?
    /// The last day that a pack opening video used the reach of this influencer (Model/InfluencerPacks.swift).
    var packVideoDay: Int?
    /// The last day that the player complained about a bad pack of this influencer on video. The complaint starts a
    /// rumor: phase 8 (Model/Callouts.swift) reads this day and makes the rumor.
    var complaintDay: Int?
    /// The full flat fee that stays for all later collabs (perk `cheapForever`, Model/Collabs.swift). Nil: no lock.
    var lockedFee: Double?
}

// MARK: - Collabs and favors (phase 4)

enum UnlockPath: String, Codable, Sendable { case mutual, payment, favor }
enum CollabFormat: String, Codable, CaseIterable, Sendable { case crossoverShort, coStream, storeVisit, packPromo }
enum DealState: String, Codable, Sendable { case scheduled, done, missed, cancelled }
/// `FavorKind` is the favor of a contact (Model/ContactFavors.swift). This is the favor of an influencer.
enum InfluencerFavorKind: String, Codable, CaseIterable, Sendable { case lendCard, findCard, appearAtEvent, defend, sellTheirPack }

struct CollabDeal: Codable, Identifiable, Hashable {
    var id = UUID()
    let influencerID: String
    let path: UnlockPath
    let format: CollabFormat
    let flatFee: Double
    let revenueShare: Double
    let day: Int
    /// The last day of the exclusivity window. A break sets it to nil.
    var exclusivityUntil: Int?
    var state = DealState.scheduled
    /// What the collab gave. Nil until the collab is done.
    var result: CollabResult?
    /// The day on which a scandal of the influencer breaks (a risk event). Nil: no scandal.
    var scandalDay: Int?
    /// The influencer asked for this collab (Model/Inbox.swift). Optional, so a save of phase 3 loads.
    var invited: Bool?
}

/// A risk event of a collab (plan section 5). None of them is the fault of the player.
enum CollabRisk: String, Codable, Sendable {
    case late, offScript, scandal

    var text: String {
        switch self {
        case .late: "They posted late. The video reached fewer people."
        case .offScript: "They went off script. The aura of the collab has more drama risk."
        case .scandal: "A scandal of theirs breaks in the next days. It will cost you reputation."
        }
    }
}

/// The result of one collab, for the result screen. The numbers are the changes that the game made.
struct CollabResult: Codable, Hashable {
    var views = 0
    /// The followers from the audience of the influencer.
    var followers = 0
    var reputation = 0
    /// The view pay of the video and the direct sales, before the revenue share.
    var revenue = 0.0
    var fee = 0.0
    var share = 0.0
    var relationship = 0
    var risk: CollabRisk?
    /// The player had an open callout with much heat on the video day.
    var fault: Bool?
}

struct FavorEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    let influencerID: String
    let kind: InfluencerFavorKind
    let day: Int
    /// 1 to 3.
    let value: Int
    var spent = false
    var expiresDay: Int
    /// The influencer that got the favor, when this entry is the part for a member of their circle. Nil: a direct favor.
    var via: String?
}

// MARK: - Auras (phase 5)

enum AuraAxis: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case storeTrust, collector, family, hypeSales, premium, dramaRisk
}

enum AuraSource: String, Codable, Sendable { case collab, promo, friendship }

struct ActiveAura: Codable, Hashable {
    let influencerID: String
    /// The base magnitude of each axis at the start. The reader multiplies it by the strength of the day.
    let effects: [AuraAxis: Double]
    let startDay: Int
    let endDay: Int
    let source: AuraSource
    /// A scandal of the source flipped the good effects (Model/Auras.swift). Nil: not flipped.
    var flipped: Bool?
}

// MARK: - Player packs (phase 6)

/// A pack that the player made. Phase 6 adds the style, the packaging, the channels, and the held payments as Optional
/// fields or with a lenient decoder. `units` has one entry for each slot of the run (`PackDraw.slot`).
struct PlayerPack: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var price = 0.0
    /// The run of this pack in `creator.runs`. Nil for a draft.
    var runID: UUID?
    /// The escrowed items of each unit, by slot.
    var units: [UnitContents] = []
}

struct PackReview: Codable, Hashable {
    let day: Int
    let stars: Int
    let paid: Double
    let got: Double
    let text: String
    let runID: UUID
}

/// A paid promotion or a gift video for a run of the player (plan section 9, Marketing). Phase 7 adds its fields.
struct PackPromo: Codable, Identifiable, Hashable {
    var id = UUID()
    let runID: UUID
    let influencerID: String?
    let startDay: Int
    let endDay: Int
    /// The multiplier of `hype` while the promotion runs.
    var hype = 1.0
}

/// The weight of the posts and the sales of one day, for each audience segment. The key is the raw value of the segment.
struct AudienceDay: Codable, Hashable {
    let day: Int
    var weights: [String: Double] = [:]
}

// MARK: - Sentiment (phase 10)

/// One value for each audience segment, -100 to +100. The key is the raw value of the segment.
struct AudienceSentiment: Codable, Hashable {
    var values: [String: Double] = [:]
}

// MARK: - Ambient loop (phase 9)

enum OpeningKind: String, Codable, Sendable { case rivalFlop, scandalAudience, needsCard }

struct WorldNews: Codable, Hashable {
    let day: Int
    let text: String
    /// The influencers that the line is about.
    var influencerIDs: [String] = []
}

struct Opening: Codable, Hashable {
    let kind: OpeningKind
    let influencerID: String
    let expiresDay: Int
}

struct Feud: Codable, Hashable {
    let a: String
    let b: String
    let endDay: Int
}

struct Appearance: Codable, Hashable {
    let influencerID: String
    let day: Int
    let venue: String
}

struct AmbientState: Codable, Hashable {
    /// The last 40 news lines, oldest first.
    var news: [WorldNews] = []
    /// At most 3.
    var openings: [Opening] = []
    var feuds: [Feud] = []
    /// The appearances of this week.
    var appearances: [Appearance] = []
    /// The days of the last ambient inbox items, for the inbox cap.
    var inboxDays: [Int] = []
}

// MARK: - Player units

/// The escrowed items of one unit of a player run: the IDs of owned cards and sealed items.
struct UnitContents: Codable, Hashable {
    var cardIDs: [UUID] = []
    var sealedIDs: [UUID] = []
}
