// RulesView.swift
// CuttleClash — Complete rules reference

import SwiftUI

struct RulesView: View {
    @Environment(AppRouter.self) private var router
    @State private var expandedSection: String?

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack {
                Button {
                    router.navigate(to: .menu)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 36, height: 36)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Circle())
                }
                Spacer()
                Text("Rules Reference")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                Color.clear.frame(width: 36, height: 36)
            }
            .padding(.horizontal)
            .padding(.top, 8)

            ScrollView {
                VStack(spacing: 12) {
                    rulesSection(id: "overview", title: "Overview", icon: "info.circle.fill", content: """
                    Cuttle is a 2-player combat card game using a standard 52-card deck (no jokers). \
                    The goal is to be the first to accumulate 21 or more points in your layout.

                    The dealer deals 6 cards to themselves and 5 to the opponent. The non-dealer takes the first turn.
                    """)

                    rulesSection(id: "turns", title: "Turn Actions", icon: "arrow.clockwise", content: """
                    On your turn, perform exactly ONE action:
                    • Draw a card from the draw pile
                    • Play a point card
                    • Play a one-off effect card
                    • Play a permanent effect card

                    If the draw pile is empty, you may pass instead of drawing. Three consecutive passes ends the game in a draw.
                    """)

                    rulesSection(id: "points", title: "Point Cards (A-10)", icon: "plus.circle.fill", content: """
                    Any numbered card (A through 10) can be played face-up as a point card. Aces are worth 1, others their face value.

                    These cards stay in your layout and count toward your winning total.
                    """)

                    rulesSection(id: "scuttle", title: "Scuttling", icon: "xmark.circle.fill", content: """
                    Play a numbered card to destroy an opponent's point card. Your card must be:
                    • Higher rank, OR
                    • Same rank with a higher suit

                    Suit ranking: ♣ (low) < ♦ < ♥ < ♠ (high)

                    Both cards go to the scrap pile.
                    """)

                    rulesSection(id: "oneoff", title: "One-Off Effects", icon: "bolt.circle.fill", content: """
                    These are played and immediately discarded:

                    ACE: Scrap ALL point cards on the table (both players).

                    TWO: Scrap any one permanent on the table. Also can counter an opponent's one-off (the only card playable on opponent's turn).

                    THREE: Take any card from the scrap pile into your hand.

                    FOUR: Opponent discards 2 cards from their hand.

                    FIVE: Draw 2 cards from the draw pile.

                    SIX: Scrap ALL permanents on the table (both players).

                    SEVEN: Draw a card and play it immediately. If it can't be played, discard it.

                    NINE: Return any one permanent to its controller's hand.
                    """)

                    rulesSection(id: "permanents", title: "Permanent Effects", icon: "shield.circle.fill", content: """
                    These stay on the table with ongoing effects:

                    EIGHT (Glasses): Opponent plays with hand revealed. Placed sideways.

                    JACK: Transfer a point card. Placed on top of a point card — ownership changes. Multiple jacks can stack.

                    QUEEN: Protects all your cards (except queens) from single-target effects (2, 9, Jack). Does NOT protect against Aces, 6s, or scuttling.

                    KING: Reduces points needed to win:
                    0 Kings = 21 points
                    1 King = 14 points
                    2 Kings = 10 points
                    3 Kings = 7 points
                    4 Kings = 5 points
                    """)

                    rulesSection(id: "counter", title: "Countering", icon: "hand.raised.fill", content: """
                    When an opponent plays a one-off, you may counter with a 2 from your hand. Both cards go to scrap and the effect is cancelled.

                    A 2 can counter a 2! If your one-off is countered, you can play YOUR 2 to counter-counter.

                    Your Queen protects your one-offs from being countered by opponent's 2.
                    """)

                    rulesSection(id: "winning", title: "Winning", icon: "trophy.fill", content: """
                    Win by accumulating enough points in your layout (21 by default, reduced by Kings).

                    The game is a draw if:
                    • Three consecutive passes occur when the deck is empty
                    """)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
    }

    private func rulesSection(id: String, title: String, icon: String, content: String) -> some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.spring(duration: 0.3)) {
                    expandedSection = expandedSection == id ? nil : id
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: icon)
                        .font(.system(size: 18))
                        .foregroundStyle(Color.bioTeal)
                        .frame(width: 24)

                    Text(title)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Spacer()

                    Image(systemName: expandedSection == id ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.4))
                }
                .padding(16)
            }

            if expandedSection == id {
                Text(content)
                    .font(.system(size: 14, design: .rounded))
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .glassMorphism(cornerRadius: 12)
    }
}
