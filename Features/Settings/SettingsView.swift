import SwiftUI

// MARK: - 设置视图

/// 应用偏好设置页面
///
/// Tab 式布局：General（计时器设置）、Notifications（通知设置）、
/// AI（OpenAI 配置）、About（关于信息）
struct SettingsView: View {

    // MARK: 环境

    @Environment(SettingsViewModel.self) private var viewModel

    @State private var selectedTab: SettingsTab = .general

    var body: some View {
        TabView(selection: $selectedTab) {
            generalTab
                .tabItem {
                    Label(loc("General"), systemImage: "timer")
                }
                .tag(SettingsTab.general)

            notificationsTab
                .tabItem {
                    Label(loc("Notifications"), systemImage: "bell")
                }
                .tag(SettingsTab.notifications)

            aiTab
                .tabItem {
                    Label(loc("AI"), systemImage: "brain")
                }
                .tag(SettingsTab.ai)

            aboutTab
                .tabItem {
                    Label(loc("About"), systemImage: "info.circle")
                }
                .tag(SettingsTab.about)
        }
        .frame(width: 480, height: 380)
    }

    // MARK: Binding 辅助 — 将 @Observable 属性转为 Binding

    private var workMinutesBinding: Binding<Int> {
        Binding(get: { viewModel.workMinutes }, set: { viewModel.workMinutes = $0 })
    }
    private var shortBreakBinding: Binding<Int> {
        Binding(get: { viewModel.shortBreakMinutes }, set: { viewModel.shortBreakMinutes = $0 })
    }
    private var longBreakBinding: Binding<Int> {
        Binding(get: { viewModel.longBreakMinutes }, set: { viewModel.longBreakMinutes = $0 })
    }
    private var longBreakIntervalBinding: Binding<Int> {
        Binding(get: { viewModel.longBreakIntervalValue }, set: { viewModel.longBreakIntervalValue = $0 })
    }
    private var autoStartBreakBinding: Binding<Bool> {
        Binding(get: { viewModel.autoStartBreakValue }, set: { viewModel.autoStartBreakValue = $0 })
    }
    private var autoStartWorkBinding: Binding<Bool> {
        Binding(get: { viewModel.autoStartWorkValue }, set: { viewModel.autoStartWorkValue = $0 })
    }
    private var notificationsBinding: Binding<Bool> {
        Binding(get: { viewModel.notificationsEnabledValue }, set: { viewModel.notificationsEnabledValue = $0 })
    }
    private var soundBinding: Binding<Bool> {
        Binding(get: { viewModel.soundEnabledValue }, set: { viewModel.soundEnabledValue = $0 })
    }
    private var apiKeyBinding: Binding<String> {
        Binding(get: { viewModel.deepseekKeyValue }, set: { viewModel.deepseekKeyValue = $0 })
    }
    private var languageBinding: Binding<AppLanguage> {
        Binding(
            get: { viewModel.currentLanguage },
            set: { viewModel.setLanguage($0) }
        )
    }

    // MARK: General Tab

    private var generalTab: some View {
        Form {
            Section {
                Picker(loc("Duration Preset"), selection: .constant(DurationPreset.standard)) {
                    ForEach(DurationPreset.allCases, id: \.rawValue) { preset in
                        Text(preset.label).tag(preset)
                    }
                }
                .pickerStyle(.menu)
            } header: {
                Text(loc("Preset"))
            }

            Section {
                Stepper(value: workMinutesBinding, in: 5...120, step: 5) {
                    HStack {
                        Image(systemName: "brain.head.profile")
                            .foregroundColor(DesignSystem.Colors.tomato)
                            .frame(width: 20)
                        Text(loc("Focus Duration"))
                        Spacer()
                        Text("\(viewModel.workMinutes) min")
                            .font(.body.monospacedDigit())
                            .foregroundColor(.secondary)
                    }
                }

                Stepper(value: shortBreakBinding, in: 1...30, step: 1) {
                    HStack {
                        Image(systemName: "cup.and.saucer")
                            .foregroundColor(DesignSystem.Colors.breakGreen)
                            .frame(width: 20)
                        Text(loc("Short Break"))
                        Spacer()
                        Text("\(viewModel.shortBreakMinutes) min")
                            .font(.body.monospacedDigit())
                            .foregroundColor(.secondary)
                    }
                }

                Stepper(value: longBreakBinding, in: 5...60, step: 5) {
                    HStack {
                        Image(systemName: "bed.double")
                            .foregroundColor(DesignSystem.Colors.focusBlue)
                            .frame(width: 20)
                        Text(loc("Long Break"))
                        Spacer()
                        Text("\(viewModel.longBreakMinutes) min")
                            .font(.body.monospacedDigit())
                            .foregroundColor(.secondary)
                    }
                }
            } header: {
                Text(loc("Durations"))
            }

            Section {
                Stepper(value: longBreakIntervalBinding, in: 2...8, step: 1) {
                    HStack {
                        Image(systemName: "repeat")
                            .frame(width: 20)
                        Text(loc("Long Break Interval"))
                        Spacer()
                        Text("\(viewModel.longBreakIntervalValue) 🍅")
                            .font(.body.monospacedDigit())
                            .foregroundColor(.secondary)
                    }
                }

                Toggle(isOn: autoStartBreakBinding) {
                    HStack {
                        Image(systemName: "forward.fill")
                            .frame(width: 20)
                        Text(loc("Auto-start Breaks"))
                    }
                }

                Toggle(isOn: autoStartWorkBinding) {
                    HStack {
                        Image(systemName: "forward.fill")
                            .frame(width: 20)
                        Text(loc("Auto-start Focus"))
                    }
                }
            } header: {
                Text(loc("Automation"))
            }

            // 语言
            Section {
                Picker(loc("Language"), selection: languageBinding) {
                    ForEach(AppLanguage.allCases, id: \.rawValue) { lang in
                        Text(lang.label).tag(lang)
                    }
                }
                .pickerStyle(.menu)
            } header: {
                Text(loc("Language"))
            } footer: {
                Text(loc("Language changes take effect immediately."))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section {
                Button(role: .destructive) {
                    viewModel.resetToDefaults()
                } label: {
                    Label(
                        loc("Reset to Defaults"),
                        systemImage: "arrow.counterclockwise"
                    )
                }
            }
        }
        .formStyle(.grouped)
    }

    // MARK: Notifications Tab

    private var notificationsTab: some View {
        Form {
            Section {
                Toggle(isOn: notificationsBinding) {
                    HStack {
                        Image(systemName: "bell.badge")
                            .frame(width: 20)
                        Text(loc("Enable Notifications"))
                    }
                }

                Toggle(isOn: soundBinding) {
                    HStack {
                        Image(systemName: "speaker.wave.2")
                            .frame(width: 20)
                        Text(loc("Play Sound"))
                    }
                }
            } header: {
                Text(loc("Alerts"))
            } footer: {
                Text(loc("Notifications are sent when a focus session or break completes."))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    Label(
                        loc("Work Complete → \"Focus Complete! ☕\""),
                        systemImage: "bell"
                    )
                    .font(.caption)

                    Label(
                        loc("Break Complete → \"Break Over! 🍅\""),
                        systemImage: "bell"
                    )
                    .font(.caption)

                    Label(
                        loc("Long Break Complete → \"Time to Refocus! 💪\""),
                        systemImage: "bell"
                    )
                    .font(.caption)

                    Label(
                        loc("Daily Goal → \"Daily Goal Reached! 🎉\""),
                        systemImage: "bell"
                    )
                    .font(.caption)
                }
            } header: {
                Text(loc("Notification Types"))
            }
        }
        .formStyle(.grouped)
    }

