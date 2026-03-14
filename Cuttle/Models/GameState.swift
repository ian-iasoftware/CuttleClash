// GameState.swift
// CuttleClash — Complete Cuttle game state and rules engine

import Foundation

// MARK: - Player Index
enum PlayerIndex: Int, Codable, Sendable, CaseIterable {
    case player1 = 0
    case player2 = 1

    var opponent: PlayerIndex {
        self == .player1 ? .player2 : .player1
    }

    var displayName: String {
        self == .player1 ? "Player 1" : "Player 2"
    }
}

// MARK: - Player State
struct PlayerState: Codable, Sendable, Equatable {
    var hand: [Card]
    var pointCards: [Card]              // Point cards in layout
    var permanents: [Card]              // 8, Q, K permanents
    var jacks: [JackAttachment]         // Jacks on point cards
    var revealHand: Bool = false        // True if opponent's 8 forces hand reveal

    /// Point cards including those gained via Jacks
    var effectivePointCards: [Card] {
        pointCards
    }

    var kingCount: Int {
        permanents.filter { $0.rank == .king }.count
    }

    var queenCount: Int {
        permanents.filter { $0.rank == .queen }.count
    }

    var hasQueen: Bool { queenCount > 0 }

    var eightCount: Int {
        permanents.filter { $0.rank == .eight }.count
    }

    var pointsNeededToWin: Int {
        switch kingCount {
        case 0: return 21
        case 1: return 14
        case 2: return 10
        case 3: return 7
        default: return 5  // 4 kings
        }
    }

    var totalPoints: Int {
        pointCards.reduce(0) { $0 + $1.pointValue }
    }

    var hasWon: Bool {
        totalPoints >= pointsNeededToWin
    }

    /// Whether this player's cards are protected from single-target effects (2, 9, J)
    var isProtectedFromSingleTarget: Bool {
        hasQueen
    }
}

// MARK: - Jack Attachment
struct JackAttachment: Codable, Sendable, Equatable, Identifiable {
    let id: UUID
    let jackCard: Card
    let attachedToCardID: UUID
    let originalOwner: PlayerIndex  // Who owned the point card before this jack

    init(jackCard: Card, attachedToCardID: UUID, originalOwner: PlayerIndex) {
        self.id = UUID()
        self.jackCard = jackCard
        self.attachedToCardID = attachedToCardID
        self.originalOwner = originalOwner
    }
}

// MARK: - Game Action
enum GameAction: Codable, Sendable, Equatable {
    case drawCard
    case pass
    case playPointCard(card: Card)
    case scuttle(attacker: Card, target: Card)
    case oneOff(card: Card, target: OneOffTarget?)
    case playPermanent(card: Card, target: PermanentTarget?)
    case counterWithTwo(card: Card)  // Block opponent's one-off
    case resolveSevenDraw(action: SevenAction)
}

enum OneOffTarget: Codable, Sendable, Equatable {
    case permanent(Card)           // For 2: target a permanent
    case scrapPileCard(Card)       // For 3: pick from scrap
    case none                       // For 1, 4, 5, 6
}

enum PermanentTarget: Codable, Sendable, Equatable {
    case pointCard(Card, owner: PlayerIndex)  // For Jack
    case none
}

enum SevenAction: Codable, Sendable, Equatable {
    case playAsPoint(card: Card)
    case scuttle(card: Card, target: Card)
    case oneOff(card: Card, target: OneOffTarget?)
    case playPermanent(card: Card, target: PermanentTarget?)
    case discard(card: Card)  // If cannot be played
}

// MARK: - Game Phase
enum GamePhase: Codable, Sendable, Equatable {
    case waitingForAction
    case waitingForCounter(oneOff: Card, by: PlayerIndex)
    case waitingForSevenPlay(drawnCard: Card)
    case waitingForFourDiscard(count: Int)  // opponent must discard
    case gameOver(winner: PlayerIndex?)
}

