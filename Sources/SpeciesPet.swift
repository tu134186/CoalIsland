import Foundation
import SwiftUI

// MARK: - 物种

enum PetSpecies: String, Codable, CaseIterable, Identifiable {
    case coal
    case slime
    case ghost
    case pixel

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .coal: return "煤球"
        case .slime: return "史莱姆"
        case .ghost: return "小幽灵"
        case .pixel: return "像素猫"
        }
    }

    var tagline: String {
        switch self {
        case .coal: return "从烟囱里掉出来的，一脸无辜"
        case .slime: return "会晃，会抖，摸起来凉凉的"
        case .ghost: return "飘着走，胆子很小"
        case .pixel: return "八位机时代跑出来的猫"
        }
    }

    var defaultName: String {
        switch self {
        case .coal: return "煤球"
        case .slime: return "果冻"
        case .ghost: return "小雾"
        case .pixel: return "咪咪"
        }
    }

    var accent: Color {
        switch self {
        case .coal: return Pal.mint
        case .slime: return Color(hex: 0x6BE3C0)
        case .ghost: return Color(hex: 0xA9B6FF)
        case .pixel: return Color(hex: 0xF5A55C)
        }
    }

    /// 五个阶段的名字（幼年期 → 成长期 → 成熟期 → 完全体 → 究极体）
    var stageNames: [String] {
        switch self {
        case .coal: return ["煤渣", "小煤球", "煤球仔", "煤晶兽", "永燃煤王"]
        case .slime: return ["水珠", "果冻仔", "果冻兽", "晶核兽", "极光史莱姆"]
        case .ghost: return ["雾团", "游魂", "鬼火", "灵主", "冥界灵王"]
        case .pixel: return ["8bit 猫", "16bit 猫", "32bit 猫", "像素王猫", "彩虹猫神"]
        }
    }

    static func from(_ raw: String) -> PetSpecies {
        PetSpecies(rawValue: raw) ?? .coal
    }
}

/// 等级 → 阶段（0 幼年期 · 1 成长期 · 2 成熟期 · 3 完全体 · 4 究极体）
func petStage(level: Int) -> Int {
    if level >= 14 { return 4 }
    if level >= 10 { return 3 }
    if level >= 6 { return 2 }
    if level >= 3 { return 1 }
    return 0
}

let petStageTitles = ["幼年期", "成长期", "成熟期", "完全体", "究极体"]
let petStageThresholds = [1, 3, 6, 10, 14]

func petStageTitle(_ stage: Int) -> String {
    let i = max(0, min(petStageTitles.count - 1, stage))
    return petStageTitles[i]
}

// MARK: - 统一入口

struct PetFigure: View {
    var species: PetSpecies
    var expression: PetExpression
    var stage: Int
    var size: CGFloat
    var animated: Bool = false
    var glow: Bool = false
    var gaze: CGPoint = .zero

    var body: some View {
        ZStack {
            if stage >= 3 {
                StageAura(stage: stage, size: size, tint: species.accent)
                EvolveWings(species: species, stage: stage, size: size)
            }
            figure
        }
    }

    @ViewBuilder
    private var figure: some View {
        switch species {
        case .coal:
            CoalPet(expression: expression, size: size, animated: animated,
                    glow: glow, stage: stage, gaze: gaze)
        case .slime:
            SlimePet(expression: expression, size: size, animated: animated,
                     glow: glow, stage: stage, gaze: gaze)
        case .ghost:
            GhostPet(expression: expression, size: size, animated: animated,
                     glow: glow, stage: stage, gaze: gaze)
        case .pixel:
            PixelPet(expression: expression, size: size, animated: animated,
                     glow: glow, stage: stage, gaze: gaze)
        }
    }
}

// MARK: - 完全体 / 究极体 光环

/// 完全体 / 究极体：背后长出的翅膀（4 阶更大）
struct EvolveWings: View {
    var species: PetSpecies
    var stage: Int
    var size: CGFloat
    @State private var flap = false

