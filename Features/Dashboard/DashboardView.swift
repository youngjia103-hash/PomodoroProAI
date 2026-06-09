import SwiftUI

// MARK: - 仪表盘主页

struct DashboardView: View {
    @Environment(DashboardViewModel.self) private var viewModel

    @State private var isLoading = true

    var body: some View {
        ScrollView {
            VStack(spacing: DesignSystem.Spacing.lg) {
                todayOverview

                if isLoading {
                    VStack(spacing: DesignSystem.Spacing.md) {
                        ProgressView()
                        Text(loc("Loading statistics...")).font(.caption).foregroundColor(.secondary)
                    }
                    .frame(height: 200)
                } else if let summary = viewModel.summary, summary.totalPomodoros > 0 {
                    metricsGrid(summary)
                    if !viewModel.todayChartData.isEmpty {
                        GlassmorphismCard {
                            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                                Text(loc("Today's Focus Distribution")).font(.headline)
                                TrendChartView(data: viewModel.todayChartData, period: .week)
                                    .frame(height: 150)
                            }
                        }
                    }
                } else {
                    emptyState
                }
            }
            .padding(DesignSystem.Spacing.lg)
        }
        .scrollContentBackground(.hidden)
        // 背景由父级 ContentView 的 .glassBackground() 提供
        .task {
            isLoading = true
            await viewModel.loadData()
            isLoading = false
        }
    }

    private var emptyState: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Image(systemName: "chart.bar.xaxis").font(.system(size: 40)).foregroundColor(.secondary.opacity(0.4))
            Text(loc("No Data")).font(.headline)
            Text(loc("Complete your first pomodoro to see your focus statistics here.")).font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: 280)
        .padding(.vertical, DesignSystem.Spacing.xxl)
    }

    // MARK: 今日概览

    private var todayOverview: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            VStack(alignment: .leading, spacing: 4) {
                Text(loc("Good \(greeting)!")).font(.title2.bold())
                Text(loc("Let's make today productive.")).font(.subheadline).foregroundColor(.secondary)
            }
            Spacer()
        }
    }

    // MARK: 指标网格

    private func metricsGrid(_ summary: AnalyticsSummary) -> some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible()),
        ], spacing: DesignSystem.Spacing.md) {
            StatsCardView(
                title: loc("Today"),
                value: "\(viewModel.timer.completedPomodoros) 🍅",
                subtitle: loc("Focus: \(viewModel.timer.completedPomodoros * viewModel.timer.workDuration / 60) min"),
                systemImage: "clock.badge.checkmark",
                gradient: [DesignSystem.Colors.tomato, .orange]
            )
            StatsCardView(
                title: loc("Streak"),
                value: loc("\(summary.currentStreak) days"),
                subtitle: loc("Keep it up!"),
                systemImage: "flame.fill",
                gradient: [.orange, .red]
            )
            StatsCardView(
                title: loc("Total"),
                value: summary.formattedTotalPomodoros,
                subtitle: summary.formattedFocusHours,
                systemImage: "chart.bar.fill",
                gradient: [.green, DesignSystem.Colors.focusBlue]
            )
            StatsCardView(
                title: loc("Efficiency"),
                value: summary.formattedEfficiency,
                subtitle: loc("This month: \(summary.monthlyPomodoros)🍅"),
                systemImage: "gauge.with.dots.needle.33percent",
                gradient: [.purple, .pink]
            )
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:  return loc("Morning")
        case 12..<17: return loc("Afternoon")
        case 17..<22: return loc("Evening")
        default:      return loc("Night")
        }
    }
}
