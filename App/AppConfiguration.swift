import SwiftUI

// MARK: - 设计系统常量

/// 全局设计 Token，统一管理间距、圆角、动画参数和颜色
enum DesignSystem {

    // MARK: 圆角

    enum CornerRadius {
        static let card: CGFloat = 16
        static let button: CGFloat = 10
        static let tag: CGFloat = 6
        static let small: CGFloat = 4
        static let circle: CGFloat = 9999
    }

    // MARK: 间距

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
    }

    // MARK: 动画

    enum Animation {
        static let spring = SwiftUI.Animation.spring(
            response: 0.4,
            dampingFraction: 0.7,
            blendDuration: 0
        )
        static let easeOut = SwiftUI.Animation.easeOut(duration: 0.25)
        static let easeInOut = SwiftUI.Animation.easeInOut(duration: 0.3)
        static let timerTick = SwiftUI.Animation.linear(duration: 1.0)
        static let bouncy = SwiftUI.Animation.interpolatingSpring(
            stiffness: 170,
            damping: 15
        )
    }

    // MARK: 颜色

    enum Colors {
        // 主题色 — Assets.xcassets 中定义，支持暗色模式自动切换
        static let tomato = Color("TomatoRed")          // light: #FF6B6B / dark: #FF4444
        static let focusBlue = Color("FocusBlue")        // light: #4ECDC4 / dark: #00BCD4
        static let breakGreen = Color("BreakGreen")      // light: #95E1D3 / dark: #4CAF50
        static let background = Color("AppBackground")   // light: #F8F9FA / dark: #1A1A2E

        // 语义色 — 使用系统色确保暗色模式兼容
        static let textPrimary = Color.primary
        static let textSecondary = Color.secondary
        static let cardBackground = Color(nsColor: .controlBackgroundColor)
    }

    // MARK: 毛玻璃材质层级

    /// Apple HIG 材质深度体系：
    /// - window: 窗口底色，最透明（隐约透桌面）
    /// - surface: 内容区底色（Tab 页面背景）
    /// - card: 卡片浮层，有明显毛玻璃感
    /// - interactive: 交互控件（按钮/输入框）
    /// - hover: hover 状态，更厚更不透明
    enum Materials {
        static let window: Material = .ultraThinMaterial
        static let surface: Material = .ultraThinMaterial
        static let card: Material = .regularMaterial
        static let interactive: Material = .thinMaterial
        static let hover: Material = .thickMaterial
    }

    // MARK: 计时器默认值

    enum TimerDefaults {
        static let workDuration: Int = 25 * 60           // 25 分钟（秒）
        static let shortBreakDuration: Int = 5 * 60      // 5 分钟
        static let longBreakDuration: Int = 15 * 60      // 15 分钟
        static let longBreakInterval: Int = 4            // 每 4 个番茄后长休息
        static let autoStartBreak: Bool = true           // 自动开始休息
        static let autoStartWork: Bool = false           // 不自动开始工作
    }

    // MARK: 应用元信息

    enum AppInfo {
        static let bundleID = "com.yourcompany.pomodoro-pro-ai"
        static let appName = "Pomodoro Pro AI"
        static let version = "1.0.0"
        static let minDeploymentTarget = "14.0"
    }
}

// MARK: - 全局便捷类型别名

/// 日期 -> 番茄数映射，用于热力图数据源
typealias HeatmapData = [Date: Int]

// MARK: - 统一日志

import os

extension Logger {
    static let analytics = Logger(subsystem: DesignSystem.AppInfo.bundleID, category: "analytics")
    static let timer = Logger(subsystem: DesignSystem.AppInfo.bundleID, category: "timer")
    static let data = Logger(subsystem: DesignSystem.AppInfo.bundleID, category: "data")
    static let ui = Logger(subsystem: DesignSystem.AppInfo.bundleID, category: "ui")
}
