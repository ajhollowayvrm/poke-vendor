import Foundation

/// Set files load once and stay in memory.
@MainActor
/// One set that the app has (Resources/set-index.json, tools/export/set_index.py).
struct SetInfo: Codable, Hashable {
    let slug: String
    let name: String
    let era: String
    let series: String
    let prints: Int
    /// The release date, "YYYY-MM-DD".
    let release: String?

    var year: String { release.map { String($0.prefix(4)) } ?? "" }
}

enum SetLibrary {
    private static let cache = LockedCache<String, SetData>()

    /// Every set in the game, oldest era first.
    static let index: [SetInfo] = {
        guard let url = Bundle.main.url(forResource: "set-index", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let sets = try? JSONDecoder().decode([SetInfo].self, from: data) else {
            fatalError("set-index.json is missing or not valid")
        }
        return sets
    }()

    static func info(_ slug: String) -> SetInfo? {
        slug == classicPack ? classicPackInfo : infoBySlug[slug] ?? firstPartnerInfo[slug]
    }

    /// The First Partner promo packs of 2026, one for each series. Each is a pack, not a set, as the Classic Collection
    /// pack is. Its cards are the pool of its pack product (docs/sets/first-partner-2026.md).
    static let firstPartnerPacks = ["first-partner-1", "first-partner-2", "first-partner-3"]
    private static let firstPartnerInfo: [String: SetInfo] = Dictionary(uniqueKeysWithValues:
        zip(firstPartnerPacks, ["2026-03-20", "2026-06-19", "2026-08-07"]).enumerated().map { i, pack in
            (pack.0, SetInfo(slug: pack.0, name: "First Partner Series \(i + 1)", era: "mega-evolution", series: "Mega Evolution",
                             prints: 0, release: pack.1))
        })

    /// The 3-card Classic Collection pack of the 30th Celebration Ultra-Premium Collections. It is a pack, not a set:
    /// it has no set file and no place in `index`, and its cards are cards of `classicHome` (docs/sets/30th-celebration.md).
    static let classicPack = "30th-classic-collection"
    static let classicHome = "30th-celebration"
    private static let classicPackInfo: SetInfo? = infoBySlug[classicHome].map {
        SetInfo(slug: classicPack, name: "30th Celebration Classic Collection", era: $0.era, series: $0.series, prints: 0,
                release: $0.release)
    }

    /// The set that owns the cards of a pack. Only the Classic Collection pack differs from its pack slug.
    static func cardSlug(_ pack: String) -> String { pack == classicPack ? classicHome : pack }
    private static let slugByName = Dictionary(index.map { ($0.name, $0.slug) }, uniquingKeysWith: { a, _ in a })

    /// The slug of the set with this name. Nil when no set file has the name (a Black Star promo set, for example).
    static func slug(named name: String) -> String? { slugByName[name] }
    private static let infoBySlug = Dictionary(index.map { ($0.slug, $0) }, uniquingKeysWith: { a, _ in a })

    /// Newest set first. A set with no release date goes last.
    private static let newestRank: [String: Int] = {
        let sorted = index.sorted { ($0.release ?? "") > ($1.release ?? "") }
        return Dictionary(sorted.enumerated().map { ($1.slug, $0) }, uniquingKeysWith: { a, _ in a })
    }()

    /// Groups items by their set, newest set first. The items keep their order inside each group.
    static func grouped<T>(_ items: [T], by slug: (T) -> String) -> [(slug: String, items: [T])] {
        var order: [String] = []
        var groups: [String: [T]] = [:]
        for item in items {
            let s = slug(item)
            if groups[s] == nil { order.append(s) }
            groups[s, default: []].append(item)
        }
        return order.sorted { (newestRank[$0] ?? .max, $0) < (newestRank[$1] ?? .max, $1) }.map { ($0, groups[$0] ?? []) }
    }

    /// The slugs of the sets from these eras.
    static func slugs(eras: Set<String>) -> [String] {
        index.filter { eras.contains($0.era) }.map(\.slug)
    }

    /// A 1st Edition set file: the 1st Edition run of a WOTC set (tools/export/rip_set.py --first).
    static let firstEditionSuffix = "-1st-edition"

    static func isFirstEdition(_ slug: String) -> Bool { slug.hasSuffix(firstEditionSuffix) }

    /// The 1st Edition set file of a set, when it has one.
    static func firstEdition(of slug: String) -> String? {
        let first = slug + firstEditionSuffix
        return infoBySlug[first] == nil ? nil : first
    }

    static func set(_ slug: String) -> SetData {
        cache.value(slug) { load(slug) }
    }

    private static func load(_ slug: String) -> SetData {
        if slug == classicPack { return classicPackData() }
        if firstPartnerPacks.contains(slug) { return firstPartnerData(slug) }
        var set = SetData.load(slug)
        for i in set.prints.indices {
            set.prints[i].setSlug = slug
            let p = set.prints[i]
            set.prints[i].priceKey = PriceCycle.hash(p.name, p.num, p.variant, slug)
            if let gem = set.gem, gem.count == set.prints.count { set.prints[i].gemQuality = gem[i] }
        }
        // An error print drifts with its normal print, so its key hashes the normal variant.
        for i in (set.errors ?? []).indices {
            set.errors?[i].setSlug = slug
            if let p = set.errors?[i] {
                set.errors?[i].priceKey = PriceCycle.hash(p.name, p.num, p.shownVariant, slug)
                // An error print grades as its normal print does.
                set.errors?[i].gemQuality = set.prints.first { $0.num == p.num && $0.name == p.name && $0.variant == p.shownVariant }?.gemQuality
            }
        }
        return set
    }

    /// Three different Classic Collection cards. The slug is the home set's, so prices and binders see its cards.
    private static func classicPackData() -> SetData {
        let home = set(classicHome)
        let name = "Classic Collection"
        let cards = home.slots.flatMap(\.outcomes).first { $0.name == name }?.prints ?? []
        let slot = PackSlot(name: name, count: 3, outcomes: [SlotOutcome(name: name, entry: name, odds: 1, prints: cards)])
        return SetData(slug: classicHome, name: classicPackInfo?.name ?? name, packCost: loosePack(classicPack)?.baseMarket,
                       packImage: loosePack(classicPack)?.image, slots: [slot], prints: home.prints, era: home.era,
                       series: home.series, order: [name, name, name], trick: 0, specialPacks: nil, pairs: nil, gem: home.gem)
    }

    /// Three different cards of the 9 of the series, each with the same chance. No pull odds are published. The cards are
    /// promos, so they have no set slug: they save in full, and a binder counts them as product promos.
    private static func firstPartnerData(_ slug: String) -> SetData {
        let product = loosePack(slug)
        let prints = (product?.pool ?? []).map(\.print)
        let name = "First Partner promo"
        let slot = PackSlot(name: name, count: 3, outcomes: [SlotOutcome(name: name, entry: name, odds: 1, prints: Array(prints.indices))])
        return SetData(slug: slug, name: firstPartnerInfo[slug]?.name ?? slug, packCost: product?.baseMarket,
                       packImage: product?.image, slots: [slot], prints: prints, era: "mega-evolution",
                       series: "Mega Evolution", order: [name, name, name], trick: 0, specialPacks: nil, pairs: nil, gem: nil)
    }

    /// The prints of each loaded set by number, name, and variant, for a saved print reference (`CardPrint` decoding).
    private static let printsByKey = LockedCache<String, [String: CardPrint]>()

    /// A print of a set file, or nil when the set or the print is not in the app.
    static func print(slug: String, num: String, name: String, variant: String) -> CardPrint? {
        guard info(slug) != nil else { return nil }
        let prints = printsByKey.value(slug) {
            let loaded = set(slug)
            return Dictionary((loaded.prints + (loaded.errors ?? [])).map { ($0.num + "|" + $0.name + "|" + $0.variant, $0) },
                              uniquingKeysWith: { a, _ in a })
        }
        return prints[num + "|" + name + "|" + variant]
    }

    static let catalog: [Product] = {
        guard let url = Bundle.main.url(forResource: "catalog", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let products = try? JSONDecoder().decode([Product].self, from: data) else {
            fatalError("catalog.json is missing or not valid")
        }
        return products
    }()

    /// Real case prices (tools/export/cases.py). Missing file: no real case prices, and the factor table sets them.
    static let caseListings: [String: CaseListing] = {
        guard let url = Bundle.main.url(forResource: "cases", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([CaseListing].self, from: data) else { return [:] }
        return Dictionary(list.map { ($0.product, $0) }, uniquingKeysWith: { a, _ in a })
    }()

    static func product(_ id: String?, in slug: String = "") -> Product? {
        guard let id else { return nil }
        return productsByID[id]
    }

    /// One random product of these sets (nil: the whole catalog) that passes `fits`. Each product that fits has the
    /// same chance, as with `filter(fits).randomElement()`, but `fits` runs only until one passes. Use it when `fits`
    /// reads `market`, which is slow.
    static func randomProduct(in sets: [String]? = nil, where fits: (Product) -> Bool) -> Product? {
        let candidates: [Product]
        if let sets {
            var seen: Set<String> = []
            candidates = sets.filter { seen.insert($0).inserted }.flatMap { products(homeSlug: $0) }
        } else {
            candidates = catalog
        }
        return candidates.shuffled().first(where: fits)
    }

    /// The products of a set, by the set of their first pack (`Product.homeSlug`).
    static func products(homeSlug slug: String) -> [Product] { productsBySlug[slug] ?? [] }

    private static let productsBySlug: [String: [Product]] = Dictionary(grouping: catalog, by: \.homeSlug)

    /// The catalog by product ID, for a fast lookup. With a duplicate ID, the first product wins, as in a scan.
    private static let productsByID: [String: Product] = Dictionary(catalog.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })

    /// The products that hold promo cards. A one-pack blister with a promo is not a loose pack: it breaks into its pack
    /// and its promo (docs/38-loose-packs-and-straight-buys.md).
    static let promoProductIDs: Set<String> = Set(catalog.filter { !$0.promos.isEmpty }.map(\.id))

    /// The loose booster pack product of a set, when the catalog has one.
    static func loosePack(_ slug: String) -> Product? {
        catalog.first { $0.kind == "Booster pack" && $0.packs == 1 && $0.homeSlug == slug }
    }
}

/// The cut of a card: how the border frames the art on each face (docs/10-grading.md, Cut).
/// Each value is the share of the left (or top) border, in percent, so 50 is a perfect 50/50.
struct Cut: Codable, Hashable {
    var frontLR: Int
    var frontTB: Int
    var backLR: Int
    var backTB: Int
    /// The fixed error of the player's eyeball reading on each value, from -1 to 1. It does not change, so the
    /// same card always gives the same reading.
    var eye: [Double] = (0..<4).map { _ in .random(in: -1...1) }

    /// The worse side of a value, for example 58 for 42/58.
    static func worse(_ share: Int) -> Int { max(share, 100 - share) }

    /// The centering subgrade of the front, from its worse axis. The steps follow the common grading limits:
    /// 55/45 or better is a 10.
    static func frontGrade(_ worst: Int) -> Double {
        switch worst {
        case ...55: 10
        case ...57: 9.5
        case ...60: 9
        case ...62: 8.5
        case ...65: 8
        case ...70: 7
        case ...75: 6
        default: 5
        }
    }

    /// The back allows more: 65/35 or better is a 10.
    static func backGrade(_ worst: Int) -> Double {
        switch worst {
        case ...65: 10
        case ...70: 9.5
        case ...75: 9
        case ...80: 8.5
        case ...85: 8
        case ...90: 7
        default: 6
        }
    }

    var frontGrade: Double { Self.frontGrade(max(Self.worse(frontLR), Self.worse(frontTB))) }
    var backGrade: Double { Self.backGrade(max(Self.worse(backLR), Self.worse(backTB))) }

    /// A cut from the factory. Top to bottom is less even than left to right, and the back is the least even.
    /// The spreads are fitted to the real grade populations of modern sets (docs/10-grading.md, Measured grade rates).
    static func random() -> Cut { random(widen: 1, limit: 80) }

    /// A cut with the spreads times `widen`. `limit` is the worse side of a share, so 75 is 75/25 at worst.
    static func random(widen: Double, limit: Int) -> Cut {
        func share(_ spread: Double) -> Int {
            // A normal random value (Box-Muller).
            let z = sqrt(-2 * log(Double.random(in: 0.0001..<1))) * cos(2 * .pi * Double.random(in: 0..<1))
            return max(100 - limit, min(limit, Int((50 + z * spread * widen).rounded())))
        }
        return Cut(frontLR: share(3.6), frontTB: share(5.3), backLR: share(7), backTB: share(7))
    }

    /// A cut that gives these subgrades, for a card from a save that has no cut.
    static func matching(front: Double, back: Double) -> Cut {
        func worst(_ grade: Double, _ table: (Int) -> Double) -> Int {
            let fits = (50...90).filter { table($0) == grade }
            return fits.randomElement() ?? (50...90).min { abs(table($0) - grade) < abs(table($1) - grade) } ?? 50
        }
        func pair(_ worst: Int) -> (Int, Int) {
            let other = Int.random(in: 50...worst)
            let a = Bool.random() ? worst : 100 - worst
            let b = Bool.random() ? other : 100 - other
            return Bool.random() ? (a, b) : (b, a)
        }
        let f = pair(worst(front, frontGrade))
        let b = pair(worst(back, backGrade))
        return Cut(frontLR: f.0, frontTB: f.1, backLR: b.0, backTB: b.1)
    }
}

/// What the player can read of a cut. Without a tool it is only words. The centering ruler gives numbers for the
/// front, and the centering scanner gives exact numbers for both faces (docs/09-upgrades.md).
struct CutReading {
    /// Words in place of numbers, for example "Off center".
    let words: String?
    /// The numbers for left to right and for top to bottom, for example "≈54/46".
    let lr: String
    let tb: String
    /// How far the numbers can be off, in percent. 0 is exact.
    let spread: Int
    /// For sorting by what the player can see: the worse side as read, so lower is better. 0 is unknown.
    var rank = 0

    static func front(_ cut: Cut, tool: Int) -> CutReading {
        switch tool {
        case 0: words(cut.frontLR, cut.frontTB, cut.eye[0], cut.eye[1], error: 3)
        case 1: numbers(cut.frontLR, cut.frontTB, cut.eye[0], cut.eye[1], spread: 2)
        default: numbers(cut.frontLR, cut.frontTB, 0, 0, spread: 0)
        }
    }

    /// The back cannot be read by eye: every card back looks the same.
    static func back(_ cut: Cut, tool: Int) -> CutReading {
        switch tool {
        case 0: CutReading(words: "Can't tell by eye", lr: "", tb: "", spread: 0, rank: 0)
        case 1: words(cut.backLR, cut.backTB, cut.eye[2], cut.eye[3], error: 6, back: true)
        default: numbers(cut.backLR, cut.backTB, 0, 0, spread: 0)
        }
    }

    /// The words come from the worse axis as the player sees it. A card near the line between two words can
    /// read as either one.
    private static func words(_ lr: Int, _ tb: Int, _ eyeLR: Double, _ eyeTB: Double, error: Double,
                              back: Bool = false) -> CutReading {
        let seen = max(Cut.worse(lr + Int((eyeLR * error).rounded())), Cut.worse(tb + Int((eyeTB * error).rounded())))
        // The back allows more, so its words start later.
        let shift = back ? 10 : 0
        let (text, rank) = switch seen - shift {
        case ...53: ("Looks centered", 53)
        case ...57: ("Slightly off center", 57)
        case ...63: ("Off center", 63)
        default: ("Way off center", 70)
        }
        return CutReading(words: text, lr: "", tb: "", spread: 0, rank: rank)
    }

    private static func numbers(_ lr: Int, _ tb: Int, _ eyeLR: Double, _ eyeTB: Double, spread: Int) -> CutReading {
        func guess(_ share: Int, _ eye: Double) -> Int {
            max(5, min(95, share + Int((eye * Double(spread) * 0.7).rounded())))
        }
        func text(_ g: Int) -> String { (spread == 0 ? "" : "≈") + "\(g)/\(100 - g)" }
        let a = guess(lr, eyeLR)
        let b = guess(tb, eyeTB)
        return CutReading(words: nil, lr: text(a), tb: text(b), spread: spread, rank: max(Cut.worse(a), Cut.worse(b)))
    }
}

/// The wear that anyone can see on a raw card.
enum Wear: String, CaseIterable, Codable {
    case nearMint = "Near Mint", lightlyPlayed = "Lightly Played", moderatelyPlayed = "Moderately Played"
    case heavilyPlayed = "Heavily Played", damaged = "Damaged"

    var short: String {
        switch self {
        case .nearMint: "NM"
        case .lightlyPlayed: "LP"
        case .moderatelyPlayed: "MP"
        case .heavilyPlayed: "HP"
        case .damaged: "DMG"
        }
    }

    /// What the player sees by eye. The game shows these words, not the grade names.
    var looks: String {
        switch self {
        case .nearMint: "Looks clean"
        case .lightlyPlayed: "Light wear"
        case .moderatelyPlayed: "Heavy wear"
        case .heavilyPlayed: "Very heavy wear"
        case .damaged: "Damaged"
        }
    }
}

/// The hidden condition of one card. Each value is a subgrade from 1 to 10 (docs/10-grading.md).
struct Condition: Codable, Hashable {
    var centeringFront: Double
    var centeringBack: Double
    var corners: Double
    var edges: Double
    var surface: Double
    /// The true cut. The centering subgrades come from it.
    var cut: Cut

    var centering: Double { min(centeringFront, centeringBack + 0.5) }
    var subgrades: [Double] { [centering, corners, edges, surface] }

    /// Whitening on a corner or an edge, or a scratch, shows by eye. Almost every card from a pack is Near Mint.
    var wear: Wear {
        let worst = min(corners, edges)
        if worst <= 5 || surface <= 4 { return .damaged }
        if worst <= 6 || surface <= 5 { return .heavilyPlayed }
        if worst <= 7 || surface <= 6 { return .moderatelyPlayed }
        if worst <= 8 || surface <= 7 { return .lightlyPlayed }
        return .nearMint
    }

    init(cut: Cut, corners: Double, edges: Double, surface: Double) {
        self.cut = cut
        centeringFront = cut.frontGrade
        centeringBack = cut.backGrade
        self.corners = corners
        self.edges = edges
        self.surface = surface
    }

    /// A save from an older build has no cut. It gets a cut that gives the same centering subgrades.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        centeringFront = try c.decode(Double.self, forKey: .centeringFront)
        centeringBack = try c.decode(Double.self, forKey: .centeringBack)
        corners = try c.decode(Double.self, forKey: .corners)
        edges = try c.decode(Double.self, forKey: .edges)
        surface = try c.decode(Double.self, forKey: .surface)
        cut = (try? c.decodeIfPresent(Cut.self, forKey: .cut)) ?? Cut.matching(front: centeringFront, back: centeringBack)
    }

    /// A card straight from a pack. `print` gives its quality: how easy the print is to grade. `batch` is the print batch
    /// of the box it came from. A card with no known box gets a random batch.
    /// tools/export/gem_rates.py has a copy of this formula and fits the quality to it. Change both places together.
    static func packFresh(_ print: CardPrint? = nil, batch: PrintBatch? = nil) -> Condition {
        /// The steps of a subgrade, best first. A low quality moves the share to the worse steps.
        func pick(_ table: [(chance: Double, range: ClosedRange<Double>)], tilt: Double, fixedLast: Bool) -> Double {
            var shares = table.enumerated().map { $1.chance * exp(-tilt * Double($0)) }
            if fixedLast {
                let last = table[table.count - 1].chance
                let rest = shares.dropLast().reduce(0, +)
                shares = shares.dropLast().map { $0 * (1 - last) / rest } + [last]
            }
            var roll = Double.random(in: 0..<shares.reduce(0, +))
            for (share, step) in zip(shares, table) {
                if roll < share { return (Double.random(in: step.range) * 2).rounded() / 2 }
                roll -= share
            }
            return 10
        }
        // Quality 0 is fitted to the real PSA, BGS, and CGC populations of modern sets (docs/10-grading.md, Measured grade rates).
        let wear: [(chance: Double, range: ClosedRange<Double>)] = [(0.361, 10...10), (0.426, 9.5...9.5), (0.157, 9...9), (0.040, 8.5...8.5), (0.016, 7.5...8)]
        let surface: [(chance: Double, range: ClosedRange<Double>)] = [(0.386, 10...10), (0.345, 9.5...9.5), (0.137, 9...9), (0.117, 8.5...8.5), (0.015, 7.5...8)]
        let batch = batch ?? .random()
        let quality = (print?.gemQuality ?? 0) + batch.quality
        // The last step of the corners and the edges shows as Light wear. A card from a pack looks clean, so that share stays.
        return Condition(cut: .random(widen: exp(-0.12 * quality) * batch.widen, limit: 80),
                         corners: pick(wear, tilt: quality * 0.5, fixedLast: true),
                         edges: pick(wear, tilt: quality * 0.5, fixedLast: true),
                         surface: pick(surface, tilt: quality + batch.surface, fixedLast: false))
    }

    /// A single bought from a stranger. It is a little worse on average.
    static func secondHand(_ print: CardPrint? = nil) -> Condition {
        var c = packFresh(print)
        c.corners = max(5, c.corners - Double(Int.random(in: 0...2)) * 0.5)
        c.edges = max(5, c.edges - Double(Int.random(in: 0...2)) * 0.5)
        return c
    }

    /// A single bought online. The player cannot hold it before it arrives, so its centering varies about twice as
    /// much as a second-hand card. The worst front is 75/25. Corners, edges, and surface are as in `secondHand()`.
    static func online(_ print: CardPrint? = nil) -> Condition {
        let c = secondHand(print)
        return Condition(cut: .random(widen: 2, limit: 75), corners: c.corners, edges: c.edges, surface: c.surface)
    }
}

/// The hidden print batch of a sealed product (docs/77-gem-rates-plan.md, Bad batches). Every pack of a box, and every
/// box of a case, has the same batch. The quality of each print is fitted with the batches in it, so the batches do not
/// change the average. tools/export/gem_rates.py has a copy of the values. Change both places together.
enum PrintBatch: CaseIterable {
    case normal, clean, offCenter, printLines, factoryError

