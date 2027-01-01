import Foundation

// Sponsors with a character, and product deals (docs/79-sponsors.md).

enum SponsorCategory: String, Codable, CaseIterable, Hashable {
    case supplies = "Supplies", grading = "Grading", sealedShop = "Sealed shops", marketplace = "Marketplaces",
         mysteryPacks = "Mystery packs", creators = "Creators"
}

/// The hidden character of a company. No screen shows it.
enum SponsorCharacter: String, Codable, Hashable {
    case solid, pushy, shady

    var payFactor: Double {
        switch self {
        case .solid: 1.0
        case .pushy: 1.25
        case .shady: 1.8
        }
    }

    /// The trust that one paid video costs.
    var trustCost: Double {
        switch self {
        case .solid: 0.02
        case .pushy: 0.035
        case .shady: 0.06
        }
    }

    var deadlineDays: ClosedRange<Int> { self == .pushy ? 3...6 : 5...10 }
    var missedStanding: Double { self == .pushy ? 0.4 : 0.2 }
}

/// What a company sends with a deal, apart from cash.
enum SponsorGoods: Hashable {
    case cashOnly, sealed
    case mystery(MysteryPack.Tier)
}

struct Sponsor: Identifiable, Hashable {
    let id: String
    let name: String
    let category: SponsorCategory
    let minFollowers: Int
    let payFactor: Double
    let goods: SponsorGoods
    let character: SponsorCharacter
    let blurb: String
    /// What viewers say about the company. These are the only hints of its character.
    let reviews: [String]
    /// The mystery shop lines that a deal can send. Empty: none.
    var boxes: [String] = []
    /// A creator: a deal sends units of their own pack drop.
    var creator: String?
    /// A deal of a box service or a creator always sends their boxes.
    var boxesOnly = false

    var sendsBoxes: Bool { !boxes.isEmpty || creator != nil }

    init(_ name: String, _ category: SponsorCategory, _ minFollowers: Int, _ payFactor: Double, _ goods: SponsorGoods,
         _ character: SponsorCharacter, _ blurb: String, _ reviews: [String]) {
        id = name.lowercased().filter { $0.isLetter || $0.isNumber }
        self.name = name
        self.category = category
        self.minFollowers = minFollowers
        self.payFactor = payFactor
        self.goods = goods
        self.character = character
        self.blurb = blurb
        self.reviews = reviews
    }

    static let catalog: [Sponsor] = companies.map { company in
        var company = company
        company.boxes = companyBoxes[company.id] ?? []
        return company
    } + services + creators

    /// The companies that also sell a mystery box in the shop.
    private static let companyBoxes: [String: [String]] = [
        "boosterbarn": ["barn-box"], "ripcitycards": ["city-drop"], "casecrackersupply": ["cracker-case"],
        "cardharbor": ["harbor-mystery"], "slabstandard": ["standard-slab"], "gemmintexpress": ["ten-hunt"],
        "flipsidemarket": ["flip-bag"],
    ]

    private static let services: [Sponsor] = [
        service("Rip Vault", 1_000, .solid, ["vault-silver", "vault-gold", "vault-platinum"], "Sealed mystery packs with printed odds."),
        service("Sealed Crate", 2_000, .solid, ["crate-stack", "crate-box"], "Sealed product in a crate."),
        service("Pack Roulette", 1_000, .pushy, ["one-shot"], "One random pack in a mystery bag."),
        service("The Anything Box", 3_000, .shady, ["any-medium", "any-huge"], "It can hold anything. No odds."),
        service("Loot Bank", 5_000, .pushy, ["bank-gold", "bank-reserve"], "Bank bags with a floor and a ceiling."),
        service("Bonus Break", 3_000, .solid, ["bonus-pack"], "New packs and one colored bonus pack."),
    ]

    private static func service(_ name: String, _ followers: Int, _ character: SponsorCharacter, _ boxes: [String],
                                _ blurb: String) -> Sponsor {
        var sponsor = Sponsor(name, .mysteryPacks, followers, 1.1, .cashOnly, character, blurb, reviews(character))
        sponsor.boxes = boxes
        sponsor.boxesOnly = true
        return sponsor
    }

    private static let creators: [Sponsor] = Influencer.catalog.map { person in
        let followers = switch person.tier {
        case .micro: 1_000
        case .mid: 3_000
        case .macro: 10_000
        case .mega: 30_000
        }
        let character: SponsorCharacter = person.trust >= 70 ? .solid : person.trust >= 45 ? .pushy : .shady
        var sponsor = Sponsor(person.name, .creators, followers, 1.0, .cashOnly, character,
                              "Wants you to open \(person.pack.title) on camera.", reviews(character))
        sponsor.creator = person.id
        sponsor.boxesOnly = true
        return sponsor
    }

    private static func reviews(_ character: SponsorCharacter) -> [String] {
        switch character {
        case .solid: ["The odds match what they print.", "They let creators say what they think.", "Fair people to work with."]
        case .pushy: ["Good fun. Too many messages.", "They want the video yesterday.", "The dates are very short."]
        case .shady: ["Creators hit big. Buyers do not.", "Why do they pay so much for one video?", "They block people who ask questions."]
        }
    }

