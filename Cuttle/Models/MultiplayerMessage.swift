// MultiplayerMessage.swift
// CuttleClash

import Foundation

/// All messages sent between players in multiplayer
enum MultiplayerMessage: Codable, Sendable {
    case gameStart(initialState: GameState, yourIndex: PlayerIndex)
    case action(GameAction, byPlayer: PlayerIndex)
    case fourDiscard(cards: [Card], byPlayer: PlayerIndex)
    case counterDecision(counter: Bool, withCard: Card?)
    case rematchRequest
    case rematchAccepted(newState: GameState)
    case playerDisconnected
    case ping
    case pong

    var data: Data? {
        try? JSONEncoder().encode(self)
    }

    static func from(_ data: Data) -> MultiplayerMessage? {
        try? JSONDecoder().decode(MultiplayerMessage.self, from: data)
    }
}
