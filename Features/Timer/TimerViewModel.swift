import SwiftUI
import SwiftData
import Observation
import os

// MARK: - 计时器 ViewModel

@MainActor
@Observable
final class TimerViewModel {

    // MARK: 依赖

    private let engine: TimerEngine
    private let modelContext: ModelContext
    private let notificationService: NotificationService

    // MARK: UI 绑定

    /// 格式化时间 "MM:SS"
    var timerDisplay: String = "25:00"

    /// 进度 0→1（已过去 / 总时长）
    var progress: Double = 0.0

    /// 当前阶段
    var currentPhase: TimerPhase = .work

    /// 引擎状态
    var timerState: TimerState = .idle

    /// 已完成番茄数
    var completedPomodoros: Int = 0

    /// 当前关联任务
    var currentTask: PomodoroTask?

    /// Alert
    var alertMessage: String?
    var showAlert: Bool = false

    /// 连续天数
    var streakDays: Int = 0

    /// 总专注分钟
    var totalFocusMinutes: Int = 0

    // MARK: 计算属性

    /// 阶段标签文字
    var phaseLabel: String {
        switch engine.currentPhase {
        case .work:       loc("Focusing")
        case .shortBreak: loc("Short Break")
        case .longBreak:  loc("Long Break")
        }
    }

    /// 阶段主题色
    var phaseColor: Color {
        switch engine.currentPhase {
        case .work:       Color(red: 0.847, green: 0.353, blue: 0.188)
        case .shortBreak: .teal
        case .longBreak:  .blue
        }
    }

    /// 番茄进度点（已完成数 / 每轮数，默认 4）
    var pomodoroDots: (filled: Int, total: Int) {
        (engine.completedPomodoros % engine.longBreakInterval, engine.longBreakInterval)
    }

    // MARK: 初始化

    init(
        engine: TimerEngine,
        modelContext: ModelContext,
        notificationService: NotificationService = .shared
    ) {
        self.engine = engine
        self.modelContext = modelContext
        self.notificationService = notificationService

        setupEngineCallbacks()
        syncFromEngine()
        loadStats()

        Task { await notificationService.requestAuthorization() }
    }

    // MARK: 操作

    func startOrResume(task: PomodoroTask? = nil) {
        currentTask = task
        switch engine.state {
        case .idle, .completed:
            engine.start(taskId: task?.id)
        case .paused:
            engine.resume()
        case .running:
            break
        }
    }

    func pause() { engine.pause() }
    func stop() { engine.stop(); syncFromEngine() }
    func skip() { engine.skip(); handlePhaseCompleted() }
    func forceComplete() { engine.forceComplete() }

    // MARK: 回调

    private func setupEngineCallbacks() {
        engine.onTick = { [weak self] remaining in
            Task { @MainActor [weak self] in
                self?.handleTick(remaining: remaining)
            }
        }
        engine.onPhaseCompleted = { [weak self] phase in
            Task { @MainActor [weak self] in
                self?.handlePhaseCompleted()
            }
        }
        engine.onStateChanged = { [weak self] state in
            Task { @MainActor [weak self] in
                self?.timerState = state
            }
        }
    }

    private func handleTick(remaining: Int) {
        timerDisplay = String(format: "%02d:%02d", remaining / 60, remaining % 60)
        // progress = 已过去 / 总时长
        let total = engine.currentPhase.defaultDuration
        progress = total > 0 ? min(1.0, Double(total - remaining) / Double(total)) : 0
        timerState = engine.state
    }

    private func handlePhaseCompleted() {
        guard case .completed(let completedPhase) = engine.state else { return }

        switch completedPhase {
        case .work:
            notificationService.scheduleWorkComplete()
        case .shortBreak:
            notificationService.scheduleShortBreakComplete()
        case .longBreak:
            notificationService.scheduleLongBreakComplete()
        }

        if completedPhase == .work {
            if let session = engine.activeSession {
                saveFocusRecord(session: session)
                updateDailyStats()
                updateTaskProgress()
            }
            completedPomodoros = engine.completedPomodoros
            totalFocusMinutes = completedPomodoros * engine.workDuration / 60
        }

        if completedPhase == .work && engine.autoStartBreak {
            engine.advanceToNextPhase()
            engine.start()
        } else if completedPhase.isBreak && engine.autoStartWork {
            engine.advanceToNextPhase()
            engine.start()
        }

        syncFromEngine()
    }

    private func saveFocusRecord(session: PomodoroSession) {
        let record = session.toFocusRecord(task: currentTask)
        modelContext.insert(record)
        try? modelContext.save()
    }

    private func updateDailyStats() {
        let todayString = DailyStats.todayString
        let predicate = #Predicate<DailyStats> { $0.date == todayString }
        let descriptor = FetchDescriptor<DailyStats>(predicate: predicate)
        do {
            let existing = try modelContext.fetch(descriptor)
            let stats = existing.first ?? DailyStats(date: todayString)
            if existing.first == nil { modelContext.insert(stats) }
            if let session = engine.activeSession {
                stats.incorporate(record: session.toFocusRecord())
            }
            try modelContext.save()
            loadStats()
        } catch {
            Logger.timer.warning("[TimerViewModel] stats error: \(error)")
        }
    }

    private func updateTaskProgress() {
        guard let task = currentTask else { return }
        task.incrementPomodoro()
        try? modelContext.save()
    }

    private func syncFromEngine() {
        timerDisplay = String(format: "%02d:%02d",
            engine.remainingSeconds / 60, engine.remainingSeconds % 60)
        currentPhase = engine.currentPhase
        timerState = engine.state
        completedPomodoros = engine.completedPomodoros
        let total = engine.currentPhase.defaultDuration
        let remaining = engine.remainingSeconds
        progress = total > 0 ? min(1.0, Double(total - remaining) / Double(total)) : 0
    }

    private func loadStats() {
        // 查询连续天数和总专注分钟
        let descriptor = FetchDescriptor<DailyStats>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        if let stats = try? modelContext.fetch(descriptor) {
            var streak = 0
            let calendar = Calendar.current
            var checkDate = calendar.startOfDay(for: Date())
            for s in stats {
                guard let d = s.dateValue, calendar.isDate(d, inSameDayAs: checkDate) else { break }
                if s.completedPomodoros > 0 { streak += 1 }
                else { break }
                checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate) ?? checkDate
            }
            streakDays = streak
            totalFocusMinutes = stats.reduce(0) { $0 + $1.totalFocusSeconds } / 60
        }
    }
}