    private static let companies: [Sponsor] = [
        Sponsor("SleeveCo", .supplies, 1_000, 1.0, .cashOnly, .solid, "Penny sleeves and deck sleeves.",
                ["The sleeves are fine and the price is fair.", "They replaced a bad box with no argument.", "Nothing special. Nothing wrong."]),
        Sponsor("Vault Binders", .supplies, 1_000, 1.0, .cashOnly, .solid, "Zip binders with side-load pockets.",
                ["My binder is two years old and still shuts.", "Support answered in a day.", "They let creators say what they think."]),
        Sponsor("SnapCase Toploaders", .supplies, 1_000, 1.0, .cashOnly, .pushy, "Toploaders in packs of 25 and 100.",
                ["Good plastic. Too many emails.", "A creator I watch says they want the video yesterday.", "They asked me to edit my review."]),
        Sponsor("DeckBox Depot", .supplies, 1_000, 1.0, .cashOnly, .solid, "Deck boxes and storage trays.",
                ["Does what a box does.", "Shipping is slow, but they say so.", "Honest little shop."]),
        Sponsor("Mint Mailers", .supplies, 1_000, 1.0, .cashOnly, .shady, "Mailers that they call crush proof.",
                ["My card came out bent.", "Why do they pay so much for one video?", "The test video on their page has a cut in it."]),
        Sponsor("GradeRight", .grading, 1_000, 1.0, .cashOnly, .pushy, "A small grading company with fast service.",
                ["Fast turnaround, hard sell.", "They want a mention in every video.", "The contract has very short dates."]),
        Sponsor("Slab Standard", .grading, 10_000, 1.2, .cashOnly, .solid, "A grading company that publishes its standards.",
                ["Strict grades, and they explain each one.", "Creators stay with them for years.", "Not cheap. Not sneaky."]),
        Sponsor("Gem Mint Express", .grading, 2_000, 1.0, .cashOnly, .shady, "Grading in three days, with many tens.",
                ["Every card I sent got a 10. Even the creased one.", "Buyers do not trust these slabs.", "Great money, if you do not ask questions."]),
        Sponsor("Booster Barn", .sealedShop, 2_000, 1.0, .sealed, .solid, "A family shop that ships sealed product.",
                ["Boxes come sealed and on time.", "They posted their own restock mistakes.", "Small shop, fair people."]),
        Sponsor("Rip City Cards", .sealedShop, 3_000, 1.1, .sealed, .pushy, "A loud online shop with daily drops.",
                ["Good product. They never stop messaging.", "Miss their date once and you hear about it.", "Every video must say the code two times."]),
        Sponsor("Case Cracker Supply", .sealedShop, 5_000, 1.2, .sealed, .shady, "Cases and boxes below every other price.",
                ["How is it this cheap?", "My box had a loose wrap.", "Their old sponsor videos are gone."]),
        Sponsor("CardHarbor", .marketplace, 10_000, 1.3, .sealed, .solid, "A card marketplace with buyer protection.",
                ["They refunded me the same week.", "Clear rules for creators.", "Fees are listed up front."]),
        Sponsor("Flipside Market", .marketplace, 5_000, 1.2, .cashOnly, .pushy, "A marketplace for fast flips.",
                ["Payouts are fine. The sales team is a lot.", "They wanted three videos in three days.", "Good app, pushy people."]),
        Sponsor("Pocket Mystery", .mysteryPacks, 1_000, 1.0, .mystery(.modern), .pushy, "Modern mystery packs for every budget.",
                ["About what you expect.", "Their creators always look in a hurry.", "Fun once."]),
        Sponsor("Grail Chaser Packs", .mysteryPacks, 1_000, 1.0, .mystery(.modern), .shady, "Mystery packs with a grail in every run.",
                ["The videos show hits. I got bulk five times.", "Creators hit big. Buyers do not.", "No odds on the page."]),
        Sponsor("Retro Vault Mystery", .mysteryPacks, 10_000, 1.1, .mystery(.vintage), .solid, "Vintage mystery packs with printed odds.",
                ["The odds are on the label, and they match.", "Most packs lose a little. They say that first.", "Played cards, listed as played."]),
        Sponsor("Lucky Slab Co", .mysteryPacks, 5_000, 1.0, .mystery(.slab), .shady, "One graded card in every pack.",
                ["My slab was worth a third of the pack.", "Influencers pull tens. I never have.", "They block people who ask for odds."]),
    ]

    static func id(_ id: String) -> Sponsor? { catalog.first { $0.id == id } }

    /// The company of an offer. An offer from an old save has only the brand name.
    static func of(_ offer: SponsorOffer) -> Sponsor? {
        offer.sponsorID.flatMap(Sponsor.id) ?? catalog.first { $0.name == offer.brand }
    }
}

/// A sealed product that a sponsor watches, until the deal or the product has an answer.
struct SponsorGift: Codable, Hashable {
    /// The id of the sealed item. Loose packs of it have this id as `brokenFrom`.
    let id: UUID
    let sponsorID: String
    let offerID: UUID
    let name: String
    var opened = false
    var filmed = false
    /// Stolen or damaged. The sponsor accepts that.
    var lost = false
}

/// Mystery packs of a sponsor that the player still holds. A mystery pack is not an inventory item.
struct SponsorPacks: Codable, Identifiable, Hashable {
    var id = UUID()
    let sponsorID: String
    let offerID: UUID
    let tier: MysteryPack.Tier
    let total: Int
    var left: Int
    var arrivalDay: Int
    /// A pack was sold or opened off camera during the deal. End Day checks it.
    var risk = false

    var pack: MysteryPack { MysteryPack.of(tier) }
}

