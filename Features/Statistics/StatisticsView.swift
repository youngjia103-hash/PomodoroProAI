import SwiftUI

// MARK: - 统计视图

struct StatisticsView: View {
    @Environment(StatisticsViewModel.self) private var viewModel
    @State private var hasLoaded = false

    var body: some View {
        ScrollView {
            VStack(spacing: DesignSystem.Spacing.lg) {
                if viewModel.isLoading && !hasLoaded {
                    VStack(spacing: DesignSystem.Spacing.md) {
                        ProgressView()
                        Text(loc("Loading statistics...")).font(.caption).foregroundColor(.secondary)
                    }
                    .frame(height: 200)
                } else if viewModel.summary?.totalPomodoros == 0 && viewModel.heatmapData.isEmpty {
                    VStack(spacing: DesignSystem.Spacing.md) {
                        Image(systemName: "chart.bar.xaxis").font(.system(size: 40)).foregroundColor(.secondary.opacity(0.4))
                        Text(loc("No Data")).font(.headline)
                        Text(loc("Statistics charts will appear here after completing pomodoros.")).font(.caption).foregroundColor(.secondary)
                    }
                    .frame(maxWidth: 280)
                    .padding(.vertical, DesignSystem.Spacing.xxl)
                } else {
                    if let summary = viewModel.summary, summary.totalPomodoros > 0 {
                        summaryCards(summary)
                    }
                    GlassmorphismCard {
                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                            Text(loc("Activity")).font(.headline)
                            HeatmapView(data: viewModel.heatmapData).frame(maxWidth: .infinity)
                        }
                    }
                    GlassmorphismCard {
                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                            Picker(loc("Period"), selection: Binding(
                                get: { viewModel.selectedPeriod },
                                set: { new in
                                    viewModel.selectedPeriod = new
                                    viewModel.updateChartData()
                                }
                            )) {
                                ForEach(ChartPeriod.allCases, id: \.rawValue) { t in Text(t.label).tag(t) }
                            }
                            .pickerStyle(.segmented).labelsHidden()
                            TrendChartView(data: viewModel.chartData, period: viewModel.selectedPeriod)
                        }
                    }
                }
            }
            .padding(DesignSystem.Spacing.lg)
        }
        .scrollContentBackground(.hidden)
        // 背景由父级 ContentView 的 .glassBackground() 提供
        .task {
            await viewModel.loadData()
            hasLoaded = true
        }
    }

    // MARK: 摘要卡片

    private func summaryCards(_ summary: AnalyticsSummary) -> some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible()),
        ], spacing: DesignSystem.Spacing.md) {
            StatCard(
                title: loc("Total Pomodoros"),
                value: summary.formattedTotalPomodoros,
                systemImage: "leaf.fill",
                color: .green
            )
            StatCard(
                title: loc("Focus Time"),
                value: summary.formattedFocusHours,
                systemImage: "clock.fill",
                color: .blue
            )
            StatCard(
                title: loc("Current Streak"),
                value: "\(summary.currentStreak) 🔥",
                systemImage: "flame.fill",
                color: .orange
            )
            StatCard(
                title: loc("Avg Efficiency"),
                value: summary.formattedEfficiency,
                systemImage: "gauge.with.dots.needle.33percent",
                color: .purple
            )
        }
    }
}

// MARK: - 统计卡片

private struct StatCard: View {
    let title: String
    let value: String
    let systemImage: String
    let color: Color

    var body: some View {
        GlassmorphismCard {
            HStack(spacing: DesignSystem.Spacing.md) {
                Image(systemName: systemImage)
                    .font(.title2)
                    .foregroundColor(color)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text(value)
                        .font(.title2.bold())
                    Text(title)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
        }
    }
}
