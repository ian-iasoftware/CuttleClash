// CuttleClashApp.swift
// CuttleClash — Battle at Sea
// Swift 6, iOS 18+, 100% SwiftUI

import SwiftUI
import GameKit

@main
struct CuttleClashApp: App {
    @State private var gameCenterManager = GameCenterManager.shared
    @State private var audioManager = AudioManager.shared
    @State private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(gameCenterManager)
                .environment(audioManager)
                .environment(router)
                .preferredColorScheme(.dark)
                .onAppear {
                    gameCenterManager.authenticatePlayer()
                }
        }
    }
}

// MARK: - App Router
@Observable
final class AppRouter {
    enum Destination: Equatable {
        case menu
        case game(mode: GameMode)
        case tutorial
        case rules
    }

    var current: Destination = .menu
    var isTransitioning = false

    @MainActor
    func navigate(to destination: Destination) {
        withAnimation(.spring(duration: 0.6, bounce: 0.2)) {
            isTransitioning = true
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation(.spring(duration: 0.5, bounce: 0.3)) {
                current = destination
                isTransitioning = false
            }
        }
    }
}

enum GameMode: Equatable {
    case soloAI
    case hotSeat
    case gameCenterOnline
    case multipeerLocal
}