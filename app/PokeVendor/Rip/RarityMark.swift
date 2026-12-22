import SwiftUI

// The rarity mark (docs/18-ripping.md, Rarity marks). Every card that a rip reveals slams its own mark at the top corner:
// "ex", "IR", "SIR", "BWR", "VMAX", and so on. A Common, an Uncommon, and a Rare get only a small, quick symbol, so a pack
// keeps its speed.

/// The words and the look of one rarity mark.
struct RarityMark: Equatable, Sendable {
    let text: String
    let colors: [Color]
    /// A small symbol that pops and goes, for a card that is not special.
    var quiet = false
    /// White letters with a black edge on one half, and black letters with a white edge on the other half.
    var twoTone = false
}

/// A mark that shows on the table now.
struct MarkShow: Identifiable, Equatable {
    let id = UUID()
    let cardID: UUID
    let mark: RarityMark
}

extension RipCard {
    /// The mark of the card. An Energy has none.
    var rarityMark: RarityMark? {
        guard let print else { return nil }
        let text = print.markText
        if ["●", "◆", "★"].contains(text) {
            let color: Color = text == "★" ? Color(red: 1.0, green: 0.86, blue: 0.45) : Color(white: 0.9)
            return RarityMark(text: text, colors: [.white, color, color], quiet: true)
        }
        // The top chase shows the colors of its own rarity. Its rainbow comes with the celebration.
        let colors = familyStyle?.colors ?? print.plainMarkColors
        return RarityMark(text: text, colors: colors, twoTone: print.rarity == "Black White Rare")
    }
}

extension CardPrint {
    /// The colors of a mark with no flourish of its own.
    fileprivate var plainMarkColors: [Color] {
        [Color(red: 0.75, green: 0.9, blue: 1.0), .white, Color(red: 0.65, green: 0.6, blue: 1.0)]
    }

    /// The words of the mark. A name with "ex" in it never hides a rarer rarity: the rarity comes first.
    var markText: String {
        if isBallHit { return variant.contains("Master Ball") ? "MASTER BALL" : "POKÉ BALL" }
        if CardFinish.isGallery(self), rarity != "Secret Rare" { return String(num.prefix(2)) }
        switch rarityName {
        case "Common": return "●"
        case "Uncommon": return "◆"
        case "Double rare": return "ex"
        case "Ultra Rare":
            // A regular EX, GX, or BREAK of the older eras has the name of its card type. A full art is a UR.
            if name.contains("BREAK") { return "BREAK" }
            if CardFinish.of(self).kind == .smooth { return typeWord ?? "UR" }
            return "UR"
        case "Secret Rare":
            switch CardFinish.of(self).kind {
            case .rainbow: return "RAINBOW"
            case .gold, .hyper, .megaHyper: return "GOLD"
            default: return "SECRET"
            }
        case "Illustration rare", "Special illustration rare", "Hyper rare", "Mega Hyper Rare", "Black White Rare", "Mega Attack Rare",
             "Shiny Ultra Rare", "Holo Rare V", "Holo Rare VMAX", "Holo Rare VSTAR", "Rare Holo LV.X", "LEGEND":
            return rarityCode
        case "Shiny rare", "Shiny rare V", "Shiny rare VMAX": return "SHINY"
        case "Rare PRIME": return "PRIME"
        case "ACE SPEC Rare": return "ACE SPEC"
        case "Radiant Rare": return "RADIANT"
        case "Amazing Rare": return "AMAZING"
        case "Full Art Trainer": return "FULL ART"
        case "Futuristic Rare": return "FUTURISTIC"
        case "Pikachu Rare": return "PIKACHU"
        case "Classic Collection": return "CLASSIC"
        case "Promo": return "PROMO"
        case "Holo Rare", "Rare Holo": return typeWord ?? "HOLO"
        // A Rare of the EX era can be an ex, and one of the Black & White era can be an EX.
        case "Rare": return typeWord ?? "★"
        case "None": return typeWord ?? (variant.hasPrefix("Holo") ? "HOLO" : "★")
        // A new rarity in a later set shows its own name until it gets a line here. The test run finds it.
        default: return rarityName.uppercased()
        }
    }

    /// The rarities that `markText` knows. The test run checks every set file against this list.
    static let markedRarities: Set<String> = Set(rarityCodes.keys)

    /// "ex", "EX", "GX", or "BREAK" when the name holds it.
    var typeWord: String? {
        let words = name.split(whereSeparator: { $0 == " " || $0 == "-" })
        for word in ["ex", "EX", "GX", "BREAK"] where words.contains(where: { $0 == word }) { return word }
        return nil
    }
}

/// The mark on the card: it slams in at the top corner, stays, and goes. A long word is smaller and moves in, so it
/// stays on the screen.
struct RarityMarkView: View {
    let mark: RarityMark
    let cardSize: CGSize
    @State private var on = false

    /// How long the mark stays, with its way in and out.
    static func life(_ mark: RarityMark) -> Double { mark.quiet ? 0.75 : 2.1 }

    var body: some View {
        let w = cardSize.width
        let count = CGFloat(mark.text.count)
        let size = mark.quiet ? max(18, w * 0.17) : min(w * 0.5, w * 1.12 / (max(1, count) * 0.68))
        let tilt = mark.quiet ? 0.0 : count > 4 ? -5.0 : -10.0
        letters(size)
            .fixedSize()
            .scaleEffect(on ? 1 : mark.quiet ? 0.3 : 2.6)
            .rotationEffect(.degrees(on ? tilt : tilt * 3))
            .opacity(on ? 1 : 0)
            // The right edge of the words sits a little past the right edge of the card.
            .frame(width: w * 1.26, alignment: .trailing)
            .offset(x: mark.quiet ? -w * 0.09 : 0, y: -cardSize.height * (mark.quiet ? 0.46 : 0.45))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task {
                let slam: Animation = mark.quiet ? .spring(response: 0.2, dampingFraction: 0.6) : .spring(response: 0.28, dampingFraction: 0.5)
                withAnimation(Anim.of(slam)) { on = true }
                try? await Task.sleep(for: .seconds(Self.life(mark) - 0.4))
                withAnimation(Anim.of(.easeIn(duration: mark.quiet ? 0.2 : 0.4))) { on = false }
            }
    }

    @ViewBuilder private func letters(_ size: CGFloat) -> some View {
        let text = Text(mark.text).font(.system(size: size, weight: .black, design: .rounded)).italic(!mark.quiet)
        if mark.twoTone {
            // The top half is white on black, and the bottom half is black on white.
            text.foregroundStyle(LinearGradient(stops: [.init(color: .white, location: 0.5), .init(color: .black, location: 0.5)],
                                                startPoint: .top, endPoint: .bottom))
                .shadow(color: .white, radius: 1.5)
                .shadow(color: .white.opacity(0.8), radius: 3)
                .shadow(color: .black, radius: 9)
        } else {
            text.foregroundStyle(LinearGradient(colors: [.white, mark.colors[0], mark.colors[mark.colors.count > 3 ? 3 : mark.colors.count - 1]],
                                                startPoint: .top, endPoint: .bottom))
                .shadow(color: mark.colors[0].opacity(mark.quiet ? 0.5 : 1), radius: mark.quiet ? 4 : 10)
                .shadow(color: .black.opacity(0.75), radius: 2, y: 2)
        }
    }
}
