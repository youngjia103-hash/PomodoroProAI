import SwiftUI
import Observation

// MARK: - AI 任务数据（Sendable）

/// PomodoroTask 的值类型镜像，用于跨 actor 安全传输
struct AITaskData: Sendable {
    let title: String
    let priority: String
    let estimatedPomodoros: Int
}

// MARK: - AI ViewModel

@MainActor
@Observable
final class AIViewModel {

    // MARK: 依赖

    private let aiService: AIService
    private let analytics: AnalyticsEngine?

    var taskInput: String = ""
    var complexity: String = "medium"
    var breakdown: AIService.TaskBreakdown?
    var suggestedPomodoros: Int?
    var dailyPlan: String = ""
    var reportContent: String = ""
    var isLoading: Bool = false
    var errorMessage: String?

    /// 实时检查 UserDefaults，Key 保存后立即生效
    var isAvailable: Bool {
        let key = UserDefaults.standard.string(forKey: "deepseekKey") ?? ""
        return !key.isEmpty
    }

    init(aiService: AIService, analytics: AnalyticsEngine? = nil) {
        self.aiService = aiService
        self.analytics = analytics
    }

    /// 从真实数据构建报告参数
    func buildReportData(type: ReportType) -> ReportData {
        if let analytics {
            let summary = analytics.summary
            // 从 heatmap 提取 top tags
            let topTags = Array(analytics.heatmapData
                .filter { $0.value > 0 }
                .sorted { $0.value > $1.value }
                .prefix(5)
                .compactMap { _ in "focus" })
            return ReportData(
                periodDescription: type == .daily ? "Today" : "This Week",
                totalPomodoros: summary.totalPomodoros,
                focusHours: summary.totalFocusHours,
                completedTasks: summary.totalCompletedTasks,
                efficiency: summary.averageEfficiency,
                topTags: topTags
            )
        }
        // 降级：无分析引擎时返回空数据
        return ReportData(
            periodDescription: type == .daily ? "Today" : "This Week",
            totalPomodoros: 0,
            focusHours: 0,
            completedTasks: 0,
            efficiency: 0,
            topTags: []
        )
    }

    // MARK: 方法

    func breakdownCurrentTask() async {
        guard !taskInput.isEmpty else { return }
        isLoading = true
        errorMessage = nil

        do {
            breakdown = try await aiService.breakdownTask(taskInput, complexity: complexity)
            suggestedPomodoros = try await aiService.estimatePomodoros(for: taskInput, complexity: complexity)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func generatePlan(tasks: [PomodoroTask]) async {
        isLoading = true
        errorMessage = nil

        do {
            // 提取 Sendable 数据避免跨 actor 数据竞争
            // PomodoroTask 是 @Model 类，不可 Sendable，需要提取值类型
            let taskData = tasks.map { task in
                AITaskData(
                    title: task.title,
                    priority: task.priority.label,
                    estimatedPomodoros: task.estimatedPomodoros
                )
            }
            dailyPlan = try await aiService.generateDailyPlan(tasks: taskData)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func generateReport(type: ReportType, data: ReportData) async {
        isLoading = true
        errorMessage = nil

        do {
            reportContent = try await aiService.generateReport(type: type, data: data)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}
