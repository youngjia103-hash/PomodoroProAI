import SwiftUI

// MARK: - 白噪音控制面板

struct WhiteNoiseView: View {
    @Environment(WhiteNoiseViewModel.self) private var viewModel

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible()),
    ]

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            // 标题
            HStack {
                Text(loc("White Noise")).font(.headline)
                Spacer()
                if viewModel.isPlaying {
                    Button(loc("Stop All")) {
                        viewModel.stopAll()
                    }
                    .buttonStyle(.plain)
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
            }

            // 音效卡片网格
            LazyVGrid(columns: columns, spacing: DesignSystem.Spacing.md) {
                ForEach(WhiteNoiseType.allCases, id: \.rawValue) { type in
                    noiseCard(for: type)
                }
            }
        }
        .padding(DesignSystem.Spacing.lg)
    }

    private func noiseCard(for type: WhiteNoiseType) -> some View {
        let isActive = viewModel.activeTracks.contains(type)
        let volume = viewModel.volumes[type] ?? 0.5

        return GlassmorphismCard {
            VStack(spacing: DesignSystem.Spacing.sm) {
                // 图标
                Image(systemName: type.sfSymbol)
                    .font(.title)
                    .foregroundColor(isActive ? DesignSystem.Colors.focusBlue : .secondary)

                // 名称
                Text(type.displayName)
                    .font(.caption)
                    .foregroundColor(isActive ? .primary : .secondary)

                // 音量滑块（仅在激活时显示）
                if isActive {
                    Slider(value: Binding(
                        get: { volume },
                        set: { viewModel.setVolume($0, for: type) }
                    ), in: 0...1)
                    .controlSize(.small)
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .onTapGesture {
                viewModel.toggleTrack(type)
            }
        }
    }
}

#if DEBUG
#Preview("White Noise") {
    let vm = WhiteNoiseViewModel(audioService: AudioService())
    return WhiteNoiseView()
        .environment(vm)
        .frame(width: 400, height: 300)
}
#endif
