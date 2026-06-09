import SwiftUI

// MARK: - 全屏专注模式

/// 全屏沉浸式专注浮层
///
/// 设计目标：
/// - 最小化干扰，最大化专注
/// - 大字时钟 + 简洁圆环
/// - 鼠标移动时显示控制，静止时自动隐藏
/// - ESC 退出全屏
struct FocusOverlayView: View {

    // MARK: 环境

    @Environment(TimerViewModel.self) private var viewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    // MARK: 状态

    @State private var showControls: Bool = true
    @State private var controlHidingTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            // 背景渐变
            backgroundView

            // 主内容
            VStack(spacing: DesignSystem.Spacing.xl) {
                Spacer()

                // 大圆环 + 时间
                progressSection

                // 阶段标签
                Text(viewModel.currentPhase.displayName)
                    .font(.title.weight(.medium))
                    .foregroundColor(phaseAccentColor.opacity(0.8))

                Spacer()

                // 控制按钮（可隐藏）
                if showControls {
                    controlButtons
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                // 提示文字
                Text(loc("Press ESC to exit • Move mouse for controls"))
                    .font(.caption2)
                    .foregroundColor(.secondary.opacity(0.6))
                    .padding(.bottom, DesignSystem.Spacing.lg)
            }
            .padding(DesignSystem.Spacing.xl)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onHover { hovering in
            if hovering {
                showControls = true
                scheduleControlAutoHide()
            }
        }
        .onKeyPress(.escape) {
            dismiss()
            return .handled
        }
        .onAppear {
            scheduleControlAutoHide()

            // 请求全屏
            if let window = NSApplication.shared.keyWindow {
                window.toggleFullScreen(nil)
            }
        }
        .onDisappear {
            controlHidingTask?.cancel()

            // 退出全屏
            if let window = NSApplication.shared.keyWindow,
               window.styleMask.contains(.fullScreen) {
                window.toggleFullScreen(nil)
            }
        }
    }

    // MARK: 背景

    private var backgroundView: some View {
        ZStack {
            Color(colorScheme == .dark ? .black : .white)
                .ignoresSafeArea()

            // 微妙渐变光晕
            RadialGradient(
                colors: [
                    phaseAccentColor.opacity(0.08),
                    Color.clear,
                ],
                center: .center,
                startRadius: 100,
                endRadius: 400
            )
            .ignoresSafeArea()
        }
    }

    // MARK: 圆环进度

    private var progressSection: some View {
        ZStack {
            CircularProgressView(
                progress: viewModel.progress,
                timeDisplay: viewModel.timerDisplay,
                phase: viewModel.currentPhase,
                ringSize: 320,
                lineWidth: 20
            )

            // 已完成番茄徽章
            if viewModel.completedPomodoros > 0 {
                HStack(spacing: 4) {
                    ForEach(0..<min(viewModel.completedPomodoros, 8), id: \.self) { _ in
                        Image(systemName: "leaf.fill")
                            .font(.caption2)
                            .foregroundColor(.green)
                    }
                }
                .offset(y: 20)
            }
        }
    }

    // MARK: 控制按钮

    private var controlButtons: some View {
        HStack(spacing: DesignSystem.Spacing.lg) {
            switch viewModel.timerState {
            case .idle:
                GlassButton(
                    label: loc("Start"),
                    systemImage: "play.fill",
                    action: { viewModel.startOrResume() },
                    isPrimary: true
                )
            case .running:
                GlassButton(
                    label: loc("Pause"),
                    systemImage: "pause.fill",
                    action: { viewModel.pause() }
                )
            case .paused:
                GlassButton(
                    label: loc("Resume"),
                    systemImage: "play.fill",
                    action: { viewModel.startOrResume() },
                    isPrimary: true
                )
                GlassButton(
                    label: loc("Stop"),
                    systemImage: "stop.fill",
                    action: { viewModel.stop() }
                )
            case .completed:
                GlassButton(
                    label: loc("Continue"),
                    systemImage: "arrow.right",
                    action: { viewModel.forceComplete() },
                    isPrimary: true
                )
            }
        }
    }

    // MARK: 私有方法

    /// 3 秒后自动隐藏控制按钮
    private func scheduleControlAutoHide() {
        controlHidingTask?.cancel()
        controlHidingTask = Task {
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            withAnimation(DesignSystem.Animation.easeOut) {
                showControls = false
            }
        }
    }

    // MARK: 计算属性

    private var remainingSecondsInt: Int {
        let parts = viewModel.timerDisplay.split(separator: ":")
        guard parts.count == 2,
              let minutes = Int(parts[0]),
              let seconds = Int(parts[1])
        else { return 0 }
        return minutes * 60 + seconds
    }

    private var phaseAccentColor: Color {
        Color(viewModel.currentPhase.accentColor)
    }
}

// MARK: - 预览

