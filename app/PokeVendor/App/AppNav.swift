import SwiftUI
import Observation

enum AppRoute: Hashable {
    case inventory(InventoryTab)
    /// Inventory on a tab, with one filter on, on the personal side (the hub's In progress chips).
    case inventoryFiltered(InventoryTab, InventoryFilter)
    /// The PC, the master sets, the showcase, and the bulk (docs/66, Part 2).
    case collection
    /// The set poll and the counter asks of the store (docs/66, Part 7).
    case setPoll
    /// The raw cards that could grade a PSA 10 (Inventory/GradeFinderView.swift).
    case gradeFinder
    /// The orders at the graders (Inventory/GradingOrderViews.swift).
    case gradingOrders
    case wallet
    /// Finances on the Store side (the wages alert).
    case walletStore
    /// The marketing channels of the store (Hub/BusinessView.swift).
    case marketing
    case activity
    case buy
    case buyLocal
    case social
    case store(Storefront)
    case shop(LocalStore)
    case card(UUID)
    case sealed(UUID)
    case bulk(UUID)
    case calendar
    case show(UUID)
    case contacts
    case opportunity(UUID)
    case settings
    /// The balance values that the player can tune (Hub/HouseRulesView.swift).
    case houseRules
    /// The pricing doctrine (Hub/PricingViews.swift).
    case pricing
    case job
    case upgrades
    case wholesale
    case chainSites
    case mysteryShop
    case packDrops
    case packDrop(UUID)
    case chaseBoard
    case caseSplits
    case cardStore
    case supplies
    case loans
    case market
    case goals
    /// The milestone chapters, and a summary screen of one (Hub/ChapterViews.swift).
    case chapters
    case chapterSummary(Chapter.ID)
    case messages
    /// Everything that waits for the player (Hub/InboxView.swift).
    case inbox
    case vending
    case masterSet(String)
    case pokemonBinder(Int)
    case themeBinder(String)
    /// The empty slots of one binder, or of all of them (Inventory/HuntViews.swift).
    case huntList(BinderRef?)
    case shipQueue
    case breaks
    case breakBoard
    case breakCreate
    case hostedBreak(UUID)
    case boardBreak(UUID)
    case callouts
    case auctions
    case storage
    /// The back room of the player's store (Hub/BackRoomView.swift).
    case backRoom
    case business
    /// Go: where the player can go now (Hub/GoView.swift).
    case go
    /// The rented showcases and the booth (Hub/RentalViews.swift).
    case rentals
    /// The car, the bus, and the cars for sale (Hub/CarView.swift).
    case car
    /// Checking, bank savings, and the HYSA (Hub/BankView.swift).
    case bank
    /// The player's market calls (Social/MarketCallsView.swift).
    case marketCalls
    /// The sponsor directory, and one company of it (Social/SponsorDirectoryView.swift).
    case sponsors
    case sponsor(String)
    /// The influencer directory, one influencer of it, and the network graph (Social/InfluencerViews.swift).
    case influencers
    case influencer(String)
    case network
    /// The news of the creators (Social/InfluencerAmbientViews.swift).
    case worldNews
    /// The Pack Studio, one draft, one run, and the Trust Score (Inventory/PackStudioViews.swift).
    case packStudio
    case packBuilder(UUID)
    case packRunDetail(UUID)
    case packTrust
}

/// The store run cover. The run itself is in the save (`GameData.activeStoreRun`).
struct StoreRunSession: Identifiable {
    let id = UUID()
}

struct ShowDaySession: Identifiable {
    let id = UUID()
    /// The session is built once, here. A view init runs each time the hub body runs, so it must not build one.
    let session: ShowSession

    @MainActor init(show: CardShow, store: GameStore) {
        session = ShowSession(show: show, store: store)
    }
}

