import SwiftData
import Foundation

// MARK: - 成就定义（非持久化，配置用）

/// 成就配置表 — 定义所有可解锁成就的规则
struct AchievementDefinition: Identifiable {
    let identifier: String
    let title: String
    let description: String
    let sfSymbol: String
    let category: AchievementCategory

    var id: String { identifier }
}

enum AchievementCategory: String, CaseIterable {
    case streak = "streak"         // 连续打卡
    case volume = "volume"         // 累积番茄数
    case focus = "focus"           // 深度专注
    case tasks = "tasks"           // 任务完成
    case variety = "variety"       // 多样性
}

// MARK: - 预定义成就列表

enum AchievementsPreset {

    /// 所有可解锁成就
    static let all: [AchievementDefinition] = [
        // 连续打卡
        AchievementDefinition(
            identifier: "streak_3",
            title: loc("Getting Started"),
            description: loc("3-day streak"),
            sfSymbol: "flame",
            category: .streak
        ),
        AchievementDefinition(
            identifier: "streak_7",
            title: loc("On Fire"),
            description: loc("7-day streak"),
            sfSymbol: "flame.fill",
            category: .streak
        ),
        AchievementDefinition(
            identifier: "streak_30",
            title: loc("Unstoppable"),
            description: loc("30-day streak"),
            sfSymbol: "flame.circle.fill",
            category: .streak
        ),

        // 累积番茄
        AchievementDefinition(
            identifier: "pomodoro_10",
            title: loc("First Harvest"),
            description: loc("Complete 10 pomodoros"),
            sfSymbol: "leaf",
            category: .volume
        ),
        AchievementDefinition(
            identifier: "pomodoro_100",
            title: loc("Centurion"),
            description: loc("Complete 100 pomodoros"),
            sfSymbol: "leaf.fill",
            category: .volume
        ),
        AchievementDefinition(
            identifier: "pomodoro_1000",
            title: loc("Master Focus"),
            description: loc("Complete 1,000 pomodoros"),
            sfSymbol: "star.fill",
            category: .volume
        ),

        // 深度专注
        AchievementDefinition(
            identifier: "deep_focus_60",
            title: loc("Deep Work"),
            description: loc("60 minutes uninterrupted focus"),
            sfSymbol: "brain.head.profile",
            category: .focus
        ),
        AchievementDefinition(
            identifier: "deep_focus_120",
            title: loc("Flow State"),
            description: loc("120 minutes uninterrupted focus"),
            sfSymbol: "brain.filled.head.profile",
            category: .focus
        ),

        // 任务完成
        AchievementDefinition(
            identifier: "tasks_10",
            title: loc("Task Master"),
            description: loc("Complete 10 tasks"),
            sfSymbol: "checkmark.circle.fill",
            category: .tasks
        ),
        AchievementDefinition(
            identifier: "tasks_50",
            title: loc("Productivity Guru"),
            description: loc("Complete 50 tasks"),
            sfSymbol: "checkmark.seal.fill",
            category: .tasks
        ),

        // 多样性
        AchievementDefinition(
            identifier: "variety_tags",
            title: loc("Well Rounded"),
            description: loc("Use 5 different tags"),
            sfSymbol: "tag.fill",
            category: .variety
        ),
    ]

    /// 根据 identifier 查找定义
    static func definition(for identifier: String) -> AchievementDefinition? {
        all.first { $0.identifier == identifier }
    }
}

// MARK: - 成就模型

@Model
final class Achievement {

    // MARK: 属性

    /// 成就标识符，对应 AchievementDefinition.identifier，唯一约束
    @Attribute(.unique)
    var identifier: String

    /// 解锁时间
    var unlockedAt: Date

    /// 扩展数据（JSON 序列化的键值对）
    var metadataJSON: String

    // MARK: 计算属性

    /// 成就定义（从预设表中查找）
    var definition: AchievementDefinition? {
        AchievementsPreset.definition(for: identifier)
    }

    /// 解码后的元数据
    var metadata: [String: String] {
        get {
            guard let data = metadataJSON.data(using: .utf8),
                  let dict = try? JSONDecoder().decode([String: String].self, from: data)
            else { return [:] }
            return dict
        }
        set {
            if let data = try? JSONEncoder().encode(newValue),
               let json = String(data: data, encoding: .utf8) {
                metadataJSON = json
            }
        }
    }

    // MARK: 初始化

    init(
        identifier: String,
        unlockedAt: Date = Date(),
        metadata: [String: String] = [:]
    ) {
        self.identifier = identifier
        self.unlockedAt = unlockedAt
        self.metadataJSON = "{}"
        // 延迟设置以触发 metadata setter
        defer { self.metadata = metadata }
    }
}
