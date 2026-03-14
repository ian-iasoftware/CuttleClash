// CardView.swift
// CuttleClash — Premium glassmorphic card rendering

import SwiftUI

struct CardView: View {
    let card: Card
    var isFaceUp: Bool = true
    var isSelected: Bool = false
    var isTargetable: Bool = false
    var isMini: Bool = false
    var glowColor: Color = .bioTeal
    var onTap: (() -> Void)?
    var theme: OceanTheme = ThemeManager.shared.currentTheme

    @State private var isPressed = false
    @State private var flipRotation: Double = 0
    @State private var showingFront: Bool

    @Environment(\.dynamicTypeSize) private var dynamicType
    @Environment(\.horizontalSizeClass) private var sizeClass

    init(card: Card, isFaceUp: Bool = true, isSelected: Bool = false,
         isTargetable: Bool = false, isMini: Bool = false,
         glowColor: Color = .bioTeal, onTap: (() -> Void)? = nil) {
        self.card = card
        self.isFaceUp = isFaceUp
        self.isSelected = isSelected
        self.isTargetable = isTargetable
        self.isMini = isMini
        self.glowColor = glowColor
        self.onTap = onTap
        self._showingFront = State(initialValue: isFaceUp)
    }

    private var cardWidth: CGFloat {
        isMini ? CardDimensions.miniWidth : CardDimensions.scaled(for: sizeClass).width
    }

    private var cardHeight: CGFloat {
        isMini ? CardDimensions.miniHeight : CardDimensions.scaled(for: sizeClass).height
    }

    var body: some View {
        ZStack {
            if showingFront {
                cardFrontFace
            } else {
                cardBackFace
            }
        }
        .frame(width: cardWidth, height: cardHeight)
        .overlay(selectionOverlay)
        .overlay(targetOverlay)
        .rotation3DEffect(.degrees(flipRotation), axis: (x: 0, y: 1, z: 0))
        .contentShape(Rectangle())
        .onTapGesture {
            HapticManager.cardTap()
            onTap?()
        }
        .onChange(of: isFaceUp) { _, newValue in
            withAnimation(.spring(duration: 0.5, bounce: 0.3)) {
                flipRotation = newValue ? 0 : 180
            }
            withAnimation(.linear(duration: 0.01).delay(0.25)) {
                showingFront = newValue
            }
        }
        .accessibilityLabel(card.fullName)
        .accessibilityAddTraits(.isButton)
    }

    // MARK: - Front Face
    private var cardFrontFace: some View {
        ZStack {
            // Glass background
            RoundedRectangle(cornerRadius: CardDimensions.cornerRadius)
                .fill(.ultraThinMaterial)
                .opacity(0.7)

            RoundedRectangle(cornerRadius: CardDimensions.cornerRadius)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.15),
                            Color.white.opacity(0.05),
                            Color.white.opacity(0.02)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Content
            VStack(spacing: 2) {
                // Top-left rank + suit
                HStack {
                    VStack(spacing: -1) {
                        Text(card.rank.displayName)
                            .font(.system(size: isMini ? 11 : 14, weight: .bold, design: .rounded))
                        Text(card.suit.symbol)
                            .font(.system(size: isMini ? 9 : 12))
                    }
                    .foregroundStyle(suitColor)
                    Spacer()
                }
                .padding(.leading, isMini ? 4 : 5)
                .padding(.top, isMini ? 2 : 3)

                Spacer()

                // Center symbol
                Text(card.suit.symbol)
                    .font(.system(size: isMini ? 18 : 24))
                    .foregroundStyle(suitColor)
                    .shadow(color: suitColor.opacity(0.5), radius: 4)

                Spacer()

                // Bottom-right (inverted)
                HStack {
                    Spacer()
                    VStack(spacing: -1) {
                        Text(card.suit.symbol)
                            .font(.system(size: isMini ? 9 : 12))
                        Text(card.rank.displayName)
                            .font(.system(size: isMini ? 11 : 14, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(suitColor)
                    .rotationEffect(.degrees(180))
                }
                .padding(.trailing, isMini ? 4 : 5)
                .padding(.bottom, isMini ? 2 : 3)
            }

            // Glass border
            RoundedRectangle(cornerRadius: CardDimensions.cornerRadius)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.3),
                            Color.white.opacity(0.1),
                            Color.white.opacity(0.05)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )

            // Royal indicator
            if card.rank == .king || card.rank == .queen || card.rank == .jack {
                royalOverlay
            }
        }
    }

