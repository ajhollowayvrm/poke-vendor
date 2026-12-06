import SwiftUI

/// The sale receipt: what sold, what the player got, what they paid, and the profit (docs/15-selling.md).
struct SaleReceiptView: View {
    let receipts: [SaleReceipt]
    let onDone: () -> Void

    private var net: Double { receipts.reduce(0) { $0 + $1.net } }
    private var profit: Double { receipts.reduce(0) { $0 + $1.profit } }

    /// The card slides up, and then the rows come in one at a time.
    @State private var appeared = false
    /// The profit that shows. It counts from 0 to the profit.
    @State private var shownProfit = 0.0
    /// The profit pops up a little when the count stops on a gain.
    @State private var pop = false
    /// The profit shakes when the count stops on a loss.
    @State private var shake = 0

    private static let countTime = 0.9

    var body: some View {
        ZStack {
            Color.black.opacity(0.65).ignoresSafeArea()
                .onTapGesture(perform: onDone)
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: "checkmark.seal.fill").font(.title2).foregroundStyle(Theme.green)
                    Text(receipts.count == 1 ? "Sold" : "Sold \(receipts.count) items").font(.title2.bold())
                    Spacer()
                }
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(receipts.enumerated()), id: \.element.id) { index, r in
                            row(r)
                                .opacity(appeared ? 1 : 0)
                                .offset(y: appeared ? 0 : 8)
                                .animation(Anim.of(.easeOut(duration: 0.25).delay(0.1 + Anim.stagger(index))), value: appeared)
                        }
                    }
                }
                .frame(maxHeight: 320)
                .fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("YOU GOT").font(.caption.monospaced()).foregroundStyle(Theme.muted)
                        Spacer()
                        Text(money(net)).font(.subheadline.monospaced())
                    }
                    HStack(alignment: .firstTextBaseline) {
                        Text("PROFIT").font(.caption.monospaced()).foregroundStyle(Theme.muted)
                        Spacer()
                        RollingMoney(value: shownProfit, signed: true)
                            .font(.largeTitle.monospaced().weight(.semibold))
                            .foregroundStyle(profit >= 0 ? Theme.green : Theme.orange)
                            .scaleEffect(pop ? 1.08 : 1, anchor: .trailing)
                            .modifier(ShakeOnChange(trigger: shake))
                    }
                }
                Button(action: onDone) {
                    Text("Done").font(.headline).frame(maxWidth: .infinity)
                }
                .primaryButton()
                .tint(Theme.cyan)
                .controlSize(.large)
            }
            .padding(20)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line))
            .padding(.horizontal, 16)
            .offset(y: appeared || Anim.reduced ? 0 : 60)
        }
        .onAppear(perform: start)
        // A sale that comes while the receipt shows adds a row. The profit counts to the new total.
        .onChange(of: receipts.count) {
            withAnimation(Anim.of(.countUp(0.5))) { shownProfit = profit }
        }
    }

    /// The card slides up, the profit counts up with ticks, and the count ends on a pop and a success tap, or on a
    /// shake and a warning tap.
    private func start() {
        let gain = profit >= 0
        withAnimation(Anim.of(.spring(response: 0.4, dampingFraction: 0.82))) { appeared = true }
        withAnimation(Anim.of(.countUp(Self.countTime).delay(0.15))) { shownProfit = profit }
        guard !Anim.reduced else {
            gain ? Haptics.hit() : Haptics.loss()
            return
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.15))
            Haptics.countUp(duration: Self.countTime) {
                if gain {
                    Haptics.hit()
                    withAnimation(.spring(response: 0.18, dampingFraction: 0.5)) { pop = true }
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7).delay(0.16)) { pop = false }
                } else {
                    Haptics.loss()
                    shake += 1
                }
            }
        }
    }

    private func row(_ r: SaleReceipt) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(r.name).font(.subheadline.weight(.semibold)).lineLimit(2)
                Spacer()
                Text(signedMoney(r.profit))
                    .font(.subheadline.monospaced())
                    .foregroundStyle(r.profit >= 0 ? Theme.green : Theme.orange)
            }
            Text(r.venue).font(.caption).foregroundStyle(Theme.muted)
            Text(detail(r)).font(.caption2.monospaced()).foregroundStyle(Theme.muted)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    private func detail(_ r: SaleReceipt) -> String {
        let sold = r.net == r.price ? "Sold \(money(r.price))" : "Sold \(money(r.price)) · got \(money(r.net))"
        return sold + " · " + (r.paid.map { "paid \(money($0))" } ?? "pulled from a pack")
    }
}

private struct SaleReceiptsModifier: ViewModifier {
    @Environment(GameStore.self) private var store
    let active: Bool

    func body(content: Content) -> some View {
        content.overlay {
            if active, !store.receipts.isEmpty {
                SaleReceiptView(receipts: store.receipts) {
                    withAnimation(.easeOut(duration: 0.2)) { store.clearReceipts() }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
                .onAppear {
                    // SaleReceiptView gives the haptics when its profit count stops.
                    let profit = store.receipts.reduce(0) { $0 + $1.profit }
                    SoundFX.shared.play(profit < 0 ? .loss : .sale)
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: store.receipts.isEmpty)
    }
}

extension View {
    /// Shows the sale receipt after a sale. `active` is false while something else covers this view, for example the
    /// End Day report.
    func saleReceipts(active: Bool = true) -> some View {
        modifier(SaleReceiptsModifier(active: active))
    }
}
