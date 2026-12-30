import SwiftUI

/// Every upgrade in the game (docs/09-upgrades.md).
struct UpgradesView: View {
    @Environment(GameStore.self) private var store
    @Environment(AppNav.self) private var nav
    @State private var spotter = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack {
                    let affordable = store.upgradesAffordable
                    Text(affordable > 0 ? "\(affordable) you can buy now" : "Nothing to buy now")
                        .font(.caption.weight(.semibold)).foregroundStyle(affordable > 0 ? Theme.cyan : Theme.muted)
                    Spacer()
                    Text("Cash \(money(store.cash))").font(.caption.monospacedDigit())
                }
                // The restock alerts sit at the top, so the player finds them without a search (docs/69-ui-audit.md, phase 3).
                DetailBox(title: "Restock alerts") { RestockAlertsBox() }
                DetailBox(title: "Grading") {
                    if let next = store.nextCenteringTool {
                        row(name: next.name, detail: next.detail, cost: next.cost, owned: false, icon: "ruler",
                            canBuy: store.canAfford(next.cost)) { store.buyCenteringTool() }
                    } else {
                        row(name: Balance.centeringTools.last?.name ?? "Centering scanner", detail: "Exact numbers for both faces.",
                            cost: 0, owned: true, icon: "ruler", canBuy: false) {}
                    }
                    ForEach([Upgrade.cornerLoupe, .edgeLight, .surfaceLamp, .gradeEstimate, .psaMembership], id: \.self) { upgradeRow($0) }
                }
                DetailBox(title: "Selling and shows") {
                    row(name: "Vendor kit", detail: Balance.vendorKitDetail, cost: Balance.vendorKitCost, owned: store.data.vendorKit,
                        icon: "tablecells", canBuy: store.canAfford(Balance.vendorKitCost)) { store.buyVendorKit() }
                    upgradeRow(.evReadout)
                    upgradeRow(.salesAnalytics)
                    upgradeRow(.cardReader)
                    upgradeRow(.authTool)
                    upgradeRow(.fakeFilter)
                    upgradeRow(.uvLight)
                    upgradeRow(.vendorBinder)
                    upgradeRow(.slabCase)
                    upgradeRow(.foldingCart)
                    upgradeRow(.handTruck)
                    upgradeRow(.cargoVan)
                    upgradeRow(.premiumBooth)
                    upgradeRow(.showcaseCase)
                    upgradeRow(.slabStands)
                    upgradeRow(.lightBar)
                    upgradeRow(.tableBanner)
                }
                DetailBox(title: "Selling online") {
                    upgradeRow(.shippingKit)
                    upgradeRow(.repricer)
                    upgradeRow(.proSeller)
                    upgradeRow(.storeWebsite)
                }
                DetailBox(title: "Getting around") {
                    upgradeRow(.dryBag)
                    upgradeRow(.uLock)
                }
                DetailBox(title: "Contacts") {
                    upgradeRow(.contactBook)
                    upgradeRow(.bigContactBook)
                }
                DetailBox(title: "Buying") {
                    // Cars are on the Getting around screen (docs/53-cost-of-living.md). The Better car upgrade is gone.
                    ZoomLink(to: .car) {
                        ChevronRow(icon: "car.side", title: "A car", detail: store.car?.tier.name ?? "Buy one on the Getting around screen")
                    }
                    .buttonStyle(RowPressStyle())
                    upgradeRow(.dropDiscord)
                    upgradeRow(.restockBot)
                    upgradeRow(.checkoutBot)
                    upgradeRow(.savedSearch)
                    upgradeRow(.sellerResearch)
                    upgradeRow(.lotAppraisal)
                    upgradeRow(.sortingTrays)
                    upgradeRow(.bulkBroker)
                    upgradeRow(.supplyAccount)
                    upgradeRow(.priceTracker)
                    upgradeRow(.errorGuide)
                    upgradeRow(.compsSubscription)
                    upgradeRow(.reprintRadar)
                    upgradeRow(.sealInspectionKit)
                    upgradeRow(.routePlanner)
                    upgradeRow(.machineMap)
                }
                DetailBox(title: "Collecting") {
                    upgradeRow(.premiumBinder)
                }
                DetailBox(title: "Storage and security") {
                    upgradeRow(.lockedCase)
                    upgradeRow(.dehumidifier)
                    upgradeRow(.fireSafe)
                }
                DetailBox(title: "Large purchases") {
                    upgradeRow(.warehouse)
                    upgradeRow(.ownHome)
                }
                DetailBox(title: "Social media") {
                    row(name: "Analytics", detail: "The likes and the reach factors of each post, plus burnout and authenticity meters.",
                        cost: Balance.analyticsUpgradeCost, owned: store.social.analytics, icon: "chart.bar",
                        canBuy: store.hasAccount && store.canAfford(Balance.analyticsUpgradeCost)) { store.buyAnalytics() }
                    upgradeRow(.studioLights)
                    upgradeRow(.cameraKit)
                    upgradeRow(.editingSoftware)
                }
                DetailBox(title: "Rip & Ship and callouts") {
                    upgradeRow(.shippingStation)
                    upgradeRow(.overheadCamera)
                    upgradeRow(.purchaseRecords)
                }
                // Upgrades that live on their own screens (docs/09-upgrades.md).
                DetailBox(title: "On other screens") {
                    elsewhere("Store fixtures and a bigger space", detail: "Display cases, a sealed wall, play tables, cameras, a sign, a point-of-sale system, a back room, shelving, acrylic cases, and bigger units.",
                              icon: "storefront", enabled: store.cardStore != nil) { nav.path.append(.cardStore) }
                    elsewhere("Vending machine parts", detail: "A card reader, a camera, and remote stock data, for each machine.",
                              icon: "cabinet", enabled: !store.machines.isEmpty) { nav.path.append(.vending) }
                    // A hire, not an upgrade (Model/Spotter.swift).
                    elsewhere("Show spotter", detail: "Marks the vendors with deals at a card show. \(money(Balance.spotterFee)) a show day, or \(money(Balance.spotterRetainer)) every \(Balance.spotterRetainerDays) days.",
                              icon: "binoculars", enabled: true) { spotter = true }
                    elsewhere("Collection insurance", detail: "Payouts for theft and damage, for a premium every 4 weeks.",
                              icon: "umbrella", enabled: true) { nav.path.append(.wallet) }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Upgrades")
        .sheet(isPresented: $spotter) { SpotterSheet() }
        .onAppear { store.markUpgradesSeen() }
        // A buy on this screen can unlock another upgrade or the next tool. The player saw them all, so they do not badge.
        .onDisappear { store.markUpgradesSeen() }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func elsewhere(_ name: String, detail: String, icon: String, enabled: Bool, open: @escaping () -> Void) -> some View {
        ZoomButton(action: open) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: icon).font(.title3).foregroundStyle(Theme.cyan).iconColumn(28)
                VStack(alignment: .leading, spacing: 3) {
                    Text(name).font(.subheadline.weight(.semibold))
                    Text(enabled ? detail : detail + " Not open yet.").font(.caption).foregroundStyle(Theme.muted)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func upgradeRow(_ u: Upgrade) -> some View {
        row(name: u.name, detail: u.detail + (u.requires.map { " Needs the \($0.name.lowercased())." } ?? "") + (u == .cargoVan ? " Needs a car." : ""), cost: u.cost,
            owned: store.hasUpgrade(u), icon: u.icon, canBuy: store.canBuyUpgrade(u),
            cancel: u == .compsSubscription ? { store.cancelComps() } : nil) { store.buyUpgrade(u) }
    }

    private func row(name: String, detail: String, cost: Double, owned: Bool, icon: String, canBuy: Bool, cancel: (() -> Void)? = nil, buy: @escaping () -> Void) -> some View {
        AdaptiveRow(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.title3).foregroundStyle(owned ? Theme.green : Theme.cyan).iconColumn(28)
            VStack(alignment: .leading, spacing: 3) {
                Text(name).font(.subheadline.weight(.semibold))
                Text(detail).font(.caption).foregroundStyle(Theme.muted)
                if !owned, !canBuy { Text("You need more cash, or a missing part.").font(.caption2).foregroundStyle(Theme.muted) }
            }
            Spacer()
            if owned {
                if let cancel {
                    Button("Cancel", action: cancel).buttonStyle(PillStyle())
                } else {
                    Tag(text: "OWNED", color: Theme.green)
                }
            } else {
                Button(money(cost), action: buy)
                    .buttonStyle(PillStyle(prominent: true))
                    .disabled(!canBuy)
            }
        }
        .padding(.vertical, 6)
    }
}
