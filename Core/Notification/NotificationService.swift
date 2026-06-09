import UserNotifications
import AppKit

// MARK: - 通知服务

/// 统一管理 UserNotifications 的权限请求、推送调度和交互处理
///
/// 支持四种阶段结束通知，以及可操作的交互按钮（开始休息/再休息5分钟等）。
@MainActor
final class NotificationService: NSObject, UNUserNotificationCenterDelegate {

    // MARK: 单例

    static let shared = NotificationService()

    // MARK: 属性

    /// 懒加载，避免裸可执行文件下调用 current() 崩溃
    /// 所有访问必须通过 isAvailable 守卫
    private lazy var center: UNUserNotificationCenter = {
        UNUserNotificationCenter.current()
    }()

    /// 通知是否可用 — 检查是否在 .app bundle 中运行
    private var isAvailable: Bool {
        // .app bundle 中 bundleURL 以 .app 结尾
        Bundle.main.bundleURL.pathExtension == "app"
    }

    private var isAuthorized = false

    /// 通知点击回调
    var onNotificationAction: ((NotificationAction) -> Void)?

    // MARK: 通知操作类型

    enum NotificationAction: String {
        case startBreak = "START_BREAK"
        case postpone15Min = "POSTPONE_15"
        case startFocus = "START_FOCUS"
        case break5More = "BREAK_5_MORE"
    }

    // MARK: 初始化

    private override init() {
        super.init()
        // 仅在 app bundle 环境中初始化通知
        guard isAvailable else { return }
        center.delegate = self
        Task { await registerCategories() }
    }

    // MARK: 权限请求

    /// 请求通知权限
    /// - Returns: 是否已授权
    @discardableResult
    func requestAuthorization() async -> Bool {
        guard isAvailable else { return false }
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            isAuthorized = granted
            return granted
        } catch {
            // intentionally ignored: 通知权限请求失败不阻塞应用流程
            isAuthorized = false
            return false
        }
    }

    /// 检查当前权限状态（不弹窗）
    func checkAuthorization() async -> Bool {
        guard isAvailable else { return false }
        let settings = await center.notificationSettings()
        isAuthorized = settings.authorizationStatus == .authorized
        return isAuthorized
    }

    // MARK: 通知调度

    /// 工作阶段结束 → "专注完成！休息一下吧 ☕"
    func scheduleWorkComplete(delaySeconds: TimeInterval = 0) {
        scheduleNotification(
            identifier: "work_complete",
            title: loc("Focus Complete! ☕"),
            body: loc("Great work! Time for a break."),
            sound: .default,
            categoryIdentifier: "WORK_COMPLETE",
            delaySeconds: delaySeconds
        )
    }

    /// 短休息结束 → "休息结束，继续加油！🍅"
    func scheduleShortBreakComplete(delaySeconds: TimeInterval = 0) {
        scheduleNotification(
            identifier: "short_break_complete",
            title: loc("Break Over! 🍅"),
            body: loc("Ready to focus again?"),
            sound: .default,
            categoryIdentifier: "BREAK_COMPLETE",
            delaySeconds: delaySeconds
        )
    }

    /// 长休息结束 → "重新出发，继续专注！💪"
    func scheduleLongBreakComplete(delaySeconds: TimeInterval = 0) {
        scheduleNotification(
            identifier: "long_break_complete",
            title: loc("Time to Refocus! 💪"),
            body: loc("Long break finished. Let's get back to work!"),
            sound: .default,
            categoryIdentifier: "BREAK_COMPLETE",
            delaySeconds: delaySeconds
        )
    }

    /// 每日目标达成 → "今日目标已完成！🎉"
    func scheduleDailyGoalReached() {
        guard isAvailable else { return }
        // 取消之前的每日目标通知（每天仅推送一次）
        center.removeDeliveredNotifications(withIdentifiers: ["daily_goal"])

        scheduleNotification(
            identifier: "daily_goal",
            title: loc("Daily Goal Reached! 🎉"),
            body: loc("You've completed all your pomodoros for today. Amazing!"),
            sound: .default,
            categoryIdentifier: nil,
            delaySeconds: 0
        )
    }

    /// 取消所有待推送通知
    func cancelAllPending() {
        guard isAvailable else { return }
        center.removeAllPendingNotificationRequests()
    }

    /// 取消指定通知
    func cancel(identifier: String) {
        guard isAvailable else { return }
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
    }

    // MARK: 私有方法

    /// 通用通知调度
    private func scheduleNotification(
        identifier: String,
        title: String,
        body: String,
        sound: UNNotificationSound?,
        categoryIdentifier: String?,
        delaySeconds: TimeInterval
    ) {
        guard isAvailable, isAuthorized else { return }

        // 移除旧通知避免重复
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = sound
        if let categoryIdentifier {
            content.categoryIdentifier = categoryIdentifier
        }

        let trigger: UNNotificationTrigger?
        if delaySeconds > 0 {
            trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: max(1, delaySeconds),
                repeats: false
            )
        } else {
            trigger = nil  // 立即推送
        }

        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: trigger
        )

        center.add(request)
    }

    /// 注册通知操作类别（带交互按钮）
    private func registerCategories() async {
        // 工作完成：开始休息 / 暂停15分钟
        let startBreak = UNNotificationAction(
            identifier: NotificationAction.startBreak.rawValue,
            title: loc("Start Break"),
            options: .foreground
        )
        let postpone15 = UNNotificationAction(
            identifier: NotificationAction.postpone15Min.rawValue,
            title: loc("Postpone 15 min"),
            options: []
        )
        let workCompleteCategory = UNNotificationCategory(
            identifier: "WORK_COMPLETE",
            actions: [startBreak, postpone15],
            intentIdentifiers: [],
            options: []
        )

        // 休息完成：开始专注 / 再休息5分钟
        let startFocus = UNNotificationAction(
            identifier: NotificationAction.startFocus.rawValue,
            title: loc("Start Focus"),
            options: .foreground
        )
        let break5More = UNNotificationAction(
            identifier: NotificationAction.break5More.rawValue,
            title: loc("Break 5 more min"),
            options: []
        )
        let breakCompleteCategory = UNNotificationCategory(
            identifier: "BREAK_COMPLETE",
            actions: [startFocus, break5More],
            intentIdentifiers: [],
            options: []
        )

        center.setNotificationCategories([
            workCompleteCategory,
            breakCompleteCategory,
        ])
    }

    // MARK: UNUserNotificationCenterDelegate

    /// 前台收到通知时仍显示横幅
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    /// 用户点击通知操作按钮
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        // 提前提取值，避免跨 actor 传递 non-Sendable 的 response
        let actionID = response.actionIdentifier
        let notificationID = response.notification.request.identifier

        if let action = NotificationAction(rawValue: actionID) {
            await MainActor.run {
                self.onNotificationAction?(action)
            }
        }

        // 移除已处理的通知
        center.removeDeliveredNotifications(
            withIdentifiers: [notificationID]
        )
    }
}