// MARK: - Game Event (for animations)
enum GameEvent: Sendable, Equatable {
    case cardDrawn(player: PlayerIndex)
    case pointCardPlayed(card: Card, player: PlayerIndex)
    case scuttlePerformed(attacker: Card, target: Card)
    case oneOffPlayed(card: Card, effect: Rank)
    case permanentPlayed(card: Card, player: PlayerIndex)
    case jackTransfer(jack: Card, pointCard: Card, to: PlayerIndex)
    case counterPlayed(card: Card)
    case cardsToScrap(cards: [Card])
    case gameWon(player: PlayerIndex)
    case gameDraw
}

// MARK: - Game State
struct GameState: Codable, Sendable, Equatable {
    var drawPile: Deck
    var scrapPile: [Card]
    var players: [PlayerState]
    var currentPlayer: PlayerIndex
    var phase: GamePhase
    var consecutivePasses: Int
    var turnNumber: Int
    var lastEvent: String?

    // MARK: Initialization
    static func newGame() -> GameState {
        var deck = Deck.standard()
        deck.shuffle()

        // Dealer (player1) gets 6, opponent (player2) gets 5
        // Player2 goes first
        let p1Hand = deck.drawMultiple(6)
        let p2Hand = deck.drawMultiple(5)

        return GameState(
            drawPile: deck,
            scrapPile: [],
            players: [
                PlayerState(hand: p1Hand, pointCards: [], permanents: [], jacks: []),
                PlayerState(hand: p2Hand, pointCards: [], permanents: [], jacks: [])
            ],
            currentPlayer: .player2,  // Non-dealer goes first
            phase: .waitingForAction,
            consecutivePasses: 0,
            turnNumber: 1,
            lastEvent: nil
        )
    }

    // MARK: - Convenience Accessors
    var activePlayer: PlayerState {
        players[currentPlayer.rawValue]
    }

    var inactivePlayer: PlayerState {
        players[currentPlayer.opponent.rawValue]
    }

    mutating func modifyActivePlayer(_ transform: (inout PlayerState) -> Void) {
        transform(&players[currentPlayer.rawValue])
    }

    mutating func modifyInactivePlayer(_ transform: (inout PlayerState) -> Void) {
        transform(&players[currentPlayer.opponent.rawValue])
    }

    mutating func modifyPlayer(_ index: PlayerIndex, _ transform: (inout PlayerState) -> Void) {
        transform(&players[index.rawValue])
    }

    // MARK: - Validation
    func canDraw() -> Bool {
        !drawPile.isEmpty
    }

    func canPass() -> Bool {
        drawPile.isEmpty
    }

    func canPlayAsPoint(_ card: Card) -> Bool {
        card.rank.canBePointCard && activePlayer.hand.contains(card)
    }

    func canScuttle(_ attacker: Card, target: Card) -> Bool {
        guard attacker.rank.canBePointCard else { return false }
        guard activePlayer.hand.contains(attacker) else { return false }
        guard inactivePlayer.pointCards.contains(target) else { return false }
        return attacker.canScuttle(target)
    }

    func scuttleTargets(for card: Card) -> [Card] {
        guard card.rank.canBePointCard else { return [] }
        return inactivePlayer.pointCards.filter { card.canScuttle($0) }
    }

    func canPlayOneOff(_ card: Card) -> Bool {
        guard card.rank.canBeOneOff else { return false }
        guard activePlayer.hand.contains(card) else { return false }

        switch card.rank {
        case .ace:
            // Can always play (even if no point cards - it just does nothing)
            return true
        case .two:
            // Need a permanent to target, OR can be used as counter (handled separately)
            return allPermanentsOnTable().count > 0
        case .three:
            return !scrapPile.isEmpty
        case .four:
            return inactivePlayer.hand.count > 0
        case .five:
            return !drawPile.isEmpty
        case .six:
            return allPermanentsOnTable().count > 0
        case .seven:
            return !drawPile.isEmpty
        case .nine:
            return allPermanentsOnTable().count > 0
        default:
            return false
        }
    }

    func canPlayPermanent(_ card: Card) -> Bool {
        guard card.rank.canBePermanent else { return false }
        guard activePlayer.hand.contains(card) else { return false }

        switch card.rank {
        case .jack:
            // Need an opponent's point card to target (or own, but usually opponent)
            return !inactivePlayer.pointCards.isEmpty || !activePlayer.pointCards.isEmpty
        case .eight, .queen, .king:
            return true
        default:
            return false
        }
    }

