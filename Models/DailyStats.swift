import SwiftData
import Foundation

// MARK: - 日统计模型

@Model
final class DailyStats {

    // MARK: 属性

    /// 日期标识，格式 "yyyy-MM-dd"，唯一约束
    @Attribute(.unique)
    var date: String

    /// 当日总专注秒数
    var totalFocusSeconds: Int

    /// 当日完成番茄数
    var completedPomodoros: Int

    /// 当日完成任务数
    var completedTasks: Int

    /// 当日最长连续专注（秒）
    var longestStreakSeconds: Int

    /// 效率评分（0.0 ~ 100.0）
    /// 计算规则：完成率 × 专注密度 × 连续性加权
    var efficiencyScore: Double

    // MARK: 计算属性

    /// 总专注时间（格式化）
    var formattedFocusTime: String {
        let hours = totalFocusSeconds / 3600
        let minutes = (totalFocusSeconds % 3600) / 60
        if hours > 0 {
            return String(format: "%d小时 %02d分钟", hours, minutes)
        }
        return String(format: "%d分钟", minutes)
    }

    /// 最长连续专注（格式化）
    var formattedLongestStreak: String {
        let minutes = longestStreakSeconds / 60
        return String(format: "%d 分钟", minutes)
    }

    /// 当日日期对象
    var dateValue: Date? {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: date)
    }

    // MARK: 初始化

    init(
        date: String,
        totalFocusSeconds: Int = 0,
        completedPomodoros: Int = 0,
        completedTasks: Int = 0,
        longestStreakSeconds: Int = 0,
        efficiencyScore: Double = 0
    ) {
        self.date = date
        self.totalFocusSeconds = totalFocusSeconds
        self.completedPomodoros = completedPomodoros
        self.completedTasks = completedTasks
        self.longestStreakSeconds = longestStreakSeconds
        self.efficiencyScore = min(100, max(0, efficiencyScore))
    }

    /// 便捷构造：用今日日期创建
    convenience init(today: Date = Date()) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        self.init(date: formatter.string(from: today))
    }

    // MARK: 方法

    /// 根据专注记录更新统计
    /// - Parameter record: 刚完成的 FocusRecord
    func incorporate(record: FocusRecord) {
        let actualSeconds = Int(record.duration)

        totalFocusSeconds += actualSeconds
        completedPomodoros += 1

        if record.phase == .work {
            longestStreakSeconds = max(longestStreakSeconds, actualSeconds)
        }

        // 重新计算效率评分
        efficiencyScore = recalculateEfficiency()
    }

    /// 效率评分计算
    /// 公式：min(100, (实际专注 / 计划时长) × 80 + 连续系数 × 20)
    private func recalculateEfficiency() -> Double {
        // 基础分：按完成的番茄数估算（每个完整番茄 25 分钟计）
        let plannedSeconds = completedPomodoros * DesignSystem.TimerDefaults.workDuration
        guard plannedSeconds > 0 else { return 0 }

        let completionRatio = Double(totalFocusSeconds) / Double(plannedSeconds)
        let completionScore = min(1.0, completionRatio) * 80

        // 连续系数：最长连续超过 25 分钟满分
        let streakRatio = Double(longestStreakSeconds) / Double(DesignSystem.TimerDefaults.workDuration)
        let streakScore = min(1.0, streakRatio) * 20

        return min(100, completionScore + streakScore)
    }
}

// MARK: - 日期工具扩展

extension DailyStats {
    /// 今日日期字符串
    static var todayString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
}
