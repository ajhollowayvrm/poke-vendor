import SwiftUI

/// A card that flips between its face and its back.
struct CardView: View {
    let card: RipCard
    var faceUp: Bool
    /// False turns off the moving foil shine, for a card under other cards.
    var shine = true

    var body: some View {
        FlipCard(angle: faceUp ? 0 : 180, front: CardFace(card: card, shine: shine), back: CardBack())
    }
}

struct FlipCard<Front: View, Back: View>: View, Animatable {
    var angle: Double
    let front: Front
    let back: Back

    nonisolated var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    var body: some View {
        // How far each face has turned away from the viewer, from 0 (flat) to 1 (edge-on).
        let frontTurn = min(1, abs(angle) / 90)
        let backTurn = min(1, abs(180 - angle) / 90)
        ZStack {
            front
                .overlay { if angle > 0.5 && angle < 90 { FlipLight(turn: frontTurn) } }
                .opacity(angle < 90 ? 1 : 0)
            back
                .overlay { if angle < 179.5 && angle >= 90 { FlipLight(turn: backTurn) } }
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                .opacity(angle < 90 ? 0 : 1)
        }
        .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
    }
}

/// The light on a card face while it turns: the face darkens as it turns away, and a band of light crosses it.
struct FlipLight: View {
    /// 0 when the face is flat to the viewer, 1 when it is edge-on.
    let turn: Double

    var body: some View {
        GeometryReader { geo in
            let band = 1.3 - turn * 1.6
            ZStack {
                Color.black.opacity(turn * 0.4)
                LinearGradient(stops: [.init(color: .clear, location: 0.35), .init(color: .white.opacity(0.55), location: 0.5),
                                       .init(color: .clear, location: 0.65)],
                               startPoint: UnitPoint(x: band - 0.6, y: 0), endPoint: UnitPoint(x: band + 0.6, y: 1))
                    .opacity(sin(turn * .pi))
                    .blendMode(.plusLighter)
            }
            .clipShape(RoundedRectangle(cornerRadius: geo.size.width * 0.05))
        }
        .allowsHitTesting(false)
    }
}

struct CardFace: View {
    let card: RipCard
    var shine = true

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let energy = card.energy {
                    EnergyFace(type: energy)
                } else {
                    RemoteCardImage(url: card.imageURL, name: card.name)
                }
                if card.foil != .none, shine, card.finish == .none {
                    FoilSheen(foil: card.foil)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .modifier(HoloFinish(finish: shine ? card.finish : .none, size: geo.size))
            .clipShape(RoundedRectangle(cornerRadius: geo.size.width * 0.05))
        }
    }
}

struct RemoteCardImage: View {
    let url: URL?
    let name: String
    /// True for a card: a sideways scan (a BREAK card) turns to portrait. False for a product image.
    let upright: Bool
    @State private var image: UIImage?
    @State private var failed = false
    @State private var attempt = 0

    init(url: URL?, name: String, upright: Bool = true) {
        self.url = url
        self.name = name
        self.upright = upright
        _image = State(initialValue: url.flatMap { ImageStore.shared.cached($0) })
    }

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Color(white: 0.2)
                VStack(spacing: 8) {
                    if failed || url == nil {
                        Image(systemName: "photo").foregroundStyle(.white.opacity(0.6))
                    } else {
                        ProgressView()
                    }
                    Text(name).font(.caption).foregroundStyle(.white.opacity(0.8))
                    if failed, url != nil {
                        Button("Retry") {
                            failed = false
                            attempt += 1
                        }
                        .font(.caption.weight(.semibold))
                    }
                }
                .multilineTextAlignment(.center)
                .padding(4)
            }
        }
        .task(id: "\(url?.absoluteString ?? "")#\(attempt)") {
            guard image == nil, let url else { return }
            image = await ImageStore.shared.load(url, upright: upright)
            failed = image == nil && !Task.isCancelled
        }
    }
}

/// The finish of a hit card (Effects.metal, `holo`). Each rarity gets its own look.
enum CardFinish: Float {
    case none = 0, rim = 1, prism = 2, gold = 3, hyper = 4, shiny = 5