struct RipSession: Identifiable {
    let id = UUID()
    let items: [SealedItem]
    /// Hits only: one swipe opens every pack, and the stack holds only the hit slots (docs/18, Hits only).
    var hitsOnly = false
    /// Record & Rip: the series that the rip is filmed for (docs/32-short-form-video.md, Record & Rip).
    var recording: [SeriesFormat] = []
    /// The master set challenge that the rip is filmed for, when several run (docs/60-master-set-challenges.md).
    var challengeID: UUID?
    /// A Rip & Ship rip: the rip ID that the order holds, and the order. Every card goes to the buyer.
    var ripID = UUID()
    var shipOrder: RipShipOrder?
    /// A rip on a live stream: the viewers when it starts. The rip screen shows the live layer (RipView+Live.swift).
    var live: LiveRip?
    /// The rip's model. The first RipView init builds it, and each later init uses it again. A view init runs each
    /// time the parent body runs, so a model built in the init would be a new rip each time.
    let model = RipModelBox()
}

/// A rip on a live stream, for the live layer of the rip screen. It is only a look: it changes no number.
struct LiveRip {
    let viewers: Int
}

/// Holds a rip's model for its `RipSession`.
final class RipModelBox {
    var model: RipModel?
}

/// A meet, league night, a garage or estate sale, or an opportunity, in the show day screen.
struct EncounterSession: Identifiable {
    let id = UUID()
    let session: ShowSession
}

/// The card auction cover. The auction itself is in the save (`GameData.liveAuction`).
struct AuctionCover: Identifiable {
    let id = UUID()
}

/// A live stream, in its own cover.
struct StreamCover: Identifiable {
    let id = UUID()
    let session: StreamSession
}

/// The navigation path and the rip cover, shared by every screen.
@MainActor @Observable
final class AppNav {
    /// A push while a zoom source is armed zooms out of that source, also through a plain `path.append`. A pop drops the
    /// zoom records of the routes that left.
    var path: [AppRoute] = [] {
        didSet {
            if path.count > oldValue.count, let last = path.last, zoomed[last] == nil, let source = armed {
                zoomed[last] = source
                armed = nil
            } else if path.count < oldValue.count {
                zoomed = zoomed.filter { path.contains($0.key) }
            }
        }
    }
    // Each cover takes the armed zoom source when it opens (`takeCoverZoom`).
    var rip: RipSession? { didSet { takeCoverZoom(opened: oldValue == nil && rip != nil) } }
    var auction: AuctionCover? { didSet { takeCoverZoom(opened: oldValue == nil && auction != nil) } }
    var storeRun: StoreRunSession? { didSet { takeCoverZoom(opened: oldValue == nil && storeRun != nil) } }
    var showDay: ShowDaySession? { didSet { takeCoverZoom(opened: oldValue == nil && showDay != nil) } }
    var encounter: EncounterSession? { didSet { takeCoverZoom(opened: oldValue == nil && encounter != nil) } }
    var stream: StreamCover? { didSet { takeCoverZoom(opened: oldValue == nil && stream != nil) } }
    #if DEBUG
    /// A sheet and a cover that a launch argument opens with no taps (Hub/UIFixtures.swift).
    var debugSheet: DebugSheet?
    var debugCover: DebugCover?
    #endif
    /// The hub reopened the visit from the save at launch (docs/40-resume-events.md).
    var launchResumeDone = false

    /// The routes on the path that a zoom source pushed, with the ID of that source. Their page zooms out of the source,
    /// and back into it on the way back. A route that another tap pushed slides in as usual.
    var zoomed: [AppRoute: AnyHashable] = [:]
    /// The zoom source of the open cover. It stays until the next cover opens, so the cover zooms back into it.
    private(set) var coverZoom: AnyHashable?
    /// The source of the tap that runs now (`ZoomButton`). The next page or cover takes it. It clears on the next turn
    /// of the main actor, so a tap that opens nothing leaves nothing behind.
    @ObservationIgnored private var armed: AnyHashable?

    /// The tap that runs now came from this zoom source.
    func arm(_ id: AnyHashable) {
        guard !Anim.reduced else { return }
        armed = id
        Task { @MainActor [weak self] in self?.armed = nil }
    }

    /// Opens a route. It zooms out of `from`, or out of the armed source, or out of the route's own source
    /// (`zoomSource(_:)`). With Reduce Motion it slides in as usual.
    func zoom(to route: AppRoute, from: AnyHashable? = nil) {
        if !Anim.reduced { zoomed[route] = from ?? armed ?? AnyHashable(route) }
        armed = nil
        path.append(route)
    }

