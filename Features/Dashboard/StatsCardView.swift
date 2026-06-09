import SwiftUI

// MARK: - 大号统计卡片

/// 仪表盘使用的大号统计卡片，带渐变背景
struct StatsCardView: View {
    let title: String
    let value: String
    let subtitle: String
    let systemImage: String
    var gradient: [Color] = [Color.blue, Color.purple]

    var body: some View {
        GlassmorphismCard {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                HStack {
                    Image(systemName: systemImage)
                        .font(.title3)
                        .foregroundColor(gradient.first)
                    Spacer()
                }

                Text(value)
                    .font(.title.bold())

                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary.opacity(0.7))
            }
        }
    }
}
