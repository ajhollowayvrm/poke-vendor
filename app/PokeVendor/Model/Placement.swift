import Foundation

// Inventory by place (docs/66-inventory-by-place.md, Part 1). Each item has three facts: its place, its owner, and its
// activity. The game computes them from the saved status and flags. Every Inventory screen reads `placement(of:)`, and
// no screen reads `status`, `fromStore`, `backRoom`, or `onlineListing` to find a place.

/// Where an item is. The Inventory place switch shows these, in this order.
enum ItemPlace: String, CaseIterable, Hashable, Codable {
    case home = "Home", store = "Store", unit = "Unit", away = "Away"
}

/// The part of the store that holds an item.
enum StoreArea: String, Hashable {
    /// The sealed shelf and the card cases: customers see it.
    case floor
    /// The loose-pack display.
    case packDisplay
    /// Off the floor: cases, loose back stock, and the player's own items.
    case backRoom
}

/// The group of an item that is out of the player's hands. The raw value is the group header.
enum AwayGroup: String, CaseIterable, Hashable {
    case grading = "GRADING", auth = "AUTH", consigned = "CONSIGNED", auction = "AUCTION", rented = "RENTED"
}

/// Who owns an item. A sale of store stock pays the business account (docs/42-two-inventories.md).
enum ItemOwner: String, Hashable {
    case player, store
}

struct ItemPlacement: Hashable {
    var place: ItemPlace
    /// Set only for the store place.
    var area: StoreArea?
    /// Set only for the away place.
    var away: AwayGroup?
    var owner: ItemOwner
    /// The activity tag, or nil when the item does nothing now.
    var activity: String?
    /// Why the item cannot move now, or nil when it can.
    var lock: String?

    var canMove: Bool { lock == nil }

    /// The place word for a search result: "Back room", "Pack display", "Grading".
    var word: String {
        switch place {
        case .home: "Home"
        case .unit: "Unit"
        case .store:
            switch area {
            case .packDisplay: "Pack display"
            case .backRoom: "Back room"
            default: "Store floor"
            }
        case .away: away.map { $0.rawValue.capitalized } ?? "Away"
        }
    }
}

