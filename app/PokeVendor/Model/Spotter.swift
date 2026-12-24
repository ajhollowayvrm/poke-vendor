import Foundation

// The spotter (docs/20-card-shows.md, A spotter on the floor): a person who walks the floor of a card show once, at the
// start of the show day, and marks the vendors with stock that matches the filters of the player. The spotter only
// points. The player looks, haggles, and buys.

extension Balance {
    /// The spotter's fee for one show day, and for one day of a small show.
    static let spotterFee = 40.0
    static let spotterSmallFee = 20.0
    /// The full-time retainer covers every show day for this many days.
    static let spotterRetainer = 240.0
    static let spotterRetainerDays = 28
    /// The steps of the filter editor.
    static let spotterUnderRange = 0...50
    static let spotterUnderStep = 5
    static let spotterPriceSteps: [Double] = [0, 1, 5, 10, 25, 50, 75, 100, 150, 200, 300, 500, 750, 1_000, 1_500, 2_500, 5_000, 10_000]
    static let spotterSavingsSteps: [Double] = [0, 1, 2, 5, 10, 15, 20, 25, 50, 75, 100, 150, 200, 300, 500, 1_000]

    static func spotterFee(_ size: ShowSize) -> Double { size == .small ? spotterSmallFee : spotterFee }
}

/// What the player asks the spotter to look for. An item must pass every filter. The one exception is `errorsAnyPrice`.
struct SpotterFilters: Codable, Hashable {
    /// The least percent under market.
    var under = 15
    var minPrice = 0.0
    /// Nil: no limit.
    var maxPrice: Double?
    /// The least dollars under market. 0: off.
    var minSavings = 5.0
    var raws = true
    var slabs = true
    var sealed = true
    var vintage = true
    var older = true
    var modern = true
    /// Raw cards below Near Mint. They count against the price of their condition.
    var worn = true
    /// Flags error prints, with the player's Error card guide or without it.
    var errors = true
    /// An error print does not need to pass the price filters: percent, price range, and savings.
    var errorsAnyPrice = true
    var mystery = false

    /// The kinds of stock. The editor keeps at least one on.
    static var kinds: [WritableKeyPath<SpotterFilters, Bool>] { [\.raws, \.slabs, \.sealed] }
    static var eras: [WritableKeyPath<SpotterFilters, Bool>] { [\.vintage, \.older, \.modern] }

    /// Changes one toggle of a group. The last toggle that is on stays on.
    mutating func set(_ key: WritableKeyPath<SpotterFilters, Bool>, _ on: Bool, in group: [WritableKeyPath<SpotterFilters, Bool>]) {
        guard on || group.contains(where: { $0 != key && self[keyPath: $0] }) else { return }
        self[keyPath: key] = on
    }

    /// The minimum never passes the maximum: a change of one side pushes the other side.
    mutating func setMinPrice(_ value: Double) {
        minPrice = max(0, value)
        if let top = maxPrice, top < minPrice { maxPrice = minPrice }
    }

    mutating func setMaxPrice(_ value: Double?) {
        maxPrice = value.map { max(0, $0) }
        if let top = maxPrice, top < minPrice { minPrice = top }
    }

    /// The one shared test of the filters: the mark of an item that passes, or nil.
    @MainActor
    func mark(_ item: VendorItem, at vendorID: UUID) -> SpotterMark? {
        // The market is the quote that the player sees on the item's row, in the condition of the card (docs/55-quotes.md).
        var market = item.seen ?? 0
        switch item.goods {
        case .single(_, let slug, let condition):
            guard raws, worn || condition.wear == .nearMint, hasEra(slug) else { return nil }
        case .slab(_, let slug, _):
            guard slabs, hasEra(slug) else { return nil }
        case .sealed(let product):
            guard sealed, hasEra(product.homeSlug) else { return nil }
        case .mystery(let pack):
            // A repack has no market. It counts against its list price.
            guard mystery, hasEra(pack.tier) else { return nil }
            market = pack.price
        }
        let deal = market > 0 && item.price <= market * (1 - Double(under) / 100) + 0.0001
            && market - item.price >= minSavings - 0.0001
            && item.price >= minPrice && item.price <= maxPrice ?? .infinity
        let error = errors && item.errorName != nil
        guard deal || (error && errorsAnyPrice) else { return nil }
        return SpotterMark(vendorID: vendorID, itemID: item.id, share: deal ? item.price / market : nil,
                           savings: deal ? market - item.price : 0, error: error)
    }

