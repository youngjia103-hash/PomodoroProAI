import SwiftUI
import AppKit

// MARK: - NSVisualEffectView 桥接

/// 将 NSVisualEffectView 桥接到 SwiftUI，实现真正的毛玻璃窗口背景
///
/// macOS 的 Material 需要透过窗口看到桌面才算真正的毛玻璃。
/// 这个组件创建一个全尺寸 NSVisualEffectView，让桌面壁纸透过来。
struct VisualEffectBackground: NSViewRepresentable {

    var material: NSVisualEffectView.Material = .underWindowBackground
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    var state: NSVisualEffectView.State = .active

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
        view.autoresizingMask = [.width, .height]
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = state
    }
}

// MARK: - 毛玻璃修饰符

/// 便捷 ViewModifier：为任意视图添加毛玻璃背景
struct GlassBackground: ViewModifier {
    var material: Material = DesignSystem.Materials.surface
    var cornerRadius: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(material)
            )
    }
}

extension View {
    /// 为视图添加毛玻璃背景
    func glassBackground(material: Material = DesignSystem.Materials.surface, cornerRadius: CGFloat = 0) -> some View {
        modifier(GlassBackground(material: material, cornerRadius: cornerRadius))
    }
}
