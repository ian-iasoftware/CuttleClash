// RootView.swift
// CuttleClash

import SwiftUI

struct RootView: View {
    @Environment(AppRouter.self) private var router
    @Namespace private var heroNamespace
    @State private var themeManager = ThemeManager.shared

    var body: some View {
        ZStack {
            OceanBackgroundView(theme: themeManager.currentTheme)
                .ignoresSafeArea()

            Group {
                switch router.current {
                case .menu:
                    MainMenuView(namespace: heroNamespace)
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.8).combined(with: .opacity),
                            removal: .scale(scale: 1.1).combined(with: .opacity)
                        ))

                case .game(let mode):
                    GameContainerView(mode: mode, namespace: heroNamespace)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))

                case .tutorial:
                    TutorialView(namespace: heroNamespace)
                        .transition(.asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity),
                            removal: .move(edge: .bottom).combined(with: .opacity)
                        ))

                case .rules:
                    RulesView()
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .opacity(router.isTransitioning ? 0.5 : 1.0)
        }
        .animation(.spring(duration: 0.5, bounce: 0.25), value: router.current)
    }
}
