// GameBoardView.swift
// CuttleClash — Main game board layout

import SwiftUI

struct GameBoardView: View {
    @Bindable var vm: GameViewModel
    @Namespace private var cardNamespace
    @Environment(\.horizontalSizeClass) private var sizeClass
    
    // Dynamic card slot heights based on screen size
    private func cardSlotHeight(for screenHeight: CGFloat) -> CGFloat {
        // Card height (95) + vertical padding (8*2) + buffer = 115
        return CardDimensions.height + 20
    }
    
    private func handHeight(for screenHeight: CGFloat) -> CGFloat {
        // Hand needs more space for card lift animation and full card visibility
        min(screenHeight * 0.20, 160)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                VStack(spacing: 0) {
                    // Opponent area
                    opponentArea(width: geo.size.width)
                        .frame(height: geo.size.height * 0.32)

                    // Center: deck, scrap, status
                    centerArea(width: geo.size.width)
                        .frame(height: geo.size.height * 0.18)

                    // Player area
                    playerArea(width: geo.size.width)
                        .frame(maxHeight: .infinity)
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    Color.clear.frame(height: 35)
                }

                // Overlays
                if vm.showActionSheet, let card = vm.actionSheetCard {
                    Color.black.opacity(0.4)
                        .ignoresSafeArea()
                        .onTapGesture { vm.showActionSheet = false }

                    VStack {
                        Spacer()
                        CardActionSheet(
                            card: card,
                            gameState: vm.gameState,
                            onPlayPoint: { vm.playAsPointCard(card) },
                            onScuttle: { vm.initiateScuttle(card) },
                            onOneOff: { vm.initiateOneOff(card) },
                            onPermanent: {
                                if card.rank == .jack {
                                    vm.initiateJack(card)
                                } else {
                                    vm.playPermanent(card, target: .none)
                                }
                            },
                            onCancel: { vm.showActionSheet = false }
                        )
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                // Counter prompt
                if vm.showCounterPrompt {
                    counterPromptOverlay
                }

                // Four discard picker
                if vm.showFourDiscardPicker {
                    fourDiscardOverlay
                }
                
                // Scrap pile browser (for 3 one-off)
                if vm.showScrapPileBrowser {
                    scrapPileBrowserOverlay
                }

                // Seven choice
                if vm.showSevenChoice, let card = vm.sevenCard {
                    sevenChoiceOverlay(card: card)
                }

                // Pass & Play overlay (hot seat)
                if vm.showPassPlayOverlay {
                    passPlayOverlay
                }

                // Win screen
                if vm.showWinScreen {
                    WinScreenView(
                        winner: vm.winner,
                        isLocalWin: vm.winner == vm.localPlayerIndex,
                        onRematch: { vm.requestRematch() },
                        onMenu: {
                            // Navigate back would need router reference
                        }
                    )
                    .transition(.opacity)
                }

                // Particle burst
                if let pos = vm.particleBurstPosition {
                    ParticleBurstView(position: pos, color: .bioTeal)
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                                vm.particleBurstPosition = nil
                            }
                        }
                }
            }
        }
        .animation(.spring(duration: 0.4), value: vm.showActionSheet)
    }

    // MARK: - Opponent Area
    private func opponentArea(width: CGFloat) -> some View {
        VStack(spacing: 8) {
            // Opponent hand
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: -20) {
                    ForEach(vm.opponentPlayer.hand) { card in
                        if vm.canShowOpponentHand {
                            CardView(card: card)
                        } else {
                            CardBackView()
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 4)
            }
            .frame(height: cardSlotHeight(for: UIScreen.main.bounds.height))

            // Opponent layout
            HStack(spacing: 16) {
                // Permanents
                VStack(spacing: 4) {
                    Text("Permanents")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.4))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            ForEach(vm.opponentPlayer.permanents) { card in
                                CardView(card: card,
                                         isTargetable: isTargetable(card, owner: vm.localPlayerIndex.opponent)) {
                                    vm.tapPermanent(card, owner: vm.localPlayerIndex.opponent)
                                }
                                .rotationEffect(card.rank == .eight ? .degrees(90) : .zero)
                            }
                        }
                        .padding(.vertical, 10)
                    }
                    .frame(height: cardSlotHeight(for: UIScreen.main.bounds.height))
                    .clipped(antialiased: false)
                }

                // Point cards
                VStack(spacing: 4) {
                    HStack {
                        Text("Points")
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.4))
                        Spacer()
                        Text("\(vm.opponentPlayer.totalPoints)/\(vm.opponentPlayer.pointsNeededToWin)")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.bioRed)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            ForEach(vm.opponentPlayer.pointCards) { card in
                                CardView(card: card,
                                         isTargetable: isScuttleTarget(card)) {
                                    vm.tapOpponentPointCard(card)
                                }
                            }
                        }
                        .padding(.vertical, 10)
                    }
                    .frame(height: cardSlotHeight(for: UIScreen.main.bounds.height))
                    .clipped(antialiased: false)
                }
            }
            .padding(.horizontal, 12)
        }
    }

    // MARK: - Center Area
    private func centerArea(width: CGFloat) -> some View {
        HStack(spacing: 24) {
            // Draw pile
            VStack(spacing: 4) {
                ZStack {
                    if !vm.gameState.drawPile.isEmpty {
                        CardBackView()
                            .onTapGesture {
                                vm.drawCard()
                            }

                        Text("\(vm.gameState.drawPile.count)")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(6)
                            .background(Circle().fill(Color.oceanDeep))
                            .offset(x: 24, y: -34)
                    } else {
                        RoundedRectangle(cornerRadius: CardDimensions.cornerRadius)
                            .stroke(Color.white.opacity(0.1), style: StrokeStyle(lineWidth: 1, dash: [4]))
                            .frame(width: CardDimensions.width, height: CardDimensions.height)
                            .overlay(
                                Text("Empty")
                                    .font(.system(size: 12, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.3))
                            )
                    }
                }

                Text("Deck")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.4))
            }

            // Status
            VStack(spacing: 6) {
                Text(vm.statusMessage)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(vm.isLocalPlayerTurn ? Color.bioTeal : .white.opacity(0.7))
                    .multilineTextAlignment(.center)

                if vm.isAIThinking {
                    ProgressView()
                        .tint(Color.bioTeal)
                        .scaleEffect(0.8)
                }

                if vm.waitingForOpponent {
                    HStack(spacing: 4) {
                        ForEach(0..<3, id: \.self) { i in
                            Circle()
                                .fill(Color.bioTeal)
                                .frame(width: 6, height: 6)
                                .opacity(0.5)
                                .animation(
                                    .easeInOut(duration: 0.6)
                                    .repeatForever()
                                    .delay(Double(i) * 0.2),
                                    value: vm.waitingForOpponent
                                )
                        }
                    }
                }

                // Draw / Pass buttons
                if vm.isLocalPlayerTurn, case .waitingForAction = vm.gameState.phase {
                    HStack(spacing: 8) {
                        if vm.gameState.canDraw() {
                            Button("Draw") {
                                vm.drawCard()
                            }
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(OceanGradients.buttonPrimary)
                            .clipShape(Capsule())
                        }

                        if vm.gameState.canPass() {
                            Button("Pass") {
                                vm.pass()
                            }
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.7))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Capsule())
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)

            // Scrap pile
            VStack(spacing: 4) {
                ZStack {
                    if let topCard = vm.gameState.scrapPile.last {
                        CardView(card: topCard)
                    } else {
                        RoundedRectangle(cornerRadius: CardDimensions.cornerRadius)
                            .stroke(Color.white.opacity(0.1), style: StrokeStyle(lineWidth: 1, dash: [4]))
                            .frame(width: CardDimensions.width, height: CardDimensions.height)
                            .overlay(
                                Text("Empty")
                                    .font(.system(size: 12, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.3))
                            )
                    }

                    if vm.gameState.scrapPile.count > 0 {
                        Text("\(vm.gameState.scrapPile.count)")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(6)
                            .background(Circle().fill(Color.oceanDeep))
                            .offset(x: 24, y: -34)
                    }
                }

                Text("Scrap")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.4))
            }
        }
        .padding(.horizontal)
    }

    // MARK: - Player Area
    private func playerArea(width: CGFloat) -> some View {
        VStack(spacing: 8) {
            // Player layout
            HStack(spacing: 16) {
                // Point cards
                VStack(spacing: 4) {
                    HStack {
                        Text("Points")
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.4))
                        Spacer()
                        Text("\(vm.localPlayer.totalPoints)/\(vm.localPlayer.pointsNeededToWin)")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.bioGreen)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            ForEach(vm.localPlayer.pointCards) { card in
                                CardView(card: card, glowColor: .bioGreen)
                            }
                        }
                        .padding(.vertical, 10)
                    }
                    .frame(height: cardSlotHeight(for: UIScreen.main.bounds.height))
                    .clipped(antialiased: false)
                }

                // Permanents
                VStack(spacing: 4) {
                    Text("Permanents")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.4))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            ForEach(vm.localPlayer.permanents) { card in
                                CardView(card: card, glowColor: .bioPurple)
                                    .rotationEffect(card.rank == .eight ? .degrees(90) : .zero)
                            }
                        }
                        .padding(.vertical, 10)
                    }
                    .frame(height: cardSlotHeight(for: UIScreen.main.bounds.height))
                    .clipped(antialiased: false)
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 8)

            Divider()
                .overlay(Color.glassBorder)
                .padding(.horizontal)
                .padding(.bottom, 12)

            // Player hand
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: -10) {
                    ForEach(vm.localPlayer.hand.sorted(by: Card.displayOrder)) { card in
                        CardView(
                            card: card,
                            isSelected: vm.selectedCard == card,
                            glowColor: .bioTeal
                        ) {
                            vm.selectCardFromHand(card)
                        }

                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
            .frame(minHeight: handHeight(for: UIScreen.main.bounds.height))

            // Hand count
            HStack {
                Image(systemName: "hand.raised.fill")
                    .font(.system(size: 12))
                Text("\(vm.localPlayer.hand.count) cards")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
            }
            .foregroundStyle(.white.opacity(0.4))
        }
    }

    // MARK: - Counter Prompt
    private func oneOffDescription(_ card: Card) -> String {
        switch card.rank {
        case .two:
            return "Destroys a permanent"
        case .three:
            return "Retrieves a card from scrap pile"
        case .four:
            return "Forces you to discard 2 cards"
        case .five:
            return "Draws 2 cards"
        case .six:
            return "Destroys all your permanents"
        case .seven:
            return "Draws and plays cards"
        case .nine:
            return "Returns a permanent to owner's hand"
        default:
            return ""
        }
    }
    
    private var counterPromptOverlay: some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Text("Opponent played:")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.8))

                if case .waitingForCounter(let oneOff, _) = vm.gameState.phase {
                    VStack(spacing: 12) {
                        CardView(card: oneOff, isMini: false)
                            .glowingBorder(color: .bioRed, radius: 10, cornerRadius: CardDimensions.cornerRadius)
                        
                        Text(oneOff.fullName)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        
                        Text(oneOffDescription(oneOff))
                            .font(.system(size: 13, design: .rounded))
                            .foregroundStyle(.white.opacity(0.7))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                    }
                }
                
                Text("Counter with a 2?")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.top, 8)

                let twosInHand = vm.localPlayer.hand.filter { $0.rank == .two }
                
                if vm.showingCounterCardChoice && !twosInHand.isEmpty {
                    // Step 2: Select which 2 to use
                    VStack(spacing: 16) {
                        Text("Select which 2 to use:")
                            .font(.system(size: 14, design: .rounded))
                            .foregroundStyle(.white.opacity(0.8))
                        
                        HStack(spacing: 12) {
                            ForEach(twosInHand) { card in
                                VStack(spacing: 8) {
                                    CardView(card: card) {
                                        vm.counterWithTwo(card)
                                    }
                                    .glowingBorder(color: .bioTeal, radius: 8, cornerRadius: CardDimensions.cornerRadius)
                                    
                                    Text(card.suit.symbol)
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(Color.bioTeal)
                                }
                            }
                        }
                        
                        Button("Cancel") {
                            vm.showingCounterCardChoice = false
                        }
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.6))
                    }
                } else {
                    // Step 1: Yes or No choice
                    HStack(spacing: 16) {
                        Button("Yes, Counter") {
                            if twosInHand.count == 1 {
                                // If only one 2, use it immediately
                                vm.counterWithTwo(twosInHand[0])
                            } else {
                                // Show card selection
                                vm.showingCounterCardChoice = true
                            }
                        }
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(OceanGradients.buttonPrimary)
                        .clipShape(Capsule())
                        .glowingBorder(color: .bioTeal, radius: 8, cornerRadius: 20)
                        
                        Button("No, Let it Resolve") {
                            vm.declineCounter()
                        }
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.1))
                        .clipShape(Capsule())
                    }
                }
            }
            .padding(30)
            .glassMorphism(cornerRadius: 20)
        }
    }

    // MARK: - Four Discard Overlay
    @State private var fourDiscardSelection: Set<UUID> = []

    private var fourDiscardOverlay: some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Text("Discard \(vm.fourDiscardCount) card(s)")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(vm.localPlayer.hand) { card in
                            CardView(
                                card: card,
                                isSelected: fourDiscardSelection.contains(card.id),
                                glowColor: .bioRed
                            ) {
                                if fourDiscardSelection.contains(card.id) {
                                    fourDiscardSelection.remove(card.id)
                                } else if fourDiscardSelection.count < vm.fourDiscardCount {
                                    fourDiscardSelection.insert(card.id)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                Button("Confirm Discard") {
                    let cards = vm.localPlayer.hand.filter { fourDiscardSelection.contains($0.id) }
                    vm.submitFourDiscard(cards)
                    fourDiscardSelection.removeAll()
                }
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(fourDiscardSelection.count == vm.fourDiscardCount ?
                           OceanGradients.buttonPrimary : LinearGradient(colors: [.gray], startPoint: .top, endPoint: .bottom))
                .clipShape(Capsule())
                .disabled(fourDiscardSelection.count != vm.fourDiscardCount)
            }
            .padding(20)
            .glassMorphism(cornerRadius: 20)
        }
    }

    // MARK: - Seven Choice Overlay
    private func sevenChoiceOverlay(card: Card) -> some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Text("Seven Effect — Play this card!")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                CardView(card: card)

                VStack(spacing: 8) {
                    if card.rank.canBePointCard {
                        Button("Play as Point Card (+\(card.pointValue))") {
                            vm.resolveSevenPlay(.playAsPoint(card: card))
                        }
                        .buttonStyle(OceanButtonStyle(color: .bioGreen))
                    }

                    if card.rank.canBePermanent {
                        Button("Play as Permanent") {
                            vm.resolveSevenPlay(.playPermanent(card: card, target: .none))
                        }
                        .buttonStyle(OceanButtonStyle(color: .bioPurple))
                    }

                    if card.rank.canBeOneOff {
                        Button("Play as One-Off") {
                            vm.resolveSevenPlay(.oneOff(card: card, target: .none))
                        }
                        .buttonStyle(OceanButtonStyle(color: .bioTeal))
                    }

                    Button("Discard") {
                        vm.resolveSevenPlay(.discard(card: card))
                    }
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
                }
            }
            .padding(24)
            .glassMorphism(cornerRadius: 20)
        }
    }

    // MARK: - Pass & Play Overlay
    private var passPlayOverlay: some View {
        ZStack {
            Color.oceanAbyss.opacity(0.95)
                .ignoresSafeArea()

            VStack(spacing: 24) {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 48))
                    .foregroundStyle(Color.bioTeal)

                Text("Pass to \(vm.passPlayPlayerName)")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text("Hand the device to your opponent")
                    .font(.system(size: 16, design: .rounded))
                    .foregroundStyle(.white.opacity(0.6))

                Button("Ready") {
                    vm.confirmPassPlay()
                }
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 40)
                .padding(.vertical, 14)
                .background(OceanGradients.buttonPrimary)
                .clipShape(Capsule())
            }
        }
    }

    // MARK: - Targeting Helpers
    private func isScuttleTarget(_ card: Card) -> Bool {
        if case .scuttleTarget(let attacker) = vm.targetingMode {
            return attacker.canScuttle(card)
        }
        return false
    }

    private func isTargetable(_ card: Card, owner: PlayerIndex) -> Bool {
        switch vm.targetingMode {
        case .twoTarget:
            return true // Any permanent can be targeted by 2
        case .nineTarget:
            return true // Any permanent can be targeted by 9
        case .jackTarget:
            return card.rank.canBePointCard
        default:
            return false
        }
    }
    
    // MARK: - Scrap Pile Browser Overlay
    private var scrapPileBrowserOverlay: some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()
                .onTapGesture {
                    vm.showScrapPileBrowser = false
                    vm.actionSheetCard = nil
                }
            
            VStack(spacing: 20) {
                Text("Select a card from the Scrap Pile")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                
                if vm.gameState.scrapPile.isEmpty {
                    Text("Scrap pile is empty")
                        .font(.system(size: 16, design: .rounded))
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(40)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(vm.gameState.scrapPile) { card in
                                CardView(
                                    card: card,
                                    isMini: false,
                                    glowColor: .bioTeal
                                ) {
                                    if let threeCard = vm.actionSheetCard {
                                        vm.playOneOff(threeCard, target: .scrapPileCard(card))
                                        vm.showScrapPileBrowser = false
                                        vm.actionSheetCard = nil
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    .frame(height: 120)
                }
                
                Button("Cancel") {
                    vm.showScrapPileBrowser = false
                    vm.actionSheetCard = nil
                }
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(LinearGradient(colors: [.gray], startPoint: .top, endPoint: .bottom))
                .clipShape(Capsule())
            }
            .padding(20)
            .glassMorphism(cornerRadius: 20)
        }
        .transition(.opacity)
    }
}

// MARK: - Ocean Button Style
struct OceanButtonStyle: ButtonStyle {
    var color: Color = .bioTeal

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(
                LinearGradient(
                    colors: [color, color.opacity(0.7)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .clipShape(Capsule())
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
    }
}
