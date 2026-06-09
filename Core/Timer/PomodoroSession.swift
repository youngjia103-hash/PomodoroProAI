import Foundation

// MARK: - 单次番茄会话

/// 表示一次完整的计时会话上下文
///
/// 包含开始时间、计划/实际时长、关联任务等元数据，
/// 在计时结束时转换为 FocusRecord 持久化存储。
struct PomodoroSession: Identifiable, Sendable {

    /// 唯一标识
    let id: UUID

    /// 会话开始绝对时间
    let startTime: Date

    /// 计时阶段
    let phase: TimerPhase

    /// 计划时长（秒）
    let plannedDuration: Int

    /// 关联任务 ID（可选，支持无任务纯计时）
    let taskId: UUID?

    /// 实际结束时间（计时完成时设置）
    var endTime: Date?

    /// 实际专注时长（秒），结束时间 - 开始时间
    var actualDuration: TimeInterval? {
        guard let endTime else { return nil }
        return endTime.timeIntervalSince(startTime)
    }

    /// 是否被中断过
    var wasInterrupted: Bool

    /// 中断次数
    var interruptionCount: Int

    // MARK: 初始化

    init(
        phase: TimerPhase,
        plannedDuration: Int,
        taskId: UUID? = nil
    ) {
        self.id = UUID()
        self.startTime = Date()
        self.phase = phase
        self.plannedDuration = plannedDuration
        self.taskId = taskId
        self.endTime = nil
        self.wasInterrupted = false
        self.interruptionCount = 0
    }

    // MARK: 方法

    /// 转换为 FocusRecord 模型（用于 SwiftData 持久化）
    func toFocusRecord(task: PomodoroTask? = nil) -> FocusRecord {
        let record = FocusRecord(
            startTime: startTime,
            plannedDuration: TimeInterval(plannedDuration),
            phase: phase,
            task: task
        )
        record.endTime = endTime ?? Date()
        record.duration = actualDuration ?? TimeInterval(plannedDuration)
        record.wasInterrupted = wasInterrupted
        record.interruptionCount = interruptionCount
        return record
    }

    /// 完成会话
    mutating func finish(interrupted: Bool = false) {
        endTime = Date()
        wasInterrupted = interrupted
    }

    /// 记录一次中断
    mutating func interrupt() {
        interruptionCount += 1
    }
}
