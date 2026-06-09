import SwiftUI
import Observation
import AppKit

// MARK: - 全局应用状态

/// 管理全局运行时状态：语言切换
///
/// 使用 LocalizationEngine 读取 xcstrings JSON，
/// 语言切换即时生效，无需重启。
@MainActor
@Observable
final class AppState {

    // MARK: 状态

    /// 触发视图刷新的计数器
    private(set) var refreshToken: Int = 0

    // MARK: 公开 API

    /// 当前 locale
    var locale: Locale {
        LocalizationEngine.shared.locale
    }

    /// 当前语言
    var currentLanguage: AppLanguage {
        LocalizationEngine.shared.currentAppLanguage
    }

    /// 可用语言列表
    var availableLanguages: [AppLanguage] {
        LocalizationEngine.shared.availableLanguages
    }

    /// 切换语言（即时生效，无需重启）
    func setLanguage(_ lang: AppLanguage) {
        LocalizationEngine.shared.switchLanguage(lang)
        refreshToken += 1
    }

    /// 重启应用
    func restartApp() {
        let executableURL = Bundle.main.executableURL
            ?? Bundle.main.bundleURL.appendingPathComponent("Contents/MacOS/Pomodoro Pro AI")

        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true

        NSWorkspace.shared.openApplication(
            at: executableURL,
            configuration: config
        ) { _, _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                NSApplication.shared.terminate(nil)
            }
        }
    }
}
