import Foundation

// Counterfeit risk (docs/14-counterfeit-risk.md).

/// How good a fake is. The tier sets how each check catches it.
enum FakeTier: Int, Codable, Comparable, CaseIterable {
    /// An obvious bootleg: the eyeball check almost always catches it.
    case bootleg
    /// A convincing fake: it needs the paid check or the tool.
    case convincing
    /// A professional counterfeit: only full grading is sure.
    case professional

    static func < (a: FakeTier, b: FakeTier) -> Bool { a.rawValue < b.rawValue }

    var label: String {
        switch self {
        case .bootleg: "Obvious bootleg"
        case .convincing: "Convincing fake"
        case .professional: "Professional counterfeit"
        }
    }
}

/// Where an item came from. Each source has its own fake rate (docs/14-counterfeit-risk.md, Where the risk lives).
enum FakeSource: Hashable, Codable {
    /// Pokemon Center, Amazon, camping, big stores, and the game shop shelf: no risk.
    case none
    case reseller
    case ebay
    case facebook
    case garageSale
    case estateSale
    /// A stranger at a show or a meet.
    case stranger
    /// A contact the game remembers. A better relationship means less risk.
    case contact(StandingLevel)
    /// The game shop display case and buy-ins.
    case shopCase
    case wholesale
    /// The gray plug (Model/Plug.swift).
    case plug
    /// A thrift store, the antique mall, and the pawn shop's sealed product (Model/Hunting.swift).
    case thrift
    case antique
    case pawn

    var rate: Double {
        switch self {
        case .none, .wholesale: 0
        case .reseller: Balance.fakeRateReseller
        case .ebay: Balance.fakeRateEbay
        case .facebook: Balance.fakeRateFacebook
        case .garageSale: Balance.fakeRateGarageSale
        case .estateSale: Balance.fakeRateEstateSale
        case .stranger: Balance.fakeRateStranger
        case .contact(let level): level.rank <= 1 ? Balance.fakeRateFamiliar : Balance.fakeRateRegular
        case .shopCase: Balance.fakeRateShopCase
        case .plug: Balance.fakeRatePlug
        case .thrift: Balance.fakeRateThrift
        case .antique: Balance.fakeRateAntique
        case .pawn: Balance.fakeRatePawn
        }
    }
}

/// A sale of a fake that the buyer found out about. It resolves on `dayFound` (docs/15-selling.md, Bad sales).
struct BadSale: Codable, Identifiable, Hashable {
    var id = UUID()
    let item: String
    let channel: String
    let price: Double
    var contactID: String?
    var shop: LocalStore?
    /// The player knew the item was fake when they sold it.
    let known: Bool
    /// The platform refunds the buyer from the player's cash.
    let refunds: Bool
    let dayFound: Int
    /// The account that took the sale. The refund comes out of it. Nil: the player's own account (docs/71-financial-audit.md, A4).
    var account: MoneyAccount?
}