    // MARK: - Helpers
    func allPermanentsOnTable() -> [(card: Card, owner: PlayerIndex)] {
        var result: [(card: Card, owner: PlayerIndex)] = []
        for pi in PlayerIndex.allCases {
            for card in players[pi.rawValue].permanents {
                result.append((card, pi))
            }
        }
        return result
    }

    func targetablePermanents(by attacker: PlayerIndex) -> [(card: Card, owner: PlayerIndex)] {
        let opponent = attacker.opponent
        let opponentState = players[opponent.rawValue]

        var targets: [(card: Card, owner: PlayerIndex)] = []

        // Can always target opponent's queens (queens don't protect themselves)
        let opponentQueens = opponentState.permanents.filter { $0.rank == .queen }
        targets.append(contentsOf: opponentQueens.map { ($0, opponent) })

        // If opponent has no queen, can target their other permanents
        if !opponentState.hasQueen {
            let otherPermanents = opponentState.permanents.filter { $0.rank != .queen }
            targets.append(contentsOf: otherPermanents.map { ($0, opponent) })

            // Can also target jacks on opponent's point cards
        }

        // Can target own permanents too (2 as one-off can target any permanent)
        let ownState = players[attacker.rawValue]
        targets.append(contentsOf: ownState.permanents.map { ($0, attacker) })

        return targets
    }

    func jackTargets(for player: PlayerIndex) -> [(card: Card, owner: PlayerIndex)] {
        let opponent = player.opponent
        let opponentState = players[opponent.rawValue]

        // If opponent has queen, can't target their point cards with jack
        if opponentState.hasQueen {
            // Can only target own point cards (forced by 7)
            return players[player.rawValue].pointCards.map { ($0, player) }
        }

        var targets: [(card: Card, owner: PlayerIndex)] = []
        targets.append(contentsOf: opponentState.pointCards.map { ($0, opponent) })
        targets.append(contentsOf: players[player.rawValue].pointCards.map { ($0, player) })
        return targets
    }

    func nineTargets(for player: PlayerIndex) -> [(card: Card, owner: PlayerIndex)] {
        let opponent = player.opponent
        let opponentState = players[opponent.rawValue]

        var targets: [(card: Card, owner: PlayerIndex)] = []

        // Queens don't protect themselves from 9
        let opponentQueens = opponentState.permanents.filter { $0.rank == .queen }
        targets.append(contentsOf: opponentQueens.map { ($0, opponent) })

        // If no queen, can target other opponent permanents
        if !opponentState.hasQueen {
            let others = opponentState.permanents.filter { $0.rank != .queen }
            targets.append(contentsOf: others.map { ($0, opponent) })
        }

        // Can target own permanents
        targets.append(contentsOf: players[player.rawValue].permanents.map { ($0, player) })

        return targets
    }

