// GameViewModel.swift
// CuttleClash — Main game controller

import SwiftUI
import Observation

@Observable
@MainActor
final class GameViewModel {
    // MARK: - State
    var gameState: GameState
    var mode: GameMode
    var localPlayerIndex: PlayerIndex
    var events: [GameEvent] = []
    var selectedCard: Card?
    var targetingMode: TargetingMode = .none
    var showActionSheet = false
    var actionSheetCard: Card?
    var statusMessage = "Your turn"
    var isAIThinking = false
    var showWinScreen = false
    var winner: PlayerIndex?
    var showPassPlayOverlay = false
    var passPlayPlayerName = ""
    var showFourDiscardPicker = false
    var fourDiscardCount = 0
    var showScrapPileBrowser = false
    var scrapPilePickCard: Card?
    var showSevenChoice = false
    var sevenCard: Card?
    var showCounterPrompt = false
    var counterOneOff: Card?
    var showingCounterCardChoice = false
    var animatingCardID: UUID?
    var particleBurstPosition: CGPoint?
    var showRematchButton = false
    var waitingForOpponent = false
    var consecutivePassCount = 0

    // Multiplayer
    var gameCenterManager: GameCenterManager?
    var multipeerManager: MultipeerManager?

    // AI
    private var aiEngine: AIEngine?

    enum TargetingMode: Equatable {
        case none
        case scuttleTarget(attacker: Card)
        case jackTarget(jack: Card)
        case twoTarget(two: Card)
        case nineTarget(nine: Card)
    }

    // MARK: - Init
    init(mode: GameMode) {
        self.mode = mode
        self.gameState = GameState.newGame()
        self.localPlayerIndex = .player2 // Non-dealer goes first

        switch mode {
        case .soloAI:
            localPlayerIndex = .player2
            aiEngine = AIEngine(difficulty: .hard, playerIndex: .player1)
        case .hotSeat:
            localPlayerIndex = .player2
        case .gameCenterOnline:
            gameCenterManager = GameCenterManager.shared
        case .multipeerLocal:
            multipeerManager = MultipeerManager()
        }

        updateStatus()
    }

    // MARK: - Setup Multiplayer Callbacks
    func setupMultiplayerCallbacks() {
        if let gc = gameCenterManager {
            gc.onMessageReceived = { [weak self] message in
                Task { @MainActor in
                    self?.handleMultiplayerMessage(message)
                }
            }
            gc.onPlayerDisconnected = { [weak self] in
                Task { @MainActor in
                    self?.handleOpponentDisconnect()
                }
            }
            gc.onMatchStarted = { [weak self] in
                Task { @MainActor in
                    self?.startOnlineGame()
                }
            }
            localPlayerIndex = gc.determinePlayerIndex()
        }

        if let mp = multipeerManager {
            mp.onMessageReceived = { [weak self] message in
                Task { @MainActor in
                    self?.handleMultiplayerMessage(message)
                }
            }
            mp.onConnected = { [weak self] in
                Task { @MainActor in
                    self?.startLocalMultiplayerGame()
                }
            }
            mp.onDisconnected = { [weak self] in
                Task { @MainActor in
                    self?.handleOpponentDisconnect()
                }
            }
            localPlayerIndex = mp.determinePlayerIndex()
        }
    }

    // MARK: - Game Start
    func startOnlineGame() {
        guard let gc = gameCenterManager else { return }
        localPlayerIndex = gc.determinePlayerIndex()

        if localPlayerIndex == .player1 {
            // We're the "host" — send initial state
            gameState = GameState.newGame()
            gc.send(.gameStart(initialState: gameState, yourIndex: .player2))
        }
        waitingForOpponent = !isLocalPlayerTurn
        updateStatus()
    }

    func startLocalMultiplayerGame() {
        guard let mp = multipeerManager else { return }
        localPlayerIndex = mp.determinePlayerIndex()

        if mp.isHost {
            gameState = GameState.newGame()
            mp.send(.gameStart(initialState: gameState, yourIndex: .player2))
        }
        waitingForOpponent = !isLocalPlayerTurn
        updateStatus()
    }

