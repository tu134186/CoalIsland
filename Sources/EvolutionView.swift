import SwiftUI

/// 数码宝贝式进化仪式：黑屏 → 光环旋转 → 闪光 → 新形态登场
struct EvolutionCeremonyView: View {
    var event: EvolutionEvent
    var petName: String
    var species: PetSpecies
    var onDone: () -> Void

    @State private var phase = 0   // 0 进化中 · 1 新形态
    @State private var spin = false
    @State private var glow = false
    @State private var flash = false

    private var bannerText: String {
        switch event.toStage {
        case 1: return "进 化 !"
        case 2: return "超 进 化 !"
        case 3: return "究 极 进 化 !"
        default: return "超 究 极 进 化 !"
        }
    }

    var body: some View {
        ZStack {
            backdrop
            if phase == 0 {
                evolving
            } else {
                arrived
            }
            if flash {
                Color.white.ignoresSafeArea().transition(.opacity)
            }
        }
        .onAppear(perform: start)
    }

    private var backdrop: some View {
        ZStack {
            Color.black.opacity(0.94).ignoresSafeArea()
            RadialGradient(
                colors: [Pal.gold.opacity(glow ? 0.55 : 0.16), Color.clear],
                center: .center,
                startRadius: 6,
                endRadius: 260
            )
            .frame(width: 520, height: 520)
            .scaleEffect(glow ? 1.12 : 0.86)
            rings
        }
        .allowsHitTesting(false)
    }

    private var rings: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                ring(index: i)
            }
        }
    }

    private func ring(index i: Int) -> some View {
        let w: CGFloat = 220 + CGFloat(i) * 44
        return Ellipse()
            .strokeBorder(
                AngularGradient(
                    colors: [Pal.gold.opacity(0.0), Pal.gold, Pal.ember, Pal.gold.opacity(0.0)],
                    center: .center
                ),
                lineWidth: i == 0 ? 2.4 : 1.3
            )
            .frame(width: w, height: w * 0.80)
            .rotationEffect(.degrees(spin ? 360 : 0))
            .rotation3DEffect(.degrees(60), axis: (x: 1, y: 0, z: 0))
            .opacity(phase == 0 ? 0.95 : 0.55)
    }

    // MARK: - 进化中

    private var evolving: some View {
        VStack(spacing: 14) {
            Text("进 化 中…")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(Pal.gold.opacity(0.9))
            Text(event.fromName)
                .font(.system(size: 26, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.6))
            Image(systemName: "arrow.down")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(Pal.gold.opacity(0.85))
            PetFigure(species: species, expression: .excited, stage: event.fromStage, size: 120, animated: true, glow: true)
                .frame(height: 140)
                .opacity(0.85)
        }
    }

    // MARK: - 新形态

    private var arrived: some View {
        VStack(spacing: 10) {
            Text(bannerText)
                .font(.system(size: 15, weight: .heavy))
                .foregroundColor(Pal.gold)
                .tracking(2)

            PetFigure(species: species, expression: .excited, stage: event.toStage, size: 170, animated: true, glow: true)
                .frame(height: 190)

            Text("\(petStageTitle(event.toStage)) · \(event.toName)")
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                .shadow(color: Pal.gold.opacity(0.75), radius: 10)
                .padding(.top, 2)

            Text("\(petName) 进化成了 \(event.toName)！")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white.opacity(0.6))

            Button(action: onDone) {
                Text("太帅了！")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(Color(hex: 0x1A1205))
                    .padding(.horizontal, 36)
                    .padding(.vertical, 12)
                    .background(
                        Capsule().fill(
                            LinearGradient(colors: [Pal.gold, Pal.ember], startPoint: .leading, endPoint: .trailing)
                        )
                    )
                    .shadow(color: Pal.ember.opacity(0.5), radius: 12, y: 4)
            }
            .padding(.top, 8)
        }
        .padding(.horizontal, 28)
        .transition(.scale(scale: 0.86).combined(with: .opacity))
    }

    // MARK: - 动画流程

    private func start() {
        Haptics.success()
        withAnimation(.linear(duration: 2.0).repeatForever(autoreverses: false)) { spin = true }
        withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { glow = true }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.35) {
            withAnimation(.easeIn(duration: 0.28)) { flash = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.78) {
            withAnimation(.easeOut(duration: 0.35)) { flash = false }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.62)) { phase = 1 }
            Haptics.success()
        }
    }
}
