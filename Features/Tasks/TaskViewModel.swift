import SwiftUI
import SwiftData
import Observation

// MARK: - 任务管理 ViewModel

/// 任务列表的状态管理层
///
/// 负责任务的 CRUD、排序、筛选和 SwiftData 持久化。
@Observable
final class TaskViewModel {

    // MARK: 依赖

    private let modelContext: ModelContext

    // MARK: UI 绑定

    /// 所有任务（按 sortOrder 排序）
    var tasks: [PomodoroTask] = []

    /// 筛选条件
    var filter: TaskFilter = .all

    /// 搜索文本
    var searchText: String = ""

    /// 新任务标题（输入绑定）
    var newTaskTitle: String = ""

    /// 编辑中的任务
    var editingTask: PomodoroTask?

    /// 是否显示新建任务输入框
    var showNewTaskField: Bool = false

    /// Alert
    var alertMessage: String?
    var showAlert: Bool = false

    // MARK: 计算属性

    /// 筛选后的任务
    var filteredTasks: [PomodoroTask] {
        var result = tasks

        // 按完成状态筛选
        switch filter {
        case .all:
            break
        case .active:
            result = result.filter { !$0.isCompleted }
        case .completed:
            result = result.filter { $0.isCompleted }
        }

        // 搜索文本过滤
        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedCaseInsensitiveContains(searchText)
            }
        }

        return result
    }

    /// 今日任务数
    var todayTaskCount: Int {
        tasks.filter { !$0.isCompleted }.count
    }

    // MARK: 初始化

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        fetchTasks()
    }

    // MARK: CRUD

    /// 新建任务
    func addTask(title: String, priority: TaskPriority = .medium, estimatedPomodoros: Int = 1) {
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }

        let task = PomodoroTask(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            priority: priority,
            estimatedPomodoros: max(1, estimatedPomodoros),
            sortOrder: tasks.count
        )
        modelContext.insert(task)
        save()
        fetchTasks()
        newTaskTitle = ""
    }

    /// 更新任务
    func updateTask(_ task: PomodoroTask, title: String? = nil, notes: String? = nil,
                    priority: TaskPriority? = nil, estimatedPomodoros: Int? = nil) {
        if let title { task.title = title }
        if let notes { task.notes = notes }
        if let priority { task.priority = priority }
        if let estimatedPomodoros { task.estimatedPomodoros = max(1, estimatedPomodoros) }
        task.updatedAt = Date()
        save()
    }

    /// 删除任务
    func deleteTask(_ task: PomodoroTask) {
        modelContext.delete(task)
        save()
        fetchTasks()
    }

    /// 切换完成状态
    func toggleComplete(_ task: PomodoroTask) {
        if task.isCompleted {
            task.reset()
        } else {
            task.markCompleted()
        }
        save()
    }

    /// 移动任务（拖拽排序后调用）
    func moveTasks(from source: IndexSet, to destination: Int) {
        var mutableTasks = filteredTasks
        mutableTasks.move(fromOffsets: source, toOffset: destination)

        // 更新所有任务的 sortOrder
        for (index, task) in mutableTasks.enumerated() {
            task.sortOrder = index
        }
        save()
        fetchTasks()
    }

    /// 刷新任务列表
    func fetchTasks() {
        var descriptor = FetchDescriptor<PomodoroTask>(
            sortBy: [SortDescriptor(\.sortOrder, order: .forward)]
        )
        // SwiftData fetchLimit 分页 — 当前最多 200 条
        descriptor.fetchLimit = 200

        do {
            tasks = try modelContext.fetch(descriptor)
        } catch {
            alertMessage = loc("Failed to load tasks: \(error.localizedDescription)")
            showAlert = true
        }
    }

    // MARK: 私有

    private func save() {
        do {
            try modelContext.save()
        } catch {
            alertMessage = loc("Failed to save: \(error.localizedDescription)")
            showAlert = true
        }
    }
}

// MARK: - 任务筛选枚举

enum TaskFilter: String, CaseIterable {
    case all
    case active
    case completed

    var label: String {
        switch self {
        case .all:       loc("All")
        case .active:    loc("Active")
        case .completed: loc("Done")
        }
    }

    var sfSymbol: String {
        switch self {
        case .all:       "list.bullet"
        case .active:    "circle"
        case .completed: "checkmark.circle"
        }
    }
}
