import Foundation
import Observation

struct GameData: Codable {
    /// The save schema of this build. A save with another version, or with none, is deleted at launch and a new run
    /// starts (`GameStore.init`). Raise it when a saved type changes in a way that an old save cannot decode.
    static let currentSchema = 4
    var schemaVersion = GameData.currentSchema
    /// Influencers, collabs, auras, pack runs, pack orders, and player packs (Model/CreatorEconomy.swift).
    var creator = CreatorEconomy()
    var day = 0
    var hour = Balance.dayStart
    var cash = 0.0
    var ledger: [LedgerEntry] = []
    var activity: [ActivityEntry] = []
    var jobIndex: Int? = 0
    var sickDaysLeft = Balance.sickDaysPerYear
    var sickToday = false
    var gameOver: String?

    var sealed: [SealedItem] = []
    var raw: [OwnedCard] = []
    var slabs: [OwnedCard] = []
    var bulk: [BulkGroup] = []
    /// The amount paid for opened product. The portfolio header counts it once.
    var openedPaid: Double = 0

    /// Store listings the player bought today. They leave the store until the next day.
    var boughtToday: [String] = []
    /// How many of each shelf item the player bought today.
    var shelfBought: [String: Int] = [:]
    var pokemonCenterAttempted = false
    var shops: [String: ShopState] = [:]
    var social = SocialState()
    /// The best centering tool the player owns: 0 is none (Balance.centeringTools).
    var centeringTool = 0
    /// Card shows on the calendar (docs/20-card-shows.md).
    var shows: [CardShow] = []
    var showsPlannedThrough = -1
    /// The vendor kit: the upgrade that lets the player book a table at a card show.
    var vendorKit = false
    /// Weekly shop items the player bought this week: display case singles and buy-ins.
    var weekBought: [String] = []
    /// Relationships and reputation (docs/21-relationships-and-reputation.md).
    var contacts: [Contact] = []
    var reputation = 0
    var wantList: [WantItem] = []
    var saved: [SavedItem] = []
    var scams: [ScamRecord] = []
    /// Meets and league nights the player went to (docs/15-selling.md, Local meets).
    var meetsAttended: [MeetRecord] = []
    /// Garage and estate sales on the calendar (docs/17-calendar-and-events.md, Posted entries).
    var sales: [PostedSale] = []
    var salesPlannedThrough = -1
    /// Hidden sales that a follower tipped, waiting for an answer.
    var saleTips: [UUID] = []
    /// "Store-day" keys of restocks the player camped, and test restocks.
    var campedDays: [String] = []
    var testRestocks: [String] = []
    /// Surprise opportunities (docs/17-calendar-and-events.md, Surprise entries).
    var opportunities: [Opportunity] = []
    /// Direct messages about cards (docs/28-messages-and-encounters.md).
    var messages: [DirectMessage] = []
    /// Cards that the player asked contacts to find (Model/ContactAsks.swift).
    var asks: [ContactAsk] = []
    /// Favors that contacts asked (Model/ContactFavors.swift).
    var favors: [Favor] = []
    /// The day of the last favor that a contact asked. The 7 day gap reads it, so a no does not clear it.
    var lastFavorAskDay: Int?
    /// What introduced people give (Model/Introductions.swift).
    var perks = IntroPerks()
    /// The upgrades the player owns, by `Upgrade.rawValue` (docs/09-upgrades.md).
    var upgrades: [String] = []
    /// The items whose true price the player looked up, by `Quotes` key, and the day of the look (Model/Quotes.swift).
    /// Optional: an old save has none.
    var compsLookups: [String: Int]?
    /// The next day that the comps subscription bills. Nil with no subscription.
    var compsNextDay: Int?
    /// Sales of fakes that the buyer will find out about (docs/14-counterfeit-risk.md).
    var badSales: [BadSale] = []
    /// Buyer problems that arrive some days after an online sale (docs/15-selling.md, Buyer problems).
    var saleProblems: [SaleProblem] = []
    /// The tired factor today: 1 rested, 0.85 tired, 0.7 exhausted (docs/16-time-and-day.md, Late nights).
    var tiredToday = 1.0
    /// Hours past 11 PM last night, waiting for the morning choice.
    var lateHours = 0.0
    /// Edit hours of videos that posted with no free slot today. They count as lost sleep at End Day (Model/Shorts.swift).
    /// Optional: an old save has none.
    var editLostHours: Double?
    /// Scheduled live streams (docs/06-social-media.md, Live streams).
    var streams: [StreamPlan] = []
    /// Cards the player posted about at follower tier 4, by name, and the last day the boost holds.
    var priceBoosts: [String: Int] = [:]
    var lastFreeProductDay = -1000
    /// The rip mode, the stop rule, and other settings (docs/18-ripping.md).
    var settings = Settings()
    /// The day job's board, time off, and skips (docs/16-time-and-day.md).
    var jobState = JobState()
    /// Case splits the player was invited into (docs/12-acquiring-product.md).
    var splits: [CaseSplit] = []
    /// Facebook Marketplace offers and meetups (docs/15-selling.md).
    var fbOffers: [FBOffer] = []
    var meetups: [Meetup] = []
    /// The player's own card store, after they sign a lease (docs/22-own-store.md).
    var cardStore: CardStoreState?
    /// The player's history with the distributor (docs/12-acquiring-product.md).
    var distributor = DistributorAccount()
    /// Supplies in hand and the accessory shelf of the store (docs/23-supplies.md).
    var supplies = SupplyState()
    /// eBay Best Offer settings by item, and the offers that wait (docs/15-selling.md, Best Offer).
    var offerTerms: [UUID: OfferTerms] = [:]
    var bestOffers: [BestOffer] = []
    /// Lots on sale. Their items are not in Inventory (docs/15-selling.md, Lots).
    var lots: [Lot] = []
    /// The payment policy and the payments that the sender will take back (docs/25-payment-methods.md).
    var payments = PaymentState()
    /// Sales tax, income tax, and the seller's permit (docs/26-taxes.md).
    var taxes = TaxState()
    /// Collection insurance (docs/24-theft-and-insurance.md).
    var insurance = InsuranceState()
    /// The credit score, loans, the line of credit, pawn tickets, and collections (docs/27-debt-and-loans.md).
    var debt = DebtState()
    /// Every sale in ledger entries that the End Day trim removed. `lifetimeSales` adds it.
    var archivedSales = 0.0
    /// The moving market (docs/05-pricing-and-market.md). The seed gives each run its own waves.
    var marketSeed: UInt64 = 0
    /// The days from January 1, 2029 to day 0 (Model/GameCalendar.swift). Nil on a save from before the calendar.
    var calendarStart: Int?
    var marketEvents: [MarketEvent] = []
    /// Sets that leave print or come back for a reprint wave (Model/PrintRuns.swift).
    var printChanges: [PrintChange] = []
    /// The demand limit (docs/15-selling.md).
    var demand = DemandState()
    /// The goals the player reached, and the day of each (docs/03-currencies.md, Goals).
    var goalsReached: [String: Int] = [:]
    /// The days each item sat on a table, by item ID, and the last load the player brought (docs/29-packing-and-crowds.md).
    var tableDays: [String: [Int]] = [:]
    var lastLoadout: [String] = []
    /// The last bag of a walk-in at a show, by item ID.
    var lastBag: [String] = []
    /// The last day a friend helped at a table (docs/20-card-shows.md, A helper at the table). Nil: never.
    var friendHelperDay: Int?
    /// Reputation from deals today, and deal stories that come out later (docs/30-haggling-and-deal-reputation.md).
    var dealRep = DealRepState()
    var dealStories: [DealStory] = []
    /// Auction houses: the payouts that come later, and the houses that refuse the player until a day (docs/15).
    var auctionPayouts: [AuctionPayout] = []
    var auctionBans: [String: Int] = [:]
    /// Vending machines (docs/31-vending-machines.md).
    var machines: [VendingMachine] = []
    /// The master sets the player completed, by set slug, and the day of each (docs/08-ui-direction.md, Master sets).
    var completedMasterSets: [String: Int] = [:]
    /// The master sets the player started from the Master sets tab, by set slug, and the day of each.
    var startedMasterSets: [String: Int] = [:]
    /// The Pokémon master set binders (Model/PokemonBinders.swift), and the day of each completion, by Pokédex number.
    /// Optional, so old saves still load.
    var pokemonBinders: [PokemonBinder]?
    var completedPokemonBinders: [Int: Int]?
    /// The theme master set binders (Model/ThemeBinders.swift), and the day of each completion, by theme key. Optional, so old
    /// saves still load.
    var themeBinders: [ThemeBinder]?
    var completedThemeBinders: [String: Int]?
    /// Bought cards that can fill a master set slot and wait for the player's answer (Model/MasterHunt.swift).
    var binderOffers: [UUID]?
    /// The master sets the player stopped, by set slug, and the day of each. A stopped set is not started, even with a
    /// completed record. Starting it again takes it off this list.
    var stoppedMasterSets: [String: Int] = [:]
    /// PSA orders that bill when the grades come back (docs/10-grading.md, Paying PSA).
    var gradingBills: [GradingBill] = []
    /// eBay collection lots for sale, the day they last changed, and the lots on their way (docs/33-collections.md).
    var ebayLots: [EbayLot] = []
    var ebayLotsDay = -99
    var lotOrders: [LotOrder] = []
    /// The worth per card of an unsearched eBay lot, by kind, learned from the lots the game made.
    var lotRates: [String: Double] = [:]
    /// Short-form video: the series, the view pay, the reveals, and the vlog (docs/32-short-form-video.md).
    var shorts = ShortsState()
    // Sealed product play (docs/proposals/sealed-product).
    /// Flipper pressure: how hard flippers compete for in-print sealed, 0.1 to 0.9 (Part A).
    var flipperPressure = Balance.pressureStart
    /// The player's hidden scalper heat over all chains and bots (Part A). No cap.
    var scalperHeat = 0.0
    /// Named rival flippers and rival creators (Model/Rivals.swift).
    var rivals: [Rival] = []
    /// Limits, vendor batches, strictness, drawings, online orders, alerts, and the MSRP step (Model/Retail.swift).
    var retail = RetailState()
    /// The gray market plug (Model/Plug.swift).
    var plug = PlugState()
    /// Rip & Ship orders, bans, and strikes (Model/RipShip.swift).
    var ripShip = RipShipState()
    /// Breaks: the player's, the board, and the joined ones (Model/Breaks.swift).
    var breaks = BreakState()
    /// The hidden log of shady acts, and the callouts (Model/Callouts.swift).
    var hiddenActs: [HiddenAct] = []
    var callouts = CalloutState()
    /// The player's market calls, their record, and the calls of other channels (Model/MarketCalls.swift).
    var marketCalls = MarketCallState()
    /// The scene of the day, and the second parts that wait (Model/DailyScenes.swift).
    var dailyScenes = DailySceneState()
    /// Auction lots that the player can bid on: eBay and the house catalogs (Model/AuctionBuying.swift).
    var auctionLots: [AuctionLot] = []
    /// The storage unit (Model/Storage.swift).
    var storage = StorageState()
    /// The business account of the player's store (Model/BusinessAccount.swift). Nil while the player has no store.
    var businessCash: Double?
    /// The visit that runs now: a show day, a meet, a sale, or the store counter. It comes back after a quit
    /// (docs/40-resume-events.md). Nil: none.
    var activeEvent: ShowSessionSnapshot?
    /// The store run in progress, and the live stream in progress. Both come back after a quit (docs/40-resume-events.md).
    var activeStoreRun: StoreRunState?
    var activeStream: StreamSnapshot?
    /// The Tuesday card auction in progress (Model/LiveAuction.swift). It comes back after a quit.
    var liveAuction: LiveAuction?
    /// The sealed product that the player carries from place to place since they left home (Model/StoreTrips.swift).
    /// Nil: nothing, or at home.
    var carry: CarryState?
    /// The last morning report, the sales of the day, and the net worth at the last End Day, for the
    /// hub's Yesterday line (Model/HubSummary.swift).
    var lastReport: SavedReport?
    var dayTally = DayTally()
    var morningWorth: Double?
    /// The net worth at each of the last 28 End Days, oldest first: the hub's 7-day bars (docs/68-money-screens.md).
    var worthHistory: [Double]?
    /// The place the player is at now (docs/proposals/travel.md). Nil: home. An older save decodes it as home.
    var location: Place?
    /// The thrift stores, the antique mall, and the pawn shop: the stock of the week and what the player learned, by
    /// store name (Model/Hunting.swift).
    var huntStock: [String: HuntStock] = [:]
    var huntPlaces: [String: HuntPlace] = [:]
    /// The rented showcases and the booth (Model/RentedSpace.swift).
    var rentals: [Rental] = []
    /// The seller records on eBay and TCGplayer, by platform name (Model/SellerLevels.swift).
    var sellerRecords: [String: SellerRecord] = [:]
    /// False only in a save from before the late notice. Its late shipments clear one time on load (AJ, 2026-12-29).
    var lateShipmentsCleared = true
    /// The flea market days with a booked table, and the days the player went (Model/FleaMarket.swift).
    var fleaTables: [Int] = []
    var fleaVisits: [Int] = []
    /// The business name (Model/BusinessName.swift). Nil until the player names it.
    var businessName: String?
    /// The delivery app, and the point of the last drop of a shift as x and y (Model/DeliveryJob.swift).
    var deliveryApp: Bool?
    var dropPoint: [Double]?
    /// The car, the bus, the life bills, and the job courses (docs/53-cost-of-living.md). A save from before it has no
    /// such field: it decodes with the car it had (`GameStore.legacyLife`).
    var life = LifeState()
    /// Bank savings, the HYSA, and the checking fee (docs/54-bank-accounts.md). Checking is `cash`.
    var bank = BankState()
    /// The highest tier that the morning report celebrated, by kind: "reputation", "followers", and "store". Nil in a
    /// save from before milestones: the first End Day records the tiers and celebrates nothing.
    var tierMarks: [String: Int]?
    /// The keys of the upgrades that cash could pay when the player last opened the Upgrades screen. Nil in an older
    /// save: the first load records the state (`markUpgradesSeen`).
    var upgradesSeen: [String]?
    /// The house rules that differ from the defaults (Model/HouseRules.swift).
    var houseRules = HouseRuleState()
    /// The price factors of the player (Model/PricingDoctrine.swift).
    var pricing = PricingDoctrine()
    /// Graded cards on eBay that are still at the grader (Model/PreListing.swift).
    var preListings: [PreListing] = []
    /// Strangers from a good deal who come back (Model/VisitorStyle.swift).
    var returning: [ReturningStranger] = []
    /// The grading box that the player packed for a runner (Model/StaffRunner.swift).
    var packedBox: PackedGradingBox?
    /// The set anniversaries (Model/Seasons.swift).
    var spotlights: [Spotlight] = []
    /// The actions, the races, and the ends of the rivals (Model/RivalArcs.swift).
    var rivalLog = RivalLog()
    /// Damage to lent cards that waits for an answer (Model/CreatorExtras.swift).
    var loanDamages: [LoanDamage] = []
    /// The yields of the theme binders, the window, and the titles (Model/BinderYields.swift).
    var gallery = GalleryState()
    /// The milestone chapters (Model/Chapters.swift).
    var chapters = ChapterState()
    /// The filters and the retainer of the show spotter (Model/Spotter.swift).
    var spotter = SpotterState()
}