    var share: Double {
        switch self {
        case .normal: 0.80
        case .clean: 0.10
        case .offCenter: 0.06
        case .printLines: 0.03
        case .factoryError: 0.01
        }
    }

    /// What the batch adds to the quality of each card.
    var quality: Double {
        switch self {
        case .normal, .offCenter, .printLines: 0
        case .clean: 1.2
        case .factoryError: -1.5
        }
    }

    /// What the batch adds to the surface only.
    var surface: Double { self == .printLines ? -2.5 : 0 }

    /// How much wider the cut varies.
    var widen: Double {
        switch self {
        case .normal, .printLines: 1
        case .clean: 0.8
        case .offCenter: 1.8
        case .factoryError: 1.6
        }
    }

    static func random() -> PrintBatch { at(.random(in: 0..<1)) }

    /// The batch of a product. The same ID always gives the same batch.
    static func of(_ id: UUID) -> PrintBatch { at(Double(PriceCycle.hash(id.uuidString, "batch") % 100_000) / 100_000) }

    private static func at(_ roll: Double) -> PrintBatch {
        var rest = roll
        for batch in allCases {
            if rest < batch.share { return batch }
            rest -= batch.share
        }
        return .normal
    }
}

struct SlabGrade: Codable, Hashable {
    let company: GradingCompany
    let grade: Double
    var blackLabel = false
    /// A CGC 10 that is Pristine, the grade above Gem Mint 10.
    var pristine = false

