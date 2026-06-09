import SwiftUI

// MARK: - 成就徽章

struct AchievementBadgeView: View {
    let definition: AchievementDefinition
    let isUnlocked: Bool

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            ZStack {
                Circle()
                    .fill(isUnlocked
                          ? LinearGradient(
                            colors: [.yellow, .orange],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing)
                          : LinearGradient(
                            colors: [Color.secondary.opacity(0.3), Color.secondary.opacity(0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing))

                Image(systemName: definition.sfSymbol)
                    .font(.title2)
                    .foregroundColor(isUnlocked ? .white : .secondary.opacity(0.5))
            }
            .frame(width: 64, height: 64)

            Text(definition.title)
                .font(.caption.bold())
                .multilineTextAlignment(.center)
                .foregroundColor(isUnlocked ? .primary : .secondary)

            Text(definition.description)
                .font(.caption2)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(width: 100)
    }
}

// MARK: - 解锁动画浮层

struct UnlockOverlay: View {
    let achievement: Achievement
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            if let def = achievement.definition {
                Image(systemName: def.sfSymbol)
                    .font(.system(size: 64))
                    .foregroundStyle(
                        LinearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom)
                    )
                    .shadow(color: .orange.opacity(0.5), radius: 20)

                Text(loc("Achievement Unlocked!")).font(.title2.bold())
                Text(def.title).font(.headline)
                Text(def.description).font(.subheadline).foregroundColor(.secondary)
            }
        }
        .padding(DesignSystem.Spacing.xl)
        .background(.ultraThickMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(radius: 20)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                onDismiss()
            }
        }
    }
}