    private var palette: [Color] {
        switch species {
        case .coal: return [Pal.gold, Pal.ember, Color(hex: 0x8E2A0E)]
        case .slime: return [Color(hex: 0xA8FFE8), Color(hex: 0x45C9A6), Color(hex: 0x147A68)]
        case .ghost: return [Color(hex: 0xFFFFFF), Color(hex: 0xBFC8F2), Color(hex: 0x7E87C9)]
        case .pixel: return [Pal.gold, Color(hex: 0xFFB347), Color(hex: 0xD07A1E)]
        }
    }

    private var big: Bool { stage >= 4 }
    private var wingW: CGFloat { size * (big ? 0.58 : 0.44) }
    private var wingH: CGFloat { size * (big ? 0.50 : 0.38) }

    var body: some View {
        ZStack {
            wing(side: -1)
            wing(side: 1)
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) { flap = true }
        }
    }

    private func wing(side: CGFloat) -> some View {
        WingShape()
            .fill(
                LinearGradient(colors: palette, startPoint: .top, endPoint: .bottom)
            )
            .overlay(
                WingShape().stroke(palette[0].opacity(0.85), lineWidth: max(0.6, size * 0.008))
            )
            .frame(width: wingW, height: wingH)
            .scaleEffect(x: side, y: 1)
            .rotationEffect(.degrees(Double(side) * (flap ? 7 : -3)))
            .offset(x: side * (size * 0.09 + wingW * 0.5), y: -size * 0.04)
            .shadow(color: palette[0].opacity(0.45), radius: size * 0.05)
    }
}

/// 翅膀轮廓：根部在左下，翼尖朝右上（另一边靠 scaleEffect(x: -1) 镜像）
struct WingShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: 0, y: h * 0.96))
        p.addCurve(
            to: CGPoint(x: w * 0.98, y: h * 0.04),
            control1: CGPoint(x: w * 0.26, y: h * 0.76),
            control2: CGPoint(x: w * 0.62, y: h * 0.30)
        )
        p.addCurve(
            to: CGPoint(x: w * 0.66, y: h * 0.55),
            control1: CGPoint(x: w * 0.99, y: h * 0.30),
            control2: CGPoint(x: w * 0.88, y: h * 0.47)
        )
        p.addCurve(
            to: CGPoint(x: w * 0.40, y: h * 0.84),
            control1: CGPoint(x: w * 0.56, y: h * 0.66),
            control2: CGPoint(x: w * 0.47, y: h * 0.77)
        )
        p.addCurve(
            to: CGPoint(x: 0, y: h * 0.96),
            control1: CGPoint(x: w * 0.28, y: h * 0.90),
            control2: CGPoint(x: w * 0.14, y: h * 0.95)
        )
        p.closeSubpath()
        return p
    }
}

struct StageAura: View {
    var stage: Int
    var size: CGFloat
    var tint: Color

    @State private var spin = false
    @State private var pulse = false

    private var sparkCount: Int { stage >= 4 ? 8 : 5 }

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(
                    AngularGradient(
                        colors: stage >= 4
                            ? [Pal.gold, Color(hex: 0x8FB8FF), Color(hex: 0xFF8FB8), Pal.gold]
                            : [Pal.gold.opacity(0.85), Pal.gold.opacity(0.05), Pal.gold.opacity(0.85)],
                        center: .center
                    ),
                    lineWidth: max(1.2, size * 0.016)
                )
                .frame(width: size * 0.94, height: size * 0.94)
                .rotationEffect(.degrees(spin ? 360 : 0))
                .opacity(0.85)
                .blur(radius: stage >= 4 ? 0.4 : 0.8)

            if stage >= 4 {
                Circle()
                    .stroke(Pal.gold.opacity(0.45), lineWidth: 1)
                    .frame(width: size * 0.78, height: size * 0.78)
                    .scaleEffect(pulse ? 1.1 : 0.93)
            }

            ForEach(0..<sparkCount, id: \.self) { i in
                let ang = Double(i) / Double(sparkCount) * 2.0 * Double.pi
                Image(systemName: "sparkle")
                    .font(.system(size: max(6, size * 0.08), weight: .bold))
                    .foregroundColor(i % 2 == 0 ? Pal.gold : tint)
                    .shadow(color: Pal.gold.opacity(0.8), radius: size * 0.03)
                    .offset(x: CGFloat(cos(ang)) * size * 0.44, y: CGFloat(sin(ang)) * size * 0.44)
                    .opacity(pulse ? 1 : 0.5)
            }
            .rotationEffect(.degrees(spin ? -360 : 0))
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.linear(duration: stage >= 4 ? 9 : 14).repeatForever(autoreverses: false)) { spin = true }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}

