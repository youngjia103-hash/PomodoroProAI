// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PomodoroProAI",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "Pomodoro Pro AI",
            targets: ["PomodoroProAI"]
        )
    ],
    dependencies: [],  // 零外部依赖
    targets: [
        .executableTarget(
            name: "PomodoroProAI",
            path: ".",
            exclude: [
                "README.md",
                "AUDIT_REPORT.md",
                "STABILIZATION_REPORT.md",
                "UI_AUDIT.md",
                "UX_IMPROVEMENTS.md",
                "Package.swift",
                "run.sh",
                "Resources/Info.plist",
            ],
            sources: [
                "App/AppConfiguration.swift",
                "App/AppState.swift",
                "App/PomodoroProAIApp.swift",
                "Models/PomodoroTask.swift",
                "Models/FocusRecord.swift",
                "Models/DailyStats.swift",
                "Models/Achievement.swift",
                "Core/Timer/TimerState.swift",
                "Core/Timer/PomodoroSession.swift",
                "Core/Timer/TimerEngine.swift",
                "Components/CircularProgressView.swift",
                "Components/GlassmorphismCard.swift",
                "Components/VisualEffectBackground.swift",
                "Components/AnimatedCounterView.swift",
                "Components/PriorityBadge.swift",
                "Components/TagView.swift",
                "Core/Notification/NotificationService.swift",
                "Features/Timer/TimerViewModel.swift",
                "Features/Timer/TimerView.swift",
                "Features/Timer/FocusOverlayView.swift",
                "Features/MenuBar/MenuBarView.swift",
                "Features/Tasks/TaskViewModel.swift",
                "Features/Tasks/TaskRowView.swift",
                "Features/Tasks/TaskListView.swift",
                "Features/Settings/SettingsViewModel.swift",
                "Features/Settings/SettingsView.swift",
                "Core/Analytics/AnalyticsEngine.swift",
                "Features/Statistics/StatisticsViewModel.swift",
                "Features/Statistics/StatisticsView.swift",
                "Features/Statistics/HeatmapView.swift",
                "Features/Statistics/TrendChartView.swift",
                "Core/LocalizationEngine.swift",
                "Core/Audio/AudioService.swift",
                "Features/WhiteNoise/WhiteNoiseViewModel.swift",
                "Features/WhiteNoise/WhiteNoiseView.swift",
                "Features/Dashboard/DashboardViewModel.swift",
                "Features/Dashboard/DashboardView.swift",
                "Features/Dashboard/StatsCardView.swift",
                "Services/AIService.swift",
                "Services/ReportService.swift",
                "Services/ExportService.swift",
                "Features/AI/AIViewModel.swift",
                "Features/AI/AIAssistantView.swift",
                "Features/AI/AIReportView.swift",
                "Features/Achievements/AchievementsViewModel.swift",
                "Features/Achievements/AchievementsView.swift",
                "Features/Achievements/AchievementBadgeView.swift",
            ],
            resources: [
                .process("Resources/Localizable.xcstrings"),
                .process("Resources/Assets.xcassets"),
            ],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency"),
            ]
        )
    ]
)
