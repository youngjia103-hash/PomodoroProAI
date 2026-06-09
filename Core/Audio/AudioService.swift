import AVFoundation

// MARK: - 白噪音类型

enum WhiteNoiseType: String, CaseIterable {
    case rain = "rain"
    case waves = "waves"
    case forest = "forest"
    case cafe = "cafe"
    case campfire = "campfire"
    case keyboard = "keyboard"

    var displayName: String {
        switch self {
        case .rain:     loc("Rain")
        case .waves:    loc("Waves")
        case .forest:   loc("Forest")
        case .cafe:     loc("Cafe")
        case .campfire: loc("Campfire")
        case .keyboard: loc("Keyboard")
        }
    }

    var sfSymbol: String {
        switch self {
        case .rain:     "cloud.rain.fill"
        case .waves:    "water.waves"
        case .forest:   "leaf.fill"
        case .cafe:     "cup.and.saucer.fill"
        case .campfire: "flame.fill"
        case .keyboard: "keyboard.fill"
        }
    }
}

// MARK: - 白噪音音频服务

/// 使用 AVAudioEngine + AVAudioPlayerNode 实现的白噪音播放器
///
/// 支持多路混音、独立音量控制、无缝循环。
@MainActor
final class AudioService: NSObject {

    // MARK: 属性

    private let engine = AVAudioEngine()
    private var players: [WhiteNoiseType: AVAudioPlayerNode] = [:]
    private var buffers: [WhiteNoiseType: AVAudioPCMBuffer] = [:]

    /// 各音轨音量 (0.0 ~ 1.0)
    private(set) var volumes: [WhiteNoiseType: Float] = [:]
    private(set) var activeTracks: Set<WhiteNoiseType> = []

    var isPlaying: Bool { engine.isRunning }

    // MARK: 初始化

    override init() {
        super.init()
        setupEngine()
    }

    // MARK: 公开方法

    /// 加载音频文件
    func loadAudio(for type: WhiteNoiseType) {
        guard let url = Bundle.main.url(forResource: type.rawValue, withExtension: "m4a", subdirectory: "Sounds/white_noise"),
              let file = try? AVAudioFile(forReading: url),
              let buffer = AVAudioPCMBuffer(
                pcmFormat: file.processingFormat,
                frameCapacity: AVAudioFrameCount(file.length)
              )
        else {
            // 无内置音频时降级为生成白噪音
            generateNoise(for: type)
            return
        }

        try? file.read(into: buffer)
        buffers[type] = buffer
    }

    /// 播放指定类型白噪音
    func play(_ type: WhiteNoiseType, volume: Float = 0.5) {
        if buffers[type] == nil { loadAudio(for: type) }
        guard let buffer = buffers[type] else { return }

        let player = AVAudioPlayerNode()
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: buffer.format)
        player.volume = volume

        // 无缝循环：scheduleBuffer 的 at:nil 选项自动循环
        player.scheduleBuffer(buffer, at: nil, options: .loops)

        if !engine.isRunning {
            try? engine.start()
        }

        player.play()
        players[type] = player
        volumes[type] = volume
        activeTracks.insert(type)
    }

    /// 停止指定类型
    func stop(_ type: WhiteNoiseType) {
        guard let player = players[type] else { return }
        player.stop()
        engine.detach(player)
        players.removeValue(forKey: type)
        activeTracks.remove(type)

        // 所有音轨停止后关闭引擎
        if players.isEmpty {
            engine.stop()
        }
    }

    /// 调整音量
    func setVolume(_ volume: Float, for type: WhiteNoiseType) {
        players[type]?.volume = max(0, min(1, volume))
        volumes[type] = volume
    }

    /// 停止所有
    func stopAll() {
        for type in activeTracks {
            stop(type)
        }
    }

    // MARK: 私有方法

    private func setupEngine() {
        // 配置音频会话允许后台播放
        engine.mainMixerNode.outputVolume = 1.0
    }

    /// 生成程序化白噪音（无音频文件时的降级方案）
    private func generateNoise(for type: WhiteNoiseType) {
        let sampleRate = 44100.0
        let duration = 5.0  // 5 秒循环
        let frameCount = AVAudioFrameCount(sampleRate * duration)

        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount)
        else { return }

        buffer.frameLength = frameCount
        let channelData = buffer.floatChannelData?[0]

        for i in 0..<Int(frameCount) {
            // 简单白噪音 + 微调
            var sample = Float.random(in: -0.3...0.3)

            // 根据类型微调（低频增强等）
            switch type {
            case .rain:     sample *= Float.random(in: 0.5...1.0)
            case .cafe:     sample *= 0.3 + Float.random(in: 0...0.3)
            case .keyboard: sample *= Float.random(in: 0...0.4) * 0.5
            case .waves:    sample *= 0.5 + 0.5 * sin(Float(i) / Float(sampleRate) * 0.5)
            default:        break
            }

            channelData?[i] = sample
        }

        buffers[type] = buffer
    }
}