    // MARK: - Apply Actions
    @discardableResult
    mutating func apply(_ action: GameAction) -> [GameEvent] {
        var events: [GameEvent] = []
        consecutivePasses = (action == .pass) ? consecutivePasses + 1 : 0

        switch action {
        case .drawCard:
            if let card = drawPile.draw() {
                modifyActivePlayer { $0.hand.append(card) }
                events.append(.cardDrawn(player: currentPlayer))
            }
            endTurn()

        case .pass:
            if consecutivePasses >= 3 {
                phase = .gameOver(winner: nil)
                events.append(.gameDraw)
            } else {
                endTurn()
            }

        case .playPointCard(let card):
            modifyActivePlayer { state in
                state.hand.removeAll { $0.id == card.id }
                state.pointCards.append(card)
            }
            events.append(.pointCardPlayed(card: card, player: currentPlayer))
            if checkWin() {
                events.append(.gameWon(player: currentPlayer))
            } else {
                endTurn()
            }

        case .scuttle(let attacker, let target):
            modifyActivePlayer { $0.hand.removeAll { $0.id == attacker.id } }
            // Remove target and any jacks on it
            let removedJacks = removePointCardAndJacks(target, from: currentPlayer.opponent)
            scrapPile.append(attacker)
            scrapPile.append(target)
            scrapPile.append(contentsOf: removedJacks)
            events.append(.scuttlePerformed(attacker: attacker, target: target))
            endTurn()

        case .oneOff(let card, let target):
            // Remove from hand, enter counter phase
            modifyActivePlayer { $0.hand.removeAll { $0.id == card.id } }

            // Check if opponent can counter with a 2
            let opponent = currentPlayer.opponent
            let opponentState = players[opponent.rawValue]

            // Queens protect against opponent's 2 countering
            // Actually: if YOU play a one-off, and opponent tries to counter with 2,
            // YOUR queen blocks their counter. Per FAQ Q6.
            let canBeCountered = opponentState.hand.contains { $0.rank == .two }
                && !activePlayer.hasQueen  // Your queen protects your one-offs from countering

            if canBeCountered {
                phase = .waitingForCounter(oneOff: card, by: currentPlayer)
                events.append(.oneOffPlayed(card: card, effect: card.rank))
            } else {
                resolveOneOff(card, target: target, by: currentPlayer, events: &events)
                if case .gameOver = phase { } else { endTurn() }
            }

        case .playPermanent(let card, let target):
            modifyActivePlayer { $0.hand.removeAll { $0.id == card.id } }
            applyPermanent(card, target: target, player: currentPlayer, events: &events)
            if checkWin() {
                events.append(.gameWon(player: currentPlayer))
            } else {
                endTurn()
            }

        case .counterWithTwo(let twoCard):
            // Current player (the opponent of the one-off caster) plays a 2 to counter
            guard case .waitingForCounter(let oneOff, let caster) = phase else { break }
            let counterPlayer = caster.opponent
            modifyPlayer(counterPlayer) { $0.hand.removeAll { $0.id == twoCard.id } }
            scrapPile.append(twoCard)
            scrapPile.append(oneOff)
            events.append(.counterPlayed(card: twoCard))
            phase = .waitingForAction
            // The caster's turn is over (their one-off was blocked)
            endTurn()

        case .resolveSevenDraw(let sevenAction):
            guard case .waitingForSevenPlay(let drawnCard) = phase else { break }
            applySevenAction(sevenAction, drawnCard: drawnCard, events: &events)
            if checkWin() {
                events.append(.gameWon(player: currentPlayer))
            } else if case .gameOver = phase {
                // already handled
            } else {
                endTurn()
            }
        }

        return events
    }