    // MARK: - Back Face
    private var cardBackFace: some View {
        ZStack {
            RoundedRectangle(cornerRadius: CardDimensions.cornerRadius)
                .fill(
                    LinearGradient(
                        colors: theme.cardBackColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Pattern
            RoundedRectangle(cornerRadius: CardDimensions.cornerRadius - 3)
                .strokeBorder(
                    LinearGradient(
                        colors: theme.cardBackPatternColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 2
                )
                .padding(4)

            // Center emblem
            Image(systemName: theme.cardBackIcon)
                .font(.system(size: isMini ? 16 : 24))
                .foregroundStyle(
                    LinearGradient(
                        colors: [theme.primaryAccent.opacity(0.5), theme.secondaryAccent.opacity(0.5)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            // Border
            RoundedRectangle(cornerRadius: CardDimensions.cornerRadius)
                .stroke(theme.secondaryAccent.opacity(0.3), lineWidth: 1)
        }
        .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
    }

    // MARK: - Overlays
    @ViewBuilder
    private var selectionOverlay: some View {
        if isSelected {
            RoundedRectangle(cornerRadius: CardDimensions.cornerRadius)
                .stroke(glowColor, lineWidth: 3)
                .padding(-1.5)
        }
    }

    @ViewBuilder
    private var targetOverlay: some View {
        if isTargetable {
            RoundedRectangle(cornerRadius: CardDimensions.cornerRadius)
                .stroke(Color.bioRed.opacity(0.8), lineWidth: 2)
                .shadow(color: .bioRed.opacity(0.5), radius: 8)
                .overlay(
                    Image(systemName: "target")
                        .foregroundStyle(Color.bioRed)
                        .font(.caption)
                        .padding(4)
                        .background(.ultraThinMaterial)
                        .clipShape(Circle()),
                    alignment: .topTrailing
                )
        }
    }

    @ViewBuilder
    private var royalOverlay: some View {
        let icon: String = {
            switch card.rank {
            case .king: return "crown.fill"
            case .queen: return "shield.fill"
            case .jack: return "figure.fencing"
            default: return ""
            }
        }()

        Image(systemName: icon)
            .font(.system(size: isMini ? 7 : 10))
            .foregroundStyle(
                card.rank == .king ? Color.bioGold.opacity(0.4) :
                card.rank == .queen ? Color.bioPurple.opacity(0.4) :
                Color.bioTeal.opacity(0.4)
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .offset(y: isMini ? -4 : -6)
    }

    private var suitColor: Color {
        card.suit.color == .red ? .cardRedSuit : .cardBlackSuit
    }
}

// MARK: - Card Back (standalone)
struct CardBackView: View {
    var isMini: Bool = false
    var theme: OceanTheme = ThemeManager.shared.currentTheme
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: CardDimensions.cornerRadius)
                .fill(
                    LinearGradient(
                        colors: theme.cardBackColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            RoundedRectangle(cornerRadius: CardDimensions.cornerRadius - 3)
                .strokeBorder(
                    LinearGradient(
                        colors: theme.cardBackPatternColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 2
                )
                .padding(4)

            Image(systemName: theme.cardBackIcon)
                .font(.system(size: isMini ? 16 : 24))
                .foregroundStyle(
                    LinearGradient(
                        colors: [theme.primaryAccent.opacity(0.5), theme.secondaryAccent.opacity(0.5)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            RoundedRectangle(cornerRadius: CardDimensions.cornerRadius)
                .stroke(theme.secondaryAccent.opacity(0.3), lineWidth: 1)
        }
        .frame(
            width: isMini ? CardDimensions.miniWidth : CardDimensions.scaled(for: sizeClass).width,
            height: isMini ? CardDimensions.miniHeight : CardDimensions.scaled(for: sizeClass).height
        )
    }
}

// MARK: - Particle Burst
struct ParticleBurstView: View {
    let position: CGPoint
    let color: Color
    @State private var particles: [(id: Int, angle: Double, distance: CGFloat, opacity: Double)] = []

    var body: some View {
        ZStack {
            ForEach(particles, id: \.id) { particle in
                Circle()
                    .fill(color)
                    .frame(width: 4, height: 4)
                    .offset(
                        x: cos(particle.angle) * particle.distance,
                        y: sin(particle.angle) * particle.distance
                    )
                    .opacity(particle.opacity)
            }
        }
        .position(position)
        .onAppear {
            for i in 0..<12 {
                let angle = Double(i) / 12.0 * .pi * 2
                particles.append((id: i, angle: angle, distance: 0, opacity: 1.0))
            }
            withAnimation(.easeOut(duration: 0.6)) {
                particles = particles.map { (id: $0.id, angle: $0.angle, distance: 50, opacity: 0) }
            }
        }
    }
}