/// The paid videos of a shady company. A scandal can break during the deal and for some days after it.
struct SponsorScandal: Codable, Hashable {
    let offerID: UUID
    let sponsorID: String
    var actIDs: [UUID] = []
    /// The last day of the risk. nil while the deal runs.
    var endDay: Int?
}

/// What the player asks a company for in a pitch.
enum SponsorAsk: String, Codable, CaseIterable, Hashable {
    case cash = "Cash", product = "Product", both = "Both"
}

/// A pitch that waits for its answer.
struct SponsorPitch: Codable, Hashable {
    let sponsorID: String
    let ask: SponsorAsk
    let day: Int
    let answerDay: Int
}

/// One line of the history with a company.
struct SponsorNote: Codable, Hashable {
    let sponsorID: String
    let day: Int
    let text: String
}

/// The history of the player with the sponsors.
struct SponsorBook: Codable, Hashable {
    /// From -1 to 1, by sponsor id. 0 is a company that does not know you.
    var standing: [String: Double] = [:]
    /// The company sends no offer before this day.
    var blockedUntil: [String: Int] = [:]
    var gifts: [SponsorGift] = []
    var packs: [SponsorPacks] = []
    var scandals: [SponsorScandal] = []
    /// The sponsor directory. Optional, so old saves still load.
    var pitches: [SponsorPitch]?
    var notes: [SponsorNote]?
    /// Deals whose box was opened off camera today: the sponsor ID by offer ID.
    var unfilmed: [String: String]?
}

extension MysteryPack {
    static func of(_ tier: Tier) -> MysteryPack {
        catalog.first { $0.tier == tier } ?? MysteryPack(tier: tier, price: 10)
    }
}

extension Balance {
    static let sponsorShipDays = 2
    static let sponsorBoxCount = 1...3
    /// A box at this price or more comes one at a time.
    static let sponsorOneBoxPrice = 250.0
    /// A deal sends a box of at most this price for each follower. A $2,400 bag needs 48,000 followers.
    static let sponsorBoxPricePerFollower = 0.05
    static let sponsorPackCount = 3...10
    static let sponsorPackResale = 0.6
    static let sponsorFindOutChance = 0.35
    static let sponsorFindOutTrust = 0.10
    static let sponsorFindOutBlockDays = 60
    static let sponsorFindOutStanding = 0.4
    static let sponsorDealStanding = 0.1
    /// A company with this standing or more can send a free product.
    static let sponsorGoodStanding = 0.1
    /// A company with less than this standing sends no offer.
    static let sponsorBadStanding = -0.5
    static let sponsorScandalChance = 0.02
    static let sponsorScandalDays = 14
    /// A paid post with no video costs this much more trust than a video.
    static let sponsorQuickPostTrust = 0.02
    static let sponsorOfferLimit = 3
    static let sponsorPitchAnswerDays = 1...3
    static let sponsorRefusalBlockDays = 14
    static let sponsorGoodChance = 0.6
    static let sponsorFairChance = 0.35
    static let sponsorNoteLimit = 60
}

@MainActor
extension GameStore {

    var sponsorBook: SponsorBook { data.social.sponsorBook ?? SponsorBook() }

    private func changeBook(_ change: (inout SponsorBook) -> Void) {
        var book = sponsorBook
        change(&book)
        data.social.sponsorBook = book
    }

    // MARK: Offers

    /// The companies that can send an offer today.
    var sponsorsForOffers: [Sponsor] {
        let book = sponsorBook
        let followers = data.social.followers
        let busy = Set(data.social.offers.compactMap { Sponsor.of($0)?.id } + sponsorPitches.map(\.sponsorID))
        let today = data.day
        return Sponsor.catalog.filter {
            creatorOpen($0) && followers >= $0.minFollowers && !busy.contains($0.id) && (book.blockedUntil[$0.id] ?? 0) <= today
                && (book.standing[$0.id] ?? 0) > Balance.sponsorBadStanding
        }
    }

    /// A creator sponsors the player only when the two know each other, and the creator is still at work.
    private func creatorOpen(_ sponsor: Sponsor) -> Bool {
        guard let id = sponsor.creator else { return true }
        let state = influencerState(id)
        return (state.met || state.followed) && state.phase != .retired && state.phase != .scandal
    }

    /// The boxes of one deal: a shop line that the player's audience is large enough for, or the creator's drop.
    private func sponsorBoxes(_ sponsor: Sponsor) -> (line: String?, creator: String?, price: Double)? {
        if let id = sponsor.creator, let person = Influencer.id(id) { return (nil, id, person.pack.price) }
        let lines = sponsor.boxes.compactMap(MysteryLine.line)
        let cap = Double(max(1, data.social.followers)) * Balance.sponsorBoxPricePerFollower
        guard let line = lines.filter({ $0.price <= cap }).randomElement() ?? lines.min(by: { $0.price < $1.price }) else { return nil }
        return (line.id, nil, line.price)
    }

    private var sponsorProducts: [Product] {
        SetLibrary.catalog.filter { $0.isInPrint && ["Elite Trainer Box", "Booster bundle", "Collection"].contains($0.kind) }
    }

