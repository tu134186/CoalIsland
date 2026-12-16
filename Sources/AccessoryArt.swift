import SwiftUI

/// 把装扮叠在宠物身上。位置按 size 比例算，适配四种宠物。
struct AccessoryOverlay: View {
    var accessories: [Accessory]
    var size: CGFloat
    var animated: Bool = false

    var body: some View {
        ZStack {
            ForEach(accessories) { acc in
                accessoryView(acc)
            }
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func accessoryView(_ accessory: Accessory) -> some View {
        switch accessory {
        case .strawHat: strawHat
        case .sunglasses: sunglasses
        case .scarf: scarf
        case .bow: bow
        case .crown: crown
        case .halo: halo
        }
    }

    private var strawHat: some View {
        ZStack {
            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xF2D79A), Color(hex: 0xC9A45E)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size * 0.52, height: size * 0.13)
                .shadow(color: .black.opacity(0.35), radius: size * 0.02, y: size * 0.012)

            HatDome()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xF7E3B4), Color(hex: 0xD9B571)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size * 0.30, height: size * 0.18)
                .offset(y: -size * 0.10)

            Capsule()
                .fill(Color(hex: 0xB4543A))
                .frame(width: size * 0.295, height: size * 0.032)
                .offset(y: -size * 0.045)
        }
        .offset(y: -size * 0.335)
    }

    private var sunglasses: some View {
        HStack(spacing: size * 0.028) {
            glassLens
            glassLens
        }
        .overlay(
            Capsule()
                .fill(Color(hex: 0x2A2A36))
                .frame(width: size * 0.05, height: size * 0.014)
        )
        .offset(y: -size * 0.005)
    }

    private var glassLens: some View {
        RoundedRectangle(cornerRadius: size * 0.032, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [Color(hex: 0x1A1A22), Color(hex: 0x3A3A48)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: size * 0.175, height: size * 0.105)
            .overlay(
                Rectangle()
                    .fill(Color.white.opacity(0.22))
                    .frame(width: size * 0.05, height: size * 0.075)
                    .rotationEffect(.degrees(24))
                    .offset(x: -size * 0.03)
                    .clipped()
            )
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.032, style: .continuous)
                    .stroke(Color.white.opacity(0.16), lineWidth: 0.7)
            )
    }

    private var scarf: some View {
        ZStack {
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xE2574C), Color(hex: 0xA8312C)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size * 0.46, height: size * 0.085)
                .shadow(color: .black.opacity(0.3), radius: size * 0.02, y: size * 0.01)

            ScarfTail()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xD14B41), Color(hex: 0x9A2C27)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size * 0.11, height: size * 0.20)
                .offset(x: size * 0.13, y: size * 0.13)
        }
        .offset(y: size * 0.20)
    }

    private var bow: some View {
        ZStack {
            BowLobe()
                .fill(Color(hex: 0xE8557F))
                .frame(width: size * 0.13, height: size * 0.10)
                .rotationEffect(.degrees(180))
                .offset(x: -size * 0.065)

            BowLobe()
                .fill(Color(hex: 0xE8557F))
                .frame(width: size * 0.13, height: size * 0.10)
                .offset(x: size * 0.065)

            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xFF7C9C), Color(hex: 0xC93A63)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size * 0.055, height: size * 0.055)
        }
        .offset(x: size * 0.14, y: -size * 0.30)
    }

    private var crown: some View {
        CrownShape()
            .fill(
                LinearGradient(
                    colors: [Pal.gold, Color(hex: 0xD99A2B)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: size * 0.30, height: size * 0.17)
            .overlay(gems)
            .shadow(color: Pal.gold.opacity(0.6), radius: size * 0.05)
            .offset(y: -size * 0.415)
    }

    private var gems: some View {
        HStack(spacing: size * 0.055) {
            Circle().fill(Color(hex: 0xE2574C)).frame(width: size * 0.026)
            Circle().fill(Color(hex: 0x5CA8E0)).frame(width: size * 0.030)
            Circle().fill(Color(hex: 0xE2574C)).frame(width: size * 0.026)
        }
        .offset(y: size * 0.035)
    }

    private var halo: some View {
        Ellipse()
            .stroke(
                LinearGradient(
                    colors: [Pal.gold.opacity(0.35), Color(hex: 0xFFF0B8), Pal.gold.opacity(0.35)],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                lineWidth: max(1.4, size * 0.020)
            )
            .frame(width: size * 0.34, height: size * 0.085)
            .shadow(color: Pal.gold.opacity(0.85), radius: size * 0.05)
            .offset(y: -size * 0.44)
    }
}

// MARK: - 零件

struct HatDome: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        p.move(to: CGPoint(x: 0, y: h))
        p.addLine(to: CGPoint(x: w * 0.10, y: h * 0.28))
        p.addQuadCurve(
            to: CGPoint(x: w * 0.90, y: h * 0.28),
            control: CGPoint(x: w * 0.5, y: -h * 0.42)
        )
        p.addLine(to: CGPoint(x: w, y: h))
        p.closeSubpath()
        return p
    }
}

struct ScarfTail: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        p.move(to: CGPoint(x: 0, y: 0))
        p.addLine(to: CGPoint(x: w, y: 0))
        p.addLine(to: CGPoint(x: w, y: h * 0.86))
        p.addLine(to: CGPoint(x: w * 0.74, y: h))
        p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.86))
        p.addLine(to: CGPoint(x: w * 0.26, y: h))
        p.addLine(to: CGPoint(x: 0, y: h * 0.86))
        p.closeSubpath()
        return p
    }
}

struct BowLobe: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        p.move(to: CGPoint(x: 0, y: h * 0.5))
        p.addQuadCurve(
            to: CGPoint(x: w, y: h * 0.5),
            control: CGPoint(x: w * 0.5, y: -h * 0.25)
        )
        p.addQuadCurve(
            to: CGPoint(x: 0, y: h * 0.5),
            control: CGPoint(x: w * 0.5, y: h * 1.25)
        )
        p.closeSubpath()
        return p
    }
}
