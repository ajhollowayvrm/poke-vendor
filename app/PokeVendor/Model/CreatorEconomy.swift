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
    /// The numbered editions of each product with editions (Model/PackEditions.swift). The key is `PackSeller.key`.
    /// A product with no entry is at Edition 1.
    var editions: [String: EditionState] = [:]
    var playerPacks: [PlayerPack] = []
    var reviews: [PackReview] = []
    var promos: [PackPromo] = []
    /// The co-branded runs that the player put on sale (Model/CreatorExtras.swift).
    var partnerRuns: Int?
    var packSeller = PackSellerState()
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
        editions = v(.editions, editions)
        playerPacks = v(.playerPacks, playerPacks)
        reviews = v(.reviews, reviews)
        promos = v(.promos, promos)
        partnerRuns = v(.partnerRuns, partnerRuns)
        packSeller = v(.packSeller, packSeller)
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
    /// The last day with "Say hello" or "Talk" at an event (Model/InfluencerAmbient.swift). Nil: no such day yet.
    var lastMeetDay: Int?
    /// The last day that they dropped in at the store (Model/CreatorExtras.swift).
    var lastDropIn: Int?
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
    /// A pack promotion: the pack of the player that the promotion sells (`PlayerPack.id`). Optional, so a save of
    /// phase 9 loads. Nil, or a run that closed before the video day: the newest open run.
    var packID: UUID?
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
    /// Nil: the player did a favor. `theyOwe`: the influencer owes one, for damage to a lent card (Model/CreatorExtras.swift).
    var direction: FavorDirection?
}

enum FavorDirection: String, Codable, Sendable { case theyOwe }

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

/// A pack that the player made (Model/PlayerPacks.swift). A draft has no run: its units hold item IDs, and the items
/// are not in escrow. The publish puts each item in escrow (`ItemStatus.inMysteryPool`) and opens the run.
/// `units`, `states`, and `values` have one entry for each slot of the run (`PackDraw.slot`).
/// Phases 0 to 5 saved no pack, so the fields of phase 6 need no Optional type.
struct PlayerPack: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var price = 0.0
    /// The run of this pack in `creator.runs`. Nil for a draft.
    var runID: UUID?
    /// The items of each unit, by slot. The units are in ascending order of value, so the base tier is first.
    var units: [UnitContents] = []
    var style = PackStyle()
    var packaging = PackPackaging.bag
    var disclosure = Disclosure.fullOdds
    /// The real tiers, lowest first. The counts add up to the number of units.
    var tiers: [PlayerTier] = []
    /// The listing shows these counts, one for each tier. Nil: the listing shows the real counts.
    var claimedCounts: [Int]?
    /// The listing shows this value in dollars as the top of the chase tier. Nil: the real value.
    var claimedChase: Double?
    var channels: Set<PackChannel> = [.online]
    var held: [HeldPayment] = []
    /// A draft: the items that the player selected, and the number of units that the player wants.
    var picked: [UUID] = []
    var wantSize = 20
    /// The state of each slot.
    var states: [PackUnitState] = []
    /// The market value of each unit at the publish, in dollars.
    var values: [Double] = []
    var sales: [PackSale] = []
    /// The item counts of the balance check (`packBalance`).
    var itemsAdded = 0
    var itemsSold = 0
    var itemsReturned = 0
    var itemsLost = 0
    var lies: [PackLie] = []
    var publishedDay: Int?
    var closedDay: Int?
    /// The post of the player lifts the hype until this day.
    var hypeUntil: Int?
    /// The first day of the social campaign.
    var socialStart: Int?
    /// The units that each channel sold. The key is the raw value of the channel.
    var soldBy: [String: Int] = [:]
    var reviewCount = 0
    var oneStars = 0
    /// All buyers of the run got their money back (plan section 9, anti-exploit item 3).
    var refunded = false
    /// The money totals of the run, for the run page.
    var gross = 0.0
    var fees = 0.0
    var refunds = 0.0
    var packagingCost = 0.0
    /// The booth: the show of the last booth sale, the units sold at it, and its buyers with 1 star.
    var boothShow: UUID?
    var boothSold = 0
    var boothAngry = 0
    /// The influencer who shares the pack, the money that came in (less fees and refunds), what the partner got, and the
    /// causes that hurt them (Model/CreatorExtras.swift).
    var partner: String?
    var netIn: Double?
    var partnerPaid: Double?
    var partnerReviewBlame: Bool?
    var partnerRefundBlame: Bool?

    var isDraft: Bool { runID == nil }
    var size: Int { units.count }
    /// The units that a buyer keeps or that a buyer sends back later.
    var unitsSold: Int { states.reduce(0) { $0 + ($1 == .sold || $1 == .returning || $1 == .gifted ? 1 : 0) } }
    var heldTotal: Double { held.reduce(0) { $0 + max(0, $1.gross - $1.refunded) } }
}

enum PackChannel: String, Codable, CaseIterable, Hashable, Sendable { case online, social, booth, store }