    /// A new offer of one company: cash, product, or both.
    func makeSponsorOffer(_ sponsor: Sponsor, ask: SponsorAsk? = nil) -> SponsorOffer {
        let followers = Double(data.social.followers)
        var posts = Int.random(in: 1...3)
        // Follower tier 3: larger sponsor deals (docs/04).
        let base = max(25, followers * 0.015 * Double(posts) * (followerTier >= 3 ? Balance.bigSponsorFactor : 1))
        var pay = (base * sponsor.payFactor * sponsor.character.payFactor).rounded()
        var product: String?
        var packs: Int?
        var boxes: (line: String?, creator: String?, price: Double)?
        var count: Int?
        if ask != .cash, sponsor.sendsBoxes, sponsor.boxesOnly || Bool.random() { boxes = sponsorBoxes(sponsor) }
        if let boxes {
            count = boxes.price >= Balance.sponsorOneBoxPrice ? 1 : Int.random(in: Balance.sponsorBoxCount)
            posts = min(posts, count ?? 1)
        }
        switch ask == .cash || boxes != nil ? .cashOnly : sponsor.goods {
        case .cashOnly: break
        case .sealed:
            product = sponsorProducts.randomElement()?.id
            posts = min(posts, 2)
        case .mystery: packs = Int.random(in: Balance.sponsorPackCount)
        }
        if product != nil || packs != nil || boxes != nil {
            let noCash = ask.map { $0 == .product } ?? Bool.random()
            pay = noCash ? 0 : (pay / 2).rounded()
        }
        return SponsorOffer(brand: sponsor.name, pay: pay, posts: posts, days: Int.random(in: sponsor.character.deadlineDays),
                            dayOffered: data.day, sponsorID: sponsor.id, giftProductID: product, mysteryPacks: packs,
                            boxLine: boxes?.line, boxCreator: boxes?.creator, boxCount: count)
    }

    /// What the offer gives: "3 modern mystery packs and $40".
    func sponsorOfferText(_ offer: SponsorOffer) -> String {
        var parts: [String] = []
        if let product = SetLibrary.product(offer.giftProductID) { parts.append(product.name) }
        if let n = offer.mysteryPacks, case .mystery(let tier) = Sponsor.of(offer)?.goods {
            parts.append("\(n) \(MysteryPack.of(tier).name.lowercased())s")
        }
        if let n = offer.boxCount {
            let name = offer.boxLine.flatMap(MysteryLine.line)?.name
                ?? offer.boxCreator.flatMap(Influencer.id)?.pack.title ?? "mystery box"
            parts.append("\(n) × \(name)")
        }
        if offer.pay > 0 || parts.isEmpty { parts.append(money(offer.pay)) }
        return parts.joined(separator: " and ")
    }

    /// The company ships the product or the packs of a new deal.
    func sendSponsorGoods(_ offer: SponsorOffer) {
        guard let sponsor = Sponsor.of(offer) else { return }
        if let product = SetLibrary.product(offer.giftProductID) {
            var item = SealedItem(setSlug: product.homeSlug, name: product.name, packs: product.packs, paid: 0, acquired: .now,
                                  source: "Sent by \(sponsor.name)", productID: product.id, acquiredDay: data.day)
            item.status = .arriving(daysLeft: Balance.sponsorShipDays, from: sponsor.name)
            data.sealed.append(item)
            let gift = SponsorGift(id: item.id, sponsorID: sponsor.id, offerID: offer.id, name: product.name)
            changeBook { $0.gifts.append(gift) }
        }
        if offer.sendsBoxes { sendSponsorBoxes(offer, from: sponsor) }
        if let n = offer.mysteryPacks, case .mystery(let tier) = sponsor.goods {
            let packs = SponsorPacks(sponsorID: sponsor.id, offerID: offer.id, tier: tier, total: n, left: n,
                                     arrivalDay: data.day + Balance.sponsorShipDays)
            changeBook { $0.packs.append(packs) }
        }
    }

    /// Makes the units of a box deal. They are real units of the open run, so the odds are the printed ones.
    private func sendSponsorBoxes(_ offer: SponsorOffer, from sponsor: Sponsor) {
        ensureShopRuns()
        var sent = 0
        for _ in 0..<(offer.boxCount ?? 0) {
            var run: PackRun?
            var seller = sponsor.name
            var category = LedgerEntry.Category.sealed
            if let line = offer.boxLine.flatMap(MysteryLine.line) {
                ensureShopRuns()
                run = shopRun(line)
                seller = line.seller
            } else if let person = offer.boxCreator.flatMap(Influencer.id) {
                run = influencerRun(person.id) ?? startDrop(person)
                seller = person.name
                category = .singles
            }
            let terms = PackPurchase(sellerName: seller, category: category, deliveryDays: Balance.sponsorShipDays)
            if let run, buyPackUnit(runID: run.id, terms: terms, sponsor: offer.id) != nil { sent += 1 }
        }
        // With nothing to send, the deal is a cash deal.
        if let i = data.social.offers.firstIndex(where: { $0.id == offer.id }) { data.social.offers[i].boxCount = sent > 0 ? sent : nil }
    }

    /// A unit of a sponsor goes into Inventory. With no video of it, the sponsor can find out at End Day.
    func noteSponsorUnitKept(_ order: PackOrder) {
        guard let offerID = order.sponsorOfferID, order.filmed != true,
              let offer = data.social.offers.first(where: { $0.id == offerID }), let sponsor = Sponsor.of(offer) else { return }
        changeBook { $0.unfilmed = ($0.unfilmed ?? [:]).merging([offerID.uuidString: sponsor.id]) { a, _ in a } }
    }

    /// A unit of a sponsor went on camera: an opening video, or an opening on a live stream. It is a paid post.
    func noteSponsorUnitFilmed(_ order: PackOrder, views: Int) {
        guard let offerID = order.sponsorOfferID else { return }
        changeBook { $0.unfilmed?[offerID.uuidString] = nil }
        if activeDeal?.id == offerID { fillSponsorDeal(video: true, views: views, box: offerID) }
    }

