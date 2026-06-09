import SwiftData
import Foundation

// MARK: - 计时阶段枚举

enum TimerPhase: String, Codable, CaseIterable {
    case work = "work"
    case shortBreak = "shortBreak"
    case longBreak = "longBreak"

    // MARK: 默认时长（秒）

    var defaultDuration: Int {
        switch self {
        case .work:       DesignSystem.TimerDefaults.workDuration
        case .shortBreak: DesignSystem.TimerDefaults.shortBreakDuration
        case .longBreak:  DesignSystem.TimerDefaults.longBreakDuration
        }
    }

    // MARK: 显示名称

    var displayName: String {
        switch self {
        case .work:       loc("Focus")
        case .shortBreak: loc("Short Break")
        case .longBreak:  loc("Long Break")
        }
    }

    // MARK: 强调色

    var accentColor: String {
        switch self {
        case .work:       "TomatoRed"
        case .shortBreak: "BreakGreen"
        case .longBreak:  "FocusBlue"
        }
    }

    /// 是否为休息阶段
    var isBreak: Bool {
        self == .shortBreak || self == .longBreak
    }
}

// MARK: - 专注记录模型

@Model
final class FocusRecord {

    // MARK: 属性

    var id: UUID
    var startTime: Date
    var endTime: Date?
    var duration: TimeInterval          // 实际专注秒数
    var plannedDuration: TimeInterval   // 计划秒数
    var phaseRaw: String               // TimerPhase.rawValue 存储
    var wasInterrupted: Bool
    var interruptionCount: Int
    var taskId: UUID?

    // MARK: 关联

    var task: PomodoroTask?

    // MARK: 计算属性

    /// 计时阶段枚举（桥接 phaseRaw）
    var phase: TimerPhase {
        get { TimerPhase(rawValue: phaseRaw) ?? .work }
        set { phaseRaw = newValue.rawValue }
    }

    /// 完成率
    var completionRate: Double {
        guard plannedDuration > 0 else { return 0 }
        return min(1.0, duration / plannedDuration)
    }

    /// 是否已完成（有结束时间）
    var isCompleted: Bool {
        endTime != nil
    }

    /// 格式化持续时间（e.g. "25:00"）
    var formattedDuration: String {
        let totalSeconds = Int(duration)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    // MARK: 初始化

    init(
        startTime: Date = Date(),
        plannedDuration: TimeInterval,
        phase: TimerPhase = .work,
        task: PomodoroTask? = nil
    ) {
        self.id = UUID()
        self.startTime = startTime
        self.endTime = nil
        self.duration = 0
        self.plannedDuration = plannedDuration
        self.phaseRaw = phase.rawValue
        self.wasInterrupted = false
        self.interruptionCount = 0
        self.taskId = task?.id
        self.task = task
    }

    // MARK: 方法

    /// 完成记录
    func finish(interrupted: Bool = false) {
        endTime = Date()
        duration = endTime!.timeIntervalSince(startTime)
        wasInterrupted = interrupted
    }

    /// 记录一次中断
    func recordInterruption() {
        interruptionCount += 1
    }
}
