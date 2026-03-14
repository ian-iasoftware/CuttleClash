// GameCenterManager.swift
// CuttleClash — Game Center real-time multiplayer

import GameKit
import Observation
import SwiftUI

@Observable
@MainActor
final class GameCenterManager: NSObject, @unchecked Sendable {
    static let shared = GameCenterManager()

    var isAuthenticated = false
    var localPlayerName = "Player"
    var localPlayerPhoto: UIImage?
    var matchmakingError: String?
    var isMatchmaking = false
    var currentMatch: GKMatch?
    var opponentName = "Opponent"
    var isConnected = false

    // Callbacks
    var onMessageReceived: ((MultiplayerMessage) -> Void)?
    var onPlayerDisconnected: (() -> Void)?
    var onMatchStarted: (() -> Void)?

    private var matchmakerVC: GKMatchmakerViewController?

    override private init() {
        super.init()
    }

    // MARK: - Authentication
    func authenticatePlayer() {
        GKLocalPlayer.local.authenticateHandler = { [weak self] viewController, error in
            Task { @MainActor in
                guard let self else { return }
                if let error {
                    print("Game Center auth error: \(error.localizedDescription)")
                    self.isAuthenticated = false
                    return
                }

                if let vc = viewController {
                    // Present the Game Center login
                    if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                       let rootVC = windowScene.windows.first?.rootViewController {
                        rootVC.present(vc, animated: true)
                    }
                    return
                }

                self.isAuthenticated = GKLocalPlayer.local.isAuthenticated
                if self.isAuthenticated {
                    self.localPlayerName = GKLocalPlayer.local.displayName
                    GKLocalPlayer.local.loadPhoto(for: .small) { image, _ in
                        Task { @MainActor in
                            self.localPlayerPhoto = image
                        }
                    }
                }
            }
        }
    }

    // MARK: - Matchmaking
    func startMatchmaking() {
        guard isAuthenticated else {
            matchmakingError = "Not signed in to Game Center"
            return
        }

        let request = GKMatchRequest()
        request.minPlayers = 2
        request.maxPlayers = 2
        request.defaultNumberOfPlayers = 2

        isMatchmaking = true
        matchmakingError = nil

        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootVC = windowScene.windows.first?.rootViewController {

            guard let mmVC = GKMatchmakerViewController(matchRequest: request) else {
                matchmakingError = "Failed to create matchmaker"
                isMatchmaking = false
                return
            }

            mmVC.matchmakerDelegate = self
            self.matchmakerVC = mmVC
            rootVC.present(mmVC, animated: true)
        }
    }

    func startAutoMatch() {
        guard isAuthenticated else {
            matchmakingError = "Not signed in to Game Center"
            return
        }

        let request = GKMatchRequest()
        request.minPlayers = 2
        request.maxPlayers = 2

        isMatchmaking = true
        matchmakingError = nil

        GKMatchmaker.shared().findMatch(for: request) { [weak self] match, error in
            Task { @MainActor in
                guard let self else { return }
                self.isMatchmaking = false
                if let error {
                    self.matchmakingError = error.localizedDescription
                    return
                }
                if let match {
                    self.setupMatch(match)
                }
            }
        }
    }

    func cancelMatchmaking() {
        GKMatchmaker.shared().cancel()
        matchmakerVC?.dismiss(animated: true)
        matchmakerVC = nil
        isMatchmaking = false
    }

    // MARK: - Match Setup
    private func setupMatch(_ match: GKMatch) {
        currentMatch = match
        match.delegate = self
        isConnected = true

        if let opponent = match.players.first {
            opponentName = opponent.displayName
        }

        onMatchStarted?()
    }

    // MARK: - Send Message
    func send(_ message: MultiplayerMessage) {
        guard let match = currentMatch, let data = message.data else { return }

        do {
            try match.sendData(toAllPlayers: data, with: .reliable)
        } catch {
            print("Failed to send message: \(error)")
        }
    }

    // MARK: - Disconnect
    func disconnect() {
        currentMatch?.disconnect()
        currentMatch = nil
        isConnected = false
        isMatchmaking = false
    }

    // MARK: - Rematch
    func requestRematch() {
        guard let match = currentMatch else { return }

        match.rematch { [weak self] newMatch, error in
            Task { @MainActor in
                guard let self else { return }
                if let error {
                    self.matchmakingError = error.localizedDescription
                    return
                }
                if let newMatch {
                    self.setupMatch(newMatch)
                }
            }
        }
    }

    // MARK: - Determine Player Order
    /// Deterministically assign player indices based on Game Center player IDs
    func determinePlayerIndex() -> PlayerIndex {
        guard let opponent = currentMatch?.players.first else { return .player1 }
        let localID = GKLocalPlayer.local.gamePlayerID
        let opponentID = opponent.gamePlayerID
        return localID < opponentID ? .player1 : .player2
    }
}

// MARK: - GKMatchmakerViewControllerDelegate
extension GameCenterManager: GKMatchmakerViewControllerDelegate {
    nonisolated func matchmakerViewControllerWasCancelled(_ viewController: GKMatchmakerViewController) {
        Task { @MainActor in
            viewController.dismiss(animated: true)
            self.isMatchmaking = false
            self.matchmakerVC = nil
        }
    }

    nonisolated func matchmakerViewController(_ viewController: GKMatchmakerViewController, didFailWithError error: Error) {
        Task { @MainActor in
            viewController.dismiss(animated: true)
            self.matchmakingError = error.localizedDescription
            self.isMatchmaking = false
            self.matchmakerVC = nil
        }
    }

    nonisolated func matchmakerViewController(_ viewController: GKMatchmakerViewController, didFind match: GKMatch) {
        Task { @MainActor in
            viewController.dismiss(animated: true)
            self.matchmakerVC = nil
            self.isMatchmaking = false
            self.setupMatch(match)
        }
    }
}

// MARK: - GKMatchDelegate
extension GameCenterManager: GKMatchDelegate {
    nonisolated func match(_ match: GKMatch, didReceive data: Data, fromRemotePlayer player: GKPlayer) {
        guard let message = MultiplayerMessage.from(data) else { return }
        Task { @MainActor in
            self.onMessageReceived?(message)
        }
    }

    nonisolated func match(_ match: GKMatch, player: GKPlayer, didChange state: GKPlayerConnectionState) {
        Task { @MainActor in
            switch state {
            case .connected:
                self.isConnected = true
                self.opponentName = player.displayName
            case .disconnected:
                self.isConnected = false
                self.onPlayerDisconnected?()
            default:
                break
            }
        }
    }

    nonisolated func match(_ match: GKMatch, didFailWithError error: (any Error)?) {
        Task { @MainActor in
            self.matchmakingError = error?.localizedDescription ?? "Match failed"
            self.isConnected = false
        }
    }
}
