import SwiftUI

struct HomeView: View {
    @ObservedObject var store: PetStore
    @State private var showSettings = false
    @State private var hearts: [HeartParticle] = []
    @State private var showFood = false
    @State private var bump = false
    @State private var halo = false
    @State private var gaze: CGPoint = .zero
    @State private var ripples: [TapRipple] = []
    @StateObject private var motion = MotionParallax()

    private var pet: PetState { store.pet }
    private var expression: PetExpression { pet.expression(now: store.now) }

    var body: some View {
        ZStack {
            StageBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    header
                        .padding(.top, 8)

                    stage
                        .padding(.top, 6)

                    VStack(spacing: 14) {
                        StatBar(
                            symbol: "fork.knife",
                            label: "饱食",
                            value: pet.hunger,
                            color: Pal.bar(pet.hunger)
                        )
                        StatBar(
                            symbol: "heart.fill",
                            label: "心情",
                            value: pet.mood,
                            color: Pal.bar(pet.mood)
                        )
                        StatBar(
                            symbol: "sparkles",
                            label: "亲密",
                            value: pet.bond,
                            color: Pal.ember
                        )
                    }
                    .padding(.top, 4)

                    levelRow
                        .padding(.top, 18)

                    actionRow
                        .padding(.top, 20)

                    liveCard
                        .padding(.top, 18)

                    footnote
                        .padding(.top, 18)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 46)
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(store: store)
        }
        .overlay(alignment: .top) {
            VStack(spacing: 8) {
                if let ev = store.evolutionNotice {
                    HStack(spacing: 7) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 13, weight: .bold))
                        Text(ev)
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundColor(Color(hex: 0x0B0B0F))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Pal.gold, Pal.ember],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    )
                    .shadow(color: Pal.ember.opacity(0.5), radius: 14, y: 4)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                if let t = store.toast {
                    Text(t)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(
                            Capsule()
                                .fill(Color.black.opacity(0.55))
                                .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 0.8))
                        )
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .padding(.top, 6)
        }
        .onChange(of: store.toast) { value in
            guard value != nil else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                withAnimation(.easeOut(duration: 0.25)) {
                    store.toast = nil
                }
            }
        }
        .onChange(of: store.evolutionNotice) { value in
            guard value != nil else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                withAnimation(.easeOut(duration: 0.3)) {
                    store.evolutionNotice = nil
                }
            }
        }
        .onAppear {
            store.tick()
            motion.start()
            withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) {
                halo = true
            }
        }
        .onDisappear {
            motion.stop()
        }
    }

    // MARK: - 顶部

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(pet.name)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    LevelBadge(level: pet.level, name: pet.levelName)
                }

                Text("\(pet.species.displayName) · \(pet.stageName) · 陪伴第 \(pet.days) 天")
                    .font(.system(size: 12.5))
                    .foregroundColor(.white.opacity(0.42))
            }

            Spacer()

            Button {
                showSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white.opacity(0.7))
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(Color.white.opacity(0.06)))
                    .overlay(Circle().stroke(Color.white.opacity(0.08), lineWidth: 0.8))
            }
        }
    }

    private var todayFed: Int {
        let cal = Calendar.current
        guard cal.isDateInToday(pet.lastFedAt) else { return 0 }
        return 1
    }

    // MARK: - 舞台

    private var stage: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // 远处漂浮的尘埃（视差最弱，反向）
                AmbientDust(color: Color(hex: 0xC9CEE0))
                    .frame(width: w, height: h)
                    .offset(x: -motion.offset.width * 0.25, y: -motion.offset.height * 0.25)

                // 呼吸光晕
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [pet.species.accent.opacity(0.16), pet.species.accent.opacity(0.0)],
                            center: .center,
                            startRadius: 10,
                            endRadius: 150
                        )
                    )
                    .frame(width: 300, height: 300)
                    .scaleEffect(halo ? 1.12 : 0.90)
                    .offset(x: -motion.offset.width * 0.5, y: -12 - motion.offset.height * 0.5)

                // 煤灰粒子（在宠物后面）
                AshParticles(
                    size: 300,
                    color: pet.species.accent,
                    count: expression == .excited || expression == .loved ? 30 : 18,
                    intensity: expression == .excited ? 1.4 : 1.0
                )
                .offset(x: motion.offset.width * 0.7, y: -10 + motion.offset.height * 0.7)

                // 本体
                PetFigure(
                    species: pet.species,
                    expression: expression,
                    stage: pet.stage,
                    size: 216,
                    animated: true,
                    glow: pet.stage >= 1,
                    gaze: gaze
                )
                .scaleEffect(bump ? 1.05 : 1.0)
                .animation(.spring(response: 0.32, dampingFraction: 0.45), value: bump)
                .rotation3DEffect(
                    .degrees(motion.roll * 22),
                    axis: (x: 0, y: 1, z: 0),
                    perspective: 0.45
                )
                .offset(x: motion.offset.width, y: motion.offset.height)
                .contentShape(Rectangle())
                .onTapGesture { patHead() }

                // 点击波纹
                ForEach(ripples) { r in
                    RippleView(color: pet.species.accent, maxScale: 2.2)
                        .frame(width: 180, height: 180)
                        .offset(y: -6)
                }

                // 爱心
                ForEach(hearts) { hp in
                    HeartParticleView(p: hp)
                        .offset(y: -110 + motion.offset.height * 1.3)
                }

                if showFood {
                    FoodDropView()
                        .offset(y: -30 + motion.offset.height * 1.2)
                }

                VStack {
                    Spacer()
                    wordBubble
                        .padding(.bottom, 6)
                }
            }
            .frame(width: w, height: h)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        let nx = (v.location.x - w / 2) / (w / 2)
                        let ny = (v.location.y - h / 2) / (h / 2)
                        gaze = CGPoint(
                            x: max(-1, min(1, nx)),
                            y: max(-1, min(1, ny))
                        )
                    }
                    .onEnded { _ in
                        withAnimation(.easeOut(duration: 0.7)) {
                            gaze = .zero
                        }
                    }
            )
        }
        .frame(height: 356)
    }

    private var wordBubble: some View {
        Text(pet.word(now: store.now))
            .font(.system(size: 13.5, weight: .medium))
            .foregroundColor(.white.opacity(0.72))
            .padding(.horizontal, 15)
            .padding(.vertical, 7)
            .background(
                Capsule()
                    .fill(Color.white.opacity(0.05))
                    .overlay(Capsule().stroke(Color.white.opacity(0.09), lineWidth: 0.7))
            )
            .id(pet.word(now: store.now))
            .transition(.opacity)
    }

    // MARK: - 等级

    private var levelRow: some View {
        let progress = PetAttributes.progressToNextLevel(
            fed: pet.totalFed,
            pets: pet.totalPets,
            days: pet.days
        )
        return VStack(spacing: 7) {
            HStack {
                Text(pet.levelsToNextStage > 0
                     ? "距「\(pet.species.stageNames[min(2, pet.stage + 1)])」还差 \(pet.levelsToNextStage) 级"
                     : "已经是最终形态")
                    .font(.system(size: 11.5))
                    .foregroundColor(.white.opacity(0.35))
                Spacer()
                Text("Lv.\(pet.level) → Lv.\(min(pet.level + 1, 30))")
                    .font(.system(size: 11.5, weight: .medium, design: .rounded))
                    .foregroundColor(Pal.ember.opacity(0.85))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.055))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Pal.ember.opacity(0.7), Pal.gold],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(4, geo.size.width * progress))
                        .shadow(color: Pal.ember.opacity(0.45), radius: 5)
                }
            }
            .frame(height: 5)
            .animation(.easeOut(duration: 0.4), value: progress)
        }
    }

    // MARK: - 动作

    private var actionRow: some View {
        HStack(spacing: 12) {
            Button {
                feed()
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "fork.knife")
                        .font(.system(size: 14, weight: .bold))
                    Text("喂食")
                        .font(.system(size: 15, weight: .semibold))
                }
                .foregroundColor(Color(hex: 0x241203))
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Pal.gold, Pal.ember],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .shadow(color: Pal.ember.opacity(0.32), radius: 12, y: 5)
                )
            }
            .buttonStyle(PressStyle())

            Button {
                patHead()
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "hand.tap.fill")
                        .font(.system(size: 14, weight: .bold))
                    Text("摸摸")
                        .font(.system(size: 15, weight: .semibold))
                }
                .foregroundColor(Pal.mint)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .fill(Pal.mint.opacity(0.10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .stroke(Pal.mint.opacity(0.30), lineWidth: 1)
                        )
                )
            }
            .buttonStyle(PressStyle())
        }
    }

    // MARK: - 灵动岛开关

    private var liveCard: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Color.black)
                    .frame(width: 46, height: 20)
                HStack(spacing: 9) {
                    PetFigure(species: pet.species, expression: store.liveRunning ? .happy : .sleepy,
                              stage: pet.stage, size: 15)
                    PetFigure(species: pet.species, expression: store.liveRunning ? .happy : .sleepy,
                              stage: pet.stage, size: 15)
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(Color.white.opacity(0.10), lineWidth: 0.7)
            )

            VStack(alignment: .leading, spacing: 3) {
                Text(store.liveRunning ? "煤球在岛上待着" : "煤球待在窝里")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.88))
                Text(store.liveRunning ? "长按灵动岛可以把它展开" : "打开开关，让它爬到岛上")
                    .font(.system(size: 11.5))
                    .foregroundColor(.white.opacity(0.38))
            }

            Spacer(minLength: 8)

            Toggle("", isOn: Binding(
                get: { store.liveRunning },
                set: { on in
                    if on { store.startLive() } else { store.stopLive() }
                }
            ))
            .labelsHidden()
            .tint(Pal.mint)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.035))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.white.opacity(0.07), lineWidth: 0.8)
                )
        )
    }

    // MARK: - 底部小字

    private var footnote: some View {
        HStack(spacing: 18) {
            statPill(icon: "fork.knife", text: "喂了 \(pet.totalFed) 次")
            statPill(icon: "hand.tap", text: "摸了 \(pet.totalPets) 次")
            statPill(icon: "calendar", text: "\(pet.days) 天")
        }
        .frame(maxWidth: .infinity)
    }

    private func statPill(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 9.5))
            Text(text)
                .font(.system(size: 11))
        }
        .foregroundColor(.white.opacity(0.3))
    }

    // MARK: - 动作实现

    private func patHead() {
        let before = store.pet.totalPets
        store.headpat()
        guard store.pet.totalPets != before else { return }

        bump = true
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
            bump = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                bump = false
            }
        }

        let rp = TapRipple()
        ripples.append(rp)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            ripples.removeAll { $0.id == rp.id }
        }

        let base = CGFloat.random(in: -46...46)
        for i in 0..<7 {
            let p = HeartParticle(
                dx: base + CGFloat.random(in: -26...26),
                dy: CGFloat.random(in: -96 ... -52),
                scale: CGFloat.random(in: 0.55...1.15),
                delay: Double(i) * 0.045
            )
            hearts.append(p)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                hearts.removeAll { $0.id == p.id }
            }
        }
    }

    private func feed() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            showFood = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            store.feed()
            withAnimation(.easeOut(duration: 0.2)) {
                showFood = false
            }
        }
    }
}

