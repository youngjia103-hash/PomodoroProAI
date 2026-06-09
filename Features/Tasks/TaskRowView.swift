import SwiftUI

// MARK: - 单条任务行

struct TaskRowView: View {
    let task: PomodoroTask
    var onToggleComplete: (() -> Void)?
    var onTap: (() -> Void)?

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            completionButton
            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.body)
                    .strikethrough(task.isCompleted, color: .secondary)
                    .foregroundColor(task.isCompleted ? .secondary : .primary)
                    .lineLimit(2)

                HStack(spacing: DesignSystem.Spacing.sm) {
                    PriorityBadge(priority: task.priority)
                    if task.estimatedPomodoros > 1 {
                        HStack(spacing: 2) {
                            Image(systemName: "leaf.fill").font(.caption2)
                            Text("\(task.completedPomodoros)/\(task.estimatedPomodoros)")
                                .font(.caption.monospacedDigit())
                        }
                        .foregroundColor(.secondary)
                    }
                    ForEach(task.tags.prefix(2), id: \.self) { tag in
                        TagView(text: tag)
                    }
                }
            }
            Spacer()
            if onTap != nil {
                Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary.opacity(0.6))
            }
        }
        .padding(.vertical, DesignSystem.Spacing.xs)
        .contentShape(Rectangle())
        .onTapGesture { onTap?() }
    }

    private var completionButton: some View {
        Button {
            onToggleComplete?()
        } label: {
            Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundColor(task.isCompleted ? .green : .secondary.opacity(0.5))
        }
        .buttonStyle(.plain)
    }
}
