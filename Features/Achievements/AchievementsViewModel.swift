import SwiftUI
import SwiftData
import Observation
import os

// MARK: - 成就 ViewModel

@MainActor
@Observable
final class AchievementsViewModel {

    private let modelContext: ModelContext

    var unlockedAchievements: [Achievement] = []
    var recentlyUnlocked: Achievement?
    var showUnlockAnimation: Bool = false

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadAchievements()
    }

    /// 加载已解锁的成就
    func loadAchievements() {
        let descriptor = FetchDescriptor<Achievement>(
            sortBy: [SortDescriptor(\.unlockedAt, order: .reverse)]
        )
        unlockedAchievements = (try? modelContext.fetch(descriptor)) ?? []
    }

    /// 检查并解锁成就
    func checkAndUnlock(
        totalPomodoros: Int,
        currentStreak: Int,
        completedTasks: Int,
        tags: [String]
    ) {
        let conditions: [(String, Bool)] = [
            ("streak_3", currentStreak >= 3),
            ("streak_7", currentStreak >= 7),
            ("streak_30", currentStreak >= 30),
            ("pomodoro_10", totalPomodoros >= 10),
            ("pomodoro_100", totalPomodoros >= 100),
            ("pomodoro_1000", totalPomodoros >= 1000),
            ("tasks_10", completedTasks >= 10),
            ("tasks_50", completedTasks >= 50),
            ("variety_tags", Set(tags).count >= 5),
        ]

        for (identifier, condition) in conditions where condition {
            unlock(identifier: identifier)
        }
    }

    /// 是否为已解锁成就
    func isUnlocked(_ identifier: String) -> Bool {
        unlockedAchievements.contains { $0.identifier == identifier }
    }

    // MARK: 私有

    private func unlock(identifier: String) {
        guard !isUnlocked(identifier) else { return }

        let achievement = Achievement(identifier: identifier)
        modelContext.insert(achievement)

        do {
            try modelContext.save()
            recentlyUnlocked = achievement
            showUnlockAnimation = true

            // 3 秒后隐藏动画
            Task {
                try? await Task.sleep(for: .seconds(3))
                showUnlockAnimation = false
            }

            loadAchievements()
        } catch {
            Logger.data.warning("[Achievements] Failed to unlock: \(error)")
        }
    }
}
