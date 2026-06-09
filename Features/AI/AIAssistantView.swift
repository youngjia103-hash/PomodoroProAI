import SwiftUI

// MARK: - AI 助手对话界面

struct AIAssistantView: View {
    @Environment(AIViewModel.self) private var viewModel

    var body: some View {
        VStack(spacing: 0) {
            // 标题栏
            headerBar

            Divider()

            // 内容区
            ScrollView {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                    if !viewModel.isAvailable {
                        notConfiguredView
                    } else {
                        inputSection
                        resultSection
                    }
                }
                .padding(DesignSystem.Spacing.lg)
            }

            // 错误提示
            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal, DesignSystem.Spacing.md)
                    .padding(.bottom, DesignSystem.Spacing.sm)
            }
        }
        .glassBackground(material: DesignSystem.Materials.surface)
    }

    // MARK: 标题

    private var headerBar: some View {
        HStack {
            Label(loc("AI Assistant"), systemImage: "brain").font(.headline)
            Spacer()
            if viewModel.isLoading {
                ProgressView().controlSize(.small)
            }
        }
        .padding(DesignSystem.Spacing.md)
    }

    // MARK: 引导卡片（API 未配置时显示）

    @AppStorage("deepseekKey") private var apiKey: String = ""
    @State private var inputKey: String = ""

    private var notConfiguredView: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 24)
            GlassmorphismCard {
                VStack(spacing: DesignSystem.Spacing.md) {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(LinearGradient(
                                    colors: [.purple.opacity(0.6), .blue.opacity(0.4)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 56, height: 56)
                            Image(systemName: "sparkles")
                                .font(.title2)
                                .foregroundColor(.white)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(loc("AI Task Assistant")).font(.headline)
                            Text(loc("Smart breakdown · Estimate pomodoros · Generate reports")).font(.caption).foregroundColor(.secondary)
                        }
                        Spacer()
                    }

                    GlassDivider()

                    // API Key 输入区
                    VStack(alignment: .leading, spacing: 6) {
                        Text(loc("DeepSeek API Key")).font(.caption).foregroundColor(.secondary)
                        HStack(spacing: 8) {
                            TextField(loc("Enter API Key..."), text: $inputKey)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(size: 13, design: .monospaced))
                                .onAppear { inputKey = apiKey }
                            Button {
                                apiKey = inputKey.trimmingCharacters(in: .whitespacesAndNewlines)
                                UserDefaults.standard.set(apiKey, forKey: "deepseekKey")
                                // 重建 AIService 让 viewModel.isAvailable 变为 true
                            } label: {
                                Text(loc("Save")).font(.caption)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                            .disabled(inputKey.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                    }

                    // 说明
                    Label(loc("Sign up free for API Key"), systemImage: "arrow.up.forward.app")
                        .font(.caption).foregroundColor(.blue)
                        .onTapGesture {
                            if let url = URL(string: "https://platform.deepseek.com") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                    Label(loc("OpenAI-compatible, optimized for Chinese"), systemImage: "checkmark.shield")
                        .font(.caption).foregroundColor(.secondary)
                }
                .padding(DesignSystem.Spacing.lg)
            }
            .frame(maxWidth: 400)
            Spacer(minLength: 24)
        }
    }

    // MARK: 输入区

    private var inputSection: some View {
        GlassmorphismCard {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                HStack {
                    Label(loc("Task Breakdown"), systemImage: "wand.and.stars").font(.headline)
                    Spacer()
                    if viewModel.isLoading {
                        ProgressView().controlSize(.small)
                    }
                }

                TextField(loc("Describe your task, AI will break it down and estimate pomodoros..."), text: Binding(
                    get: { viewModel.taskInput },
                    set: { viewModel.taskInput = $0 }
                ))
                .textFieldStyle(.roundedBorder)
                .font(.body)

                HStack {
                    Picker(loc("Complexity"), selection: Binding(
                        get: { viewModel.complexity },
                        set: { viewModel.complexity = $0 }
                    )) {
                        Label(loc("Simple"), systemImage: "1.circle").tag("simple")
                        Label(loc("Medium"), systemImage: "2.circle").tag("medium")
                        Label(loc("Complex"), systemImage: "3.circle").tag("complex")
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 180)
                    Spacer()
                    Button {
                        Task { await viewModel.breakdownCurrentTask() }
                    } label: {
                        Label(loc("Analyze"), systemImage: "sparkles")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.isLoading || viewModel.taskInput.isEmpty)
                    .keyboardShortcut(.return, modifiers: [.command])
                }
            }
        }
        .frame(maxWidth: 500)
    }

    // MARK: 结果区

    @ViewBuilder
    private var resultSection: some View {
        if let breakdown = viewModel.breakdown {
            GlassmorphismCard {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    HStack {
                        Label(loc("AI Analysis"), systemImage: "sparkles").font(.headline)
                        Spacer()
                        if let pomos = viewModel.suggestedPomodoros {
                            Text("~\(pomos) 🍅").font(.caption).foregroundColor(.secondary)
                                .padding(.horizontal, 8).padding(.vertical, 2)
                                .background(Capsule().fill(.ultraThinMaterial))
                        }
                    }

                    Text(breakdown.reasoning).font(.callout).foregroundColor(.secondary)

                    GlassDivider()

                    Text(loc("Subtasks")).font(.subheadline.bold())

                    ForEach(Array(breakdown.subtasks.enumerated()), id: \.offset) { index, subtask in
                        HStack {
                            Text("\(index + 1).").font(.caption.monospacedDigit()).foregroundColor(.secondary)
                            Text(subtask).font(.callout)
                        }
                    }

                    if !breakdown.suggestedOrder.isEmpty {
                        Text(loc("Suggested order: \(breakdown.suggestedOrder.map { String($0 + 1) }.joined(separator: " → "))"))
                            .font(.caption).foregroundColor(.secondary)
                    }
                }
            }
        }
    }
}
