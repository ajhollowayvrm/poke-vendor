import SwiftUI

/// The Car screen (docs/53-cost-of-living.md): the car the player owns, a breakdown to repair or scrap, how the player
/// travels without a car, and the cars for sale.
struct CarView: View {
    @Environment(GameStore.self) private var store
    @State private var buying: CarTier?
    @State private var confirmSell = false
    @State private var confirmScrap = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let car = store.car {
                    ownedBox(car)
                } else {
                    DetailBox(title: "Your car") {
                        Text("You have no car. You travel by \(store.data.life.transit.name.lowercased()).").font(.subheadline)
                        Text("Without a car, the tote holds half as much, and deliveries are not open to you.")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                }
                transitBox
                if store.car == nil {
                    DetailBox(title: "Cars for sale") {
                        Text("Pay with cash and the card, or take a car loan with \(Int(Balance.carLoanDownShare * 100))% down. Your credit score gives a car loan rate of \(percent(store.carLoanAPR)).")
                            .font(.caption).foregroundStyle(Theme.muted)
                        ForEach(CarTier.allCases, id: \.self) { tier in carRow(tier) }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Car")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $buying) { tier in CarBuySheet(tier: tier) }
    }

    private func ownedBox(_ car: Car) -> some View {
        DetailBox(title: "Your car") {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(car.tier.name).font(.headline)
                    Text(car.tier.detail).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
                Spacer()
                Image(systemName: "car.side").font(.title2).foregroundStyle(store.carUsable ? Theme.cyan : Theme.orange)
            }
            if let p = car.problem {
                Banner(text: "\(p.title). The repair is \(money(p.repair)), \(p.shopDays) day\(p.shopDays == 1 ? "" : "s") in the shop. Until then, you travel by \(store.data.life.transit.name.lowercased()).",
                       color: Theme.orange, icon: "exclamationmark.triangle")
                if p.repair > car.price * Balance.carResaleShare {
                    Text("The repair costs more than the car is worth (\(money((car.price * Balance.carResaleShare).rounded()))).")
                        .font(.caption).foregroundStyle(Theme.orange)
                }
                HStack(spacing: 8) {
                    Button { store.repairCar() } label: { Text("Repair ·\u{00A0}\(money(p.repair))").frame(maxWidth: .infinity) }
                        .primaryButton()
                        .disabled(!store.canAfford(p.repair))
                    Button { confirmScrap = true } label: { Text("Scrap ·\u{00A0}\(money(p.scrap))").frame(maxWidth: .infinity) }
                        .buttonStyle(.bordered).tint(Theme.orange)
                }
                .controlSize(.regular)
                .confirmationDialog("Scrap your \(car.tier.name.lowercased()) for \(money(p.scrap))?", isPresented: $confirmScrap, titleVisibility: .visible) {
                    Button("Scrap it", role: .destructive) { store.scrapCar() }
                    Button("Cancel") {}
                } message: {
                    Text(store.carLoan.map { "The scrap pays part of the car loan. You still owe the rest: \(money(max(0, $0.payoff - p.scrap)))." } ?? "You will have no car.")
                }
            } else if let until = car.shopUntil, until > store.day {
                Text("In the shop ·\u{00A0}back in \(until - store.day) day\(until - store.day == 1 ? "" : "s"). You travel by \(store.data.life.transit.name.lowercased()) until then.")
                    .font(.subheadline).foregroundStyle(Theme.orange)
            }
            if let loan = store.carLoan {
                Text("Car loan: \(money(loan.payoff)) left ·\u{00A0}\(money(loan.payment)) every 4 weeks ·\u{00A0}\(percent(loan.apr)) APR")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            Button { confirmSell = true } label: { Text("Sell the car ·\u{00A0}\(money(store.carSaleValue))").frame(maxWidth: .infinity) }
                .buttonStyle(.bordered)
                .disabled(store.carSellBlock != nil)
                .confirmationDialog("Sell your \(car.tier.name.lowercased()) for \(money(store.carSaleValue))?", isPresented: $confirmSell, titleVisibility: .visible) {
                    Button("Sell it", role: .destructive) { store.sellCar() }
                    Button("Cancel") {}
                } message: {
                    Text(store.carLoan == nil ? "You will travel by bus or rideshare." : "The sale pays off the car loan first.")
                }
            if let block = store.carSellBlock {
                Text(block).font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    private var transitBox: some View {
        DetailBox(title: "Without a car") {
            Picker("Travel by", selection: Binding(get: { store.data.life.transit }, set: { store.setTransit($0) })) {
                ForEach(TransitMode.allCases, id: \.self) { Text($0.name).tag($0) }
            }
            .pickerStyle(.segmented)
            Text("Bus: \(money(Balance.busFare)) a trip, a \(Int(Balance.busWaitMinutes))-minute wait, a walk, and slow trips. It runs from 6 AM to midnight.")
                .font(.caption).foregroundStyle(Theme.muted)
            Text("Rideshare: \(money(Balance.rideBase)) plus \(money(Balance.ridePerMile)) a mile and \(money(Balance.ridePerMinute)) a minute. Fast, at any hour. After midnight, every trip is a rideshare.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private func carRow(_ tier: CarTier) -> some View {
        Button { buying = tier } label: {
            HStack {
                Image(systemName: "car.side").foregroundStyle(Theme.cyan).frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(tier.name).font(.subheadline.weight(.semibold))
                    Text(tier.detail).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    Text(tier == .beater ? "Cheap, slow, and it breaks down often." : tier == .used ? "A fair car. It breaks down now and then." : "Fast, good on gas, and it rarely breaks down.")
                        .font(.caption2).foregroundStyle(Theme.muted)
                }
                Spacer()
                Text(money(tier.price)).font(.subheadline.monospaced())
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, 4)
    }
}

extension CarTier: Identifiable {
    var id: String { rawValue }
}

/// Buys one car: cash and the card, or a car loan with a term.
struct CarBuySheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let tier: CarTier
    @State private var loan = false
    @State private var term = Balance.carLoanTerms[0]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(tier.detail).font(.subheadline)
                    Text("Price \(money(tier.price))").font(.headline.monospacedDigit())
                }
                .listRowBackground(Theme.surface)
                Section("How to pay") {
                    Picker("Pay", selection: $loan) {
                        Text("Cash and card").tag(false)
                        Text("Car loan").tag(true)
                    }
                    .pickerStyle(.segmented)
                    if loan {
                        Picker("Term", selection: $term) {
                            ForEach(Balance.carLoanTerms, id: \.self) { Text("\(Int((Double($0) * 28 / 30.4).rounded())) months").tag($0) }
                        }
                        .pickerStyle(.segmented)
                        let payment = store.carLoanPayment(tier, term: term)
                        Text("\(money(store.carDownPayment(tier))) down. \(term) payments of \(money(payment)) every 4 weeks at \(percent(store.carLoanAPR)) APR. Total \(money(store.carDownPayment(tier) + payment * Double(term))).")
                            .font(.caption).foregroundStyle(Theme.muted)
                        Text("A car loan that goes to collections loses the car.").font(.caption).foregroundStyle(Theme.orange)
                    }
                    Text("Insurance is \(money(tier.insurance)) a month, on the 1st.").font(.caption).foregroundStyle(Theme.muted)
                }
                .listRowBackground(Theme.surface)
                Section {
                    let block = store.carBuyBlock(tier, loanTerm: loan ? term : nil)
                    Button(loan ? "Buy with a car loan" : "Buy for \(money(tier.price))") {
                        store.buyCar(tier, loanTerm: loan ? term : nil)
                        dismiss()
                    }
                    .disabled(block != nil)
                    if let block { Text(block).font(.caption).foregroundStyle(Theme.muted) }
                }
                .listRowBackground(Theme.surface)
            }
            .navyForm()
            .navigationTitle(tier.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
