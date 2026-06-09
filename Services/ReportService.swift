import Foundation
import AppKit

// MARK: - 报告生成服务

/// 生成 Markdown/PDF 格式的专注报告
@MainActor
final class ReportService {

    // MARK: 模板

    /// 生成 Markdown 日报
    func generateDailyMarkdown(summary: AnalyticsSummary, records: [FocusRecord], tasks: [PomodoroTask]) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long

        let completedTasks = tasks.filter(\.isCompleted)

        return """
        # 🍅 每日专注报告 — \(formatter.string(from: Date()))

        ## 概览
        - **已完成番茄**: \(summary.totalPomodoros)
        - **专注时间**: \(String(format: "%.1f", summary.totalFocusHours)) 小时
        - **完成任务**: \(completedTasks.count)
        - **效率**: \(String(format: "%.0f", summary.averageEfficiency))%

        ## 已完成任务
        \(completedTasks.map { "- \($0.title) (\($0.completedPomodoros)/\($0.estimatedPomodoros) 🍅)" }.joined(separator: "\n"))

        ## 专注记录
        \(records.prefix(20).map { record in
            "  - \(record.phase.displayName): \(record.formattedDuration) at \(formatTime(record.startTime))"
        }.joined(separator: "\n"))

        ## 备注
        今天做得很好！继续保持动力。记得定时休息，补充水分。

        ---
        *由 Pomodoro Pro AI 生成*
        """

    }

    /// 生成 Markdown 周报
    func generateWeeklyMarkdown(summaries: [DailyStats]) -> String {
        let totalPomodoros = summaries.reduce(0) { $0 + $1.completedPomodoros }
        let totalFocus = summaries.reduce(0) { $0 + $1.totalFocusSeconds }
        let avgEfficiency = summaries.isEmpty ? 0
            : summaries.reduce(0.0) { $0 + $1.efficiencyScore } / Double(summaries.count)

        let formatter = DateFormatter()
        formatter.dateStyle = .medium

        let dateRange: String
        if let first = summaries.first?.dateValue,
           let last = summaries.last?.dateValue {
            dateRange = "\(formatter.string(from: first)) — \(formatter.string(from: last))"
        } else {
            dateRange = loc("This Week")
        }

        return """
        # 🍅 每周专注报告 — \(dateRange)

        ## 概览
        - **番茄总数**: \(totalPomodoros)
        - **总专注时间**: \(String(format: "%.1f", Double(totalFocus) / 3600.0)) 小时
        - **平均效率**: \(String(format: "%.0f", avgEfficiency))%
        - **活跃天数**: \(summaries.filter { $0.completedPomodoros > 0 }.count)/\(summaries.count)

        ## 每日明细
        \(summaries.map { stats in
            let bar = String(repeating: "█", count: min(stats.completedPomodoros, 20))
            return "  - \(stats.date): \(bar) \(stats.completedPomodoros)🍅 (\(stats.formattedFocusTime))"
        }.joined(separator: "\n"))

        ## 分析洞察
        \(generateInsights(summaries: summaries))

        ---
        *由 Pomodoro Pro AI 生成*
        """
    }

    /// 导出为 RTF 格式（保留基本格式）
    func exportToPDF(markdown: String) -> Data? {
        // 简化版：使用 NSAttributedString 导出 RTF
        let plainText = markdown
            .replacingOccurrences(of: "#", with: "")
            .replacingOccurrences(of: "*", with: "")
            .replacingOccurrences(of: "-", with: "•")

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = 6
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12),
            .paragraphStyle: paragraphStyle,
        ]

        let attributedText = NSAttributedString(string: plainText, attributes: attributes)
        return attributedText.rtf(
            from: NSRange(location: 0, length: attributedText.length),
            documentAttributes: [:]
        )
    }

    // MARK: 私有

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private func generateInsights(summaries: [DailyStats]) -> String {
        let active = summaries.filter { $0.completedPomodoros > 0 }
        if active.isEmpty { return loc("No focus sessions this week.") }

        let bestDay = summaries.max(by: { $0.completedPomodoros < $1.completedPomodoros })
        let avgPomodoros = active.isEmpty ? 0 : active.count / summaries.count

        var insights = ""
        if let best = bestDay {
            insights += "- 最佳日: \(best.date) \(best.completedPomodoros) 个番茄\n"
        }
        insights += "- 平均: \(avgPomodoros) 个番茄/天\n"

        if summaries.count >= 5 && active.count >= 5 {
            insights += "- 非常稳定！本周 5 天以上保持活跃。\n"
        }

        return insights
    }
}
