import SwiftUI
import Observation

// MARK: - 白噪音 ViewModel

@MainActor
@Observable
final class WhiteNoiseViewModel {

    private let audioService: AudioService

    var volumes: [WhiteNoiseType: Float] = [:]
    var activeTracks: Set<WhiteNoiseType> = []
    var isPlaying: Bool = false

    init(audioService: AudioService) {
        self.audioService = audioService
        // 初始化默认音量
        for type in WhiteNoiseType.allCases {
            volumes[type] = 0.5
        }
    }

    func toggleTrack(_ type: WhiteNoiseType) {
        if activeTracks.contains(type) {
            audioService.stop(type)
        } else {
            audioService.play(type, volume: volumes[type] ?? 0.5)
        }
        syncState()
    }

    func setVolume(_ volume: Float, for type: WhiteNoiseType) {
        audioService.setVolume(volume, for: type)
        volumes[type] = volume
    }

    func stopAll() {
        audioService.stopAll()
        syncState()
    }

    private func syncState() {
        activeTracks = audioService.activeTracks
        isPlaying = !activeTracks.isEmpty
    }
}
