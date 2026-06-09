import SwiftUI

// MARK: - GitHub 风格热力图

/// 纯 Canvas 实现的 GitHub 风格贡献热力图
///
/// 显示过去 52 周的专注数据，5 级色深。
/// Hover 显示日期和番茄数，点击某天可触发回调。
struct HeatmapView: View {
    let data: [Date: Int]
    var onDayTapped: ((Date) -> Void)?

    // MARK: 配置

    private let cellSize: CGFloat = 12
    private let cellSpacing: CGFloat = 3
    private let weeksToShow = 52
    private let dayLabels = ["", "一", "", "三", "", "五", ""]

    @State private var hoveredDate: Date?
    @State private var hoveredPoint: CGPoint?

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            // 月份标签行
            monthLabels

            // 热力图主体
            HStack(alignment: .top, spacing: cellSpacing) {
                // 星期标签
                weekdayLabels

                // 格子矩阵
                Canvas { context, size in
                    drawGrid(context: &context, size: size)
                }
                .frame(
                    width: CGFloat(weeksToShow) * (cellSize + cellSpacing),
                    height: 7 * (cellSize + cellSpacing)
                )
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let col = Int(value.location.x / (cellSize + cellSpacing))
                            let row = Int(value.location.y / (cellSize + cellSpacing))
                            if let date = dateForPosition(col: col, row: row) {
                                hoveredDate = date
                            }
                        }
                        .onEnded { value in
                            let col = Int(value.location.x / (cellSize + cellSpacing))
                            let row = Int(value.location.y / (cellSize + cellSpacing))
                            if let date = dateForPosition(col: col, row: row) {
                                onDayTapped?(date)
                            }
                        }
                )
            }

            // 图例
            legendRow
        }
    }

    // MARK: 月份标签

    private var monthLabels: some View {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        // 计算每周起始日期
        var weeks: [Date] = []
        let totalDays = weeksToShow * 7
        let startDate = calendar.date(byAdding: .day, value: -totalDays + 1, to: today)!
        for weekOffset in 0..<weeksToShow {
            if let weekStart = calendar.date(byAdding: .day, value: weekOffset * 7, to: startDate) {
                weeks.append(weekStart)
            }
        }

        return HStack(spacing: cellSpacing) {
            // 为星期标签留空
            Color.clear.frame(width: 30)

            ForEach(Array(weeks.enumerated()), id: \.offset) { index, weekStart in
                let month = calendar.component(.month, from: weekStart)
                // 仅在新月开始时显示标签
                if index == 0 || calendar.component(.month, from: weeks[max(0, index - 1)]) != month {
                    Text(monthAbbreviation(month))
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                        .frame(width: cellSize, alignment: .leading)
                } else {
                    Color.clear.frame(width: cellSize)
                }
            }
        }
        .padding(.leading, 34)
    }

    // MARK: 星期标签

    private var weekdayLabels: some View {
        VStack(alignment: .trailing, spacing: cellSpacing) {
            ForEach(0..<7, id: \.self) { row in
                Text(dayLabels[row])
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
                    .frame(height: cellSize)
            }
        }
        .frame(width: 30)
    }

    // MARK: Canvas 绘制

    private func drawGrid(context: inout GraphicsContext, size: CGSize) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let totalDays = weeksToShow * 7
        let startDate = calendar.date(byAdding: .day, value: -totalDays + 1, to: today)!

        for weekOffset in 0..<weeksToShow {
            for dayOffset in 0..<7 {
                guard let date = calendar.date(byAdding: .day, value: weekOffset * 7 + dayOffset, to: startDate)
                else { continue }

                let count = data[date] ?? 0
                let color = cellColor(for: count)

                let x = CGFloat(weekOffset) * (cellSize + cellSpacing)
                let y = CGFloat(dayOffset) * (cellSize + cellSpacing)

                let rect = CGRect(x: x, y: y, width: cellSize, height: cellSize)
                let path = Path(roundedRect: rect, cornerRadius: 2)
                context.fill(path, with: .color(color))
            }
        }
    }

    // MARK: 图例

    private var legendRow: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Spacer()
            Text(loc("Less"))
                .font(.system(size: 9))
                .foregroundColor(.secondary)
            ForEach(0..<5, id: \.self) { level in
                RoundedRectangle(cornerRadius: 2)
                    .fill(legendColor(for: level))
                    .frame(width: cellSize, height: cellSize)
            }
            Text(loc("More"))
                .font(.system(size: 9))
                .foregroundColor(.secondary)
        }
    }

    // MARK: 辅助方法

    private func cellColor(for count: Int) -> Color {
        switch count {
        case 0:      Color.primary.opacity(0.06)
        case 1...2:  Color.green.opacity(0.2)
        case 3...4:  Color.green.opacity(0.4)
        case 5...7:  Color.green.opacity(0.6)
        default:     Color.green.opacity(0.85)
        }
    }

    private func legendColor(for level: Int) -> Color {
        let counts = [0, 1, 3, 5, 8]
        return cellColor(for: counts[level])
    }

    private func dateForPosition(col: Int, row: Int) -> Date? {
        guard col >= 0, col < weeksToShow, row >= 0, row < 7 else { return nil }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let totalDays = weeksToShow * 7
        let startDate = calendar.date(byAdding: .day, value: -totalDays + 1, to: today)!
        return calendar.date(byAdding: .day, value: col * 7 + row, to: startDate)
    }

    private func monthAbbreviation(_ month: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"
        let components = DateComponents(month: month, day: 1)
        if let date = Calendar.current.date(from: components) {
            return formatter.string(from: date)
        }
        return ""
    }
}
