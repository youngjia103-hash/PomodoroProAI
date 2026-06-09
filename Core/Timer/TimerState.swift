import Foundation

// MARK: - 计时器状态机

/// 计时器有限状态机定义
///
/// 状态转换图：
/// ```
/// idle ──start──▶ running ──pause──▶ paused ──resume──▶ running
///   ▲               │                   │
///   │               ├──complete──▶ completed ──reset──▶ idle
///   │               │
///   └──stop─────────┘
///   paused ──stop──▶ idle
/// ```
enum TimerState: Equatable {
    /// 空闲状态 — 尚未开始或已重置
    case idle

    /// 运行中 — 关联当前阶段和剩余秒数
    case running(phase: TimerPhase, remaining: Int)

    /// 已暂停 — 保留阶段和剩余秒数以便恢复
    case paused(phase: TimerPhase, remaining: Int)

    /// 已完成 — 当前阶段计时结束
    case completed(phase: TimerPhase)

    // MARK: 辅助属性

    /// 是否处于空闲状态
    var isIdle: Bool {
        if case .idle = self { return true }
        return false
    }

    /// 是否正在运行
    var isRunning: Bool {
        if case .running = self { return true }
        return false
    }

    /// 是否已暂停
    var isPaused: Bool {
        if case .paused = self { return true }
        return false
    }

    /// 是否已完成
    var isCompleted: Bool {
        if case .completed = self { return true }
        return false
    }

    /// 当前阶段（仅在 running/paused/completed 时有值）
    var phase: TimerPhase? {
        switch self {
        case .idle:                          return nil
        case .running(let phase, _):        return phase
        case .paused(let phase, _):         return phase
        case .completed(let phase):          return phase
        }
    }

    /// 剩余秒数（仅在 running/paused 时有值）
    var remaining: Int? {
        switch self {
        case .idle, .completed:              return nil
        case .running(_, let remaining):     return remaining
        case .paused(_, let remaining):      return remaining
        }
    }
}
