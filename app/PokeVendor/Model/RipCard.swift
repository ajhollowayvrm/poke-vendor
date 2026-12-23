import SwiftUI

enum EnergyType: String, CaseIterable, Codable {
    case grass = "Grass", fire = "Fire", water = "Water", lightning = "Lightning"
    case psychic = "Psychic", fighting = "Fighting", darkness = "Darkness", metal = "Metal"

    var color: Color {
        switch self {
        case .grass: Color(red: 0.30, green: 0.66, blue: 0.29)
        case .fire: Color(red: 0.89, green: 0.30, blue: 0.18)
        case .water: Color(red: 0.20, green: 0.52, blue: 0.87)
        case .lightning: Color(red: 0.96, green: 0.76, blue: 0.10)
        case .psychic: Color(red: 0.62, green: 0.33, blue: 0.72)
        case .fighting: Color(red: 0.74, green: 0.42, blue: 0.20)
        case .darkness: Color(red: 0.18, green: 0.24, blue: 0.30)
        case .metal: Color(red: 0.55, green: 0.60, blue: 0.64)
        }
    }

    var symbol: String {
        switch self {
        case .grass: "leaf.fill"
        case .fire: "flame.fill"
        case .water: "drop.fill"
        case .lightning: "bolt.fill"
        case .psychic: "eye.fill"
        case .fighting: "hand.raised.fill"
        case .darkness: "moon.fill"
        case .metal: "shield.fill"
        }
    }
}

enum Foil {
    case none, reverse, pokeBall, masterBall, holo, gold

    init(variant: String) {
        if variant.contains("Poké Ball") { self = .pokeBall }
        else if variant.contains("Master Ball") { self = .masterBall }
        else if variant.hasPrefix("Reverse holo") { self = .reverse }
        else if variant.contains("Gold") { self = .gold }
        else if variant.hasPrefix("Holo") { self = .holo }
        else { self = .none }
    }

    var colors: [Color] {
        switch self {
        case .none: [.clear]
        case .gold: [.clear, .yellow, .white, .orange, .clear]
        case .pokeBall: [.clear, .red, .white, .red, .clear]
        case .masterBall: [.clear, .purple, .pink, .white, .purple, .clear]
        case .reverse, .holo: [.clear, .red, .yellow, .green, .cyan, .blue, .purple, .clear]
        }
    }

    var strength: Double {
        switch self {
        case .none: 0
        case .reverse: 0.28
        case .pokeBall, .masterBall: 0.38
        case .holo, .gold: 0.45
        }
    }
}

/// One physical card in the pack.
struct RipCard: Identifiable, Hashable, Codable {
    var id = UUID()
    /// The small random turn of the card on the pile.
    var tilt = Double.random(in: -5...5)
    let print: CardPrint?
    let energy: EnergyType?
    /// The card's condition from the moment the pack is built, so the rip screen and Inventory show the same card.
    var condition = Condition.packFresh()
    /// The slot map slot that the card came from. Nil for an Energy and for a special pack of fixed cards.
    var slot: String?
    /// A factory error on this copy, from a box with the factory error batch (Model/CopyErrors.swift).
    var copyError: CopyError?

    var name: String { print?.name ?? "Basic \(energy?.rawValue ?? "") Energy" }
    var market: Double {
        let normal = (print?.market ?? 0) * condition.wear.valueFactor
        return copyError?.price(normal) ?? normal
    }
    var imageURL: URL? { print?.image.flatMap(URL.init(string:)) }
    var foil: Foil { print.map { Foil(variant: $0.variant) } ?? .none }

    var subtitle: String {
        guard let print else { return "Basic Energy" }
        return (copyError.map { "\($0.label.uppercased()) · " } ?? "") + "\(print.listLine()) · \(print.num)"
    }