    private func hasEra(_ slug: String) -> Bool {
        if Balance.vintageSets.contains(slug) { return vintage }
        return Balance.olderSets.contains(slug) ? older : modern
    }

    private func hasEra(_ tier: MysteryPack.Tier) -> Bool {
        switch tier {
        case .modern: modern
        case .vintage: vintage
        // The slab box draws from both.
        case .slab: modern || vintage
        }
    }

    /// The filters in one line, for example "≥15% under · $10–$500 · singles, slabs, sealed".
    var brief: String {
        func list(_ parts: [(Bool, String)]) -> String { parts.filter(\.0).map(\.1).joined(separator: ", ") }
        var parts = ["≥\(under)% under"]
        if minSavings > 0 { parts.append("≥\(Self.dollars(minSavings)) off") }
        switch (minPrice, maxPrice) {
        case (0, nil): break
        case (0, let top?): parts.append("up to \(Self.dollars(top))")
        case (let low, nil): parts.append("\(Self.dollars(low)) and up")
        case (let low, let top?): parts.append("\(Self.dollars(low))–\(Self.dollars(top))")
        }
        parts.append(list([(raws, "singles"), (slabs, "slabs"), (sealed, "sealed"), (mystery, "mystery packs")]))
        if !(vintage && older && modern) { parts.append(list([(vintage, "vintage"), (older, "older"), (modern, "modern")])) }
        if raws, !worn { parts.append("Near Mint only") }
        if !errors { parts.append("no error tags") } else if !errorsAnyPrice { parts.append("errors at a deal price only") }
        return parts.joined(separator: " · ")
    }

    static func dollars(_ value: Double) -> String { value.formatted(.currency(code: "USD").precision(.fractionLength(0))) }
}

/// One item that the spotter marked, and why.
struct SpotterMark: Codable, Hashable {
    let vendorID: UUID
    let itemID: UUID
    /// The price as a share of market. Nil: the item did not pass the price filters, so it is here as an error print.
    let share: Double?
    /// The dollars under market. 0 with no share.
    let savings: Double
    let error: Bool

    /// The marks that are on these items. A group header and an aisle tab show them.
    static func on(_ items: [VendorItem], from marks: [SpotterMark]) -> [SpotterMark] {
        guard !marks.isEmpty else { return [] }
        let ids = Set(items.map(\.id))
        return marks.filter { ids.contains($0.itemID) }
    }

    static func percent(_ share: Double) -> String { "\(Int((share * 100).rounded()))% of market" }

    /// For example "Spotter: 72% of market · $18 under · error print".
    var reason: String {
        var parts: [String] = []
        if let share {
            parts.append(Self.percent(share))
            if savings >= 0.005 { parts.append("\(savings >= 5 ? SpotterFilters.dollars(savings) : money(savings)) under") }
        }
        if error { parts.append("error print") }
        return "Spotter: " + parts.joined(separator: " · ")
    }
}

/// What the spotter saw on the morning of one show day. It never changes after the pass.
struct SpotterReport: Codable, Hashable {
    /// The filters as they were at the pass.
    let filters: SpotterFilters
    let marks: [SpotterMark]

    /// The pass: every item of every table against the filters. It reads the stock and rolls nothing.
    @MainActor
    init(filters: SpotterFilters, vendors: [Vendor]) {
        self.filters = filters
        marks = vendors.flatMap { vendor in vendor.items.compactMap { filters.mark($0, at: vendor.id) } }
    }