    private func takeCoverZoom(opened: Bool) {
        guard opened else { return }
        coverZoom = armed
        armed = nil
    }

    /// A rip from a `ZoomButton` (a rip tile) zooms out of it, through the armed source.
    func startRip(_ items: [SealedItem], hitsOnly: Bool = false, recording: [SeriesFormat] = [], challengeID: UUID? = nil, wheel: Bool? = nil,
                  ripID: UUID = UUID()) {
        // A closed case opens first (Model/Cases.swift). It never goes into a rip.
        let items = items.filter { !$0.isCase }
        guard !items.isEmpty else { return }
        // A rip for a wheel series is always Hits only (docs/59-wheel-challenges.md). A rip with no recording, or a rip
        // for the P&L challenge only, is Hits only when the player picks it. Other recorded rips are not.
        let wheel = wheel ?? recording.contains { $0 == .pokedex || $0 == .masterSet }
        rip = RipSession(items: items, hitsOnly: wheel || (hitsOnly && recording.allSatisfy { $0 == .pnl }), recording: recording,
                         challengeID: challengeID, ripID: ripID)
    }
}

extension EnvironmentValues {
    /// The namespace that pairs a zoom source with its page. The navigation stack of the hub sets it.
    @Entry var zoomSpace: Namespace.ID?
}

extension View {
    /// Marks a tile or a row as the place that its route's page zooms out of (`AppNav.zoom(to:)`).
    func zoomSource(_ route: AppRoute) -> some View {
        modifier(ZoomSource(id: AnyHashable(route)))
    }

    /// Marks a view as a zoom source with its own ID, for example a rip tile (`AppNav.arm`, `AppNav.zoom(to:from:)`).
    func zoomSource<ID: Hashable>(id: ID) -> some View {
        modifier(ZoomSource(id: AnyHashable(id)))
    }

    /// A cover that zooms out of the source `id`. Nil: the cover slides up as usual.
    func zoomCover(from id: AnyHashable?) -> some View {
        modifier(ZoomCover(id: id))
    }

    /// Every destination in the app.
    func appDestinations() -> some View {
        navigationDestination(for: AppRoute.self) { route in
            destination(route).modifier(ZoomPage(route: route))
        }
    }
}

private struct ZoomSource: ViewModifier {
    let id: AnyHashable
    @Environment(\.zoomSpace) private var space

    func body(content: Content) -> some View {
        if let space {
            content.matchedTransitionSource(id: id, in: space)
        } else {
            content
        }
    }
}

/// A page zooms out of its source only when a zoom source pushed it. The choice holds while the page is on the path,
/// so the page zooms back into the same source.
private struct ZoomPage: ViewModifier {
    let route: AppRoute
    @Environment(AppNav.self) private var nav
    @Environment(\.zoomSpace) private var space

    func body(content: Content) -> some View {
        if let space, let source = nav.zoomed[route] {
            content.navigationTransition(.zoom(sourceID: source, in: space))
        } else {
            content
        }
    }
}

private struct ZoomCover: ViewModifier {
    let id: AnyHashable?
    @Environment(\.zoomSpace) private var space

    func body(content: Content) -> some View {
        if let space, let id {
            content.navigationTransition(.zoom(sourceID: id, in: space))
        } else {
            content
        }
    }
}

/// A button that is its own zoom source. A tap arms its source, then runs the action, so a page or a cover that the
/// action opens zooms out of the button. Use `ZoomLink` to open a route.
struct ZoomButton<Label: View>: View {
    @Environment(AppNav.self) private var nav
    let action: () -> Void
    let label: Label
    /// The button's own source ID, so two buttons on one screen can open the same page.
    @State private var source = UUID()

    init(action: @escaping () -> Void, @ViewBuilder label: () -> Label) {
        self.action = action
        self.label = label()
    }

    var body: some View {
        Button {
            nav.arm(source)
            action()
        } label: {
            label
        }
        .zoomSource(id: source)
    }
}

