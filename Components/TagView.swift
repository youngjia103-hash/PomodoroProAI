import SwiftUI

// MARK: - 标签组件

/// 显示任务标签的小型圆角标签
struct TagView: View {
    let text: String
    var color: Color = .secondary

    var body: some View {
        Text(text)
            .font(.caption2)
            .foregroundColor(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.tag)
                    .fill(color.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.tag)
                    .strokeBorder(color.opacity(0.2), lineWidth: 0.5)
            )
    }
}

// MARK: - 预览