// MARK: - 背景

struct StageBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x16161C), Pal.bgDeep],
                startPoint: .top,
                endPoint: .bottom
            )

            RadialGradient(
                colors: [Pal.ember.opacity(0.075), Color.clear],
                center: UnitPoint(x: 0.5, y: 0.16),
                startRadius: 4,
                endRadius: 360
            )

            StarField()
                .opacity(0.9)
        }
        .ignoresSafeArea()
    }
}

struct StarField: View {
    var body: some View {
        Canvas { context, size in
            var seed: UInt64 = 0x9E3779B97F4A7C15
            func rnd() -> Double {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return Double((seed >> 33) & 0xFFFFFF) / Double(0xFFFFFF)
            }
            for _ in 0..<64 {
                let x = rnd() * size.width
                let y = rnd() * size.height * 0.80
                let r = rnd() * 1.5 + 0.4
                let a = rnd() * 0.30 + 0.04
                context.fill(
                    Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)),
                    with: .color(.white.opacity(a))
                )
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - 组件

struct LevelBadge: View {
    var level: Int
    var name: String

    var body: some View {
        HStack(spacing: 4) {
            Text("Lv.\(level)")
                .font(.system(size: 10.5, weight: .bold, design: .rounded))
            Text(name)
                .font(.system(size: 10.5, weight: .medium))
        }
        .foregroundColor(Pal.ember)
        .padding(.horizontal, 8)
        .padding(.vertical, 3.5)
        .background(
            Capsule()
                .fill(Pal.ember.opacity(0.13))
                .overlay(Capsule().stroke(Pal.ember.opacity(0.28), lineWidth: 0.7))
        )
    }
}

struct StatBar: View {
    var symbol: String
    var label: String
    var value: Double
    var color: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundColor(color.opacity(0.85))
                .frame(width: 16)

            Text(label)
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.5))
                .frame(width: 30, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.065))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [color.opacity(0.75), color],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(7, geo.size.width * max(0, min(1, value / 100))))
                        .shadow(color: color.opacity(0.45), radius: 4)
                }
            }
            .frame(height: 7)
            .animation(.easeOut(duration: 0.45), value: value)

            Text("\(Int(value))")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.35))
                .frame(width: 22, alignment: .trailing)
        }
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.965 : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - 特效

