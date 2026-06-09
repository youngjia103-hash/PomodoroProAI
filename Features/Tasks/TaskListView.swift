import SwiftUI
import SwiftData

// MARK: - 任务列表视图

/// 任务管理主界面
///
/// 包含新建输入框、筛选标签、可拖拽排序的任务列表。
/// 使用 LazyVStack 优化长列表性能。
struct TaskListView: View {

    // MARK: 环境

    @Environment(TaskViewModel.self) private var viewModel
    @Environment(TimerEngine.self) private var timerEngine
    @Environment(TimerViewModel.self) private var timerViewModel

    @State private var newTaskPriority: TaskPriority = .medium
    @State private var selectedTask: PomodoroTask?

    var body: some View {
        VStack(spacing: 0) {
            // 顶部输入栏
            inputBar

            GlassDivider()
                .padding(.horizontal, DesignSystem.Spacing.md)

            // 筛选栏
            filterBar

            GlassDivider()

            // 任务列表
            taskList
        }
        .glassBackground(material: DesignSystem.Materials.surface)
        .alert(
            loc("Error"),
            isPresented: Binding(
                get: { viewModel.showAlert },
                set: { _ in viewModel.showAlert = false }
            ),
            actions: { Button(loc("OK")) {} },
            message: { Text(viewModel.alertMessage ?? "") }
        )
    }

    // MARK: 输入栏

    private var inputBar: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            TextField(
                loc("Add a new task..."),
                text: Binding(
                    get: { viewModel.newTaskTitle },
                    set: { viewModel.newTaskTitle = $0 }
                )
            )
            .textFieldStyle(.plain)
            .font(.body)
            .onSubmit {
                viewModel.addTask(
                    title: viewModel.newTaskTitle,
                    priority: newTaskPriority
                )
            }

            // 优先级选择
            Picker(loc("Priority"), selection: $newTaskPriority) {
                ForEach(TaskPriority.allCases, id: \.rawValue) { p in
                    Image(systemName: p.sfSymbol)
                        .tag(p)
                        .help(p.label)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 120)

            // 添加按钮
            Button {
                viewModel.addTask(
                    title: viewModel.newTaskTitle,
                    priority: newTaskPriority
                )
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.title2)
                    .foregroundColor(DesignSystem.Colors.tomato)
            }
            .buttonStyle(.plain)
            .disabled(viewModel.newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .help(loc("Add task (⌘↩)"))
        }
        .padding(DesignSystem.Spacing.md)
    }

    // MARK: 筛选栏

    private var filterBar: some View {
        HStack {
            ForEach(TaskFilter.allCases, id: \.rawValue) { filter in
                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        viewModel.filter = filter
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: filter.sfSymbol)
                            .font(.caption)
                        Text(filter.label)
                            .font(.caption)
                    }
                    .padding(.horizontal, DesignSystem.Spacing.sm)
                    .padding(.vertical, DesignSystem.Spacing.xs)
                    .background(
                        Capsule()
                            .fill(viewModel.filter == filter
                                  ? Color.accentColor.opacity(0.15)
                                  : Color.clear)
                    )
                    .foregroundColor(
                        viewModel.filter == filter ? Color.accentColor : .secondary
                    )
                }
                .buttonStyle(.plain)
                .help(loc("Show \(filter.label) tasks"))
            }

            Spacer()

            Text(loc("\(viewModel.filteredTasks.count) tasks"))
                .font(.caption)
                .foregroundColor(.secondary.opacity(0.6))
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, DesignSystem.Spacing.sm)
    }

    // MARK: 任务列表

    private var taskList: some View {
        List {
            ForEach(viewModel.filteredTasks, id: \.id) { task in
                TaskRowView(
                    task: task,
                    onToggleComplete: {
                        viewModel.toggleComplete(task)
                    },
                    onTap: {
                        selectedTask = task
                    }
                )
                .contextMenu {
                    // 右键菜单：开始专注
                    Button {
                        timerViewModel.startOrResume(task: task)
                    } label: {
                        Label(
                            loc("Start Focus"),
                            systemImage: "play.circle"
                        )
                    }

                    Divider()

                    // 优先级选择
                    priorityMenu(for: task)

                    Divider()

                    // 删除
                    Button(role: .destructive) {
                        withAnimation {
                            viewModel.deleteTask(task)
                        }
                    } label: {
                        Label(
                            loc("Delete"),
                            systemImage: "trash"
                        )
                    }
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        withAnimation {
                            viewModel.deleteTask(task)
                        }
                    } label: {
                        Label(loc("Delete"), systemImage: "trash")
                    }
                }
                .swipeActions(edge: .leading) {
                    Button {
                        timerViewModel.startOrResume(task: task)
                    } label: {
                        Label(loc("Start Focus"), systemImage: "play.fill")
                    }
                    .tint(DesignSystem.Colors.tomato)
                }
            }
            .onMove { source, destination in
                viewModel.moveTasks(from: source, to: destination)
            }
        }
        .listStyle(.plain)
        .overlay {
            if viewModel.filteredTasks.isEmpty {
                emptyState
            }
        }
    }

    // MARK: 空状态

    private var emptyState: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Image(systemName: viewModel.filter == .completed
                  ? "checkmark.circle"
                  : "tray")
                .font(.system(size: 40))
                .foregroundColor(.secondary.opacity(0.5))

            Text(viewModel.filter == .completed
                 ? loc("No completed tasks yet")
                 : loc("No tasks yet. Start by adding one above."))
                .font(.callout)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: 200)
    }

    // MARK: 辅助视图

    @ViewBuilder
    private func priorityMenu(for task: PomodoroTask) -> some View {
        Menu(loc("Priority")) {
            ForEach(TaskPriority.allCases, id: \.rawValue) { p in
                Button {
                    viewModel.updateTask(task, priority: p)
                } label: {
                    Label(p.label, systemImage: p.sfSymbol)
                }
            }
        }
    }
}

// MARK: - 预览

