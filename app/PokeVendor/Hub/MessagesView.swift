import SwiftUI

/// Direct messages about cards (docs/28-messages-and-encounters.md).
struct MessagesView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let open = store.openMessages
        let earlier = store.data.messages.filter { $0.answered && $0.expiresDay >= store.day - 7 }.sorted { $0.day > $1.day }.prefix(8)
        ScrollView {
            VStack(spacing: 14) {
                DetailBox(title: "Notoriety") {
                    HStack {
                        Text("Reputation \(store.reputationName)\(store.hasAccount ? " · follower tier \(store.followerTier)" : "")")
                            .font(.subheadline)
                        Spacer()
                        Text("\(store.notoriety) / 10").font(.subheadline.monospaced()).foregroundStyle(Theme.cyan)
                    }
                    Text("More people message you as your reputation and your followers grow. They ask about bigger cards and pay more.")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
                FavorsBox()
                if open.isEmpty {
                    Text("No open messages.").font(.subheadline).foregroundStyle(Theme.muted).padding(.top, 20)
                }
                ForEach(open) { m in
                    MessageCard(message: m)
                }
                if !earlier.isEmpty {
                    DetailBox(title: "Earlier") {
                        ForEach(Array(earlier)) { m in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(m.sender).font(.subheadline.weight(.medium))
                                Text(m.text).font(.caption).foregroundStyle(Theme.muted).lineLimit(2)
                                if let reply = m.reply { Text("“\(reply)”").font(.caption.italic()) }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Messages")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            for m in open { store.markRead(m.id) }
        }
    }
}

struct MessageCard: View {
    @Environment(GameStore.self) private var store
    let message: DirectMessage
    @State private var result: String?
    @State private var asking: AskRequest?

    var body: some View {
        let m = message
        let card = store.cardForMessage(m)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon).foregroundStyle(accent)
                Text(m.sender).font(.subheadline.weight(.semibold))
                if m.atWork == true { Text("AT WORK").font(.system(size: 9, weight: .bold)).foregroundStyle(Theme.muted) }
                Spacer()
                Text(m.expiresDay == store.day ? "Ends today" : "Ends in \(m.expiresDay - store.day) day\(m.expiresDay - store.day == 1 ? "" : "s")")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(m.expiresDay == store.day ? Theme.orange : Theme.muted)
            }
            HStack(alignment: .top, spacing: 12) {
                if let url = (m.product?.image ?? (card?.print ?? m.print)?.image).flatMap(URL.init(string:)) {
                    RemoteCardImage(url: url, name: "", upright: m.product == nil)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 50, height: 70)
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("“\(m.text)”").font(.subheadline)
                    if let reply = m.reply { Text("“\(reply)”").font(.subheadline.italic()).foregroundStyle(Theme.cyan) }
                }
            }
            switch m.kind {
            case .wantsYourCard, .lookingFor:
                if let card {
                    Text("Your card: market \(quoteText(store.seenPrice(of: card), spread: card.quoteSpread))\(card.grade == nil ? " · \(card.condition.wear.rawValue)" : "")")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.muted)
                    CostLine(card.id, offer: store.saleNet(m.price, .social, id: card.id))
                } else if m.kind == .lookingFor {
                    Text("You do not have one yet. Find it before the message ends.").font(.caption).foregroundStyle(Theme.muted)
                    AskStatusLine(source: .message(m.id))
                    if let print = m.print, let slug = m.slug, !store.askableContacts.isEmpty, store.canAsk(.message(m.id)) {
                        Button { asking = AskRequest(print: print, slug: slug, source: .message(m.id), deadline: m.expiresDay) } label: {
                            Label("Ask a contact", systemImage: "person.crop.circle.badge.questionmark")
                        }
                        .buttonStyle(PillStyle())
                    }
                } else {
                    Text("You no longer have the card.").font(.caption).foregroundStyle(Theme.orange)
                }
                AdaptiveRow(spacing: 8) {
                    Button("Sell ·\u{00A0}\(money(m.price))") { result = store.acceptMessage(m.id) }
                        .buttonStyle(PillStyle(prominent: true))
                        .tint(Theme.green)
                        .disabled(card == nil)
                    let ask = ShowSession.round(m.price * 1.15)
                    Button("Ask \(money(ask))") { result = store.counterMessage(m.id, price: ask) }
                        .buttonStyle(PillStyle())
                        .disabled(m.countered || card == nil)
                    Button("No") { store.declineMessage(m.id) }
                        .buttonStyle(PillStyle())
                }
            case .rumor:
                EmptyView()
            case .tradeOffer:
                Text("Theirs: \(m.print?.name ?? "") ·\u{00A0}market \(m.print.map { quoteText(Quotes.price(of: $0, wear: (m.condition ?? .packFresh()).wear), spread: $0.quoteSpread(wear: (m.condition ?? .packFresh()).wear)) } ?? money(0)) ·\u{00A0}\((m.condition ?? .packFresh()).wear.rawValue)")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                if m.grade == nil, let print = m.print, let slot = store.masterHunt.mark(print, slug: m.slug ?? "") { MasterHitBadge(slot: slot) }
                if let card {
                    Text("Yours: \(card.print.name) ·\u{00A0}market \(quoteText(store.seenPrice(of: card), spread: card.quoteSpread))").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    CostLine(card.id)
                } else {
                    Text("You no longer have the card.").font(.caption).foregroundStyle(Theme.orange)
                }
                AdaptiveRow(spacing: 8) {
                    Button("Trade") { result = store.acceptMessage(m.id) }
                        .buttonStyle(PillStyle(prominent: true))
                        .tint(Theme.green)
                        .disabled(card == nil)
                    Button("No") { store.declineMessage(m.id) }
                        .buttonStyle(PillStyle())
                }
            case .offersCard where m.lot != nil:
                if let lot = m.lot {
                    Text(m.unseen == true ? "Contents unknown until you buy ·\u{00A0}in person"
                         : "\(lot.summary) ·\u{00A0}worth about \(money(lot.dealValue)) to a dealer ·\u{00A0}in person\(m.atWork == true ? " at work" : "")")
                        .font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                }
                AdaptiveRow(spacing: 8) {
                    Button("Buy ·\u{00A0}\(money(m.price))") { result = store.acceptMessage(m.id) }
                        .buttonStyle(PillStyle(prominent: true))
                        .disabled(!store.canAfford(m.price))
                    Button("No") { store.declineMessage(m.id) }
                        .buttonStyle(PillStyle())
                }
            case .offersCard:
                let offered = m.print.map { OwnedCard(print: $0, setSlug: m.slug ?? "", acquired: .now, paid: nil, ripID: nil, grade: m.grade) }
                let market = m.product.map { quoteText(Quotes.price(of: $0), spread: $0.quoteSpread) }
                    ?? offered.map { quoteText(store.seenPrice(of: $0), spread: $0.quoteSpread) } ?? money(0)
                Text("Market \(market) ·\u{00A0}it arrives in \(Balance.messageShipDays) days\(m.askID == nil ? " ·\u{00A0}no way to check it first" : " ·\u{00A0}found by a contact in your book")")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.muted)
                AdaptiveRow(spacing: 8) {
                    Button("Buy ·\u{00A0}\(money(m.price))") { result = store.acceptMessage(m.id) }
                        .buttonStyle(PillStyle(prominent: true))
                        .disabled(!store.canAfford(m.price))
                    Button("No") { store.declineMessage(m.id) }
                        .buttonStyle(PillStyle())
                }
            }
            if let result, !result.isEmpty { Text(result).font(.caption).foregroundStyle(Theme.cyan) }
        }
        .padding(14)
        .background(Theme.surface)
        .framed()
        .sheet(item: $asking) { AskContactSheet(request: $0) }
    }

    private var icon: String {
        switch message.kind {
        case .wantsYourCard: "bubble.left.and.text.bubble.right"
        case .lookingFor: "magnifyingglass"
        case .offersCard: "tag"
        case .tradeOffer: "arrow.left.arrow.right"
        case .rumor: "ear"
        }
    }

    private var accent: Color {
        switch message.kind {
        case .wantsYourCard, .lookingFor: Theme.green
        case .offersCard: Theme.cyan
        case .tradeOffer: Theme.green
        case .rumor: Theme.cyan
        }
    }
}
