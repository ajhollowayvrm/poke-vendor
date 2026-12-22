import SwiftUI

/// The scene of the day: who, what they say, the cards, and the choices. The result shows in place of the choices
/// (docs/75-daily-scenes.md).
struct DailySceneSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var shown = false

    var body: some View {
        NavigationStack {
            ScrollView {
                if let scene = store.dailyScene {
                    VStack(spacing: 16) {
                        header(scene)
                        pictures(scene)
                        Text(scene.line)
                            .font(.title3)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(Theme.surface)
                            .framed()
                        if let result = scene.result {
                            outcome(result, won: scene.won)
                        } else {
                            ForEach(store.dailyChoices(scene)) { choice in button(choice) }
                            Text("If you do not answer, the moment passes at the end of the day. It costs nothing.")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                    .padding(16)
                } else {
                    Text("Nothing more today.").foregroundStyle(Theme.muted).padding(40)
                }
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(store.dailyScene?.kind.title ?? "Today")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button(store.dailyScene?.answered == nil ? "Later" : "Done") { dismiss() } }
            }
        }
        .presentationDetents([.large])
        .onAppear { withAnimation(Anim.of(.spring(response: 0.45, dampingFraction: 0.7))) { shown = true } }
    }

    private func header(_ scene: DailyScene) -> some View {
        HStack(spacing: 12) {
            Image(systemName: scene.kind.icon)
                .font(.title2)
                .foregroundStyle(Theme.cyan)
                .frame(width: 48, height: 48)
                .background(Theme.surface, in: Circle())
                .overlay(Circle().stroke(Theme.cyan.opacity(0.5)))
            Text(scene.who).font(.headline)
            Spacer()
        }
    }

    /// The cards or the product of the scene, large, like cards on a table.
    @ViewBuilder private func pictures(_ scene: DailyScene) -> some View {
        let mine = scene.mineID.flatMap { store.card($0) }
        let cards = (mine.map { [$0] } ?? []) + scene.cards
        let width: CGFloat = cards.count > 3 ? 74 : cards.count == 3 ? 104 : 128
        if !cards.isEmpty {
            HStack(alignment: .top, spacing: cards.count > 3 ? -14 : 12) {
                ForEach(Array(cards.enumerated()), id: \.element.id) { i, card in
                    VStack(spacing: 4) {
                        CardFace(card: RipCard(print: card.print, energy: nil), shine: cards.count < 4)
                            .frame(width: width, height: width * 88 / 63)
                            .rotationEffect(.degrees(cards.count == 1 ? 0 : Double(i) * 3 - Double(cards.count - 1) * 1.5))
                        if card.id == mine?.id {
                            Text("YOURS").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.cyan)
                            CostLine(card.id)
                        }
                    }
                    .scaleEffect(shown ? 1 : 0.7)
                    .opacity(shown ? 1 : 0)
                    .animation(Anim.of(.spring(response: 0.45, dampingFraction: 0.65).delay(Double(i) * 0.07)), value: shown)
                }
            }
            .frame(maxWidth: .infinity)
        } else if let product = SetLibrary.product(scene.productID), scene.kind != .wrongPackage || scene.answered == "open" {
            ProductImage(url: product.image, setName: product.name).frame(height: 170).scaleEffect(shown ? 1 : 0.7)
        }
    }

    private func button(_ choice: DailyChoice) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Button {
                Haptics.press()
                withAnimation(Anim.of(.spring(response: 0.4, dampingFraction: 0.75))) { _ = store.answerDailyScene(choice.id) }
                switch store.dailyScene?.won {
                case true?: Haptics.hit()
                case false?: Haptics.loss()
                default: Haptics.tap(.soft)
                }
            } label: {
                HStack {
                    Text(choice.title)
                    if choice.minutes > 0 { Text("· \(choice.minutes) min").foregroundStyle(.secondary) }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedTap)
            .tint(Theme.cyan)
            .controlSize(.large)
            .disabled(choice.block != nil)
            if let block = choice.block { Text(block).font(.caption).foregroundStyle(Theme.orange) }
        }
    }

    private func outcome(_ text: String, won: Bool?) -> some View {
        let color = won == true ? Theme.green : won == false ? Theme.orange : Theme.muted
        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: won == true ? "checkmark.circle.fill" : won == false ? "exclamationmark.circle.fill" : "circle.dashed")
                .font(.title2).foregroundStyle(color)
            Text(text).font(.body).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(color.opacity(0.12))
        .overlay(Rectangle().stroke(color.opacity(0.6)))
        .transition(.scale(scale: 0.9).combined(with: .opacity))
        .accessibilityIdentifier("sceneResult")
    }
}
