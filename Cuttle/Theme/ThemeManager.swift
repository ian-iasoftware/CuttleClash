// ThemeManager.swift
// CuttleClash — Theme management system

import SwiftUI

enum OceanTheme: String, CaseIterable, Identifiable, Codable {
    case atlantis = "Atlantis"
    case mediterrano = "Mediterrano"
    case phuket = "Phuket"
    case copa = "Copa"
    case zanzibar = "Zanzibar"
    case padre = "Padre"
    
    var id: String { rawValue }
    
    var displayName: String { rawValue }
    
    var description: String {
        switch self {
        case .atlantis:
            return "Deep ocean bioluminescence"
        case .mediterrano:
            return "Corsican coastal vibes"
        case .phuket:
            return "Vietnam ocean paradise"
        case .copa:
            return "Rio beach carnival energy"
        case .zanzibar:
            return "African ocean sunset"
        case .padre:
            return "South Padre Island Gulf"
        }
    }
    
    // Background colors
    var backgroundColors: [Color] {
        switch self {
        case .atlantis:
            return [
                Color(red: 0.01, green: 0.02, blue: 0.08),
                Color(red: 0.02, green: 0.05, blue: 0.15),
                Color(red: 0.03, green: 0.08, blue: 0.18),
                Color(red: 0.02, green: 0.04, blue: 0.12)
            ]
        case .mediterrano:
            return [
                Color(red: 0.02, green: 0.12, blue: 0.18),
                Color(red: 0.05, green: 0.18, blue: 0.25),
                Color(red: 0.08, green: 0.22, blue: 0.30),
                Color(red: 0.06, green: 0.15, blue: 0.22)
            ]
        case .phuket:
            return [
                Color(red: 0.00, green: 0.15, blue: 0.15),
                Color(red: 0.02, green: 0.20, blue: 0.18),
                Color(red: 0.04, green: 0.25, blue: 0.22),
                Color(red: 0.03, green: 0.18, blue: 0.20)
            ]
        case .copa:
            return [
                Color(red: 0.02, green: 0.10, blue: 0.20),
                Color(red: 0.05, green: 0.15, blue: 0.28),
                Color(red: 0.08, green: 0.20, blue: 0.35),
                Color(red: 0.06, green: 0.12, blue: 0.25)
            ]
        case .zanzibar:
            return [
                Color(red: 0.08, green: 0.05, blue: 0.12),
                Color(red: 0.12, green: 0.08, blue: 0.18),
                Color(red: 0.15, green: 0.10, blue: 0.22),
                Color(red: 0.10, green: 0.06, blue: 0.15)
            ]
        case .padre:
            return [
                Color(red: 0.02, green: 0.12, blue: 0.15),
                Color(red: 0.04, green: 0.18, blue: 0.20),
                Color(red: 0.06, green: 0.22, blue: 0.25),
                Color(red: 0.05, green: 0.15, blue: 0.18)
            ]
        }
    }
    
    // Card back gradient colors
    var cardBackColors: [Color] {
        switch self {
        case .atlantis:
            return [
                Color(red: 0.15, green: 0.1, blue: 0.35),
                Color(red: 0.05, green: 0.1, blue: 0.25)
            ]
        case .mediterrano:
            return [
                Color(red: 0.12, green: 0.25, blue: 0.40),
                Color(red: 0.08, green: 0.18, blue: 0.32)
            ]
        case .phuket:
            return [
                Color(red: 0.08, green: 0.30, blue: 0.28),
                Color(red: 0.05, green: 0.22, blue: 0.20)
            ]
        case .copa:
            return [
                Color(red: 0.95, green: 0.75, blue: 0.10),
                Color(red: 0.15, green: 0.55, blue: 0.85)
            ]
        case .zanzibar:
            return [
                Color(red: 0.90, green: 0.35, blue: 0.20),
                Color(red: 0.45, green: 0.15, blue: 0.35)
            ]
        case .padre:
            return [
                Color(red: 0.85, green: 0.65, blue: 0.45),
                Color(red: 0.12, green: 0.45, blue: 0.55)
            ]
        }
    }
    
    // Card back pattern colors
    var cardBackPatternColors: [Color] {
        switch self {
        case .atlantis:
            return [
                Color(red: 0.58, green: 0.30, blue: 0.95).opacity(0.4),
                Color(red: 0.0, green: 0.85, blue: 0.82).opacity(0.3)
            ]
        case .mediterrano:
            return [
                Color(red: 0.95, green: 0.65, blue: 0.30).opacity(0.4),
                Color(red: 0.30, green: 0.70, blue: 0.90).opacity(0.35)
            ]
        case .phuket:
            return [
                Color(red: 0.95, green: 0.75, blue: 0.25).opacity(0.4),
                Color(red: 0.25, green: 0.85, blue: 0.65).opacity(0.35)
            ]
        case .copa:
            return [
                Color(red: 1.0, green: 0.90, blue: 0.20).opacity(0.5),
                Color(red: 0.20, green: 0.75, blue: 1.0).opacity(0.4)
            ]
        case .zanzibar:
            return [
                Color(red: 0.95, green: 0.50, blue: 0.30).opacity(0.5),
                Color(red: 0.70, green: 0.30, blue: 0.60).opacity(0.4)
            ]
        case .padre:
            return [
                Color(red: 0.95, green: 0.80, blue: 0.60).opacity(0.5),
                Color(red: 0.30, green: 0.65, blue: 0.75).opacity(0.4)
            ]
        }
    }
    
