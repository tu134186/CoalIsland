import SwiftUI

// MARK: - 身体轮廓

/// 下宽上窄的圆润团子，像一块被时间磨圆的煤
struct CoalBodyShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.500, y: h * 0.02))
        p.addCurve(
            to: CGPoint(x: w * 0.980, y: h * 0.615),
            control1: CGPoint(x: w * 0.790, y: h * 0.030),
            control2: CGPoint(x: w * 0.975, y: h * 0.290)
        )
        p.addCurve(
            to: CGPoint(x: w * 0.500, y: h * 1.000),
            control1: CGPoint(x: w * 0.985, y: h * 0.885),
            control2: CGPoint(x: w * 0.735, y: h * 0.995)
        )
        p.addCurve(
            to: CGPoint(x: w * 0.020, y: h * 0.615),
            control1: CGPoint(x: w * 0.265, y: h * 0.995),
            control2: CGPoint(x: w * 0.015, y: h * 0.885)
        )
        p.addCurve(
            to: CGPoint(x: w * 0.500, y: h * 0.020),
            control1: CGPoint(x: w * 0.025, y: h * 0.290),
            control2: CGPoint(x: w * 0.210, y: h * 0.030)
        )
        p.closeSubpath()
        return p
    }
}

/// 四角星（兴奋时的眼睛高光）
struct Star4: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        let inner = r * 0.26
        for i in 0..<8 {
            let a = Double(i) * Double.pi / 4.0 - Double.pi / 2.0
            let radius = i % 2 == 0 ? r : inner
            let pt = CGPoint(
                x: c.x + CGFloat(cos(a)) * radius,
                y: c.y + CGFloat(sin(a)) * radius
            )
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

/// 爱心
struct HeartShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        p.move(to: CGPoint(x: w * 0.5, y: h * 0.98))
        p.addCurve(
            to: CGPoint(x: 0, y: h * 0.30),
            control1: CGPoint(x: w * 0.18, y: h * 0.80),
            control2: CGPoint(x: 0, y: h * 0.58)
        )
        p.addCurve(
            to: CGPoint(x: w * 0.5, y: h * 0.22),
            control1: CGPoint(x: 0, y: h * 0.02),
            control2: CGPoint(x: w * 0.42, y: h * 0.02)
        )
        p.addCurve(
            to: CGPoint(x: w, y: h * 0.30),
            control1: CGPoint(x: w * 0.58, y: h * 0.02),
            control2: CGPoint(x: w, y: h * 0.02)
        )
        p.addCurve(
            to: CGPoint(x: w * 0.5, y: h * 0.98),
            control1: CGPoint(x: w, y: h * 0.58),
            control2: CGPoint(x: w * 0.82, y: h * 0.80)
        )
        p.closeSubpath()
        return p
    }
}

// MARK: - 眼睛样式

enum EyeStyle {
    case round
    case arc
    case closed
    case droop
    case wide

    init(_ e: PetExpression) {
        switch e {
        case .normal: self = .round
        case .happy: self = .arc
        case .hungry: self = .droop
        case .sleepy: self = .closed
        case .excited: self = .wide
        case .loved: self = .arc
        }
    }
}

// MARK: - 煤球

struct CoalPet: View {
    var expression: PetExpression = .normal
    var size: CGFloat = 120
    var animated: Bool = false
    var glow: Bool = false
    var stage: Int = 0
    /// -1…1 的视线方向，瞳孔跟着走
    var gaze: CGPoint = .zero

    @State private var breath = false
    @State private var blink = false
    @State private var drift = false
    @State private var blinkTask: Task<Void, Never>?

    private var detailed: Bool { size >= 44 }
    private var bodyW: CGFloat { size * 0.88 }
    private var bodyH: CGFloat { size * 0.84 }
    private var bodyCenterY: CGFloat { size * 0.10 + bodyH / 2 }

    private var eyeStyle: EyeStyle { EyeStyle(expression) }