extension Balance {
    // The chance that one item from a source is a fake, before the age and hype factors.
    static let fakeRateReseller = 0.04
    static let fakeRateEbay = 0.08
    static let fakeRateFacebook = 0.10
    static let fakeRateGarageSale = 0.12
    static let fakeRateEstateSale = 0.08
    static let fakeRateStranger = 0.05
    static let fakeRateFamiliar = 0.02
    static let fakeRateRegular = 0.005
    static let fakeRateShopCase = 0.01
    /// The plug. `Counterfeit.rate` halves a sealed rate and multiplies hot product (over 2 × MSRP) by 1.5, so 0.055
    /// gives about 4.1% for each hot case.
    static let fakeRatePlug = 0.055
    /// The hunting places: medium at a thrift store, medium to high at the antique mall, and medium on pawn shop
    /// sealed. A pawn shop slab uses the shop case rate: the pawnbroker checks it.
    static let fakeRateThrift = 0.08
    static let fakeRateAntique = 0.10
    static let fakeRatePawn = 0.10
    /// Sealed product is resealed less often than a single is faked.
    static let fakeRateSealedFactor = 0.5
    /// Vintage is faked the most. Older sets a little more than new ones.
    static let fakeAgeVintage = 3.0
    static let fakeAgeOlder = 1.5
    /// A hyped product, at over 2x MSRP, is faked more.
    static let fakeHypeFactor = 1.5
    /// The share of fakes at each tier: bootleg, convincing, professional.
    static let fakeTierWeights = [0.5, 0.35, 0.15]
    /// The chance that a look by eye catches each tier.
    static let eyeballCatch = [0.90, 0.15, 0.0]
    /// Paid authentication of one card: cheaper and faster than grading.
    static let authenticationFee = 8.0
    static let authenticationDays = 3
    /// The authentication tool misses a professional counterfeit this often.
    static let authToolMissChance = 0.10
    /// The chance that the buyer of a fake finds out, by tier, plus a bonus when the player knew.
    static let fakeFoundChance = [0.90, 0.60, 0.25]
    static let knownFakeFoundBonus = 0.30
    /// The buyer finds out 2 to 10 days after the sale.
    static let fakeFoundDays = 2...10
    /// The game shop buylist checks each card first, by tier.
    static let shopDetectChance = [0.95, 0.70, 0.40]
    /// A bad sale goes public with this chance, plus 10% for each reputation tier and each follower tier.
    static let publicScamBase = 0.30
    static let publicScamTierStep = 0.10
    static let fakeSoldReputationCost = 40
    static let fakeSoldContactCost = 20
    static let shopFakeStandingCost = 20
    /// A buyer at a show or a meet who catches a fake at the table.
    static let fakeCaughtReputationCost = 10
    static let fakeCaughtContactCost = 10
}

/// The rolls for fakes. The rates come from `Balance`.
enum Counterfeit {
    /// The chance that this item is a fake.
    static func rate(source: FakeSource, sealed: Bool, slug: String?, market: Double, msrp: Double?) -> Double {
        // The "Fake cards" house rule scales each source (Model/HouseRules.swift).
        var rate = source.rate * HouseRules.value(.fakeCards)
        guard rate > 0 else { return 0 }
        if let slug {
            if Balance.vintageSets.contains(slug) { rate *= Balance.fakeAgeVintage }
            else if Balance.olderSets.contains(slug) { rate *= Balance.fakeAgeOlder }
        }
        if sealed {
            rate *= Balance.fakeRateSealedFactor
            if let msrp, msrp > 0, market / msrp > 2 { rate *= Balance.fakeHypeFactor }
        }
        return min(0.6, rate)
    }

    /// The tier for a roll in 0..<1.
    static func tier(roll: Double) -> FakeTier {
        var r = roll
        for (i, w) in Balance.fakeTierWeights.enumerated() {
            if r < w { return FakeTier(rawValue: i) ?? .bootleg }
            r -= w
        }
        return .professional
    }

    /// A fake, or nil, with the system random generator.
    static func roll(source: FakeSource, sealed: Bool, slug: String?, market: Double, msrp: Double? = nil) -> FakeTier? {
        guard Double.random(in: 0..<1) < rate(source: source, sealed: sealed, slug: slug, market: market, msrp: msrp) else { return nil }
        return tier(roll: Double.random(in: 0..<1))
    }

    /// A fake, or nil, with a seeded generator, so a day's stock stays the same.
    static func roll(source: FakeSource, sealed: Bool, slug: String?, market: Double, msrp: Double? = nil, _ r: inout SeededRandom) -> FakeTier? {
        let first = r.double(0...1)
        let second = r.double(0...1)
        guard first < rate(source: source, sealed: sealed, slug: slug, market: market, msrp: msrp) else { return nil }
        return tier(roll: second)
    }

    /// Whether a look by eye catches the fake. `tired` is the tired factor (1 is rested).
    static func eyeballCatches(_ tier: FakeTier, tired: Double = 1) -> Bool {
        Double.random(in: 0..<1) < Balance.eyeballCatch[tier.rawValue] * tired
    }