    init(company: GradingCompany, grade: Double, blackLabel: Bool = false, pristine: Bool = false) {
        self.company = company
        self.grade = grade
        self.blackLabel = blackLabel
        self.pristine = pristine
    }

    /// A save from an older build has no pristine flag.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        company = try c.decode(GradingCompany.self, forKey: .company)
        grade = try c.decode(Double.self, forKey: .grade)
        blackLabel = try c.decodeIfPresent(Bool.self, forKey: .blackLabel) ?? false
        pristine = try c.decodeIfPresent(Bool.self, forKey: .pristine) ?? false
    }

    var label: String {
        let number = grade == grade.rounded() ? String(Int(grade)) : String(grade)
        if blackLabel { return "\(company.rawValue) \(number) Black Label" }
        if pristine { return "\(company.rawValue) \(number) Pristine" }
        return "\(company.rawValue) \(number)"
    }

    /// The key in the set file's graded prices, for example "bgs9_5".
    var priceKey: String {
        let number = grade == grade.rounded() ? String(Int(grade)) : String(grade).replacingOccurrences(of: ".", with: "_")
        return company.rawValue.lowercased() + number
    }
}

struct Listing: Codable, Hashable {
    enum Channel: String, Codable, CaseIterable {
        case tcgplayer = "TCGplayer", ebay = "eBay", ebayAuction = "eBay auction", social = "Social"
        case whatnot = "Whatnot", facebook = "Facebook Marketplace"
        /// The store website (Upgrade.storeWebsite). The game makes this listing for each single and slab on the shelves.
        case website = "Your website"

