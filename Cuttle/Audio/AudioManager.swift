// AudioManager.swift
// CuttleClash

import AVFoundation
import Observation

@Observable
final class AudioManager: @unchecked Sendable {
    static let shared = AudioManager()

    private var players: [String: AVAudioPlayer] = [:]
    var isMuted: Bool = false
    var volume: Float = 0.7

    private init() {
        configureAudioSession()
    }

    private func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Audio session error: \(error)")
        }
    }

    /// Play a named sound effect. In production, replace with real audio files.
    /// Supported names: shuffle, cardPlay, cardDraw, scuttle, oneOff, permanent,
    /// counter, win, lose, draw, menuTap, menuSelect
    func play(_ soundName: String) {
        guard !isMuted else { return }

        // Try to find the sound file in the bundle
        if let url = Bundle.main.url(forResource: soundName, withExtension: "wav")
            ?? Bundle.main.url(forResource: soundName, withExtension: "mp3")
            ?? Bundle.main.url(forResource: soundName, withExtension: "m4a") {
            do {
                let player = try AVAudioPlayer(contentsOf: url)
                player.volume = volume
                player.prepareToPlay()
                player.play()
                players[soundName] = player
            } catch {
                // Sound file exists but failed to play
                print("Failed to play \(soundName): \(error)")
            }
        } else {
            // No sound file found - this is expected in development
            // Placeholder: generate a system sound as feedback
            playSystemSound(for: soundName)
        }
    }

    private func playSystemSound(for name: String) {
        // Use system sounds as placeholders
        let soundID: SystemSoundID
        switch name {
        case "shuffle": soundID = 1004
        case "cardPlay", "cardDraw": soundID = 1104
        case "scuttle": soundID = 1105
        case "oneOff": soundID = 1106
        case "permanent": soundID = 1107
        case "counter": soundID = 1108
        case "win": soundID = 1025
        case "lose": soundID = 1073
        case "menuTap": soundID = 1104
        default: soundID = 1104
        }
        AudioServicesPlaySystemSound(soundID)
    }

    func stopAll() {
        players.values.forEach { $0.stop() }
        players.removeAll()
    }
}