    static func eyeballCatches(_ tier: FakeTier, tired: Double = 1, _ r: inout SeededRandom) -> Bool {
        r.double(0...1) < Balance.eyeballCatch[tier.rawValue] * tired
    }

    /// The same item always gives the same reading: a hash of its id decides.
    static func eyeballCatches(_ tier: FakeTier, id: UUID) -> Bool {
        unit(id, salt: 1) < Balance.eyeballCatch[tier.rawValue]
    }

    /// The tool misses a professional counterfeit 1 time in 10, and the same card always reads the same.
    static func toolMisses(_ tier: FakeTier, id: UUID) -> Bool {
        tier == .professional && unit(id, salt: 2) < Balance.authToolMissChance
    }

    /// A stable number in 0..<1 from an id.
    static func unit(_ id: UUID, salt: UInt64) -> Double {
        var hash: UInt64 = 1469598103934665603 &+ salt &* 7919
        for b in id.uuidString.utf8 { hash = (hash ^ UInt64(b)) &* 1099511628211 }
        return Double(hash % 10_000) / 10_000
    }

    /// The tells that the player can see on a fake.
    static func tells(_ tier: FakeTier, sealed: Bool) -> String {
        if sealed {
            switch tier {
            case .bootleg: "The wrap seam is glued, not heat sealed, and the print is blurry."
            case .convincing: "The wrap looks right. The weight feels a little light."
            case .professional: "Nothing to see. It looks factory fresh."
            }
        } else {
            switch tier {
            case .bootleg: "The cardstock is soft, the colors are flat, and the back is the wrong blue."
            case .convincing: "The print is sharp. The holo pattern is a little off."
            case .professional: "Nothing to see. Only a grader can tell."
            }
        }
    }
}

@MainActor
extension GameStore {
    // MARK: - Reading

    /// The player's tired factor for a look by eye (docs/16-time-and-day.md, Late nights).
    var tiredFactor: Double { data.tiredToday }

    /// The fake source for a stranger or a contact.
    func fakeSource(contact id: String?, fallback: FakeSource) -> FakeSource {
        guard let id, contact(id) != nil else { return fallback }
        return .contact(level(id))
    }

    /// What the eyeball check says about an owned card: nil when it looks right.
    func eyeballWarning(_ card: OwnedCard) -> String? {
        guard let tier = card.fake, card.fakeKnown != true, Counterfeit.eyeballCatches(tier, id: card.id) else { return nil }
        return Counterfeit.tells(tier, sealed: false)
    }

    func eyeballWarning(_ item: SealedItem) -> String? {
        guard let tier = item.fake, item.fakeKnown != true, Counterfeit.eyeballCatches(tier, id: item.id) else { return nil }
        return Counterfeit.tells(tier, sealed: true)
    }

    /// The authentication tool's reading: true is real, false is fake, nil when the player has no tool.
    func toolReading(fake: FakeTier?, id: UUID) -> Bool? {
        guard hasUpgrade(.authTool) else { return nil }
        guard let fake else { return true }
        return Counterfeit.toolMisses(fake, id: id)
    }

    /// The market value of a card as if it were real: what a buyer who does not know pays.
    func realMarket(of item: SealedItem) -> Double {
        if let units = item.caseUnits, let product = SetLibrary.product(item.productID) {
            return CaseMath.market(product, units: units)
        }
        if let product = SetLibrary.product(item.productID, in: item.setSlug) { return product.market }
        return (SetLibrary.set(item.setSlug).packCost ?? 0) * Double(item.packs) * (1 + (PriceCycle.index() - 1) * 0.6)
    }

    // MARK: - The fake guard

    /// What the player's own checks say: the look by eye, or the authentication tool. On sealed product the tool reads
    /// only with the seal inspection kit, the same as the Authenticity box (Inventory/DetailViews.swift).
    func readsFake(fake: FakeTier?, id: UUID, sealed: Bool) -> Bool {
        guard let fake else { return false }
        if Counterfeit.eyeballCatches(fake, id: id) { return true }
        guard hasUpgrade(.authTool), !sealed || hasUpgrade(.sealInspectionKit) else { return false }
        return !Counterfeit.toolMisses(fake, id: id)
    }

