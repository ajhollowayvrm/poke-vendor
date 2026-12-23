import SwiftUI

/// The foil of a card, as the `holo` shader draws it (Rip/Effects.metal). A real card has a foil pattern, the area that
/// the foil covers, and on a full art an etched texture. The pattern changes by era: Starlight, Cosmos, Tinsel, Sheen,
/// Water Web, Line, and Mirage (docs/18-ripping.md, Finishes).
struct CardFinish: Equatable, Sendable {
    /// The shader numbers. Keep them in step with the `holo` shader.
    enum Kind: Int, Sendable {
        case none = 0
        case starlight = 1, cosmos, tinsel, sheen, waterWeb, line, mirage
        case reverse = 8, reverseTiles, reverseBalls, crackedIce
        case smooth = 12, etched, specialIllustration
        case rainbow = 15, gold, hyper, megaHyper
        case radiant = 19, amazing, shiny, shinyFullArt = 22, aceSpec, gallery, confetti, blackWhite, futuristic, breakGold
    }

    /// Where the foil is.
    enum Cover: Int, Sendable {
        case art = 0, reverse, whole, borderAndArt
    }

    /// The ball of a ball-pattern reverse holo.
    enum Ball: Int, Sendable {
        case poke = 0, master, dusk, love, friend, quick, rocket
    }

    var kind: Kind
    var cover: Cover = .art
    /// The art window as card fractions: x0, y0, x1, y1.
    var art = SIMD4<Float>(0.075, 0.10, 0.92, 0.47)
    var ball: Ball = .poke
    /// The Scarlet & Violet etched kind of a shiny or a ball reverse, or the brighter 30th Celebration rainbow.
    var flag = false
    /// A different cut of the foil sheet for each card, from 0 to 1.
    var seed: Float = 0

    static let none = CardFinish(kind: .none)

    /// The shader's `param`: the ball, plus 10 for the flag.
    var param: Float { Float(ball.rawValue) + (flag ? 10 : 0) }
}

extension RipCard {
    var finish: CardFinish { print.map { CardFinish.of($0) } ?? .none }
}