// MARK: - 通用表情映射（复用煤球的眼睛零件时用）

extension PetExpression {
    var eyeStyle: EyeStyle { EyeStyle(self) }
}

// MARK: - 史莱姆

struct SlimeBodyShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.500, y: h * 0.015))
        p.addCurve(
            to: CGPoint(x: w * 0.985, y: h * 0.760),
            control1: CGPoint(x: w * 0.860, y: h * 0.030),
            control2: CGPoint(x: w * 0.985, y: h * 0.380)
        )
        p.addCurve(
            to: CGPoint(x: w * 0.500, y: h * 0.995),
            control1: CGPoint(x: w * 0.985, y: h * 1.020),
            control2: CGPoint(x: w * 0.780, y: h * 0.995)
        )
        p.addCurve(
            to: CGPoint(x: w * 0.015, y: h * 0.760),
            control1: CGPoint(x: w * 0.220, y: h * 0.995),
            control2: CGPoint(x: w * 0.015, y: h * 1.020)
        )
        p.addCurve(
            to: CGPoint(x: w * 0.500, y: h * 0.015),
            control1: CGPoint(x: w * 0.015, y: h * 0.380),
            control2: CGPoint(x: w * 0.140, y: h * 0.030)
        )
        p.closeSubpath()
        return p
    }
}

struct SlimePet: View {
    var expression: PetExpression = .normal
    var size: CGFloat = 120
    var animated: Bool = false
    var glow: Bool = false
    var stage: Int = 0
    var gaze: CGPoint = .zero

    @State private var wobble = false
    @State private var bob = false

    private var detailed: Bool { size >= 44 }
    private var bodyW: CGFloat { size * 0.90 }
    private var bodyH: CGFloat { size * 0.80 }
    private var bodyCenterY: CGFloat { size * 0.13 + bodyH / 2 }

    var body: some View {
        ZStack {
            if glow || stage >= 2 {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Pal.mint.opacity(stage >= 2 ? 0.30 : 0.18), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: size * 0.62
                        )
                    )
                    .frame(width: size * 1.35, height: size * 1.35)
            }

            Ellipse()
                .fill(Color.black.opacity(0.42))
                .frame(width: bodyW * 0.78, height: size * 0.085)
                .blur(radius: size * 0.045)
                .offset(y: size * 0.45)