    // MARK: The directory and the pitch

    var sponsorPitches: [SponsorPitch] { sponsorBook.pitches ?? [] }

    func sponsorNotes(_ id: String) -> [SponsorNote] { (sponsorBook.notes ?? []).filter { $0.sponsorID == id }.reversed() }

    func noteSponsor(_ id: String, _ text: String) {
        let note = SponsorNote(sponsorID: id, day: data.day, text: text)
        changeBook { $0.notes = Array((($0.notes ?? []) + [note]).suffix(Balance.sponsorNoteLimit)) }
    }

    func sponsorStandingText(_ id: String) -> String {
        let standing = sponsorBook.standing[id] ?? 0
        if standing <= Balance.sponsorBadStanding { return "Will not work with you" }
        if standing < 0 { return "Unhappy with you" }
        if standing >= 0.4 { return "Partner" }
        return standing >= Balance.sponsorGoodStanding ? "Likes you" : "Does not know you"
    }

    /// The asks that a company can answer.
    func sponsorAsks(_ sponsor: Sponsor) -> [SponsorAsk] { sponsor.goods == .cashOnly && !sponsor.sendsBoxes ? [.cash] : SponsorAsk.allCases }

    /// Why the player cannot pitch this company today. nil: the pitch is open.
    func sponsorPitchRefusal(_ sponsor: Sponsor) -> String? {
        let book = sponsorBook
        let pitches = sponsorPitches
        let followers = data.social.followers
        if !hasAccount { return "Start a social media account first." }
        if !creatorOpen(sponsor) { return "Meet or follow them first." }
        if followers < max(FollowerTier.thresholds[1], sponsor.minFollowers) {
            return "They want \(max(FollowerTier.thresholds[1], sponsor.minFollowers).formatted()) followers."
        }
        if pitches.contains(where: { $0.sponsorID == sponsor.id }) { return "Your pitch waits for an answer." }
        if data.social.offers.contains(where: { Sponsor.of($0)?.id == sponsor.id }) { return "You have an offer or a deal with them." }
        if (book.standing[sponsor.id] ?? 0) <= Balance.sponsorBadStanding { return "They will not work with you." }
        if let until = book.blockedUntil[sponsor.id], until > data.day { return "They do not take your pitch until day \(until + 1)." }
        if hottestCallout >= sponsorBlockHeat { return "No company signs you during this callout." }
        if data.social.offers.count + pitches.count >= Balance.sponsorOfferLimit { return "Your inbox has no room for one more offer." }
        if pitches.contains(where: { $0.day == data.day }) { return "You can send one pitch each day." }
        return nil
    }

    /// The chance of a yes. No screen shows the number. The character of the company has no part in it.
    private func sponsorPitchChance(_ sponsor: Sponsor) -> Double {
        let audience = Double(data.social.followers) / Double(sponsor.minFollowers)
        let chance = 0.25 + 0.2 * max(0, min(2, audience - 1)) + (data.social.authenticity - 0.5) * 0.5
            + (data.shorts.series.isEmpty ? 0 : 0.1) + (sponsorBook.standing[sponsor.id] ?? 0) * 0.3
        return max(0.05, min(0.9, chance))
    }

    func sponsorChanceText(_ sponsor: Sponsor) -> String {
        let chance = sponsorPitchChance(sponsor)
        return chance >= Balance.sponsorGoodChance ? "Good chance" : chance >= Balance.sponsorFairChance ? "Fair chance" : "Long shot"
    }

    func pitchSponsor(_ sponsor: Sponsor, ask: SponsorAsk) {
        guard sponsorPitchRefusal(sponsor) == nil, sponsorAsks(sponsor).contains(ask) else { return }
        let pitch = SponsorPitch(sponsorID: sponsor.id, ask: ask, day: data.day,
                                 answerDay: data.day + Int.random(in: Balance.sponsorPitchAnswerDays))
        changeBook { $0.pitches = ($0.pitches ?? []) + [pitch] }
        noteSponsor(sponsor.id, "You asked for \(ask == .both ? "cash and product" : ask.rawValue.lowercased()).")
        log("Sent a pitch to \(sponsor.name).")
        save()
    }

    private func sponsorRefusalReason(_ sponsor: Sponsor) -> String {
        if hottestCallout >= sponsorBlockHeat { return "They saw the callout about you." }
        if data.social.followers < sponsor.minFollowers * 3 / 2 { return "They want a larger audience." }
        if data.social.authenticity < 0.5 { return "They do not trust your track record." }
        if (sponsorBook.standing[sponsor.id] ?? 0) < 0 { return "They remember your last deal." }
        if data.shorts.series.isEmpty { return "They want a creator with a running series." }
        return "Their budget is used up this month."
    }

