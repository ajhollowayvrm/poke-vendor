import SwiftUI

/// The Getting around screen (docs/61-getting-around.md): the way the player travels, the car, the other vehicles, the
/// motorcycle license, and what is for sale. It replaced the Car screen of docs/53-cost-of-living.md.
struct CarView: View {
    @Environment(GameStore.self) private var store
    @State private var buying: CarTier?
    @State private var buyingVehicle: VehicleKind?
    @State private var confirmSell = false
    @State private var confirmScrap = false
    @State private var message: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                modeBox
                if let message { Banner(text: message, color: Theme.cyan, icon: "info.circle") }
                if let car = store.car { ownedBox(car) }
                ForEach(store.data.life.vehicles) { v in VehicleBox(vehicle: v) }
                if store.data.life.licensed != true { licenseBox }
                saleBox
                busBox
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Getting around")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $buying) { tier in CarBuySheet(tier: tier) }
        .sheet(item: $buyingVehicle) { kind in VehicleBuySheet(kind: kind) }
    }

    /// The default mode: one row for each way the player can travel now.
    private var modeBox: some View {
        let now = store.defaultChoice
        return DetailBox(title: "How you travel") {
            Text("Today: \(store.travelStatus(gallon: true)).").font(.subheadline)
            ForEach(store.defaultChoices) { choice in
                Button {
                    Haptics.select()
                    store.setDefaultMode(choice)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: choice.icon).foregroundStyle(Theme.cyan).iconColumn(24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(choice.name).font(.subheadline.weight(.medium)).foregroundStyle(Theme.text)
                            Text(store.modeDetail(choice)).font(.caption).foregroundStyle(Theme.muted)
                        }
                        Spacer(minLength: 0)
                        if choice == now { Image(systemName: "checkmark").foregroundStyle(Theme.cyan) }
                    }
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Text("Each trip uses your pick. When it cannot go, the trip tries the next way: car, motorcycle, moped, e-bike, e-scooter, bike, bus, rideshare. The Go screen shows why.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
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
                Banner(text: "\(p.title). The repair is \(money(p.repair)), \(p.shopDays) day\(p.shopDays == 1 ? "" : "s") in the shop. Until then, you travel by \(store.travelWord).",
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
                        .buttonStyle(.borderedTap).tint(Theme.orange)
                }
                .controlSize(.regular)
                .confirmationDialog("Scrap your \(car.tier.name.lowercased()) for \(money(p.scrap))?", isPresented: $confirmScrap, titleVisibility: .visible) {
                    Button("Scrap it", role: .destructive) { store.scrapCar() }
                    Button("Cancel") {}
                } message: {
                    Text(store.carLoan.map { "The scrap pays part of the car loan. You still owe the rest: \(money(max(0, $0.payoff - p.scrap)))." } ?? "You will have no car.")
                }
            } else if let until = car.shopUntil, until > store.day {
                Text("In the shop ·\u{00A0}back in \(until - store.day) day\(until - store.day == 1 ? "" : "s"). You travel by \(store.travelWord) until then.")
                    .font(.subheadline).foregroundStyle(Theme.orange)
            }
            if let loan = store.carLoan {
                Text("Car loan: \(money(loan.payoff)) left ·\u{00A0}\(money(loan.payment)) every 4 weeks ·\u{00A0}\(percent(loan.apr)) APR")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            Button { confirmSell = true } label: { Text("Sell the car ·\u{00A0}\(money(store.carSaleValue))").frame(maxWidth: .infinity) }
                .buttonStyle(.borderedTap)
                .disabled(store.carSellBlock != nil)
                .confirmationDialog("Sell your \(car.tier.name.lowercased()) for \(money(store.carSaleValue))?", isPresented: $confirmSell, titleVisibility: .visible) {
                    Button("Sell it", role: .destructive) { store.sellCar() }
                    Button("Cancel") {}
                } message: {
                    Text(store.carLoan == nil ? "You will travel by the next way in your travel order on this screen." : "The sale pays off the car loan first.")
                }
            if let block = store.carSellBlock {
                Text(block).font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    /// The motorcycle test: a block of hours at the DMV. A motorcycle cannot be ridden without it.
    private var licenseBox: some View {
        DetailBox(title: "Motorcycle license") {
            Text("A motorcycle needs a license. The test takes \(Int(Balance.motoLicenseHours)) hours at the DMV, \(GameStore.clock(Balance.dmvOpen)) – \(GameStore.clock(Balance.dmvClose)), closed on Sunday. The fee is \(money(Balance.motoLicenseFee)).")
                .font(.caption).foregroundStyle(Theme.muted)
            let block = store.licenseBlock
            Button {
                if store.takeLicenseTest() {
                    Haptics.celebrate()
                    message = "You passed the test. You can ride a motorcycle now."
                }
            } label: {
                Text("Take the test ·\u{00A0}\(money(Balance.motoLicenseFee))").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedTap)
            .disabled(block != nil)
            if let block { Text(block).font(.caption).foregroundStyle(Theme.orange) }
        }
    }

    private var saleBox: some View {
        let kinds = VehicleKind.allCases.filter { store.vehicle($0) == nil }
        return DetailBox(title: "For sale") {
            Text("Pay with cash and the card, or take a loan with \(Int(Balance.carLoanDownShare * 100))% down on a price of \(money(Balance.vehicleLoanMin)) or more. Your credit score gives a loan rate of \(percent(store.carLoanAPR)). A vehicle sells for \(Int(Balance.carResaleShare * 100))% of its price.")
                .font(.caption).foregroundStyle(Theme.muted)
            ForEach(kinds) { kind in vehicleRow(kind) }
            if store.car == nil { ForEach(CarTier.allCases, id: \.self) { tier in carRow(tier) } }
        }
    }

    private var busBox: some View {
        DetailBox(title: "Bus and rideshare") {
            Text("Bus: \(money(Balance.busFare)) a trip, a \(Int(Balance.busWaitMinutes))-minute wait, a walk, and slow trips. It runs from 6 AM to midnight.")
                .font(.caption).foregroundStyle(Theme.muted)
            Text("Rideshare: \(money(Balance.rideBase)) plus \(money(Balance.ridePerMile)) a mile and \(money(Balance.ridePerMinute)) a minute. Fast, at any hour, and it carries \(Balance.rideshareCarry) spaces.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private func vehicleRow(_ kind: VehicleKind) -> some View {
        Button { buyingVehicle = kind } label: {
            HStack {
                Image(systemName: kind.icon).foregroundStyle(Theme.cyan).frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(kind.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                    Text(kind.detail).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    Text(kind.pitch).font(.caption2).foregroundStyle(Theme.muted)
                }
                Spacer()
                Text(money(kind.price)).font(.subheadline.monospaced()).foregroundStyle(Theme.text)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, 4)
    }

    private func carRow(_ tier: CarTier) -> some View {
        Button { buying = tier } label: {
            HStack {
                Image(systemName: "car.side").foregroundStyle(Theme.cyan).frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(tier.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                    Text(tier.detail).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    Text(tier == .beater ? "Cheap, slow, and it breaks down often." : tier == .used ? "A fair car. It breaks down now and then." : "Fast, good on gas, and it rarely breaks down.")
                        .font(.caption2).foregroundStyle(Theme.muted)
                }
                Spacer()
                Text(money(tier.price)).font(.subheadline.monospaced()).foregroundStyle(Theme.text)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, 4)
    }
}

/// One vehicle that the player owns: its state, a breakdown to repair or scrap, its loan, and the sale.
struct VehicleBox: View {
    @Environment(GameStore.self) private var store
    let vehicle: Vehicle
    @State private var confirmSell = false
    @State private var confirmScrap = false

    var body: some View {
        let kind = vehicle.kind
        DetailBox(title: kind.name) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(kind.name).font(.headline)
                    Text(kind.detail).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    if let left = store.rangeLeft(vehicle) {
                        Text("Range left today: \(String(format: "%.1f", left)) miles").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                }
                Spacer()
                Image(systemName: kind.icon).font(.title2).foregroundStyle(store.vehicleUsable(vehicle) ? Theme.cyan : Theme.orange)
            }
            if let p = vehicle.problem {
                Banner(text: "\(p.title). The repair is \(money(p.repair)), \(p.shopDays) day\(p.shopDays == 1 ? "" : "s") in the shop.",
                       color: Theme.orange, icon: "exclamationmark.triangle")
                HStack(spacing: 8) {
                    Button { store.repairVehicle(kind) } label: { Text("Repair ·\u{00A0}\(money(p.repair))").frame(maxWidth: .infinity) }
                        .primaryButton()
                        .disabled(!store.canAfford(p.repair))
                    Button { confirmScrap = true } label: { Text("Scrap ·\u{00A0}\(money(p.scrap))").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedTap).tint(Theme.orange)
                }
                .controlSize(.regular)
                .confirmationDialog("Scrap your \(kind.word) for \(money(p.scrap))?", isPresented: $confirmScrap, titleVisibility: .visible) {
                    Button("Scrap it", role: .destructive) { store.scrapVehicle(kind) }
                    Button("Cancel") {}
                }
            } else if let until = vehicle.shopUntil, until > store.day {
                Text("In the shop ·\u{00A0}back in \(until - store.day) day\(until - store.day == 1 ? "" : "s").")
                    .font(.subheadline).foregroundStyle(Theme.orange)
            }
            if kind == .motorcycle, store.data.life.licensed != true {
                Text("You cannot ride it until you pass the license test.").font(.caption).foregroundStyle(Theme.orange)
            }
            if let loan = store.vehicleLoan(vehicle) {
                Text("Loan: \(money(loan.payoff)) left ·\u{00A0}\(money(loan.payment)) every 4 weeks ·\u{00A0}\(percent(loan.apr)) APR")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
            }
            Button { confirmSell = true } label: { Text("Sell ·\u{00A0}\(money(store.vehicleSaleValue(vehicle)))").frame(maxWidth: .infinity) }
                .buttonStyle(.borderedTap)
                .disabled(store.vehicleSellBlock(vehicle) != nil)
                .confirmationDialog("Sell your \(kind.word) for \(money(store.vehicleSaleValue(vehicle)))?", isPresented: $confirmSell, titleVisibility: .visible) {
                    Button("Sell it", role: .destructive) { store.sellVehicle(kind) }
                    Button("Cancel") {}
                } message: {
                    Text(store.vehicleLoan(vehicle) == nil ? "You will travel by the next way in your travel order on this screen." : "The sale pays off the loan first.")
                }
            if let block = store.vehicleSellBlock(vehicle) {
                Text(block).font(.caption).foregroundStyle(Theme.muted)
            }
        }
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
                    .adaptiveSegmented()
                    if loan {
                        Picker("Term", selection: $term) {
                            ForEach(Balance.carLoanTerms, id: \.self) { Text("\(Int((Double($0) * 28 / 30.4).rounded())) months").tag($0) }
                        }
                        .adaptiveSegmented()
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


/// Buys one vehicle: cash and the card, or a loan with a term.
struct VehicleBuySheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let kind: VehicleKind
    @State private var loan = false
    @State private var term = Balance.carLoanTerms[0]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(kind.detail).font(.subheadline)
                    Text("Price \(money(kind.price))").font(.headline.monospacedDigit())
                }
                .listRowBackground(Theme.surface)
                Section("How to pay") {
                    if kind.price >= Balance.vehicleLoanMin {
                        Picker("Pay", selection: $loan) {
                            Text("Cash and card").tag(false)
                            Text("Loan").tag(true)
                        }
                        .adaptiveSegmented()
                    }
                    if loan {
                        Picker("Term", selection: $term) {
                            ForEach(Balance.carLoanTerms, id: \.self) { Text("\(Int((Double($0) * 28 / 30.4).rounded())) months").tag($0) }
                        }
                        .adaptiveSegmented()
                        let payment = store.vehicleLoanPayment(kind, term: term)
                        Text("\(money(store.vehicleDownPayment(kind))) down. \(term) payments of \(money(payment)) every 4 weeks at \(percent(store.carLoanAPR)) APR. Total \(money(store.vehicleDownPayment(kind) + payment * Double(term))).")
                            .font(.caption).foregroundStyle(Theme.muted)
                        Text("A loan that goes to collections loses the vehicle.").font(.caption).foregroundStyle(Theme.orange)
                    }
                    if kind.monthly > 0 {
                        Text("\(kind.monthlyLabel.capitalized) is \(money(kind.monthly)) a month, on the 1st.").font(.caption).foregroundStyle(Theme.muted)
                    }
                }
                .listRowBackground(Theme.surface)
                Section {
                    let block = store.vehicleBuyBlock(kind, loanTerm: loan ? term : nil)
                    Button(loan ? "Buy with a loan" : "Buy for \(money(kind.price))") {
                        store.buyVehicle(kind, loanTerm: loan ? term : nil)
                        Haptics.hit()
                        dismiss()
                    }
                    .disabled(block != nil)
                    if let block { Text(block).font(.caption).foregroundStyle(Theme.muted) }
                }
                .listRowBackground(Theme.surface)
            }
            .navyForm()
            .navigationTitle(kind.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
