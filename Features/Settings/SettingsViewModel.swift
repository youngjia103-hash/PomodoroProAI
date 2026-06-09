import SwiftUI
import Observation

// MARK: - 设置 ViewModel

/// 管理应用偏好设置
///
/// 所有设置通过 @AppStorage 持久化到 UserDefaults，
/// 同时同步到 TimerEngine 实例。
@MainActor
@Observable
final class SettingsViewModel {

    // MARK: 依赖

    private let engine: TimerEngine
    private let appState: AppState

    // MARK: @AppStorage 绑定

    @ObservationIgnored
    @AppStorage("workDuration") var workDuration: Int = DesignSystem.TimerDefaults.workDuration

    @ObservationIgnored
    @AppStorage("shortBreakDuration") var shortBreakDuration: Int = DesignSystem.TimerDefaults.shortBreakDuration

    @ObservationIgnored
    @AppStorage("longBreakDuration") var longBreakDuration: Int = DesignSystem.TimerDefaults.longBreakDuration

    @ObservationIgnored
    @AppStorage("longBreakInterval") var longBreakInterval: Int = DesignSystem.TimerDefaults.longBreakInterval

    @ObservationIgnored
    @AppStorage("autoStartBreak") var autoStartBreak: Bool = DesignSystem.TimerDefaults.autoStartBreak

    @ObservationIgnored
    @AppStorage("autoStartWork") var autoStartWork: Bool = DesignSystem.TimerDefaults.autoStartWork

    @ObservationIgnored
    @AppStorage("soundEnabled") var soundEnabled: Bool = true

    @ObservationIgnored
    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = true

    @ObservationIgnored
    @AppStorage("deepseekKey") var deepseekKey: String = ""

    // 语言通过 AppState 管理，不再使用 @AppStorage
    var appLanguage: String { appState.currentLanguage.rawValue }

    // MARK: UI 绑定（分钟为单位，方便用户输入）

    var workMinutes: Int {
        get { workDuration / 60 }
        set {
            workDuration = newValue * 60
            engine.workDuration = workDuration
        }
    }

    var shortBreakMinutes: Int {
        get { shortBreakDuration / 60 }
        set {
            shortBreakDuration = newValue * 60
            engine.shortBreakDuration = shortBreakDuration
        }
    }

    var longBreakMinutes: Int {
        get { longBreakDuration / 60 }
        set {
            longBreakDuration = newValue * 60
            engine.longBreakDuration = longBreakDuration
        }
    }

    var longBreakIntervalValue: Int {
        get { longBreakInterval }
        set {
            longBreakInterval = newValue
            engine.longBreakInterval = newValue
        }
    }

    var autoStartBreakValue: Bool {
        get { autoStartBreak }
        set {
            autoStartBreak = newValue
            engine.autoStartBreak = newValue
        }
    }

    var autoStartWorkValue: Bool {
        get { autoStartWork }
        set {
            autoStartWork = newValue
            engine.autoStartWork = newValue
        }
    }

    var soundEnabledValue: Bool {
        get { soundEnabled }
        set { soundEnabled = newValue }
    }

    var notificationsEnabledValue: Bool {
        get { notificationsEnabled }
        set { notificationsEnabled = newValue }
    }

    var deepseekKeyValue: String {
        get { deepseekKey }
        set { deepseekKey = newValue }
    }

    /// DeepSeek API key 已配置
    var hasDeepseekKey: Bool {
        !deepseekKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// 当前语言（从 LocalizationEngine 读取）
    var currentLanguage: AppLanguage {
        appState.currentLanguage
    }

    /// 切换语言（即时生效，无需重启）
    func setLanguage(_ lang: AppLanguage) {
        appState.setLanguage(lang)
    }

    // MARK: 初始化

    init(engine: TimerEngine, appState: AppState) {
        self.engine = engine
        self.appState = appState
        syncToEngine()
    }

    // MARK: 方法

    /// 将 UserDefaults 中的值同步到引擎
    func syncToEngine() {
        engine.workDuration = workDuration
        engine.shortBreakDuration = shortBreakDuration
        engine.longBreakDuration = longBreakDuration
        engine.longBreakInterval = longBreakInterval
        engine.autoStartBreak = autoStartBreak
        engine.autoStartWork = autoStartWork
    }

    /// 重置为默认值
    func resetToDefaults() {
        workMinutes = 25
        shortBreakMinutes = 5
        longBreakMinutes = 15
        longBreakIntervalValue = 4
        autoStartBreakValue = true
        autoStartWorkValue = false
        soundEnabledValue = true
        notificationsEnabledValue = true
        syncToEngine()
    }
}

// MARK: - 时长预设

/// 可选的预设时长配置
enum DurationPreset: String, CaseIterable {
    case standard = "Standard"      // 25/5/15
    case extended = "Extended"      // 50/10/30
    case short = "Short Sprint"     // 15/3/10
    case custom = "Custom"

    var workMinutes: Int {
        switch self {
        case .standard: 25
        case .extended: 50
        case .short:    15
        case .custom:   25
        }
    }

    var shortBreakMinutes: Int {
        switch self {
        case .standard: 5
        case .extended: 10
        case .short:    3
        case .custom:   5
        }
    }

    var longBreakMinutes: Int {
        switch self {
        case .standard: 15
        case .extended: 30
        case .short:    10
        case .custom:   15
        }
    }

    var label: String {
        switch self {
        case .standard: loc("Standard (25/5/15)")
        case .extended: loc("Extended (50/10/30)")
        case .short:    loc("Short Sprint (15/3/10)")
        case .custom:   loc("Custom")
        }
    }
}

// MARK: - 语言选项

enum AppLanguage: String, CaseIterable {
    case system
    case chinese
    case english

    var label: String {
        switch self {
        case .system:  loc("System Default")
        case .chinese: loc("Simplified Chinese")
        case .english: loc("English")
        }
    }
}
