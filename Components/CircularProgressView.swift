import SwiftUI

// MARK: - 圆环进度条（带内嵌时间）

/// Canvas 驱动的圆环进度条，中心显示时间数字
///
/// 使用单个 Canvas 绘制轨道 + 进度弧 + 光晕，
/// 进度变化有线性动画，支持 work/shortBreak/longBreak 三色。
struct CircularProgressView: View {
    let progress: Double
    let timeDisplay: String
    let phase: TimerPhase
    var ringSize: CGFloat = 200
    var lineWidth: CGFloat = 10

    @State private var animatedProgress: Double = 0

    // MARK: 颜色映射

    private var ringColor: Color {
        switch phase {
        case .work:       Color(red: 0.847, green: 0.353, blue: 0.188) // D85A30
        case .shortBreak: Color.teal
        case .longBreak:  Color.blue
        }
    }

    private var trackColor: Color {
        Color.secondary.opacity(0.2)
    }

    var body: some View {
        ZStack {
            // 单 Canvas 绘制全部圆环元素
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = (min(size.width, size.height) - lineWidth) / 2

                // 1. 背景轨道
                var trackPath = Path()
                trackPath.addArc(
                    center: center, radius: radius,
                    startAngle: .degrees(0), endAngle: .degrees(360),
                    clockwise: false
                )
                context.stroke(trackPath,
                    with: .color(trackColor),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))

                // 2. 进度弧（从 12 点顺时针填充）
                if animatedProgress > 0.001 {
                    var progressPath = Path()
                    progressPath.addArc(
                        center: center, radius: radius,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(-90 + 360 * animatedProgress),
                        clockwise: false
                    )
                    context.stroke(progressPath,
                        with: .color(ringColor),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))

                    // 3. 末端光晕
                    let endRad = (-90 + 360 * animatedProgress) * .pi / 180
                    let capCenter = CGPoint(
                        x: center.x + radius * cos(endRad),
                        y: center.y + radius * sin(endRad)
                    )
                    let glowRect = CGRect(
                        x: capCenter.x - lineWidth * 1.2,
                        y: capCenter.y - lineWidth * 1.2,
                        width: lineWidth * 2.4,
                        height: lineWidth * 2.4
                    )
                    context.addFilter(.blur(radius: lineWidth * 0.4))
                    context.fill(Path(ellipseIn: glowRect),
                        with: .color(ringColor.opacity(0.5)))
                }
            }
            .frame(width: ringSize, height: ringSize)

            // 4. 内嵌时间文字
            VStack(spacing: 4) {
                Text(timeDisplay)
                    .font(.system(size: 52, weight: .regular, design: .monospaced))
                    .monospacedDigit()
                    .foregroundColor(.primary)

                Text(loc("Remaining"))
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
        }
        .frame(width: ringSize, height: ringSize)
        .onAppear {
            animatedProgress = progress
        }
        .onChange(of: progress) { _, newValue in
            withAnimation(.linear(duration: 1.0)) {
                animatedProgress = newValue
            }
        }
    }
}

// MARK: - Previews

#if DEBUG
#Preview("0% — 25:00") {
    CircularProgressView(progress: 0, timeDisplay: "25:00", phase: .work)
        .padding()
}

#Preview("50% — 12:30") {
    CircularProgressView(progress: 0.5, timeDisplay: "12:30", phase: .work)
        .padding()
}

#Preview("100% — Short Break") {
    CircularProgressView(progress: 1.0, timeDisplay: "00:00", phase: .shortBreak)
        .padding()
}

#Preview("Long Break — 75%") {
    CircularProgressView(progress: 0.75, timeDisplay: "03:45", phase: .longBreak)
        .padding()
}
#endif