extension CardFinish {
    /// The finish of a print: from its variant, its rarity, its name, its number, its era, and its set.
    static func of(_ print: CardPrint) -> CardFinish {
        let variant = print.variant
        let rarity = print.rarity
        let name = print.name
        let slug = print.setSlug ?? print.promoSlug ?? ""
        let era = SetLibrary.info(slug)?.era ?? ""
        var f = CardFinish(kind: .none)
        f.art = artWindow(era)
        // A stable seed: the hash of the number and the name, not Swift's per-launch hash.
        f.seed = Float(stableHash(print.num + "|" + name) % 1000) / 1000

        if variant.hasPrefix("Reverse holo") {
            f.cover = .reverse
            let prismatic = slug.hasPrefix("prismatic-evolutions")
            if variant.contains("Cracked ice") {
                f.kind = .crackedIce
            } else if let ball = ballOf(variant) {
                f.kind = .reverseBalls
                f.ball = ball
                // Prismatic Evolutions ball reverses are etched, with foil on the whole card.
                if prismatic, ball == .poke || ball == .master {
                    f.flag = true
                    f.cover = .whole
                }
            } else if era == "sword-shield" || era == "scarlet-violet" {
                f.kind = .reverseTiles
            } else {
                f.kind = .reverse
            }
            return f
        }
        // Only a holo print has a foil on its front. A normal print, a 1st Edition non-holo, and a galaxy non-holo have none.
        guard variant.hasPrefix("Holo") else { return f }

        if variant.contains("Cracked ice") { f.kind = .crackedIce; return f }
        // A Trainer Gallery or Galarian Gallery card is a full art at any rarity: the data lists some as Rare Holo.
        if isGallery(print), rarity != "Secret Rare" {
            f.cover = .whole
            f.kind = name.contains(" V") ? .etched : .gallery
            return f
        }
        if variant.contains("Rainbow") { f.kind = .rainbow; f.cover = .whole; return f }
        if variant.contains("25th celebration") { f.kind = .confetti; return f }
        if variant.contains("Gold") {
            f.cover = .whole
            f.kind = rarity == "Mega Hyper Rare" ? .megaHyper : era == "scarlet-violet" || era == "mega-evolution" ? .hyper : .gold
            return f
        }

        switch rarity {
        case "Special illustration rare":
            f.kind = .specialIllustration; f.cover = .whole
        case "Illustration rare":
            // Smooth, with foil on almost the whole card.
            f.kind = .smooth; f.cover = .whole
        case "Hyper rare":
            f.kind = .hyper; f.cover = .whole
        case "Mega Hyper Rare":
            f.kind = .megaHyper; f.cover = .whole
        case "Double rare":
            // A plain ex is smooth. A Mega ex is etched. (A Tera ex is etched too; the data has no Tera flag.)
            f.kind = name.hasPrefix("Mega ") ? .etched : .smooth; f.cover = .whole
        case "Ultra Rare", "Mega Attack Rare":
            f.cover = .whole
            if name.contains("BREAK") {
                f.kind = .breakGold
            } else if ["black-white", "xy", "sun-moon"].contains(era), !isFullArt(print, slug: slug) {
                // A regular EX or GX: the whole card is foil, smooth.
                f.kind = .smooth
            } else {
                f.kind = .etched
            }
        case "Holo Rare V":
            f.kind = .smooth; f.cover = .whole
        case "Holo Rare VMAX", "Holo Rare VSTAR", "Full Art Trainer":
            f.kind = .etched; f.cover = .whole
        case "Secret Rare":
            f.cover = .whole
            if era == "sword-shield", print.num.hasPrefix("TG") || print.num.hasPrefix("GG") {
                f.kind = name.contains(" V") ? .etched : .gallery
            } else if era == "sun-moon" {
                // A secret GX or Supporter is a rainbow rare. An item or an Energy is gold.
                f.kind = name.contains("GX") || !looksLikeItem(name) ? .rainbow : .gold
            } else if era == "black-white" || era == "xy" {
                f.kind = looksLikeItem(name) || !(name.contains("EX")) ? .gold : .etched
            } else {
                f.kind = .etched
            }
        case "Radiant Rare":
            f.kind = .radiant; f.cover = .whole
        case "Amazing Rare":
            f.kind = .amazing
            f.art = f.art + SIMD4<Float>(-0.04, -0.04, 0.04, 0.04)
        case "Shiny rare":
            f.kind = .shiny
            f.flag = era == "scarlet-violet"
        case "Shiny rare V", "Shiny rare VMAX", "Shiny Ultra Rare":
            f.kind = .shinyFullArt; f.cover = .whole
        case "ACE SPEC Rare":
            f.kind = .aceSpec; f.cover = .whole
        case "Black White Rare":
            f.kind = .blackWhite; f.cover = .whole
        case "Futuristic Rare", "RGB Rare":
            f.kind = .futuristic; f.cover = .whole
        case "Pikachu Rare":
            f.kind = .mirage
        case "Classic Collection":
            f.kind = .confetti
        case "LEGEND":
            f.kind = .cosmos; f.cover = .whole
        case "Rare Holo LV.X", "Rare PRIME":
            f.kind = .cosmos; f.cover = .borderAndArt
        case "Promo":
            f = promoFinish(f, print: print)
        default:
            f = eraHolo(f, print: print, era: era, slug: slug)
        }
        return f
    }

