import SwiftUI
import Observation

// MARK: - 统计 ViewModel

@MainActor
@Observable
final class StatisticsViewModel {

    // MARK: 依赖

    private let analytics: AnalyticsEngine

    // MARK: UI 绑定

    var summary: AnalyticsSummary?
    var heatmapData: [Date: Int] = [:]
    var chartData: [DailyChartPoint] = []
    var selectedPeriod: ChartPeriod = .week
    var isLoading: Bool = false

    // MARK: 初始化

    init(analytics: AnalyticsEngine) {
        self.analytics = analytics
    }

    // MARK: 方法

    func loadData() async {
        isLoading = true
        await analytics.refresh()
        summary = analytics.summary
        heatmapData = analytics.heatmapData
        updateChartData()
        isLoading = false
    }

    func updateChartData() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        let days = selectedPeriod.days
        let points: [DailyChartPoint]

        if days <= 30 {
            // 按天展示
            points = (0..<days).compactMap { dayOffset in
                guard let date = calendar.date(byAdding: .day, value: -(days - 1 - dayOffset), to: today)
                else { return nil as DailyChartPoint? }

                let count = analytics.heatmapData[date] ?? 0
                let formatter = DateFormatter()
                formatter.dateFormat = days <= 7 ? "EEE" : "MM/dd"

                return DailyChartPoint(label: formatter.string(from: date), date: date, count: count)
            }
        } else {
            // 按月聚合
            var monthlyData: [String: (date: Date, count: Int)] = [:]
            let oneYearAgo = calendar.date(byAdding: .day, value: -365, to: today)!

            for (date, count) in analytics.heatmapData where date >= oneYearAgo {
                let monthKey = calendar.component(.month, from: date)
                let yearKey = calendar.component(.year, from: date)
                let key = "\(yearKey)-\(monthKey)"
                if var existing = monthlyData[key] {
                    existing.count += count
                    monthlyData[key] = existing
                } else {
                    monthlyData[key] = (date, count)
                }
            }

            points = monthlyData.values
                .sorted { $0.date < $1.date }
                .map { item in
                    let formatter = DateFormatter()
                    formatter.dateFormat = "MMM"
                    return DailyChartPoint(
                        label: formatter.string(from: item.date),
                        date: item.date,
                        count: item.count
                    )
                }
        }

        chartData = points
    }
}