    // MARK: - Resolve One-Off
    private mutating func resolveOneOff(_ card: Card, target: OneOffTarget?, by player: PlayerIndex, events: inout [GameEvent]) {
        scrapPile.append(card)

        switch card.rank {
        case .ace:
            // Scrap ALL point cards on table (both players)
            var scrapped: [Card] = []
            for pi in PlayerIndex.allCases {
                let points = players[pi.rawValue].pointCards
                scrapped.append(contentsOf: points)
                // Also remove jacks on those point cards
                for pc in points {
                    let jacks = players[pi.rawValue].jacks.filter { $0.attachedToCardID == pc.id }
                    scrapped.append(contentsOf: jacks.map { $0.jackCard })
                }
                players[pi.rawValue].pointCards.removeAll()
                players[pi.rawValue].jacks.removeAll()
            }
            scrapPile.append(contentsOf: scrapped)
            events.append(.cardsToScrap(cards: scrapped))

        case .two:
            // Scrap target permanent
            if case .permanent(let targetCard) = target {
                removePermanent(targetCard, events: &events)
            }

        case .three:
            // Take card from scrap pile
            if case .scrapPileCard(let targetCard) = target {
                if let idx = scrapPile.firstIndex(where: { $0.id == targetCard.id }) {
                    let retrieved = scrapPile.remove(at: idx)
                    modifyPlayer(player) { $0.hand.append(retrieved) }
                }
            }

        case .four:
            // Opponent discards 2 cards (we enter a sub-phase for this in a real impl)
            // For simplicity, AI will choose; for humans, we'd need UI
            phase = .waitingForFourDiscard(count: min(2, players[player.opponent.rawValue].hand.count))
            return  // Don't end turn yet

        case .five:
            // Draw 2 cards
            let drawn = drawPile.drawMultiple(2)
            modifyPlayer(player) { $0.hand.append(contentsOf: drawn) }

        case .six:
            // Scrap ALL permanents on table (both players)
            var scrapped: [Card] = []
            for pi in PlayerIndex.allCases {
                scrapped.append(contentsOf: players[pi.rawValue].permanents)
                // Also scrap jacks
                scrapped.append(contentsOf: players[pi.rawValue].jacks.map { $0.jackCard })
                players[pi.rawValue].permanents.removeAll()
                players[pi.rawValue].jacks.removeAll()
            }
            // Update 8-reveal
            for pi in PlayerIndex.allCases {
                players[pi.rawValue].revealHand = false
            }
            scrapPile.append(contentsOf: scrapped)
            events.append(.cardsToScrap(cards: scrapped))

        case .seven:
            // Draw a card and must play it immediately
            if let drawnCard = drawPile.draw() {
                phase = .waitingForSevenPlay(drawnCard: drawnCard)
                return  // Don't end turn yet
            }

        case .nine:
            // Return permanent to its controller's hand
            if case .permanent(let targetCard) = target {
                returnPermanentToHand(targetCard, events: &events)
            }

        default:
            break
        }
    }

    // MARK: - Apply Permanent
    private mutating func applyPermanent(_ card: Card, target: PermanentTarget?, player: PlayerIndex, events: inout [GameEvent]) {
        switch card.rank {
        case .eight:
            // Glasses effect - opponent reveals hand
            modifyPlayer(player) { $0.permanents.append(card) }
            modifyPlayer(player.opponent) { $0.revealHand = true }
            events.append(.permanentPlayed(card: card, player: player))

        case .jack:
            // Transfer a point card
            if case .pointCard(let targetCard, let owner) = target {
                let targetPlayer = owner
                let newOwner = targetPlayer.opponent

                // Move point card
                modifyPlayer(targetPlayer) { $0.pointCards.removeAll { $0.id == targetCard.id } }
                modifyPlayer(newOwner) { $0.pointCards.append(targetCard) }

                // Move associated jacks too
                let associatedJacks = players[targetPlayer.rawValue].jacks.filter { $0.attachedToCardID == targetCard.id }
                modifyPlayer(targetPlayer) { $0.jacks.removeAll { $0.attachedToCardID == targetCard.id } }
                modifyPlayer(newOwner) { state in
                    state.jacks.append(contentsOf: associatedJacks)
                    state.jacks.append(JackAttachment(
                        jackCard: card,
                        attachedToCardID: targetCard.id,
                        originalOwner: targetPlayer
                    ))
                }

                events.append(.jackTransfer(jack: card, pointCard: targetCard, to: newOwner))
            }

        case .queen:
            modifyPlayer(player) { $0.permanents.append(card) }
            events.append(.permanentPlayed(card: card, player: player))

        case .king:
            modifyPlayer(player) { $0.permanents.append(card) }
            events.append(.permanentPlayed(card: card, player: player))

        default:
            break
        }
    }

    // MARK: - Seven Sub-Action
    private mutating func applySevenAction(_ action: SevenAction, drawnCard: Card, events: inout [GameEvent]) {
        phase = .waitingForAction

        switch action {
        case .playAsPoint(let card):
            modifyActivePlayer { $0.pointCards.append(card) }
            events.append(.pointCardPlayed(card: card, player: currentPlayer))

        case .scuttle(let card, let target):
            let removedJacks = removePointCardAndJacks(target, from: currentPlayer.opponent)
            scrapPile.append(card)
            scrapPile.append(target)
            scrapPile.append(contentsOf: removedJacks)
            events.append(.scuttlePerformed(attacker: card, target: target))

        case .oneOff(let card, let target):
            resolveOneOff(card, target: target, by: currentPlayer, events: &events)
            return

        case .playPermanent(let card, let target):
            applyPermanent(card, target: target, player: currentPlayer, events: &events)

        case .discard(let card):
            scrapPile.append(card)
        }
    }

