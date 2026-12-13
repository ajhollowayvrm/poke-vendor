import SwiftUI

/// The secondary wholesaler's trade terms: the step, the limit, the next step, and the bills (Model/SecondaryTerms.swift).
struct SecondaryTermsBox: View {
    @Environment(GameStore.self) private var store

    private func status(_ p: Payable, discount: Double) -> String {
        if p.late { return "LATE ·\u{00A0}was due day \(p.dueDay + 1)" + ((p.interest ?? 0) >= 0.01 ? " ·\u{00A0}interest \(money(p.interest ?? 0))" : "") }
        if store.day > p.dueDay { return "Past due since day \(p.dueDay + 1) ·\u{00A0}your terms drop a step on day \(p.dueDay + Balance.payableHoldDays + 1)" }
        if discount > 0, let last = p.discountDay { return "Save \(money(discount)) by day \(last + 1) ·\u{00A0}due day \(p.dueDay + 1)" }
        return "Due day \(p.dueDay + 1)"
    }

    var body: some View {
        let bills = store.payables.filter(\.isSecondary)
        DetailBox(title: "Trade terms") {
            HStack {
                Text(store.secondaryStepName).font(.subheadline.weight(.semibold))
                Spacer()
                Text(store.secondaryStep == 0 ? "Pay now" : "Limit \(money(store.secondaryLimit)) ·\u{00A0}\(money(store.secondaryOwed)) owed")
                    .font(.caption.monospacedDigit())
            }
            if !store.hasStoreAccount {
                let reqs = store.secondaryRequirements
                if !reqs.isEmpty {
                    Text(store.secondaryStep == 0 ? "Net 15 needs:" : "Net 30 (with 2/10) needs:").font(.caption).foregroundStyle(Theme.muted)
                    ForEach(reqs, id: \.label) { r in
                        HStack(spacing: 8) {
                            Image(systemName: r.met ? "checkmark.circle.fill" : "circle").foregroundStyle(r.met ? Theme.green : Theme.muted)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(r.label).font(.subheadline)
                                Text(r.detail).font(.caption2).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                }
                if store.secondaryStep >= 1 {
                    Toggle("Buy on net terms", isOn: Binding(get: { store.data.distributor.useTerms == true }, set: { store.setUseTerms($0) }))
                        .font(.subheadline)
                    Text("Pay \(store.secondaryTermDays) days after the order. \(store.secondaryStep >= 2 ? "Pay in \(Balance.earlyPayDays) days and the bill is \(percent(Balance.earlyPayRate)) less. " : "")A late bill drops your terms one step and earns interest. It never touches a hobby account.")
                        .font(.caption2).foregroundStyle(Theme.muted)
                }
                if let closed = store.secondaryClosedBlock {
                    Text(closed).font(.caption2).foregroundStyle(Theme.orange)
                }
            }
            ForEach(bills) { p in
                let discount = p.discount(on: store.day)
                let pay = p.owed - discount
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(p.label).font(.caption).lineLimit(1)
                        Text(status(p, discount: discount)).font(.caption2.monospacedDigit())
                            .foregroundStyle(p.late ? Theme.orange : discount > 0 ? Theme.green : Theme.muted)
                    }
                    Spacer()
                    Button("Pay \(money(pay))") { store.payPayable(p.id) }
                        .buttonStyle(PillStyle())
                        .disabled(store.balance(store.distributorAccount) < pay - 0.001)
                }
            }
        }
    }
}