    // MARK: AI Tab

    private var aiTab: some View {
        Form {
            Section {
                TextField(loc("DeepSeek API Key"), text: apiKeyBinding)
                    .textFieldStyle(.roundedBorder)

                if viewModel.hasDeepseekKey {
                    Label(
                        loc("API key configured ✓"),
                        systemImage: "checkmark.shield.fill"
                    )
                    .foregroundColor(.green)
                    .font(.caption)
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        Label(
                            loc("Enter your DeepSeek API key to enable AI features"),
                            systemImage: "exclamationmark.triangle")
                        .foregroundColor(.secondary)
                        .font(.caption)

                        Text(loc("Get a free key at platform.deepseek.com"))
                            .font(.caption2)
                            .foregroundColor(.blue)
                    }
                }
            } header: {
                Text(loc("API Configuration"))
            } footer: {
                Text(loc("Your API key is stored locally and only sent to api.deepseek.com."))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section {
                LabeledContent(loc("Provider"), value: loc("DeepSeek"))
                LabeledContent(loc("Model"), value: loc("deepseek-chat"))
                LabeledContent(loc("Base URL"), value: "https://api.deepseek.com/v1")
                LabeledContent(loc("Features"), value: loc("Task breakdown, daily planning, weekly reports"))
            } header: {
                Text(loc("Model Info"))
            }
        }
        .formStyle(.grouped)
    }

    // MARK: About Tab

    private var aboutTab: some View {
        Form {
            Section {
                VStack(spacing: DesignSystem.Spacing.md) {
                    Image(systemName: "leaf.circle.fill")
                        .font(.system(size: 48))
                        .foregroundColor(DesignSystem.Colors.tomato)

                    Text(DesignSystem.AppInfo.appName)
                        .font(.title2.bold())

                    Text(loc("Version \(DesignSystem.AppInfo.version)"))
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text(loc("macOS \(DesignSystem.AppInfo.minDeploymentTarget)+ · Apple Silicon"))
                        .font(.caption2)
                        .foregroundColor(.secondary.opacity(0.6))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignSystem.Spacing.md)
            }

            Section {
                LabeledContent(
                    loc("Bundle ID"),
                    value: DesignSystem.AppInfo.bundleID
                )
                .font(.caption)

                LabeledContent(
                    loc("Technology"),
                    value: "Swift 6 • SwiftUI • SwiftData • AppKit"
                )
                .font(.caption)
            } header: {
                Text(loc("Technical Info"))
            }

            Section {
                Link(destination: URL(string: "https://github.com/yourcompany/pomodoro-pro-ai")!) {
                    Label(
                        loc("View on GitHub"),
                        systemImage: "link"
                    )
                }

                Link(destination: URL(string: "mailto:support@yourcompany.com")!) {
                    Label(
                        loc("Contact Support"),
                        systemImage: "envelope"
                    )
                }
            } header: {
                Text(loc("Links"))
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Tab 枚举

private enum SettingsTab: String, Hashable {
    case general
    case notifications
    case ai
    case about
}