        /// The platform refunds a buyer who got a fake (docs/14, Consequences). On the website, the card processor
        /// takes the money back from the player (a chargeback).
        var refundsFakes: Bool { self == .tcgplayer || self == .ebay || self == .ebayAuction || self == .whatnot || self == .website }
        /// The item ships. Facebook Marketplace hands over in person.
        var ships: Bool { self != .facebook }
    }

    let channel: Channel
    /// The asking price. The TCGplayer repricer can lower it.
    var price: Double
    let dayListed: Int
    var auctionEndDay: Int?
    var insured: Bool
    /// The condition the player listed a raw card at (docs/10-grading.md, Condition grades). Nil: the true condition.
    var listedWear: Wear?
    /// True when the listed condition is better than the true condition. Nil on old saves and on other listings.
    var overstatedCondition: Bool?
    /// The price the player set, before the repricer lowered it. Nil when it never did.
    var startPrice: Double?
    /// Hidden: the final price of an eBay auction, rolled when the player lists it. 0: it ends with no sale. Nil on an
    /// auction from an older build: End Day rolls it on the last day (Model/AuctionBuying.swift).
    var auctionFinal: Double?
    /// The starting bid of an eBay auction. The auction ends with no sale when the bids do not reach it. Nil: $0.99.
    var auctionStart: Double?
    /// The player typed this price, so no sweep changes it (Model/PricingDoctrine.swift).
    var locked: Bool?
}

/// The player can sell an item with no status, and an item with a listing that can come down: the sale ends the
/// listing (docs/78-sell-sealed.md). A live eBay auction cannot come down.
extension Optional where Wrapped == ItemStatus {
    var isSellable: Bool { self == nil || self?.isRemovableListing == true }
    /// The note on a sell row.
    var listedNote: String? {
        guard case .listed(let l) = self else { return nil }
        return "Listed on \(l.channel.rawValue). A sale ends the listing."
    }
}