    /// The fake guard (docs/14-counterfeit-risk.md, The fake guard). An item that the player's own checks read as fake
    /// becomes a known fake, so no sale path sells it by accident. A listing that can come down comes down, and an
    /// online listing of store stock ends. An item that is away (at a grader, consigned, in a running auction, or on its
    /// way) waits until it is back. `save` calls this, so every change to the items passes through it.
    func applyFakeReadings() {
        func free(_ status: ItemStatus?) -> Bool {
            switch status {
            case nil, .inStore, .inStorage, .stockroom: true
            case .listed: status?.isRemovableListing == true
            default: false
            }
        }
        // A show or a stream holds its own list of the items, so the filter waits until it ends. The guard still marks.
        if hasUpgrade(.fakeFilter), activeEvent == nil, activeStream == nil {
            removeFakes(free)
            return
        }
        var names: [String] = []
        var caught = Set<UUID>()
        var pulled = 0
        var raw = data.raw, slabs = data.slabs, sealed = data.sealed
        func guardCard(_ card: inout OwnedCard) {
            guard card.fakeKnown != true, free(card.status), readsFake(fake: card.fake, id: card.id, sealed: false) else { return }
            if card.status?.isRemovableListing == true { card.status = nil; pulled += 1 }
            if card.onlineListing != nil { card.onlineListing = nil; pulled += 1 }
            card.fakeKnown = true
            names.append(card.print.name)
            caught.insert(card.id)
        }
        for i in raw.indices where raw[i].fake != nil && raw[i].fakeKnown != true { guardCard(&raw[i]) }
        for i in slabs.indices where slabs[i].fake != nil && slabs[i].fakeKnown != true { guardCard(&slabs[i]) }
        for i in sealed.indices where sealed[i].fake != nil && sealed[i].fakeKnown != true {
            // Perk 21 (Vik): a resealed item gets its mark when the player buys it (Model/Perks.swift).
            guard free(sealed[i].status),
                  readsFake(fake: sealed[i].fake, id: sealed[i].id, sealed: true) || perkSpotsReseal(sealed[i]) else { continue }
            if sealed[i].status?.isRemovableListing == true { sealed[i].status = nil; pulled += 1 }
            if sealed[i].onlineListing != nil { sealed[i].onlineListing = nil; pulled += 1 }
            sealed[i].fakeKnown = true
            names.append(sealed[i].name)
            caught.insert(sealed[i].id)
        }
        guard !caught.isEmpty else { return }
        data.raw = raw
        data.slabs = slabs
        data.sealed = sealed
        data.fbOffers.removeAll { caught.contains($0.itemID) }
        let list = names.count <= 3 ? names.joined(separator: ", ") : "\(names.prefix(3).joined(separator: ", ")) and \(names.count - 3) more"
        log("Fake guard: your checks caught \(names.count == 1 ? "a fake" : "\(names.count) fakes"): \(list). "
            + "\(names.count == 1 ? "It is" : "They are") marked FAKE and will not sell by accident."
            + (pulled > 0 ? " The listing\(pulled == 1 ? "" : "s") came down." : ""))
    }