            slimeCore
                .scaleEffect(x: wobble ? 1.035 : 0.972, y: wobble ? 0.965 : 1.030, anchor: .bottom)
                .offset(y: bob ? -size * 0.012 : size * 0.004)
        }
        .frame(width: size, height: size)
        .onAppear(perform: startMotion)
    }

    private var slimeCore: some View {
        ZStack {
            SlimeBodyShape()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: 0x8FF5D8).opacity(0.92),
                            Color(hex: 0x45C9A6).opacity(0.88),
                            Color(hex: 0x1E8A76).opacity(0.90),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    SlimeBodyShape()
                        .stroke(Color(hex: 0xC9FFF0).opacity(0.55), lineWidth: max(0.6, size * 0.007))
                )
                .overlay(coreShine)
                .overlay(bubbles)
                .frame(width: bodyW, height: bodyH)
                .offset(y: bodyCenterY - size / 2)

            blush
            eyes
            mouth
            if stage >= 1 {
                crown
            }
        }
        .frame(width: size, height: size)
    }

    /// 内部发光核心（第三阶段才有）
    @ViewBuilder
    private var coreShine: some View {
        if stage >= 2 {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Pal.gold.opacity(0.95), Pal.gold.opacity(0.05)],
                        center: .center,
                        startRadius: 0,
                        endRadius: size * 0.10
                    )
                )
                .frame(width: size * 0.22, height: size * 0.22)
                .offset(y: bodyH * 0.10)
                .blur(radius: size * 0.012)
        }
    }

    private var bubbles: some View {
        Group {
            if detailed {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.22))
                        .frame(width: size * 0.055)
                        .offset(x: -bodyW * 0.16, y: -bodyH * 0.10)
                    Circle()
                        .fill(Color.white.opacity(0.16))
                        .frame(width: size * 0.035)
                        .offset(x: bodyW * 0.22, y: bodyH * 0.02)
                    if stage >= 1 {
                        Circle()
                            .fill(Color.white.opacity(0.18))
                            .frame(width: size * 0.028)
                            .offset(x: bodyW * 0.10, y: -bodyH * 0.22)
                    }
                    // 顶部弧形高光
                    Ellipse()
                        .fill(Color.white.opacity(0.30))
                        .frame(width: bodyW * 0.34, height: bodyH * 0.11)
                        .blur(radius: size * 0.015)
                        .offset(x: -bodyW * 0.08, y: -bodyH * 0.32)
                }
            }
        }
    }

    private var blush: some View {
        Group {
            if detailed {
                HStack(spacing: bodyW * 0.34) {
                    Ellipse().fill(Pal.blush.opacity(0.32))
                        .frame(width: size * 0.15, height: size * 0.08)
                        .blur(radius: size * 0.022)
                    Ellipse().fill(Pal.blush.opacity(0.32))
                        .frame(width: size * 0.15, height: size * 0.08)
                        .blur(radius: size * 0.022)
                }
                .offset(y: bodyCenterY - size / 2 + bodyH * 0.19)
            }
        }
    }

    private var eyes: some View {
        HStack(spacing: bodyW * 0.20) {
            PetEye(side: -1, expression: expression, size: size, gaze: gaze)
            PetEye(side: 1, expression: expression, size: size, gaze: gaze)
        }
        .offset(y: bodyCenterY - size / 2 - bodyH * 0.02)
    }

    @ViewBuilder
    private var mouth: some View {
        if detailed {
            PetMouth(expression: expression, size: size)
                .offset(y: bodyCenterY - size / 2 + bodyH * 0.15)
        }
    }

    /// 第二三阶段的头顶小皇冠/结晶
    private var crown: some View {
        ZStack {
            if stage >= 2 {
                // 第三阶段：金色小皇冠
                CrownShape()
                    .fill(
                        LinearGradient(
                            colors: [Pal.gold, Color(hex: 0xE09A3A)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size * 0.26, height: size * 0.15)
                    .shadow(color: Pal.gold.opacity(0.7), radius: size * 0.05)
            } else {
                // 第二阶段：冰晶
                DiamondShape()
                    .fill(Color(hex: 0xC9FFF0).opacity(0.9))
                    .frame(width: size * 0.10, height: size * 0.14)
                    .shadow(color: Pal.mint.opacity(0.7), radius: size * 0.04)
            }
        }
        .offset(y: -size * 0.40)
    }

    private func startMotion() {
        guard animated else { return }
        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
            wobble = true
        }
        withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
            bob = true
        }
    }
}

// MARK: - 共享零件（给非煤球物种用）

struct PetEye: View {
    var side: CGFloat
    var expression: PetExpression
    var size: CGFloat
    var white: Color = Pal.eyeWhite
    var pupilColor: Color = Pal.pupil
    var glossy: Bool = true
    var gaze: CGPoint = .zero

    var body: some View {
        let w = size * 0.165
        let h = size * 0.200
        let style = expression.eyeStyle

        switch style {
        case .arc, .closed:
            ArcEye(
                width: w,
                height: style == .closed ? h * 0.44 : h * 0.60,
                thickness: size * 0.036,
                color: white,
                curvedUp: style == .arc
            )
        case .round, .droop:
            ZStack {
                Ellipse()
                    .fill(white)
                    .frame(width: w, height: style == .droop ? h * 0.64 : h)
                ZStack {
                    Circle()
                        .fill(pupilColor)
                        .frame(width: w * (style == .droop ? 0.42 : 0.54))
                    if glossy {
                        Circle()
                            .fill(Color.white.opacity(0.92))
                            .frame(width: w * 0.17)
                            .offset(x: -w * 0.13, y: -w * 0.14)
                    }
                }
                .offset(
                    x: side * w * 0.03 + gaze.x * w * 0.18,
                    y: (style == .droop ? h * 0.05 : h * 0.07) + gaze.y * h * 0.14
                )
            }
        case .wide:
            ZStack {
                Ellipse().fill(white).frame(width: w * 1.06, height: h * 1.02)
                Circle().fill(pupilColor).frame(width: w * 0.60).offset(y: h * 0.05)
                Star4().fill(Color.white)
                    .frame(width: w * 0.40, height: w * 0.40)
                    .offset(x: -w * 0.12, y: -h * 0.16)
            }
        }
    }
}

