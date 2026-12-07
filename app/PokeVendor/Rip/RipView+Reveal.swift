import SwiftUI

extension RipView {
    /// The cards the table draws: the top of the pile and the front of the stack, plus the back card for the
    /// pack trick. The other cards sit under them and do not show (a Hits only stack can hold hundreds).
    var visibleCards: [RipCard] {
        let n = RipModel.window
        guard model.allCards.count > n * 2 else { return model.allCards }
        var cards = Array(model.pile.suffix(n)) + Array(model.stack.prefix(n))
        if let last = model.stack.last, model.stack.count > n { cards.append(last) }
        return cards
    }

    /// About half of a card's flip. A face shows only after it turns past edge-on.
    static let revealDelay = 260

    /// Changes whenever a card might turn face up.
    var revealKey: String {
        "\(model.focusCard?.id.uuidString ?? "")|\(model.pile.last?.id.uuidString ?? "")|\(model.stack.first?.id.uuidString ?? "")|\(model.faceUp)|\(model.showcaseID?.uuidString ?? "")"
    }

    func settleReveal() {
        // No card shows before the pack is open, also when the Hits only tear builds the stack early.
        let open = model.phase == .open || model.phase == .done
        infoCard = open ? model.focusCard : nil
        // The best hit on the pile. One new card checks only that card; any other change checks the whole pile.
        if model.pile.isEmpty {
            pileBest = .none
        } else if let last = model.pile.last, pileTop.map({ top in model.pile.dropLast().last?.id == top.id }) == true {
            pileBest = max(pileBest, last.hitTier)
        } else if model.pile.last?.id != pileTop?.id {
            pileBest = model.pile.lazy.map(\.hitTier).max() ?? .none
        }
        pileTop = model.pile.last
        settledTopID = open ? model.stack.first.flatMap { model.isShownFaceUp($0) ? $0.id : nil } : nil
    }

    /// The size of the cards inside the pack: 90% of the width of the wrapper that shows, never more than full size.
    func packCardScale(_ layout: TableLayout) -> CGFloat {
        let shown = min(layout.packW, layout.packH * (packPhotoAspect ?? TableLayout.packAspect))
        return min(1, shown * 0.9 / layout.cardW)
    }

    func inStack(_ card: RipCard) -> Bool {
        model.stack.contains { $0.id == card.id }
    }

    /// The top card, when it shows face up and is a medium or big hit.
    var glowCard: RipCard? {
        guard model.phase == .open || model.phase == .done, model.tuckingID == nil, !flipping,
              let front = model.stack.first, front.id == settledTopID, model.isShownFaceUp(front),
              front.hitTier >= .medium else { return nil }
        return front
    }

    func placement(for card: RipCard, layout: TableLayout) -> Placement {
        if model.palmedIDs.contains(card.id) {
            // A palmed hit slides down out of the frame.
            let p = unpalmedPlacement(for: card, layout: layout)
            return Placement(point: CGPoint(x: p.point.x, y: p.point.y + 400), scale: p.scale, rotation: p.rotation, z: p.z, faceUp: p.faceUp)
        }
        return unpalmedPlacement(for: card, layout: layout)
    }

    private func unpalmedPlacement(for card: RipCard, layout: TableLayout) -> Placement {
        if let j = model.pile.firstIndex(where: { $0.id == card.id }) {
            return Placement(point: layout.pileCenter, scale: layout.pileScale, rotation: card.tilt,
                             z: 100 + Double(j), faceUp: true)
        }
        let i = model.stack.firstIndex(where: { $0.id == card.id }) ?? 0
        let center = layout.stackCenter
        if model.phase == .opening && !cardsOut {
            // Inside the pack, the cards are a little narrower than the wrapper, and they sit under the tear line.
            let scale = packCardScale(layout)
            let y = layout.packCenter.y + layout.packH * 0.06
            if cardsFan {
                // A fan about a point under the cards. The front card is on the right, on top.
                let n = min(model.stack.count, RipModel.window)
                let k = Double(min(i, n - 1))
                let angle = (Double(n - 1) / 2 - k) * min(3.5, 28 / Double(max(n - 1, 1)))
                let radius = layout.cardH * scale * 0.9
                let pivot = CGPoint(x: layout.packCenter.x, y: y + radius)
                let r = angle * .pi / 180
                return Placement(point: CGPoint(x: pivot.x + radius * sin(r), y: pivot.y - radius * cos(r)), scale: scale,
                                 rotation: angle, z: 50 - Double(i), faceUp: model.faceUp)
            }
            return Placement(point: CGPoint(x: layout.packCenter.x, y: y), scale: scale, rotation: 0,
                             z: 50 - Double(i), faceUp: model.faceUp)
        }
        if card.id == model.tuckingID {
            // From the back, the card slides out behind the stack. From the top, it slides out over it.
            return Placement(point: CGPoint(x: center.x - layout.cardW * 0.8, y: center.y + 16), scale: 0.96,
                             rotation: -9, z: model.tuckFromBack ? -10 : 200, faceUp: model.faceUp)
        }
        let depth = CGFloat(min(i, 10))
        let lifted = card.id == liftID
        return Placement(point: CGPoint(x: center.x + depth * 0.5, y: center.y - depth * 1.3 - (lifted ? 14 : 0)),
                         scale: card.id == popID ? 1.08 : lifted ? 1.04 : 1,
                         rotation: 0, z: 50 - Double(i), faceUp: model.isShownFaceUp(card))
    }

