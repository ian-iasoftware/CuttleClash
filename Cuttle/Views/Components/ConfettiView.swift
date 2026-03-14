// ConfettiView.swift
// CuttleClash — Epic win screen with confetti and crown animations

import SwiftUI

struct ConfettiView: View {
    @State private var confettiPieces: [ConfettiPiece] = []
    @State private var isAnimating = false

    struct ConfettiPiece: Identifiable {
        let id = UUID()
        var x: CGFloat
        var y: CGFloat
        let targetY: CGFloat
        let rotation: Double
        let color: Color
        let size: CGFloat
        let delay: Double
        let shape: ConfettiShape
    }

    enum ConfettiShape: CaseIterable {
        case circle, rectangle, star
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(confettiPieces) { piece in
                    confettiShape(piece)
                        .frame(width: piece.size, height: piece.size)
                        .foregroundStyle(piece.color)
                        .position(x: piece.x, y: isAnimating ? piece.targetY : -20)
                        .rotationEffect(.degrees(isAnimating ? piece.rotation : 0))
                        .opacity(isAnimating ? 0 : 1)
                        .animation(
                            .easeIn(duration: 3.0)
                            .delay(piece.delay),
                            value: isAnimating
                        )
                }
            }
            .onAppear {
                generateConfetti(in: geo.size)
                withAnimation {
                    isAnimating = true
                }
            }
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func confettiShape(_ piece: ConfettiPiece) -> some View {
        switch piece.shape {
        case .circle:
            Circle()
        case .rectangle:
            Rectangle()
        case .star:
            Image(systemName: "star.fill")
                .resizable()
        }
    }

    private func generateConfetti(in size: CGSize) {
        let colors: [Color] = [.bioTeal, .bioPurple, .bioGold, .bioGreen, .white, .bioRed]

        for _ in 0..<60 {
            confettiPieces.append(ConfettiPiece(
                x: CGFloat.random(in: 0...size.width),
                y: -20,
                targetY: size.height + 50,
                rotation: Double.random(in: 360...1080),
                color: colors.randomElement()!,
                size: CGFloat.random(in: 4...10),
                delay: Double.random(in: 0...1.5),
                shape: ConfettiShape.allCases.randomElement()!
            ))
        }
    }
}

// MARK: - Win Screen
struct WinScreenView: View {
    let winner: PlayerIndex?
    let isLocalWin: Bool
    var onRematch: () -> Void
    var onMenu: () -> Void

    @State private var titleScale: CGFloat = 0.3
    @State private var titleOpacity: Double = 0
    @State private var crownOffset: CGFloat = -100
    @State private var crownOpacity: Double = 0
    @State private var buttonsOpacity: Double = 0
    @State private var glowPhase: Double = 0

    var body: some View {
        ZStack {
            // Backdrop blur
            Color.black.opacity(0.7)
                .ignoresSafeArea()

            if winner != nil {
                ConfettiView()
            }

            VStack(spacing: 30) {
                // Crown animation
                if isLocalWin {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 80))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.bioGold, Color(red: 1, green: 0.7, blue: 0.2)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow(color: .bioGold.opacity(0.6), radius: 20 + sin(glowPhase) * 5)
                        .offset(y: crownOffset)
                        .opacity(crownOpacity)
                }

                // Title
                VStack(spacing: 8) {
                    if let _ = winner {
                        Text(isLocalWin ? "VICTORY" : "DEFEAT")
                            .font(.system(size: 48, weight: .black, design: .rounded))
                            .foregroundStyle(
                                isLocalWin ?
                                LinearGradient(colors: [.bioGold, .white], startPoint: .top, endPoint: .bottom) :
                                LinearGradient(colors: [.bioRed, .white.opacity(0.7)], startPoint: .top, endPoint: .bottom)
                            )
                            .shadow(color: (isLocalWin ? Color.bioGold : .bioRed).opacity(0.5), radius: 15)

                        Text(isLocalWin ? "You dominated the seas!" : "The ocean claims another soul")
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.7))
                    } else {
                        Text("DRAW")
                            .font(.system(size: 48, weight: .black, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(colors: [.bioTeal, .bioPurple], startPoint: .leading, endPoint: .trailing)
                            )

                        Text("The tides remain balanced")
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }
                .scaleEffect(titleScale)
                .opacity(titleOpacity)

                // Buttons
                VStack(spacing: 16) {
                    Button(action: onRematch) {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                            Text("Rematch")
                        }
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(width: 220, height: 50)
                        .background(OceanGradients.buttonPrimary)
                        .clipShape(Capsule())
                        .shadow(color: .bioTeal.opacity(0.4), radius: 8)
                    }

                    Button(action: onMenu) {
                        HStack {
                            Image(systemName: "house.fill")
                            Text("Main Menu")
                        }
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(width: 220, height: 44)
                        .background(Color.white.opacity(0.1))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.2)))
                    }
                }
                .opacity(buttonsOpacity)
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 0.8, bounce: 0.4)) {
                titleScale = 1.0
                titleOpacity = 1.0
            }
            withAnimation(.spring(duration: 0.6, bounce: 0.5).delay(0.3)) {
                crownOffset = 0
                crownOpacity = 1.0
            }
            withAnimation(.easeInOut(duration: 0.5).delay(0.8)) {
                buttonsOpacity = 1.0
            }
            // Glow pulse
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                glowPhase = .pi * 2
            }
        }
    }
}
