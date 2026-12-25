import Foundation

// The set file that tools/export/rip_set.py writes.

struct CardPrint: Codable, Hashable {
    let num: String
    let name: String
    let rarity: String
    let variant: String
    /// The real price from the set file. `market` is the price today.
    let baseMarket: Double?
    /// Graded prices by key, for example "psa10" or "bgs9_5". A grade with no sales data is nil.
    let graded: [String: Double?]
    /// The image URL.
    var image: String?
    /// The graded keys that hold a real sale price. The other keys hold an estimate (tools/export/fill_graded.py).
    /// Nil in an old file: every price is real.
    var gradedReal: [String]? = nil
    /// The raw price is an estimate. Nil in an old file.
    var marketEstimated: Bool? = nil
    /// The set of the print, for the set price effects: era growth, print status, and reprints (Model/PriceCycle.swift).
    /// `SetLibrary.set` fills it in. Nil for a promo: it gets no set effects.
    var setSlug: String? = nil
    /// The print's hash for the price rules (`PriceCycle.hash`), kept so a price read does not hash the name again.
    /// `SetLibrary.set` fills it in. It is not saved.
    var priceKey: UInt64? = nil
    /// How easy the print is to grade (`SetData.gem`). `SetLibrary.set` fills it in. It is not saved. Nil for a promo: 0.
    var gemQuality: Double? = nil
    /// An error print only (tools/export/add_errors.py): the variant of its normal print. The error print looks like
    /// this variant in lists and on buy screens until the player finds the error (`shownVariant`).
    var errorOf: String? = nil
    /// The error of an error print, or of a normal print that is itself the error (Blaine's Charizard, Fossil Zapdos).
    var errorName: String? = nil
    /// An error print only: the share of the pulls of its normal print (or of `replaces`) that it takes.
    var pullShare: Double? = nil
    /// An error print only: the key of the print whose pulls it takes, when it is not its normal print
    /// (Dark Dragonite takes the place of Dark Vaporeon). The key is number, name, and variant, with "|" between them.
    var replaces: String? = nil
    /// A promo only: the art covers the whole card (tools/export/catalog.py). Nil means no.
    var fullArt: Bool? = nil
    /// A promo only: the slug of its set when the set has a file, for the era of its foil. Not a set effect: a promo gets none.
    var promoSlug: String? = nil

    enum CodingKeys: String, CodingKey {
        case num, name, rarity, variant, baseMarket = "market", graded, image, gradedReal, marketEstimated, setSlug = "set", ref
        case errorOf, errorName, pullShare, replaces, fullArt, promoSlug
    }
}

// MARK: - The saved form

/// A print with a set saves as a reference: the set, the number, the name, the variant, the image, and the raw price.
/// The graded prices come from the set file when the save loads. A full print with 48 graded keys is about 800 bytes,
/// and a bulk group holds hundreds of prints. A promo has no set file, so it saves in full. A set file print always has
/// `graded`, so it never takes the reference path.
extension CardPrint {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let num = try c.decode(String.self, forKey: .num)
        let name = try c.decode(String.self, forKey: .name)
        let variant = try c.decode(String.self, forKey: .variant)
        let image = try c.decodeIfPresent(String.self, forKey: .image)
        let slug = try c.decodeIfPresent(String.self, forKey: .setSlug)
        if try c.decodeIfPresent(Bool.self, forKey: .ref) == true, let slug,
           var fresh = SetLibrary.print(slug: slug, num: num, name: name, variant: variant) {
            // The image stays, so the stamp patch stays (Destamp).
            fresh.image = image
            self = fresh
            return
        }
        self.num = num
        self.name = name
        self.variant = variant
        self.image = image
        setSlug = slug
        rarity = try c.decode(String.self, forKey: .rarity)
        baseMarket = try c.decodeIfPresent(Double.self, forKey: .baseMarket)
        // A reference to a print that the set file lost keeps its raw price, with no graded prices.
        graded = try c.decodeIfPresent([String: Double?].self, forKey: .graded) ?? [:]
        gradedReal = try c.decodeIfPresent([String].self, forKey: .gradedReal)
        marketEstimated = try c.decodeIfPresent(Bool.self, forKey: .marketEstimated)
        errorOf = try c.decodeIfPresent(String.self, forKey: .errorOf)
        errorName = try c.decodeIfPresent(String.self, forKey: .errorName)
        pullShare = try c.decodeIfPresent(Double.self, forKey: .pullShare)
        replaces = try c.decodeIfPresent(String.self, forKey: .replaces)
        fullArt = try c.decodeIfPresent(Bool.self, forKey: .fullArt)
        promoSlug = try c.decodeIfPresent(String.self, forKey: .promoSlug)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(num, forKey: .num)
        try c.encode(name, forKey: .name)
        try c.encode(variant, forKey: .variant)
        try c.encode(rarity, forKey: .rarity)
        try c.encodeIfPresent(baseMarket, forKey: .baseMarket)
        try c.encodeIfPresent(image, forKey: .image)
        try c.encodeIfPresent(setSlug, forKey: .setSlug)
        if setSlug != nil {
            try c.encode(true, forKey: .ref)
            return
        }
        try c.encode(graded, forKey: .graded)
        try c.encodeIfPresent(gradedReal, forKey: .gradedReal)
        try c.encodeIfPresent(marketEstimated, forKey: .marketEstimated)
        try c.encodeIfPresent(fullArt, forKey: .fullArt)
        try c.encodeIfPresent(promoSlug, forKey: .promoSlug)
    }
}