/// A button that opens a route with the zoom out of the button.
struct ZoomLink<Label: View>: View {
    @Environment(AppNav.self) private var nav
    let route: AppRoute
    let label: Label

    init(to route: AppRoute, @ViewBuilder label: () -> Label) {
        self.route = route
        self.label = label()
    }

    var body: some View {
        ZoomButton(action: { nav.zoom(to: route) }) { label }
    }
}

/// The page of each route.
@MainActor @ViewBuilder
private func destination(_ route: AppRoute) -> some View {
    Group {
        switch route {
        // Bulk lives in the Collection now (docs/66, Part 2).
        case .inventory(.bulk): CollectionView(start: .bulk)
        case .inventory(let tab): InventoryView(startTab: tab)
        case .inventoryFiltered(let tab, let filter): InventoryView(startTab: tab, filter: filter)
        case .collection: CollectionView()
        case .setPoll: SetPollView()
        case .gradeFinder: GradeFinderView()
        case .gradingOrders: GradingOrdersView()
        case .chapters: ChaptersView()
        case .chapterSummary(let id): ChapterSummaryView(id: id)
        case .wallet: WalletView()
        case .walletStore: WalletView(startOnStore: true)
        case .marketing: MarketingView()
        case .activity: ActivityView()
        case .market: MarketView()
        case .vending: VendingView()
        case .goals: GoalsView()
        case .messages: MessagesView()
        case .inbox: InboxView()
        case .buy: BuyView()
        case .buyLocal: BuyView(local: true)
        case .social: SocialHubView()
        case .store(let store): StoreView(store: store)
        case .shop(let shop): ShopView(shop: shop)
        case .card(let id): CardDetailView(id: id)
        case .sealed(let id): SealedDetailView(id: id)
        case .bulk(let id): BulkDetailView(id: id)
        case .masterSet(let slug): MasterSetDetailView(slug: slug)
        case .pokemonBinder(let dex): PokemonBinderView(ref: .pokemon(dex))
        case .themeBinder(let key): PokemonBinderView(ref: .theme(key))
        case .huntList(let ref): HuntListView(ref: ref)
        case .calendar: CalendarView()
        case .show(let id): ShowDetailView(id: id)
        case .contacts: ContactsView()
        case .opportunity(let id): OpportunityView(id: id)
        case .settings: SettingsView()
        case .houseRules: HouseRulesView()
        case .pricing: PricingView()
        case .job: JobView()
        case .upgrades: UpgradesView()
        case .wholesale: WholesaleView()
        case .chainSites: ChainSitesView()
        case .mysteryShop: MysteryShopView()
        case .packDrops: PackDropsView()
        case .chaseBoard: ChaseBoardView()
        case .packDrop(let id): PackDetailView(runID: id)
        case .caseSplits: CaseSplitsView()
        case .cardStore: CardStoreView()
        case .supplies: SuppliesView()
        case .loans: LoansView()
        case .shipQueue: ShipQueueView()
        case .breaks: BreaksView()
        case .breakBoard: BreakBoardView()
        case .breakCreate: BreakCreateView()
        case .hostedBreak(let id): HostedBreakView(id: id)
        case .boardBreak(let id): BoardBreakView(id: id)
        case .callouts: CalloutsView()
        case .marketCalls: MarketCallsView()
        case .sponsors: SponsorDirectoryView()
        case .sponsor(let id): SponsorDetailView(id: id)
        case .influencers: InfluencerDirectoryView()
        case .influencer(let id): InfluencerDetailView(id: id)
        case .network: NetworkView()
        case .worldNews: WorldNewsView()
        case .packStudio: PackStudioView()
        case .packBuilder(let id): PackBuilderView(packID: id)
        case .packRunDetail(let id): PackRunView(packID: id)
        case .packTrust: TrustView()
        case .auctions: AuctionsView()
        case .storage: StorageView()
        case .backRoom: BackRoomView()
        case .rentals: RentalsView()
        case .business: BusinessView()
        case .go: GoView()
        case .car: CarView()
        case .bank: BankView()
        }
    }
}