    static func best(_ marks: [SpotterMark]) -> String {
        marks.compactMap(\.share).min().map { "best \(SpotterMark.percent($0))" } ?? "error print"
    }

    /// The line in the opening of the show day.
    var line: String {
        let tables = Set(marks.map(\.vendorID)).count
        guard tables > 0 else { return "Spotter: nothing matched your filters today" }
        return "Spotter: \(tables) vendor\(tables == 1 ? "" : "s") marked · \(Self.best(marks))"
    }
}

/// The filters, and the full-time retainer.
struct SpotterState: Codable, Hashable {
    var filters = SpotterFilters()
    /// The End Day that bills the retainer next. Nil: no full-time spotter.
    var nextBillDay: Int?
    /// The player let the spotter go: the retainer ends on `nextBillDay` with no bill.
    var ending = false
}

@MainActor
extension GameStore {
    var spotterFullTime: Bool { data.spotter.nextBillDay != nil }

    func setSpotterFilters(_ filters: SpotterFilters) {
        guard filters != data.spotter.filters else { return }
        data.spotter.filters = filters
        save()
    }

    /// Pays the spotter for one show day, from personal cash. False: the player cannot pay, and there is no charge.
    func paySpotter(for show: CardShow) -> Bool {
        let fee = Balance.spotterFee(show.size)
        guard canAfford(fee) else { return false }
        addLedger(-fee, .showFees, "Spotter · \(show.name)")
        log("You paid a spotter \(money(fee)) to walk the floor at \(show.name).", cash: -fee)
        return true
    }

    /// Hires the spotter full-time. The first 28 days are paid now.
    func hireSpotterFullTime() {
        guard !spotterFullTime, canAfford(Balance.spotterRetainer) else { return }
        addLedger(-Balance.spotterRetainer, .showFees, "Spotter retainer")
        data.spotter.nextBillDay = data.day + Balance.spotterRetainerDays
        data.spotter.ending = false
        log("Hired a spotter full-time.", cash: -Balance.spotterRetainer)
        save()
    }

    /// Lets the full-time spotter go at the end of the paid days, or takes that back.
    func endSpotterRetainer(_ end: Bool) {
        guard spotterFullTime, data.spotter.ending != end else { return }
        data.spotter.ending = end
        save()
    }

    /// End Day: bills the retainer when it is due. A player who cannot pay loses it.
    func spotterEndDay() -> [String] {
        guard let due = data.spotter.nextBillDay, data.day >= due else { return [] }
        if !data.spotter.ending, canAfford(Balance.spotterRetainer) {
            addLedger(-Balance.spotterRetainer, .showFees, "Spotter retainer")
            data.spotter.nextBillDay = data.day + Balance.spotterRetainerDays
            return ["Spotter retainer paid: \(money(Balance.spotterRetainer))."]
        }
        let line = data.spotter.ending ? "The paid days of your full-time spotter are over. The spotter is gone."
                                       : "You could not pay the spotter retainer of \(money(Balance.spotterRetainer)). It ended."
        data.spotter.nextBillDay = nil
        data.spotter.ending = false
        return [line]
    }
}

extension ShowSession {
    /// The items at a table that the spotter marked and that are still there.
    func spotterMarks(at vendor: Vendor) -> [SpotterMark] {
        guard let report = spotterReport else { return [] }
        let marks = report.marks.filter { $0.vendorID == vendor.id }
        guard !marks.isEmpty else { return [] }
        let here = Set(vendor.items.map(\.id))
        return marks.filter { here.contains($0.itemID) }
    }

    /// Why the spotter marked an item. Nil: no mark.
    func spotterReason(_ item: VendorItem) -> String? { spotterReport?.marks.first { $0.itemID == item.id }?.reason }

    /// The spotter and the paid helper together cost more than the player has. The spotter is paid first.
    var spotterCostsHelper: Bool {
        guard let show, spotterToday, !spotterDone, !store.spotterFullTime, helper == .paid else { return false }
        return !store.canAfford(Balance.spotterFee(show.size) + Balance.paidHelperFee)
    }
}
