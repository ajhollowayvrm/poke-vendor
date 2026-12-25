import SwiftUI

struct FloorStage: View {
    let session: ShowSession

    @Environment(GameStore.self) private var store

    var body: some View {
        ZStack {
            if let vendor = session.openVendor {
                VendorStage(session: session, vendor: vendor)
                    .transition(.move(edge: .trailing))
            } else {
                FloorList(session: session)
                    .transition(.move(edge: .leading))
            }
            // Someone stops the player on the way to a table.
            if let approach = session.approach {
                Color.black.opacity(0.6).ignoresSafeArea()
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Someone stops you").font(.headline).padding(.top, 8)
                            VisitorCard(visitor: approach, asking: nil, tool: store.data.centeringTool)
                            StashPanel(session: session, visitor: approach)
                            DealButtons(session: session, visitor: approach, part: .more)
                        }
                        .padding(16)
                    }
                    VStack(spacing: 8) {
                        DealButtons(session: session, visitor: approach, part: .pinned)
                        Button(approach.intent == .sell ? "Pass" : "Decline") { withAnimation { session.decline() } }
                            .buttonStyle(.borderedTap)
                            .controlSize(.large)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 12)
                    }
                    .pinnedFooter()
                }
                .background(Theme.background)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: session.approach?.id)
    }
}

private struct FloorList: View {
    @Environment(GameStore.self) private var store
    let session: ShowSession
    @State private var booth = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if session.hasGradingBooth {
                        // On-site grading at a regional show (docs/20-card-shows.md).
                        Button { booth = true } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "seal").frame(width: 36, height: 36)
                                    .background(Theme.green.opacity(0.15), in: RoundedRectangle(cornerRadius: 8)).foregroundStyle(Theme.green)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("PSA grading booth").font(.subheadline.weight(.semibold))
                                    Text("\(money(Balance.onSiteGradingFee)) a card ·\u{00A0}the slab in hand the same day ·\u{00A0}about 20 minutes").font(.caption).foregroundStyle(Theme.muted)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                            }
                            .padding(12)
                            .background(Theme.surface)
                            .overlay(Rectangle().stroke(Theme.green.opacity(0.5)))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .sheet(isPresented: $booth) { GradingBoothSheet(session: session) }
                    }
                    // The creators who appear at this event today (Model/InfluencerAmbient.swift).
                    if let spot = store.appearanceSpot(of: session) { AppearanceBox(spot: spot, session: session) }
                    Text(session.venue.isShow ? "The floor ·\u{00A0}\(session.vendors.count) tables" : session.venue.name).font(.title3.bold())
                    Text(session.venue.isShow
                         ? "Each table is a dealer, a shop, or a person. Looking over a table takes about \(Int(Balance.vendorVisitMinutes)) minutes\(session.hasTable ? ", and buyers who come to your table meanwhile leave" : "")."
                         : session.venue.walkIn
                         ? "\(session.vendors.count) binders are out. Looking through one takes about \(Int(Balance.vendorVisitMinutes)) minutes. People may come up to you with cards to sell."
                         : "Look over what is out. A look takes about \(Int(Balance.vendorVisitMinutes)) minutes. The seller may come up to you.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)
                    if let report = session.spotterReport {
                        Text("Spotter: \(report.filters.brief)").font(.caption).foregroundStyle(Theme.orange)
                    }
                    let hunt = store.masterHunt
                    let needed = hunt.count(session.vendors.flatMap { $0.items.map(\.goods) })
                    if needed > 0 {
                        Text("Master set: \(needed) needed on this floor").font(.caption.weight(.semibold)).foregroundStyle(MasterHitStyle.color)
                    }
                    ForEach(session.vendors) { vendor in
                        Button { withAnimation(.easeInOut(duration: 0.25)) { session.visit(vendor) } } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 12) {
                                    Image(systemName: vendor.kind.icon)
                                        .frame(width: 36, height: 36)
                                        .background((vendor.kind == .vintageDealer ? Color(red: 1, green: 0.8, blue: 0.3) : Theme.cyan).opacity(0.15),
                                                    in: RoundedRectangle(cornerRadius: 8))
                                        .foregroundStyle(vendor.kind == .vintageDealer ? Color(red: 1, green: 0.8, blue: 0.3) : Theme.cyan)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(vendor.name).font(.subheadline.weight(.semibold))
                                        Text(vendor.kind.label).font(.caption).foregroundStyle(Theme.muted)
                                        Text(vendor.tags).font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted).lineLimit(1)
                                        if let best = vendor.kind.paysMostFor {
                                            Text("Pays most for \(best)").font(.caption2.weight(.semibold)).foregroundStyle(Theme.green).lineLimit(1)
                                        }
                                    }
                                    Spacer()
                                    if let id = vendor.contactID {
                                        LevelBadge(level: store.level(id))
                                    }
                                    if vendor.visited {
                                        Text("SEEN").font(.system(size: 9, weight: .bold)).foregroundStyle(Theme.muted)
                                    }
                                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                                }
                                SpotterTag(marks: session.spotterMarks(at: vendor)).padding(.leading, 48)
                                MasterCountTag(count: hunt.count(vendor.items.map(\.goods))).padding(.leading, 48)
                            }
                            .padding(12)
                            .background(Theme.surface)
                            .framed()
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            NewItemsButton(session: session).padding(.horizontal, 16).padding(.top, 8)
            HStack(spacing: 10) {
                if session.hasTable {
                    Button { withAnimation { session.backToTable() } } label: {
                        Text(session.opened ? "Back to my table" : "Set up the table").frame(maxWidth: .infinity)
                    }
                    .primaryButton()
                } else {
                    Button { withAnimation { session.packUp() } } label: {
                        Text(session.venue.isShow ? "Leave the show" : "Leave").frame(maxWidth: .infinity)
                    }
                        .primaryButton()
                }
            }
            .controlSize(.large)
            .padding(16)
        }
    }
}
