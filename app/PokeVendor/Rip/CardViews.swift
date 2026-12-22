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
            }
            .frame(width: geo.size.width, height: geo.size.height)
            // Every foil card gets the finish of its real foil (Rip/CardFinish.swift).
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
    /// The URL of `image`. A view that gets a new card keeps its state, so an old picture must not show for the new card.
    @State private var imageURL: URL?
    @State private var failed = false
    @State private var attempt = 0

    init(url: URL?, name: String, upright: Bool = true) {
        self.url = url
        self.name = name
        self.upright = upright
        _image = State(initialValue: url.flatMap { ImageStore.shared.cached($0) })
        _imageURL = State(initialValue: url)
    }

    /// The picture of this card, or nil while it loads.
    private var current: UIImage? { imageURL == url ? image : url.flatMap { ImageStore.shared.cached($0) } }

    var body: some View {
        ZStack {
            if let image = current {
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
            if imageURL != url {
                image = url.flatMap { ImageStore.shared.cached($0) }
                imageURL = url
                failed = false
            }
            guard image == nil, let url else { return }
            let loaded = await ImageStore.shared.load(url, upright: upright)
            // A newer card can be in this view now.
            guard !Task.isCancelled else { return }
            image = loaded
            failed = loaded == nil
        }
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