    /// A hit is rare or higher, worth $1 or more, a Poké Ball or Master Ball reverse of Prismatic Evolutions, Black Bolt,
    /// or White Flare, or a full art at any price (docs/18-ripping.md, What counts as a hit).
    var isHit: Bool {
        guard let print else { return false }
        if copyError != nil { return true }
        return !["Common", "Uncommon"].contains(print.rarity) || market >= 1 || print.isBallHit || print.isFullArtCard
    }

    /// The rare slot and the reverse holo slots: the cards where the hit sits (docs/18, Hits only).
    var inHitSlot: Bool {
        guard let slot = slot?.lowercased() else { return false }
        return slot.hasPrefix("rare") || slot.contains("reverse holo")
            || (slot.hasSuffix("holofoil") && !slot.hasPrefix("non"))
    }

    /// Hits only keeps this card in the stack: a hit slot card, or a hit from any other slot.
    var keptInHitsOnly: Bool { inHitSlot || isHit }

    /// How big the reveal effect is.
    var hitTier: HitTier {
        guard let print, isHit else { return .none }
        // Every full art is at least a medium hit: it gets the slow reveal and the showcase (AJ, 2026-12-14).
        let fullArt = print.isFullArtCard
        if Self.bigRarities.contains(print.rarity)
            || (print.isBallHit && print.variant.contains("Master Ball")) || market >= 25 {
            return .big
        }
        if Self.mediumRarities.contains(print.rarity) || print.isBallHit || fullArt || market >= 5 {
            return .medium
        }
        return .small
    }

    /// The rarities that are always a big hit.
    static let bigRarities: Set<String> = ["Special illustration rare", "Hyper rare", "Mega Hyper Rare", "Black White Rare", "RGB Rare"]

    /// The rarities that are always at least a medium hit: the rule-box cards and the special rarities of every era. A V, a
    /// VMAX, or a VSTAR gets the slow reveal and the showcase, as a Double rare does (AJ, 2026-12-15).
    static let mediumRarities: Set<String> = [
        "Double rare", "Ultra Rare", "Mega Attack Rare", "ACE SPEC Rare", "Illustration rare",
        "Holo Rare V", "Holo Rare VMAX", "Holo Rare VSTAR", "Shiny rare", "Shiny rare V", "Shiny rare VMAX", "Shiny Ultra Rare",
        "Radiant Rare", "Amazing Rare", "Rare Holo LV.X", "Rare PRIME", "LEGEND", "Secret Rare", "Full Art Trainer",
        "Futuristic Rare",
    ]

    /// The words on the hit banner.
    var hitLabel: String {
        guard let print else { return "" }
        if let copyError { return copyError.label.uppercased() }
        if print.variant.contains("Master Ball") { return "MASTER BALL" }
        if print.variant.contains("Poké Ball") { return "POKÉ BALL" }
        return print.rarityName.uppercased()
    }
}

enum HitTier: Int, Comparable {
    case none, small, medium, big

    static func < (a: HitTier, b: HitTier) -> Bool { a.rawValue < b.rawValue }
}

extension CardPrint {
    /// The sets whose Poké Ball and Master Ball reverses are hits. Ascended Heroes has ball reverses too, but they are not
    /// hits (AJ, 2026-12-14).
    static let ballHitSets = ["prismatic-evolutions", "black-bolt", "white-flare"]

    /// A Poké Ball or Master Ball reverse of a set in `ballHitSets`.
    var isBallHit: Bool {
        guard let slug = setSlug, Self.ballHitSets.contains(slug) else { return false }
        return variant.contains("Poké Ball") || variant.contains("Master Ball")
    }

    /// A full art: a promo with the full-art flag, a Trainer Gallery or Galarian Gallery card (TG, GG numbers), or a set card
    /// numbered above the set's regular cards (CardFinish.isFullArt).
    var isFullArtCard: Bool {
        if fullArt == true || CardFinish.isGallery(self) { return true }
        guard let slug = setSlug else { return false }
        return CardFinish.isFullArt(self, slug: slug)
    }
}
