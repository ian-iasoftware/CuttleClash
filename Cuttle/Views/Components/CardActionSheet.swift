// CardActionSheet.swift
// CuttleClash — Bottom sheet showing available actions for a selected card

import SwiftUI

struct CardActionSheet: View {
    let card: Card
    let gameState: GameState
    var onPlayPoint: () -> Void
    var onScuttle: () -> Void
    var onOneOff: () -> Void
    var onPermanent: () -> Void
    var onCancel: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            // Card preview
            HStack(spacing: 16) {
                CardView(card: card, isMini: true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(card.fullName)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    if card.rank.canBePointCard {
                        Text("Worth \(card.pointValue) point\(card.pointValue == 1 ? "" : "s")")
                            .font(.system(size: 14, design: .rounded))
                            .foregroundStyle(Color.bioTeal)
                    }
                }

                Spacer()
            }
            .padding(.horizontal)

            Divider()
                .overlay(Color.glassBorder)

            // Action buttons
            VStack(spacing: 8) {
                if card.rank.canBePointCard {
                    actionButton(
                        icon: "plus.circle.fill",
                        title: "Play as Point Card",
                        subtitle: "+\(card.pointValue) points to your layout",
                        color: .bioGreen,
                        action: onPlayPoint
                    )
                }

                if !gameState.scuttleTargets(for: card).isEmpty {
                    actionButton(
                        icon: "xmark.circle.fill",
                        title: "Scuttle",
                        subtitle: "Destroy an opponent's point card",
                        color: .bioRed,
                        action: onScuttle
                    )
                }

                if card.rank.canBeOneOff && gameState.canPlayOneOff(card) {
                    actionButton(
                        icon: "bolt.circle.fill",
                        title: "One-Off Effect",
                        subtitle: oneOffDescription(card.rank),
                        color: .bioPurple,
                        action: onOneOff
                    )
                }

                if card.rank.canBePermanent && gameState.canPlayPermanent(card) {
                    actionButton(
                        icon: "shield.circle.fill",
                        title: "Play as Permanent",
                        subtitle: permanentDescription(card.rank),
                        color: .bioGold,
                        action: onPermanent
                    )
                }
            }
            .padding(.horizontal)

            Button(action: onCancel) {
                Text("Cancel")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
        }
        .padding(.vertical, 16)
        .glassMorphism(cornerRadius: 24, opacity: 0.12)
        .padding(.horizontal)
    }

    private func actionButton(icon: String, title: String, subtitle: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: {
            HapticManager.selection()
            action()
        }) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundStyle(color)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(color.opacity(0.6))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(color.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(color.opacity(0.15), lineWidth: 1)
            )
        }
    }

    private func oneOffDescription(_ rank: Rank) -> String {
        switch rank {
        case .ace: return "Scrap ALL point cards on table"
        case .two: return "Destroy a permanent card"
        case .three: return "Retrieve a card from scrap pile"
        case .four: return "Opponent discards 2 cards"
        case .five: return "Draw 2 cards"
        case .six: return "Scrap ALL permanents on table"
        case .seven: return "Draw and play immediately"
        case .nine: return "Return a permanent to hand"
        default: return ""
        }
    }

    private func permanentDescription(_ rank: Rank) -> String {
        switch rank {
        case .eight: return "Opponent plays with hand revealed"
        case .jack: return "Steal opponent's point card"
        case .queen: return "Protect your cards from targeting"
        case .king: return "Reduce points needed to win"
        default: return ""
        }
    }
}
