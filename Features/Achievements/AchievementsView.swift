import SwiftUI

// MARK: - 成就展示页

struct AchievementsView: View {
    @Environment(AchievementsViewModel.self) private var viewModel

    private let columns = [
        GridItem(.adaptive(minimum: 110, maximum: 130), spacing: DesignSystem.Spacing.md),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: DesignSystem.Spacing.lg) {
                // 统计
                HStack {
                    Text(loc("Achievements")).font(.headline)
                    Spacer()
                    Text(loc("\(viewModel.unlockedAchievements.count)/\(AchievementsPreset.all.count) unlocked"))
                        .font(.caption).foregroundColor(.secondary)
                }

                // 分类展示
                ForEach(AchievementCategory.allCases, id: \.rawValue) { category in
                    categorySection(category)
                }
            }
            .padding(DesignSystem.Spacing.lg)
        }
        .scrollContentBackground(.hidden)
        // 背景由父级 ContentView 的 .glassBackground() 提供
        .overlay(alignment: .center) {
            // 解锁动画浮层
            if viewModel.showUnlockAnimation,
               let achievement = viewModel.recentlyUnlocked {
                UnlockOverlay(achievement: achievement) {
                    viewModel.showUnlockAnimation = false
                }
            }
        }
    }

    private func categorySection(_ category: AchievementCategory) -> some View {
        let definitions = AchievementsPreset.all.filter { $0.category == category }

        return GlassmorphismCard {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                Text(category.rawValue.capitalized).font(.subheadline.bold())

                LazyVGrid(columns: columns, spacing: DesignSystem.Spacing.md) {
                    ForEach(definitions) { def in
                        AchievementBadgeView(
                            definition: def,
                            isUnlocked: viewModel.isUnlocked(def.identifier)
                        )
                    }
                }
            }
        }
    }
}