/// A save from an older build can miss newer fields. Each missing field takes its default, so an update never wipes a run.
extension GameData {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T {
            (try? c.decodeIfPresent(T.self, forKey: key)) ?? fallback
        }
        schemaVersion = v(.schemaVersion, schemaVersion)
        creator = v(.creator, creator)
        day = v(.day, day)
        hour = v(.hour, hour)
        cash = v(.cash, cash)
        businessCash = v(.businessCash, businessCash)
        activeEvent = v(.activeEvent, activeEvent)
        activeStoreRun = v(.activeStoreRun, activeStoreRun)
        liveAuction = v(.liveAuction, liveAuction)
        // An old save can hold a finished run that waits for its summary. A store visit has no summary now.
        if let run = activeStoreRun, run.index >= run.stops.count { activeStoreRun = nil }
        carry = v(.carry, carry)
        activeStream = v(.activeStream, activeStream)
        lastReport = v(.lastReport, lastReport)
        dayTally = v(.dayTally, dayTally)
        morningWorth = v(.morningWorth, morningWorth)
        worthHistory = v(.worthHistory, worthHistory)
        location = v(.location, location)
        huntStock = v(.huntStock, huntStock)
        huntPlaces = v(.huntPlaces, huntPlaces)
        rentals = v(.rentals, rentals)
        sellerRecords = v(.sellerRecords, sellerRecords)
        lateShipmentsCleared = v(.lateShipmentsCleared, false)
        fleaTables = v(.fleaTables, fleaTables)
        fleaVisits = v(.fleaVisits, fleaVisits)
        businessName = v(.businessName, businessName)
        deliveryApp = v(.deliveryApp, deliveryApp)
        dropPoint = v(.dropPoint, dropPoint)
        bank = v(.bank, bank)
        tierMarks = v(.tierMarks, tierMarks)
        upgradesSeen = v(.upgradesSeen, upgradesSeen)
        compsLookups = v(.compsLookups, compsLookups)
        compsNextDay = v(.compsNextDay, compsNextDay)
        // An older save keeps its car and its open jobs. It needs the upgrades and the job state, so it reads them first.
        if c.contains(.life) {
            life = v(.life, life)
        } else {
            upgrades = v(.upgrades, upgrades)
            jobState = v(.jobState, jobState)
            day = v(.day, day)
            life = GameStore.legacyLife(self)
        }
        ledger = v(.ledger, ledger)
        activity = v(.activity, activity)
        jobIndex = v(.jobIndex, jobIndex)
        sickDaysLeft = v(.sickDaysLeft, sickDaysLeft)
        sickToday = v(.sickToday, sickToday)
        gameOver = v(.gameOver, gameOver)
        sealed = v(.sealed, sealed)
        raw = v(.raw, raw)
        slabs = v(.slabs, slabs)
        bulk = v(.bulk, bulk)
        openedPaid = v(.openedPaid, openedPaid)
        boughtToday = v(.boughtToday, boughtToday)
        shelfBought = v(.shelfBought, shelfBought)
        pokemonCenterAttempted = v(.pokemonCenterAttempted, pokemonCenterAttempted)
        shops = v(.shops, shops)
        social = v(.social, social)
        centeringTool = v(.centeringTool, centeringTool)
        shows = v(.shows, shows)
        showsPlannedThrough = v(.showsPlannedThrough, showsPlannedThrough)
        vendorKit = v(.vendorKit, vendorKit)
        weekBought = v(.weekBought, weekBought)
        contacts = v(.contacts, contacts)
        reputation = v(.reputation, reputation)
        wantList = v(.wantList, wantList)
        saved = v(.saved, saved)
        scams = v(.scams, scams)
        meetsAttended = v(.meetsAttended, meetsAttended)
        sales = v(.sales, sales)
        salesPlannedThrough = v(.salesPlannedThrough, salesPlannedThrough)
        saleTips = v(.saleTips, saleTips)
        campedDays = v(.campedDays, campedDays)
        testRestocks = v(.testRestocks, testRestocks)
        opportunities = v(.opportunities, opportunities)
        messages = v(.messages, messages)
        asks = v(.asks, asks)
        favors = v(.favors, favors)
        lastFavorAskDay = v(.lastFavorAskDay, lastFavorAskDay)
        perks = v(.perks, perks)
        upgrades = v(.upgrades, upgrades)
        badSales = v(.badSales, badSales)
        saleProblems = v(.saleProblems, saleProblems)
        tiredToday = v(.tiredToday, tiredToday)
        lateHours = v(.lateHours, lateHours)
        editLostHours = v(.editLostHours, editLostHours)
        streams = v(.streams, streams)
        priceBoosts = v(.priceBoosts, priceBoosts)
        lastFreeProductDay = v(.lastFreeProductDay, lastFreeProductDay)
        settings = v(.settings, settings)
        jobState = v(.jobState, jobState)
        // A save leaves out a nil job, and the default is the first job. A player who quit or was fired has a quit day,
        // so a save with a quit day and no job means no job. Without this, a quit job came back on every load.
        if !c.contains(.jobIndex), jobState.quitDay > -1000 { jobIndex = nil }
        splits = v(.splits, splits)
        fbOffers = v(.fbOffers, fbOffers)
        meetups = v(.meetups, meetups)
        cardStore = v(.cardStore, cardStore)
        distributor = v(.distributor, distributor)
        supplies = v(.supplies, supplies)
        offerTerms = v(.offerTerms, offerTerms)
        bestOffers = v(.bestOffers, bestOffers)
        lots = v(.lots, lots)
        payments = v(.payments, payments)
        taxes = v(.taxes, taxes)
        insurance = v(.insurance, insurance)
        debt = v(.debt, debt)
        archivedSales = v(.archivedSales, archivedSales)
        marketSeed = v(.marketSeed, marketSeed)
        calendarStart = v(.calendarStart, calendarStart)
        marketEvents = v(.marketEvents, marketEvents)
        marketCalls = v(.marketCalls, marketCalls)
        dailyScenes = v(.dailyScenes, dailyScenes)
        printChanges = v(.printChanges, printChanges)
        demand = v(.demand, demand)
        goalsReached = v(.goalsReached, goalsReached)
        tableDays = v(.tableDays, tableDays)
        lastLoadout = v(.lastLoadout, lastLoadout)
        lastBag = v(.lastBag, lastBag)
        friendHelperDay = v(.friendHelperDay, friendHelperDay)
        dealRep = v(.dealRep, dealRep)
        dealStories = v(.dealStories, dealStories)
        auctionPayouts = v(.auctionPayouts, auctionPayouts)
        auctionBans = v(.auctionBans, auctionBans)
        machines = v(.machines, machines)
        completedMasterSets = v(.completedMasterSets, completedMasterSets)
        startedMasterSets = v(.startedMasterSets, startedMasterSets)
        pokemonBinders = v(.pokemonBinders, pokemonBinders)
        completedPokemonBinders = v(.completedPokemonBinders, completedPokemonBinders)
        themeBinders = v(.themeBinders, themeBinders)
        completedThemeBinders = v(.completedThemeBinders, completedThemeBinders)
        binderOffers = v(.binderOffers, binderOffers)
        stoppedMasterSets = v(.stoppedMasterSets, stoppedMasterSets)
        gradingBills = v(.gradingBills, gradingBills)
        ebayLots = v(.ebayLots, ebayLots)
        ebayLotsDay = v(.ebayLotsDay, ebayLotsDay)
        lotOrders = v(.lotOrders, lotOrders)
        lotRates = v(.lotRates, lotRates)
        shorts = v(.shorts, shorts)
        flipperPressure = v(.flipperPressure, flipperPressure)
        scalperHeat = v(.scalperHeat, scalperHeat)
        rivals = v(.rivals, rivals)
        retail = v(.retail, retail)
        plug = v(.plug, plug)
        ripShip = v(.ripShip, ripShip)
        breaks = v(.breaks, breaks)
        hiddenActs = v(.hiddenActs, hiddenActs)
        callouts = v(.callouts, callouts)
        auctionLots = v(.auctionLots, auctionLots)
        storage = v(.storage, storage)
        houseRules = v(.houseRules, houseRules)
        pricing = v(.pricing, pricing)
        preListings = v(.preListings, preListings)
        returning = v(.returning, returning)
        packedBox = v(.packedBox, packedBox)
        spotlights = v(.spotlights, spotlights)
        rivalLog = v(.rivalLog, rivalLog)
        loanDamages = v(.loanDamages, loanDamages)
        gallery = v(.gallery, gallery)
        chapters = v(.chapters, chapters)
        spotter = v(.spotter, spotter)
    }
}

/// What happened overnight, for the morning report.
struct DayReport: Identifiable {
    let id = UUID()
    let day: Int
    var lines: [String]
    /// The slabs that came back from a grader overnight.
    var slabs: [OwnedCard] = []
    /// The lines that tell a grade of `slabs`. The morning report hides them until the player reveals every slab.
    var revealLines: Set<String> = []
    /// Goals, seller levels, and new tier highs from tonight. The morning report celebrates each one.
    var milestones: [Milestone] = []
}

/// One thing to celebrate in the morning report.
struct Milestone: Identifiable {
    enum Kind { case goal, seller, reputation, followers, store }
    let id = UUID()
    let kind: Kind
    let icon: String
    let title: String
    let detail: String
}

@MainActor @Observable
final class GameStore {
    var data: GameData {
        didSet { dataRevision &+= 1 }
    }
    /// Goes up on each change to `data`, in place or whole. A cache keys on it (`valueTotals`).
    @ObservationIgnored private(set) var dataRevision = 0
    /// The paid cost of the items that `sellFromStore` sold. Never saved. A caller reads it before and after a sale to
    /// get the cost of goods of that sale (docs/71-financial-audit.md, A1).
    @ObservationIgnored var storeCogsMeter = 0.0
    /// The clearance keys as a set, until `data` changes (Model/StoreFloor.swift, `isOnClearance`).
    @ObservationIgnored var clearanceCache: (revision: Int, keys: Set<String>)?
    /// Totals that price the whole collection, until `data` or the prices change (`memoized`).
    @ObservationIgnored private var memo: [String: (key: [Int], value: Double)] = [:]
    /// The binder cards by set and by Pokémon, until `data` or the prices change (Model/MasterSets.swift, `binderIndex`).
    @ObservationIgnored var binderIndexCache: BinderIndex?
    /// The raw cards at the last save, so a new bought card shows (Model/MasterHunt.swift, `noteBoughtCards`).
    @ObservationIgnored var boughtWatch: Set<UUID>?
    /// The item pools of the pack runs, at the base prices (Model/PackRun.swift, `packPool`).
    @ObservationIgnored var packPoolCache: [PoolFilter: PackPool] = [:]

    /// The topic of the day (Model/MarketCalls.swift), by seed and day.
    @ObservationIgnored var morningTalkCache: (key: String, talk: MorningTalk?)?

    /// A total that prices the whole collection is slow, and the hub and the Inventory read it several times for each
    /// change. This keeps the value until `data` or the price cycle changes.
    func memoized(_ name: String, _ compute: () -> Double) -> Double {
        let key = [dataRevision, PriceCycle.version]
        if let hit = memo[name], hit.key == key { return hit.value }
        let value = compute()
        memo[name] = (key, value)
        return value
    }
    var report: DayReport?
    /// A notice from the last buy at a big store or camp: a heat hint or a ban. The view shows it, then clears it.
    var retailNotice: String?
    /// The peak viewers of the stream that runs now. A palm in a Rip & Ship rip reads it for its witnesses.
    @ObservationIgnored var currentStreamPeakViewers = 0
    /// Where each raw card, slab, and sealed item is in `data` (`itemSlot(_:)`). A lookup checks its hit, so a stale
    /// entry cannot give the wrong item.
    @ObservationIgnored private var itemIndex: [UUID: ItemSlot] = [:]
    /// The hub's market pulse, by the day and the card counts (Model/HubSummary.swift). The trend moves only at End Day.
    @ObservationIgnored var hubMoverCache: (key: [Int], mover: HubMover?)?
    /// The gas price by day (Model/Travel.swift). The seeded walk is the same each time, so the cache never goes stale
    /// for a run. A new run clears it.
    @ObservationIgnored var gasPriceCache: [Int: Double] = [:]
    /// The rival news of tonight, until `influencersEndDay` publishes it (Model/RivalArcs.swift). Never saved.
    @ObservationIgnored var rivalEvents: [AmbientEvent] = []
    /// The trip now carries table gear, so only a car or a rideshare can take it (docs/61-getting-around.md). A show, a
    /// meet, or the flea market sets it while the player goes there with a table.
    @ObservationIgnored var haulTrip = false
    /// The account that money uses now, when a call sets it (`asBusiness`, Model/BusinessAccount.swift). Nil: the
    /// counter session decides, or the personal account.
    @ObservationIgnored var accountOverride: MoneyAccount?
    /// The card part of the last cost that `addLedger` split or put on the card. A refund uses it (`refundPurchase`).
    @ObservationIgnored var lastCardPart = 0.0
    /// True while an online sale of store stock settles and the store has the shipping desk (Model/StoreUpgrades.swift):
    /// no supplies, no late shipment, and less shipping.
    @ObservationIgnored var shipFromDesk = false
    /// The counter session that runs now at the player's store. Its money uses the business account.
    @ObservationIgnored weak var counterSession: ShowSession?
    /// The visit that runs now, on screen or stepped out of. The save holds its snapshot (Model/EventResume.swift).
    var activeEvent: ShowSession?
    /// The live stream that runs now. The save holds its snapshot (docs/40-resume-events.md).
    var activeStream: StreamSession?
    /// The route of a top goal the player just reached. It opens the "you made it" screen.
    var madeIt: GoalRoute?
    /// The launch found a save of another schema version and deleted it. The hub tells the player one time.
    var saveDiscardedNotice = false
    private var slabsBack: [OwnedCard] = []
    /// The End Day lines that tell the grade of a slab in `slabsBack`.
    private var revealLinesBack: Set<String> = []
    /// The milestones of tonight's End Day, for the morning report.
    var milestonesBack: [Milestone] = []
    /// Sales that the receipt screen has not shown yet.
    var receipts: [SaleReceipt] = []
    /// Raw cards that a rip just made, before the challenge series sorts them (Model/GiveawayPile.swift). Not saved.
    var pendingPulls: [UUID] = []
    private let url: URL
    private var pendingSave: Task<Void, Never>?
    private nonisolated static let saveQueue = DispatchQueue(label: "pokevendor.save", qos: .utility)

    /// The prints of the set files, by set and print, for `refreshPrices`.
    private static var printIndex: [String: [String: CardPrint]] = [:]

    /// A saved card keeps a copy of its print, with the prices of the set file on the day it came in. When it loads,
    /// it takes the prices of the set file now, so a price fix reaches the cards the player owns. The image stays, so
    /// the stamp patch stays. A promo has no set file, so it keeps its prices.
    private static func refreshPrices(_ card: inout OwnedCard) {
        guard let slug = card.print.setSlug else { return }
        if printIndex[slug] == nil {
            var index: [String: CardPrint] = [:]
            let loaded = SetLibrary.set(slug)
            for p in loaded.prints + (loaded.errors ?? []) { index[p.num + "|" + p.name + "|" + p.variant] = p }
            printIndex[slug] = index
        }
        let old = card.print
        guard var fresh = printIndex[slug]?[old.num + "|" + old.name + "|" + old.variant] else { return }
        fresh.image = old.image
        fresh.setSlug = slug
        fresh.priceKey = old.priceKey
        card.print = fresh
    }

    /// `saveURL` nil: the save of the player. Verify mode gives each test world its own file (Verify/Verify.swift).
    init(at saveURL: URL? = nil) {
        url = saveURL ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("game.json")
        if let file = try? Data(contentsOf: url) {
            // The save must have the schema version of this build. An older save cannot load (docs/83, Save schema).
            let json = Self.saveJSON(file)
            let version = (try? JSONDecoder().decode(SaveHeader.self, from: json))?.schemaVersion
            if version == GameData.currentSchema, let saved = try? JSONDecoder().decode(GameData.self, from: json) {
                data = saved
                HouseRules.sync(saved.houseRules.active)
                refreshOwnedPrices()
                addMissingPromoPacks()
                clearOldLateShipments()
            } else {
                // No backup and no migration: the old file goes, and a new run starts.
                try? FileManager.default.removeItem(at: url)
                data = GameData()
                startRun()
                saveNow()
                saveDiscardedNotice = true
            }
        } else {
            data = GameData()
            startRun()
        }
        syncMarket()
        backfillAuctionFinals()
        scheduleShows()
        scheduleSales()
        seedContacts()
        ensureRepContact()
        resetBoughtWatch()
        seedRivals()
        seedInfluencers()
        seedPressureLog()
        restoreActiveEvent()
    }

    /// Clears the late shipments that the player could not see or prevent, one time.
    private func clearOldLateShipments() {
        guard !data.lateShipmentsCleared else { return }
        for key in data.sellerRecords.keys { data.sellerRecords[key]?.late = [] }
        data.lateShipmentsCleared = true
        save()
    }

    /// The first read of a save file: only its schema version. A save from before the version has none.
    private struct SaveHeader: Decodable { var schemaVersion: Int? }

    /// Every owned card takes the prices of the set files now (`refreshPrices`). This is not a migration: a price fix
    /// in a set file must reach the cards of each save on each load.
    private func refreshOwnedPrices() {
        var saved = data
        for i in saved.raw.indices { Self.refreshPrices(&saved.raw[i]) }
        for i in saved.slabs.indices { Self.refreshPrices(&saved.slabs[i]) }
        // The cards that wait in a Rip & Ship order come back to Raw on a refund, so they get the same prices.
        for k in saved.ripShip.orders.indices {
            for i in saved.ripShip.orders[k].cards.indices { Self.refreshPrices(&saved.ripShip.orders[k].cards[i]) }
        }
        data = saved
    }

