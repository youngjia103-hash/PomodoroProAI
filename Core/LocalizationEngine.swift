import Foundation

// MARK: - 运行时本地化引擎

/// 直接读取 Localizable.xcstrings JSON 文件，提供运行时语言切换。
///
/// 不依赖 Bundle.localizedString / loc()，
/// 因此不受 SPM 资源限制，切换语言即时生效无需重启。
final class LocalizationEngine {

    // MARK: 单例

    nonisolated(unsafe) static let shared = LocalizationEngine()

    // MARK: 数据

    /// key(en) → [langCode → translatedValue]
    private var translations: [String: [String: String]] = [:]

    /// 当前语言（默认简体中文）
    private var currentLang: String = "zh-Hans"

    // MARK: 公开状态

    /// 当前语言代码
    var languageCode: String { currentLang }

    /// 当前语言显示名
    var languageName: String {
        switch currentLang {
        case "zh-Hans": "简体中文"
        case "en":      "English"
        default:        "System"
        }
    }

    /// 当前 locale
    var locale: Locale {
        Locale(identifier: currentLang)
    }

    /// 可用语言
    var availableLanguages: [AppLanguage] {
        [.system, .chinese, .english]
    }

    // MARK: 初始化

    private init() {
        loadTranslations()
        restoreLanguage()
    }

    // MARK: 公开方法

    /// 获取翻译
    func loc(_ key: String) -> String {
        if let entry = translations[key],
           let translated = entry[currentLang],
           !translated.isEmpty {
            return translated
        }
        // fallback to English
        if currentLang != "en",
           let entry = translations[key],
           let english = entry["en"],
           !english.isEmpty {
            return english
        }
        return key
    }

    /// 切换语言（即时生效）
    func switchLanguage(_ lang: AppLanguage) {
        switch lang {
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "zh-Hans"
            if preferred.hasPrefix("zh") {
                currentLang = "zh-Hans"
            } else {
                currentLang = "zh-Hans"
            }
        case .chinese:
            currentLang = "zh-Hans"
        case .english:
            currentLang = "en"
        }
        // 持久化
        UserDefaults.standard.set(lang.rawValue, forKey: "appLanguage")
        UserDefaults.standard.set([currentLang], forKey: "AppleLanguages")
    }

    /// 当前 AppLanguage
    var currentAppLanguage: AppLanguage {
        let raw = UserDefaults.standard.string(forKey: "appLanguage") ?? AppLanguage.system.rawValue
        return AppLanguage(rawValue: raw) ?? .system
    }

    // MARK: 私有

    private func restoreLanguage() {
        let raw = UserDefaults.standard.string(forKey: "appLanguage") ?? AppLanguage.system.rawValue
        if let lang = AppLanguage(rawValue: raw) {
            switchLanguage(lang)
        }
    }

    private func loadTranslations() {
        // 尝试多个可能的路径
        let candidates = [
            // SPM resource bundle
            Bundle.module.url(forResource: "Localizable", withExtension: "xcstrings"),
            // Inside .app bundle
            Bundle.main.url(forResource: "Localizable", withExtension: "xcstrings"),
            Bundle.main.url(forResource: "Localizable", withExtension: "xcstrings", subdirectory: "Contents/Resources"),
            // Fallback: relative to executable
            URL(fileURLWithPath: "Resources/Localizable.xcstrings"),
        ]

        var loaded = false
        for url in candidates {
            if let url, let data = try? Data(contentsOf: url) {
                parseXCStrings(data)
                loaded = true
                break
            }
        }

        if !loaded {
            // 最后尝试项目源码路径
            let projectPath = URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent()   // App/
                .deletingLastPathComponent()   // PomodoroProAI/
                .appendingPathComponent("Resources/Localizable.xcstrings")
            if let data = try? Data(contentsOf: projectPath) {
                parseXCStrings(data)
            }
        }
    }

    private func parseXCStrings(_ data: Data) {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let strings = json["strings"] as? [String: Any] else { return }

        for (key, value) in strings {
            guard let dict = value as? [String: Any],
                  let localizations = dict["localizations"] as? [String: Any] else { continue }

            var entry: [String: String] = [:]
            for (langCode, locValue) in localizations {
                guard let locDict = locValue as? [String: Any],
                      let stringUnit = locDict["stringUnit"] as? [String: Any],
                      let translated = stringUnit["value"] as? String else { continue }
                entry[langCode] = translated
            }
            translations[key] = entry
        }
    }
}

// MARK: - 全局快捷函数

/// 获取本地化字符串（替代 String(localized:)）
func loc(_ key: String) -> String {
    LocalizationEngine.shared.loc(key)
}
