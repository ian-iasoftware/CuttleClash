// AIEngine.swift
// CuttleClash — Minimax AI with alpha-beta pruning

import Foundation

actor AIEngine {
    private let maxDepth: Int
    private let playerIndex: PlayerIndex

    init(difficulty: AIDifficulty = .hard, playerIndex: PlayerIndex) {
        self.maxDepth = difficulty.searchDepth
        self.playerIndex = playerIndex
    }

    enum AIDifficulty: Sendable {
        case easy, medium, hard, expert

        var searchDepth: Int {
            switch self {
            case .easy: return 2
            case .medium: return 3
            case .hard: return 4
            case .expert: return 5
            }
        }
    }

    // MARK: - Choose Best Action
    func chooseAction(for state: GameState) -> GameAction {
        let actions = state.legalActions()
        guard !actions.isEmpty else { return .pass }
        guard actions.count > 1 else { return actions[0] }

        // For four-discard, choose the two worst cards
        if case .waitingForFourDiscard = state.phase {
            return chooseFourDiscard(state: state)
        }

        var bestAction = actions[0]
        var bestScore = Int.min
        let alpha = Int.min
        let beta = Int.max

        for action in actions {
            var newState = state
            _ = newState.apply(action)
            let score = minimax(state: newState, depth: maxDepth - 1,
                              alpha: alpha, beta: beta,
                              maximizing: false)
            if score > bestScore {
                bestScore = score
                bestAction = action
            }
        }

        return bestAction
    }

    // MARK: - Four Discard Selection
    func chooseFourDiscard(state: GameState) -> GameAction {
        // Discard the two lowest-value cards
        let hand = state.players[playerIndex.rawValue].hand
        let sorted = hand.sorted { evaluateCardValue($0, state: state) < evaluateCardValue($1, state: state) }
        let toDiscard = Array(sorted.prefix(min(2, sorted.count)))
        // Return first discard card as action (caller handles the UI for selecting)
        return .pass // Placeholder - actual discard handled by GameViewModel
    }

    func selectCardsForFourDiscard(hand: [Card], state: GameState) -> [Card] {
        let sorted = hand.sorted { evaluateCardValue($0, state: state) < evaluateCardValue($1, state: state) }
        return Array(sorted.prefix(min(2, sorted.count)))
    }

    // MARK: - Minimax
    private func minimax(state: GameState, depth: Int, alpha: Int, beta: Int, maximizing: Bool) -> Int {
        // Terminal conditions
        if case .gameOver(let winner) = state.phase {
            if winner == playerIndex { return 10000 + depth }
            if winner == nil { return 0 }
            return -10000 - depth
        }

        if depth <= 0 {
            return evaluate(state: state)
        }

        let actions = state.legalActions()
        if actions.isEmpty {
            return evaluate(state: state)
        }

        var alpha = alpha
        var beta = beta

        if maximizing {
            var maxEval = Int.min
            for action in actions.prefix(12) { // Limit branching
                var newState = state
                _ = newState.apply(action)
                let eval = minimax(state: newState, depth: depth - 1,
                                  alpha: alpha, beta: beta, maximizing: false)
                maxEval = max(maxEval, eval)
                alpha = max(alpha, eval)
                if beta <= alpha { break }
            }
            return maxEval
        } else {
            var minEval = Int.max
            for action in actions.prefix(12) {
                var newState = state
                _ = newState.apply(action)
                let eval = minimax(state: newState, depth: depth - 1,
                                  alpha: alpha, beta: beta, maximizing: true)
                minEval = min(minEval, eval)
                beta = min(beta, eval)
                if beta <= alpha { break }
            }
            return minEval
        }
    }

    // MARK: - Evaluation Heuristic
    private func evaluate(state: GameState) -> Int {
        let me = state.players[playerIndex.rawValue]
        let opp = state.players[playerIndex.opponent.rawValue]

        var score = 0

        // Point differential (heavily weighted)
        let myPointRatio = Double(me.totalPoints) / Double(max(me.pointsNeededToWin, 1))
        let oppPointRatio = Double(opp.totalPoints) / Double(max(opp.pointsNeededToWin, 1))
        score += Int((myPointRatio - oppPointRatio) * 500)

        // Raw point difference
        score += (me.totalPoints - opp.totalPoints) * 20

        // King bonus (reduces needed points dramatically)
        score += me.kingCount * 80
        score -= opp.kingCount * 80

        // Queen protection bonus
        score += me.queenCount * 60
        score -= opp.queenCount * 60

        // Eight (info advantage)
        score += me.eightCount * 30
        score -= opp.eightCount * 30

        // Hand size advantage
        score += (me.hand.count - opp.hand.count) * 10

        // Twos in hand (defensive value)
        let myTwos = me.hand.filter { $0.rank == .two }.count
        score += myTwos * 25

        // High-value cards in hand
        for card in me.hand {
            score += evaluateCardValue(card, state: state) / 3
        }

        // Closeness to winning bonus
        if me.totalPoints >= me.pointsNeededToWin - 5 {
            score += 200
        }

        // Penalty for opponent being close to winning
        if opp.totalPoints >= opp.pointsNeededToWin - 5 {
            score -= 200
        }

        // Number of point cards on table (more = more scuttle targets = more risk)
        score += me.pointCards.count * 5
        score -= opp.pointCards.count * 8

        return score
    }

    private func evaluateCardValue(_ card: Card, state: GameState) -> Int {
        switch card.rank {
        case .king: return 70
        case .queen: return 60
        case .two: return 50  // Counter + removal = very flexible
        case .ace: return 40  // Board wipe
        case .jack: return 35
        case .nine: return 25
        case .seven: return 30
        case .six: return 35
        case .five: return 25
        case .four: return 20
        case .eight: return 25
        case .ten: return 20  // High point value
        case .three: return 15
        }
    }

    // MARK: - Should Counter
    func shouldCounter(oneOff: Card, state: GameState) -> Bool {
        // Evaluate how damaging the one-off would be
        let damage: Int
        switch oneOff.rank {
        case .ace:
            damage = state.players[playerIndex.rawValue].totalPoints * 20
        case .two:
            damage = 40  // Losing a permanent
        case .four:
            damage = state.players[playerIndex.rawValue].hand.count * 15
        case .six:
            let myPermanents = state.players[playerIndex.rawValue].permanents.count
            damage = myPermanents * 40
        case .nine:
            damage = 30
        default:
            damage = 20
        }

        // Counter if damage is significant
        return damage > 35
    }
}
