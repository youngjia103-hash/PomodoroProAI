import SwiftUI
import AppKit

// MARK: - 核心计时引擎

/// 番茄钟核心计时引擎
///
/// 使用 @MainActor + @Observable（Swift 5.9 Observation 框架），
/// 通过 Timer 驱动精确倒计时，记录绝对开始时间避免累积误差。
///
/// 状态机：idle → running → paused → running → completed → idle
@MainActor
@Observable
final class TimerEngine {

    // MARK: 公开状态

    /// 当前状态
    private(set) var state: TimerState = .idle

    /// 当前阶段
    private(set) var currentPhase: TimerPhase = .work

    /// 剩余秒数
    private(set) var remainingSeconds: Int = 0

    /// 已完成番茄数（当前会话累计）
    private(set) var completedPomodoros: Int = 0

    /// 当前会话（计时中时非 nil）
    private(set) var activeSession: PomodoroSession?

    /// 进度（0.0 ~ 1.0）
    var progress: Double {
        let total = currentPhase.defaultDuration
        guard total > 0 else { return 0 }
        return 1.0 - Double(remainingSeconds) / Double(total)
    }

    // MARK: 配置

    /// 各阶段时长（秒），可通过 Settings 修改
    var workDuration: Int = DesignSystem.TimerDefaults.workDuration
    var shortBreakDuration: Int = DesignSystem.TimerDefaults.shortBreakDuration
    var longBreakDuration: Int = DesignSystem.TimerDefaults.longBreakDuration
    var longBreakInterval: Int = DesignSystem.TimerDefaults.longBreakInterval

    /// 是否自动开始下一阶段
    var autoStartBreak: Bool = DesignSystem.TimerDefaults.autoStartBreak
    var autoStartWork: Bool = DesignSystem.TimerDefaults.autoStartWork

    // MARK: 回调

    /// 阶段完成回调（用于触发通知、记录等）
    var onPhaseCompleted: ((TimerPhase) -> Void)?

    /// 每秒 tick 回调（用于 MenuBar 标签更新等轻量场景）
    var onTick: ((Int) -> Void)?

    /// 状态变更回调
    var onStateChanged: ((TimerState) -> Void)?

    // MARK: 私有状态

    private var timer: Timer?
    private var sessionStartTime: Date?
    private var totalPlannedSeconds: Int = 0
    private var currentSession: PomodoroSession?

    /// 进入后台的时间戳（用于后台恢复计算）
    private var backgroundEntryTime: Date?

    // MARK: 初始化

    init() {
        remainingSeconds = workDuration
        setupAppLifecycleObservers()
    }

    // MARK: 公开操作

