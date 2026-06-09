import SwiftUI
import Charts

// MARK: - 趋势图表

/// 使用 Swift Charts 绘制的番茄趋势图，支持折线/柱状切换
struct TrendChartView: View {

    // MARK: 数据

    let data: [DailyChartPoint]
    let period: ChartPeriod

    @State private var chartStyle: ChartStyle = .bar

    // MARK: 图表样式

    enum ChartStyle: String, CaseIterable {
        case bar = "Bar"
        case line = "Line"

        var sfSymbol: String {
            switch self {
            case .bar:  "chart.bar.fill"
            case .line: "chart.xyaxis.line"
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            // 标题行
            HStack {
                Text(period.label)
                    .font(.headline)

                Spacer()

                Picker(loc("Style"), selection: $chartStyle) {
                    ForEach(ChartStyle.allCases, id: \.self) { style in
                        Image(systemName: style.sfSymbol).tag(style)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 70)
            }

            // 图表
            if data.isEmpty {
                emptyChartPlaceholder
            } else {
                chartContent
                    .frame(height: 200)
            }

            // 汇总
            summaryRow
        }
    }

    // MARK: 图表内容

    @ViewBuilder
    private var chartContent: some View {
        Chart(data) { point in
            switch chartStyle {
            case .bar:
                BarMark(
                    x: .value("Date", point.label),
                    y: .value("Pomodoros", point.count)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [DesignSystem.Colors.tomato, DesignSystem.Colors.tomato.opacity(0.6)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .cornerRadius(4)

            case .line:
                LineMark(
                    x: .value("Date", point.label),
                    y: .value("Pomodoros", point.count)
                )
                .foregroundStyle(DesignSystem.Colors.tomato)
                .lineStyle(StrokeStyle(lineWidth: 2))

                AreaMark(
                    x: .value("Date", point.label),
                    y: .value("Pomodoros", point.count)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [DesignSystem.Colors.tomato.opacity(0.2), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
        }
        .chartXAxis {
            AxisMarks { _ in
                AxisValueLabel()
                    .font(.system(size: 10))
                    .foregroundStyle(Color.secondary)
            }
        }
        .chartYAxis {
            AxisMarks { _ in
                AxisValueLabel()
                    .font(.system(size: 10))
            }
        }
    }

    private var emptyChartPlaceholder: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Image(systemName: "chart.bar.xaxis")
                .font(.largeTitle)
                .foregroundColor(.secondary.opacity(0.5))
            Text(loc("No data for this period"))
                .font(.callout)
                .foregroundColor(.secondary)
        }
        .frame(height: 200)
        .frame(maxWidth: .infinity)
    }

    // MARK: 汇总行

    private var summaryRow: some View {
        let total = data.reduce(0) { $0 + $1.count }
        let avg = data.isEmpty ? 0.0 : Double(total) / Double(data.count)

        return HStack(spacing: DesignSystem.Spacing.xl) {
            LabeledContent(
                loc("Total"),
                value: "\(total) 🍅"
            )
            .font(.callout)

            LabeledContent(
                loc("Avg/Day"),
                value: String(format: "%.1f", avg)
            )
            .font(.callout)

            if let maxDay = data.max(by: { $0.count < $1.count }) {
                LabeledContent(
                    loc("Best"),
                    value: "\(maxDay.label): \(maxDay.count)"
                )
                .font(.callout)
            }
        }
    }
}

// MARK: - 数据模型

/// 图表的每日数据点
struct DailyChartPoint: Identifiable, Sendable {
    let id = UUID()
    let label: String
    let date: Date
    let count: Int
}

/// 图表时间周期
enum ChartPeriod: String, CaseIterable {
    case week = "Week"
    case month = "Month"
    case year = "Year"

    var label: String {
        switch self {
        case .week:  loc("This Week")
        case .month: loc("This Month")
        case .year:  loc("This Year")
        }
    }

    var days: Int {
        switch self {
        case .week:  7
        case .month: 30
        case .year:  365
        }
    }
}
