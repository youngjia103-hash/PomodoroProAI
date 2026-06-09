import SwiftUI

// MARK: - MenuBar 标签

/// 动态菜单栏标签：🍅 idle, 🍅 14:32 running, ☕ 04:58 break, ⏸ paused
struct MenuBarLabel: View {
    let engine: TimerEngine

    var body: some View {
        HStack(spacing: 3) {
            Text(icon).font(.system(size: 13))
            if showTime {
                Text(timeText)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundColor(timeColor)
            }
        }
    }

    private var icon: String {
        switch engine.state {
        case .idle: "🍅"
        case .running(let phase, _): phase.isBreak ? "☕" : "🍅"
        case .paused: "⏸"
        case .completed(let phase): phase.isBreak ? "☕" : "🍅"
        }
    }

    private var showTime: Bool {
        if case .idle = engine.state { return false }
        return true
    }

    private var timeText: String {
        let remaining = engine.remainingSeconds
        return String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }

    private var timeColor: Color {
        switch engine.state {
        case .idle, .paused, .completed: .secondary
        case .running(let phase, _):
            phase.isBreak ? DesignSystem.Colors.breakGreen : DesignSystem.Colors.tomato
        }
    }
}

// MARK: - MenuBar 弹出视图

struct MenuBarView: View {
    @Environment(TimerEngine.self) private var engine
    @Environment(\.openWindow) private var openWindow
    @State private var selectedTab: MenuBarTab = .timer

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            GlassDivider().padding(.horizontal, DesignSystem.Spacing.sm)
            Group {
                switch selectedTab {
                case .timer: timerContent
                case .stats: statsContent
                }
            }
            .frame(width: 280, height: 200)
            GlassDivider().padding(.horizontal, DesignSystem.Spacing.sm)
            footerBar
        }
        .padding(.vertical, DesignSystem.Spacing.sm)
        .background(.regularMaterial)
    }

    private var headerBar: some View {
        HStack {
            HStack(spacing: 4) {
                Circle().fill(statusColor).frame(width: 6, height: 6)
                Text(statusText).font(.caption.weight(.medium))
            }
            Spacer()
            Picker(loc("Tab"), selection: $selectedTab) {
                ForEach(MenuBarTab.allCases, id: \.self) { tab in
                    Image(systemName: tab.sfSymbol).tag(tab)
                }
            }
            .pickerStyle(.segmented).labelsHidden().frame(width: 80)
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.bottom, DesignSystem.Spacing.sm)
    }

    private var timerContent: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            ZStack {
                CircularProgressView(
                    progress: engine.progress,
                    timeDisplay: timeDisplay,
                    phase: engine.currentPhase,
                    ringSize: 120,
                    lineWidth: 8
                )
                VStack(spacing: 2) {
                    Text(timeDisplay)
                        .font(.title2.monospacedDigit().bold())
                        .foregroundColor(phaseAccentColor)
                    Text(engine.currentPhase.displayName)
                        .font(.caption2).foregroundColor(.secondary)
                }
            }
            controlButton
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
    }

    @ViewBuilder
    private var controlButton: some View {
        switch engine.state {
        case .idle:
            GlassButton(label: loc("Start"), systemImage: "play.fill", action: { engine.start() }, isPrimary: true)
        case .running:
            GlassButton(label: loc("Pause"), systemImage: "pause.fill", action: { engine.pause() })
        case .paused:
            HStack {
                GlassButton(label: loc("Resume"), systemImage: "play.fill", action: { engine.resume() }, isPrimary: true)
                GlassButton(label: loc("Stop"), systemImage: "stop.fill", action: { engine.stop() })
            }
        case .completed:
            GlassButton(label: loc("Next"), systemImage: "arrow.right", action: { engine.advanceToNextPhase() }, isPrimary: true)
        }
    }

    private var statsContent: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Text(loc("Today")).font(.caption).foregroundColor(.secondary)
            HStack(spacing: DesignSystem.Spacing.xl) {
                VStack(spacing: 2) {
                    Text("\(engine.completedPomodoros)").font(.title.bold())
                    Text("🍅").font(.caption)
                }
                VStack(spacing: 2) {
                    let totalMinutes = engine.completedPomodoros * engine.workDuration / 60
                    Text("\(totalMinutes)m").font(.title.bold())
                    Text("⏱").font(.caption)
                }
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
    }

    private var footerBar: some View {
        HStack {
            Button {
                showWindow(id: "tasks")
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "list.bullet").font(.caption)
                    Text(loc("Tasks")).font(.caption)
                }
            }
            .buttonStyle(.plain)
            Spacer()
            Button {
                showWindow(id: "settings")
            } label: {
                Image(systemName: "gearshape").font(.caption)
            }
            .buttonStyle(.plain)
            Button {
                showWindow(id: "main")
            } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right").font(.caption)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.top, DesignSystem.Spacing.sm)
    }

    private func showWindow(id: String) {
        let titles: [String: String] = [
            "tasks": "Tasks", "settings": "Settings", "main": "Pomodoro Pro AI"
        ]
        guard let title = titles[id] else { return }

        if let win = NSApp.windows.first(where: { $0.title == title }) {
            win.makeKeyAndOrderFront(nil)
        } else {
            openWindow(id: id)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                NSApp.windows.first(where: { $0.title == title })?.makeKeyAndOrderFront(nil)
            }
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    private var timeDisplay: String {
        let remaining = engine.remainingSeconds
        return String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }

    private var statusColor: Color {
        switch engine.state {
        case .idle: .secondary
        case .running(let phase, _): phase.isBreak ? DesignSystem.Colors.breakGreen : DesignSystem.Colors.tomato
        case .paused: .orange
        case .completed: .green
        }
    }

    private var statusText: String {
        switch engine.state {
        case .idle: loc("Ready")
        case .running(let phase, _): phase.isBreak ? loc("Break") : loc("Focusing")
        case .paused: loc("Paused")
        case .completed: loc("Done")
        }
    }

    private var phaseAccentColor: Color {
        if engine.currentPhase.isBreak {
            return DesignSystem.Colors.breakGreen
        }
        return DesignSystem.Colors.tomato
    }
}

private enum MenuBarTab: String, CaseIterable {
    case timer, stats
    var sfSymbol: String {
        switch self {
        case .timer: "timer"
        case .stats: "chart.bar.fill"
        }
    }
}