    /// Runs in `advanceSocial`: each pitch that is due gets an offer or a refusal.
    func answerSponsorPitches() -> [String] {
        let today = data.day
        let due = sponsorPitches.filter { $0.answerDay <= today }
        guard !due.isEmpty else { return [] }
        changeBook { $0.pitches?.removeAll { $0.answerDay <= today } }
        var lines: [String] = []
        for pitch in due {
            guard let sponsor = Sponsor.id(pitch.sponsorID) else { continue }
            let open = hottestCallout < sponsorBlockHeat && (sponsorBook.blockedUntil[sponsor.id] ?? 0) <= today
                && (sponsorBook.standing[sponsor.id] ?? 0) > Balance.sponsorBadStanding
                && data.social.followers >= sponsor.minFollowers
            let chance = sponsorPitchChance(sponsor)
            if open, Double.random(in: 0..<1) < chance {
                let offer = makeSponsorOffer(sponsor, ask: pitch.ask)
                data.social.offers.append(offer)
                noteSponsor(sponsor.id, "They said yes: \(sponsorOfferText(offer)).")
                lines.append("\(sponsor.name) said yes to your pitch. The offer is in your inbox.")
            } else {
                let reason = sponsorRefusalReason(sponsor)
                changeBook { $0.blockedUntil[sponsor.id] = max($0.blockedUntil[sponsor.id] ?? 0, today + Balance.sponsorRefusalBlockDays) }
                noteSponsor(sponsor.id, "They said no. \(reason)")
                lines.append("\(sponsor.name) said no to your pitch. \(reason)")
            }
        }
        return lines
    }

    // MARK: The paid video

    /// Fills one post of the deal. A deal with goods needs a video: a quick post does not fill it.
    /// `box`: the deal of the box that went on camera. A box deal fills only from its own boxes.
    func fillSponsorDeal(video: Bool, views: Int, box: UUID? = nil) {
        guard let i = data.social.offers.firstIndex(where: { $0.accepted && $0.pausedDay == nil }) else { return }
        let offer = data.social.offers[i]
        guard video || !offer.hasGoods, !offer.sendsBoxes || box == offer.id else { return }
        let sponsor = Sponsor.of(offer)
        let perPost = (offer.pay / Double(offer.posts) * 100).rounded() / 100
        if perPost > 0 { addLedger(perPost, .sponsorship, "\(offer.brand) · \(video ? "sponsored episode" : "paid post")") }
        let cost = (sponsor?.character.trustCost ?? SponsorCharacter.solid.trustCost) + (video ? 0 : Balance.sponsorQuickPostTrust)
        data.social.authenticity = max(0, data.social.authenticity - cost)
        data.social.offers[i].postsDone += 1
        let done = data.social.offers[i].postsDone >= offer.posts
        if done {
            data.social.offers.remove(at: i)
            if let sponsor { noteSponsor(sponsor.id, "You completed a deal.") }
        }
        var act: UUID?
        if let sponsor, sponsor.character == .shady {
            act = recordHiddenAct(.shadySponsor, weight: 1, note: "Paid video for \(sponsor.name)", witnesses: views,
                                  sourceID: offer.id)
        }
        changeBook { book in
            if done, let sponsor { book.standing[sponsor.id] = min(1, (book.standing[sponsor.id] ?? 0) + Balance.sponsorDealStanding) }
            if video {
                for k in book.gifts.indices where book.gifts[k].offerID == offer.id && book.gifts[k].opened { book.gifts[k].filmed = true }
            }
            if let sponsor, let act {
                if let k = book.scandals.firstIndex(where: { $0.offerID == offer.id }) {
                    book.scandals[k].actIDs.append(act)
                } else {
                    book.scandals.append(SponsorScandal(offerID: offer.id, sponsorID: sponsor.id, actIDs: [act]))
                }
            }
        }
    }

    /// A sponsored video of one rip, with no series. The best pull sets the quality.
    @discardableResult
    func postSponsoredVideo(_ rip: RipEpisode) -> SocialPost? {
        guard let deal = activeDeal else { return nil }
        let video = post(.sponsored, subject: "\(deal.brand): \(rip.bestName)", value: rip.bestValue,
                         reachFactor: episodeReach(rip.ripID), sponsorVideo: true)
        if let video { noteEpisodeViews(rip.ripID, video.views) }
        return video
    }

    // MARK: Mystery packs of a sponsor

    /// Opens one pack of a sponsor. `onCamera` posts a video: a sponsored video during the deal of that sponsor, and a
    /// normal video at other times. Returns the reveal.
    func openSponsorPack(_ id: UUID, onCamera: Bool) -> MysteryReveal? {
        guard let p = sponsorBook.packs.first(where: { $0.id == id }), p.left > 0, data.day >= p.arrivalDay,
              !onCamera || activeDeal?.id == p.offerID || (hasAccount && shortBlock(nil, long: false) == nil) else { return nil }
        let paid = onCamera && activeDeal?.id == p.offerID
        let sponsor = Sponsor.id(p.sponsorID)
        let pack = p.pack
        var result = openRepack(pack)
        let worth = { (box: MysteryContents) in box.cards.reduce(0) { $0 + $1.market } + box.sealed.reduce(0) { $0 + self.market(of: $1) } }
        // A shady company sends a creator better packs than it sells.
        if sponsor?.character == .shady {
            let second = openRepack(pack)
            if worth(second) > worth(result) { result = second }
        }
        for i in result.cards.indices {
            result.cards[i].paid = 0
            result.cards[i].acquiredDay = data.day
            if result.cards[i].grade == nil { data.raw.append(result.cards[i]) } else { data.slabs.append(result.cards[i]) }
        }
        for i in result.sealed.indices {
            result.sealed[i] = result.sealed[i].repaid(0, day: data.day)
            data.sealed.append(result.sealed[i])
        }
        // The best item names the video and the log line.
        let best = (result.cards.map { ($0.print.name, $0.market) } + result.sealed.map { ($0.name, market(of: $0)) })
            .max { $0.1 < $1.1 } ?? (pack.name, 0)
        takeSponsorPack(id, risk: !paid)
        log("Opened a \(pack.name.lowercased()) from \(sponsor?.name ?? "a sponsor"): \(best.0).")
        if paid {
            post(.sponsored, subject: "\(sponsor?.name ?? "Sponsor"): \(best.0)", value: best.1, sponsorVideo: true)
        } else if onCamera {
            postShort(seriesID: nil, subject: "Opened a \(pack.name.lowercased()) from \(sponsor?.name ?? "a sponsor")",
                      quality: Balance.packVideoQuality, long: false, finale: false)
        }
        save()
        return MysteryReveal(pack: pack, price: 0, contents: result)
    }