    /// The fake filter upgrade: every fake that is not away leaves the inventory, detected or not. The cost counts as
    /// opened money, the same as `discardFake`.
    private func removeFakes(_ free: (ItemStatus?) -> Bool) {
        let cards = (data.raw + data.slabs).filter { $0.fake != nil && free($0.status) }
        let items = data.sealed.filter { $0.fake != nil && free($0.status) }
        let names = cards.map(\.print.name) + items.map(\.name)
        guard !names.isEmpty else { return }
        let ids = Set(cards.map(\.id) + items.map(\.id))
        data.openedPaid += cards.reduce(0) { $0 + ($1.paid ?? 0) } + items.reduce(0) { $0 + $1.paid }
        data.raw.removeAll { ids.contains($0.id) }
        data.slabs.removeAll { ids.contains($0.id) }
        data.sealed.removeAll { ids.contains($0.id) }
        data.fbOffers.removeAll { ids.contains($0.itemID) }
        let list = names.count <= 3 ? names.joined(separator: ", ") : "\(names.prefix(3).joined(separator: ", ")) and \(names.count - 3) more"
        log("Fake filter: removed \(names.count == 1 ? "a fake" : "\(names.count) fakes"): \(list).")
    }

    // MARK: - Authentication

    /// Sends cards to a paid authenticator: cheaper and faster than grading (docs/14, Detection).
    func authenticate(_ ids: Set<UUID>) {
        let cards = (data.raw + data.slabs).filter { ids.contains($0.id) && $0.status == nil && !$0.isVerified && $0.fakeKnown != true }
        guard !cards.isEmpty else { return }
        let fee = Balance.authenticationFee * Double(cards.count)
        guard canAfford(fee) else { return }
        let ledgerID = addLedger(-fee, .authentication, "\(cards.count) card\(cards.count == 1 ? "" : "s") authenticated", pending: true)
        let set = Set(cards.map(\.id))
        for i in data.raw.indices where set.contains(data.raw[i].id) {
            data.raw[i].status = .atAuthenticator(daysLeft: Balance.authenticationDays, ledgerID: ledgerID)
        }
        for i in data.slabs.indices where set.contains(data.slabs[i].id) {
            data.slabs[i].status = .atAuthenticator(daysLeft: Balance.authenticationDays, ledgerID: ledgerID)
        }
        log("Sent \(cards.count) card\(cards.count == 1 ? "" : "s") for authentication (\(Balance.authenticationDays) days).", cash: -fee)
        save()
    }

    /// One card back from the authenticator. Returns the morning line.
    func authenticationResult(_ card: inout OwnedCard) -> String {
        card.status = nil
        if card.fake != nil {
            card.fakeKnown = true
            return "Authentication: your \(card.print.name) is a fake (\(card.fake?.label.lowercased() ?? "")). It is worth nothing."
        }
        card.verified = true
        return "Authentication: your \(card.print.name) is real."
    }

    /// The player found out for themself: the card is a fake.
    func markFakeKnown(cardID: UUID) {
        for i in data.raw.indices where data.raw[i].id == cardID && data.raw[i].fake != nil { data.raw[i].fakeKnown = true }
        for i in data.slabs.indices where data.slabs[i].id == cardID && data.slabs[i].fake != nil { data.slabs[i].fakeKnown = true }
        save()
    }

    func markFakeKnown(sealedID: UUID) {
        for i in data.sealed.indices where data.sealed[i].id == sealedID && data.sealed[i].fake != nil { data.sealed[i].fakeKnown = true }
        save()
    }

    /// The fake tier of a sealed item in the rip queue, by the item or by the product it came out of.
    func fakeOf(sourceID: UUID) -> FakeTier? {
        data.sealed.first { $0.id == sourceID }?.fake ?? data.sealed.first { $0.brokenFrom == sourceID }?.fake
    }

    /// The tear showed a resealed product. Every pack that came out of it is a known fake now.
    func foundResealed(sourceID: UUID, name: String) {
        var count = 0
        for i in data.sealed.indices where data.sealed[i].id == sourceID || data.sealed[i].brokenFrom == sourceID {
            if data.sealed[i].fake == nil { data.sealed[i].fake = .convincing }
            if data.sealed[i].fakeKnown != true {
                data.sealed[i].fakeKnown = true
                count += 1
            }
        }
        log("The \(name) was resealed. Someone opened it and took the hits.\(count > 0 ? " Its other packs are worthless too." : "")")
        save()
    }