struct TapRipple: Identifiable {
    let id = UUID()
}

struct HeartParticle: Identifiable {
    let id = UUID()
    var dx: CGFloat
    var dy: CGFloat
    var scale: CGFloat
    var delay: Double
}

struct HeartParticleView: View {
    var p: HeartParticle
    @State private var fly = false

    var body: some View {
        HeartShape()
            .fill(Pal.blush)
            .frame(width: 15 * p.scale, height: 15 * p.scale)
            .shadow(color: Pal.blush.opacity(0.6), radius: 4)
            .offset(x: fly ? p.dx : 0, y: fly ? p.dy : 0)
            .opacity(fly ? 0 : 1)
            .scaleEffect(fly ? 1.35 : 0.5)
            .onAppear {
                withAnimation(.easeOut(duration: 1.05).delay(p.delay)) {
                    fly = true
                }
            }
    }
}

struct FoodDropView: View {
    @State private var drop = false

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Pal.gold, Pal.ember],
                        center: UnitPoint(x: 0.35, y: 0.3),
                        startRadius: 1,
                        endRadius: 12
                    )
                )
                .frame(width: 19, height: 19)
                .shadow(color: Pal.ember.opacity(0.7), radius: 7)
            Circle()
                .fill(Color.white.opacity(0.55))
                .frame(width: 4.5, height: 4.5)
                .offset(x: -4, y: -4)
        }
        .offset(y: drop ? 34 : -150)
        .opacity(drop ? 0 : 1)
        .onAppear {
            withAnimation(.easeIn(duration: 0.5)) {
                drop = true
            }
        }
    }
}