    func sponsorPackSalePrice(_ p: SponsorPacks) -> Double { (p.pack.price * Balance.sponsorPackResale * 100).rounded() / 100 }

    func sellSponsorPack(_ id: UUID) {
        guard let p = sponsorBook.packs.first(where: { $0.id == id }), p.left > 0, data.day >= p.arrivalDay else { return }
        let price = sponsorPackSalePrice(p)
        let name = Sponsor.id(p.sponsorID)?.name ?? "Sponsor"
        addLedger(price, .sale, "\(name) · \(p.pack.name.lowercased())")
        noteSale(price)
        takeSponsorPack(id, risk: true)
        log("Sold a \(p.pack.name.lowercased()) from \(name).", cash: price)
        save()
    }

    private func takeSponsorPack(_ id: UUID, risk: Bool) {
        let offers = Set(data.social.offers.map(\.id))
        changeBook { book in
            guard let i = book.packs.firstIndex(where: { $0.id == id }) else { return }
            book.packs[i].left -= 1
            if risk, offers.contains(book.packs[i].offerID) { book.packs[i].risk = true }
            if book.packs[i].left <= 0, !book.packs[i].risk { book.packs.remove(at: i) }
        }
    }

    // MARK: What happens to the goods

    /// The gifts that a sealed item belongs to: the item itself, or the product that its pack came from.
    private func giftIDs(of ids: Set<UUID>) -> Set<UUID> {
        ids.union(data.sealed.filter { ids.contains($0.id) }.compactMap(\.brokenFrom))
    }

    /// A pack of a watched product is opened. Call it before the item leaves the inventory.
    func noteSponsorGiftOpened(_ sourceID: UUID) {
        guard !sponsorBook.gifts.isEmpty else { return }
        let ids = giftIDs(of: [sourceID])
        changeBook { book in
            for k in book.gifts.indices where ids.contains(book.gifts[k].id) { book.gifts[k].opened = true }
        }
    }

    /// Theft and damage are not the player's fault. Call it before the items leave the inventory.
    func noteSponsorGiftsLost(_ ids: Set<UUID>) {
        guard !sponsorBook.gifts.isEmpty else { return }
        let ids = giftIDs(of: ids)
        changeBook { book in
            for k in book.gifts.indices where ids.contains(book.gifts[k].id) { book.gifts[k].lost = true }
        }
    }

    /// Every sealed id that the player still owns, also out on loan or in pawn.
    private var heldGiftIDs: Set<UUID> {
        var items = data.sealed
        items += data.favors.compactMap { $0.settled ? nil : $0.lent }
        items += data.debt.pawns.compactMap(\.sealed)
        items += data.machines.flatMap { $0.stock.map(\.item) }
        return Set(items.map(\.id) + items.compactMap(\.brokenFrom))
    }

    /// Ends a deal early. Goods that are not used go back. Used goods with no video cost trust.
    func dropSponsor(_ offerID: UUID) {
        guard let offer = data.social.offers.first(where: { $0.id == offerID && $0.accepted }) else { return }
        let book = sponsorBook
        var used = false
        if offer.sendsBoxes {
            let unopened = data.creator.orders.filter { $0.sponsorOfferID == offerID }
            if offer.postsDone == 0 {
                used = unopened.count < (offer.boxCount ?? 0)
                data.creator.orders.removeAll { $0.sponsorOfferID == offerID }
            }
            changeBook { $0.unfilmed?[offerID.uuidString] = nil }
        }
        if offer.postsDone == 0 {
            for gift in book.gifts where gift.offerID == offerID && !gift.lost {
                let back = data.sealed.filter { ($0.id == gift.id || $0.brokenFrom == gift.id) && $0.status != .inMysteryPool }
                if gift.opened || back.isEmpty {
                    used = used || !gift.filmed
                } else {
                    let ids = Set(back.map(\.id))
                    cancelHolds(ids)
                    data.sealed.removeAll { ids.contains($0.id) }
                }
            }
            used = used || book.packs.contains { $0.offerID == offerID && $0.left < $0.total }
        }
        data.social.offers.removeAll { $0.id == offerID }
        // Half of the talk goes away with the deal.
        for i in data.hiddenActs.indices where data.hiddenActs[i].sourceID == offerID && !data.hiddenActs[i].exposed {
            data.hiddenActs[i].weight /= 2
        }
        let sponsorID = Sponsor.of(offer)?.id
        changeBook { book in
            book.gifts.removeAll { $0.offerID == offerID }
            if offer.postsDone == 0 { book.packs.removeAll { $0.offerID == offerID } }
            for k in book.packs.indices where book.packs[k].offerID == offerID { book.packs[k].risk = false }
            book.packs.removeAll { $0.left <= 0 }
        }
        if used, let sponsorID {
            punishSponsorMisuse(sponsorID)
            log("You dropped \(offer.brand) after you used their product. It cost you authenticity.")
        } else {
            log("You dropped the \(offer.brand) deal.")
        }
        if let sponsorID { noteSponsor(sponsorID, used ? "You dropped a deal after you used their product." : "You dropped a deal.") }
        save()
    }

