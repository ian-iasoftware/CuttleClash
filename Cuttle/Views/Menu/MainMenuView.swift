// MainMenuView.swift
// CuttleClash — Premium main menu with hero animation

import SwiftUI
import GameKit
import MultipeerConnectivity

struct MainMenuView: View {
    let namespace: Namespace.ID

    @Environment(AppRouter.self) private var router
    @Environment(GameCenterManager.self) private var gcManager
    @Environment(AudioManager.self) private var audio

    @State private var titleOffset: CGFloat = -50
    @State private var titleOpacity: Double = 0
    @State private var buttonsOffset: CGFloat = 30
    @State private var buttonsOpacity: Double = 0
    @State private var wavePhase: CGFloat = 0
    @State private var showMultiplayerSheet = false
    @State private var logoScale: CGFloat = 0.8
    @State private var glowIntensity: Double = 0

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                Spacer()
                    .frame(height: geo.size.height * 0.08)

                // Logo & Title
                VStack(spacing: 16) {
                    // Animated logo
                    ZStack {
                        // Glow background
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [.bioTeal.opacity(0.2 + glowIntensity * 0.1), .clear],
                                    center: .center,
                                    startRadius: 20,
                                    endRadius: 80
                                )
                            )
                            .frame(width: 160, height: 160)

                        Image(systemName: "water.waves")
                            .font(.system(size: 70, weight: .thin))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.bioTeal, .bioPurple],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .shadow(color: .bioTeal.opacity(0.5), radius: 15)
                    }
                    .scaleEffect(logoScale)

                    VStack(spacing: 6) {
                        Text("CUTTLE")
                            .font(.system(size: 52, weight: .black, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.bioTeal, .white, .bioPurple],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .shadow(color: .bioTeal.opacity(0.3), radius: 10)

                        Text("CLASH")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.9))
                            .tracking(12)

                        Text("Battle at Sea")
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.bioTeal.opacity(0.7))
                            .tracking(4)
                    }
                }
                .offset(y: titleOffset)
                .opacity(titleOpacity)

                Spacer()

                // Menu Buttons
                VStack(spacing: 14) {
                    menuButton(
                        icon: "cpu",
                        title: "Solo vs AI",
                        subtitle: "Test your wits",
                        gradient: OceanGradients.buttonPrimary
                    ) {
                        audio.play("menuSelect")
                        router.navigate(to: .game(mode: .soloAI))
                    }

                    menuButton(
                        icon: "person.2.fill",
                        title: "Hot Seat",
                        subtitle: "Pass & play",
                        gradient: OceanGradients.buttonSecondary
                    ) {
                        audio.play("menuSelect")
                        router.navigate(to: .game(mode: .hotSeat))
                    }

                    menuButton(
                        icon: "globe",
                        title: "Online Multiplayer",
                        subtitle: gcManager.isAuthenticated ? "Game Center" : "Sign in required",
                        gradient: LinearGradient(
                            colors: [Color(red: 0.2, green: 0.6, blue: 1.0), Color(red: 0.1, green: 0.3, blue: 0.8)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    ) {
                        if gcManager.isAuthenticated {
                            audio.play("menuSelect")
                            router.navigate(to: .game(mode: .gameCenterOnline))
                        } else {
                            gcManager.authenticatePlayer()
                        }
                    }

                    menuButton(
                        icon: "wifi",
                        title: "Local Wireless",
                        subtitle: "Nearby players",
                        gradient: LinearGradient(
                            colors: [.bioGold.opacity(0.8), .bioGoldDim],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    ) {
                        showMultiplayerSheet = true
                    }
                }
                .offset(y: buttonsOffset)
                .opacity(buttonsOpacity)
                .padding(.horizontal, 24)

                Spacer()
                    .frame(height: 20)

                // Bottom row
                HStack(spacing: 32) {
                    bottomButton(icon: "book.fill", title: "Rules") {
                        router.navigate(to: .rules)
                    }

                    bottomButton(icon: "graduationcap.fill", title: "Tutorial") {
                        router.navigate(to: .tutorial)
                    }

                    if gcManager.isAuthenticated {
                        bottomButton(icon: "trophy.fill", title: "Leaderboard") {
                            showGameCenterDashboard()
                        }
                    }
                }
                .padding(.bottom, 30)
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 0.8, bounce: 0.3)) {
                titleOffset = 0
                titleOpacity = 1
                logoScale = 1.0
            }
            withAnimation(.spring(duration: 0.6, bounce: 0.2).delay(0.3)) {
                buttonsOffset = 0
                buttonsOpacity = 1
            }
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
                glowIntensity = 1.0
            }
        }
        .sheet(isPresented: $showMultiplayerSheet) {
            LocalMultiplayerSheet()
        }
    }

    // MARK: - Menu Button
    private func menuButton(icon: String, title: String, subtitle: String,
                            gradient: LinearGradient, action: @escaping () -> Void) -> some View {
        Button(action: {
            HapticManager.selection()
            action()
        }) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 22))
                    .frame(width: 30)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                    Text(subtitle)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .opacity(0.7)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .bold))
                    .opacity(0.6)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(gradient)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
        }
    }

    // MARK: - Bottom Button
    private func bottomButton(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: {
            HapticManager.selection()
            action()
        }) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                Text(title)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
            }
            .foregroundStyle(.white.opacity(0.6))
        }
    }

    // MARK: - Game Center Dashboard
    private func showGameCenterDashboard() {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootVC = windowScene.windows.first?.rootViewController {
            let gcVC = GKGameCenterViewController(state: .default)
            gcVC.gameCenterDelegate = GameCenterDismissDelegate.shared
            rootVC.present(gcVC, animated: true)
        }
    }
}

