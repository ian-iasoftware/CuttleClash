// TutorialView.swift
// CuttleClash — Interactive tutorial with step-by-step lessons

import SwiftUI

struct TutorialView: View {
    let namespace: Namespace.ID
    @Environment(AppRouter.self) private var router
    @State private var currentStep = 0
    @State private var showDetail = false

    private let steps: [TutorialStep] = [
        TutorialStep(
            title: "Welcome to Cuttle",
            icon: "water.waves",
            description: "Cuttle is a 2-player combat card game using a standard 52-card deck. Be the first to accumulate 21 or more points!",
            detail: "The dealer gets 6 cards, the opponent gets 5. The non-dealer goes first.",
            exampleCards: [
                Card(rank: .five, suit: .hearts),
                Card(rank: .ten, suit: .spades),
                Card(rank: .king, suit: .diamonds)
            ]
        ),
        TutorialStep(
            title: "Point Cards",
            icon: "plus.circle.fill",
            description: "Play any numbered card (A-10) face-up as a point card. Aces = 1 point, others = face value.",
            detail: "These cards stay in your layout and count toward your 21-point goal.",
            exampleCards: [
                Card(rank: .ace, suit: .clubs),
                Card(rank: .seven, suit: .hearts),
                Card(rank: .ten, suit: .spades)
            ]
        ),
        TutorialStep(
            title: "Scuttling",
            icon: "xmark.circle.fill",
            description: "Play a numbered card ON TOP of an opponent's point card to destroy both. Your card must be higher rank, or same rank with higher suit.",
            detail: "Suit order: ♣ < ♦ < ♥ < ♠. So 7♦ can scuttle 7♣ or 6♥, but NOT 7♥.",
            exampleCards: [
                Card(rank: .seven, suit: .diamonds),
                Card(rank: .six, suit: .hearts)
            ]
        ),
        TutorialStep(
            title: "One-Off Effects",
            icon: "bolt.circle.fill",
            description: "Play A, 2, 3, 4, 5, 6, 7, or 9 for a one-time effect. The card goes to the scrap pile.",
            detail: """
            A: Scrap ALL point cards
            2: Destroy a permanent / counter a one-off
            3: Take a card from scrap pile
            4: Opponent discards 2 cards
            5: Draw 2 cards
            6: Scrap ALL permanents
            7: Draw and play immediately
            9: Return a permanent to hand
            """,
            exampleCards: [
                Card(rank: .ace, suit: .spades),
                Card(rank: .four, suit: .hearts),
                Card(rank: .six, suit: .diamonds)
            ]
        ),
        TutorialStep(
            title: "The Counter (2)",
            icon: "shield.fill",
            description: "When your opponent plays a one-off, you can counter with a 2! Both the 2 and the one-off go to scrap.",
            detail: "You can counter a counter! If opponent blocks your one-off with a 2, you can play YOUR 2 to block theirs. Your queen protects against countering.",
            exampleCards: [
                Card(rank: .two, suit: .hearts),
                Card(rank: .two, suit: .spades)
            ]
        ),
        TutorialStep(
            title: "Permanents: 8, J, Q, K",
            icon: "shield.circle.fill",
            description: "These stay on the table with ongoing effects.",
            detail: """
            8 (Glasses): Opponent plays with hand revealed
            Jack: Steal an opponent's point card
            Queen: Protect your cards from single-target effects
            King: Reduce points needed to win:
              1 King = 14 pts, 2 = 10, 3 = 7, 4 = 5
            """,
            exampleCards: [
                Card(rank: .eight, suit: .clubs),
                Card(rank: .jack, suit: .hearts),
                Card(rank: .queen, suit: .spades),
                Card(rank: .king, suit: .diamonds)
            ]
        ),
        TutorialStep(
            title: "Winning the Game",
            icon: "trophy.fill",
            description: "First player to reach 21+ points in their layout wins! Kings reduce this threshold.",
            detail: "If the deck runs out, players may pass. Three consecutive passes = draw (no winner).",
            exampleCards: [
                Card(rank: .ten, suit: .spades),
                Card(rank: .nine, suit: .hearts),
                Card(rank: .king, suit: .clubs)
            ]
        ),
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack {
                Button {
                    router.navigate(to: .menu)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 36, height: 36)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Circle())
                }

                Spacer()

                Text("Tutorial")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Spacer()

                Text("\(currentStep + 1)/\(steps.count)")
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color.bioTeal)
            }
            .padding(.horizontal)
            .padding(.top, 8)

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 3)

                    Rectangle()
                        .fill(
                            LinearGradient(colors: [.bioTeal, .bioPurple],
                                         startPoint: .leading, endPoint: .trailing)
                        )
                        .frame(width: geo.size.width * CGFloat(currentStep + 1) / CGFloat(steps.count), height: 3)
                        .animation(.spring(duration: 0.4), value: currentStep)
                }
            }
            .frame(height: 3)
            .padding(.horizontal)
            .padding(.top, 12)

            // Content
            TabView(selection: $currentStep) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    tutorialStepView(step)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            // Navigation
            HStack(spacing: 20) {
                Button {
                    withAnimation { currentStep = max(0, currentStep - 1) }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white.opacity(currentStep > 0 ? 0.7 : 0.2))
                        .frame(width: 44, height: 44)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Circle())
                }
                .disabled(currentStep == 0)

                if currentStep < steps.count - 1 {
                    Button {
                        withAnimation { currentStep += 1 }
                    } label: {
                        HStack {
                            Text("Next")
                            Image(systemName: "chevron.right")
                        }
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 12)
                        .background(OceanGradients.buttonPrimary)
                        .clipShape(Capsule())
                    }
                } else {
                    Button {
                        router.navigate(to: .game(mode: .soloAI))
                    } label: {
                        HStack {
                            Text("Start Playing!")
                            Image(systemName: "play.fill")
                        }
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 12)
                        .background(
                            LinearGradient(colors: [.bioGreen, .bioTeal],
                                         startPoint: .leading, endPoint: .trailing)
                        )
                        .clipShape(Capsule())
                    }
                }

                Button {
                    withAnimation { currentStep = min(steps.count - 1, currentStep + 1) }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white.opacity(currentStep < steps.count - 1 ? 0.7 : 0.2))
                        .frame(width: 44, height: 44)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Circle())
                }
                .disabled(currentStep >= steps.count - 1)
            }
            .padding(.bottom, 30)
        }
    }

    private func tutorialStepView(_ step: TutorialStep) -> some View {
        ScrollView {
            VStack(spacing: 24) {
                // Icon
                Image(systemName: step.icon)
                    .font(.system(size: 48))
                    .foregroundStyle(
                        LinearGradient(colors: [.bioTeal, .bioPurple],
                                     startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .shadow(color: .bioTeal.opacity(0.3), radius: 10)
                    .padding(.top, 20)

                // Title
                Text(step.title)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                // Description
                Text(step.description)
                    .font(.system(size: 16, design: .rounded))
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                // Example cards
                HStack(spacing: 8) {
                    ForEach(step.exampleCards) { card in
                        CardView(card: card, isMini: false)
                    }
                }
                .padding(.vertical, 8)

                // Detail
                Text(step.detail)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundStyle(Color.bioTeal.opacity(0.8))
                    .multilineTextAlignment(.leading)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassMorphism(cornerRadius: 12)
                    .padding(.horizontal, 24)

                Spacer(minLength: 40)
            }
        }
    }
}

struct TutorialStep {
    let title: String
    let icon: String
    let description: String
    let detail: String
    let exampleCards: [Card]
}