    /// Throws a known fake away. It is worth nothing, and selling it is a scam.
    func discardFake(_ id: UUID) {
        if let card = card(id), card.isKnownFake, card.status == nil {
            data.openedPaid += card.paid ?? 0
            data.raw.removeAll { $0.id == id }
            data.slabs.removeAll { $0.id == id }
            log("Threw away the fake \(card.print.name).")
        } else if let item = data.sealed.first(where: { $0.id == id }), item.isKnownFake, item.status == nil {
            data.openedPaid += item.paid
            data.sealed.removeAll { $0.id == id }
            log("Threw away the resealed \(item.name).")
        }
        save()
    }

    // MARK: - Selling a fake

    /// A sale of a fake. Rolls whether the buyer finds out. `refunds` is true on a platform that refunds the buyer.
    /// `sealed` is true when the item is a resealed product. When the buyer does not find a fake that the player knew,
    /// the sale becomes a hidden act: a third party can still find it (docs/35-callouts.md). A buyer who finds it
    /// already costs reputation in `counterfeitsEndDay`, so that sale records no act.
    func recordBadSale(item: String, channel: String, price: Double, fake: FakeTier, known: Bool, refunds: Bool,
                       contactID: String? = nil, shop: LocalStore? = nil, sealed: Bool = false, account: MoneyAccount? = nil) {
        var chance = Balance.fakeFoundChance[fake.rawValue]
        if known { chance += Balance.knownFakeFoundBonus }
        guard Double.random(in: 0..<1) < chance else {
            if known {
                recordHiddenAct(sealed ? .sellResealed : .counterfeitSold, weight: max(0.5, min(2, price / 100)),
                                note: "\(item) on \(channel)", contactID: contactID, refund: price)
            }
            return
        }
        data.badSales.append(BadSale(item: item, channel: channel, price: price, contactID: contactID, shop: shop, known: known,
                                     refunds: refunds, dayFound: data.day + Int.random(in: Balance.fakeFoundDays),
                                     account: account ?? (activeAccount == .business ? .business : nil)))
    }

    /// Bad sales that came out today (docs/14, Consequences; docs/15, Bad sales and scam accusations).
    func counterfeitsEndDay() -> [String] {
        var lines: [String] = []
        for sale in data.badSales where sale.dayFound == data.day {
            var line = "The buyer of your \(sale.item) on \(sale.channel) found out it was a fake."
            if sale.refunds {
                addLedger(-sale.price, .refund, "Refund · fake \(sale.item)", account: sale.account ?? .personal)
                line += " \(sale.channel) refunded them \(money(sale.price)) from your account."
            }
            addReputation(-Balance.fakeSoldReputationCost)
            if let id = sale.contactID { addPoints(id, -Balance.fakeSoldContactCost) }
            if let shop = sale.shop {
                var state = self.shop(shop)
                state.points = max(0, state.points - Balance.shopFakeStandingCost)
                data.shops[shop.rawValue] = state
            }
            let publicChance = Balance.publicScamBase + Balance.publicScamTierStep * Double(reputationTier + followerTier)
            #if DEBUG
            let goesPublic = Double.random(in: 0..<1) < publicChance
            #else
            let goesPublic = Double.random(in: 0..<1) < publicChance
            #endif
            // The post is a product integrity callout. This sale already took the reputation and the contact points
            // above, so the callout takes none (`repPaid`, no `contactID`). Its heat can still cost followers at the end.
            if goesPublic, let callout = startCallout(.productIntegrity, truth: true, receipts: true,
                                                      heat: sale.known ? 75 : 60, accuser: .person("The buyer"),
                                                      text: "The buyer of your \(sale.item) posted that it was a fake.",
                                                      force: true, contactID: nil, refund: sale.refunds ? 0 : sale.price,
                                                      repPaid: true) {
                line += " They posted about it. Word is getting around."
                lines.append(callout)
            }
            lines.append(line)
        }
        let today = data.day
        data.badSales.removeAll { $0.dayFound <= today }
        return lines
    }

    #if DEBUG
    // MARK: - Test tools
    #endif
}