    // Card back icon
    var cardBackIcon: String {
        switch self {
        case .atlantis:
            return "water.waves"
        case .mediterrano:
            return "sailboat.fill"
        case .phuket:
            return "fossil.shell.fill"
        case .copa:
            return "beach.umbrella.fill"
        case .zanzibar:
            return "sun.max.fill"
        case .padre:
            return "figure.surfing"
        }
    }
    
    // Primary accent colors
    var primaryAccent: Color {
        switch self {
        case .atlantis:
            return Color(red: 0.0, green: 0.85, blue: 0.82) // bioTeal
        case .mediterrano:
            return Color(red: 0.30, green: 0.70, blue: 0.95) // Mediterranean blue
        case .phuket:
            return Color(red: 0.25, green: 0.85, blue: 0.65) // Tropical turquoise
        case .copa:
            return Color(red: 1.0, green: 0.90, blue: 0.10) // Carnival gold
        case .zanzibar:
            return Color(red: 0.95, green: 0.50, blue: 0.25) // Sunset orange
        case .padre:
            return Color(red: 0.30, green: 0.75, blue: 0.80) // Gulf turquoise
        }
    }
    
    // Secondary accent colors
    var secondaryAccent: Color {
        switch self {
        case .atlantis:
            return Color(red: 0.58, green: 0.30, blue: 0.95) // bioPurple
        case .mediterrano:
            return Color(red: 0.95, green: 0.65, blue: 0.30) // Corsican orange
        case .phuket:
            return Color(red: 0.95, green: 0.75, blue: 0.25) // Golden sand
        case .copa:
            return Color(red: 0.20, green: 0.75, blue: 1.0) // Rio blue
        case .zanzibar:
            return Color(red: 0.65, green: 0.25, blue: 0.55) // African violet
        case .padre:
            return Color(red: 0.90, green: 0.70, blue: 0.45) // Texas sand
        }
    }
    
    // Caustic light colors
    var causticColors: [Color] {
        switch self {
        case .atlantis:
            return [
                Color(red: 0.0, green: 0.7, blue: 0.8).opacity(0.4),
                Color(red: 0.3, green: 0.5, blue: 0.9).opacity(0.2)
            ]
        case .mediterrano:
            return [
                Color(red: 0.3, green: 0.7, blue: 0.95).opacity(0.5),
                Color(red: 0.95, green: 0.70, blue: 0.40).opacity(0.3)
            ]
        case .phuket:
            return [
                Color(red: 0.2, green: 0.85, blue: 0.7).opacity(0.5),
                Color(red: 0.95, green: 0.80, blue: 0.35).opacity(0.3)
            ]
        case .copa:
            return [
                Color(red: 1.0, green: 0.85, blue: 0.15).opacity(0.5),
                Color(red: 0.25, green: 0.80, blue: 1.0).opacity(0.4)
            ]
        case .zanzibar:
            return [
                Color(red: 0.95, green: 0.55, blue: 0.30).opacity(0.5),
                Color(red: 0.75, green: 0.35, blue: 0.65).opacity(0.4)
            ]
        case .padre:
            return [
                Color(red: 0.35, green: 0.80, blue: 0.85).opacity(0.5),
                Color(red: 0.95, green: 0.75, blue: 0.50).opacity(0.4)
            ]
        }
    }
    
    // Particle colors
    var particleColors: [Color] {
        switch self {
        case .atlantis:
            return [
                Color(red: 0.0, green: 0.85, blue: 0.82),
                Color(red: 0.58, green: 0.30, blue: 0.95),
                Color(red: 0.3, green: 0.7, blue: 1.0),
                Color(red: 1.0, green: 0.84, blue: 0.20)
            ]
        case .mediterrano:
            return [
                Color(red: 0.30, green: 0.70, blue: 0.95),
                Color(red: 0.95, green: 0.65, blue: 0.30),
                Color(red: 0.40, green: 0.85, blue: 1.0),
                Color(red: 1.0, green: 0.90, blue: 0.60)
            ]
        case .phuket:
            return [
                Color(red: 0.25, green: 0.85, blue: 0.65),
                Color(red: 0.95, green: 0.75, blue: 0.25),
                Color(red: 0.35, green: 0.90, blue: 0.75),
                Color(red: 1.0, green: 0.85, blue: 0.40)
            ]
        case .copa:
            return [
                Color(red: 1.0, green: 0.90, blue: 0.10),
                Color(red: 0.20, green: 0.75, blue: 1.0),
                Color(red: 1.0, green: 0.60, blue: 0.85),
                Color(red: 0.40, green: 0.95, blue: 0.70)
            ]
        case .zanzibar:
            return [
                Color(red: 0.95, green: 0.50, blue: 0.25),
                Color(red: 0.65, green: 0.25, blue: 0.55),
                Color(red: 0.95, green: 0.75, blue: 0.35),
                Color(red: 0.80, green: 0.40, blue: 0.70)
            ]
        case .padre:
            return [
                Color(red: 0.30, green: 0.75, blue: 0.80),
                Color(red: 0.90, green: 0.70, blue: 0.45),
                Color(red: 0.50, green: 0.85, blue: 0.90),
                Color(red: 0.95, green: 0.80, blue: 0.55)
            ]
        }
    }
}

@Observable
class ThemeManager {
    static let shared = ThemeManager()
    
    var currentTheme: OceanTheme {
        didSet {
            saveTheme()
        }
    }
    
    private init() {
        if let savedTheme = UserDefaults.standard.string(forKey: "selectedTheme"),
           let theme = OceanTheme(rawValue: savedTheme) {
            currentTheme = theme
        } else {
            currentTheme = .atlantis
        }
    }
    
    private func saveTheme() {
        UserDefaults.standard.set(currentTheme.rawValue, forKey: "selectedTheme")
    }
}
