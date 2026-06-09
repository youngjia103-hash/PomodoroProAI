import SwiftUI

// MARK: - 数字滚动动画

/// 数字翻页式滚动动画组件
///
/// 实现类似机场航班信息板的数字翻转效果。
/// 每个数字位独立滚动，使用 offset 位移实现垂直方向数字切换。
struct AnimatedCounterView: View {

    // MARK: 属性

    /// 目标数字
    let value: Int

    /// 字体大小
    var fontSize: CGFloat = 48

    /// 字体粗细
    var fontWeight: Font.Weight = .bold

    /// 字体设计
    var fontDesign: Font.Design = .monospaced

    /// 文字颜色
    var textColor: Color = .primary

    /// 最小显示位数（不足补零）
    var minDigits: Int = 2

    // MARK: 内部状态

    @State private var displayValue: Int = 0

    var body: some View {
        HStack(spacing: 0) {
            ForEach(digitCharacters, id: \.index) { item in
                if item.isSeparator {
                    Text(":")
                        .font(.system(size: fontSize * 0.8, weight: fontWeight, design: fontDesign))
                        .foregroundColor(textColor.opacity(0.6))
                        .padding(.horizontal, 2)
                } else {
                    DigitView(
                        digit: item.character,
                        fontSize: fontSize,
                        fontWeight: fontWeight,
                        fontDesign: fontDesign,
                        textColor: textColor
                    )
                }
            }
        }
        .onAppear {
            displayValue = value
        }
        .onChange(of: value) { _, newValue in
            withAnimation(DesignSystem.Animation.spring) {
                displayValue = newValue
            }
        }
    }

    // MARK: 辅助

    /// 数字位结构
    private struct DigitItem {
        let character: String
        let index: Int
        let isSeparator: Bool
    }

    /// 将数值分解为数字位列表
    private var digitCharacters: [DigitItem] {
        let formatted = formatValue(displayValue)
        var items: [DigitItem] = []
        var index = 0

        for char in formatted {
            items.append(DigitItem(
                character: String(char),
                index: index,
                isSeparator: char == ":"
            ))
            index += 1
        }

        return items
    }

    /// 格式化数值（含前导零和冒号）
    private func formatValue(_ val: Int) -> String {
        let minutes = val / 60
        let seconds = val % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

// MARK: - 单个数位视图

private struct DigitView: View {
    let digit: String
    let fontSize: CGFloat
    let fontWeight: Font.Weight
    let fontDesign: Font.Design
    let textColor: Color

    @State private var previousDigit: String = "0"
    @State private var offset: CGFloat = 0
    @State private var opacity: Double = 1

    var body: some View {
        Text(digit)
            .font(.system(size: fontSize, weight: fontWeight, design: fontDesign))
            .foregroundColor(textColor)
            .modifier(DigitTransitionModifier(
                digit: digit,
                fontSize: fontSize,
                fontWeight: fontWeight,
                fontDesign: fontDesign,
                textColor: textColor,
                previousDigit: $previousDigit,
                offset: $offset,
                opacity: $opacity
            ))
            .animation(DesignSystem.Animation.spring, value: digit)
    }
}

/// 数字过渡效果（传入完整字体配置，不依赖 View 扩展）
private struct DigitTransitionModifier: ViewModifier {
    let digit: String
    let fontSize: CGFloat
    let fontWeight: Font.Weight
    let fontDesign: Font.Design
    let textColor: Color
    @Binding var previousDigit: String
    @Binding var offset: CGFloat
    @Binding var opacity: Double

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if previousDigit != digit {
                    Text(previousDigit)
                        .font(.system(size: fontSize, weight: fontWeight, design: fontDesign))
                        .foregroundColor(textColor)
                        .offset(y: offset)
                        .opacity(opacity)
                }
            }
            .onChange(of: digit) { _, newDigit in
                previousDigit = newDigit
                withAnimation(.easeIn(duration: 0.15)) {
                    offset = 20
                    opacity = 0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    offset = -20
                    opacity = 0
                }
            }
    }
}

