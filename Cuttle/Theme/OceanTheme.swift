// OceanTheme.swift
// CuttleClash — Deep Ocean / Bioluminescent Theme

import SwiftUI

// MARK: - Color Palette
extension Color {
    // Deep Ocean Base
    static let oceanAbyss = Color(red: 0.02, green: 0.04, blue: 0.12)
    static let oceanDeep = Color(red: 0.04, green: 0.08, blue: 0.18)
    static let oceanMid = Color(red: 0.06, green: 0.12, blue: 0.24)
    static let oceanShallow = Color(red: 0.08, green: 0.16, blue: 0.30)

    // Bioluminescent Accents
    static let bioTeal = Color(red: 0.0, green: 0.85, blue: 0.82)
    static let bioTealDim = Color(red: 0.0, green: 0.55, blue: 0.52)
    static let bioPurple = Color(red: 0.58, green: 0.30, blue: 0.95)
    static let bioPurpleDim = Color(red: 0.38, green: 0.18, blue: 0.65)
    static let bioGold = Color(red: 1.0, green: 0.84, blue: 0.20)
    static let bioGoldDim = Color(red: 0.7, green: 0.56, blue: 0.12)
    static let bioRed = Color(red: 1.0, green: 0.25, blue: 0.35)
    static let bioGreen = Color(red: 0.15, green: 0.95, blue: 0.50)

    // Card Colors
    static let cardRedSuit = Color(red: 1.0, green: 0.30, blue: 0.30)
    static let cardBlackSuit = Color(red: 0.85, green: 0.90, blue: 0.95)

    // Glass
    static let glassWhite = Color.white.opacity(0.08)
    static let glassBorder = Color.white.opacity(0.15)
    static let glassHighlight = Color.white.opacity(0.25)
}

// MARK: - Gradients
struct OceanGradients {
    static let background = LinearGradient(
        colors: [.oceanAbyss, .oceanDeep, Color(red: 0.03, green: 0.06, blue: 0.20)],
        startPoint: .top,
        endPoint: .bottom
    )

    static let cardFace = LinearGradient(
        colors: [
            Color.white.opacity(0.12),
            Color.white.opacity(0.05),
            Color.white.opacity(0.02)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let cardBack = LinearGradient(
        colors: [.bioPurple.opacity(0.6), .bioTeal.opacity(0.3)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let tealGlow = RadialGradient(
        colors: [.bioTeal.opacity(0.4), .bioTeal.opacity(0.0)],
        center: .center,
        startRadius: 0,
        endRadius: 80
    )

    static let purpleGlow = RadialGradient(
        colors: [.bioPurple.opacity(0.4), .bioPurple.opacity(0.0)],
        center: .center,
        startRadius: 0,
        endRadius: 80
    )

    static let goldGlow = RadialGradient(
        colors: [.bioGold.opacity(0.5), .bioGold.opacity(0.0)],
        center: .center,
        startRadius: 0,
        endRadius: 100
    )

    static let buttonPrimary = LinearGradient(
        colors: [.bioTeal, .bioTealDim],
        startPoint: .top,
        endPoint: .bottom
    )

    static let buttonSecondary = LinearGradient(
        colors: [.bioPurple, .bioPurpleDim],
        startPoint: .top,
        endPoint: .bottom
    )

    static let menuTitle = LinearGradient(
        colors: [.bioTeal, .bioPurple, .bioGold],
        startPoint: .leading,
        endPoint: .trailing
    )
}

// MARK: - View Modifiers
struct GlassMorphismModifier: ViewModifier {
    var cornerRadius: CGFloat = 16
    var opacity: Double = 0.08

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(.ultraThinMaterial)
                    .opacity(0.6)
            )
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color.white.opacity(opacity))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.glassBorder, lineWidth: 1)
            )
    }
}

struct GlowingBorderModifier: ViewModifier {
    var color: Color = .bioTeal
    var radius: CGFloat = 8
    var cornerRadius: CGFloat = 12

    func body(content: Content) -> some View {
        content
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(color.opacity(0.6), lineWidth: 1.5)
            )
            .shadow(color: color.opacity(0.4), radius: radius)
    }
}

struct CardLiftModifier: ViewModifier {
    var isLifted: Bool

    func body(content: Content) -> some View {
        content
            .scaleEffect(isLifted ? 1.08 : 1.0)
            .shadow(
                color: .bioTeal.opacity(isLifted ? 0.5 : 0.0),
                radius: isLifted ? 20 : 0,
                y: isLifted ? 8 : 0
            )
            .animation(.spring(duration: 0.3, bounce: 0.4), value: isLifted)
    }
}

extension View {
    func glassMorphism(cornerRadius: CGFloat = 16, opacity: Double = 0.08) -> some View {
        modifier(GlassMorphismModifier(cornerRadius: cornerRadius, opacity: opacity))
    }

    func glowingBorder(color: Color = .bioTeal, radius: CGFloat = 8, cornerRadius: CGFloat = 12) -> some View {
        modifier(GlowingBorderModifier(color: color, radius: radius, cornerRadius: cornerRadius))
    }

    func cardLift(isLifted: Bool) -> some View {
        modifier(CardLiftModifier(isLifted: isLifted))
    }
}

// MARK: - Dimensions
struct CardDimensions {
    static let width: CGFloat = 70
    static let height: CGFloat = 95
    static let cornerRadius: CGFloat = 8
    static let miniWidth: CGFloat = 50
    static let miniHeight: CGFloat = 68

    static func scaled(for sizeClass: UserInterfaceSizeClass?) -> (width: CGFloat, height: CGFloat) {
        if sizeClass == .regular {
            return (90, 122)
        }
        return (width, height)
    }
}
