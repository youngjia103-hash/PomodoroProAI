import SwiftData
import Foundation
import os

// MARK: - 本地分析引擎

/// 本地统计计算引擎，从 SwiftData 读取数据并预计算各种指标
///
/// 所有计算结果缓存在 @MainActor 上，避免 View 中实时计算影响性能。
@MainActor
final class AnalyticsEngine {

    // MARK: 依赖

    private let modelContext: ModelContext

    // MARK: 缓存

    /// 日期 → 番茄数映射（热力图数据源）
    private(set) var heatmapData: [Date: Int] = [:]

    /// 每日统计列表（最近 365 天）
    private(set) var dailyStats: [DailyStats] = []

    /// 聚合指标缓存
    private var cachedSummary: AnalyticsSummary?

    // MARK: 初始化

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: 公开方法

    /// 刷新所有统计数据
    func refresh() async {
        await loadHeatmapData()
        await loadDailyStats()
        cachedSummary = nil
    }

    /// 获取聚合摘要（带缓存）
    var summary: AnalyticsSummary {
        if let cached = cachedSummary { return cached }
        let summary = computeSummary()
        cachedSummary = summary
        return summary
    }

    /// 获取指定日期范围的番茄数
    func pomodoroCount(from startDate: Date, to endDate: Date) -> Int {
        heatmapData
            .filter { $0.key >= startDate && $0.key <= endDate }
            .reduce(0) { $0 + $1.value }
    }

    /// 连续打卡天数（从今天往前数）
    var currentStreak: Int {
        let calendar = Calendar.current
        var streak = 0
        var date = calendar.startOfDay(for: Date())

        while true {
            let count = heatmapData[date] ?? 0
            if count > 0 {
                streak += 1
                guard let prev = calendar.date(byAdding: .day, value: -1, to: date) else { break }
                date = prev
            } else {
                // 允许今天为 0（还没开始）
                if streak == 0 {
                    guard let prev = calendar.date(byAdding: .day, value: -1, to: date) else { break }
                    date = prev
                    continue
                }
                break
            }
        }
        return streak
    }

    /// 本周番茄数
    var thisWeekPomodoros: Int {
        let calendar = Calendar.current
        guard let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))
        else { return 0 }
        return pomodoroCount(from: weekStart, to: Date())
    }

    /// 当日每小时番茄分布（从 FocusRecord 按 startTime.hour 聚合）
    func hourlyDistribution(for date: Date) -> [Int: Int] {
        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: date)
        guard let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) else { return [:] }

        let predicate = #Predicate<FocusRecord> {
            $0.startTime >= dayStart && $0.startTime < dayEnd && $0.phaseRaw == "work"
        }
        let descriptor = FetchDescriptor<FocusRecord>(predicate: predicate)
        guard let records = try? modelContext.fetch(descriptor) else { return [:] }

        var distribution: [Int: Int] = [:]
        for record in records {
            let hour = calendar.component(.hour, from: record.startTime)
            distribution[hour, default: 0] += 1
        }
        return distribution
    }

    // MARK: 私有方法

    /// 从 FocusRecord 加载热力图数据
    private func loadHeatmapData() async {
        let calendar = Calendar.current
        let oneYearAgo = calendar.date(byAdding: .day, value: -365, to: Date()) ?? Date()

        let predicate = #Predicate<FocusRecord> { $0.startTime >= oneYearAgo }
        let descriptor = FetchDescriptor<FocusRecord>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.startTime, order: .reverse)]
        )

        do {
            let records = try modelContext.fetch(descriptor)
            var data: [Date: Int] = [:]

            for record in records {
                let day = calendar.startOfDay(for: record.startTime)
                data[day, default: 0] += 1
            }

            heatmapData = data
        } catch {
            // intentionally ignored: 统计加载失败不影响核心功能
            Logger.analytics.warning("[AnalyticsEngine] Failed to load heatmap: \(error)")
        }
    }

    /// 从 DailyStats 加载日统计
    private func loadDailyStats() async {
        let descriptor = FetchDescriptor<DailyStats>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )

        do {
            dailyStats = try modelContext.fetch(descriptor)
        } catch {
            Logger.analytics.warning("[AnalyticsEngine] Failed to load daily stats: \(error)")
        }
    }

    /// 计算聚合摘要
    private func computeSummary() -> AnalyticsSummary {
        let allRecords = dailyStats

        let totalPomodoros = allRecords.reduce(0) { $0 + $1.completedPomodoros }
        let totalFocusSeconds = allRecords.reduce(0) { $0 + $1.totalFocusSeconds }
        let totalTasks = allRecords.reduce(0) { $0 + $1.completedTasks }
        let avgEfficiency = allRecords.isEmpty
            ? 0
            : allRecords.reduce(0.0) { $0 + $1.efficiencyScore } / Double(allRecords.count)

        // 本月数据
        let calendar = Calendar.current
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: Date()))!
        let thisMonth = allRecords.filter { stats in
            guard let date = stats.dateValue else { return false }
            return date >= monthStart
        }
        let monthlyPomodoros = thisMonth.reduce(0) { $0 + $1.completedPomodoros }
        let monthlyFocusMinutes = thisMonth.reduce(0) { $0 + $1.totalFocusSeconds } / 60

        return AnalyticsSummary(
            totalPomodoros: totalPomodoros,
            totalFocusHours: Double(totalFocusSeconds) / 3600.0,
            totalCompletedTasks: totalTasks,
            averageEfficiency: avgEfficiency,
            currentStreak: currentStreak,
            monthlyPomodoros: monthlyPomodoros,
            monthlyFocusMinutes: monthlyFocusMinutes
        )
    }
}

// MARK: - 统计摘要

struct AnalyticsSummary: Sendable {
    let totalPomodoros: Int
    let totalFocusHours: Double
    let totalCompletedTasks: Int
    let averageEfficiency: Double
    let currentStreak: Int
    let monthlyPomodoros: Int
    let monthlyFocusMinutes: Int

    var formattedFocusHours: String {
        String(format: "%.1f 小时", totalFocusHours)
    }

    var formattedEfficiency: String {
        String(format: "%.0f%%", averageEfficiency)
    }

    var formattedTotalPomodoros: String {
        if totalPomodoros >= 1000 {
            return String(format: "%.1fK", Double(totalPomodoros) / 1000.0)
        }
        return "\(totalPomodoros)"
    }
}