extension CardPrint {
    var market: Double? { market(day: nil) }

    /// The raw price on a day (today when nil). A day before today reads the lag cache (`PriceCycle.lagged`).
    func market(day: Int?) -> Double? { baseMarket.map { PriceCycle.price($0, marketFactor(day: day)) } }

    func gradedPrice(_ key: String, day: Int? = nil) -> Double? { (graded[key] ?? nil).map { PriceCycle.price($0, marketFactor(day: day)) } }

    /// The price of this key is an estimate. It is not an estimate when the price is real or the file has no list.
    func isGradedEstimated(_ key: String) -> Bool {
        guard let gradedReal, graded[key] ?? nil != nil else { return false }
        return !gradedReal.contains(key)
    }
}

/// The short labels for card lists: "SIR · RH Poké Ball · Prismatic Evolutions".
extension CardPrint {
    /// The short code for each rarity name in the set files and catalog.json. A name not in the table shows in full.
    static let rarityCodes: [String: String] = [
        "Common": "C", "Uncommon": "U", "Rare": "R",
        "Holo Rare": "Holo", "Rare Holo": "Holo",
        "Holo Rare V": "V", "Holo Rare VMAX": "VMAX", "Holo Rare VSTAR": "VSTAR",
        "Double rare": "RR", "Ultra Rare": "UR", "Mega Attack Rare": "MAR", "Illustration rare": "IR", "Special illustration rare": "SIR",
        "Hyper rare": "HR", "Mega Hyper Rare": "MHR", "Secret Rare": "SR", "ACE SPEC Rare": "ACE",
        "Amazing Rare": "AR", "Black White Rare": "BWR", "Classic Collection": "CC", "Full Art Trainer": "FA",
        "Futuristic Rare": "Futuristic", "RGB Rare": "RGB", "Radiant Rare": "Radiant", "Pikachu Rare": "Pikachu",
        "Shiny rare": "Shiny", "Shiny rare V": "Shiny V", "Shiny rare VMAX": "Shiny VMAX", "Shiny Ultra Rare": "SUR",
        "Rare Holo LV.X": "LV.X", "Rare PRIME": "Prime", "LEGEND": "LEGEND", "Promo": "Promo", "None": "",
    ]

    /// The rarity to show. The 30th Classic Collection has no rarity in the set file ("None"), so it gets its
    /// subset name (docs/sets/30th-celebration.md).
    var rarityName: String { rarityName(in: nil) }

    /// `slug` is the owner's set slug, for a print in an older save with no slug of its own.
    func rarityName(in slug: String?) -> String {
        rarity == "None" && (setSlug ?? slug) == "30th-celebration" ? "Classic Collection" : rarity
    }

    var rarityCode: String { rarityCode(in: nil) }

    func rarityCode(in slug: String?) -> String {
        let name = rarityName(in: slug)
        return Self.rarityCodes[name] ?? name
    }

    /// The variant, without "Normal" when it adds nothing: "Normal" is empty, "Normal (1st Edition)" is "1st Edition".
    var variantShort: String {
        let variant = shownVariant
        if variant == "Normal" { return "" }
        if variant.hasPrefix("Normal ("), variant.hasSuffix(")") { return String(variant.dropFirst(8).dropLast()) }
        if variant == "Holo", rarityCode == "Holo" { return "" }
        // "Reverse holo (Poké Ball pattern)" is "RH Poké Ball", so the set name fits on the row.
        if variant.hasPrefix("Reverse holo") {
            let inner = variant.dropFirst(12).trimmingCharacters(in: CharacterSet(charactersIn: " ()"))
                .replacingOccurrences(of: " pattern", with: "")
            return inner.isEmpty ? "RH" : "RH \(inner)"
        }
        return variant
    }