    var body: some View {
        ZStack {
            if glow {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Pal.mint.opacity(0.26), Pal.mint.opacity(0.0)],
                            center: .center,
                            startRadius: 0,
                            endRadius: size * 0.60
                        )
                    )
                    .frame(width: size * 1.3, height: size * 1.3)
                    .scaleEffect(breath ? 1.05 : 0.94)
                    .blur(radius: size * 0.02)
            }

            // 地面投影
            Ellipse()
                .fill(Color.black.opacity(0.5))
                .frame(width: bodyW * 0.70, height: size * 0.09)
                .blur(radius: size * 0.045)
                .offset(y: size * 0.46)
                .opacity(0.85)

            petCore
                .scaleEffect(
                    x: breath ? 1.015 : 0.995,
                    y: breath ? 0.988 : 1.012,
                    anchor: .bottom
                )
                .offset(y: drift ? -size * 0.012 : size * 0.006)
        }
        .frame(width: size, height: size)
        .onAppear(perform: startMotion)
        .onDisappear {
            blinkTask?.cancel()
            blinkTask = nil
        }
    }

    // MARK: 主体

    private var petCore: some View {
        ZStack {
            // 身体
            CoalBodyShape()
                .fill(
                    RadialGradient(
                        colors: [Pal.coalTop, Pal.coalMid, Pal.coalBottom],
                        center: UnitPoint(x: 0.40, y: 0.26),
                        startRadius: size * 0.015,
                        endRadius: bodyW * 0.95
                    )
                )
                .overlay(
                    CoalBodyShape()
                        .stroke(
                            LinearGradient(
                                colors: [Color.white.opacity(0.20), Color.white.opacity(0.02)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: max(0.5, size * 0.006)
                        )
                )
                .overlay(highlights)
                .overlay(texture)
                .frame(width: bodyW, height: bodyH)
                .offset(y: bodyCenterY - size / 2)

            blush
            eyebrows
            eyes
            mouth
            tufts
            coalCrown
            decorations
        }
        .frame(width: size, height: size)
    }

    // MARK: 体表高光

    private var highlights: some View {
        ZStack {
            // 顶部主高光
            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.26), Color.white.opacity(0.0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: bodyW * 0.44, height: bodyH * 0.24)
                .blur(radius: size * 0.018)
                .offset(x: -bodyW * 0.06, y: -bodyH * 0.30)

            // 左下反光（环境光）
            Ellipse()
                .fill(Pal.sky.opacity(0.10))
                .frame(width: bodyW * 0.30, height: bodyH * 0.20)
                .blur(radius: size * 0.05)
                .offset(x: -bodyW * 0.28, y: bodyH * 0.14)
        }
    }

    // MARK: 煤渣颗粒

    private var texture: some View {
        Group {
            if detailed {
                ZStack {
                    // 全部避开五官区，只放在身体边缘
                    Circle().fill(Color.white.opacity(0.05)).frame(width: size * 0.030)
                        .offset(x: -bodyW * 0.36, y: -bodyH * 0.04)
                    Circle().fill(Color.black.opacity(0.30)).frame(width: size * 0.044)
                        .offset(x: bodyW * 0.38, y: bodyH * 0.10)
                    Circle().fill(Color.white.opacity(0.038)).frame(width: size * 0.020)
                        .offset(x: bodyW * 0.16, y: -bodyH * 0.36)
                    Circle().fill(Color.black.opacity(0.26)).frame(width: size * 0.034)
                        .offset(x: -bodyW * 0.40, y: bodyH * 0.26)
                    Circle().fill(Color.white.opacity(0.034)).frame(width: size * 0.024)
                        .offset(x: bodyW * 0.36, y: bodyH * 0.30)
                }
            }
        }
    }

    // MARK: 腮红

    private var blush: some View {
        Group {
            if detailed {
                let strength: Double = (expression == .loved || expression == .happy) ? 0.42 : 0.26
                HStack(spacing: bodyW * 0.36) {
                    Ellipse()
                        .fill(Pal.blush.opacity(strength))
                        .frame(width: size * 0.15, height: size * 0.085)
                        .blur(radius: size * 0.022)
                    Ellipse()
                        .fill(Pal.blush.opacity(strength))
                        .frame(width: size * 0.15, height: size * 0.085)
                        .blur(radius: size * 0.022)
                }
                .offset(y: bodyCenterY - size / 2 + bodyH * 0.20)
            }
        }
    }

    // MARK: 眉毛（只有饿的时候有）

    private var eyebrows: some View {
        Group {
            if expression == .hungry && detailed {
                HStack(spacing: bodyW * 0.20) {
                    Capsule()
                        .fill(Pal.eyeWhite.opacity(0.75))
                        .frame(width: size * 0.075, height: max(1.2, size * 0.014))
                        .rotationEffect(.degrees(14))
                    Capsule()
                        .fill(Pal.eyeWhite.opacity(0.75))
                        .frame(width: size * 0.075, height: max(1.2, size * 0.014))
                        .rotationEffect(.degrees(-14))
                }
                .offset(y: bodyCenterY - size / 2 - bodyH * 0.115)
            }
        }
    }

    // MARK: 眼睛

    private var eyes: some View {
        HStack(spacing: bodyW * 0.155) {
            eye(side: -1)
            eye(side: 1)
        }
        .offset(y: bodyCenterY - size / 2 - bodyH * 0.015)
        .scaleEffect(x: 1.0, y: blink ? 0.12 : 1.0, anchor: .center)
    }

    @ViewBuilder
    private func eye(side: CGFloat) -> some View {
        let w = size * 0.168
        let h = size * 0.205

        switch eyeStyle {
        case .arc, .closed:
            ArcEye(
                width: w,
                height: eyeStyle == .closed ? h * 0.46 : h * 0.62,
                thickness: size * 0.038,
                color: Pal.eyeWhite,
                curvedUp: eyeStyle == .arc
            )

        case .round, .droop:
            ZStack {
                Ellipse()
                    .fill(Pal.eyeWhite)
                    .frame(width: w, height: eyeStyle == .droop ? h * 0.66 : h)
                ZStack {
                    Circle()
                        .fill(Pal.pupil)
                        .frame(width: w * (eyeStyle == .droop ? 0.42 : 0.54),
                               height: w * (eyeStyle == .droop ? 0.42 : 0.54))
                    if detailed {
                        Circle()
                            .fill(Color.white.opacity(0.92))
                            .frame(width: w * 0.16)
                            .offset(x: -w * 0.13, y: -w * 0.14)
                    }
                }
                .offset(
                    x: side * w * 0.03 + gaze.x * w * 0.20,
                    y: (eyeStyle == .droop ? h * 0.04 : h * 0.07) + gaze.y * h * 0.16
                )
            }

        case .wide:
            ZStack {
                Ellipse()
                    .fill(Pal.eyeWhite)
                    .frame(width: w * 1.06, height: h * 1.02)
                Circle()
                    .fill(Pal.pupil)
                    .frame(width: w * 0.62)
                    .offset(x: gaze.x * w * 0.14, y: h * 0.05 + gaze.y * h * 0.10)
                if detailed {
                    Star4()
                        .fill(Color.white)
                        .frame(width: w * 0.42, height: w * 0.42)
                        .offset(x: -w * 0.12, y: -h * 0.16)
                } else {
                    Circle()
                        .fill(Color.white)
                        .frame(width: w * 0.20)
                        .offset(x: -w * 0.12, y: -h * 0.14)
                }
            }
        }
    }

    // MARK: 嘴

    @ViewBuilder
    private var mouth: some View {
        if detailed {
            Group {
                switch expression {
                case .happy, .loved, .excited:
                    MouthArc(open: expression == .excited)
                        .fill(Pal.pupil.opacity(0.85))
                        .frame(width: size * 0.095, height: size * 0.055)
                        .offset(y: bodyCenterY - size / 2 + bodyH * 0.155)
                case .hungry:
                    Ellipse()
                        .fill(Pal.pupil.opacity(0.7))
                        .frame(width: size * 0.045, height: size * 0.032)
                        .offset(y: bodyCenterY - size / 2 + bodyH * 0.165)
                default:
                    Capsule()
                        .fill(Pal.eyeWhite.opacity(0.55))
                        .frame(width: size * 0.045, height: max(1.0, size * 0.011))
                        .offset(y: bodyCenterY - size / 2 + bodyH * 0.16)
                }
            }
        }
    }

    // MARK: 呆毛

    private var tufts: some View {
        ZStack {
            TuftCurve(lean: drift ? 0.6 : -0.2)
                .stroke(Pal.coalTop.opacity(0.95),
                        style: StrokeStyle(lineWidth: max(1.0, size * 0.022), lineCap: .round))
                .frame(width: size * 0.16, height: size * 0.13)
                .offset(x: -size * 0.04, y: -size * 0.38)

            if detailed {
                TuftCurve(lean: drift ? -0.7 : 0.3)
                    .stroke(Pal.coalTop.opacity(0.75),
                            style: StrokeStyle(lineWidth: max(0.8, size * 0.016), lineCap: .round))
                    .frame(width: size * 0.12, height: size * 0.09)
                    .offset(x: size * 0.055, y: -size * 0.365)
            }
        }
    }

    // MARK: 进化装饰

    @ViewBuilder
    private var coalCrown: some View {
        if stage >= 2 {
            ZStack {
                // 三簇火苗
                FlameShape()
                    .fill(
                        LinearGradient(
                            colors: [Pal.gold, Pal.ember, Color(hex: 0xC63A12)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size * 0.13, height: size * 0.20)
                    .offset(x: size * 0.005, y: -size * 0.02)
                    .shadow(color: Pal.ember.opacity(0.85), radius: size * 0.05)

                FlameShape()
                    .fill(
                        LinearGradient(
                            colors: [Pal.gold.opacity(0.9), Pal.ember.opacity(0.7)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size * 0.085, height: size * 0.13)
                    .offset(x: -size * 0.095, y: size * 0.045)
                    .rotationEffect(.degrees(-14))

                FlameShape()
                    .fill(
                        LinearGradient(
                            colors: [Pal.gold.opacity(0.9), Pal.ember.opacity(0.7)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size * 0.085, height: size * 0.13)
                    .offset(x: size * 0.10, y: size * 0.045)
                    .rotationEffect(.degrees(14))
            }
            .offset(y: stage >= 4 ? -size * 0.47 : -size * 0.44)
            .scaleEffect((drift ? 1.04 : 0.97) * (stage >= 4 ? 1.26 : 1.0))

        } else if stage >= 1 {
            // 头顶一颗煤晶
            DiamondShape()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xFF8E6B), Color(hex: 0xB7331A)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size * 0.095, height: size * 0.135)
                .shadow(color: Pal.ember.opacity(0.8), radius: size * 0.045)
                .offset(y: -size * 0.42)
                .rotationEffect(.degrees(drift ? 6 : -6))
        }
    }

    // MARK: 装饰（Zzz / 爱心）

    @ViewBuilder
    private var decorations: some View {
        if expression == .sleepy {
            ZzzMark(size: size)
                .offset(x: size * 0.30, y: -size * 0.34)
                .opacity(drift ? 1.0 : 0.65)
        }
        if expression == .loved {
            HStack(spacing: size * 0.06) {
                HeartShape().fill(Pal.blush.opacity(0.9))
                    .frame(width: size * 0.075, height: size * 0.075)
                HeartShape().fill(Pal.blush.opacity(0.6))
                    .frame(width: size * 0.05, height: size * 0.05)
                    .offset(y: -size * 0.05)
            }
            .offset(x: size * 0.28, y: -size * 0.30 + (drift ? -size * 0.02 : size * 0.01))
        }
    }

    // MARK: 动画

    private func startMotion() {
        guard animated else { return }

        withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) {
            breath = true
        }
        withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
            drift = true
        }

        blinkTask = Task {
            while !Task.isCancelled {
                let wait = UInt64.random(in: 2_600_000_000...5_800_000_000)
                try? await Task.sleep(nanoseconds: wait)
                if Task.isCancelled { return }
                await MainActor.run {
                    withAnimation(.easeInOut(duration: 0.08)) { blink = true }
                }
                try? await Task.sleep(nanoseconds: 140_000_000)
                if Task.isCancelled { return }
                await MainActor.run {
                    withAnimation(.easeInOut(duration: 0.08)) { blink = false }
                }
            }
        }
    }
}

// MARK: - 零件

/// 弯月眼
struct ArcEye: View {
    var width: CGFloat
    var height: CGFloat
    var thickness: CGFloat
    var color: Color
    var curvedUp: Bool = true

    var body: some View {
        Path { p in
            p.move(to: CGPoint(x: 0, y: height))
            p.addQuadCurve(
                to: CGPoint(x: width, y: height),
                control: CGPoint(x: width / 2, y: curvedUp ? -height * 0.9 : height * 1.2)
            )
        }
        .stroke(color, style: StrokeStyle(lineWidth: thickness, lineCap: .round))
        .frame(width: width, height: height)
    }
}

/// 小嘴
struct MouthArc: Shape {
    var open: Bool = false

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        if open {
            p.move(to: CGPoint(x: 0, y: h * 0.15))
            p.addQuadCurve(to: CGPoint(x: w, y: h * 0.15), control: CGPoint(x: w * 0.5, y: h * 1.35))
            p.addQuadCurve(to: CGPoint(x: 0, y: h * 0.15), control: CGPoint(x: w * 0.5, y: h * 0.25))
        } else {
            p.move(to: CGPoint(x: 0, y: 0))
            p.addQuadCurve(to: CGPoint(x: w, y: 0), control: CGPoint(x: w * 0.5, y: h * 1.6))
            p.addLine(to: CGPoint(x: 0, y: 0))
        }
        p.closeSubpath()
        return p
    }
}

/// 呆毛
struct TuftCurve: Shape {
    var lean: CGFloat

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        p.move(to: CGPoint(x: w * 0.5, y: h))
        p.addQuadCurve(
            to: CGPoint(x: w * (0.35 + lean * 0.35), y: 0),
            control: CGPoint(x: w * (0.55 + lean * 0.15), y: h * 0.45)
        )
        return p
    }
}

