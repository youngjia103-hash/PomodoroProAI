import Foundation
import SwiftData
import UniformTypeIdentifiers
import AppKit
import os

// MARK: - 数据导出服务

/// 支持 CSV 和 JSON 格式的数据导出
@MainActor
final class ExportService {

    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: CSV 导出

    /// 导出专注记录为 CSV
    func exportRecordsAsCSV() -> String {
        var csv = "Date,Phase,Duration(min),Planned(min),Interrupted,Interruptions\n"

        let records = fetchAllRecords()
        let formatter = ISO8601DateFormatter()

        for record in records {
            let date = formatter.string(from: record.startTime)
            let phase = record.phase.displayName
            let duration = Int(record.duration / 60)
            let planned = Int(record.plannedDuration / 60)
            let interrupted = record.wasInterrupted ? "Yes" : "No"

            csv += "\(date),\(phase),\(duration),\(planned),\(interrupted),\(record.interruptionCount)\n"
        }

        return csv
    }

    /// 导出任务列表为 CSV
    func exportTasksAsCSV() -> String {
        var csv = "Title,Priority,Pomodoros,Completed,Created,Completed At\n"

        let tasks = fetchAllTasks()
        let formatter = ISO8601DateFormatter()

        for task in tasks {
            let title = "\"\(task.title)\""
            let priority = task.priority.label
            let pomodoros = "\(task.completedPomodoros)/\(task.estimatedPomodoros)"
            let completed = task.isCompleted ? "Yes" : "No"
            let created = formatter.string(from: task.createdAt)
            let completedAt = task.completedAt.map { formatter.string(from: $0) } ?? ""

            csv += "\(title),\(priority),\(pomodoros),\(completed),\(created),\(completedAt)\n"
        }

        return csv
    }

    // MARK: JSON 导出

    /// 导出所有统计数据为 JSON
    func exportAllAsJSON() throws -> String {
        let records = fetchAllRecords()
        let tasks = fetchAllTasks()
        let stats = fetchDailyStats()

        let export = ExportData(
            exportDate: ISO8601DateFormatter().string(from: Date()),
            totalRecords: records.count,
            totalTasks: tasks.count,
            focusRecords: records.map { RecordJSON(from: $0) },
            tasks: tasks.map { TaskJSON(from: $0) },
            dailyStats: stats.map { StatsJSON(from: $0) }
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(export)
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    // MARK: 保存到文件

    func saveToFile(content: String, filename: String, extension: String) -> URL? {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(filename).\(`extension`)"
        panel.allowedContentTypes = [`extension` == "csv"
            ? UTType.commaSeparatedText
            : UTType.json]
        panel.canCreateDirectories = true

        // NSSavePanel 必须同步运行在主线程
        let response = panel.runModal()
        guard response == .OK, let url = panel.url else { return nil }

        do {
            try content.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            Logger.data.warning("[ExportService] Failed to save: \(error)")
            return nil
        }
    }

    // MARK: 私有查询

    private func fetchAllRecords() -> [FocusRecord] {
        let descriptor = FetchDescriptor<FocusRecord>(
            sortBy: [SortDescriptor(\.startTime, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    private func fetchAllTasks() -> [PomodoroTask] {
        let descriptor = FetchDescriptor<PomodoroTask>(
            sortBy: [SortDescriptor(\.sortOrder, order: .forward)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    private func fetchDailyStats() -> [DailyStats] {
        let descriptor = FetchDescriptor<DailyStats>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }
}

// MARK: - JSON 模型

struct ExportData: Codable {
    let exportDate: String
    let totalRecords: Int
    let totalTasks: Int
    let focusRecords: [RecordJSON]
    let tasks: [TaskJSON]
    let dailyStats: [StatsJSON]
}

struct RecordJSON: Codable {
    let id: String
    let startTime: String
    let endTime: String?
    let duration: TimeInterval
    let phase: String
    let wasInterrupted: Bool

    init(from record: FocusRecord) {
        let formatter = ISO8601DateFormatter()
        self.id = record.id.uuidString
        self.startTime = formatter.string(from: record.startTime)
        self.endTime = record.endTime.map { formatter.string(from: $0) }
        self.duration = record.duration
        self.phase = record.phase.rawValue
        self.wasInterrupted = record.wasInterrupted
    }
}

struct TaskJSON: Codable {
    let title: String
    let priority: String
    let pomodoroProgress: String
    let isCompleted: Bool

    init(from task: PomodoroTask) {
        self.title = task.title
        self.priority = task.priority.label
        self.pomodoroProgress = "\(task.completedPomodoros)/\(task.estimatedPomodoros)"
        self.isCompleted = task.isCompleted
    }
}

struct StatsJSON: Codable {
    let date: String
    let focusMinutes: Int
    let pomodoros: Int
    let efficiency: Double

    init(from stats: DailyStats) {
        self.date = stats.date
        self.focusMinutes = stats.totalFocusSeconds / 60
        self.pomodoros = stats.completedPomodoros
        self.efficiency = stats.efficiencyScore
    }
}