    /// The set name. `slug` is the owner's set slug, for a save from before prints kept theirs.
    /// A print with no set (a promo from a product) shows "Promo".
    func setName(_ slug: String? = nil) -> String {
        guard let slug = setSlug ?? slug else { return "Promo" }
        return SetLibrary.info(slug)?.name ?? "Promo"
    }

    /// The rarity code, the variant, and the set name, for a row in a card list. A promo shows the set of the
    /// product it came from (`slug`), and says "Promo" only once when there is no slug.
    func listLine(_ slug: String? = nil) -> String {
        var set = setName(slug)
        if set == "Promo", rarityCode == "Promo" { set = "" }
        return [rarityCode(in: slug), variantShort, set].filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

/// A sealed product from catalog.json (tools/export/catalog.py).
struct Product: Codable, Hashable, Identifiable {
    struct PackMix: Codable, Hashable {
        let slug: String
        let packs: Int
    }

    /// Assorted packs: `packs` packs, each from one of `slugs` (tools/export/catalog.py, guess_mix). One era only.
    struct PackPool: Codable, Hashable {
        let packs: Int
        let slugs: [String]
    }

    /// A card in the product that is not in a pack, for example a promo.
    struct Promo: Codable, Hashable {
        let name: String
        let num: String
        let setName: String
        let rarity: String
        let variant: String
        let market: Double?
        let graded: [String: Double?]
        let image: String?
        var gradedReal: [String]? = nil
        var marketEstimated: Bool? = nil
        var fullArt: Bool? = nil

        var print: CardPrint {
            var p = CardPrint(num: num, name: name, rarity: rarity, variant: variant, baseMarket: market, graded: graded, image: image,
                              gradedReal: gradedReal, marketEstimated: marketEstimated)
            p.fullArt = fullArt
            p.promoSlug = SetLibrary.slug(named: setName)
            return p
        }
    }

    let id: String
    let name: String
    let kind: String
    let packs: Int
    let mix: [PackMix]
    let promos: [Promo]
    /// True when the product holds one random promo from the list, for example a Surprise Box.
    let pickOnePromo: Bool
    /// A First Partner promo pack only: the cards that its pack draws from (docs/sets/first-partner-2026.md).
    var pool: [Promo]? = nil
    /// Set when each box holds a random part of `promos`, for example a Build & Battle Box.
    var promoDraw: PromoDraw? = nil
    /// The real price from the catalog. `market` is the price today.
    let baseMarket: Double
    let msrp: Double?
    let image: String?
    /// Still sold at retail (a Scarlet & Violet product).
    let inPrint: Bool?
    /// For a product with assorted packs: the packs that it names, and the pools that the other packs come from.
    /// Nil for a product that lists all its packs. Each copy draws its own packs (`BoxContents`).
    var known: [PackMix]? = nil
    var pools: [PackPool]? = nil
    /// True when tools/export/catalog.py guessed the pools. False for researched production waves, which can mix eras
    /// (tools/ppt/sealed_overrides.json).
    var mixGuess: Bool? = nil

    enum CodingKeys: String, CodingKey {
        case id, name, kind, packs, mix, promos, pickOnePromo, promoDraw, baseMarket = "market", msrp, image, inPrint, known, pools, mixGuess, pool
    }

    var hasRandomPromos: Bool { pickOnePromo || promoDraw != nil }

    /// The promo cards that one copy of the product gives.
    func drawPromos() -> [Promo] {
        if pickOnePromo { return Array(promos.shuffled().prefix(1)) }
        guard let draw = promoDraw else { return promos }
        let random = Set(draw.groups.joined()).union(draw.extra ?? [])
        var got = promos.indices.filter { !random.contains($0) }
        for _ in 0..<(draw.boxes ?? 1) {
            let order = draw.groups.indices.shuffled()
            got += draw.groups[order[0]]
            // The second deck group comes without its stamped card.
            if draw.decks == 2 { got += draw.groups[order[1]].dropFirst() }
            if let extra = draw.extra?.randomElement() { got.append(extra) }
        }
        return got.map { promos[$0] }
    }

    var market: Double { market(day: nil) }

    /// The price on a day (today when nil). A day before today reads the lag cache (`PriceCycle.lagged`).
    func market(day: Int?) -> Double { PriceCycle.price(baseMarket, marketFactor(day: day)) }

    /// The set of each pack, in order.
    var packSlugs: [String] { mix.flatMap { Array(repeating: $0.slug, count: $0.packs) } }
    var homeSlug: String { mix.first?.slug ?? "prismatic-evolutions" }
    /// True when the box says only "assorted packs", so each copy holds its own packs.
    var isAssorted: Bool { !(pools ?? []).isEmpty }
    /// A warehouse-club product. Pokemon Center drops and local shelves do not carry it.
    var isClubExclusive: Bool { name.contains("Costco") || name.contains("Sam's Club") }
    /// Sold only by one store: a warehouse club or the Pokemon Center. Amazon does not carry it.
    var isStoreExclusive: Bool { isClubExclusive || name.contains("Pokemon Center") || name.contains("Pokémon Center") }
}

/// The random promos of a box. The numbers are indices into `Product.promos`. A promo in no list comes in each box.
struct PromoDraw: Codable, Hashable {
    /// Each box holds one of these deck groups. The first card of a group has the stamp.
    let groups: [[Int]]
    /// 2 when a box holds a second group too, without its stamped card.
    let decks: Int?
    /// Each box also holds one of these cards.
    let extra: [Int]?
    /// The number of boxes in a Stadium or a set. Nil is 1.
    let boxes: Int?
}

struct SlotOutcome: Codable {
    let name: String
    let entry: String
    let odds: Double
    let prints: [Int]
}

struct PackSlot: Codable {
    let name: String
    let count: Int
    let outcomes: [SlotOutcome]
}

/// A rare pack type that replaces the slot map (tools/export/rip_set.py, SPECIAL_PACKS).
struct SpecialPack: Codable, Equatable {
    /// "demigod" or "god".
    let kind: String
    /// The chance for one pack.
    let odds: Double
    /// A demigod pack: the slots that each get a different card from the pool.
    let slots: [String]?
    let pool: [Int]?
    /// A god pack: every card, front card first.
    let cards: [Int]?

    var isGod: Bool { kind == "god" }
    var title: String { isGod ? "GOD PACK" : "DEMIGOD PACK" }
    /// Only the cards that make the pack special count toward the moment the player sees it.
    func isSpecialHit(_ card: RipCard) -> Bool {
        guard let print = card.print else { return false }
        return isGod || print.rarity == "Special illustration rare"
    }
}

struct SetData: Codable {
    let slug: String
    let name: String
    let packCost: Double?
    let packImage: String?
    let slots: [PackSlot]
    var prints: [CardPrint]
    /// The error prints (tools/export/add_errors.py). They are not in `prints`: the slot map indexes, the master set, and
    /// the vendor pools do not see them. `ErrorPrints` swaps one in for its normal print at its pull share.
    var errors: [CardPrint]? = nil
    let era: String?
    /// The series name on the wrapper, for example "Sword & Shield".
    let series: String?
    /// The physical card order, front card first: slot names, and "ENERGY" for the extra Basic Energy.
    let order: [String]?
    /// How many cards the pack trick moves from the back to the front.
    let trick: Int?
    /// Rare pack types that replace the slot map, for example a god pack.
    let specialPacks: [SpecialPack]?
    /// Prints that come as a pair, for example the two halves of a Legendary Stadium (tools/export/rip_set.py,
    /// PAIRED_CARDS). When a slot draws one print of a pair, the next card of that slot is the other print.
    let pairs: [[Int]]?
    /// The quality of each print, in the order of `prints` (tools/export/gem_rates.py). It makes the PSA 10 share of the
    /// print agree with its real grade counts. 0 is a card with a PSA 10 share of about 35%.
    var gem: [Double]? = nil

    /// For the wrapper, for example "10 CARDS + 1 ENERGY".
    var packLabel: String {
        guard let order else { return "10 CARDS + 1 ENERGY" }
        let energy = order.filter { $0 == "ENERGY" }.count
        return energy > 0 ? "\(order.count - energy) CARDS + \(energy) ENERGY" : "\(order.count) CARDS"
    }

    static func load(_ slug: String) -> SetData {
        guard let url = Bundle.main.url(forResource: slug, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let set = try? JSONDecoder().decode(SetData.self, from: data) else {
            fatalError("The set file \(slug).json is missing or not valid")
        }
        return set
    }
}
