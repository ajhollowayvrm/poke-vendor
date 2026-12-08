import SwiftUI

/// The Bank screen (docs/54-bank-accounts.md): checking, bank savings, and the HYSA, with moves between them.
struct BankView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                DetailBox(title: "Checking") {
                    AdaptiveRow(alignment: .firstTextBaseline) {
                        Text("The cash you spend").font(.subheadline).foregroundStyle(Theme.muted)
                        Spacer(minLength: 0)
                        Text(money(store.personalCash)).font(.title3.monospaced().weight(.semibold)).lineLimit(1).minimumScaleFactor(0.5)
                    }
                    Text(store.checkingFeeStatus).font(.caption).foregroundStyle(Theme.muted)
                }
                ForEach(SavingsKind.allCases) { kind in SavingsBox(kind: kind) }
                if !store.bank.transfers.isEmpty {
                    DetailBox(title: "On the way") {
                        ForEach(store.bank.transfers) { t in
                            HStack {
                                Text(t.toSavings ? "Checking → HYSA" : "HYSA → checking").font(.subheadline)
                                Spacer()
                                Text("\(money(t.amount)) ·\u{00A0}\(GameCalendar.date(t.arriveDay).text)").font(.caption.monospaced()).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                }
                DetailBox(title: "How it works") {
                    Text("Savings money is not spendable. Move it to checking first. Interest accrues each day and comes on the 1st. The income tax counts it. Rates move a little each month.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    Text("Overdraft protection: when checking is short for rent or a bill, bank savings covers the gap for a \(money(Balance.overdraftTransferFee)) fee. The HYSA is at another bank, so it cannot.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    if store.bank.earned >= 0.01 {
                        Text("Interest earned so far: \(money(store.bank.earned)).").font(.caption.monospacedDigit()).foregroundStyle(Theme.green)
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Bank")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// One savings account: open it, or its balance, rate, and moves.
private struct SavingsBox: View {
    @Environment(GameStore.self) private var store
    let kind: SavingsKind
    @State private var amount = 0.0
    @State private var note: String?

    var body: some View {
        DetailBox(title: kind.longName) {
            if store.isOpen(kind) {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(percent(store.apy(kind))) APY").font(.subheadline.monospacedDigit()).foregroundStyle(Theme.green)
                    Spacer()
                    Text(money(store.savingsBalance(kind))).font(.title3.monospaced().weight(.semibold))
                }
                let accrued = store.bank.accrued[kind] ?? 0
                if accrued >= 0.005 {
                    Text("This month's interest so far: \(money(accrued)). It comes on the 1st.").font(.caption).foregroundStyle(Theme.muted)
                }
                HStack {
                    ForEach(Balance.accountTransferSteps, id: \.self) { step in
                        Button(money(step, decimals: 0)) { amount = step }.buttonStyle(PillStyle())
                    }
                }
                Stepper("Amount \(money(amount))", value: $amount, in: 0...1_000_000, step: 50).font(.subheadline.monospaced())
                HStack(spacing: 8) {
                    Button { move(toSavings: true) } label: { Text("Move in").frame(maxWidth: .infinity) }
                        .primaryButton()
                        .disabled(store.transferBlock(amount, kind: kind, toSavings: true) != nil)
                    Button { move(toSavings: false) } label: { Text("Move to checking").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedTap)
                        .disabled(store.transferBlock(amount, kind: kind, toSavings: false) != nil)
                }
                .controlSize(.regular)
                HStack(spacing: 12) {
                    Button("All of checking") { amount = max(0, (store.personalCash * 100).rounded(.down) / 100) }
                    Button("All of it") { amount = store.savingsBalance(kind) }
                }
                .font(.caption)
                Text(kind.instant ? "Moves are instant." : "Moves take 1 business day: they arrive on \(GameCalendar.date(store.nextBusinessDay).text).")
                    .font(.caption).foregroundStyle(Theme.muted)
                if let note { Text(note).font(.caption).foregroundStyle(Theme.cyan) }
            } else {
                Text(kind == .hysa ? "An online bank pays \(percent(store.apy(kind))) APY. Moves to and from checking take 1 business day. It is free, with no minimum."
                                   : "Your own bank pays \(percent(store.apy(kind))) APY. Moves are instant, and it covers a short bill for a fee. It is free, with no minimum.")
                    .font(.caption).foregroundStyle(Theme.muted)
                Button { store.openSavings(kind) } label: { Text(kind == .hysa ? "Open HYSA" : "Open savings").frame(maxWidth: .infinity) }
                    .primaryButton()
            }
        }
    }

    private func move(toSavings: Bool) {
        store.transfer(amount, kind: kind, toSavings: toSavings)
        note = "Moved \(money(amount)) \(toSavings ? "to \(kind.name)" : "to checking")\(kind.instant ? "." : ". It arrives on \(GameCalendar.date(store.nextBusinessDay).text).")"
        amount = 0
    }
}