    // MARK: - Helper Mutations
    private mutating func removePointCardAndJacks(_ card: Card, from owner: PlayerIndex) -> [Card] {
        modifyPlayer(owner) { $0.pointCards.removeAll { $0.id == card.id } }
        let jacks = players[owner.rawValue].jacks.filter { $0.attachedToCardID == card.id }
        modifyPlayer(owner) { $0.jacks.removeAll { $0.attachedToCardID == card.id } }
        return jacks.map { $0.jackCard }
    }

    private mutating func removePermanent(_ card: Card, events: inout [GameEvent]) {
        for pi in PlayerIndex.allCases {
            if let idx = players[pi.rawValue].permanents.firstIndex(where: { $0.id == card.id }) {
                let removed = players[pi.rawValue].permanents.remove(at: idx)
                scrapPile.append(removed)

                // If it was an 8, opponent no longer reveals
                if removed.rank == .eight {
                    players[pi.opponent.rawValue].revealHand = false
                    // Check if another 8 exists
                    if players[pi.rawValue].permanents.contains(where: { $0.rank == .eight }) {
                        players[pi.opponent.rawValue].revealHand = true
                    }
                }

                // If it was a jack (shouldn't happen via 2 normally, but via 9 return)
                events.append(.cardsToScrap(cards: [removed]))
                return
            }
        }
    }

    private mutating func returnPermanentToHand(_ card: Card, events: inout [GameEvent]) {
        for pi in PlayerIndex.allCases {
            // Check if it's a regular permanent
            if let idx = players[pi.rawValue].permanents.firstIndex(where: { $0.id == card.id }) {
                let removed = players[pi.rawValue].permanents.remove(at: idx)
                modifyPlayer(pi) { $0.hand.append(removed) }

                if removed.rank == .eight {
                    players[pi.opponent.rawValue].revealHand = false
                    if players[pi.rawValue].permanents.contains(where: { $0.rank == .eight }) {
                        players[pi.opponent.rawValue].revealHand = true
                    }
                }
                return
            }

            // Check if it's a jack
            if let jackIdx = players[pi.rawValue].jacks.firstIndex(where: { $0.jackCard.id == card.id }) {
                let jack = players[pi.rawValue].jacks.remove(at: jackIdx)
                // Return jack to controller's hand, and move point card back
                let pointCardID = jack.attachedToCardID
                if let pcIdx = players[pi.rawValue].pointCards.firstIndex(where: { $0.id == pointCardID }) {
                    let pointCard = players[pi.rawValue].pointCards.remove(at: pcIdx)
                    // Point card goes back to original owner
                    modifyPlayer(jack.originalOwner) { $0.pointCards.append(pointCard) }
                }
                modifyPlayer(pi) { $0.hand.append(jack.jackCard) }
                return
            }
        }
    }

    // MARK: - Turn Management
    private mutating func endTurn() {
        currentPlayer = currentPlayer.opponent
        turnNumber += 1
    }

    private mutating func checkWin() -> Bool {
        for pi in PlayerIndex.allCases {
            if players[pi.rawValue].hasWon {
                phase = .gameOver(winner: pi)
                return true
            }
        }
        return false
    }

    // MARK: - Four Discard
    mutating func applyFourDiscard(cards: [Card], by player: PlayerIndex) -> [GameEvent] {
        var events: [GameEvent] = []
        for card in cards {
            modifyPlayer(player) { $0.hand.removeAll { $0.id == card.id } }
            scrapPile.append(card)
        }
        events.append(.cardsToScrap(cards: cards))
        phase = .waitingForAction
        endTurn()
        return events
    }

    // MARK: - Counter Decision
    mutating func declineCounter() -> [GameEvent] {
        guard case .waitingForCounter(let oneOff, let caster) = phase else { return [] }
        phase = .waitingForAction
        var events: [GameEvent] = []
        resolveOneOff(oneOff, target: nil, by: caster, events: &events)
        if case .gameOver = phase { } else { endTurn() }
        return events
    }