    // MARK: - Multiplayer Messages
    private func handleMultiplayerMessage(_ message: MultiplayerMessage) {
        switch message {
        case .gameStart(let state, let myIndex):
            gameState = state
            localPlayerIndex = myIndex
            waitingForOpponent = !isLocalPlayerTurn
            updateStatus()

        case .action(let action, _):
            let newEvents = gameState.apply(action)
            processEvents(newEvents)
            waitingForOpponent = false
            updateStatus()

        case .fourDiscard(let cards, let player):
            let newEvents = gameState.applyFourDiscard(cards: cards, by: player)
            processEvents(newEvents)
            updateStatus()

        case .counterDecision(let counter, let card):
            if counter, let card {
                let newEvents = gameState.apply(.counterWithTwo(card: card))
                processEvents(newEvents)
            } else {
                let newEvents = gameState.declineCounter()
                processEvents(newEvents)
            }
            updateStatus()

        case .rematchAccepted(let newState):
            gameState = newState
            showWinScreen = false
            showRematchButton = false
            updateStatus()

        case .rematchRequest:
            showRematchButton = true

        case .playerDisconnected:
            handleOpponentDisconnect()

        case .ping, .pong:
            break
        }
    }

    private func handleOpponentDisconnect() {
        statusMessage = "Opponent disconnected"
        waitingForOpponent = false
    }

    // MARK: - Computed
    var isLocalPlayerTurn: Bool {
        gameState.currentPlayer == localPlayerIndex
    }

    var localPlayer: PlayerState {
        gameState.players[localPlayerIndex.rawValue]
    }

    var opponentPlayer: PlayerState {
        gameState.players[localPlayerIndex.opponent.rawValue]
    }

    var isGameOver: Bool {
        if case .gameOver = gameState.phase { return true }
        return false
    }

    var canShowOpponentHand: Bool {
        // Opponent reveals if local player has an 8 permanent
        localPlayer.permanents.contains { $0.rank == .eight }
    }

    // MARK: - Player Actions

    func drawCard() {
        guard isLocalPlayerTurn, case .waitingForAction = gameState.phase else { return }
        let action = GameAction.drawCard
        applyAndSync(action)
        HapticManager.cardTap()
        AudioManager.shared.play("cardDraw")
    }

    func pass() {
        guard isLocalPlayerTurn, gameState.drawPile.isEmpty else { return }
        let action = GameAction.pass
        applyAndSync(action)
    }

    func selectCardFromHand(_ card: Card) {
        guard isLocalPlayerTurn, case .waitingForAction = gameState.phase else { return }
        HapticManager.selection()

        if selectedCard == card {
            selectedCard = nil
            targetingMode = .none
            return
        }

        selectedCard = card
        actionSheetCard = card
        showActionSheet = true
    }

    func playAsPointCard(_ card: Card) {
        guard card.rank.canBePointCard else { return }
        let action = GameAction.playPointCard(card: card)
        applyAndSync(action)
        HapticManager.cardPlay()
        AudioManager.shared.play("cardPlay")
        clearSelection()
    }

    func initiateScuttle(_ card: Card) {
        let targets = gameState.scuttleTargets(for: card)
        if targets.count == 1 {
            performScuttle(attacker: card, target: targets[0])
        } else if !targets.isEmpty {
            targetingMode = .scuttleTarget(attacker: card)
            statusMessage = "Select a card to scuttle"
        }
    }

    func performScuttle(attacker: Card, target: Card) {
        let action = GameAction.scuttle(attacker: attacker, target: target)
        applyAndSync(action)
        HapticManager.scuttle()
        AudioManager.shared.play("scuttle")
        clearSelection()
    }

    func playOneOff(_ card: Card, target: OneOffTarget? = nil) {
        let action = GameAction.oneOff(card: card, target: target)
        applyAndSync(action)
        HapticManager.oneOff()
        AudioManager.shared.play("oneOff")
        clearSelection()
    }

    func initiateOneOff(_ card: Card) {
        switch card.rank {
        case .two:
            targetingMode = .twoTarget(two: card)
            statusMessage = "Select a permanent to destroy"
        case .three:
            showScrapPileBrowser = true
            actionSheetCard = card
        case .nine:
            targetingMode = .nineTarget(nine: card)
            statusMessage = "Select a permanent to return"
        default:
            playOneOff(card, target: .none)
        }
    }

