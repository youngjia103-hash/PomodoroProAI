import SwiftUI
import SwiftData
import AppKit

// MARK: - App 入口

/// Pomodoro Pro AI 主入口
///
/// 架构说明：
/// - TimerEngine 作为 @State 在最顶层持有，通过 .environment() 注入整个视图树
/// - SwiftData ModelContainer 通过 .modelContainer() 注入
/// - ViewModel 使用 @Observable，在所需 Scene 中构造并注入
/// - MenuBarExtra 常驻菜单栏，Main Window 可隐藏
@main
struct PomodoroProAIApp: App {

    // MARK: 全局状态

    @State private var engine = TimerEngine()
    @State private var appState = AppState()

    // MARK: SwiftData 容器

    let modelContainer: ModelContainer = {
        let schema = Schema([
            PomodoroTask.self,
            FocusRecord.self,
            DailyStats.self,
            Achievement.self,
        ])
        do {
            let modelConfiguration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                allowsSave: true
            )
            return try ModelContainer(
                for: schema,
                configurations: [modelConfiguration]
            )
        } catch {
            // 数据持久化失败时使用内存模式降级
            let memConfig = ModelConfiguration(isStoredInMemoryOnly: true)
            let fallback = try! ModelContainer(for: schema, configurations: [memConfig])
            return fallback
        }
    }()

    // MARK: Scene

    var body: some Scene {
        // 主窗口（单实例，通过 MenuBar 或 Dock 恢复）
        Window("Pomodoro Pro AI", id: "main") {
            ContentView()
                .environment(engine)
                .environment(appState)
                .environment(\.locale, appState.locale)
                .modelContainer(modelContainer)
                .onAppear {
                    setupMainWindow()
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultSize(width: 520, height: 640)

        // 任务管理窗口（单实例）
        Window("Tasks", id: "tasks") {
            TaskListWindow()
                .environment(engine)
                .environment(appState)
                .environment(\.locale, appState.locale)
                .modelContainer(modelContainer)
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 400, height: 500)

        // 设置窗口（单实例）
        Window("Settings", id: "settings") {
            SettingsWindow()
                .environment(engine)
                .environment(appState)
                .environment(\.locale, appState.locale)
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 480, height: 380)

        // 菜单栏常驻
        MenuBarExtra {
            MenuBarView()
                .environment(engine)
                .environment(appState)
                .environment(\.locale, appState.locale)
                .modelContainer(modelContainer)
        } label: {
            MenuBarLabel(engine: engine)
        }
        .menuBarExtraStyle(.window)
    }

    // MARK: 窗口配置

    /// 配置主窗口外观 — 毛玻璃风格
    private func setupMainWindow() {
        if let window = NSApplication.shared.windows.first(where: { $0.title == "Pomodoro Pro AI" })
            ?? NSApplication.shared.mainWindow {

            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.styleMask.insert(.fullSizeContentView)
            window.isMovableByWindowBackground = true
            // 毛玻璃由 SwiftUI .background(.ultraThinMaterial) 提供
            window.backgroundColor = NSColor.windowBackgroundColor
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            window.makeKeyAndOrderFront(nil)
        }
        NSApp.activate(ignoringOtherApps: true)
    }
}

// MARK: - 主内容视图

/// 主窗口根视图 — 全部 7 个功能模块
private struct ContentView: View {
    @Environment(TimerEngine.self) private var engine
    @Environment(\.modelContext) private var modelContext

    @State private var timerVM: TimerViewModel?
    @State private var taskVM: TaskViewModel?
    @State private var analytics: AnalyticsEngine?
    @State private var dashboardVM: DashboardViewModel?
    @State private var statsVM: StatisticsViewModel?
    @State private var aiVM: AIViewModel?
    @State private var selectedTab: MainTab = .timer

    var body: some View {
        VStack(spacing: 0) {
            // 顶部 Tab 切换 — 毛玻璃条
            Picker(loc("Tab"), selection: $selectedTab) {
                ForEach(MainTab.allCases, id: \.self) { tab in
                    Label(tab.label, systemImage: tab.sfSymbol)
                        .tag(tab)
                }
            }
            .font(.caption2)
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .padding(.vertical, 6)

            GlassDivider()

            // 内容区
            Group {
                if let timerVM, let taskVM {
                    switch selectedTab {
                    case .timer:
                        TimerView().environment(timerVM)
                    case .tasks:
                        TaskListView().environment(taskVM).environment(timerVM)
                    case .dashboard:
                        if let dashboardVM { DashboardView().environment(dashboardVM) }
                    case .statistics:
                        if let statsVM { StatisticsView().environment(statsVM) }
                    case .ai:
                        if let aiVM { AIAssistantView().environment(aiVM) }
                    }
                } else {
                    ProgressView()
                }
            }
            .frame(maxHeight: .infinity)
        }
        .background(.ultraThinMaterial)
        .onAppear {
            let timerVM = TimerViewModel(engine: engine, modelContext: modelContext)
            let taskVM = TaskViewModel(modelContext: modelContext)
            let analytics = AnalyticsEngine(modelContext: modelContext)
            let dashVM = DashboardViewModel(analytics: analytics, timer: engine)
            let sVM = StatisticsViewModel(analytics: analytics)
            let key = UserDefaults.standard.string(forKey: "deepseekKey") ?? ""
            let aiService = AIService(apiKey: key, provider: .deepseek)
            let aVM = AIViewModel(aiService: aiService, analytics: analytics)

            self.timerVM = timerVM
            self.taskVM = taskVM
            self.analytics = analytics
            self.dashboardVM = dashVM
            self.statsVM = sVM
            self.aiVM = aVM

            // 预加载统计数据
            Task {
                await analytics.refresh()
                await sVM.loadData()
                await dashVM.loadData()
            }
        }
    }
}

// MARK: - 任务列表独立窗口

private struct TaskListWindow: View {
    @Environment(TimerEngine.self) private var engine
    @Environment(\.modelContext) private var modelContext

    @State private var taskVM: TaskViewModel?
    @State private var timerVM: TimerViewModel?

    var body: some View {
        Group {
            if let taskVM, let timerVM {
                TaskListView()
                    .environment(taskVM)
                    .environment(timerVM)
            } else {
                ProgressView()
                    .onAppear {
                        taskVM = TaskViewModel(modelContext: modelContext)
                        timerVM = TimerViewModel(engine: engine, modelContext: modelContext)
                    }
            }
        }
        .frame(minWidth: 360, minHeight: 400)
        .onAppear { NSApp.activate(ignoringOtherApps: true) }
    }
}

// MARK: - 设置独立窗口

private struct SettingsWindow: View {
    @Environment(TimerEngine.self) private var engine
    @Environment(AppState.self) private var appState

    @State private var settingsVM: SettingsViewModel?

    var body: some View {
        Group {
            if let settingsVM {
                SettingsView()
                    .environment(settingsVM)
            } else {
                ProgressView()
                    .onAppear {
                        settingsVM = SettingsViewModel(engine: engine, appState: appState)
                    }
            }
        }
    }
}

// MARK: - 主 Tab 枚举

private enum MainTab: String, CaseIterable {
    case timer
    case tasks
    case dashboard
    case statistics
    case ai

    var sfSymbol: String {
        switch self {
        case .timer:        "timer"
        case .tasks:        "list.bullet"
        case .dashboard:    "square.grid.2x2"
        case .statistics:   "chart.bar.fill"
        case .ai:           "brain"
        }
    }

    var label: String {
        switch self {
        case .timer:        loc("Timer")
        case .tasks:        loc("Tasks")
        case .dashboard:    loc("Dashboard")
        case .statistics:   loc("Stats")
        case .ai:           loc("AI")
        }
    }
}