enum ItemStatus: Codable, Hashable {
    case onTheWay(daysLeft: Int, store: Storefront)
    case atGrader(company: GradingCompany, tier: String, daysLeft: Int, ledgerID: UUID)
    /// Graded, but PSA holds the order until the player pays its bill (docs/10-grading.md, Paying PSA).
    case heldAtGrader(company: GradingCompany, billID: UUID)
    case listed(Listing)
    /// At the paid authenticator (docs/14-counterfeit-risk.md).
    case atAuthenticator(daysLeft: Int, ledgerID: UUID)
    /// On its way from a wholesaler, a case split, or back from consignment (docs/12, docs/15).
    case arriving(daysLeft: Int, from: String)
    /// In a game shop's display case on consignment (docs/15-selling.md, The local game shop).
    case consigned(Consignment)
    /// On a shelf or in a case at the player's own store (docs/22-own-store.md).
    case inStore(since: Int)
    /// At an auction house until its catalog auction (docs/15-selling.md, Auction houses).
    case atAuctionHouse(AuctionConsignment)
    /// A viewer bought this product on a Rip & Ship stream. The player must open it on that stream (Model/RipShip.swift).
    /// Loose packs and pulled cards of the product keep this status until they move to the order.
    case soldToViewer(orderID: UUID)
    /// The product of a break of the player, from the create to the rip (Model/Breaks.swift).
    case inBreak(breakID: UUID)
    /// A game shop opened this product and sold it at MSRP to a player who rips (Model/Retail.swift, `ripHereOffer`).
    /// The player must rip it. No sell, list, shelf, vend, split, or Rip & Ship path offers an item with a status.
    /// Loose packs of the product keep this status until the player rips them.
    case openedAtShop
    /// In the player's storage unit. A visit to the unit brings it home (Model/Storage.swift). It can have an online
    /// listing (`onlineListing`) while it waits there.
    case inStorage
    /// A personal item kept in the back room of the player's store (Model/StoreBackRoom.swift). It is not store stock.
    /// A day at the store moves it in and out.
    case stockroom
    /// Sold online from the storage unit. The next visit to the unit ships it. On `due` with no visit, the buyer
    /// cancels: the player pays back `refund`, and the seller rating takes a hit (Model/Storage.swift).
    case shipFromStorage(due: Int, refund: Double, channel: Listing.Channel)
    /// Set aside for the next PSA Value Bulk order (Model/PsaBox.swift). It stays home, and no sell path offers it.
    case inPsaBox
    /// In a rented showcase or booth, at the player's price (Model/RentedSpace.swift).
    case rented(RentedItem)
    /// Held to wait for a better price (Model/Hold.swift). It stays home, out of the regular tabs, and no sell path offers it.
    /// `market` is the market price on the day the hold started. `stored`: the item waits in the storage unit, not at
    /// home. Nil for an old save: at home.
    case onHold(since: Int, market: Double, stored: Bool? = nil)
    /// The prize of a social giveaway until the draw at End Day on `endDay` (Model/Giveaway.swift). It stays home, and
    /// no sell path offers it.
    case inGiveaway(endDay: Int)
    /// A card in the giveaway pile of a challenge series (Model/GiveawayPile.swift). It stays home, and no sell path
    /// offers it. The player can take it back, or give the whole pile away.
    case inGiveawayPile
    /// Escrowed in a mystery pack of the player (Model/PlayerPacks.swift). It stays home, and no sell, list, shelf,
    /// vend, lot, trade, grade, or giveaway path offers it. A sale of its unit removes it. A return or the close of
    /// the run clears the status.
    case inMysteryPool

    /// A listing that the player can take down: any listing except a running eBay auction.
    var isRemovableListing: Bool {
        if case .listed(let listing) = self { return listing.auctionEndDay == nil }
        return false
    }

    /// The tag with the time that a listing has left: "LISTED · EBAY · 2D LEFT", or "ENDING SOON" on the last day
    /// (docs/69-ui-audit.md, phase 4). The plain `tag` stays the same, because the stack key reads it.
    func tag(today: Int) -> String {
        guard case .listed(let l) = self else { return tag }
        let lastDay = l.auctionEndDay.map { $0 - 1 } ?? (l.dayListed + Balance.listingDays - 1)
        let left = lastDay - today + 1
        return tag + (left <= 1 ? " · ENDING SOON" : " · \(left)D LEFT")
    }

    var tag: String {
        switch self {
        case .onTheWay(let days, _): "ON THE WAY · \(days)D"
        case .atGrader(let company, _, let days, _): "AT \(company.rawValue) · \(days)D"
        case .heldAtGrader(let company, _): "\(company.rawValue) · UNPAID"
        case .listed(let listing): "LISTED · \(listing.channel.rawValue.uppercased())"
        case .atAuthenticator(let days, _): "AUTHENTICATING · \(days)D"
        case .arriving(let days, _): "ARRIVING · \(days)D"
        case .consigned(let c): "CONSIGNED · \(c.shop.rawValue.uppercased())"
        case .inStore: "IN YOUR STORE"
        case .atAuctionHouse(let a): "AT \(a.house.rawValue.uppercased()) · DAY \(a.auctionDay + 1)"
        case .soldToViewer: "SOLD · SHIPS TO A VIEWER"
        case .inBreak: "IN A BREAK"
        case .openedAtShop: "OPENED · RIP IT"
        case .inStorage: "IN STORAGE"
        case .stockroom: "IN THE BACK ROOM"
        case .shipFromStorage(let due, _, _): "SOLD · SHIP BY DAY \(due + 1)"
        case .inPsaBox: "FOR GRADING"
        case .rented(let r): r.spot == .booth ? "IN YOUR BOOTH" : "IN YOUR RENTED CASE"
        case .onHold(_, _, let stored): stored == true ? "ON HOLD · IN STORAGE" : "ON HOLD"
        case .inGiveaway(let end): "GIVEAWAY · DRAW DAY \(end + 1)"
        case .inGiveawayPile: "IN THE GIVEAWAY PILE"
        case .inMysteryPool: "IN A MYSTERY PACK"
        }
    }
}

/// A card in a game shop's display case, on consignment (docs/15-selling.md).
struct Consignment: Codable, Hashable {
    let shop: LocalStore
    let price: Double
    /// The shop's cut, as a share of the price.
    let cut: Double
    let dayListed: Int
    /// The day the card sells, decided when it is listed. Nil when it does not sell in the window.
    let sellDay: Int?
}

