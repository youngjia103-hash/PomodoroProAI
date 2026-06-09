import SwiftUI

// MARK: - 主计时器界面

struct TimerView: View {
    @Environment(TimerViewModel.self) private var vm
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 0) {
            // ── 阶段徽章 + 任务名 ──
            headerSection
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.top, DesignSystem.Spacing.md)

            Spacer(minLength: 16)

            // ── 圆环进度 + 时间 ──
            CircularProgressView(
                progress: vm.progress,
                timeDisplay: vm.timerDisplay,
                phase: vm.currentPhase,
                ringSize: 200,
                lineWidth: 10
            )

            // ── 番茄进度点 ──
            progressDots
                .padding(.top, 12)

            Spacer(minLength: 16)

            // ── 控制按钮 ──
            buttonRow
                .padding(.horizontal, DesignSystem.Spacing.lg)

            // ── 统计栏 ──
            statsRow
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.top, DesignSystem.Spacing.lg)
                .padding(.bottom, DesignSystem.Spacing.md)
        }
        .frame(maxWidth: 400)
        // 背景由父级 ContentView 的 .glassBackground() 提供
    }

    // MARK: 头部：阶段徽章 + 任务名

    private var headerSection: some View {
        VStack(spacing: 6) {
            // 阶段徽章
            Text(vm.phaseLabel)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Capsule().fill(vm.phaseColor))

            // 当前任务（无任务时显示引导）
            if let task = vm.currentTask {
                HStack(spacing: 4) {
                    Image(systemName: "target")
                        .font(.system(size: 10))
                        .foregroundColor(vm.phaseColor)
                    Text(task.title)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(Capsule().fill(.ultraThinMaterial))
            } else {
                Text(loc("Pick a task from Tasks to start focusing"))
                    .font(.system(size: 11))
                    .foregroundColor(.secondary.opacity(0.6))
            }
        }
    }

    // MARK: 番茄进度点

    @ViewBuilder
    private var progressDots: some View {
        let dots = vm.pomodoroDots
        HStack(spacing: 10) {
            ForEach(0..<dots.total, id: \.self) { i in
                Circle()
                    .fill(i < dots.filled ? vm.phaseColor : Color.secondary.opacity(0.2))
                    .frame(width: 8, height: 8)
            }
        }
    }

    // MARK: 按钮行

    @ViewBuilder
    private var buttonRow: some View {
        HStack(spacing: 16) {
            switch vm.timerState {
            case .idle:
                // 开始专注
                Button { vm.startOrResume() } label: {
                    Label(loc("Start Focus"), systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(vm.phaseColor)

                // 跳过
                Button { vm.skip() } label: {
                    Label(loc("Skip"), systemImage: "forward.end.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .foregroundStyle(.secondary)

            case .running:
                // 暂停 — 主按钮
                Button { vm.pause() } label: {
                    Label(loc("Pause"), systemImage: "pause.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(vm.currentPhase.isBreak ? .teal : Color(red: 0.847, green: 0.353, blue: 0.188))

                // 跳过 — 次级
                Button { vm.skip() } label: {
                    Label(loc("Skip"), systemImage: "forward.end.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .foregroundStyle(.secondary)

                // 停止 — 仅图标
                Button { vm.stop() } label: {
                    Image(systemName: "stop.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)

            case .paused:
                // 继续 — 主按钮
                Button { vm.startOrResume() } label: {
                    Label(loc("Continue"), systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(vm.phaseColor)

                // 跳过
                Button { vm.skip() } label: {
                    Label(loc("Skip"), systemImage: "forward.end.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .foregroundStyle(.secondary)

                // 停止
                Button { vm.stop() } label: {
                    Image(systemName: "stop.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)

            case .completed:
                Button { vm.forceComplete() } label: {
                    Label(loc("Continue"), systemImage: "arrow.right.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(vm.currentPhase.isBreak ? .teal : Color(red: 0.847, green: 0.353, blue: 0.188))
            }
        }
    }

    // MARK: 统计栏

    private var statsRow: some View {
        HStack(spacing: 0) {
            StatItem(value: "\(vm.completedPomodoros)", label: loc("Pomodoros"), icon: "leaf.fill", color: .green)
            Spacer()
            StatItem(value: "\(vm.totalFocusMinutes)m", label: loc("Duration"), icon: "clock.fill", color: .orange)
            Spacer()
            StatItem(value: "🔥\(vm.streakDays)d", label: loc("Streak"), icon: "flame.fill", color: .red)
        }
    }
}

// MARK: - 统计项

private struct StatItem: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 13))
                .foregroundColor(color)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
                Text(label)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
        }
    }
}

