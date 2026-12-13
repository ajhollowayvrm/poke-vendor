import SwiftUI

// The Move sheet and the Where it is box (docs/66-inventory-by-place.md, Parts 3 and 4).

/// A request to open the Move sheet. `ids` is in order: the copy that the player tapped first. `startCount` is how many
/// of them move at the start: 1 from a detail screen, all of them from select mode.
struct MoveRequest: Identifiable {
    let id = UUID()
    let ids: [UUID]
    var startCount: Int
}

struct MoveSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let request: MoveRequest
    @State private var pick: MoveDest?
    @State private var count: Int
    @State private var result: String?

    init(request: MoveRequest) {
        self.request = request
        _count = State(initialValue: max(1, min(request.startCount, request.ids.count)))
    }

    private var chosen: Set<UUID> { Set(request.ids.prefix(count)) }

    var body: some View {
        let movable = store.movableIDs(chosen)
        let choices = store.moveChoices(movable)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if request.ids.count > 1 {
                        Stepper("Move \(count) of \(request.ids.count)", value: $count, in: 1...request.ids.count)
                            .font(.subheadline)
                    }
                    if let from = fromText(movable) {
                        Text(from).font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    if movable.count < chosen.count {
                        Text("\(chosen.count - movable.count) of these cannot move now. They stay where they are.")
                            .font(.caption).foregroundStyle(Theme.orange)
                    }
                    if choices.isEmpty {
                        Text("Nothing here can move now.").font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    ForEach(choices) { choice in
                        Button {
                            pick = choice.dest
                            Haptics.select()
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                            // A radio mark, so the choice does not rest on color alone.
                            Image(systemName: pick == choice.dest ? "largecircle.fill.circle" : "circle")
                                .font(.title3)
                                .foregroundStyle(pick == choice.dest ? Theme.cyan : Theme.muted)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(choice.dest.title).font(.body.weight(.semibold))
                                Text(choice.owner).font(.subheadline).foregroundStyle(Theme.text)
                                Text(choice.trip).font(.caption).foregroundStyle(Theme.muted)
                                if let block = choice.block {
                                    Text(block).font(.caption).foregroundStyle(Theme.orange)
                                }
                            }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(pick == choice.dest ? Theme.cyan.opacity(0.14) : Theme.surface)
                            .overlay(RoundedRectangle(cornerRadius: 12)
                                .stroke(pick == choice.dest ? Theme.cyan : Theme.line, lineWidth: pick == choice.dest ? 1.5 : 1))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                        .disabled(choice.block != nil)
                        .accessibilityAddTraits(pick == choice.dest ? .isSelected : [])
                    }
                    Text("A move never moves money. A listing stays up when the item moves.")
                        .font(.caption).foregroundStyle(Theme.muted)
                    if let result {
                        Text(result).font(.subheadline).foregroundStyle(Theme.cyan)
                    }
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) {
                let target = choices.first { $0.dest == pick && $0.block == nil }
                Button {
                    guard let target else { return }
                    let line = store.moveItems(movable, to: target.dest)
                    Haptics.tap(.medium)
                    result = line
                    dismiss()
                } label: {
                    Text(target.map { "Move to \($0.dest == .home ? "home" : "the \($0.dest.title.lowercased())")" } ?? "Pick a place above")
                        .frame(maxWidth: .infinity)
                }
                .primaryButton()
                .controlSize(.large)
                .disabled(target == nil)
                // A disabled primary button keeps its shape, so the sheet always shows its one action.
                .opacity(target == nil ? 0.55 : 1)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Theme.background)
            }
            .navigationTitle(count == 1 ? "Move 1 item" : "Move \(count) items")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
        .walkerMarker("sheet:move")
        .onAppear {
            // One open choice: pick it, so one tap on the button moves.
            let open = store.moveChoices(store.movableIDs(chosen)).filter { $0.block == nil }
            if pick == nil, open.count == 1 { pick = open[0].dest }
        }
    }
}

extension MoveSheet {
    /// "From: Home", or nil for a selection from many places.
    fileprivate func fromText(_ ids: Set<UUID>) -> String? {
        let words = Set(ids.compactMap { id -> String? in
            if let c = store.card(id) { return store.placement(of: c).word }
            return store.sealedItem(id).map { store.placement(of: $0).word }
        })
        return words.count == 1 ? "From: \(words.first!)" : nil
    }
}

/// The Where it is box of a detail screen: the owner, the activity, the price change, the Move button, and the trail.
struct WhereBox: View {
    @Environment(GameStore.self) private var store
    let id: UUID
    /// The copies in the stack, this one first. Move starts on this one.
    let stack: [UUID]
    @State private var move: MoveRequest?
    @State private var split: CaseSplitRequest?

    var body: some View {
        let card = store.card(id)
        let item = store.sealedItem(id)
        let at: ItemPlacement? = card.map { store.placement(of: $0) } ?? item.map { store.placement(of: $0) }
        let aside = card?.inCollection ?? item?.pc ?? false
        if let at {
            DetailBox(title: "Where it is") {
                VStack(alignment: .leading, spacing: 8) {
                    Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 6) {
                        GridRow {
                            Text("Owner").foregroundStyle(Theme.muted)
                            Text(at.owner == .store ? "Store stock (business account)" : "Yours")
                        }
                        GridRow {
                            Text("Activity").foregroundStyle(Theme.muted)
                            Text(at.activity.map { $0.capitalized } ?? "None")
                        }
                        if let change = card.flatMap({ store.priceChange(of: $0) }) ?? item.flatMap({ store.priceChange(of: $0) }), abs(change.change) >= 0.005 {
                            GridRow {
                                Text("Price").foregroundStyle(Theme.muted)
                                Text("Since day \(change.startDay + 1) · \(money(change.start)) → \(money(change.now)) \(Text(PriceChange.text(change.change, share: change.share)).foregroundStyle(PriceChange.color(change.change)))")
                            }
                        }
                    }
                    .font(.subheadline)
                    if let item, store.canSplitCase(item) {
                        Button { split = CaseSplitRequest(id: id) } label: { Text("Open the case").frame(maxWidth: .infinity) }
                            .primaryButton()
                    } else if let item, item.isCase, store.hasBackRoom, at.area != .backRoom {
                        Text("Move the case to the back room to open it there.").font(.caption).foregroundStyle(Theme.muted)
                    }
                    if store.moveSource(id) != nil {
                        Button {
                            move = MoveRequest(ids: [id] + stack.filter { $0 != id && store.moveSource($0) != nil }, startCount: 1)
                        } label: { Text("Move").frame(maxWidth: .infinity) }
                        .primaryButton()
                    } else if let lock = at.lock {
                        Text(lock).font(.caption).foregroundStyle(Theme.muted)
                    } else if aside {
                        Text("A collection item stays home. Take it out of the collection to move it.").font(.caption).foregroundStyle(Theme.muted)
                    }
                    let trail = (card?.trail ?? item?.trail) ?? []
                    if !trail.isEmpty {
                        Text("TRAIL").font(.caption2.weight(.semibold)).tracking(1.2).foregroundStyle(Theme.muted).padding(.top, 4)
                        ForEach(Array(trail.reversed().enumerated()), id: \.offset) { _, line in
                            Text(line).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                    }
                }
            }
            .sheet(item: $move) { MoveSheet(request: $0) }
            .sheet(item: $split) { CaseSplitSheet(caseID: $0.id) }
        }
    }
}