    /// 开始计时
    func start(
        duration: Int? = nil,
        phase: TimerPhase? = nil,
        taskId: UUID? = nil
    ) {
        if let phase {
            currentPhase = phase
        }
        let effectiveDuration = duration ?? currentPhase.defaultDuration
        totalPlannedSeconds = effectiveDuration
        remainingSeconds = effectiveDuration

        let session = PomodoroSession(
            phase: currentPhase,
            plannedDuration: effectiveDuration,
            taskId: taskId
        )
        currentSession = session
        sessionStartTime = Date()

        timer?.invalidate()
        timer = Timer.scheduledTimer(
            withTimeInterval: 1.0,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        if let timer {
            RunLoop.main.add(timer, forMode: .common)
        }

        state = .running(phase: currentPhase, remaining: remainingSeconds)
        activeSession = currentSession
    }

    /// 暂停计时
    func pause() {
        guard case .running = state else { return }
        timer?.invalidate()
        timer = nil
        currentSession?.interrupt()
        state = .paused(phase: currentPhase, remaining: remainingSeconds)
    }

    /// 恢复计时
    func resume() {
        guard case .paused = state else { return }
        sessionStartTime = Date()
        totalPlannedSeconds = remainingSeconds

        timer?.invalidate()
        timer = Timer.scheduledTimer(
            withTimeInterval: 1.0,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        if let timer {
            RunLoop.main.add(timer, forMode: .common)
        }

        state = .running(phase: currentPhase, remaining: remainingSeconds)
    }

    /// 停止计时（放弃当前阶段）
    func stop() {
        timer?.invalidate()
        timer = nil
        if var session = currentSession {
            session.finish(interrupted: true)
            currentSession = session
        }
        state = .idle
        activeSession = nil
        currentSession = nil
        sessionStartTime = nil
        remainingSeconds = currentPhase.defaultDuration
    }

    /// 跳过当前阶段（等同于完成但不记录番茄）
    func skip() {
        timer?.invalidate()
        timer = nil
        if var session = currentSession {
            session.finish(interrupted: true)
            currentSession = session
        }
        state = .completed(phase: currentPhase)
    }

    /// 强制完成当前阶段
    func forceComplete() {
        timer?.invalidate()
        timer = nil
        if var session = currentSession {
            session.finish()
            currentSession = session
        }
        state = .completed(phase: currentPhase)
    }

    /// 切换阶段（由 ViewModel 在阶段完成后调用）
    func advanceToNextPhase() {
        let wasWork = currentPhase == .work
        if wasWork {
            completedPomodoros += 1
        }

        let nextPhase: TimerPhase
        if wasWork {
            if completedPomodoros % longBreakInterval == 0 {
                nextPhase = .longBreak
            } else {
                nextPhase = .shortBreak
            }
        } else {
            nextPhase = .work
        }

        currentPhase = nextPhase
        remainingSeconds = nextPhase.defaultDuration
        state = .idle
        activeSession = nil
        currentSession = nil
        sessionStartTime = nil
    }

    /// 重置到初始状态
    func reset() {
        timer?.invalidate()
        timer = nil
        state = .idle
        currentPhase = .work
        remainingSeconds = workDuration
        completedPomodoros = 0
        activeSession = nil
        currentSession = nil
        sessionStartTime = nil
    }

    // MARK: 私有方法

    /// 每秒 tick — 使用绝对时间计算避免 Timer 累积误差
    private func tick() {
        guard let startTime = sessionStartTime else {
            remainingSeconds -= 1
            checkCompletion()
            return
        }

        let elapsed = Int(Date().timeIntervalSince(startTime))
        let newRemaining = max(0, totalPlannedSeconds - elapsed)
        remainingSeconds = newRemaining

        onTick?(remainingSeconds)
        checkCompletion()
    }

    /// 检查是否完成
    private func checkCompletion() {
        if remainingSeconds <= 0 {
            timer?.invalidate()
            timer = nil
            if var session = currentSession {
                session.finish()
                currentSession = session
            }
            state = .completed(phase: currentPhase)
            onPhaseCompleted?(currentPhase)
        }
    }

    // MARK: 后台恢复

    private func setupAppLifecycleObservers() {
        // 使用 async sequence 替代 Combine
        Task { [weak self] in
            let resignStream = NotificationCenter.default.notifications(
                named: NSApplication.didResignActiveNotification
            )
            let becomeStream = NotificationCenter.default.notifications(
                named: NSApplication.didBecomeActiveNotification
            )

            // 使用 TaskGroup 同时监听两个流
            await withDiscardingTaskGroup { group in
                group.addTask {
                    for await _ in resignStream {
                        await self?.handleAppDidResignActive()
                    }
                }
                group.addTask {
                    for await _ in becomeStream {
                        await self?.handleAppDidBecomeActive()
                    }
                }
            }
        }
    }

    private func handleAppDidResignActive() {
        guard case .running = state else { return }
        backgroundEntryTime = Date()
    }

    private func handleAppDidBecomeActive() {
        guard case .running = state,
              backgroundEntryTime != nil,
              let startTime = sessionStartTime else {
            backgroundEntryTime = nil
            return
        }

        let elapsed = Int(Date().timeIntervalSince(startTime))
        remainingSeconds = max(0, totalPlannedSeconds - elapsed)
        backgroundEntryTime = nil

        if remainingSeconds <= 0 {
            remainingSeconds = 0
            timer?.invalidate()
            timer = nil
            if var session = currentSession {
                session.finish()
                currentSession = session
            }
            state = .completed(phase: currentPhase)
            onPhaseCompleted?(currentPhase)
        }
    }
}
