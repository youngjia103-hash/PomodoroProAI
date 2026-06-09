import SwiftUI

// MARK: - 毛玻璃卡片

/// 使用系统材质实现 Apple HIG 毛玻璃效果的通用卡片容器
///
/// 支持 light/dark mode 自动适配，材质层级可自定义。
/// 使用 SwiftUI 原生 Material 系统，无需第三方库。
///
/// 用法：
/// ```swift
/// GlassCard {
///     VStack { ... }
/// }
/// ```
struct GlassCard<Content: View>: View {

    // MARK: 配置

    var cornerRadius: CGFloat = DesignSystem.CornerRadius.card
    var material: Material = DesignSystem.Materials.card
    var padding: CGFloat = DesignSystem.Spacing.md
    var hasBorder: Bool = true

    /// 内容闭包
    @ViewBuilder var content: () -> Content

    // MARK: 环境

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(material)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(
                        borderColor,
                        lineWidth: hasBorder ? 0.5 : 0
                    )
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
    }

    /// 边框颜色 — 暗色模式下稍亮，亮色模式下稍暗
    private var borderColor: Color {
        colorScheme == .dark
            ? Color.white.opacity(0.1)
            : Color.black.opacity(0.06)
    }
}

/// 向后兼容别名
typealias GlassmorphismCard = GlassCard

// MARK: - 毛玻璃按钮

/// 毛玻璃风格按钮，支持 primary/secondary 两种样式
struct GlassButton: View {
    let label: String
    let systemImage: String?
    let action: () -> Void
    var isPrimary: Bool = false

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.body.weight(.medium))
                }
                Text(label)
                    .font(.body.weight(.medium))
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, DesignSystem.Spacing.sm)
            .background(buttonBackground)
            .foregroundColor(isPrimary ? .white : .primary)
            .overlay(
                RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.button)
                    .strokeBorder(
                        isPrimary ? Color.clear : borderColor,
                        lineWidth: 0.5
                    )
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(DesignSystem.Animation.easeOut) {
                isHovering = hovering
            }
        }
    }

    @ViewBuilder
    private var buttonBackground: some View {
        if isPrimary {
            RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.button)
                .fill(DesignSystem.Colors.tomato)
        } else {
            RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.button)
                .fill(isHovering ? DesignSystem.Materials.hover : DesignSystem.Materials.interactive)
        }
    }

    private var borderColor: Color {
        Color.primary.opacity(isHovering ? 0.15 : 0.08)
    }
}

// MARK: - 毛玻璃分隔线

/// 替换系统 Divider 的玻璃质感分隔线
///
/// 使用半透明材质代替实线，更符合 Apple HIG 风格。
/// 水平方向自适应父容器宽度，垂直方向可指定高度。
struct GlassDivider: View {
    var axis: Axis = .horizontal

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        switch axis {
        case .horizontal:
            Rectangle()
                .fill(colorScheme == .dark
                    ? Color.white.opacity(0.08)
                    : Color.black.opacity(0.08))
                .frame(height: 1)
        case .vertical:
            Rectangle()
                .fill(colorScheme == .dark
                    ? Color.white.opacity(0.08)
                    : Color.black.opacity(0.08))
                .frame(width: 1)
        }
    }
}

// MARK: - 毛玻璃徽章

/// 用于标签/状态/优先级等轻量标记的毛玻璃徽章
struct GlassBadge: View {
    let text: String
    var systemImage: String? = nil
    var color: Color = .primary

    var body: some View {
        HStack(spacing: 3) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 8, weight: .semibold))
            }
            Text(text)
                .font(.system(size: 10, weight: .semibold))
        }
        .foregroundColor(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
        )
        .overlay(
            Capsule()
                .strokeBorder(color.opacity(0.15), lineWidth: 0.5)
        )
    }
}

// MARK: - 预览

#if DEBUG
#Preview("GlassCard") {
    GlassCard {
        VStack(alignment: .leading, spacing: 8) {
            Text("Glass Card").font(.headline)
            Text("This is a frosted glass card.").font(.caption).foregroundColor(.secondary)
        }
    }
    .padding(40)
    .frame(width: 300)
}

#Preview("GlassButton") {
    HStack(spacing: 16) {
        GlassButton(label: "Start", systemImage: "play.fill", action: {})
        GlassButton(label: "Pause", systemImage: "pause.fill", action: {}, isPrimary: true)
    }
    .padding(40)
}

#Preview("GlassBadge") {
    HStack(spacing: 8) {
        GlassBadge(text: "High", systemImage: "flame.fill", color: .red)
        GlassBadge(text: "Medium", color: .orange)
        GlassBadge(text: "Low", color: .green)
    }
    .padding(40)
}
#endif
