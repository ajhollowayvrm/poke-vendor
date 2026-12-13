import SwiftUI

/// The microloan and the SBA loan on the Loans screen (docs/proposals/business-funding.md, 2B and 2C; Model/BigLoans.swift). The box shows
/// the application step the player is in: what the lender wants, the wait for the decision, an offer to sign, or a no.
struct BigLoanBox: View {
    @Environment(GameStore.self) private var store
    let kind: Loan.Kind
    @State private var use = LoanUse.stock
    @State private var amount = 0.0
    @State private var term = 0
    @State private var note: String?

    private var isSBA: Bool { kind == .sba }
    private var title: String { isSBA ? "SBA loan" : "Microloan" }

    var body: some View {
        DetailBox(title: title) {
            if let a = store.application, a.kind == kind {
                step(a)
            } else if let other = store.application, other.declined == nil {
                blocked(store.applicationNote)
            } else {
                apply
            }
            if let note { Text(note).font(.caption).foregroundStyle(Theme.cyan) }
        }
    }

    private func blocked(_ text: String) -> some View {
        Text(text).font(.caption).foregroundStyle(Theme.muted)
    }

    // MARK: - Before the application

    private var intro: String {
        isSBA
            ? "\(Balance.sbaLender) makes a bank loan with an SBA guarantee: \(money(Balance.sbaMin)) to \(money(Balance.sbaMax)), at a fixed rate, over \(Balance.sbaTerms.map(String.init).joined(separator: ", ")) payments. It is bigger and longer than the business loan. It is not cheaper: the rate is 12.25% to 15.25%, and the guaranty fee comes out of the money. The payment is fixed, and a slow month does not lower it. Above \(money(Balance.sbaCollateralAbove)), the lender holds a lien on the store stock. You guarantee it with your own money, and so does each partner with \(Int(Balance.sbaGuaranteeShare * 100))% or more."
            : "\(Balance.microLender) is a nonprofit that makes small loans: \(money(Balance.microMin)) to \(money(Balance.microMax)) at 8% to 13%, over \(Balance.microTerms.map(String.init).joined(separator: ", ")) payments, with no fee. It can fund a lease. The lender holds a lien on your stock, and you guarantee the loan with your own money."
    }