extension ItemPlacement {
    /// The placement for a saved status and its flags. `inBackRoom` is true for a sealed case or a loose unit off the
    /// shelf. `isLoosePack` and `hasPackDisplay` put a loose pack on the display.
    static func of(status: ItemStatus?, fromStore: Bool?, inBackRoom: Bool, isLoosePack: Bool,
                               hasPackDisplay: Bool, onlineListing: Listing?, storedHere: Bool = false, today: Int? = nil) -> ItemPlacement {
        let listedTag = onlineListing.map { "LISTED · \($0.channel.rawValue.uppercased())" }
        if fromStore == true {
            return ItemPlacement(place: .store, area: .floor, owner: .store, activity: "AT THE SHOW",
                             lock: "It is out at a show today. It goes back to the floor when the show ends.")
        }
        guard let status else { return ItemPlacement(place: storedHere ? .unit : .home, owner: .player) }
        switch status {
        case .listed(let listing):
            return ItemPlacement(place: .home, owner: .player, activity: today.map { ItemStatus.listed(listing).tag(today: $0) } ?? "LISTED · \(listing.channel.rawValue.uppercased())",
                             lock: listing.auctionEndDay != nil ? "Its eBay auction is running." : nil)
        case .inStore:
            let area: StoreArea = inBackRoom ? .backRoom : (isLoosePack && hasPackDisplay ? .packDisplay : .floor)
            return ItemPlacement(place: .store, area: area, owner: .store, activity: listedTag)
        case .stockroom:
            return ItemPlacement(place: .store, area: .backRoom, owner: .player, activity: listedTag)
        case .inStorage:
            return ItemPlacement(place: .unit, owner: .player, activity: listedTag)
        case .onHold(_, _, let stored):
            return ItemPlacement(place: stored == true ? .unit : .home, owner: .player)
        case .shipFromStorage(let due, _, _):
            return ItemPlacement(place: .unit, owner: .player, activity: "SOLD · SHIP BY DAY \(due + 1)",
                             lock: "It is sold. The next unit visit ships it.")
        case .atGrader(let company, let tier, let days, _):
            return ItemPlacement(place: .away, away: .grading, owner: .player,
                             activity: "\(company.rawValue) · \(tier.uppercased()) · \(days)D LEFT",
                             lock: "It comes back home as a slab in \(days) day\(days == 1 ? "" : "s").")
        case .heldAtGrader(let company, _):
            return ItemPlacement(place: .away, away: .grading, owner: .player, activity: "GRADED · PAY THE BILL",
                             lock: "\(company.rawValue) holds it until you pay the bill.")
        case .atAuthenticator(let days, _):
            return ItemPlacement(place: .away, away: .auth, owner: .player, activity: "AUTHENTICATING · \(days)D",
                             lock: "It comes back home in \(days) day\(days == 1 ? "" : "s").")
        case .consigned(let c):
            return ItemPlacement(place: .away, away: .consigned, owner: .player,
                             activity: "\(c.shop.rawValue.uppercased()) · \(money(c.price))",
                             lock: "It is in the shop case. Take it back at the shop.")
        case .atAuctionHouse(let a):
            return ItemPlacement(place: .away, away: .auction, owner: .player,
                             activity: "\(a.house.rawValue.uppercased()) · DAY \(a.auctionDay + 1)",
                             lock: "It stays at the auction house until the auction ends.")
        case .rented(let r):
            return ItemPlacement(place: .away, away: .rented, owner: .player,
                             activity: "\(r.spot == .booth ? "BOOTH" : "RENTED CASE") · \(money(r.price))",
                             lock: "Items come out only at the place you rent.")
        case .onTheWay(let days, _):
            return ItemPlacement(place: .home, owner: .player, activity: "ON THE WAY · \(days)D",
                             lock: "It is on the way. It arrives in \(days) day\(days == 1 ? "" : "s").")
        case .arriving(let days, _):
            return ItemPlacement(place: storedHere ? .unit : .home, owner: .player, activity: "ARRIVING · \(days)D",
                             lock: "It is on the way. It arrives in \(days) day\(days == 1 ? "" : "s").")
        case .soldToViewer:
            return ItemPlacement(place: .home, owner: .player, activity: "SOLD · RIP ON STREAM",
                             lock: "A viewer bought it. Open it on the stream.")
        case .inBreak:
            return ItemPlacement(place: .home, owner: .player, activity: "IN A BREAK",
                             lock: "It is in a break. Rip it or cancel the break.")
        case .openedAtShop:
            return ItemPlacement(place: .home, owner: .player, activity: "OPENED · RIP IT", lock: "Rip it first.")
        case .inPsaBox:
            return ItemPlacement(place: .home, owner: .player, activity: "FOR GRADING",
                             lock: "Take it out of the grading box first.")
        case .inGiveaway(let end):
            return ItemPlacement(place: .home, owner: .player, activity: "GIVEAWAY · DRAW DAY \(end + 1)",
                             lock: "It is the prize of a giveaway.")
        case .inGiveawayPile:
            return ItemPlacement(place: .home, owner: .player, activity: "IN THE GIVEAWAY PILE",
                             lock: "Take it out of the giveaway pile first.")
        case .inMysteryPool:
            return ItemPlacement(place: .home, owner: .player, activity: "IN A MYSTERY PACK",
                             lock: "It is in a mystery pack. Close the run first.")
        }
    }
}

@MainActor
extension GameStore {
    func placement(of card: OwnedCard) -> ItemPlacement {
        var at = ItemPlacement.of(status: card.status, fromStore: card.fromStore, inBackRoom: false, isLoosePack: false,
                     hasPackDisplay: false, onlineListing: card.onlineListing, today: data.day)
        // A kept item stays in its list with a tag (docs/70-keep-tags.md).
        if at.activity == nil, let tag = keepTag(card.savedFor) { at.activity = tag }
        return at
    }

    func placement(of item: SealedItem) -> ItemPlacement {
        var at = ItemPlacement.of(status: item.status, fromStore: item.fromStore, inBackRoom: item.inBackRoom,
                     isLoosePack: item.isLoosePack, hasPackDisplay: packDisplaySlots > 0, onlineListing: item.onlineListing, today: data.day)
        if at.activity == nil, let tag = keepTag(item.savedFor) { at.activity = tag }
        return at
    }

    /// The places that the Inventory switch shows (docs/66, Part 1): Home always, Store with a store, Unit with a unit,
    /// and Away while an item is away.
    func visiblePlaces(awayCount: Int) -> [ItemPlace] {
        ItemPlace.allCases.filter { place in
            switch place {
            case .home: true
            case .store: data.cardStore != nil
            case .unit: storageSize != nil
            case .away: awayCount > 0
            }
        }
    }
}