enum PackPackaging: String, Codable, CaseIterable, Hashable, Sendable { case bag, box, premium }

/// The look of a pack. Each value is an ID in a table of `PackStyle` (Model/PlayerPacks.swift).
struct PackStyle: Codable, Hashable {
    var shape = "pouch"
    var color = "ember"
    var accent = "gold"
    var emblem = "star"
}

struct PlayerTier: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var count: Int
}

enum PackUnitState: String, Codable, Sendable {
    /// In escrow, not sold.
    case pool
    /// The buyer has the items.
    case sold
    /// Sold, but the buyer sends it back. The items stay in escrow until the return day.
    case returning
    /// The buyer sent it back. The items are free.
    case returned
    /// The run closed with the unit unsold. The items are free.
    case released
    /// An item of the unit was lost. The other items are free. A buyer of this slot gets the money back.
    case failed
    /// The player took the unit out of the open run.
    case pulled
    /// An influencer got the unit for a video.
    case gifted
}

struct PackSale: Codable, Hashable {
    /// The position of the sale in the run (`PackDraw.index`).
    let index: Int
    let slot: Int
    let day: Int
    let channel: PackChannel
    let paid: Double
    let got: Double
    let stars: Int
    /// The day the unit comes back. Nil: the buyer keeps it.
    var returnDay: Int?
    var returned = false
    /// The buyer got the money back.
    var refunded = false
}

/// The money of one channel for one day of sales. The channel pays it on `releaseDay`.
struct HeldPayment: Codable, Hashable {
    let saleDay: Int
    let channel: PackChannel
    let releaseDay: Int
    var gross: Double
    var fee: Double
    /// The part of `gross` that went back to buyers before the release.
    var refunded = 0.0
}

struct PackLie: Codable, Hashable {
    let actID: UUID
    let kind: HiddenActKind
    let day: Int
    var discoveredDay: Int?
}

/// The record of the player as a pack seller, for the Trust Score (Model/PackTrust.swift).
struct PackSellerState: Codable, Hashable {
    /// All units that buyers kept.
    var unitsSold = 0
    /// Buyers who come back for one more unit on the next day.
    var repeatBuyers = 0
    /// The days on which a lie came out.
    var discoveredLies: [Int] = []
    /// The disclosure of the last runs, newest last.
    var disclosures: [Disclosure] = []
    /// A venue banned the packs of the player for the next large show.
    var boothBanned = false
    /// The show that used up the ban.
    var boothBanShow: UUID?
    /// The next large show, where the ban applies. Nil until that show starts.
    var boothBanNext: UUID?
    /// The sums of all reviews that left `creator.reviews`, so the score keeps them.
    var oldReviews = 0
    var oldStars = 0
    var oldValue = 0.0
    /// Perk 24, the Verified Odds seal (Model/PackTrust.swift): the last day of the seal, and the day of the last
    /// request. Optional, so a save of an earlier phase still loads.
    var sealUntil: Int?
    var sealRequestDay: Int?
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
    /// The extra shoppers of the online listing, in total for the days of the promotion.
    var reach: Double?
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
    /// "Needs a card": what the influencer looks for, as text.
    var card: String?
}

struct Feud: Codable, Hashable {
    let a: String
    let b: String
    let endDay: Int
}

struct Appearance: Codable, Hashable {
    let influencerID: String
    let day: Int
    /// The name of the event, as the calendar shows it.
    let venue: String
    /// The key of the event: "show:<id>", "flea", "store", or "auction". A visit of the player reads this key.
    var spot: String?
}

/// One ambient message in the Inbox. It has no answer: the button opens the influencer or the callouts.
struct AmbientNote: Codable, Hashable, Identifiable {
    var id = UUID()
    let day: Int
    let expiresDay: Int
    let title: String
    let detail: String
    let influencerID: String
    /// A support request in a feud: the callout of the feud.
    var calloutID: UUID?
    /// A new edition of a pack product (Model/PackEditions.swift). `influencerID` is empty when no influencer sells it.
    var seller: PackSeller?
}

/// The offer of the private buyer (perk 16, `PerkID.privateBuyer`) for one card of the player.
struct BuyerOffer: Codable, Hashable {
    let cardID: UUID
    let cardName: String
    let price: Double
    let day: Int
    let expiresDay: Int
    let influencerID: String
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
    /// The ambient messages that the Inbox shows now.
    var notes: [AmbientNote]?
    /// The open offer of the private buyer, and the day of the last offer.
    var buyerOffer: BuyerOffer?
    var lastBuyerDay: Int?
    /// The side that the player took in a feud. The key is the ID of the callout. The value is the catalog ID.
    var sides: [String: String]?
    /// The day of the last Inbox message about a new edition (Model/PackEditions.swift).
    var editionInboxDay: Int?
}

// MARK: - Player units

/// The escrowed items of one unit of a player run: the IDs of owned cards and sealed items.
struct UnitContents: Codable, Hashable {
    var cardIDs: [UUID] = []
    var sealedIDs: [UUID] = []
}