    /// A promo: the foil follows the card type, like the set rarities. A plain promo has Cosmos on the art.
    private static func promoFinish(_ start: CardFinish, print: CardPrint) -> CardFinish {
        var f = start
        let name = print.name
        let upper = name.uppercased()
        func whole(_ kind: Kind) -> CardFinish { f.kind = kind; f.cover = .whole; return f }
        if name.hasPrefix("Mega "), name.hasSuffix(" ex") { return whole(.etched) }
        if print.fullArt == true { return whole(.etched) }
        if upper.contains("VMAX") || upper.contains("VSTAR") || upper.contains("V-UNION") { return whole(.etched) }
        if upper.contains("BREAK") { return whole(.breakGold) }
        if name.hasSuffix(" ex") || name.contains(" ex ") { return whole(.smooth) }
        if name.hasSuffix(" V") || name.contains(" V ") { return whole(.smooth) }
        if name.contains("GX") || name.hasSuffix("-EX") || name.hasSuffix(" EX") || name.contains(" EX ") { return whole(.smooth) }
        f.kind = .cosmos
        return f
    }

    /// The standard holo rare of an era, and the named cards inside it.
    private static func eraHolo(_ start: CardFinish, print: CardPrint, era: String, slug: String) -> CardFinish {
        var f = start
        let name = print.name
        if era == "ex", name.hasSuffix(" ex") || name.contains(" ex ") {
            f.kind = .cosmos; f.cover = .borderAndArt
            return f
        }
        if (era == "black-white" || era == "xy"), name.hasSuffix("-EX") || name.hasSuffix(" EX") {
            f.kind = .smooth; f.cover = .whole
            return f
        }
        if era == "sun-moon", name.contains("GX") {
            f.kind = .smooth; f.cover = .whole
            return f
        }
        if name.contains("BREAK") {
            f.kind = .breakGold; f.cover = .whole
            return f
        }
        switch era {
        case "wizards-of-the-coast":
            let starlight = ["base-set", "jungle", "fossil"].contains { slug.hasPrefix($0) }
            f.kind = starlight ? .starlight : .cosmos
        case "e-card", "ex", "diamond-pearl-platinum", "heartgold-soulsilver":
            f.kind = .cosmos
        case "black-white":
            f.kind = .tinsel
        case "xy":
            f.kind = slug.contains("evolutions") ? .starlight : .sheen
        case "sun-moon":
            f.kind = .waterWeb
        case "sword-shield":
            f.kind = print.num.hasPrefix("TG") ? .gallery : .line
            if f.kind == .gallery { f.cover = .whole }
        case "scarlet-violet":
            f.kind = slug.hasPrefix("black-bolt") || slug.hasPrefix("white-flare") ? .tinsel : .mirage
        case "mega-evolution":
            f.kind = .mirage
            f.flag = slug.hasPrefix("30th")
        default:
            f.kind = .cosmos
        }
        return f
    }

    private static func ballOf(_ variant: String) -> Ball? {
        if variant.contains("Master Ball") { return .master }
        if variant.contains("Poké Ball") { return .poke }
        if variant.contains("Duskball") { return .dusk }
        if variant.contains("Loveball") { return .love }
        if variant.contains("Friendball") { return .friend }
        if variant.contains("Quickball") { return .quick }
        if variant.contains("Team rocket") { return .rocket }
        return nil
    }

    /// A rough test for a Trainer item or an Energy, by name.
    private static func looksLikeItem(_ name: String) -> Bool {
        ["Energy", "Ball", "Rod", "Stretcher", "Switch", "Candy", "Belt", "Band", "Board", "Catcher", "Potion", "Gear",
         "Tool", "Cape", "Helmet", "Glasses", "Stone", "Charm", "Scoop", "Capsule", "Vessel", "Hammer", "Crystal"]
            .contains { name.contains($0) }
    }

