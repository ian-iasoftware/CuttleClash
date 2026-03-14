// GameContainerView.swift
// CuttleClash — Container that manages game lifecycle

import SwiftUI

struct GameContainerView: View {
    let mode: GameMode
    let namespace: Namespace.ID

    @Environment(AppRouter.self) private var router
    @Environment(GameCenterManager.self) private var gameCenterManager
    @State private var vm: GameViewModel
    @State private var showSettings = false
    @State private var themeManager = ThemeManager.shared

    init(mode: GameMode, namespace: Namespace.ID) {
        self.mode = mode
        self.namespace = namespace
        self._vm = State(initialValue: GameViewModel(mode: mode))
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            topBar
                .padding(.horizontal)
                .padding(.top, 8)

            // Game board
            GameBoardView(vm: vm)
        }
        .onAppear {
            if mode == .gameCenterOnline {
                vm.gameCenterManager = gameCenterManager
                vm.setupMultiplayerCallbacks()
                gameCenterManager.startMatchmaking()
            } else if mode == .multipeerLocal {
                vm.setupMultiplayerCallbacks()
            }
        }
        .onDisappear {
            if mode == .gameCenterOnline {
                gameCenterManager.disconnect()
            }
            vm.multipeerManager?.disconnect()
        }
        .sheet(isPresented: $showSettings) {
            settingsSheet
        }
    }

    // MARK: - Top Bar
    private var topBar: some View {
        HStack {
            Button {
                HapticManager.selection()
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

            // Mode indicator
            HStack(spacing: 6) {
                Image(systemName: modeIcon)
                    .font(.system(size: 12))
                Text(modeTitle)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(Color.bioTeal)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .glassMorphism(cornerRadius: 12)

            Spacer()

            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.08))
                    .clipShape(Circle())
            }
        }
    }

    private var modeIcon: String {
        switch mode {
        case .soloAI: return "cpu"
        case .hotSeat: return "person.2.fill"
        case .gameCenterOnline: return "globe"
        case .multipeerLocal: return "wifi"
        }
    }

    private var modeTitle: String {
        switch mode {
        case .soloAI: return "vs AI"
        case .hotSeat: return "Hot Seat"
        case .gameCenterOnline: return "Online"
        case .multipeerLocal: return "Local"
        }
    }

    // MARK: - Settings Sheet
    private var settingsSheet: some View {
        NavigationStack {
            List {
                Section("Theme") {
                    Picker("Ocean Theme", selection: $themeManager.currentTheme) {
                        ForEach(OceanTheme.allCases) { theme in
                            HStack {
                                Image(systemName: theme.cardBackIcon)
                                    .foregroundStyle(theme.primaryAccent)
                                Text(theme.displayName)
                            }
                            .tag(theme)
                        }
                    }
                    .pickerStyle(.inline)
                    
                    Text(themeManager.currentTheme.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Section("Sound") {
                    Toggle("Sound Effects", isOn: Binding(
                        get: { !AudioManager.shared.isMuted },
                        set: { AudioManager.shared.isMuted = !$0 }
                    ))
                }

                Section("Game") {
                    Button("Forfeit Game") {
                        showSettings = false
                        router.navigate(to: .menu)
                    }
                    .foregroundStyle(.red)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { showSettings = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