    init(_ print: CardPrint?) {
        guard let print else {
            self = .none
            return
        }
        switch print.rarity {
        case "Hyper rare", "Mega Hyper Rare":
            self = .hyper
        case "Special illustration rare", "Illustration rare", "Secret Rare", "Ultra Rare", "Shiny Ultra Rare", "Full Art Trainer":
            self = print.variant.contains("Gold") ? .gold : .prism
        case "Shiny rare", "Shiny rare V", "Shiny rare VMAX", "Radiant Rare", "Amazing Rare":
            self = .shiny
        case "Double rare", "Holo Rare V", "Holo Rare VMAX", "Holo Rare VSTAR", "Rare Holo LV.X", "Rare PRIME", "LEGEND",
             "ACE SPEC Rare", "Black White Rare", "Futuristic Rare":
            self = .rim
        default:
            self = print.variant.contains("Gold") ? .gold : .none
        }
    }
}

extension RipCard {
    var finish: CardFinish { CardFinish(print) }
}

/// Runs the `holo` shader on a card face. The finish follows the tilt of the phone, and it slowly drifts.
/// With Reduce Motion the drift stops, and the finish still follows the tilt.
struct HoloFinish: ViewModifier {
    let finish: CardFinish
    let size: CGSize
    var strength = 1.0

    func body(content: Content) -> some View {
        if finish == .none {
            content
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                let t = Anim.reduced ? 0 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 600)
                let motion = Motion.shared
                content.colorEffect(ShaderLibrary.holo(.float2(size), .float2(motion.roll, motion.pitch), .float(t),
                                                       .float(finish.rawValue), .float(strength)))
            }
        }
    }
}

/// A moving rainbow shine for holo, reverse holo, and pattern cards.
struct FoilSheen: View {
    let foil: Foil

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let shift = sin(t * 0.9) * 0.35 + Motion.shared.roll * 0.8
            LinearGradient(colors: foil.colors,
                           startPoint: UnitPoint(x: -0.3 + shift, y: -0.2),
                           endPoint: UnitPoint(x: 0.7 + shift, y: 1.2))
                .blendMode(.overlay)
                .opacity(foil.strength)
        }
        .allowsHitTesting(false)
    }
}

struct CardBack: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack {
                RoundedRectangle(cornerRadius: w * 0.05)
                    .fill(Color(red: 0.16, green: 0.33, blue: 0.66))
                RoundedRectangle(cornerRadius: w * 0.035)
                    .fill(RadialGradient(colors: [Color(red: 0.36, green: 0.62, blue: 0.95),
                                                  Color(red: 0.05, green: 0.16, blue: 0.40)],
                                         center: .center, startRadius: 0, endRadius: w * 0.8))
                    .padding(w * 0.055)
                PokeBall()
                    .frame(width: w * 0.36, height: w * 0.36)
            }
        }
    }
}

struct PokeBall: View {
    var body: some View {
        GeometryReader { geo in
            let d = geo.size.width
            ZStack {
                Circle().fill(.white)
                Rectangle()
                    .fill(Color(red: 0.86, green: 0.15, blue: 0.15))
                    .frame(height: d / 2)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .clipShape(Circle())
                Rectangle().fill(.black).frame(height: d * 0.08)
                Circle().fill(.white).frame(width: d * 0.32)
                Circle().stroke(.black, lineWidth: d * 0.06).frame(width: d * 0.32)
                Circle().stroke(.black, lineWidth: d * 0.05)
            }
        }
    }
}

struct EnergyFace: View {
    let type: EnergyType

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack {
                LinearGradient(colors: [Color(white: 0.97), Color(white: 0.80)], startPoint: .top, endPoint: .bottom)
                RoundedRectangle(cornerRadius: w * 0.04)
                    .strokeBorder(Color(red: 0.95, green: 0.78, blue: 0.2), lineWidth: w * 0.045)
                VStack(spacing: w * 0.07) {
                    Text("Basic \(type.rawValue) Energy")
                        .font(.system(size: w * 0.075, weight: .bold))
                        .foregroundStyle(.black)
                    ZStack {
                        Circle().fill(type.color)
                        Image(systemName: type.symbol)
                            .font(.system(size: w * 0.22, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    .frame(width: w * 0.5, height: w * 0.5)
                    .shadow(radius: 3)
                    Text("ENERGY")
                        .font(.system(size: w * 0.06, weight: .heavy))
                        .kerning(2)
                        .foregroundStyle(.black.opacity(0.6))
                }
            }
        }
    }
}