/// Zzz
struct ZzzMark: View {
    var size: CGFloat

    var body: some View {
        ZStack {
            Text("z")
                .font(.system(size: size * 0.15, weight: .heavy, design: .rounded))
                .foregroundColor(Pal.eyeWhite.opacity(0.9))
                .offset(x: size * 0.03, y: size * 0.03)
            Text("z")
                .font(.system(size: size * 0.105, weight: .heavy, design: .rounded))
                .foregroundColor(Pal.eyeWhite.opacity(0.65))
                .offset(x: -size * 0.055, y: -size * 0.06)
            Text("z")
                .font(.system(size: size * 0.07, weight: .heavy, design: .rounded))
                .foregroundColor(Pal.eyeWhite.opacity(0.4))
                .offset(x: -size * 0.10, y: -size * 0.12)
        }
    }
}

/// 火苗
struct FlameShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        p.move(to: CGPoint(x: w * 0.5, y: 0))
        p.addCurve(
            to: CGPoint(x: w * 0.5, y: h),
            control1: CGPoint(x: w * 1.02, y: h * 0.46),
            control2: CGPoint(x: w * 0.92, y: h)
        )
        p.addCurve(
            to: CGPoint(x: w * 0.5, y: 0),
            control1: CGPoint(x: w * 0.08, y: h),
            control2: CGPoint(x: -w * 0.02, y: h * 0.46)
        )
        p.closeSubpath()
        return p
    }
}

// MARK: - 预览辅助

struct CoalPet_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Pal.bg
            VStack(spacing: 20) {
                CoalPet(expression: .normal, size: 140, animated: true, glow: true)
                HStack(spacing: 14) {
                    CoalPet(expression: .happy, size: 56)
                    CoalPet(expression: .hungry, size: 56)
                    CoalPet(expression: .sleepy, size: 56)
                    CoalPet(expression: .excited, size: 56)
                    CoalPet(expression: .loved, size: 56)
                }
            }
        }
    }
}