    func playPermanent(_ card: Card, target: PermanentTarget? = nil) {
        let action = GameAction.playPermanent(card: card, target: target)
        applyAndSync(action)
        HapticManager.cardPlay()
        AudioManager.shared.play("permanent")
        clearSelection()
    }

    func initiateJack(_ card: Card) {
        targetingMode = .jackTarget(jack: card)
        statusMessage = "Select a point card to steal"
    }

    // MARK: - Target Selection (from board taps)
    func tapOpponentPointCard(_ card: Card) {
        switch targetingMode {
        case .scuttleTarget(let attacker):
            if attacker.canScuttle(card) {
                performScuttle(attacker: attacker, target: card)
            }
        case .jackTarget(let jack):
            playPermanent(jack, target: .pointCard(card, owner: localPlayerIndex.opponent))
        default:
            break
        }
    }

    func tapPermanent(_ card: Card, owner: PlayerIndex) {
        switch targetingMode {
        case .twoTarget(let two):
            playOneOff(two, target: .permanent(card))
        case .nineTarget(let nine):
            playOneOff(nine, target: .permanent(card))
        default:
            break
        }
    }

    func selectFromScrapPile(_ card: Card) {
        guard let threeCard = actionSheetCard, threeCard.rank == .three else { return }
        playOneOff(threeCard, target: .scrapPileCard(card))
        showScrapPileBrowser = false
    }

    // MARK: - Counter
    func counterWithTwo(_ card: Card) {
        let action = GameAction.counterWithTwo(card: card)
        applyAndSync(action)
        showCounterPrompt = false
        showingCounterCardChoice = false
        HapticManager.oneOff()
        AudioManager.shared.play("counter")
    }

    func declineCounter() {
        showCounterPrompt = false
        showingCounterCardChoice = false
        
        if isMultiplayer {
            sendMultiplayerMessage(.counterDecision(counter: false, withCard: nil))
        }
        let newEvents = gameState.declineCounter()
        processEvents(newEvents)
        updateStatus()
    }

    // MARK: - Four Discard
    func submitFourDiscard(_ cards: [Card]) {
        let player = gameState.currentPlayer.opponent // The opponent of the 4-player discards
        let newEvents = gameState.applyFourDiscard(cards: cards, by: player)
        processEvents(newEvents)

        if isMultiplayer {
            sendMultiplayerMessage(.fourDiscard(cards: cards, byPlayer: player))
        }

        showFourDiscardPicker = false
        updateStatus()
    }

    // MARK: - Seven Resolution
    func resolveSevenPlay(_ action: SevenAction) {
        let gameAction = GameAction.resolveSevenDraw(action: action)
        applyAndSync(gameAction)
        showSevenChoice = false
        clearSelection()
    }

    // MARK: - Hot Seat
    func confirmPassPlay() {
        showPassPlayOverlay = false
        // Swap perspective to current player in hot seat mode
        if mode == .hotSeat {
            localPlayerIndex = gameState.currentPlayer
        }
    }

    // MARK: - Rematch
    func requestRematch() {
        if let gc = gameCenterManager {
            gc.send(.rematchRequest)
        } else if let mp = multipeerManager {
            mp.send(.rematchRequest)
        }

        let newState = GameState.newGame()
        gameState = newState
        showWinScreen = false
        winner = nil
        showRematchButton = false

        if isMultiplayer {
            sendMultiplayerMessage(.rematchAccepted(newState: newState))
        }
        updateStatus()
    }

    // MARK: - Internal
    private var isMultiplayer: Bool {
        mode == .gameCenterOnline || mode == .multipeerLocal
    }

    private func applyAndSync(_ action: GameAction) {
        let newEvents = gameState.apply(action)
        processEvents(newEvents)

        // Sync to network
        if isMultiplayer {
            sendMultiplayerMessage(.action(action, byPlayer: localPlayerIndex))
        }

        updateStatus()

        // Trigger AI if needed
        if mode == .soloAI && !isGameOver {
            triggerAI()
        }

        // Hot seat: show pass-play overlay
        if mode == .hotSeat && !isGameOver {
            showPassPlayOverlay = true
            passPlayPlayerName = gameState.currentPlayer == .player1 ? "Player 1" : "Player 2"
        }
    }

