import SwiftUI
import Observation

// MARK: - 仪表盘 ViewModel

@MainActor
@Observable
final class DashboardViewModel {

    // MARK: 依赖

    private let analytics: AnalyticsEngine
    let timer: TimerEngine

    // MARK: UI

    var summary: AnalyticsSummary?
    var recentActivity: [FocusRecord] = []
    var todayChartData: [DailyChartPoint] = []

    // MARK: 初始化

    init(analytics: AnalyticsEngine, timer: TimerEngine) {
        self.analytics = analytics
        self.timer = timer
    }

    func loadData() async {
        await analytics.refresh()
        summary = analytics.summary
        updateTodayChart()
    }

    private func updateTodayChart() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let now = Date()
        let hourly = analytics.hourlyDistribution(for: today)

        let hours = 8...22
        todayChartData = hours.compactMap { hour in
            guard let date = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: today),
                  date <= now else { return nil }
            return DailyChartPoint(
                label: String(format: "%02d:00", hour),
                date: date,
                count: hourly[hour] ?? 0
            )
        }
    }
}