    @ViewBuilder private var apply: some View {
        blocked(intro)
        if isSBA {
            ForEach(store.sbaRequirements) { r in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: r.met ? "checkmark.circle.fill" : "xmark.circle")
                        .foregroundStyle(r.met ? Theme.green : Theme.orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.label).font(.subheadline)
                        Text(r.detail).font(.caption).foregroundStyle(Theme.muted)
                    }
                }
            }
        }
        if let reason = isSBA ? store.sbaBlock() : store.microloanBlock() {
            if !isSBA { Text(reason).font(.caption).foregroundStyle(Theme.orange) }
        } else {
            if isSBA {
                Picker("Use", selection: $use) {
                    ForEach(LoanUse.allCases) { Text($0.rawValue).tag($0) }
                }
                .adaptiveSegmented()
                Text("The use shows on the offer and in the ledger. It does not lock the money.").font(.caption).foregroundStyle(Theme.muted)
            }
            HStack(spacing: 0) {
                StatCell(label: "Limit", value: money(isSBA ? store.sbaBestLimit : store.microloanLimit))
                StatCell(label: "Decision", value: "\(isSBA ? Balance.sbaDecisionDays : Balance.microDecisionDays) days")
                StatCell(label: "Score", value: "−\(-Balance.scoreInquiry)", color: Theme.orange)
            }
            Button("Apply") { note = store.applyForLoan(kind, use: isSBA ? use : nil) }
                .primaryButton()
        }
    }

    // MARK: - The application

    @ViewBuilder private func step(_ a: LoanApplication) -> some View {
        if let reason = a.declined {
            Text(reason).font(.caption).foregroundStyle(Theme.orange)
            Button("OK") { store.dismissApplication() }.buttonStyle(.borderedTap)
        } else if let s = a.signed {
            Text("You signed for \(money(s.amount)) at \(preciseRate(s.apr)) over \(s.periods) payments. The money comes into the business account on day \(s.fundDay + 1), less the \(money(store.guarantyFee(s.amount))) guaranty fee.")
                .font(.subheadline)
        } else if let offer = a.offer {
            sign(a, offer)
        } else {
            Text("Your application waits for a decision. The lender decides on day \(a.decisionDay + 1).").font(.subheadline)
            if let use = a.use { Text("Use: \(use.rawValue).").font(.caption).foregroundStyle(Theme.muted) }
            if !(a.guarantors ?? []).isEmpty {
                Text("\((a.guarantors ?? []).joined(separator: " and ")) guarantee\((a.guarantors ?? []).count == 1 ? "s" : "") it with you.").font(.caption).foregroundStyle(Theme.cyan)
            }
        }
    }

    private func sign(_ a: LoanApplication, _ offer: BigLoanOffer) -> some View {
        let term = offer.terms.contains(self.term) ? self.term : offer.terms[offer.terms.count / 2]
        let most = offer.most(for: term)
        let start = offer.kind == .sba ? min(most, max(offer.minAmount, 50_000)) : min(most, max(offer.minAmount, 20_000))
        let wanted = amount > 0 ? amount : start
        let floorMin = offer.kind == .sba ? (offer.minAmount / offer.step).rounded(.up) * offer.step : offer.minAmount
        let amount = most >= floorMin ? min(max((wanted / offer.step).rounded(.down) * offer.step, floorMin), most) : 0
        let apr = store.bigLoanRate(offer, amount: amount)
        let payment = (amortizedPayment(amount: max(amount, 1), apr: apr, periods: term) * 100).rounded() / 100
        let fee = offer.kind == .sba ? store.guarantyFee(amount) : 0
        let interest = payment * Double(term) - amount
        let expires = (a.expiresDay ?? 0)
        return VStack(alignment: .leading, spacing: 8) {
            Text("\(offer.lender) made an offer: \(money(offer.minAmount)) to \(money(offer.maxes.max() ?? 0)). It runs out on day \(expires + 1).")
                .font(.subheadline)
            if let use = a.use { Text("Use: \(use.rawValue).").font(.caption).foregroundStyle(Theme.muted) }
            if amount > 0 {
                Stepper("Borrow \(money(amount))", value: Binding(get: { amount }, set: { self.amount = $0 }), in: floorMin...most, step: offer.step)
                    .font(.subheadline)
                Picker("Term", selection: Binding(get: { term }, set: { self.term = $0; self.amount = 0 })) {
                    ForEach(offer.terms, id: \.self) { Text("\($0) payments").tag($0) }
                }
                .adaptiveSegmented()
                HStack(spacing: 0) {
                    StatCell(label: "Every 4 weeks", value: money(payment))
                    StatCell(label: "Rate", value: preciseRate(apr))
                    StatCell(label: "Interest", value: money(interest), color: Theme.orange)
                }
                if fee > 0 {
                    Text("The guaranty fee is \(money(fee)). You get \(money(amount - fee)) tomorrow. The coverage rule limits a short term: the payments must stay at \(Int(Balance.sbaCoverageShare * 100))% of an average month's net.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                if amount > Balance.sbaCollateralAbove || offer.kind == .microloan {
                    Text("The lender holds a lien on \(store.data.cardStore != nil ? "the store stock" : "your stock"). A third missed payment is a default: the lender takes stock at \(Int(Balance.collateralShare * 100))% of market, and the rest goes to collections. You guaranteed it with your own money.")
                        .font(.caption).foregroundStyle(Theme.orange)
                }
                Button("Sign for \(money(amount))") { note = store.signBigLoan(amount: amount, periods: term) }
                    .primaryButton()
            } else {
                Text("The limit for this term is under the least. Pick a longer term.").font(.caption).foregroundStyle(Theme.orange)
            }
            Button("Turn it down") { store.declineBigOffer() }.buttonStyle(.borderedTap)
        }
    }
}

@MainActor
extension GameStore {
    /// The line that the other kind of application shows in this box.
    var applicationNote: String {
        guard data.debt.application != nil else { return "" }
        return "Another loan application is open. Finish it first."
    }
}