    /// A tap sends the front card to the pile. A hold shows the peek until the finger lifts.
    var stackGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if !pressing {
                    pressing = true
                    peekTask = Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(350))
                        guard !Task.isCancelled else { return }
                        Haptics.tap(.medium)
                        // A hit that shows face up lifts up close. Any other card shows the peek.
                        if let hit = glowCard {
                            inspectDrag = .zero
                            withAnimation(.easeOut(duration: 0.2)) { inspecting = hit }
                        } else {
                            withAnimation(.easeOut(duration: 0.2)) { peeking = true }
                        }
                    }
                }
                if inspecting != nil {
                    inspectDrag = value.translation
                } else if !peeking && hypot(value.translation.width, value.translation.height) > 14 {
                    peekTask?.cancel()
                }
            }
            .onEnded { value in
                peekTask?.cancel()
                pressing = false
                let distance = hypot(value.translation.width, value.translation.height)
                if inspecting != nil {
                    withAnimation(.easeIn(duration: 0.2)) { inspecting = nil }
                } else if peeking {
                    withAnimation(.easeIn(duration: 0.18)) { peeking = false }
                } else if model.mode != .normal, !model.paused {
                    // A tap pauses Fast and Sift (docs/18, Picking the mode).
                    autoTask?.cancel()
                    model.paused = true
                    Haptics.tap()
                } else if distance < 14 || value.translation.height < -50 {
                    sendFront()
                }
            }
    }

    func sendFront() {
        guard model.phase == .open, model.tuckingID == nil, liftID == nil, let card = model.stack.first else { return }
        if dimOn { withAnimation(.easeOut(duration: 0.3)) { dimOn = false } }
        let slow = model.mode == .normal && !Anim.reduced
        // A face-down medium or big hit flips in place first, so the player sees it at full size.
        if !model.faceUp, card.hitTier >= .medium, model.showcaseID != card.id {
            guard slow else {
                withAnimation(.spring(response: 0.55, dampingFraction: 0.7)) { model.showcaseFront() }
                return
            }
            // The slow reveal: the card lifts, the table dims, the haptics build, then the card turns over slowly.
            suspense(on: card) {
                revealExtra = 160
                withAnimation(.easeInOut(duration: 0.8)) { model.showcaseFront() }
            }
            return
        }
        // Face up, the card under the front card shows as the front card slides away. A hit under it slides out slowly.
        if model.faceUp, slow, let next = model.stack.dropFirst().first, next.hitTier >= .medium {
            suspense(on: card) {
                revealExtra = 220
                Haptics.tap()
                withAnimation(.spring(response: 0.8, dampingFraction: 0.86)) { model.sendFrontToPile() }
            }
            return
        }
        revealExtra = 0
        Haptics.tap()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.84)) { model.sendFrontToPile() }
    }

    /// The build-up before a medium or big hit: the front card lifts, the table dims, and a rumble grows.
    /// Then `then` shows the hit.
    private func suspense(on card: RipCard, then: @escaping @MainActor () -> Void) {
        let big = (model.faceUp ? model.stack.dropFirst().first : card)?.hitTier == .big
        let wait = big ? 0.55 : 0.35
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { liftID = card.id }
        withAnimation(.easeIn(duration: wait)) { dimOn = true }
        Haptics.crescendo(duration: wait, top: false)
        Task {
            try? await Task.sleep(for: .seconds(wait))
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { liftID = nil }
            then()
        }
    }

    func celebrate(_ card: RipCard) {
        let next = HitBurst(card: card)
        burst = next
        revealExtra = 0
        Haptics.celebrate(card.hitTier)
        // The table dims behind a hit that shows on the stack.
        if card.hitTier >= .medium, model.mode == .normal, model.stack.first?.id == card.id {
            withAnimation(.easeOut(duration: 0.3)) { dimOn = true }
        }
        if card.hitTier == .big, model.stack.first?.id == card.id, !Anim.reduced {
            wobbleID = card.id
            wobbleCount += 1
        }
        if card.hitTier >= .medium, model.stack.first?.id == card.id {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) { popID = card.id }
            Task {
                try? await Task.sleep(for: .milliseconds(260))
                withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { popID = nil }
            }
        }
        Task {
            try? await Task.sleep(for: .seconds(card.hitTier == .big ? 3.0 : 2.2))
            if burst?.id == next.id {
                withAnimation(.easeOut(duration: 0.4)) { burst = nil }
                withAnimation(.easeOut(duration: 0.6)) { dimOn = false }
            }
        }
    }

    /// The set's pack trick: it moves its number of cards one by one, then the stack turns face up.
    func moveToBack() {
        let moves = model.trickCount
        guard model.beginTrick() else { return }
        Task {
            for _ in 0..<moves {
                Haptics.tap()
                withAnimation(.easeOut(duration: 0.14)) { model.startTuck() }
                try? await Task.sleep(for: .milliseconds(150))
                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { model.finishTuck() }
                try? await Task.sleep(for: .milliseconds(260))
            }
            if !model.faceUp {
                try? await Task.sleep(for: .milliseconds(380))
                flipStack(force: true)
            }
        }
    }

    /// Turns the whole stack over. The order reverses while the stack is edge-on, so no card jumps.
    /// After the pack trick, the stack stays face up for the rest of the pack.
    func flipStack(force: Bool = false) {
        guard !flipping, model.tuckingID == nil, force || !model.trickDone else { return }
        guard model.phase == .open || model.phase == .done else {
            model.setFaceUp(!model.faceUp)
            return
        }
        flipping = true
        Haptics.tap()
        withAnimation(.easeIn(duration: 0.16)) { stackTurn = 90 }
        Task {
            try? await Task.sleep(for: .milliseconds(160))
            var still = Transaction()
            still.disablesAnimations = true
            withTransaction(still) { model.setFaceUp(!model.faceUp) }
            withAnimation(.easeOut(duration: 0.2)) { stackTurn = 0 }
            try? await Task.sleep(for: .milliseconds(200))
            flipping = false
        }
    }
}