/// A single card that the player owns: raw, or in a slab when it has a grade.
struct OwnedCard: Codable, Identifiable, Hashable {
    var id = UUID()
    var print: CardPrint
    let setSlug: String
    let acquired: Date
    /// The cost basis. Nil for a card from an old pull: the opened product holds that cost (docs/08-ui-direction.md,
    /// Inventory). A new pull holds its share of the pack cost, and `pulled` is true (docs/71-financial-audit.md, B1).
    var paid: Double?
    let ripID: UUID?
    /// In the personal collection (PC). A PC card is not in the regular Inventory tabs (docs/08-ui-direction.md, The PC).
    var pc = false
    var condition = Condition.packFresh()
    var grade: SlabGrade?
    var status: ItemStatus?
    var acquiredDay = 0
    /// Hidden: the card is a fake of this tier (docs/14-counterfeit-risk.md). Optional, so old saves still load.
    var fake: FakeTier?
    /// The player knows it is a fake: a check, the tool, or a grader said so.
    var fakeKnown: Bool?
    /// A check, the tool, or a grader said it is real.
    var verified: Bool?
    /// The online listing of a card in the player's store. Only used while the status is `.inStore` (docs/22).
    var onlineListing: Listing?
    /// The locked price of the card, as a share of market. Nil: the pricing doctrine (Model/PricingDoctrine.swift).
    var shelfFactor: Double?
    /// In a master set binder (docs/08-ui-direction.md, Master sets). Optional, so old saves still load.
    var masterSet: Bool?
    /// In the binder of a Pokémon master set: the Pokédex number (Model/PokemonBinders.swift). Optional, so old saves still load.
    var dexBinder: Int?
    /// In the binder of a theme master set: the theme key (Model/ThemeBinders.swift). Optional, so old saves still load.
    var themeBinder: String?
    /// In the showcase (docs/08-ui-direction.md, The showcase). Optional, so old saves still load.
    var showcase: Bool?
    /// The price the player set for a showcase card. Nil: the default showcase price (Model/Showcase.swift).
    var showcasePrice: Double?
    /// Store stock that is out at a show or a meet. It goes back to the store when the visit ends (Model/StoreLoans.swift).
    var fromStore: Bool?
    /// Hidden: a clerk took the card from the store on this day (Model/StoreStaff.swift). It still shows in the Inventory
    /// until the stock count removes it. Every sale, listing, load, and shelf path skips it (`isMissing`).
    var missingDay: Int?
    /// A penny sleeve protects the card from handling wear. The sleeve stays on the card (docs/23-supplies.md). Nil means no.
    var sleeved: Bool?
    /// A top loader or a magnetic case on a raw card, or a slab sleeve or a slab guard on a slab (docs/56-card-protection.md).
    /// Nil means none.
    var holder: CardHolder?
    /// The last moves of the card: "Day 44 · Moved to the back room" (docs/66, Part 3). Nil: none yet.
    var trail: [String]?
    /// The market price on the start day, and the day (docs/66, Part 5). Nil until the next save sets them.
    var startMarket: Double?
    var startDay: Int?
    /// Kept for one contact (docs/70-keep-tags.md): the contact ID, the want that it fills, and the last day of the tag.
    /// The item stays in its list, but no sell, list, shelf, or trade path offers it. Optional, so old saves still load.
    var savedFor: String?
    var savedWant: UUID?
    var savedUntil: Int?
    /// True for a card that came out of a pack and holds a cost share in `paid`. Optional, so old saves still load.
    var pulled: Bool?
    /// The grading fee of the order that holds this card, for its part. It goes into `paid` when the card comes back
    /// (docs/71-financial-audit.md, B3). Optional, so old saves still load.
    var gradeFee: Double?
    /// The grading order (Model/GradingOrders.swift): the day the grades post, the days of the service, whether the grades
    /// are in, the grade that waits for the return day, and the show that the player plans for the card.
    var gradesDay: Int?
    var gradeDays: Int?
    var gradesReady: Bool?
    var postedGrade: SlabGrade?
    var showPlan: UUID?
    /// The influencer who has the card on loan, and a crack in the case of a slab (Model/CreatorExtras.swift).
    var lentTo: String?
    var caseCracked: Bool?
    /// A factory error on this copy (Model/CopyErrors.swift). Optional, so old saves still load.
    var copyError: CopyError?
    /// The product and the edition that the card came from (Model/PackEditions.swift). It does not change the stacks.
    /// Optional, so old saves still load.
    var packOrigin: PackOrigin?

    /// The save key of `pc` stays "keep", so old saves still load.
    enum CodingKeys: String, CodingKey {
        case id, print, setSlug, acquired, paid, ripID, pc = "keep", condition, grade, status, acquiredDay, fake, fakeKnown
        case verified, onlineListing, shelfFactor, masterSet, dexBinder, themeBinder, showcase, showcasePrice, fromStore, missingDay, sleeved, holder, trail, startMarket, startDay
        case savedFor, savedWant, savedUntil, pulled, gradeFee, copyError, packOrigin
        case gradesDay, gradeDays, gradesReady, postedGrade, showPlan, lentTo, caseCracked
    }

    /// A card from a pack: an old pull with no cost, or a new pull with a cost share.
    var isPulled: Bool { paid == nil || pulled == true }

    /// Adds a cost to the basis. A pulled card with no cost keeps its pulled mark.
    mutating func addCost(_ amount: Double) {
        guard amount != 0 else { return }
        if paid == nil { pulled = true }
        paid = (((paid ?? 0) + amount) * 100).rounded() / 100
    }

    /// A sleeve or a raw holder: the card takes no handling wear.
    var isProtected: Bool { sleeved == true || (holder.map { !$0.forSlab } ?? false) }
    /// The protection, for a tag: the holder, or "SLEEVED".
    var protectionTag: String? { holder?.tag ?? (sleeved == true ? "SLEEVED" : nil) }

    var isMissing: Bool { missingDay != nil }

    var isKnownFake: Bool { fake != nil && fakeKnown == true }
    var isVerified: Bool { verified == true }
    /// In a set binder.
    var inSetBinder: Bool { masterSet == true }
    /// In a set binder, a Pokémon binder, or a theme binder.
    var inMasterSet: Bool { masterSet == true || dexBinder != nil || themeBinder != nil }
    /// The Pokémon binder or the theme binder that holds the card. Nil for a set binder or no binder.
    var binderRef: BinderRef? { dexBinder.map { .pokemon($0) } ?? themeBinder.map { .theme($0) } }
    var inShowcase: Bool { showcase == true }
    /// In the PC, a master set, or the showcase: out of the regular Inventory.
    var inCollection: Bool { pc || inMasterSet || inShowcase }
    /// Kept for a contact: it stays in the regular Inventory with a tag.
    var isKept: Bool { savedFor != nil }
    /// Not for sale: in the collection, or kept for a contact. Every sell, list, shelf, and trade path skips it.
    var setAside: Bool { inCollection || isKept }
    /// The print's place in its master set: one copy of each number and variant.
    var masterKey: String { MasterSet.key(print) }

    var rawMarket: Double { print.market ?? 0 }

    /// What the card is worth to the player. A known fake is worth nothing.
    var market: Double { isKnownFake ? 0 : realMarket }

    /// The subgrades a BGS label prints. Other companies print only the overall grade.
    /// The grader's subgrades agree with the overall grade: each one is from 1 under it to 0.5 over it, in half steps.
    /// Four 10s always mean a Black Label, so any other slab with four perfect subgrades prints a 9.5 surface.
    /// The true condition stays on the card, and a crack shows it again.
    var slabSubgrades: [Double]? {
        guard let grade, grade.company == .bgs else { return nil }
        if grade.blackLabel { return [10, 10, 10, 10] }
        let low = max(1, grade.grade - 1)
        let high = min(10, grade.grade + 0.5)
        var subs = condition.subgrades.map { min(high, max(low, ($0 * 2).rounded() / 2)) }
        if subs.allSatisfy({ $0 == 10 }) { subs[3] = 9.5 }
        return subs
    }

    /// What a real copy sells for: the price a buyer who does not know pays.
    var realMarket: Double {
        guard let grade else { return market(as: condition.wear) }
        if grade.blackLabel { return print.blackLabelPrice ?? Self.fallbackGradedPrice(raw: rawMarket, grade: grade) }
        if grade.pristine { return print.cgcPristinePrice ?? Self.fallbackGradedPrice(raw: rawMarket, grade: grade) }
        if let price = print.gradedPrice(grade.priceKey) { return price }
        return Self.fallbackGradedPrice(raw: rawMarket, grade: grade)
    }