    private func sendMultiplayerMessage(_ message: MultiplayerMessage) {
        if let gc = gameCenterManager {
            gc.send(message)
        } else if let mp = multipeerManager {
            mp.send(message)
        }
    }

    private func processEvents(_ newEvents: [GameEvent]) {
        events.append(contentsOf: newEvents)

        for event in newEvents {
            switch event {
            case .gameWon(let player):
                winner = player
                showWinScreen = true
                showRematchButton = true
                HapticManager.win()
                AudioManager.shared.play(player == localPlayerIndex ? "win" : "lose")

            case .gameDraw:
                winner = nil
                showWinScreen = true
                showRematchButton = true

            case .scuttlePerformed:
                particleBurstPosition = CGPoint(x: 200, y: 400)

            default:
                break
            }
        }
    }

    private func clearSelection() {
        selectedCard = nil
        targetingMode = .none
        showActionSheet = false
        actionSheetCard = nil
    }

    private func updateStatus() {
        if case .gameOver(let w) = gameState.phase {
            if let w {
                statusMessage = w == localPlayerIndex ? "You Win!" : "You Lose"
            } else {
                statusMessage = "Draw — No one wins"
            }
            return
        }

        if waitingForOpponent {
            statusMessage = "Waiting for opponent…"
            return
        }

        if case .waitingForCounter = gameState.phase {
            if !showCounterPrompt {
                statusMessage = "Counter with a 2?"
                showCounterPrompt = true
            }
            return
        }

        if case .waitingForFourDiscard(let count) = gameState.phase {
            fourDiscardCount = count
            showFourDiscardPicker = true
            statusMessage = "Discard \(count) card(s)"
            return
        }

        if case .waitingForSevenPlay(let card) = gameState.phase {
            if !showSevenChoice {
                sevenCard = card
                showSevenChoice = true
                statusMessage = "Play the drawn \(card.displayName)"
            }
            return
        }

        switch mode {
        case .hotSeat:
            statusMessage = gameState.currentPlayer == .player1 ? "Player 1's turn" : "Player 2's turn"
        case .soloAI:
            statusMessage = isLocalPlayerTurn ? "Your turn" : "AI thinking…"
        default:
            statusMessage = isLocalPlayerTurn ? "Your turn" : "Opponent's turn"
        }
    }

    // MARK: - AI
    private func triggerAI() {
        guard gameState.currentPlayer != localPlayerIndex else { return }
        isAIThinking = true

        Task {
            // Small delay for feel
            try? await Task.sleep(for: .milliseconds(800))

            guard let ai = aiEngine else { return }

            // Handle special phases
            if case .waitingForFourDiscard(let count) = gameState.phase {
                let hand = gameState.players[localPlayerIndex.opponent.rawValue].hand
                let discards = await ai.selectCardsForFourDiscard(hand: hand, state: gameState)
                let actual = Array(discards.prefix(count))
                let newEvents = gameState.applyFourDiscard(cards: actual, by: localPlayerIndex.opponent)
                processEvents(newEvents)
                isAIThinking = false
                updateStatus()
                if !isGameOver { triggerAI() }
                return
            }

            if case .waitingForCounter(let oneOff, _) = gameState.phase {
                let shouldCounter = await ai.shouldCounter(oneOff: oneOff, state: gameState)
                if shouldCounter,
                   let twoCard = gameState.players[localPlayerIndex.opponent.rawValue].hand.first(where: { $0.rank == .two }) {
                    let newEvents = gameState.apply(.counterWithTwo(card: twoCard))
                    processEvents(newEvents)
                } else {
                    let newEvents = gameState.declineCounter()
                    processEvents(newEvents)
                }
                isAIThinking = false
                updateStatus()
                if !isGameOver && gameState.currentPlayer != localPlayerIndex { triggerAI() }
                return
            }

            let action = await ai.chooseAction(for: gameState)
            let newEvents = gameState.apply(action)
            processEvents(newEvents)

            isAIThinking = false
            updateStatus()

            // Check if AI needs to go again (e.g., seven sub-phase)
            if !isGameOver && gameState.currentPlayer != localPlayerIndex {
                triggerAI()
            }
        }
    }
}