struct PetMouth: View {
    var expression: PetExpression
    var size: CGFloat

    var body: some View {
        switch expression {
        case .happy, .loved, .excited:
            MouthArc(open: expression == .excited)
                .fill(Pal.pupil.opacity(0.85))
                .frame(width: size * 0.09, height: size * 0.05)
        case .hungry:
            Ellipse()
                .fill(Pal.pupil.opacity(0.7))
                .frame(width: size * 0.045, height: size * 0.032)
        default:
            Capsule()
                .fill(Pal.eyeWhite.opacity(0.5))
                .frame(width: size * 0.045, height: max(1.0, size * 0.011))
        }
    }
}

struct DiamondShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        p.closeSubpath()
        return p
    }
}

struct CrownShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        p.move(to: CGPoint(x: 0, y: h))
        p.addLine(to: CGPoint(x: 0, y: h * 0.25))
        p.addLine(to: CGPoint(x: w * 0.22, y: h * 0.62))
        p.addLine(to: CGPoint(x: w * 0.38, y: 0))
        p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.52))
        p.addLine(to: CGPoint(x: w * 0.62, y: 0))
        p.addLine(to: CGPoint(x: w * 0.78, y: h * 0.62))
        p.addLine(to: CGPoint(x: w, y: h * 0.25))
        p.addLine(to: CGPoint(x: w, y: h))
        p.closeSubpath()
        return p
    }
}

// MARK: - 小幽灵

struct GhostBodyShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var p = Path()
        let bottomY = h * 0.88

        p.move(to: CGPoint(x: 0, y: bottomY))
        p.addLine(to: CGPoint(x: 0, y: h * 0.38))
        p.addCurve(
            to: CGPoint(x: w, y: h * 0.38),
            control1: CGPoint(x: 0, y: h * 0.01),
            control2: CGPoint(x: w, y: h * 0.01)
        )
        p.addLine(to: CGPoint(x: w, y: bottomY))

        let waves = 3
        let seg = w / CGFloat(waves)
        var x = w
        for _ in 0..<waves {
            let midX = x - seg * 0.5
            let endX = x - seg
            p.addQuadCurve(
                to: CGPoint(x: endX, y: bottomY),
                control: CGPoint(x: midX, y: bottomY + h * 0.12)
            )
            x = endX
        }
        p.closeSubpath()
        return p
    }
}

struct GhostPet: View {
    var expression: PetExpression = .normal
    var size: CGFloat = 120
    var animated: Bool = false
    var glow: Bool = false
    var stage: Int = 0
    var gaze: CGPoint = .zero

    @State private var float = false
    @State private var tailWave = false

    private var detailed: Bool { size >= 44 }
    private var bodyW: CGFloat { size * 0.78 }
    private var bodyH: CGFloat { size * 0.76 }
    private var bodyCenterY: CGFloat { size * 0.10 + bodyH / 2 }