// MARK: - Game Center Dismiss
final class GameCenterDismissDelegate: NSObject, GKGameCenterControllerDelegate {
    static let shared = GameCenterDismissDelegate()
    func gameCenterViewControllerDidFinish(_ gameCenterViewController: GKGameCenterViewController) {
        gameCenterViewController.dismiss(animated: true)
    }
}

// MARK: - Local Multiplayer Sheet
struct LocalMultiplayerSheet: View {
    @State private var multipeerManager = MultipeerManager()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Image(systemName: "wifi")
                    .font(.system(size: 48))
                    .foregroundStyle(Color.bioTeal)

                Text("Local Wireless Play")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text("Play with someone on the same Wi-Fi network")
                    .font(.system(size: 14, design: .rounded))
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)

                VStack(spacing: 12) {
                    Button("Host Game") {
                        multipeerManager.startHosting()
                    }
                    .buttonStyle(OceanButtonStyle(color: .bioTeal))

                    Button("Join Game") {
                        multipeerManager.showBrowserUI()
                    }
                    .buttonStyle(OceanButtonStyle(color: .bioPurple))
                }

                if case .connected(let name) = multipeerManager.state {
                    Text("Connected to \(name)")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.bioGreen)
                }

                if case .hosting = multipeerManager.state {
                    VStack(spacing: 8) {
                        ProgressView()
                            .tint(.bioTeal)
                        Text("Waiting for opponent…")
                            .font(.system(size: 14, design: .rounded))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }

                if !multipeerManager.discoveredPeers.isEmpty {
                    VStack(spacing: 8) {
                        Text("Nearby Players")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.6))

                        ForEach(multipeerManager.discoveredPeers, id: \.displayName) { peer in
                            Button(peer.displayName) {
                                multipeerManager.invitePeer(peer)
                            }
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .glassMorphism(cornerRadius: 12)
                        }
                    }
                }

                Spacer()
            }
            .padding(24)
            .background(Color.oceanAbyss.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") {
                        multipeerManager.disconnect()
                        dismiss()
                    }
                    .foregroundStyle(Color.bioTeal)
                }
            }
        }
        .onDisappear {
            multipeerManager.disconnect()
        }
    }
}
