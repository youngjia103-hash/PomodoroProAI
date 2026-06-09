import SwiftUI

// MARK: - 优先级徽章

/// 显示任务优先级的彩色徽章
struct PriorityBadge: View {
    let priority: TaskPriority
    var showLabel: Bool = false

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: priority.sfSymbol)
                .font(.caption2)

            if showLabel {
                Text(priority.label)
                    .font(.caption2)
            }
        }
        .foregroundColor(priority.color)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(
            Capsule()
                .fill(priority.color.opacity(0.12))
        )
    }
}

// MARK: - 预览