    var body: some View {
        ZStack {
            if glow || stage >= 1 {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: 0xA9B6FF).opacity(0.22), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: size * 0.60
                        )
                    )
                    .frame(width: size * 1.35, height: size * 1.35)
            }

            ghostCore
                .offset(y: float ? -size * 0.035 : size * 0.012)
        }
        .frame(width: size, height: size)
        .onAppear(perform: startMotion)
    }

    private var ghostCore: some View {
        ZStack {
            if stage >= 1 {
                ghostTail
            }

            GhostBodyShape()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: 0xFFFFFF),
                            Color(hex: 0xE6EAFF),
                            Color(hex: 0xBFC8F2),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    GhostBodyShape()
                        .stroke(Color(hex: 0xDDE4FF).opacity(0.7), lineWidth: max(0.5, size * 0.006))
                )
                .overlay(shine)
                .frame(width: bodyW, height: bodyH)
                .offset(y: bodyCenterY - size / 2)

            blush
            eyes
            mouth
            if stage >= 2 {
                halo
            }
        }
        .frame(width: size, height: size)
    }

    private var shine: some View {
        Group {
            if detailed {
                Ellipse()
                    .fill(Color.white.opacity(0.85))
                    .frame(width: bodyW * 0.30, height: bodyH * 0.13)
                    .blur(radius: size * 0.018)
                    .offset(x: -bodyW * 0.10, y: -bodyH * 0.30)
            }
        }
    }

    private var ghostTail: some View {
        ZStack {
            if stage >= 2 {
                // 第三阶段：长尾双叉
                TailCurve(sway: tailWave ? 0.35 : -0.35, fork: true)
                    .stroke(Color(hex: 0xD5DCFF).opacity(0.85),
                            style: StrokeStyle(lineWidth: max(1.5, size * 0.045), lineCap: .round))
                    .frame(width: size * 0.30, height: size * 0.30)
                    .offset(x: size * 0.10, y: size * 0.26)
            } else {
                TailCurve(sway: tailWave ? 0.30 : -0.30, fork: false)
                    .stroke(Color(hex: 0xD5DCFF).opacity(0.75),
                            style: StrokeStyle(lineWidth: max(1.2, size * 0.040), lineCap: .round))
                    .frame(width: size * 0.22, height: size * 0.24)
                    .offset(x: size * 0.06, y: size * 0.28)
            }
        }
    }

    private var blush: some View {
        Group {
            if detailed {
                HStack(spacing: bodyW * 0.40) {
                    Ellipse().fill(Color(hex: 0xA9B6FF).opacity(0.35))
                        .frame(width: size * 0.13, height: size * 0.07)
                        .blur(radius: size * 0.020)
                    Ellipse().fill(Color(hex: 0xA9B6FF).opacity(0.35))
                        .frame(width: size * 0.13, height: size * 0.07)
                        .blur(radius: size * 0.020)
                }
                .offset(y: bodyCenterY - size / 2 + bodyH * 0.16)
            }
        }
    }

    private var eyes: some View {
        HStack(spacing: bodyW * 0.235) {
            PetEye(side: -1, expression: expression, size: size,
                   white: Pal.pupil, pupilColor: Color(hex: 0x2A2A40), glossy: false, gaze: gaze)
            PetEye(side: 1, expression: expression, size: size,
                   white: Pal.pupil, pupilColor: Color(hex: 0x2A2A40), glossy: false, gaze: gaze)
        }
        .offset(y: bodyCenterY - size / 2 - bodyH * 0.04)
    }

    private var mouth: some View {
        Group {
            if detailed {
                PetMouth(expression: expression, size: size)
                    .offset(y: bodyCenterY - size / 2 + bodyH * 0.12)
            }
        }
    }

    private var halo: some View {
        Ellipse()
            .stroke(
                LinearGradient(
                    colors: [Pal.gold, Color(hex: 0xFFE9A8), Pal.gold],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                lineWidth: max(1.5, size * 0.022)
            )
            .frame(width: size * 0.34, height: size * 0.085)
            .shadow(color: Pal.gold.opacity(0.8), radius: size * 0.04)
            .offset(y: -size * 0.40)
    }

    private func startMotion() {
        guard animated else { return }
        withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
            float = true
        }
        withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
            tailWave = true
        }
    }
}

struct TailCurve: Shape {
    var sway: CGFloat
    var fork: Bool

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        p.move(to: CGPoint(x: w * 0.20, y: 0))
        p.addQuadCurve(
            to: CGPoint(x: w * (0.60 + sway * 0.6), y: h),
            control: CGPoint(x: w * (0.05 + sway), y: h * 0.55)
        )
        if fork {
            p.move(to: CGPoint(x: w * (0.60 + sway * 0.6), y: h))
            p.addQuadCurve(
                to: CGPoint(x: w * 0.95, y: h * 0.75),
                control: CGPoint(x: w * 0.85, y: h * 0.98)
            )
        }
        return p
    }
}

// MARK: - 像素猫