    /// The art window of an era, as card fractions (x0, y0, x1, y1).
    static func artWindow(_ era: String) -> SIMD4<Float> {
        switch era {
        case "wizards-of-the-coast": SIMD4(0.09, 0.11, 0.91, 0.47)
        case "e-card": SIMD4(0.13, 0.10, 0.94, 0.45)
        case "ex": SIMD4(0.07, 0.10, 0.93, 0.48)
        case "diamond-pearl-platinum", "heartgold-soulsilver", "black-white": SIMD4(0.08, 0.10, 0.92, 0.50)
        case "xy": SIMD4(0.075, 0.10, 0.925, 0.50)
        case "sun-moon": SIMD4(0.075, 0.11, 0.925, 0.50)
        case "sword-shield": SIMD4(0.08, 0.0985, 0.92, 0.4715)
        default: SIMD4(0.075, 0.10, 0.92, 0.47)
        }
    }

    /// A Trainer Gallery (TG) or Galarian Gallery (GG) card: a full-art subset with its own numbers.
    static func isGallery(_ print: CardPrint) -> Bool { print.num.hasPrefix("TG") || print.num.hasPrefix("GG") }

    /// A full art has a number above the highest Common, Uncommon, or Rare number of its set (counting only numbers
    /// at or below the set total). This separates a regular EX or GX from its full art.
    static func isFullArt(_ print: CardPrint, slug: String) -> Bool {
        guard let n = numerator(print.num) else { return false }
        return n > maxBase(slug)
    }

    private static let baseCache = LockedCache<String, Int>()

    private static func maxBase(_ slug: String) -> Int {
        baseCache.value(slug) {
            let regular: Set<String> = ["Common", "Uncommon", "Rare", "Holo Rare", "Rare Holo"]
            return SetLibrary.set(slug).prints.compactMap { p -> Int? in
                guard regular.contains(p.rarity), let n = numerator(p.num), let d = denominator(p.num), n <= d else { return nil }
                return n
            }.max() ?? Int.max
        }
    }

    private static func numerator(_ num: String) -> Int? {
        Int(num.split(separator: "/").first.map { String($0).filter(\.isNumber) } ?? "")
    }

    private static func denominator(_ num: String) -> Int? {
        let parts = num.split(separator: "/")
        return parts.count > 1 ? Int(String(parts[1]).filter(\.isNumber)) : nil
    }

    /// FNV-1a: a hash that stays the same between launches.
    private static func stableHash(_ s: String) -> UInt64 {
        var h: UInt64 = 1469598103934665603
        for b in s.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        return h
    }
}

/// Runs the `holo` shader on a card face. The finish follows the tilt of the phone, and it slowly drifts.
/// With Reduce Motion the drift stops, and the finish still follows the tilt.
struct HoloFinish: ViewModifier {
    let finish: CardFinish
    let size: CGSize
    var strength = 1.0

    func body(content: Content) -> some View {
        if finish.kind == .none {
            content
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                let t = Anim.reduced ? 0 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 600)
                let motion = Motion.shared
                let a = finish.art
                content.colorEffect(ShaderLibrary.holo(.float2(size), .float2(motion.roll, motion.pitch), .float(t),
                                                       .float(Float(finish.kind.rawValue)), .float(strength),
                                                       .float4(a.x, a.y, a.z, a.w), .float(Float(finish.cover.rawValue)),
                                                       .float(finish.seed), .float(finish.param)))
            }
        }
    }
}

/// A card that leans with the phone: up to 7° on each axis, with its shadow on the far side. Only this modifier reads the
/// tilt, so the screen around it does not redraw on each reading. Off, it draws the plain shadow.
struct GyroLean: ViewModifier {
    let on: Bool

    func body(content: Content) -> some View {
        let motion = Motion.shared
        let x = on && !Anim.reduced ? motion.roll : 0
        let y = on && !Anim.reduced ? motion.pitch : 0
        content
            .rotation3DEffect(.degrees(x * 7), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
            .rotation3DEffect(.degrees(-y * 7), axis: (x: 1, y: 0, z: 0), perspective: 0.5)
            .shadow(color: .black.opacity(0.45), radius: 6 + 4 * abs(x + y) / 2, x: -x * 8, y: 4 - y * 6)
    }
}