    private func punishSponsorMisuse(_ sponsorID: String) {
        data.social.authenticity = max(0, data.social.authenticity - Balance.sponsorFindOutTrust)
        let until = data.day + Balance.sponsorFindOutBlockDays
        changeBook { book in
            book.blockedUntil[sponsorID] = until
            book.standing[sponsorID] = max(-1, (book.standing[sponsorID] ?? 0) - Balance.sponsorFindOutStanding)
        }
    }

    /// A deal ran past its deadline. `advanceSocial` removes the offer.
    func noteSponsorDeadlineMissed(_ offer: SponsorOffer) {
        guard let sponsor = Sponsor.of(offer) else { return }
        noteSponsor(sponsor.id, "You missed a deadline.")
        changeBook { book in
            book.standing[sponsor.id] = max(-1, (book.standing[sponsor.id] ?? 0) - sponsor.character.missedStanding)
        }
    }

    /// Follower tier 2: a company that likes you sends a free product every 4 weeks (docs/04).
    func sponsorFreeProduct() -> String? {
        let book = sponsorBook
        let friends = sponsorsForOffers.filter { (book.standing[$0.id] ?? 0) >= Balance.sponsorGoodStanding }
        guard followerTier >= 2, data.day - data.lastFreeProductDay >= Balance.freeProductDays,
              let friend = friends.randomElement(), let p = sponsorProducts.randomElement() else { return nil }
        data.lastFreeProductDay = data.day
        data.sealed.append(SealedItem(setSlug: p.homeSlug, name: p.name, packs: p.packs, paid: 0, acquired: .now,
                                      source: "Free from \(friend.name)", productID: p.id, acquiredDay: data.day))
        return "\(friend.name) sent you a free \(p.name)."
    }

    /// Runs at End Day, after every system that can take an item: what the sponsors find out, and the scandals.
    func sponsorsEndDay() -> [String] {
        guard data.social.sponsorBook != nil else { return [] }
        var lines: [String] = []
        var book = sponsorBook
        let held = heldGiftIDs
        let offers = Set(data.social.offers.map(\.id))
        func found() -> Bool { Double.random(in: 0..<1) < Balance.sponsorFindOutChance }
        // One entry for each deal that the company found out about.
        var caught: [UUID: (sponsor: String, what: String)] = [:]
        var watched: [SponsorGift] = []
        for gift in book.gifts where !gift.lost {
            if gift.opened {
                if !gift.filmed, found() { caught[gift.offerID] = (gift.sponsorID, "you ripped \(gift.name) off camera") }
            } else if held.contains(gift.id) {
                if offers.contains(gift.offerID) { watched.append(gift) }
            } else if found() {
                caught[gift.offerID] = (gift.sponsorID, "you sold \(gift.name)")
            }
        }
        book.gifts = watched
        for i in book.packs.indices where book.packs[i].risk {
            book.packs[i].risk = false
            if found() { caught[book.packs[i].offerID] = (book.packs[i].sponsorID, "their packs did not go on camera") }
        }
        for (key, sponsor) in book.unfilmed ?? [:] {
            if let id = UUID(uuidString: key), offers.contains(id), found() { caught[id] = (sponsor, "you opened their box off camera") }
        }
        book.unfilmed = nil
        book.packs.removeAll { $0.left <= 0 }
        book.gifts.removeAll { caught[$0.offerID] != nil }
        data.social.sponsorBook = book
        for (offerID, why) in caught {
            data.social.offers.removeAll { $0.id == offerID }
            punishSponsorMisuse(why.sponsor)
            noteSponsor(why.sponsor, "They found out that \(why.what).")
            lines.append("\(Sponsor.id(why.sponsor)?.name ?? "A sponsor") found out that \(why.what). The deal is over, and it cost you authenticity.")
        }
        sponsorScandalsEndDay()
        return lines
    }

    /// A scandal makes the talk about the paid videos of a shady company one callout.
    private func sponsorScandalsEndDay() {
        var scandals = sponsorBook.scandals
        guard !scandals.isEmpty else { return }
        let offers = Set(data.social.offers.map(\.id))
        let today = data.day
        for i in scandals.indices.reversed() {
            var s = scandals[i]
            if s.endDay == nil, !offers.contains(s.offerID) { s.endDay = today + Balance.sponsorScandalDays }
            scandals[i] = s
            let quiet = data.hiddenActs.filter { s.actIDs.contains($0.id) && !$0.exposed && $0.revealDay == nil }
            if let end = s.endDay, today > end {
                for act in quiet { retireHiddenAct(act.id) }
                scandals.remove(at: i)
            } else if let first = quiet.first,
                      Double.random(in: 0..<1) < Balance.sponsorScandalChance,
                      let k = data.hiddenActs.firstIndex(where: { $0.id == first.id }) {
                let weight = min(3, quiet.reduce(0) { $0 + $1.weight })
                for act in quiet.dropFirst() { retireHiddenAct(act.id) }
                data.hiddenActs[k].weight = weight
                data.hiddenActs[k].revealDay = today
                scandals.remove(at: i)
            }
        }
        changeBook { $0.scandals = scandals }
    }
}