struct PixelPet: View {
    var expression: PetExpression = .normal
    var size: CGFloat = 120
    var animated: Bool = false
    var glow: Bool = false
    var stage: Int = 0
    var gaze: CGPoint = .zero

    @State private var hop = false

    private var grid: [[Int]] { PixelArt.grid(stage: stage, expression: expression) }

    var body: some View {
        ZStack {
            if glow || stage >= 2 {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: 0xF5A55C).opacity(0.20), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: size * 0.58
                        )
                    )
                    .frame(width: size * 1.30, height: size * 1.30)
            }

            PixelCanvas(grid: grid, size: size)
                .offset(y: hop ? -size * 0.02 : size * 0.008)
        }
        .frame(width: size, height: size)
        .onAppear(perform: startMotion)
    }

    private func startMotion() {
        guard animated else { return }
        withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
            hop = true
        }
    }
}

struct PixelCanvas: View {
    var grid: [[Int]]
    var size: CGFloat

    var body: some View {
        Canvas { context, canvasSize in
            let rows = grid.count
            guard rows > 0 else { return }
            let cols = grid[0].count
            let cell = min(canvasSize.width / CGFloat(cols), canvasSize.height / CGFloat(rows))
            let originX = (canvasSize.width - cell * CGFloat(cols)) / 2
            let originY = (canvasSize.height - cell * CGFloat(rows)) / 2

            for r in 0..<rows {
                for c in 0..<cols {
                    let v = grid[r][c]
                    if v == 0 { continue }
                    let rect = CGRect(
                        x: originX + CGFloat(c) * cell,
                        y: originY + CGFloat(r) * cell,
                        width: cell + 0.6,
                        height: cell + 0.6
                    )
                    context.fill(Path(rect), with: .color(PixelArt.color(v)))
                }
            }
        }
        .frame(width: size, height: size)
    }
}

enum PixelArt {
    // 颜色索引：0 透明 1 主体 2 深色主体 3 眼白 4 瞳孔 5 腮红 6 金
    static func color(_ v: Int) -> Color {
        switch v {
        case 1: return Color(hex: 0xF5A55C)
        case 2: return Color(hex: 0xD97F3C)
        case 3: return Color(hex: 0xFFFCF2)
        case 4: return Color(hex: 0x241A14)
        case 5: return Color(hex: 0xFF8FA3)
        case 6: return Pal.gold
        default: return .clear
        }
    }

    static func grid(stage: Int, expression: PetExpression) -> [[Int]] {
        // 12 列
        var g: [[Int]] = []

        if stage >= 2 {
            // 皇冠两行
            g.append([0, 0, 0, 6, 0, 0, 6, 0, 0, 6, 0, 0])
            g.append([0, 0, 0, 0, 6, 6, 6, 6, 6, 0, 0, 0])
        } else if stage == 1 {
            // 一颗小星
            g.append([0, 0, 0, 0, 6, 6, 0, 0, 0, 0, 0, 0])
        }

        // 耳朵
        g.append([0, 0, 1, 0, 0, 0, 0, 0, 0, 1, 0, 0])
        g.append([0, 1, 1, 0, 0, 0, 0, 0, 0, 1, 1, 0])
        g.append([0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0])
        g.append([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
        g.append([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])

        // 眼睛
        if expression == .sleepy || expression == .happy {
            g.append([1, 1, 4, 4, 1, 1, 1, 4, 4, 1, 1, 1])
            g.append([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
        } else {
            g.append([1, 1, 3, 3, 1, 1, 1, 3, 3, 1, 1, 1])
            g.append([1, 1, 3, 4, 1, 1, 1, 3, 4, 1, 1, 1])
        }

        // 腮红 + 嘴
        g.append([1, 1, 5, 1, 1, 4, 4, 1, 1, 5, 1, 1])
        g.append([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
        g.append([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
        g.append([0, 2, 1, 1, 1, 1, 1, 1, 1, 1, 2, 0])

        if stage >= 1 {
            // 身体
            g.append([0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0])
            g.append([0, 0, 1, 1, 2, 1, 1, 2, 1, 1, 0, 0])
            g.append([0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0])
            g.append([0, 1, 1, 0, 0, 0, 0, 0, 0, 1, 1, 0])
        }

        return g
    }
}
