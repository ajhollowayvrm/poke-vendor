import SwiftUI

/// The damage to a lent card, and the three ways to make it good (Model/CreatorExtras.swift).
struct LoanDamageBox: View {
    @Environment(GameStore.self) private var store
    let influencerID: String

    var body: some View {
        ForEach(store.data.loanDamages.filter { $0.influencerID == influencerID }) { damage in
            DetailBox(title: "They damaged your card") {
                Text(damage.slab ? "The case of your \(damage.cardName) has a crack. The card and its value are fine. \"I'm so sorry. Tell me how I can fix this.\""
                     : "Your \(damage.cardName) came back with worn corners and lost \(money(damage.lost)). \"I'm so sorry. Tell me how I can fix this.\"")
                    .font(.subheadline)
                CostLine(damage.cardID)
                if damage.cash >= 0.01 {
                    Button("Take \(money(damage.cash))") { store.makeGood(damage.id, .cash) }.buttonStyle(.borderedTap)
                }
                Button("They owe you a favor ·\u{00A0}value \(Balance.makeGoodFavor)") { store.makeGood(damage.id, .favor) }.buttonStyle(.borderedTap)
                Button("Forgive it ·\u{00A0}relationship +\(Balance.makeGoodForgive)") { store.makeGood(damage.id, .forgive) }.buttonStyle(.borderedTap)
            }
        }
    }
}

/// The friends of the store: a status, and nothing more.
struct WallOfFriends: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let friends = store.wallOfFriends
        DetailBox(title: "Wall of friends") {
            if friends.isEmpty {
                Text("A creator with relationship \(Balance.friendRelationship) or more gets a photo here.").font(.caption).foregroundStyle(Theme.muted)
            }
            ForEach(friends) { person in
                ZoomLink(to: .influencer(person.id)) {
                    HStack {
                        Label(person.name, systemImage: "photo.circle").font(.subheadline)
                        Spacer()
                        if let day = store.influencerState(person.id).lastDropIn {
                            Text("Dropped in on day \(day + 1)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                    }
                }
            }
        }
    }
}

/// The partner of a pack in the builder.
struct PackPartnerPicker: View {
    @Environment(GameStore.self) private var store
    let packID: UUID

    var body: some View {
        let partner = store.playerPack(packID)?.partner
        let list = store.partnerCandidates
        if !list.isEmpty || partner != nil {
            Menu {
                Button("No partner") { store.setPackPartner(packID, nil) }
                ForEach(list) { person in
                    let block = store.partnerBlock(person.id)
                    Button("\(person.name)\(block.map { " ·\u{00A0}" + $0 } ?? "")") { store.setPackPartner(packID, person.id) }.disabled(block != nil)
                }
            } label: {
                HStack {
                    Text("Partner")
                    Spacer()
                    Text(partner.flatMap(Influencer.id)?.name ?? "None")
                    Image(systemName: "chevron.up.chevron.down").font(.caption)
                }
                .font(.subheadline)
            }
            Text("A partner shows the pack on the first day and takes \(Int(Balance.partnerShare * 100))% of the net sales. A bad pack hurts them, and they remember it.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }
}