    // MARK: - Legal Actions
    func legalActions() -> [GameAction] {
        guard case .waitingForAction = phase else { return specialPhaseActions() }

        var actions: [GameAction] = []
        let hand = activePlayer.hand

        // Draw
        if canDraw() { actions.append(.drawCard) }
        if canPass() { actions.append(.pass) }

        for card in hand {
            // Point card
            if card.rank.canBePointCard {
                actions.append(.playPointCard(card: card))
            }

            // Scuttle
            for target in scuttleTargets(for: card) {
                actions.append(.scuttle(attacker: card, target: target))
            }

            // One-off
            if card.rank.canBeOneOff {
                switch card.rank {
                case .ace:
                    actions.append(.oneOff(card: card, target: .none))
                case .two:
                    for (perm, _) in targetablePermanents(by: currentPlayer) {
                        actions.append(.oneOff(card: card, target: .permanent(perm)))
                    }
                case .three:
                    for scrapCard in scrapPile {
                        actions.append(.oneOff(card: card, target: .scrapPileCard(scrapCard)))
                    }
                case .four:
                    if !inactivePlayer.hand.isEmpty {
                        actions.append(.oneOff(card: card, target: .none))
                    }
                case .five:
                    if !drawPile.isEmpty {
                        actions.append(.oneOff(card: card, target: .none))
                    }
                case .six:
                    if !allPermanentsOnTable().isEmpty {
                        actions.append(.oneOff(card: card, target: .none))
                    }
                case .seven:
                    if !drawPile.isEmpty {
                        actions.append(.oneOff(card: card, target: .none))
                    }
                case .nine:
                    for (perm, _) in nineTargets(for: currentPlayer) {
                        actions.append(.oneOff(card: card, target: .permanent(perm)))
                    }
                default: break
                }
            }

            // Permanent
            if card.rank.canBePermanent {
                switch card.rank {
                case .jack:
                    for (target, owner) in jackTargets(for: currentPlayer) {
                        actions.append(.playPermanent(card: card, target: .pointCard(target, owner: owner)))
                    }
                case .eight, .queen, .king:
                    actions.append(.playPermanent(card: card, target: .none))
                default: break
                }
            }
        }

        return actions
    }

    private func specialPhaseActions() -> [GameAction] {
        switch phase {
        case .waitingForCounter(_, _):
            var actions: [GameAction] = []
            let counterPlayer = currentPlayer.opponent
            for card in players[counterPlayer.rawValue].hand where card.rank == .two {
                actions.append(.counterWithTwo(card: card))
            }
            return actions

        case .waitingForFourDiscard:
            return []  // Handled by UI directly

        case .waitingForSevenPlay(let drawnCard):
            return sevenActions(for: drawnCard)

        default:
            return []
        }
    }

    private func sevenActions(for card: Card) -> [GameAction] {
        var actions: [GameAction] = []

        // Play as point
        if card.rank.canBePointCard {
            actions.append(.resolveSevenDraw(action: .playAsPoint(card: card)))
        }

        // Scuttle
        if card.rank.canBePointCard {
            for target in scuttleTargets(for: card) {
                actions.append(.resolveSevenDraw(action: .scuttle(card: card, target: target)))
            }
        }

        // One-off (simplified - just allow if the rank supports it)
        if card.rank.canBeOneOff {
            actions.append(.resolveSevenDraw(action: .oneOff(card: card, target: .none)))
        }

        // Permanent
        if card.rank.canBePermanent {
            switch card.rank {
            case .jack:
                for (target, owner) in jackTargets(for: currentPlayer) {
                    actions.append(.resolveSevenDraw(action: .playPermanent(card: card, target: .pointCard(target, owner: owner))))
                }
            default:
                actions.append(.resolveSevenDraw(action: .playPermanent(card: card, target: .none)))
            }
        }

        // If no valid play, discard
        if actions.isEmpty {
            actions.append(.resolveSevenDraw(action: .discard(card: card)))
        }

        return actions
    }
}