    /// A First Partner box that was bought before it held its promo pack stores 2 packs. It gets the third pack, so it
    /// opens as the box in the catalog does.
    func addMissingPromoPacks() {
        func fix(_ item: inout SealedItem) {
            guard item.brokenFrom == nil, !item.isCase, let product = SetLibrary.product(item.productID), item.packs < product.packs,
                  product.mix.contains(where: { SetLibrary.firstPartnerPacks.contains($0.slug) }) else { return }
            item.packs = product.packs
        }
        var saved = data
        for i in saved.sealed.indices { fix(&saved.sealed[i]) }
        for k in saved.lots.indices {
            for i in saved.lots[k].sealed.indices { fix(&saved.lots[k].sealed[i]) }
        }
        data = saved
    }

    // MARK: - Calendar and clock

    nonisolated static let weekdays = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]

    var day: Int { data.day }
    var weekday: Int { data.day % 7 }
    var weekdayName: String { Self.weekdays[weekday] }
    var week: Int { data.day / 7 + 1 }
    var isWorkDay: Bool { weekday < 5 && job != nil }
    var worksToday: Bool { isWorkDay && !data.sickToday && !bookedOffToday && !skippedToday && !hiredAfterShiftStart }
    /// The player got the job today after 9 AM, so today has no shift (docs/proposals/travel.md).
    var hiredAfterShiftStart: Bool {
        data.jobState.hiredDay == data.day && (data.jobState.hiredHour ?? 0) > Balance.workStart
    }
    var job: Job? { data.jobIndex.map { Job.ladder[$0] } }
    /// Rent is due on the 1st of each month.
    var daysUntilRent: Int { GameCalendar.daysToNextFirst(after: data.day) }

    nonisolated static func clock(_ hour: Double) -> String {
        // Round the whole time to the minute first. Rounding only the minutes turned 9.999 hours into "9:60".
        let total = Int((hour * 60).rounded())
        let h = (total / 60) % 24
        let m = total % 60
        let suffix = h < 12 ? "AM" : "PM"
        let h12 = h % 12 == 0 ? 12 : h % 12
        return m == 0 ? "\(h12) \(suffix)" : String(format: "%d:%02d %@", h12, m, suffix)
    }

    /// The free hours left today, outside the work shift.
    var hoursLeft: Double {
        // The player is at a visit, on screen or stepped out (Model/EventResume.swift).
        // A store run spent its hours at the start, and its vendor wait uses this slot, so only a visit or a stream counts.
        if activeEvent != nil || activeStream != nil { return 0 }
        var left = max(0, Balance.dayEnd - data.hour)
        if worksToday {
            let overlap = max(0, min(Balance.workEnd, Balance.dayEnd) - max(Balance.workStart, data.hour))
            left -= overlap
        }
        // The owner's shift at the store is not free time either (Model/StoreShift.swift).
        if storeShiftPending {
            left -= max(0, min(storeShiftEnd, Balance.dayEnd) - max(storeShiftStart, data.hour))
        }
        return max(0, left)
    }

    /// The start time for a block of hours today, or nil when it does not fit. The block skips the work shift.
    /// A block can run past 11 PM, up to 2 AM. Those hours come out of sleep (docs/16, Late nights).
    /// With `place`, the block starts when the player arrives there: the drive from where they are comes first. A block
    /// that runs into the work shift starts after it, with the drive from the job (docs/proposals/travel.md).
    func slot(for hours: Double, at place: Place? = nil) -> Double? {
        // The player is at a visit, on screen or stepped out (Model/EventResume.swift).
        if activeEvent != nil || activeStream != nil || data.liveAuction != nil { return nil }
        var start = place.map { arrivalHour(at: $0) } ?? data.hour
        if worksToday && start < Balance.workEnd && start + hours > Balance.workStart {
            start = place.map { Balance.workEnd + drive(from: .job, to: $0, hour: Balance.workEnd).hours } ?? max(start, Balance.workEnd)
        }
        // A block that runs into the owner's shift at the store waits for the counter or a lock-up (Model/StoreShift.swift).
        if storeShiftBlock(from: start, to: start + hours) != nil { return nil }
        return start + hours <= Balance.lateNightLimit ? start : nil
    }

    /// Hours past 11 PM so far today.
    var lateHoursSoFar: Double { max(0, data.hour - Balance.dayEnd) }

    /// Spends a block of hours. With `place`, the player drives there first, and the block is at that place.
    @discardableResult
    func spendHours(_ hours: Double, at place: Place? = nil) -> Bool {
        guard let start = slot(for: hours, at: place) else { return false }
        goTo(place, startingAt: start)
        data.hour = start + hours
        save()
        return true
    }

    func callInSick() {
        guard isWorkDay, !data.sickToday, data.sickDaysLeft > 0 else { return }
        data.sickToday = true
        data.sickDaysLeft -= 1
        log("You called in sick. \(data.sickDaysLeft) sick days left.")
        save()
    }

    // MARK: - Money

    /// The cash of the account that money uses now: the business account in store code and at the counter, or the
    /// player's own account (Model/BusinessAccount.swift).
    var cash: Double { balance(activeAccount) }

    @discardableResult
    func addLedger(_ amount: Double, _ category: LedgerEntry.Category, _ label: String, pending: Bool = false,
                   account: MoneyAccount? = nil, cash isCash: Bool = false) -> UUID {
        var resolved = resolve(account)
        // A buy screen set to Card puts only costs of buys on the card. Income and cash-only money stay cash.
        if account == nil, resolved == .card, amount >= 0 || isCashOnly(category) { resolved = .personal }
        // A cost with no named account can split between the card and cash (Model/CreditCard.swift, cardParts). A call
        // that names the account (a card payment, a cash advance, the statement) posts to that account only.
        if account == nil, amount < 0 { lastCardPart = 0 }
        if account == nil, amount < 0, let parts = cardParts(cost: -amount, category: category, account: resolved) {
            let split = parts.card >= 0.005 && parts.cash >= 0.005
            let hasCash = parts.cash >= 0.005
            var id: UUID?
            // The returned entry is the last part. Only that part is pending, so a grader or an authenticator can find it.
            if parts.card >= 0.005 {
                id = addLedger(-parts.card, category, label + (split ? " · on card" : ""), pending: pending && !hasCash, account: .card)
            }
            if hasCash { id = addLedger(-parts.cash, category, label + (split ? " · in cash" : ""), pending: pending, account: .personal) }
            lastCardPart = parts.card
            if let id { return id }
        }
        let business = resolved == .business
        var entry = LedgerEntry(day: data.day, amount: amount, category: category, label: label, pending: pending)
        if isCash {
            entry.cash = true
            if category == .sale, amount > 0, !reportsCashSales {
                entry.unreported = true
                noteUnreported(amount)
            }
        }
        if resolved == .card {
            entry.account = .card
            // A personal buy on the business card is an owner's draw (Model/CreditCard.swift).
            if postToCard(amount, category) { entry.label = "Owner's draw · " + label }
        } else if business {
            entry.account = .business
            data.businessCash = (data.businessCash ?? 0) + amount
        } else {
            data.cash += amount
        }
        data.ledger.append(entry)
        return entry.id
    }

    func log(_ text: String, cash: Double? = nil) {
        data.activity.append(ActivityEntry(day: data.day, text: text, cash: cash))
    }

    /// With "Pay with card" on, the card's credit counts too (Model/CreditCard.swift).
    func canAfford(_ amount: Double) -> Bool {
        switch activeAccount {
        // A buy screen set to Card: the card's room, then the cash.
        case .card: (data.debt.card?.available ?? 0) + max(0, data.cash) >= amount - 0.001
        case .personal: spendable >= amount - 0.001
        case .business: balance(.business) >= amount - 0.001
        }
    }

    /// Cash only: debt payments and taxes never go on the card.
    func canAffordCash(_ amount: Double) -> Bool { balance(activeAccount) >= amount - 0.001 }

    /// The next centering tool, if the player does not own the best one yet.
    var nextCenteringTool: (level: Int, name: String, cost: Double, detail: String)? {
        let level = data.centeringTool + 1
        guard Balance.centeringTools.indices.contains(level - 1) else { return nil }
        let tool = Balance.centeringTools[level - 1]
        return (level, tool.name, tool.cost, tool.detail)
    }

    func buyCenteringTool() {
        guard let tool = nextCenteringTool, canAfford(tool.cost) else { return }
        let seen = upgradesNew == 0
        addLedger(-tool.cost, .upgrade, tool.name)
        data.centeringTool = tool.level
        log("Bought the \(tool.name.lowercased()).", cash: -tool.cost)
        // The next tool is not new to a player who has seen the list: a buy does not badge itself.
        if seen { markUpgradesSeen() }
        save()
    }

    // MARK: - Inventory values

    /// What the item is worth to the player. A known resealed product is worth nothing.
    func market(of item: SealedItem) -> Double {
        item.isKnownFake ? 0 : realMarket(of: item)
    }

    /// Everything that a Rip & Ship order holds for its buyer is booked as sold: it counts in no total of the player.
    /// An item that sold from the storage unit and waits there to ship is booked as sold too: its cash is in already
    /// (docs/71-financial-audit.md, C1).
    static func soldToViewer(_ status: ItemStatus?) -> Bool {
        switch status {
        case .soldToViewer, .shipFromStorage: return true
        default: return false
        }
    }

    /// The share of a sealed item that is still the player's: none when it is sold, and the unsold fair share of a product
    /// in a break, because the money of its sold slots is in already (docs/85-breaks.md).
    private func ownShare(_ status: ItemStatus?) -> Double {
        if case .inBreak(let id) = status, let b = hostedBreak(id) {
            let all = b.slots.reduce(0) { $0 + $1.fair }
            return all > 0 ? b.slots.reduce(0) { $0 + ($1.sold ? 0 : $1.fair) } / all : 1
        }
        return Self.soldToViewer(status) ? 0 : 1
    }

    var marketValue: Double { memoized("marketValue") { computeMarketValue() } }

    /// The market value as the player sees it: the quotes. A lot and a bulk box stay on the true price. The model checks
    /// (`marketValue`) and the screens that show a total use their own number (docs/55-quotes.md, The totals).
    var seenMarketValue: Double { memoized("seenMarketValue") { computeMarketValue(seen: true) } }

    private func computeMarketValue(seen: Bool = false) -> Double {
        func price(_ item: SealedItem) -> Double { seen ? seenPrice(of: item) : market(of: item) }
        func price(_ card: OwnedCard) -> Double { seen ? card.seen : card.market }
        return data.sealed.reduce(0) { $0 + price($1) * ownShare($1.status) }
            + data.raw.reduce(0) { Self.soldToViewer($1.status) ? $0 : $0 + price($1) }
            + data.slabs.reduce(0) { Self.soldToViewer($1.status) ? $0 : $0 + price($1) }
            + data.bulk.reduce(0) { $1.shipOrder != nil ? $0 : $0 + $1.value }
            + lotsMarketValue
            + data.machines.reduce(0) { total, m in total + m.stock.reduce(0) { $0 + price($1.item) } }
    }

    var paid: Double {
        data.sealed.reduce(0) { $0 + $1.paid * ownShare($1.status) }
            + data.raw.reduce(0) { Self.soldToViewer($1.status) ? $0 : $0 + ($1.paid ?? 0) }
            + data.slabs.reduce(0) { Self.soldToViewer($1.status) ? $0 : $0 + ($1.paid ?? 0) }
            + data.openedPaid
            + lotsPaid
    }

    var net: Double { marketValue - paid }
    var seenNet: Double { seenMarketValue - paid }

    /// Collection value counts the PC, the master sets, and the showcase (docs/03-currencies.md, Collection value).
    /// The goals check it, so it stays on the true price.
    var collectionValue: Double { memoized("collectionValue") { computeCollectionValue() } }
    var seenCollectionValue: Double { memoized("seenCollectionValue") { computeCollectionValue(seen: true) } }

    private func computeCollectionValue(seen: Bool = false) -> Double {
        func price(_ item: SealedItem) -> Double { seen ? seenPrice(of: item) : market(of: item) }
        func price(_ card: OwnedCard) -> Double { seen ? card.seen : card.market }
        return data.sealed.filter(\.pc).reduce(0) { $0 + price($1) }
            + data.raw.filter { $0.inCollection && !Self.isInStore($0.status) }.reduce(0) { $0 + price($1) }
            + data.slabs.filter { $0.inCollection && !Self.isInStore($0.status) }.reduce(0) { $0 + price($1) }
    }

    /// The array and the position of an item in `data`.
    enum ItemSlot { case raw(Int), slab(Int), sealed(Int) }

    /// Finds an item in O(1) with the index. A miss or a stale hit scans once, and rebuilds the index if the item is
    /// there. An ID that is not a raw card, a slab, or a sealed item costs one scan, as before the index.
    func itemSlot(_ id: UUID) -> ItemSlot? {
        if let slot = itemIndex[id], holds(slot, id) { return slot }
        guard data.raw.contains(where: { $0.id == id }) || data.slabs.contains(where: { $0.id == id })
                || data.sealed.contains(where: { $0.id == id }) else { return nil }
        var index: [UUID: ItemSlot] = [:]
        index.reserveCapacity(data.raw.count + data.slabs.count + data.sealed.count)
        for (i, c) in data.raw.enumerated() { index[c.id] = .raw(i) }
        for (i, c) in data.slabs.enumerated() { index[c.id] = .slab(i) }
        for (i, item) in data.sealed.enumerated() { index[item.id] = .sealed(i) }
        itemIndex = index
        return index[id]
    }

    private func holds(_ slot: ItemSlot, _ id: UUID) -> Bool {
        switch slot {
        case .raw(let i): data.raw.indices.contains(i) && data.raw[i].id == id
        case .slab(let i): data.slabs.indices.contains(i) && data.slabs[i].id == id
        case .sealed(let i): data.sealed.indices.contains(i) && data.sealed[i].id == id
        }
    }

    func sealedItem(_ id: UUID) -> SealedItem? {
        if case .sealed(let i) = itemSlot(id) { return data.sealed[i] }
        return nil
    }

    func isPC(_ id: UUID) -> Bool {
        switch itemSlot(id) {
        case .raw(let i): data.raw[i].pc
        case .slab(let i): data.slabs[i].pc
        case .sealed(let i): data.sealed[i].pc
        case nil: false
        }
    }

    /// True when the item cannot go into a rip. An item that a game shop opened (`.openedAtShop`) can.
    func ripBlocked(_ id: UUID) -> Bool {
        if let item = sealedItem(id) {
            // A showcase item stays sealed in its case until the player takes it out (Model/Showcase.swift).
            if item.inShowcase { return true }
            if case .openedAtShop = item.status { return false }
            return item.status != nil
        }
        return hasStatus(id)
    }

    func hasStatus(_ id: UUID) -> Bool {
        switch itemSlot(id) {
        case .raw(let i): data.raw[i].status != nil
        case .slab(let i): data.slabs[i].status != nil
        case .sealed(let i): data.sealed[i].status != nil
        case nil: false
        }
    }

    func card(_ id: UUID) -> OwnedCard? {
        switch itemSlot(id) {
        case .raw(let i): data.raw[i]
        case .slab(let i): data.slabs[i]
        default: nil
        }
    }

    /// Moves items into the PC, or back to the regular Inventory. Only an item with no status moves into the PC.
    /// A card that moves into the PC leaves its master set (docs/08-ui-direction.md, The PC).
    func setPC(_ ids: Set<UUID>, _ on: Bool) {
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) && (!on || data.sealed[i].status == nil) {
            data.sealed[i].pc = on
            if on { (data.sealed[i].savedFor, data.sealed[i].savedWant, data.sealed[i].savedUntil) = (nil, nil, nil) }
            if on { data.sealed[i].showcase = nil; data.sealed[i].showcasePrice = nil }
        }
        for i in data.raw.indices where ids.contains(data.raw[i].id) && (!on || data.raw[i].status == nil) {
            data.raw[i].pc = on
            if on { (data.raw[i].savedFor, data.raw[i].savedWant, data.raw[i].savedUntil) = (nil, nil, nil) }
            if on { data.raw[i].masterSet = nil; data.raw[i].dexBinder = nil; data.raw[i].themeBinder = nil; data.raw[i].showcase = nil }
        }
        for i in data.slabs.indices where ids.contains(data.slabs[i].id) && (!on || data.slabs[i].status == nil) {
            data.slabs[i].pc = on
            if on { (data.slabs[i].savedFor, data.slabs[i].savedWant, data.slabs[i].savedUntil) = (nil, nil, nil) }
            if on { data.slabs[i].masterSet = nil; data.slabs[i].dexBinder = nil; data.slabs[i].themeBinder = nil; data.slabs[i].showcase = nil }
        }
        save()
    }

    /// Moves raw cards into bulk. A pulled card joins the bulk group of its rip. A bought card keeps its
    /// amount paid in the portfolio header.
    /// What a raw card nets on TCGplayer at this price: the price and the buyer's shipping, less the fees, the postage,
    /// and the supplies to send it (a sleeve, a top loader, and a mailer at pack prices).
    func tcgNet(price: Double) -> Double {
        let costs = saleCosts(price: price, channel: .tcgplayer, sealed: false, insured: false)
        return price + costs.shippingPaid - costs.fees - costs.shipping - shippingSupplyCost(price: price, slab: false, sealed: false)
    }

    /// The raw cards that make no money on TCGplayer: free, not in the PC or a master set, and not known fakes.
    var unprofitableRaw: [OwnedCard] {
        data.raw.filter { $0.status == nil && !$0.setAside && !$0.isKnownFake && tcgNet(price: $0.market) <= 0 }
    }

    func moveToBulk(_ ids: Set<UUID>) {
        var cards = data.raw.filter { ids.contains($0.id) && $0.status == nil && !$0.setAside && !$0.isKnownFake && $0.copyError == nil }
        guard !cards.isEmpty else { return }
        // A holder or a sleeve goes back to the supplies. A bulk card has no protection (docs/56-card-protection.md).
        for i in cards.indices { releaseProtection(&cards[i]) }
        for card in cards {
            data.openedPaid += card.paid ?? 0
            if let rip = card.ripID, let i = data.bulk.firstIndex(where: { $0.ripID == rip && $0.setSlug == card.setSlug }) {
                data.bulk[i].add(card)
            } else if let i = data.bulk.firstIndex(where: { [day = data.day] in $0.moved && $0.day == day && $0.setSlug == card.setSlug }) {
                data.bulk[i].add(card)
            } else {
                var group = BulkGroup(ripID: UUID(), setSlug: card.setSlug, date: .now, cards: [], day: data.day, moved: true)
                group.add(card)
                data.bulk.append(group)
            }
        }
        let moved = Set(cards.map(\.id))
        data.raw.removeAll { moved.contains($0.id) }
        log("Moved \(cards.count) card\(cards.count == 1 ? "" : "s") to bulk.")
        save()
    }

    /// True when every card of `ids` can go to bulk: a raw card at home, on the store floor, or in the back room, with no
    /// online listing, not set aside, and not a known fake (AJ, 2026-12-15).
    func canBulkFromStore(_ ids: Set<UUID>) -> Bool {
        !ids.isEmpty && ids.allSatisfy { id in
            guard let c = data.raw.first(where: { $0.id == id }), !c.setAside, !c.isKnownFake, c.copyError == nil, c.onlineListing == nil,
                  !c.inShowcase else { return false }
            return c.status == nil || Self.isInStore(c.status) || c.status == .stockroom
        }
    }

    /// Bulk from any place: the cards in the store come home first, by the normal move (a store stop when needed, and a
    /// store card comes back to the player), then every card goes to bulk. Returns why nothing moved, or nil.
    @discardableResult
    func moveToBulkAnywhere(_ ids: Set<UUID>) -> String? {
        let inStore = Set(data.raw.filter { ids.contains($0.id) && (Self.isInStore($0.status) || $0.status == .stockroom) }.map(\.id))
        if !inStore.isEmpty {
            let line = moveItems(inStore, to: .home)
            if data.raw.contains(where: { inStore.contains($0.id) && $0.status != nil }) {
                log(line)
                return line
            }
        }
        moveToBulk(ids)
        return nil
    }

    // MARK: - Stacks

    /// Identical items stack into one Inventory row.
    func stackKey(_ s: SealedItem) -> String {
        "\(s.productID ?? s.name)|\(s.caseUnits ?? 0)|\(s.isCaseFresh)|\(s.setSlug)|\(s.pc)|\(s.inShowcase)|\(s.status?.tag ?? "")\(s.shelfFactor.map { "|\($0)" } ?? "")"
    }

    /// Raw copies stack only when they look the same: the same wear and the same cut reading. The player can then
    /// pick the better copy to grade.
    func stackKey(_ c: OwnedCard) -> String {
        let looks = c.grade == nil ? "|\(c.condition.wear.short)|\(cutKey(c.condition.cut))" : ""
        return "\(c.setSlug)|\(c.print.num)|\(c.print.variant)|\(c.grade?.label ?? "")|\(c.pc)|\(c.inMasterSet)|\(c.inShowcase)|\(c.status?.tag ?? "")|\(c.isPulled)|\(c.copyError?.rawValue ?? "")\(c.shelfFactor.map { "|\($0)" } ?? "")" + looks
    }

    private func cutKey(_ cut: Cut) -> String {
        let tool = data.centeringTool
        return [CutReading.front(cut, tool: tool), CutReading.back(cut, tool: tool)]
            .map { $0.words ?? "\($0.lr) \($0.tb)" }
            .joined(separator: "|")
    }

    /// Sorts raw cards by what the player can see: the wear, then the front cut, then the back cut. Best first.
    func conditionOrder(_ a: OwnedCard, _ b: OwnedCard) -> Bool {
        func key(_ c: OwnedCard) -> [Int] {
            let tool = data.centeringTool
            return [Wear.allCases.firstIndex(of: c.condition.wear) ?? 0,
                    CutReading.front(c.condition.cut, tool: tool).rank,
                    CutReading.back(c.condition.cut, tool: tool).rank]
        }
        let ka = key(a), kb = key(b)
        return ka == kb ? a.market > b.market : ka.lexicographicallyPrecedes(kb)
    }

    func mates(of s: SealedItem) -> [SealedItem] {
        let key = stackKey(s)
        return data.sealed.filter { stackKey($0) == key }
    }

    func mates(of c: OwnedCard) -> [OwnedCard] {
        let key = stackKey(c)
        return (data.raw + data.slabs).filter { stackKey($0) == key }
    }

    // MARK: - Runs

    func startRun() {
        // The house rules stay for the new run. "Starting cash" acts only here.
        let rules = data.houseRules
        data = GameData()
        data.houseRules = rules
        applyHouseRules()
        // A new run has a new market seed, so the caches that come from the seed start again.
        gasPriceCache = [:]
        hubMoverCache = nil
        counterSession = nil
        activeEvent = nil
        activeStream = nil
        accountOverride = nil
        data.marketSeed = UInt64.random(in: 1...UInt64.max)
        data.calendarStart = 0
        syncMarket()
        addLedger(Balance.startingCash, .startingCapital, "Starting capital")
        issueStarterCardIfNeeded()
        markUpgradesSeen()
        log("\(weekdayName), \(date.text). You have \(money(Balance.startingCash)) and a job as a retail associate.")
        scheduleShows()
        scheduleSales()
        seedContacts()
        seedRivals()
        seedInfluencers()
        seedPressureLog()
        save()
    }

    /// Deletes the save and starts a new run from Day 1. Settings calls it after the player confirms.
    /// The game settings go back to the defaults. The device settings (sounds, folded groups, the rip face-up choice) stay.
    func resetSave() {
        report = nil
        madeIt = nil
        receipts = []
        slabsBack = []
        revealLinesBack = []
        milestonesBack = []
        startRun()
        saveNow()
    }

    #if DEBUG
    // MARK: - Test tools

    /// A free loose pack for testing. It counts the market price as paid, and it does not touch cash.
    func addTestPack(slug: String = "prismatic-evolutions") {
        let set = SetLibrary.set(slug)
        data.sealed.append(SealedItem(setSlug: slug, name: "\(set.name) Booster Pack", packs: 1, paid: set.packCost ?? 0,
                                      acquired: .now, source: "Test pack", productID: SetLibrary.loosePack(slug)?.id,
                                      acquiredDay: data.day))
        save()
    }

    /// A free sealed product for testing, at its market price. It does not touch cash.
    @discardableResult
    func addTestProduct(_ id: String) -> SealedItem? {
        guard let p = SetLibrary.product(id) else { return nil }
        let item = SealedItem(setSlug: p.homeSlug, name: p.name, packs: p.packs, paid: p.market, acquired: .now,
                              source: "Test product", productID: p.id, acquiredDay: data.day)
        data.sealed.append(item)
        save()
        return item
    }

    func addTestCard(_ print: CardPrint, slug: String = "prismatic-evolutions") {
        data.raw.append(OwnedCard(print: print, setSlug: slug, acquired: .now, paid: nil, ripID: nil, acquiredDay: data.day))
        save()
    }

    /// A slab for the debug aids. Returns its ID.
    @discardableResult
    func addTestSlab(_ print: CardPrint, grade: SlabGrade, slug: String = "prismatic-evolutions", fake: FakeTier? = nil) -> UUID {
        var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: nil, ripID: nil, acquiredDay: data.day)
        card.grade = grade
        card.fake = fake
        data.slabs.append(card)
        save()
        return card.id
    }

    /// A card show that starts today, with a table booked and no fee.
    func addTestShow(_ size: ShowSize) {
        let today = data.day
        data.shows.removeAll { $0.covers(today) }
        data.shows.append(CardShow(name: "Test Card Show", venue: "Test Hall", size: size, startDay: today, booked: true))
        save()
    }

    func addTestCash(_ amount: Double) {
        addLedger(amount, .test, "Test cash")
        save()
    }
    #endif

    // MARK: - Ripping

    /// The set of each pack in a sealed item, front first. An assorted box holds its own packs (`BoxContents`).
    func packSlugs(of item: SealedItem) -> [String] {
        if item.brokenFrom == nil, let product = SetLibrary.product(item.productID), product.packs == item.packs {
            // Packs saved before a catalog fix give way to the listed packs (the 30th Celebration Classic Collection pack).
            if let contents = item.contents, contents.count == product.packs,
               product.isAssorted || contents.sorted() == product.packSlugs.sorted() { return contents }
            return BoxContents.draw(product, key: item.id.uuidString)
        }
        return Array(repeating: item.setSlug, count: item.packs)
    }

    /// The Rip & Ship order that an item is sold to, or nil.
    static func shipOrderID(of item: SealedItem) -> UUID? {
        if case .soldToViewer(let id) = item.status { return id }
        return nil
    }

    /// A loose pack out of an opened product. A resealed product's packs are resealed too (docs/14).
    /// `keepShelf`: a break (not a rip) keeps the packs on the store shelf or in the back room.
    private func loosePack(_ slug: String, from item: SealedItem, keepShelf: Bool = false) -> SealedItem {
        var pack = SealedItem(setSlug: slug, name: "\(SetLibrary.set(slug).name) Booster Pack", packs: 1,
                              paid: item.paidPerPack, acquired: item.acquired,
                              source: "From an opened \(item.name)", productID: SetLibrary.loosePack(slug)?.id,
                              brokenFrom: item.id, acquiredDay: data.day)
        pack.fake = item.fake
        pack.fakeKnown = item.fakeKnown
        pack.batchID = item.batchKey
        pack.originSource = item.originSource ?? item.source
        pack.originDay = item.originDay ?? item.acquiredDay
        // Stolen plug stock stays seizable after its seal breaks (Model/Plug.swift).
        pack.grayOrder = item.grayOrder
        switch item.status {
        case .soldToViewer, .openedAtShop: pack.status = item.status
        case .inStore where keepShelf:
            pack.status = item.status
            pack.backRoom = item.backRoom
        default: break
        }
        // A break keeps the product's place in the PC, and the case-fresh trust of its case.
        if keepShelf {
            pack.pc = item.pc
            pack.caseFresh = item.caseFresh
            pack.verified = item.verified
        }
        return pack
    }

    /// Opens a sealed product before its packs: the seal breaks, every pack goes back as a loose pack, and the
    /// promo cards go to Raw. Returns the promo cards.
    @discardableResult
    func openProduct(_ sourceID: UUID, ripID: UUID) -> [CardPrint] {
        guard let i = data.sealed.firstIndex(where: { $0.id == sourceID }) else { return [] }
        let item = data.sealed[i]
        let extras = splitIntoPacks(sourceID, ripID: ripID, keepShelf: false).promos
        log("Opened \(item.name).")
        save()
        return extras
    }

    /// Why a sealed product cannot break into loose packs, or nil when it can (docs/38-loose-packs-and-straight-buys.md).
    func breakRefusal(_ item: SealedItem) -> String? {
        if item.isCase { return "Open the case first." }
        if item.inShowcase { return "Take it out of the showcase first." }
        if item.packs < 1 || item.isLoosePack { return "This is already a loose pack." }
        if item.onlineListing != nil { return "End the online listing first." }
        if storeHolds.contains(where: { $0.itemID == item.id }) { return "A customer has it on hold." }
        if item.isMissing { return "We cannot find it in the store." }
        switch item.status {
        case nil, .inStore: return nil
        default: return "The product is not free."
        }
    }

    /// The market of the loose packs in a sealed product, for the break dialog.
    func loosePackValue(of item: SealedItem) -> Double {
        packSlugs(of: item).reduce(0) { $0 + (SetLibrary.loosePack($1)?.market ?? SetLibrary.set($1).packCost ?? 0) }
    }

    /// The break dialog's title and message: what the packs are worth against the product, because a break can gain or
    /// lose value.
    func breakTitle(_ items: [SealedItem]) -> String {
        let packs = items.reduce(0) { $0 + $1.packs }
        return items.count == 1 ? "Break into \(packs) loose packs?" : "Break \(items.count) products into \(packs) loose packs?"
    }

    func breakMessage(_ items: [SealedItem], skipped: Int) -> String {
        let product = items.reduce(0) { $0 + market(of: $1) }
        let packs = items.reduce(0) { $0 + loosePackValue(of: $1) }
        let count = items.reduce(0) { $0 + $1.packs }
        let paid = items.reduce(0) { $0 + $1.paid }
        var text = "Sealed: \(money(product)). Loose packs: \(money(packs)) (\(signedMoney(packs - product))). "
            + "Cost per pack: \(money(paid / Double(max(count, 1)))). Promo cards go to Raw. You cannot seal the product again."
        if skipped > 0 { text += " \(skipped) item\(skipped == 1 ? "" : "s") cannot break and stay as they are." }
        return text
    }

    /// Breaks a sealed product into its loose packs, outside a rip. The packs stay where the product was: in hand, on
    /// the store shelf, or in the back room. The promo cards go to Raw. Returns the promo cards.
    @discardableResult
    func breakIntoPacks(_ id: UUID, save saves: Bool = true) -> [CardPrint] {
        guard let item = data.sealed.first(where: { $0.id == id }), breakRefusal(item) == nil else { return [] }
        let onShelf = Self.isInStore(item.status) && !item.inBackRoom
        // The room on the shelf without the product itself. Packs that do not fit go to the back room, or back in hand.
        var room = sealedRoom(storeStock.sealed.filter { $0.id != id })
        let split = splitIntoPacks(id, ripID: nil, keepShelf: true)
        var moved = 0
        if onShelf {
            let packs = Set(split.packIDs)
            for i in data.sealed.indices where packs.contains(data.sealed[i].id) && !room.take(data.sealed[i]) {
                if hasBackRoom { data.sealed[i].backRoom = true } else { data.sealed[i].status = nil }
                moved += 1
            }
        }
        let rest = moved == 0 ? "" : hasBackRoom ? " \(moved) did not fit and went to the back room." : " \(moved) did not fit and came back to you."
        log("Broke \(item.name) into \(item.packs) loose packs.\(rest)")
        if saves { save() }
        return split.promos
    }

    /// The shared work of an open and a break: the seal breaks, every pack goes back as a loose pack, and the
    /// promo cards go to Raw. It does not save.
    private func splitIntoPacks(_ sourceID: UUID, ripID: UUID?, keepShelf: Bool) -> (promos: [CardPrint], packIDs: [UUID]) {
        guard let i = data.sealed.firstIndex(where: { $0.id == sourceID }) else { return ([], []) }
        let item = data.sealed.remove(at: i)
        noteAllocationOpened(item.id)
        let order = Self.shipOrderID(of: item)
        var newIDs: [UUID] = []
        for slug in packSlugs(of: item) {
            let pack = loosePack(slug, from: item, keepShelf: keepShelf)
            newIDs.append(pack.id)
            data.sealed.append(pack)
        }
        let packIDs = newIDs
        var extras: [CardPrint] = []
        if let product = SetLibrary.product(item.productID) {
            let promos = product.drawPromos()
            for promo in promos {
                var card = OwnedCard(print: promo.print, setSlug: item.setSlug, acquired: .now, paid: nil, ripID: ripID, acquiredDay: data.day)
                if let order { card.status = .soldToViewer(orderID: order) }
                newIDs.append(card.id)
                data.raw.append(card)
                extras.append(promo.print)
            }
        }
        // What comes out of a P&L challenge product stays in the challenge (docs/32-short-form-video.md).
        inheritChallenge(from: sourceID, newIDs)
        return (extras, packIDs)
    }

    /// The cost of a pack, spread over its pulls by market share, in cents. A pull with no market gets $0. The shares add up
    /// to the cost. Nil when no pull has a market: nothing can carry the cost.
    static func costShares(_ cost: Double, markets: [Double]) -> [Double]? {
        let total = markets.reduce(0) { $0 + max(0, $1) }
        guard total > 0 else { return nil }
        let target = (cost * 100).rounded() / 100
        var shares = markets.map { (target * max(0, $0) / total * 100).rounded() / 100 }
        let rest = ((target - shares.reduce(0, +)) * 100).rounded() / 100
        if let top = markets.indices.max(by: { markets[$0] < markets[$1] }) { shares[top] = ((shares[top] + rest) * 100).rounded() / 100 }
        return shares
    }

    /// Called when the rip tears a pack. The seal is broken, so the cards belong to the player at once.
    /// When the tear breaks a product's seal, its other packs go back as loose packs, and its promo cards go
    /// to Raw (docs/18-ripping.md, Sealed products in the rip). Returns those promo cards.
    @discardableResult
    /// `save` false lets a Hits only rip save once for all its packs.
    func commitPack(from sourceID: UUID, setSlug: String, paidPerPack: Double, ripID: UUID, cards: [RipCard],
                    save saves: Bool = true) -> [CardPrint] {
        var extras: [CardPrint] = []
        var newIDs: [UUID] = []
        // A rip with a giveaway promise: each raw card goes to the episode pile at once, and to no series.
        let promised = episodePile(rip: ripID)?.promised == true
        var piled: [UUID] = []
        let cardSlug = SetLibrary.cardSlug(setSlug)
        notePackOpened(cardSlug)
        noteSponsorGiftOpened(sourceID)
        // The Pokédex records the pulls of this pack at the end of the function (Model/Pokedex.swift). A Hits only rip
        // (save false) records once for all its packs.
        defer { if saves { registerPokedex() } }
        // A product that a viewer bought on Rip & Ship: its cards stay locked to that order.
        var order: UUID?
        if let i = data.sealed.firstIndex(where: { $0.id == sourceID }) {
            let item = data.sealed.remove(at: i)
            noteAllocationOpened(item.id)
            order = Self.shipOrderID(of: item)
            var rest = packSlugs(of: item)
            if let first = rest.firstIndex(of: setSlug) { rest.remove(at: first) } else if !rest.isEmpty { rest.removeFirst() }
            for slug in rest {
                let pack = loosePack(slug, from: item)
                newIDs.append(pack.id)
                data.sealed.append(pack)
            }
            if item.brokenFrom == nil, let product = SetLibrary.product(item.productID) {
                let promos = product.drawPromos()
                for promo in promos {
                    var card = OwnedCard(print: promo.print, setSlug: item.setSlug, acquired: .now, paid: nil, ripID: ripID,
                                         acquiredDay: data.day)
                    if let order {
                        card.status = .soldToViewer(orderID: order)
                    } else if promised {
                        card.status = .inGiveawayPile
                        piled.append(card.id)
                    } else {
                        pendingPulls.append(card.id)
                    }
                    newIDs.append(card.id)
                    data.raw.append(card)
                    extras.append(promo.print)
                }
            }
        } else if let i = data.sealed.firstIndex(where: { $0.brokenFrom == sourceID && $0.setSlug == setSlug && $0.status != .inMysteryPool })
                    ?? data.sealed.firstIndex(where: { $0.brokenFrom == sourceID && $0.status != .inMysteryPool }) {
            order = Self.shipOrderID(of: data.sealed[i])
            data.sealed.remove(at: i)
        }
        var bulk: [CardPrint] = []
        var pulls: [OwnedCard] = []
        for card in cards {
            guard let print = card.print else { continue }
            if card.isHit {
                // The card keeps the ID of the rip card, so the rip summary can protect it (docs/56-card-protection.md).
                var pull = OwnedCard(id: card.id, print: print, setSlug: cardSlug, acquired: .now, paid: nil, ripID: ripID,
                                     condition: card.condition, acquiredDay: data.day)
                pull.copyError = card.copyError
                pulls.append(pull)
            } else {
                bulk.append(print)
            }
        }
        // A product sold to a viewer already left the paid total, so its packs add no cost here. For any other pack, the
        // pack cost spreads over the pulls by market share (docs/71-financial-audit.md, B1). A pack with nothing to carry
        // the cost keeps it in `openedPaid`, as an old save does.
        if order == nil, paidPerPack > 0 {
            if let shares = Self.costShares(paidPerPack, markets: pulls.map(\.market)) {
                for i in pulls.indices {
                    pulls[i].paid = shares[i]
                    pulls[i].pulled = true
                }
            } else {
                data.openedPaid += paidPerPack
            }
        }
        for var owned in pulls {
            if let order {
                owned.status = .soldToViewer(orderID: order)
            } else if promised {
                owned.status = .inGiveawayPile
                piled.append(owned.id)
            } else {
                pendingPulls.append(owned.id)
            }
            newIDs.append(owned.id)
            data.raw.append(owned)
        }
        if promised && order == nil {
            var group = BulkGroup(ripID: ripID, setSlug: cardSlug, date: .now, cards: bulk, day: data.day)
            group.pulled = true
            addToEpisodePile(rip: ripID, cards: piled, bulk: bulk.isEmpty ? nil : group, setSlug: cardSlug)
        } else if let i = data.bulk.firstIndex(where: { $0.ripID == ripID && $0.setSlug == cardSlug && $0.shipOrder == order }) {
            data.bulk[i].cards += bulk
            newIDs.append(data.bulk[i].id)
        } else if !bulk.isEmpty {
            var group = BulkGroup(ripID: ripID, setSlug: cardSlug, date: .now, cards: bulk, day: data.day)
            group.pulled = true
            group.shipOrder = order
            newIDs.append(group.id)
            data.bulk.append(group)
        }
        // The cards, the bulk, and the loose packs of a P&L challenge product stay in the challenge.
        inheritChallenge(from: sourceID, newIDs)
        if saves { save() }
        return extras
    }

    // MARK: - Buying

    /// The home rent on the first of the month. A rent that the player cannot pay ends the run.
    private func homeRentEndDay() -> [String] {
        let rent = rentNow
        if rent <= 0 { return [] }
        if coverBill(rent, for: "Rent") {
            addLedger(-rent, .rent, "Rent")
            return ["Rent paid: \(money(rent))."]
        }
        data.gameOver = "Rent was due on \(date.text), \(date.year), and you had \(money(data.cash)). You could not pay it."
        return ["You could not pay rent. The run is over."]
    }

    func buy(_ offer: StoreOffer) -> Bool {
        let restore = payAsBuyer()
        defer { restore() }
        let total = offer.price + offer.shipping
        guard canAfford(total), !data.boughtToday.contains(offer.id) else { return false }
        // A pickup set for a later day goes on the calendar (docs/12, Facebook Marketplace).
        if let day = offer.pickupDay, day > data.day { return buyLaterPickup(offer, day: day) }
        if offer.pickup {
            guard spendHours(Balance.facebookPickupHours, at: .pickup(offer.id)) else { return false }
        }
        data.boughtToday.append(offer.id)
        let status: ItemStatus? = offer.pickup ? nil : .onTheWay(daysLeft: offer.deliveryDays, store: offer.store)
        switch offer.item {
        case .product(let product, let slug):
            addLedger(-total, .sealed, "\(offer.title) · \(offer.store.rawValue)")
            var item: SealedItem
            if let units = offer.caseUnits {
                // A stranger's case: one fake roll covers the whole case, and the seller's words give no tag.
                item = makeCase(product, units: units, paid: total, source: "Bought on \(offer.store.rawValue)", status: status,
                                fake: offer.fake, caseFresh: false)
            } else {
                item = SealedItem(setSlug: slug, name: product.name, packs: product.packs, paid: total,
                                  acquired: .now, source: "Bought on \(offer.store.rawValue)",
                                  productID: product.id, status: status, acquiredDay: data.day)
                item.fake = offer.fake
            }
            data.sealed.append(item)
        case .single(let print, let slug):
            addLedger(-total, .singles, "\(print.name) · \(offer.store.rawValue)")
            var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: total, ripID: nil,
                                 condition: .online(print), status: status, acquiredDay: data.day)
            card.fake = offer.fake
            data.raw.append(card)
        }
        log("Bought \(offer.title) on \(offer.store.rawValue) for \(money(total)).", cash: -total)
        save()
        return true
    }

    /// The chance to win a drop at a market-to-MSRP ratio. A hotter product is harder to get.
    nonisolated static func dropOdds(ratio: Double) -> Double {
        Balance.pokemonCenterOdds.first { ratio <= $0.upTo }?.chance ?? Balance.pokemonCenterVeryHotChance
    }

    /// The chance to win this drop today, with or without the checkout bot.
    func dropChance(_ offer: StoreOffer, bot: Bool) -> Double {
        var base = Balance.pokemonCenterSuccessChance
        if case .product(let p, _) = offer.item, let msrp = p.retailMSRP(day: data.day), msrp > 0 {
            base = Self.dropOdds(ratio: p.marketPrice(day: data.day) / msrp)
        }
        return bot ? min(Balance.pokemonCenterBotCap, base * Balance.pokemonCenterBotFactor) : base
    }

    /// One attempt per Pokemon Center drop (docs/12-acquiring-product.md, Pokemon Center drops). The checkout bot raises
    /// the chance, adds scalper heat, and raises the risk that the store cancels the order (proposals 1.5 and 2.6).
    func attemptDrop(_ offer: StoreOffer, bot: Bool = false) -> Bool {
        let restore = payAsBuyer()
        defer { restore() }
        let useBot = bot && hasUpgrade(.checkoutBot)
        guard !data.pokemonCenterAttempted, canAfford(offer.price + offer.shipping) else { return false }
        data.pokemonCenterAttempted = true
        if useBot {
            addHeat(Balance.heatBotUse, at: nil, act: .botCheckout, weight: 0.5, note: "Used a checkout bot on a Pokemon Center drop")
        }
        let chance = dropChance(offer, bot: useBot)
        if Double.random(in: 0..<1) < chance, buy(offer), let item = data.sealed.last {
            addDropOrder(item: item, source: "Pokemon Center", bot: useBot, refund: offer.price + offer.shipping,
                         deliveryDays: offer.deliveryDays)
            return true
        }
        log("Missed the Pokémon Center drop for \(offer.title).")
        save()
        return false
    }

    // MARK: - Store run and game shops

    func shop(_ store: LocalStore) -> ShopState { data.shops[store.rawValue] ?? ShopState() }

    func standing(_ store: LocalStore) -> StandingLevel { StandingLevel(points: shop(store).points) }

    func shelfLeft(_ item: ShelfItem) -> Int {
        if item.batchDay != nil {
            let mine = data.retail.batchBought[item.id]?.count ?? 0
            let rival = data.retail.rivalTaken[item.id]?.count ?? 0
            return max(0, item.quantity - mine - rival)
        }
        return item.quantity - (data.shelfBought[item.id] ?? 0)
    }

    /// The copy of a shelf item that the player takes next: the front box (`BoxContents.shelfKey`).
    func shelfCopy(_ item: ShelfItem) -> Int {
        item.batchDay != nil ? data.retail.batchBought[item.id]?.count ?? 0 : data.shelfBought[item.id] ?? 0
    }

    @discardableResult
    func buyShelf(_ item: ShelfItem, at store: LocalStore, credit: Bool) -> Bool {
        guard shelfLeft(item) > 0, limitLeft(item, at: store) > 0,
              let split = pay(item.price, at: store, credit: credit, label: "\(item.product.name) · \(store.rawValue)", category: .sealed) else { return false }
        // The player takes the front box: the copy that the look-inside view showed.
        let key = BoxContents.shelfKey(item.id, copy: shelfCopy(item))
        data.shelfBought[item.id, default: 0] += 1
        if store.isChain { notePurchase(item, at: store) }
        recordDeal(shopContactID(store), what: "Bought \(item.product.name)", price: item.price, market: item.product.market,
                   slug: item.product.homeSlug)
        var bought = SealedItem(setSlug: item.product.homeSlug, name: item.product.name, packs: item.product.packs, paid: item.price,
                                acquired: .now, source: "Bought at \(store.rawValue)", productID: item.product.id,
                                acquiredDay: data.day)
        bought.contents = BoxContents.draw(item.product, key: key)
        // A product that the shop opened must be ripped: its status keeps it out of every sell path (integration 4.1).
        if item.ripHere {
            bought.status = .openedAtShop
            data.retail.ripHereWeek[store.rawValue] = data.day / 7
        }
        data.sealed.append(bought)
        noteTripLoad(Balance.sealedSpace(name: item.product.name, kind: item.product.kind, packs: item.product.packs, setSlug: item.product.homeSlug), id: bought.id)
        log("Bought \(item.product.name) at \(store.rawValue) for \(money(item.price))\(splitText(split)).",
            cash: split.cash >= 0.005 ? -split.cash : nil)
        save()
        return true
    }

    @discardableResult
    func buyCaseSingle(_ single: CaseSingle, at store: LocalStore, credit: Bool) -> Bool {
        guard !data.weekBought.contains(single.id),
              let split = pay(single.price, at: store, credit: credit, label: "\(single.print.name) · \(store.rawValue) case", category: .singles) else { return false }
        data.weekBought.append(single.id)
        recordDeal(shopContactID(store), what: "Bought \(single.print.name)", price: single.price, market: single.print.market ?? 0,
                   slug: single.setSlug)
        var card = OwnedCard(print: single.print, setSlug: single.setSlug, acquired: .now, paid: single.price, ripID: nil,
                             condition: single.condition, acquiredDay: data.day)
        card.fake = single.fake
        if single.looksOff, single.fake != nil { card.fakeKnown = true }
        data.raw.append(card)
        log("Bought \(single.print.name) from the \(store.rawValue) display case for \(money(single.price))\(splitText(split)).",
            cash: split.cash >= 0.005 ? -split.cash : nil)
        save()
        return true
    }

    /// Something the shop bought from a local seller. It goes to Raw, Slabs, or Sealed.
    @discardableResult
    func buyBuyIn(_ item: BuyIn, at store: LocalStore, credit: Bool) -> Bool {
        guard !data.weekBought.contains(item.id),
              let split = pay(item.price, at: store, credit: credit, label: "\(item.name) · \(store.rawValue)",
                              category: item.isSealed ? .sealed : .singles) else { return false }
        data.weekBought.append(item.id)
        recordDeal(shopContactID(store), what: "Bought \(item.name)", price: item.price, market: item.market, slug: nil)
        let known: Bool? = item.looksOff && item.fake != nil ? true : nil
        switch item.goods {
        case .single(let print, let slug, let condition):
            var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: item.price, ripID: nil,
                                 condition: condition, acquiredDay: data.day)
            card.fake = item.fake
            card.fakeKnown = known
            data.raw.append(card)
        case .slab(let print, let slug, let grade):
            var card = OwnedCard(print: print, setSlug: slug, acquired: .now, paid: item.price, ripID: nil, grade: grade,
                                 acquiredDay: data.day)
            card.fake = item.fake
            card.fakeKnown = known
            data.slabs.append(card)
        case .sealed(let product):
            var sealed = SealedItem(setSlug: product.homeSlug, name: product.name, packs: product.packs, paid: item.price,
                                    acquired: .now, source: "Bought at \(store.rawValue)", productID: product.id,
                                    acquiredDay: data.day)
            sealed.fake = item.fake
            sealed.contents = BoxContents.draw(product, key: item.id)
            sealed.fakeKnown = known
            data.sealed.append(sealed)
        case .mystery:
            break
        }
        log("Bought \(item.name) at \(store.rawValue) for \(money(item.price))\(splitText(split)).",
            cash: split.cash >= 0.005 ? -split.cash : nil)
        save()
        return true
    }

    /// How a game-shop price splits when the player uses store credit: the credit covers what it can, and cash pays the
    /// rest, in one purchase. With `credit` false, or at a store with no credit, it is all cash.
    func shopSplit(_ amount: Double, at store: LocalStore, credit: Bool) -> (credit: Double, cash: Double) {
        guard credit, store.isGameShop else { return (0, amount) }
        let fromCredit = min(shop(store).credit, amount)
        return (fromCredit, max(0, ((amount - fromCredit) * 100).rounded() / 100))
    }

    /// The words for a split payment in the log: "in store credit", or "$5.00 in credit and $7.00 in cash".
    func splitText(_ split: (credit: Double, cash: Double)) -> String {
        if split.credit < 0.005 { return "" }
        if split.cash < 0.005 { return " in store credit" }
        return " (\(money(split.credit)) in store credit, \(money(split.cash)) in cash)"
    }

    /// Pays with the shop's store credit first when the player uses it, and cash for the rest (a ledger entry). Store
    /// credit is not in the ledger. Spending earns standing. Returns the split, or nil when the cash cannot cover its part.
    @discardableResult
    private func pay(_ amount: Double, at store: LocalStore, credit: Bool, label: String, category: LedgerEntry.Category)
        -> (credit: Double, cash: Double)? {
        var state = shop(store)
        let split = shopSplit(amount, at: store, credit: credit)
        guard split.cash < 0.005 || canAfford(split.cash) else { return nil }
        state.credit -= split.credit
        if split.cash >= 0.005 { addLedger(-split.cash, category, label + (split.credit >= 0.005 ? " · \(money(split.credit)) in store credit" : "")) }
        if store.isGameShop {
            state.spendTowardPoint += amount
            let points = Int(state.spendTowardPoint / 50)
            state.spendTowardPoint -= Double(points) * 50
            state.points = min(100, state.points + points)
        }
        data.shops[store.rawValue] = state
        return split
    }

    /// The buylist offer. The shop does not know a fake yet, so it quotes the real price.
    func buylistPrice(_ card: OwnedCard, at store: LocalStore) -> Double {
        (seenRealPrice(of: card) * standing(store).buylistRate * 100).rounded() / 100
    }

    /// The buylist: instant cash, well below market (docs/15-selling.md, The local game shop). The shop checks each
    /// card first. A fake it catches costs standing, and the shop keeps nothing (docs/14, Consequences).
    /// Returns false when the shop refused the card.
    @discardableResult
    func sellToShop(_ id: UUID, at store: LocalStore) -> Bool {
        guard let card = card(id), card.status.isSellable, !card.setAside else { return false }
        if let fake = card.fake, Double.random(in: 0..<1) < Balance.shopDetectChance[fake.rawValue] {
            var state = shop(store)
            state.points = max(0, state.points - Balance.shopFakeStandingCost)
            data.shops[store.rawValue] = state
            markFakeKnown(cardID: id)
            log("\(store.rawValue) checked your \(card.print.name) and called it a fake. Standing −\(Balance.shopFakeStandingCost).")
            save()
            return false
        }
        let price = (seenRealPrice(of: card) * standing(store).buylistRate * 100).rounded() / 100
        registerPokedex()   // before the card leaves (Model/Pokedex.swift)
        data.raw.removeAll { $0.id == id }
        data.slabs.removeAll { $0.id == id }
        addLedger(price, .sale, "\(card.print.name)\(card.grade.map { " " + $0.label } ?? "") · \(store.rawValue) buylist")
        addReceipt(name: card.print.name + (card.grade.map { " " + $0.label } ?? ""), venue: "\(store.rawValue) buylist",
                   price: price, net: price, paid: card.paid, ids: [card.id])
        recordDeal(shopContactID(store), what: "Sold them \(card.print.name)", price: price, market: card.realMarket, slug: card.setSlug)
        if let fake = card.fake {
            recordBadSale(item: card.print.name, channel: "\(store.rawValue) buylist", price: price, fake: fake, known: card.isKnownFake,
                          refunds: false, contactID: shopContactID(store), shop: store)
        }
        log("Sold \(card.print.name) to \(store.rawValue) for \(money(price)) cash.", cash: price)
        save()
        return true
    }

    /// Boxed bulk pays more (docs/57).
    func bulkCredit(_ group: BulkGroup) -> Double {
        (group.value * Balance.bulkCreditRate * (group.isBoxed ? Balance.boxedBulkFactor : 1) * 100).rounded() / 100
    }

    /// The bulk broker's cash price for a bulk group.
    func bulkCash(_ group: BulkGroup) -> Double {
        (group.value * Balance.bulkCashRate * (group.isBoxed ? Balance.boxedBulkFactor : 1) * 100).rounded() / 100
    }

    /// With the bulk broker, bulk sells for cash. The broker does not check for fakes.
    func sellBulkForCash(_ id: UUID) {
        guard hasUpgrade(.bulkBroker), let group = data.bulk.first(where: { $0.id == id }), group.shipOrder == nil else { return }
        let cash = bulkCash(group)
        data.bulk.removeAll { $0.id == id }
        addLedger(cash, .sale, "\(group.cards.count) bulk cards · bulk broker")
        noteSale(cash)
        log("Sold \(group.cards.count) bulk cards to the bulk broker for \(money(cash)).", cash: cash)
        save()
    }

    /// Bulk sells for store credit only.
    func sellBulk(_ id: UUID, at store: LocalStore) {
        guard let group = data.bulk.first(where: { $0.id == id }), group.shipOrder == nil else { return }
        // The shop looks through the stack. It pays nothing for a fake it finds, and it remembers who brought it.
        let found = (group.fakes ?? []).filter { _ in Double.random(in: 0..<1) < Balance.bulkFakeFindChance }.count
        let good = 1 - Double(found) / Double(max(group.cards.count, 1))
        let credit = (bulkCredit(group) * good * 100).rounded() / 100
        data.bulk.removeAll { $0.id == id }
        var state = shop(store)
        state.credit += credit
        data.shops[store.rawValue] = state
        log("Sold \(group.cards.count) bulk cards to \(store.rawValue) for \(money(credit)) in store credit.")
        if found > 0 {
            addReputation(-Balance.bulkFakeReputation * found)
            log("\(store.rawValue) found \(found) fake\(found == 1 ? "" : "s") in your bulk and paid nothing for \(found == 1 ? "it" : "them"). Reputation −\(Balance.bulkFakeReputation * found).")
        }
        save()
    }

    /// No visit for 4 weeks costs 2 points for each week after that.
    private func decayStanding() -> [String] {
        var lines: [String] = []
        for store in LocalStore.allCases where store.isGameShop {
            var state = shop(store)
            let away = data.day - state.lastVisitDay
            if state.points > 0, away > 28, (away - 28) % 7 == 0 {
                state.points = max(0, state.points - 2)
                data.shops[store.rawValue] = state
                lines.append("\(store.rawValue) has not seen you in \(away / 7) weeks. Standing −2.")
            }
        }
        return lines
    }

    // MARK: - Selling

    func list(_ ids: Set<UUID>, channel: Listing.Channel, price: (UUID) -> Double, auctionDays: Int?, insured: Bool,
              wear: (UUID) -> Wear? = { _ in nil }, auctionStart: (UUID) -> Double? = { _ in nil }, locked: Set<UUID> = []) {
        let day = data.day
        let trueWear = Dictionary(data.raw.map { ($0.id, $0.condition.wear) }, uniquingKeysWith: { a, _ in a })
        func listing(_ id: UUID) -> ItemStatus {
            let listed = wear(id)
            let overstated = listed.map { w in trueWear[id].map { w.rank < $0.rank } ?? false }
            var l = Listing(channel: channel, price: price(id), dayListed: day,
                            auctionEndDay: auctionDays.map { day + $0 }, insured: insured, listedWear: listed,
                            overstatedCondition: overstated)
            if auctionDays != nil { l.auctionStart = auctionStart(id) }
            if locked.contains(id) { l.locked = true }
            return .listed(auctionListing(l, id: id))
        }
        // Only a sellable item gets a listing: an item with another status (a mystery pack pool, a hold) keeps it.
        for i in data.raw.indices where ids.contains(data.raw[i].id) && data.raw[i].status.isSellable { data.raw[i].status = listing(data.raw[i].id) }
        for i in data.slabs.indices where ids.contains(data.slabs[i].id) && data.slabs[i].status.isSellable { data.slabs[i].status = listing(data.slabs[i].id) }
        // A product that a game shop opened must be ripped, so it never goes up for sale (integration 4.1).
        for i in data.sealed.indices where ids.contains(data.sealed[i].id) && data.sealed[i].status.isSellable {
            data.sealed[i].status = listing(data.sealed[i].id)
        }
        log("Listed \(ids.count) item\(ids.count == 1 ? "" : "s") on \(channel.rawValue).")
        save()
    }

    func removeListing(_ id: UUID) {
        removeListings([id])
    }

    /// Takes the items down from their listings. A running eBay auction cannot come down, and an item with no listing
    /// keeps its status. Open Facebook Marketplace offers for the items end too. Returns the number taken down.
    @discardableResult
    func removeListings(_ ids: Set<UUID>) -> Int {
        var removed = Set<UUID>()
        var raw = data.raw, slabs = data.slabs, sealed = data.sealed
        for i in raw.indices where ids.contains(raw[i].id) && raw[i].status?.isRemovableListing == true {
            raw[i].status = nil
            removed.insert(raw[i].id)
        }
        for i in slabs.indices where ids.contains(slabs[i].id) && slabs[i].status?.isRemovableListing == true {
            slabs[i].status = nil
            removed.insert(slabs[i].id)
        }
        for i in sealed.indices where ids.contains(sealed[i].id) && sealed[i].status?.isRemovableListing == true {
            sealed[i].status = nil
            removed.insert(sealed[i].id)
        }
        guard !removed.isEmpty else { return 0 }
        data.raw = raw
        data.slabs = slabs
        data.sealed = sealed
        data.fbOffers.removeAll { removed.contains($0.itemID) }
        if removed.count > 1 { log("Took down \(removed.count) listings.") }
        save()
        return removed.count
    }

    /// True when the item has a listing that can come down.
    func canRemoveListing(_ id: UUID) -> Bool {
        let status = data.raw.first { $0.id == id }?.status ?? data.slabs.first { $0.id == id }?.status
            ?? data.sealed.first { $0.id == id }?.status
        return status?.isRemovableListing == true
    }

    /// The fees and shipping for a sale at a price.
    /// `shipping` is the postage that the seller pays. `shippingPaid` is the shipping that the buyer pays the seller on top of
    /// the price (TCGplayer only). The net is price + shippingPaid - fees - shipping - insurance.
    static func saleCosts(price: Double, channel: Listing.Channel, sealed: Bool, insured: Bool)
        -> (fees: Double, shipping: Double, insurance: Double, shippingPaid: Double) {
        // Facebook Marketplace hands over in person: no fee, no shipping, no insurance.
        guard channel.ships else { return (0, 0, 0, 0) }
        // The buyer pays the shipping on TCGplayer, eBay, and the store website. The fees count the order total
        // (docs/65-selling-fees.md).
        let paid = Balance.buyerShipping(for: price, sealed: sealed, channel: channel)
        let total = price + paid
        let raw: Double = switch channel {
        case .tcgplayer:
            min(total * Balance.tcgFeeRate, Balance.tcgCommissionCap) + total * Balance.tcgProcessingRate + Balance.tcgFeeFlat
        case .ebay, .ebayAuction:
            min(total, Balance.ebayFeeHighFrom) * Balance.ebayFeeRate + max(0, total - Balance.ebayFeeHighFrom) * Balance.ebayFeeHighRate
                + (total <= Balance.ebayFeeSmallOrder ? Balance.ebayFeeFlatSmall : Balance.ebayFeeFlat)
        case .whatnot: price * Balance.whatnotFeeRate + Balance.whatnotFeeFlat
        case .website: total * Balance.websiteFeeRate + Balance.websiteFeeFlat
        case .social: total * Balance.socialFeeRate
        case .facebook: 0
        }
        // A fee is never more than the order.
        let fees = min(total, (raw * 100).rounded() / 100)
        let shipping = Balance.shippingCost(for: price, sealed: sealed, channel: channel)
        return (fees, shipping, insured ? Balance.insuranceCost(for: price) : 0, paid)
    }

    /// The lowest competing listing on TCGplayer for a card. It sits a little under the market price.
    /// `seen`: the price comes from the quote, for a price that the player sees and sets (docs/55-quotes.md). The
    /// buyer and the repricer read the true listing.
    static func tcgLowest(for print: CardPrint, seen: Bool = false) -> Double {
        let market = seen ? Quotes.price(of: print) : print.market ?? 0
        var hash: UInt64 = 1469598103934665603
        for b in (print.num + print.variant).utf8 { hash = (hash ^ UInt64(b)) &* 1099511628211 }
        let cut = 0.90 + Double(hash % 1000) / 1000 * 0.09
        return max(0.05, (market * cut * 100).rounded() / 100)
    }

    // MARK: - Grading

    func submit(_ ids: Set<UUID>, to company: GradingCompany, tier: GradingTier, supplies: Bool = true) {
        // A card in the PSA box can go to any grader (Model/PsaBox.swift).
        let cards = data.raw.filter { ids.contains($0.id) && Self.gradable($0.status) }
        guard !cards.isEmpty, cards.count >= tier.minCards else { return }
        // The PSA membership lowers the fee and the turnaround.
        let fee = gradingFee(tier, company) * Double(cards.count)
        var days = gradingDays(tier, company)
        let label = "\(cards.count) card\(cards.count == 1 ? "" : "s") to \(company.rawValue) \(tier.name)"
        // A grader that takes the fee now charges the grading account (the card on file), with the card rules of that
        // account: the card account pays with the card, then cash; the player's own account follows the pay mode.
        if !company.billsOnReturn, !canPay(fee, from: gradingAccount) { return }
        // A waiting slot from a grader contact cuts the days. It runs after the checks, so a failed order keeps it.
        days = useFastSlot(days: days)
        // PSA bills when the grades come back. The order's ID ties its cards to the bill (docs/10, Paying PSA).
        let orderID: UUID
        if company.billsOnReturn {
            orderID = UUID()
            data.gradingBills.append(GradingBill(id: orderID, company: company, tier: tier.name, cards: cards.count, amount: fee,
                                                 dueDay: data.day + days, gradesDay: data.day + Self.gradesPostDays(days)))
        } else {
            let restore = paying(from: gradingAccount)
            orderID = addLedger(-fee, .grading, label, pending: true)
            restore()
        }
        // A P&L challenge card: its fee is a cost, and it counts at its raw market until the reveal (Model/Shorts.swift).
        chargeChallengeGrading(cards.map(\.id), fee: fee / Double(cards.count))
        for i in data.raw.indices where ids.contains(data.raw[i].id) && Self.gradable(data.raw[i].status) {
            // The card leaves its sleeve and holder for a card saver. The holder goes back to the stock.
            var card = data.raw[i]
            releaseProtection(&card)
            card.gradeFee = fee / Double(cards.count)
            card.gradesDay = data.day + Self.gradesPostDays(days)
            card.gradeDays = days
            (card.savedFor, card.savedWant, card.savedUntil) = (nil, nil, nil)
            card.status = .atGrader(company: company, tier: tier.name, daysLeft: days, ledgerID: orderID)
            data.raw[i] = card
        }
        if company.billsOnReturn {
            log("Sent \(cards.count) card\(cards.count == 1 ? "" : "s") to \(company.rawValue) (\(tier.name), \(days) day\(days == 1 ? "" : "s")). The bill of \(money(fee)) comes with the grades.")
        } else {
            log("Sent \(cards.count) card\(cards.count == 1 ? "" : "s") to \(company.rawValue) (\(tier.name), \(days) day\(days == 1 ? "" : "s")).", cash: -fee)
        }
        // The player packed the box of a runner with card savers already (Model/StaffRunner.swift).
        if supplies { useGradingSupplies(cards: cards.count) }
        save()
    }

    /// The overall grade: the worst subgrade leads, and each company adds its own spread (docs/10-grading.md).
    static func gradeResult(_ c: Condition, company: GradingCompany) -> SlabGrade {
        let noise = (Double.random(in: -1...1) + Double.random(in: -1...1)) / 2 * company.spread * 2
        let raw = min(10.5, gradeScore(c.subgrades, company: company) + noise)
        // A Black Label needs four perfect subgrades, and BGS rarely gives a perfect 10 subgrade.
        let black = company == .bgs && c.subgrades.allSatisfy { $0 == 10 } && Double.random(in: 0..<1) < Balance.blackLabelChance
        return grade(raw: raw, company: company, black: black)
    }

    /// The score before the noise: 0.7 x the worst subgrade + 0.3 x the average + the company's bias.
    nonisolated static func gradeScore(_ subs: [Double], company: GradingCompany) -> Double {
        let worst = subs.min() ?? 10
        let average = subs.reduce(0, +) / Double(max(1, subs.count))
        return worst * 0.7 + average * 0.3 + company.bias
    }

    /// The grade on the label for a score with its noise. `black`: the Black Label roll passed.
    nonisolated static func grade(raw: Double, company: GradingCompany, black: Bool) -> SlabGrade {
        func halves(_ x: Double, cap: Double) -> Double { max(1, min(cap, (min(x, cap) * 2).rounded() / 2)) }
        switch company {
        case .psa:
            return SlabGrade(company: .psa, grade: max(1, min(10, raw.rounded(.toNearestOrAwayFromZero))))
        case .cgc:
            // CGC gives a 10 across a wide band. A Pristine 10 is the top of it.
            if raw >= 9.4 { return SlabGrade(company: .cgc, grade: 10, pristine: raw >= 10.12) }
            return SlabGrade(company: .cgc, grade: halves(raw, cap: 9.5))
        case .bgs:
            if black || raw >= 10.02 { return SlabGrade(company: .bgs, grade: 10, blackLabel: black) }
            return SlabGrade(company: .bgs, grade: raw >= 9.4 ? 9.5 : halves(raw, cap: 9))
        }
    }

    // MARK: - End Day

    func endDay() {
        guard data.gameOver == nil else { return }
        // A house rule that the player changed applies from this End Day (Model/HouseRules.swift).
        applyHouseRules()
        var lines: [String] = []
        let endedWeekday = weekday
        // The work shift if it has not run, then the drive home. Both come before payday (docs/proposals/travel.md).
        driveHomeForNight()

        if endedWeekday == 4, let job {
            let unpaid = Double(data.jobState.unpaidDays) * job.weeklyPay / 5
            let lateMinutes = data.jobState.lateMinutes ?? 0
            let latePay = (lateMinutes / 60 * job.hourly * 100).rounded() / 100
            let pay = max(0, job.weeklyPay - unpaid - latePay)
            addLedger(pay, .paycheck, "Paycheck · \(job.title)\(unpaid > 0 ? " · \(data.jobState.unpaidDays) unpaid day\(data.jobState.unpaidDays == 1 ? "" : "s")" : "")\(latePay > 0 ? " · \(Int(lateMinutes))m late" : "")")
            lines.append("Payday: \(money(pay)) from your job\(unpaid > 0 ? ", less \(money(unpaid)) for the days you skipped" : "")\(latePay > 0 ? ", less \(money(latePay)) for \(Int(lateMinutes)) late minutes" : "").")
            if let line = garnishWages(pay) { lines.append(line) }
            data.jobState.unpaidDays = 0
            data.jobState.lateMinutes = nil
            data.jobState.lateDays = nil
        }

        if let line = missedShowLine() {
            lines.append(line)
            addReputation(-5)
        }
        lines += jobEndDay(endedDay: data.day)
        // A store visit does not carry into the next day. Its hours are spent, and its buys are booked.
        data.activeStoreRun = nil
        data.liveAuction = nil
        data.location = nil
        data.carry = nil
        // The hub waits for the shift. Any other path that ends the day with the shift open locks up (Model/StoreShift.swift).
        if storeShiftPending, let line = asBusiness({ lockUp() }) { lines.append(line) }
        lines += asBusiness { openingDayEnd() }
        lines += asBusiness { storeDayEnd() }
        // Book contacts and the store: shelf wants and drop-ins (Model/StoreContacts.swift).
        lines += asBusiness { storeContactsDayEnd() }
        // Upgrades for the store itself (Model/StoreUpgrades.swift).
        lines += asBusiness { storeUpgradesDayEnd() }
        // The theme, the event hall, and the appointment (Model/StoreDecor.swift).
        lines += asBusiness { storeDecorDayEnd() }
        // Store stock still out with no visit open goes back to the shelf (Model/StoreLoans.swift).
        if activeEvent == nil { returnStoreLoans() }
        lines += asBusiness { businessDayEnd() }
        // The set poll and the counter asks (docs/66, Part 7).
        lines += asBusiness { pollsDayEnd() }
        lines += asBusiness { counterEventsEndDay() }
        lines += shortsEndDay()

        // A late night: the hours past 11 PM wait for the morning choice (docs/16, Late nights).
        // Edit hours with no free slot count too. The hours have no cap: more lost sleep costs more.
        data.lateHours = lateHoursSoFar + (data.editLostHours ?? 0)
        data.editLostHours = nil
        data.tiredToday = 1
        data.day += 1
        if let line = trafficNewsLine(day: data.day) { lines.append(line) }
        // Tomorrow's posted hours start, and the staff call in sick or come in (Model/StoreHours.swift).
        applyPendingHours()
        lines += asBusiness { staffMorning() }
        // Not in the business account: the runner carries the player's own items (Model/StaffRunner.swift).
        lines += runnerMorning()
        data.hour = Balance.dayStart
        demandEndDay()
        syncMarket()
        lines += printEndDay()
        lines += marketEndDay()
        lines += flippersEndDay()
        data.sickToday = false
        data.boughtToday = []
        data.shelfBought = [:]
        data.pokemonCenterAttempted = false
        if data.day % 7 == 0 { data.weekBought = [] }
        resetRetailDay()
        lines += decayStanding()
        if GameCalendar.isNewYear(data.day) { data.sickDaysLeft = job?.sickDays ?? Balance.sickDaysPerYear }

        lines += advanceSealed()
        lines += retailOrdersEndDay()
        lines += backRoomRestock()
        lines += refillPackDisplay()
        lines += advanceCards()
        // On the day the home rent is due, the rent comes before a held PSA bill and a won auction lot: a missed rent ends
        // the run (docs/71-financial-audit.md, C11). The bank goes first, as it does on any day, so a HYSA move is in.
        let rentDay = GameCalendar.isFirstOfMonth(data.day)
        if rentDay {
            lines += bankEndDay()
            lines += homeRentEndDay()
        }
        if data.gameOver == nil { lines += gradingBillsEndDay() }
        // After the cards came back and the bill settled (Model/PreListing.swift).
        if data.gameOver == nil { lines += preListingsEndDay() }
        lines += lotOrdersEndDay()
        refreshEbayLots()
        lines += advanceSocial()
        lines += giveawayEndDay()
        scheduleShows()
        scheduleSales()
        lines += relationshipsEndDay()
        lines += storiesEndDay()
        lines += followerTipsEndDay()
        lines += opportunitiesEndDay()
        rollDailyScene()
        lines += messagesEndDay()
        lines += counterfeitsEndDay()
        lines += saleProblemsEndDay()
        lines += sellerLevelsEndDay()
        lines += paymentsEndDay()
        lines += streamsEndDay()
        lines += breaksEndDay()
        lines += ripShipEndDay()
        lines += splitsEndDay()
        lines += distributorEndDay()
        lines += asBusiness { ladderEndDay() }
        lines += plugEndDay()
        lines += meetupsEndDay()
        lines += offersEndDay()
        lines += lotsEndDay()
        lines += auctionHouseEndDay()
        if data.gameOver == nil { lines += auctionLotsEndDay() }
        lines += ownAuctionsEndDay()
        lines += vendingEndDay()
        lines += rentalsEndDay()
        // Shop to shop with the player's store (Model/ShopTies.swift).
        lines += shopTiesEndDay()
        let fleaKeep = data.day - 7
        data.fleaTables.removeAll { $0 < fleaKeep }
        data.fleaVisits.removeAll { $0 < fleaKeep }
        // The packs of the player (Model/PlayerPacks.swift). A lie that comes out today opens its callout today.
        lines += packsEndDay()
        lines += calloutsEndDay()
        lines += rivalsEndDay()
        lines += influencersEndDay()
        lines += packRunsEndDay()
        lines += editionsEndDay()
        lines += pricingEndDay()
        lines += spotlightsEndDay()
        galleryEndDay()
        endShowPlans()
        let boostDay = data.day
        data.priceBoosts = data.priceBoosts.filter { $0.value >= boostDay }
        syncMarket()
        lines += marketCallsEndDay()
        if data.lateHours > 0 {
            lines.append("You were up until \(GameStore.clock(Balance.dayEnd + data.lateHours)). Start tired, or sleep in.")
        }

        // The bank first: a HYSA move that arrives today is in checking before the rent (docs/54-bank-accounts.md). On the
        // rent day, the bank and the rent ran above, before the PSA bills and the auction lots.
        if !rentDay { lines += bankEndDay() }
        if rentDay {
            // The rent is paid already.
        } else if daysUntilRent == Balance.rentWarningDays {
            let monthly = livingCosts + carInsurance
            lines.append(rentNow > 0 ? "Rent of \(money(rentNow)) and living costs of \(money(monthly)) are due in \(Balance.rentWarningDays) days."
                                     : "Living costs of \(money(monthly)) are due in \(Balance.rentWarningDays) days.")
        }
        // The cost of living (docs/53-cost-of-living.md): the living costs and the car insurance on the 1st, the landlord's
        // notice, the life bills, and the car.
        if data.gameOver == nil { lines += livingCostsEndDay() }
        if let notice = rentNoticeLine() { lines.append(notice) }
        if data.gameOver == nil { lines += lifeBillsEndDay() }
        lines += carEndDay(endedDay: data.day - 1)
        lines += vehiclesEndDay(endedDay: data.day - 1)
        lines += coursesEndDay()
        if data.gameOver == nil { lines += asBusiness { storeRentDue() } }
        lines += taxesEndDay()
        // Debt payments come after rent and taxes. A missed debt payment adds a fee, and the run goes on.
        if data.gameOver == nil { lines += debtEndDay() }
        if data.gameOver == nil { lines += collectionsEndDay() }
        if data.gameOver == nil { lines += lossesEndDay() }
        lines += quotesEndDay()
        lines += spotterEndDay()
        if data.gameOver == nil { lines += storageEndDay() }
        if data.gameOver == nil { lines += asBusiness { storeBreakInEndDay() } }
        // After every system that can take an item (docs/79-sponsors.md).
        lines += sponsorsEndDay()
        if data.gameOver == nil { lines += asBusiness { storeGrowthDay() } }
        if data.gameOver == nil { lines += businessCostsEndDay() }
        if data.gameOver == nil { lines += alertsEndDay() }
        if data.gameOver == nil { lines += goalsEndDay() }
        // After the goals: a first goal opens the chapters (Model/Chapters.swift).
        if data.gameOver == nil { lines += chaptersEndDay() }

        if isPokemonCenterDropLive {
            lines.append("A Pokémon Center drop is live today.")
        }
        for line in lines { log(line) }
        trimHistory()
        tierMilestones()
        saveDayReport(lines: lines)
        report = DayReport(day: data.day, lines: lines, slabs: slabsBack, revealLines: revealLinesBack, milestones: milestonesBack)
        slabsBack = []
        revealLinesBack = []
        milestonesBack = []
        save()
    }

    var isPokemonCenterDropLive: Bool { isPokemonCenterDropLive(day: data.day) }

    func isPokemonCenterDropLive(day: Int) -> Bool {
        var rng = SeededRandom(seed: UInt64(day) &* 7919 &+ 17)
        return Double(rng.next()) < Balance.pokemonCenterDropChance
    }

    private func advanceSealed() -> [String] {
        var lines: [String] = []
        var keepItems: [SealedItem] = []
        // The storage unit's room, used up as tonight's deliveries go in (Model/Storage.swift).
        var unitFree = storageFree
        // A case is many boxes. One line for each product, not one for each box.
        var arrived: [(key: String, count: Int)] = []
        func note(_ key: String) {
            if let i = arrived.firstIndex(where: { $0.key == key }) { arrived[i].count += 1 } else { arrived.append((key, 1)) }
        }
        for var item in data.sealed {
            switch item.status {
            case .onTheWay(let days, let store):
                if days <= 1 {
                    // A sealed delivery can go straight to the storage unit (Model/Storage.swift).
                    item.status = deliveryStatus(for: item, free: &unitFree)
                    note("Delivered from \(store.rawValue)\(item.status == .inStorage ? " to your storage unit" : ""): \(item.name)")
                } else {
                    item.status = .onTheWay(daysLeft: days - 1, store: store)
                }
            case .atAuctionHouse(let a):
                // Sealed product at an auction house (Model/AuctionHouse.swift).
                let result = advanceAuction(&item, a)
                if let line = result.line { lines.append(line) }
                if result.sold { continue }
            case .listed(let listing):
                if let sale = rollSale(listing, market: realMarket(of: item), sealed: true, name: item.name,
                                       bonus: item.isCaseFresh ? Balance.caseFreshSaleBonus : 1, productID: item.productID) {
                    lines.append(completeSale(name: item.name, listing: listing, price: sale, sealed: true, paid: item.paid,
                                              fake: item.fake, known: item.isKnownFake, sealedItem: item))
                    continue
                } else if listingExpired(listing) {
                    item.status = nil
                    lines.append("Your \(listing.channel.rawValue) listing for \(item.name) ended with no sale.")
                }
            case .inStore:
                if let result = advanceOnlineListing(&item) {
                    lines.append(result.line)
                    if result.sold { continue }
                }
            case .inStorage:
                // An online listing from the storage unit (Model/Storage.swift).
                if let line = advanceStoredListing(&item) { lines.append(line) }
            case .stockroom:
                if let result = advanceBackRoomListing(&item) {
                    lines.append(result.line)
                    if result.sold { continue }
                }
            case .shipFromStorage:
                if let late = lateStoredOrder(item.status, name: item.name) {
                    item.status = late.status
                    lines.append(late.line)
                }
            case .arriving(let days, let from):
                if days <= 1 {
                    item.status = deliveryStatus(for: item, free: &unitFree)
                    note("Arrived from \(from)\(item.status == .inStorage ? " at your storage unit" : ""): \(item.name)")
                } else {
                    item.status = .arriving(daysLeft: days - 1, from: from)
                }
            default:
                break
            }
            keepItems.append(item)
        }
        data.sealed = keepItems
        lines += arrived.map { $0.count > 1 ? "\($0.key) ×\($0.count)." : "\($0.key)." }
        return lines
    }

    /// The night the grades of a card post: the morning report reveals the slab (Hub/GoalsMarketViews.swift).
    func noteGradesPosted(_ card: OwnedCard, lines: [String]) {
        slabsBack.append(card)
        revealLinesBack.formUnion(lines)
    }

    func advanceCards() -> [String] {
        var lines: [String] = []
        var raw: [OwnedCard] = []
        var slabs = data.slabs.filter { $0.status == nil }
        for var card in data.raw {
            switch card.status {
            case .onTheWay(let days, let store):
                if days <= 1 {
                    card.status = nil
                    lines.append("Delivered from \(store.rawValue): \(card.print.name).")
                } else {
                    card.status = .onTheWay(daysLeft: days - 1, store: store)
                }
            case .atGrader(let company, let tier, let days, let ledgerID):
                if days <= 1 || data.day >= (card.gradesDay ?? .max) {
                    lines += postGrade(&card, company: company, tier: tier, daysLeft: days, ledgerID: ledgerID)
                }
                if days <= 1 {
                    if let i = data.ledger.firstIndex(where: { $0.id == ledgerID }) {
                        data.ledger[i].pending = gradingOrderOpen(ledgerID, except: card.id)
                    }
                    // The fee is a cost of this card, a fake that the grader flags too (docs/71-financial-audit.md, B3).
                    takeGradeFee(&card)
                    // PSA holds a finished order until its bill is paid. End Day pays it when the cash covers it. An order
                    // from an older build was paid when it went in, so it has no bill and comes straight back.
                    let billed = data.gradingBills.contains { $0.id == ledgerID }
                    let returned: ItemStatus? = billed ? .heldAtGrader(company: company, billID: ledgerID) : nil
                    // The grades posted before (Model/GradingOrders.swift): a fake has no grade.
                    guard let grade = card.postedGrade else {
                        card.status = returned
                        clearGrading(&card)
                        lines.append("Your \(card.print.name) came back from \(company.rawValue) with no grade.")
                        raw.append(card)
                        continue
                    }
                    let before = card.market
                    let postedToday = card.gradesDay == data.day
                    card.status = returned
                    card.grade = grade
                    clearGrading(&card)
                    card.verified = true
                    noteGradeReturn(ledgerID: ledgerID, company: company.rawValue, card: card, before: before)
                    slabs.append(card)
                    let line = "\(card.print.name) came back from \(company.rawValue): \(grade.label), worth \(money(seenPrice(of: card)))."
                    lines.append(line)
                    // The reveal is on the night the grades post. A fast order posts and comes back in one night.
                    if postedToday { revealLinesBack.insert(line) }
                    if let i = data.ledger.firstIndex(where: { $0.id == ledgerID }) {
                        data.ledger[i].label += " · \(card.print.name) \(grade.label)"
                    }
                    continue
                }
                card.status = .atGrader(company: company, tier: tier, daysLeft: days - 1, ledgerID: ledgerID)
            case .atAuthenticator(let days, let ledgerID):
                if days <= 1 {
                    if let i = data.ledger.firstIndex(where: { $0.id == ledgerID }) { data.ledger[i].pending = false }
                    lines.append(authenticationResult(&card))
                } else {
                    card.status = .atAuthenticator(daysLeft: days - 1, ledgerID: ledgerID)
                }
            case .arriving(let days, let from):
                if days <= 1 {
                    card.status = nil
                    lines.append("Back from \(from): \(card.print.name).")
                    if let line = returnLentCard(&card) { lines.append(line) }
                } else {
                    card.status = .arriving(daysLeft: days - 1, from: from)
                }
            case .consigned(let c):
                if let line = advanceConsignment(&card, c) {
                    lines.append(line)
                    if card.status == nil, c.sellDay == data.day { continue }
                }
            case .inStore:
                if let result = advanceOnlineListing(&card) {
                    lines.append(result.line)
                    if result.sold { continue }
                }
            case .inStorage:
                // An online listing from the storage unit (Model/Storage.swift).
                if let line = advanceStoredListing(&card) { lines.append(line) }
            case .stockroom:
                // An online listing from the store's back room. The store ships a sale at once (Model/StoreBackRoom.swift).
                if let result = advanceBackRoomListing(&card) {
                    lines.append(result.line)
                    if result.sold { continue }
                }
            case .shipFromStorage:
                if let late = lateStoredOrder(card.status, name: card.print.name + (card.grade.map { " " + $0.label } ?? "")) {
                    card.status = late.status
                    lines.append(late.line)
                }
            case .listed(var listing):
                // The repricer follows the lowest TCGplayer listing for the condition.
                if reprice(&listing, lowest: card.tcgLowest(wear: card.listedWear(in: listing))) { card.status = .listed(listing) }
                if let sale = rollSale(listing, card: card) {
                    lines.append(completeSale(name: card.print.name, listing: listing, price: sale, sealed: false, paid: card.paid,
                                              fake: card.fake, known: card.isKnownFake, card: card,
                                              overstated: card.overstates(listing)))
                    if listing.channel == .social { markPostSale(cardID: card.id, result: .sold(sale)) }
                    continue
                } else if listingExpired(listing) {
                    card.status = nil
                    if listing.channel == .social { markPostSale(cardID: card.id, result: .noSale) }
                    lines.append("Your \(listing.channel.rawValue) listing for \(card.print.name) ended with no sale.")
                }
            default:
                break
            }
            raw.append(card)
        }
        for var card in data.slabs where card.status != nil {
            switch card.status {
            case .atGrader(let company, let tier, let days, let ledgerID):
                // A resubmitted slab: a review or a crossover (Model/Resubmit.swift).
                if days <= 1 || data.day >= (card.gradesDay ?? .max) {
                    lines += postGrade(&card, company: company, tier: tier, daysLeft: days, ledgerID: ledgerID)
                }
                if days <= 1 {
                    let postedToday = card.gradesDay == data.day
                    let result = returnResubmitted(&card, company: company, ledgerID: ledgerID)
                    lines.append(result.line)
                    if result.changed, postedToday { revealLinesBack.insert(result.line) }
                } else {
                    card.status = .atGrader(company: company, tier: tier, daysLeft: days - 1, ledgerID: ledgerID)
                }
            case .atAuctionHouse(let a):
                let result = advanceAuction(&card, a)
                if let line = result.line { lines.append(line) }
                if result.sold { continue }
            case .inStore:
                if let result = advanceOnlineListing(&card) {
                    lines.append(result.line)
                    if result.sold { continue }
                }
            case .inStorage:
                // An online listing from the storage unit (Model/Storage.swift).
                if let line = advanceStoredListing(&card) { lines.append(line) }
            case .stockroom:
                // An online listing from the store's back room. The store ships a sale at once (Model/StoreBackRoom.swift).
                if let result = advanceBackRoomListing(&card) {
                    lines.append(result.line)
                    if result.sold { continue }
                }
            case .shipFromStorage:
                if let late = lateStoredOrder(card.status, name: card.print.name + (card.grade.map { " " + $0.label } ?? "")) {
                    card.status = late.status
                    lines.append(late.line)
                }
            case .listed(var listing):
                if reprice(&listing, lowest: Self.tcgLowest(for: card.print)) { card.status = .listed(listing) }
                if let sale = rollSale(listing, card: card) {
                    lines.append(completeSale(name: "\(card.print.name) \(card.grade?.label ?? "")", listing: listing,
                                              price: sale, sealed: false, paid: card.paid, fake: card.fake, known: card.isKnownFake,
                                              card: card, slab: true))
                    if listing.channel == .social { markPostSale(cardID: card.id, result: .sold(sale)) }
                    continue
                } else if listingExpired(listing) {
                    card.status = nil
                    if listing.channel == .social { markPostSale(cardID: card.id, result: .noSale) }
                    lines.append("Your \(listing.channel.rawValue) listing for \(card.print.name) ended with no sale.")
                }
            case .atAuthenticator(let days, let ledgerID):
                if days <= 1 {
                    if let i = data.ledger.firstIndex(where: { $0.id == ledgerID }) { data.ledger[i].pending = false }
                    lines.append(authenticationResult(&card))
                } else {
                    card.status = .atAuthenticator(daysLeft: days - 1, ledgerID: ledgerID)
                }
            case .arriving(let days, let from):
                if days <= 1 {
                    card.status = nil
                    lines.append("Back from \(from): \(card.print.name).")
                    if let line = returnLentCard(&card) { lines.append(line) }
                } else {
                    card.status = .arriving(daysLeft: days - 1, from: from)
                }
            case .consigned(let c):
                if let line = advanceConsignment(&card, c) {
                    lines.append(line)
                    if card.status == nil, c.sellDay == data.day { continue }
                }
            default:
                break
            }
            slabs.append(card)
        }
        data.raw = raw
        data.slabs = slabs
        return lines
    }

    /// A fixed-price listing ends after its listing days. An auction ends on its end day: when it did not sell then, it
    /// ends with no sale (its final price is rolled when listed, so it never sells later).
    func listingExpired(_ listing: Listing) -> Bool {
        if let end = listing.auctionEndDay { return data.day >= end }
        return data.day - listing.dayListed >= Balance.listingDays
    }

    func rollSale(_ listing: Listing, card: OwnedCard) -> Double? {
        if listing.channel == .tcgplayer {
            let lowest = card.grade == nil ? card.tcgLowest(wear: card.listedWear(in: listing)) : Self.tcgLowest(for: card.print)
            let chance = listing.price <= lowest ? 0.30 : 0.30 * exp(-(listing.price / lowest - 1) * 35)
            let demand = channelDemand(listing.channel) * itemDemand(card.print.name) * PriceCycle.seasonDemand(sealed: false)
                * sentimentDemand(audienceSegments(of: card))
            return Double.random(in: 0..<1) < chance * reachSaleFactor * demand * sellerLevel(.tcgplayer).sellFactor * (1 - storeCalloutPenalty) ? listing.price : nil
        }
        // The buyer prices the card by the condition in the listing.
        let market = card.grade == nil ? card.market(as: card.listedWear(in: listing)) : card.realMarket
        return rollSale(listing, market: market, sealed: false, slab: card.grade != nil, name: card.print.name,
                        segments: audienceSegments(of: card))
    }

    /// Follower tier 3: reach speeds up every sale (docs/04-reputation-and-followers-unlocks.md).
    var reachSaleFactor: Double { hasAccount && followerTier >= 3 ? Balance.reachSaleBonus : 1 }

    func rollSale(_ listing: Listing, market rawMarket: Double, sealed: Bool, slab: Bool = false, name: String, bonus: Double = 1,
                  productID: String? = nil, segments: [Segment: Double]? = nil) -> Double? {
        // An open callout from an influencer takes a share of the buyers of each listing (Model/InfluencerCallouts.swift).
        let demand = channelDemand(listing.channel) * itemDemand(name) * PriceCycle.seasonDemand(sealed: sealed)
            * flipperSaleFactor(productID, channel: listing.channel) * (1 - storeCalloutPenalty)
            // The audience sentiment (Model/Sentiment.swift). A caller without segments sells a sealed product or a slab.
            * sentimentDemand(segments ?? (sealed ? [.sealed: 1] : slab ? [.slab: 1] : [:]))
        // The auras (Model/Auras.swift): sealed demand, slab buyers, and the sale chance from $200.
        let aura = (sealed ? auraMultiplier(.hypeSales) : 1) * (slab ? auraMultiplier(.collector) : 1)
            * (listing.price >= Balance.auraPremiumPrice ? auraMultiplier(.premium) : 1)
        let reach = reachSaleFactor * demand * bonus * sellerLevel(listing.channel).sellFactor * aura
        let market = rawMarket * itemPriceFactor(name)
        switch listing.channel {
        case .ebayAuction:
            guard let end = listing.auctionEndDay, data.day >= end else { return nil }
            // The final price was rolled when the player listed (Model/AuctionBuying.swift).
            if let final = listing.auctionFinal { return final > 0 ? final : nil }
            // A season can lift demand above 1. The no-sale chance never falls below its 5% floor.
            if Double.random(in: 0..<1) < 0.05 + max(0, 1 - demand) * 0.6 { return nil }
            let spread = (Double.random(in: -1...1) + Double.random(in: -1...1)) / 2 * 0.35
            return max(0.99, (market * (0.95 + spread) * 100).rounded() / 100)
        case .ebay:
            let chance = Self.listingChance(.ebay, ratio: listing.price / max(market, 0.01), slab: slab, sealed: sealed)
            return Double.random(in: 0..<1) < min(0.6, chance * reach) ? listing.price : nil
        case .tcgplayer:
            let chance = Self.listingChance(.tcgplayer, ratio: listing.price / max(market, 0.01), slab: slab, sealed: sealed)
            return Double.random(in: 0..<1) < chance * reach ? listing.price : nil
        case .website:
            // The eBay curve, times the share of eBay's buyers that the website has (docs/22-own-store.md, The store website).
            let base = slab ? 0.14 : 0.10
            let chance = base * exp(-(listing.price / max(market, 0.01) - 1) * 8) * websiteAudience
            return Double.random(in: 0..<1) < min(0.6, chance * reach) ? listing.price : nil
        case .social:
            return Double.random(in: 0..<1) < socialSaleChance(price: listing.price, market: market) * demand ? listing.price : nil
        case .whatnot:
            // Whatnot sells on a stream, not from a standing listing.
            return nil
        case .facebook:
            // A Facebook listing gives an offer, not a sale. `meetupsEndDay` handles it.
            return nil
        }
    }

    /// The chance each day that a fixed-price listing sells, before demand. `ratio`: the price over the market price.
    static func listingChance(_ channel: Listing.Channel, ratio: Double, slab: Bool, sealed: Bool) -> Double {
        if channel == .tcgplayer { return 0.30 * exp(-(ratio / 0.95 - 1) * 35) }
        return (slab || sealed ? 0.14 : 0.10) * exp(-(ratio - 1) * 8)
    }

    /// Finishes a sale from a listing. A fake may come back to bite later (docs/14, Consequences).
    func completeSale(name: String, listing: Listing, price: Double, sealed: Bool, paid: Double?, fake: FakeTier? = nil,
                              known: Bool = false, card: OwnedCard? = nil, sealedItem: SealedItem? = nil, lot: Lot? = nil,
                              slab: Bool = false, overstated: Bool = false) -> String {
        // The items that sold, for a P&L challenge: the card, the sealed item, or every item of a lot.
        var ids = [card?.id, sealedItem?.id].compactMap { $0 }
        var markets: [UUID: Double]?
        if let lot {
            let items = (lot.raw + lot.slabs).map { ($0.id, $0.market) } + lot.sealed.map { ($0.id, market(of: $0)) }
            ids += items.map(\.0)
            markets = Dictionary(items, uniquingKeysWith: { a, _ in a })
        }
        // A booster box or bigger ships in a box. With none in hand, it ships in a mailer (docs/57).
        let plan = listing.channel.ships ? boxPlan(sealedItem) : (box: nil, unboxed: false)
        let line = completeSaleNow(name: name, channel: listing.channel, price: price, sealed: sealed, insured: listing.insured,
                                   paid: paid, slab: slab, overstated: overstated, ids: ids, markets: markets, holder: card?.holder,
                                   box: plan.box)
        if let fake {
            recordBadSale(item: name, channel: listing.channel.rawValue, price: price, fake: fake, known: known,
                          refunds: listing.channel.refundsFakes, sealed: sealed)
        } else if !overstated, listing.overstatedCondition != true, price >= Balance.fairDealMinPrice {
            // A clean online sale is good feedback, and good feedback is reputation (docs/21).
            addReputation(Balance.onlineSaleReputation)
        }
        scheduleSaleProblems(name: name, channel: listing.channel, price: price, insured: listing.insured,
                             overstated: overstated || listing.overstatedCondition == true, card: card, sealed: sealedItem, lot: lot,
                             unboxed: plan.unboxed)
        return line
    }

    /// Takes the money for a sale on a channel, less its fees and shipping. Returns the line for the report.
    /// `paid` is what the player paid for the item, for the receipt. Nil for a pulled card.
    /// `method`: how the buyer paid, for a sale face to face. Nil: an online or shop sale, which is not cash.
    func completeSaleNow(name: String, channel: Listing.Channel, price: Double, sealed: Bool, insured: Bool, paid: Double?,
                         slab: Bool = false, overstated: Bool = false, ids: [UUID] = [], markets: [UUID: Double]? = nil,
                         method: PaymentMethod? = nil, holder: CardHolder? = nil, box: SupplyItem? = nil) -> String {
        let costs = saleCosts(price: price, channel: channel, sealed: sealed, insured: insured)
        let net = price + costs.shippingPaid - costs.fees - costs.shipping - costs.insurance
        addLedger(net, .sale, "\(name) · \(channel.rawValue) · sold \(money(price))", cash: method?.isCash ?? false)
        // eBay, TCGplayer, and Facebook are outside reseller channels. Lots sell through this path too.
        addReceipt(name: name, venue: channel.rawValue, price: price, net: net, paid: paid, overstated: overstated, ids: ids,
                   markets: markets, offShelf: [.ebay, .ebayAuction, .tcgplayer, .facebook].contains(channel))
        noteDemand(name, channel: channel)
        // The shipping desk packs store stock with the store's own supplies, never late (Model/StoreUpgrades.swift).
        let rushed = !shipFromDesk && channel.ships && useShippingSupplies(name: name, price: price, slab: slab, sealed: sealed, holder: holder, box: box) > 0
        let late = noteSellerSale(channel, rushed: rushed, neverLate: shipFromDesk)
        if channel.ships {
            // The set of the item, when it is still in the inventory, is the buyer's interest.
            let slug = ids.first.flatMap { id in
                card(id)?.setSlug ?? data.sealed.first { $0.id == id }?.setSlug
            }
            packBusinessCard(setSlug: slug)
        }
        notePlatformSale(channel: channel, price: price)
        let after = channel.ships ? "after fees and shipping" : "in cash"
        let lateNote = !late ? "" : rushed ? " It shipped late, because you had to buy supplies at the last moment." : " It shipped late."
        return "Sold \(name) on \(channel.rawValue) for \(money(price)). You got \(money(net)) \(after).\(lateNote)"
    }

    // MARK: - Saving

    /// Asks for a save. Many changes in a short time make one write.
    func save() {
        // The fake guard runs on every change, so a fake that the player's checks catch never sells by accident.
        applyFakeReadings()
        noteBoughtCards()
        guard pendingSave == nil else { return }
        pendingSave = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Balance.saveDelay))
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    /// Writes the save now, off the main thread. The file is compressed JSON.
    func saveNow() {
        pendingSave?.cancel()
        pendingSave = nil
        fillStartPrices()
        // The visit that runs now goes into the save, so a quit can resume it (docs/40-resume-events.md).
        if let event = activeEvent { data.activeEvent = event.snapshot() }
        if let stream = activeStream, !stream.ended { data.activeStream = stream.snapshot() }
        let snapshot = data
        let url = url
        Self.saveQueue.async {
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            guard let json = try? JSONEncoder().encode(snapshot),
                  let packed = try? (json as NSData).compressed(using: .lzfse) else { return }
            try? (packed as Data).write(to: url, options: .atomic)
        }
    }

    #if DEBUG
    /// The file of this store. Verify mode loads it again to act as a relaunch.
    var saveFile: URL { url }

    /// Waits until each save that `saveNow` asked for is on disk.
    static func flushSaves() { saveQueue.sync {} }
    #endif

    /// The JSON of a save file. The file is compressed JSON, or the old plain JSON.
    nonisolated static func saveJSON(_ file: Data) -> Data {
        (try? (file as NSData).decompressed(using: .lzfse) as Data) ?? file
    }

    /// Removes old history at End Day, once a week. Taxes and business loans read at most 91 days of the ledger.
    func trimHistory() {
        guard data.day % 7 == 0 else { return }
        let ledgerStart = data.day - Balance.ledgerKeepDays
        data.archivedSales += data.ledger.reduce(0) {
            $1.day < ledgerStart && !$1.pending && $1.category == .sale && $1.amount > 0 ? $0 + $1.amount : $0
        }
        data.ledger.removeAll { $0.day < ledgerStart && !$0.pending }
        let activityStart = data.day - Balance.activityKeepDays
        data.activity.removeAll { $0.day < activityStart }
        if data.social.posts.count > Balance.postsKept {
            let old = data.social.posts.count - Balance.postsKept
            let open = data.social.posts.prefix(old).filter { if case .open = $0.sale { return true }; return false }
            data.social.posts = open + data.social.posts.suffix(Balance.postsKept)
        }
    }
}
