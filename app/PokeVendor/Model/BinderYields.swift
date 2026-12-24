import Foundation

// What a completed theme binder gives, on top of its reputation and followers (docs/WHOLE_GAME_EXPANSION_PLAN.md, section
// I.1). The player picks one yield for each completed binder: the window gallery, a title, or a collector who buys spares.
// The cards of the binder stay locked in it (decision 13).

enum BinderYield: String, Codable, CaseIterable, Identifiable {
    case gallery, title, collector
    var id: String { rawValue }

    var label: String {
        switch self {
        case .gallery: "Show it in the window gallery"
        case .title: "Take a title"
        case .collector: "Meet a collector of this theme"
        }
    }

    var detail: String {
        switch self {
        case .gallery: "The window of your store shows the binder. It brings \(Int(Balance.galleryPull * 100))% more collectors, kids, or players. It needs the window gallery."
        case .title: "A title on your business card and on the hub."
        case .collector: "They pay \(Int(Balance.themeFanPay * 100))% of market for spare cards of this theme."
        }
    }
}

struct GalleryState: Codable, Hashable {
    /// The yield of each completed theme binder, by theme key.
    var yields: [String: BinderYield] = [:]
    /// The collector of a theme: the contact ID, by theme key.
    var fans: [String: String] = [:]
    /// The binder in the window, and the customers that it brings.
    var display: String?
    var pull = CustomerType.collectors
    /// The days that a completed binder was in the window.
    var displayDays = 0
    /// The titles that the player has, and the one on the card.
    var titles: [String] = []
    var title: String?
    /// The spares that each collector bought in the last days.
    var fanSales: [Int] = []
}

extension Balance {
    static let galleryPull = 0.05
    static let galleryPulls: [CustomerType] = [.collectors, .kids, .players]
    static let themeFanPay = 1.10
    /// The collectors buy this many spares in 7 days.
    static let themeFanWeek = 3
}

@MainActor
extension GameStore {
    // MARK: - Titles

    func addTitle(_ title: String) {
        guard !data.gallery.titles.contains(title) else { return }
        data.gallery.titles.append(title)
        data.gallery.title = title
        log("You have a new title: \(title).")
    }

    func showTitle(_ title: String?) {
        data.gallery.title = title
        save()
    }

    // MARK: - The yield of a binder

    /// The theme binder is full now, and it was completed.
    func isThemeComplete(_ key: String) -> Bool { isThemeBinderCompleted(key) && themeBinderProgress(key)?.complete == true }

    func canPickYield(_ key: String, _ yield: BinderYield) -> Bool {
        guard isThemeComplete(key) else { return false }
        // The collector is a person: that pick stays. The title and the window can change places.
        return data.gallery.yields[key] != yield && data.gallery.yields[key] != .collector
    }

    @discardableResult
    func pickYield(_ key: String, _ yield: BinderYield) -> Bool {
        guard canPickYield(key, yield) else { return false }
        let old = data.gallery.yields[key]
        data.gallery.yields[key] = yield
        let title = "Master of \(key)"
        if old == .title {
            data.gallery.titles.removeAll { $0 == title }
            if data.gallery.title == title { data.gallery.title = data.gallery.titles.last }
        }
        if old == .gallery, data.gallery.display == key { data.gallery.display = nil }
        switch yield {
        case .gallery: if data.gallery.display == nil, data.cardStore?.has(.windowGallery) == true { data.gallery.display = key }
        case .title: addTitle(title)
        case .collector: meetThemeFan(key)
        }
        save()
        return true
    }

    // MARK: - The window

    /// The binder in the window now: the store has the gallery, and the binder is still complete.
    var galleryBinder: String? {
        guard data.cardStore?.has(.windowGallery) == true, let key = data.gallery.display, data.gallery.yields[key] == .gallery, isThemeComplete(key) else { return nil }
        return key
    }

    func setGallery(_ key: String?, pull: CustomerType? = nil) {
        if let key, data.gallery.yields[key] != .gallery { return }
        data.gallery.display = key
        if let pull, Balance.galleryPulls.contains(pull) { data.gallery.pull = pull }
        save()
    }

    /// What the window adds to the customer mix.
    var galleryMix: [CustomerType: Double] { galleryBinder == nil ? [:] : [data.gallery.pull: Balance.galleryPull] }

    /// End Day: the days with a completed binder in the window, for the capstone chapter.
    func galleryEndDay() {
        if galleryBinder != nil { data.gallery.displayDays += 1 }
        let from = data.day - 7
        data.gallery.fanSales.removeAll { $0 <= from }
    }

    // MARK: - The collector

    private func meetThemeFan(_ key: String) {
        guard let theme = BinderTheme(rawValue: key) else { return }
        let taken = Set(data.contacts.map(\.name))
        let name = ["Ines Calder", "Noah Whitlock", "Mira Sato", "Felix Arden", "June Okoro", "Theo Marsh", "Lena Brandt", "Omar Reyes", "Ada Finch"]
            .first { !taken.contains($0) } ?? "Collector of \(key)"
        // A full contact book can block the usual way, so this contact goes in directly.
        let id = promote(name: name, kind: .buyer, interest: theme.sets.first.map { .set($0) }, points: 40) ?? data.contacts.first { $0.name == name }?.id
        guard let id else { return }
        register(id)
        data.gallery.fans[key] = id
        log("\(name) saw your \(key) binder. They pay \(Int(Balance.themeFanPay * 100))% of market for your spares.")
    }

    func themeFan(_ key: String) -> Contact? { contact(data.gallery.fans[key]) }

    /// The spare cards that the collector of a theme wants: free, in hand, real, and of the theme.
    func fanCards(_ key: String) -> [OwnedCard] {
        guard themeFan(key) != nil, let theme = BinderTheme(rawValue: key) else { return [] }
        return (data.raw + data.slabs).filter { $0.status == nil && !$0.setAside && !$0.isKnownFake && !$0.isMissing && $0.fromStore != true && theme.fits($0.print) }
            .sorted { $0.market > $1.market }
    }

    func fanPrice(_ card: OwnedCard) -> Double { Money.dealRound(card.market * Balance.themeFanPay) }

    /// Why the collectors buy nothing now, or nil.
    var fanBlock: String? {
        data.gallery.fanSales.count >= Balance.themeFanWeek ? "They bought \(Balance.themeFanWeek) cards this week. Ask again later." : nil
    }

    @discardableResult
    func sellToFan(_ cardID: UUID, theme key: String) -> Bool {
        guard fanBlock == nil, let fan = themeFan(key), let card = fanCards(key).first(where: { $0.id == cardID }) else { return false }
        let price = fanPrice(card), name = card.print.name + (card.grade.map { " " + $0.label } ?? "")
        registerPokedex()
        data.raw.removeAll { $0.id == cardID }
        data.slabs.removeAll { $0.id == cardID }
        data.gallery.fanSales.append(data.day)
        addLedger(price, .sale, "\(name) · \(fan.name)", cash: true)
        addReceipt(name: name, venue: fan.name, price: price, net: price, paid: card.paid, ids: [cardID])
        if let fake = card.fake { recordBadSale(item: name, channel: fan.name, price: price, fake: fake, known: false, refunds: false, contactID: fan.id) }
        recordDeal(fan.id, what: "Sold them \(name)", price: price, market: card.market, slug: card.setSlug, playerSells: true)
        log("\(fan.name) bought your \(name) for \(money(price)).", cash: price)
        save()
        return true
    }
}