    /// A Black Label is 8 times the BGS 10 price, the median of 37 real sales, and never less than 2 times the PSA 10 price.
    static func blackLabelPrice(bgs10: Double, psa10: Double?) -> Double { max(bgs10 * 8, (psa10 ?? 0) * 2) }
    /// A CGC Pristine 10 is 2.3 times the CGC 10 price, the median of 286 real cards, and never more than the PSA 10
    /// price. It stays a little above the CGC 10 price, so the ladder rises (docs/10-grading.md, Measured grade rates).
    static func cgcPristinePrice(cgc10: Double, psa10: Double?) -> Double {
        max(cgc10 * 1.05, min(cgc10 * 2.3, psa10 ?? .infinity))
    }

    /// The price of the slab is an estimate, not a real sale (docs/10-grading.md, Estimated prices).
    var isGradedEstimated: Bool {
        guard let grade else { return false }
        return print.isGradedEstimated(grade.priceKey)
    }

    /// The median price of a PSA 6, 7, 8, 9, and 10 as a multiple of the raw price, for each raw price tier.
    /// The tiers are under $1, $1 to $5, $5 to $25, $25 to $100, and $100 and up. The numbers come from
    /// tools/export/fill_graded.py (docs/19-prototype-values.md, Graded prices).
    private static let psaRatios: [[Double]] = [
        [21.55, 21.77, 21.77, 28.46, 121.33],
        [4.71, 5.39, 6.25, 9.01, 33.61],
        [1.32, 1.60, 1.98, 2.97, 14.29],
        [0.72, 0.91, 1.04, 1.65, 8.81],
        [0.71, 0.94, 1.20, 2.14, 10.98],
    ]
    /// The fall in price for each PSA grade below PSA 6, for each raw price tier.
    private static let psaSteps: [Double] = [0.87, 0.9, 0.83, 0.71, 0.72]
    /// The median price of a CGC or BGS grade as a multiple of the PSA price of the same grade, at grades 8, 9, and 10.
    private static let companyFactors: [GradingCompany: [Double]] = [.cgc: [0.58, 0.51, 0.30], .bgs: [0.70, 0.72, 1.72], .psa: [1, 1, 1]]

    /// The lowest price of a slab: the 1st percentile of the real prices.
    /// Keep these numbers equal to SLAB_FLOOR in tools/export/fill_graded.py. `fill_graded.py --check` compares them.
    private static let slabFloors: [GradingCompany: Double] = [.psa: 6.2, .bgs: 6.6, .cgc: 3.25]

    /// For a grade with no price in the set file: the raw price times the fitted ratios of the data.
    static func fallbackGradedPrice(raw: Double, grade: SlabGrade) -> Double {
        let tier = [1.0, 5, 25, 100].filter { raw >= $0 }.count
        let top = psaRatios[tier]
        func psa(_ g: Double) -> Double {
            if g < 6 { return top[0] * pow(psaSteps[tier], 6 - g) }
            let low = Int(g.rounded(.down)), high = Int(g.rounded(.up))
            return (top[low - 6] * top[high - 6]).squareRoot()
        }
        let factors = companyFactors[grade.company] ?? [1, 1, 1]
        let x = max(grade.grade, 8) - 8
        let factor = x >= 1 ? factors[1] * pow(factors[2] / factors[1], x - 1) : factors[0] * pow(factors[1] / factors[0], x)
        let price = max(raw * psa(min(10, max(1, grade.grade))) * factor, slabFloors[grade.company] ?? 1)
        if grade.blackLabel {
            let psa10 = fallbackGradedPrice(raw: raw, grade: SlabGrade(company: .psa, grade: 10))
            return blackLabelPrice(bgs10: price, psa10: psa10)
        }
        if grade.pristine {
            return cgcPristinePrice(cgc10: price, psa10: fallbackGradedPrice(raw: raw, grade: SlabGrade(company: .psa, grade: 10)))
        }
        return price
    }
}

struct SealedItem: Codable, Identifiable, Hashable {
    var id = UUID()
    let setSlug: String
    let name: String
    /// It changes only when a product gets a pack that it missed (`addMissingPromoPacks`).
    var packs: Int
    let paid: Double
    let acquired: Date
    let source: String
    /// In the personal collection (PC). The save key stays "keep", so old saves still load.
    var pc = false
    var productID: String?
    var status: ItemStatus?
    /// The source and the day of the product that a loose pack came out of. Nil: `source` and `acquiredDay`.
    var originSource: String?
    var originDay: Int?
    /// The product that this loose pack came out of, after the rip broke its seal.
    var brokenFrom: UUID?
    var acquiredDay = 0
    /// Hidden: the product is resealed (docs/14-counterfeit-risk.md). Optional, so old saves still load.
    var fake: FakeTier?
    var fakeKnown: Bool?
    var verified: Bool?
    /// The online listing of an item in the player's store. Only used while the status is `.inStore` (docs/22).
    var onlineListing: Listing?
    /// The case or the box that this item came out of, for its print batch (`PrintBatch`). Nil: `brokenFrom`, or the item itself.
    var batchID: UUID?
    /// The packs of an assorted box, front first, when the player saw them before the purchase (`BoxContents`).
    /// Nil: the packs come from the item's own ID.
    var contents: [String]?
    // A new field must be Optional. This type decodes inside an array, and one bad item drops the whole array.
    /// A sealed case of this many units of `productID` (docs/12-acquiring-product.md, Cases). Nil: one unit.
    /// `packs` holds the packs of the whole case, and `name` says "Case of N".
    var caseUnits: Int?
    /// The unit came out of a trusted sealed case, or it is a trusted case: no one searched it. Nil: no tag.
    var caseFresh: Bool?
    /// The player checked the tape and the label of this case. The check runs once.
    var caseChecked: Bool?
    /// The check used the seal inspection kit. A check keeps the result it had, so buying the kit later changes no old check.
    var checkedWithKit: Bool?
    /// The plug order that this item came from (Model/Plug.swift). Units from an opened plug case keep it.
    var grayOrder: UUID?
    /// A loose unit in the store's back room, off the shelf (Model/Cases.swift). Only meaningful with status `.inStore`.
    /// Nil: on the shelf. Cleared when the unit goes to the shelf or leaves the store.
    var backRoom: Bool?
    /// Store stock that is out at a show or a meet (Model/StoreLoans.swift).
    var fromStore: Bool?
    /// Hidden: a clerk took the item from the store on this day (Model/StoreStaff.swift). See `OwnedCard.missingDay`.
    var missingDay: Int?
    /// The last moves of the item (docs/66, Part 3). Nil: none yet.
    var trail: [String]?
    /// The market price on the start day, and the day (docs/66, Part 5). Nil until the next save sets them.
    var startMarket: Double?
    var startDay: Int?
    /// Kept for one contact (docs/70-keep-tags.md). Optional, so old saves still load.
    var savedFor: String?
    var savedWant: UUID?
    var savedUntil: Int?
    /// In a showcase (Model/Showcase.swift): the table showcase with no status, the store showcase in the store.
    var showcase: Bool?
    /// The price the player set for a showcase item. Nil: the default showcase price.
    var showcasePrice: Double?
    /// The product and the edition that the item came from (Model/PackEditions.swift). It does not change the stacks.
    var packOrigin: PackOrigin?
    /// The locked price of the item, as a share of market. Nil: the pricing doctrine (Model/PricingDoctrine.swift).
    var shelfFactor: Double?

