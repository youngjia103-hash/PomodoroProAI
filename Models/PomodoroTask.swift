import SwiftData
import SwiftUI
import Foundation

// MARK: - 任务优先级

enum TaskPriority: Int, Codable, CaseIterable, Comparable {
    case low = 0
    case medium = 1
    case high = 2
    case urgent = 3

    // MARK: 显示属性

    var label: String {
        switch self {
        case .low:    loc("Low")
        case .medium: loc("Medium")
        case .high:   loc("High")
        case .urgent: loc("Urgent")
        }
    }

    var sfSymbol: String {
        switch self {
        case .low:    "minus.circle"
        case .medium: "equal.circle"
        case .high:   "exclamationmark.circle"
        case .urgent: "flame.circle"
        }
    }

    var color: Color {
        switch self {
        case .low:    .secondary
        case .medium: .blue
        case .high:   .orange
        case .urgent: .red
        }
    }

    // Comparable 实现 — urgent > high > medium > low
    static func < (lhs: TaskPriority, rhs: TaskPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

// MARK: - 番茄任务模型

@Model
final class PomodoroTask {

    // MARK: 属性

    var id: UUID
    var title: String
    var notes: String
    var priorityRaw: Int              // TaskPriority.rawValue 存储
    var tags: [String]
    var estimatedPomodoros: Int
    var completedPomodoros: Int
    var isCompleted: Bool
    var completedAt: Date?
    var createdAt: Date
    var updatedAt: Date
    var sortOrder: Int
    var aiSuggestedPomodoros: Int?    // AI 估算结果，nil 表示未请求

    @Relationship(deleteRule: .cascade, inverse: \FocusRecord.task)
    var focusRecords: [FocusRecord] = []

    // MARK: 计算属性（非持久化）

    /// 优先级枚举（桥接 priorityRaw）
    var priority: TaskPriority {
        get { TaskPriority(rawValue: priorityRaw) ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }

    /// 完成率（0.0 ~ 1.0）
    var completionRate: Double {
        guard estimatedPomodoros > 0 else { return 0 }
        return Double(completedPomodoros) / Double(estimatedPomodoros)
    }

    /// 剩余番茄数
    var remainingPomodoros: Int {
        max(0, estimatedPomodoros - completedPomodoros)
    }

    /// 今日是否有专注记录
    var hasFocusToday: Bool {
        focusRecords.contains { Calendar.current.isDateInToday($0.startTime) }
    }

    // MARK: 初始化

    init(
        title: String,
        notes: String = "",
        priority: TaskPriority = .medium,
        tags: [String] = [],
        estimatedPomodoros: Int = 1,
        sortOrder: Int = 0
    ) {
        self.id = UUID()
        self.title = title
        self.notes = notes
        self.priorityRaw = priority.rawValue
        self.tags = tags
        self.estimatedPomodoros = max(1, estimatedPomodoros)
        self.completedPomodoros = 0
        self.isCompleted = false
        self.completedAt = nil
        self.createdAt = Date()
        self.updatedAt = Date()
        self.sortOrder = sortOrder
        self.aiSuggestedPomodoros = nil
        self.focusRecords = []
    }

    // MARK: 方法

    /// 完成一个番茄
    func incrementPomodoro() {
        completedPomodoros += 1
        updatedAt = Date()

        if completedPomodoros >= estimatedPomodoros {
            isCompleted = true
            completedAt = Date()
        }
    }

    /// 标记完成
    func markCompleted() {
        isCompleted = true
        completedAt = Date()
        completedPomodoros = estimatedPomodoros
        updatedAt = Date()
    }

    /// 重置完成状态
    func reset() {
        isCompleted = false
        completedAt = nil
        completedPomodoros = 0
        updatedAt = Date()
    }
}