    enum CodingKeys: String, CodingKey {
        case id, setSlug, name, packs, paid, acquired, source, pc = "keep", productID, status, brokenFrom, acquiredDay
        case fake, fakeKnown, verified, onlineListing, contents, caseUnits, caseFresh, caseChecked, checkedWithKit, grayOrder, backRoom
        case fromStore, missingDay, trail, startMarket, startDay
        case savedFor, savedWant, savedUntil
        case showcase, showcasePrice, batchID, packOrigin, shelfFactor
    }

    /// The ID that gives the print batch: the case, the box, or the item itself.
    var batchKey: UUID { batchID ?? brokenFrom ?? id }

    var isMissing: Bool { missingDay != nil }

    var isCase: Bool { caseUnits != nil }
    /// One pack out of its product: it can go on the pack display (docs/38-loose-packs-and-straight-buys.md).
    /// A one-pack blister with a promo card is not one: it can still break.
    var isLoosePack: Bool {
        packs == 1 && !isCase && (brokenFrom != nil || !SetLibrary.promoProductIDs.contains(productID ?? ""))
    }
    /// In the store but off the shelf: a case, or a loose unit that waits in the back room. No customer sees it. A case
    /// in the store showcase is in the case, not the back room.
    var inBackRoom: Bool {
        guard case .inStore = status, !inShowcase else { return false }
        return isCase || backRoom == true
    }
    var inShowcase: Bool { showcase == true }
    var isCaseFresh: Bool { caseFresh == true }

    var isKnownFake: Bool { fake != nil && fakeKnown == true }
    var isVerified: Bool { verified == true }
    /// Sealed product has no master set: the PC or a showcase puts it in the collection.
    var inCollection: Bool { pc || inShowcase }
    var isKept: Bool { savedFor != nil }
    /// Not for sale: in the PC or a showcase, or kept for a contact.
    var setAside: Bool { inCollection || isKept }

    var paidPerPack: Double { paid / Double(max(packs, 1)) }
}

/// The bulk of one rip: every card that is not a hit.
struct BulkGroup: Codable, Identifiable, Hashable {
    var id = UUID()
    let ripID: UUID
    let setSlug: String
    let date: Date
    var cards: [CardPrint]
    var day = 0
    /// True for a group of cards that the player moved from Raw, not from a rip.
    var moved = false
    /// The average wear of cards moved from Raw, as a share of the Near Mint price. Nil is 1.
    var wearFactor: Double?
    /// Fakes that the player moved here. A shop can find them when it buys the bulk.
    var fakes: [FakeTier]?
    // A new field must be Optional. This type decodes inside an array.
    /// The Rip & Ship order that these cards belong to. Nil: the player owns them.
    var shipOrder: UUID?
    /// True for the bulk of the player's own rip, false for bought bulk (a mystery pack's filler, a collection). Nil on
    /// an old group: a group that was not moved from Raw counts as pulled. The Pokédex reads it (Model/Pokedex.swift).
    var pulled: Bool?
    /// The 800-count boxes that hold the group (docs/57). Nil: none.
    var boxes: Int?

    /// Every card of the group is in a box. A rip that adds cards can leave some out of the boxes.
    var isBoxed: Bool { (boxes ?? 0) > 0 && (boxes ?? 0) * Balance.countBoxCards >= cards.count }

    var value: Double { cards.reduce(0) { $0 + ($1.market ?? 0) } * (wearFactor ?? 1) }

    mutating func add(_ card: OwnedCard) {
        let count = Double(cards.count)
        wearFactor = ((wearFactor ?? 1) * count + card.condition.wear.valueFactor) / (count + 1)
        cards.append(card.print)
        if let fake = card.fake { fakes = (fakes ?? []) + [fake] }
    }
}

struct LedgerEntry: Codable, Identifiable, Hashable {
    enum Category: String, Codable, CaseIterable {
        case startingCapital = "Starting capital", paycheck = "Paycheck", sale = "Sale", refund = "Refund"
        case sealed = "Sealed product", singles = "Singles", grading = "Grading fees", rent = "Rent"
        case tax = "Taxes"
        case sponsorship = "Sponsorship", upgrade = "Upgrades", showFees = "Show fees", test = "Test"
        case authentication = "Authentication fees", tips = "Live-stream tips", wholesale = "Wholesale"
        case storeRent = "Store rent", storeSetup = "Store setup", wages = "Wages", storeEvents = "Store events"
        case storeOverhead = "Store overhead", supplies = "Supplies", paymentFees = "Payment fees", insurance = "Insurance"
        case loan = "Loans", interest = "Interest and fees", businessInterest = "Business interest"
        case businessCosts = "Business costs", auctionFees = "Auction fees", creatorPayouts = "Creator payouts"
        case grayMarket = "Gray market"
        /// Gas for each drive (docs/proposals/travel.md, section 1).
        case gas = "Gas"
        /// The delivery side job: take-home pay that the game's income tax does not count (Model/DeliveryJob.swift).
        case sideJob = "Side job"
        /// The cost of living (docs/53-cost-of-living.md): food, utilities, and the phone; the car, its repairs, and its
        /// insurance; the bus and rideshares; and medical bills. Income tax does not count them.
        case living = "Living costs", car = "Car", transit = "Transit", medical = "Medical"
        /// Bank accounts (docs/54-bank-accounts.md): interest on savings (taxable), and bank fees.
        case interestEarned = "Interest earned", bankFees = "Bank fees"
        /// Money that customers paid ahead for a special order or a hold. It is a debt to the customer until the sale
        /// (docs/71-financial-audit.md, A9). Not a sale, and not income tax.
        case deposit = "Customer deposits"

        /// A category from a newer build decodes as a business cost, so one unknown entry does not empty the ledger.
        init(from decoder: Decoder) throws {
            let raw = try decoder.singleValueContainer().decode(String.self)
            self = Category(rawValue: raw) ?? .businessCosts
        }
        /// Money between the player's own account and the business account. It is not income and not a cost.
        case transfer = "Transfers"
    }

    var id = UUID()
    let day: Int
    var amount: Double
    let category: Category
    var label: String
    var pending = false
    /// The business account of the store, or nil for the player's own account (Model/BusinessAccount.swift).
    var account: MoneyAccount?
    /// True for money that stays in savings: interest and the overdraft fee (Model/Bank.swift). Checking does not move.
    var inSavings: Bool?
    /// True for a sale that the buyer paid in cash (cash or Friends and Family). Nil: not cash, or no record.
    var cash: Bool?
    /// True for a cash sale that the player did not report. Income tax skips it (Model/Taxes.swift).
    var unreported: Bool?
}

struct ActivityEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    let day: Int
    let text: String
    var cash: Double?
}
