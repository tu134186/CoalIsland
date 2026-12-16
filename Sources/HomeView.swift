import Combine
import SwiftUI

struct HomeView: View {
    @ObservedObject var store: PetStore
    @State private var hearts: [HeartParticle] = []
    @State private var ripples: [TapRipple] = []
    @State private var showFood = false
    @State private var showBubbles = false
    @State private var showZzz = false
    @State private var bump = false
    @State private var halo = false
    @State private var gaze: CGPoint = .zero
    @StateObject private var motion = MotionParallax()
    @State private var idleLook: CGPoint = .zero
    @State private var idleHop = false
    @State private var idleTilt: Double = 0
    @State private var idleHappy = false
    @State private var dragging = false
    @State private var spinPet = false
    private let idleTimer = Timer.publish(every: 3.4, on: .main, in: .common).autoconnect()

    private var pet: PetState { store.pet }
    private var expression: PetExpression { pet.expression(now: store.now) }

    var body: some View {
        ZStack {
            StageBackground()
            content
        }
        .overlay(alignment: .top) { topNotices }
        .overlay {
            if let ev = store.evolutionEvent {
                EvolutionCeremonyView(event: ev, petName: pet.name, species: pet.species) {
                    withAnimation(.easeOut(duration: 0.3)) { store.evolutionEvent = nil }
                }
                .transition(.opacity)
            }
        }
        .onChange(of: store.toast) { v in
            guard v != nil else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                withAnimation(.easeOut(duration: 0.25)) { store.toast = nil }
            }
        }
        .onChange(of: store.evolutionNotice) { v in
            guard v != nil else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                withAnimation(.easeOut(duration: 0.3)) { store.evolutionNotice = nil }
            }
        }
        .onChange(of: store.achievementPopup) { v in
            guard v != nil else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) {
                withAnimation(.easeOut(duration: 0.3)) { store.achievementPopup = nil }
            }
        }
        .onAppear {
            store.tick()
            motion.start()
            withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) {
                halo = true
            }
        }
        .onDisappear { motion.stop() }
        .onReceive(idleTimer) { _ in playIdle() }
    }

    // MARK: - 待机小动作

    private func playIdle() {
        guard !dragging, !bump, store.evolutionEvent == nil else { return }
        let pick = Int.random(in: 0..<4)
        if pick == 0 {
            let dir: CGFloat = Bool.random() ? 1 : -1
            withAnimation(.easeInOut(duration: 0.45)) {
                idleLook = CGPoint(x: dir * 0.85, y: CGFloat.random(in: -0.3...0.15))
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                withAnimation(.easeInOut(duration: 0.5)) { idleLook = .zero }
            }
        } else if pick == 1 {
            withAnimation(.spring(response: 0.22, dampingFraction: 0.55)) { idleHop = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.26) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { idleHop = false }
            }
        } else if pick == 2 {
            let a: Double = Bool.random() ? 7 : -7
            withAnimation(.easeInOut(duration: 0.35)) { idleTilt = a }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.72) {
                withAnimation(.easeInOut(duration: 0.4)) { idleTilt = 0 }
            }
        } else {
            guard expression == .normal || expression == .happy else { return }
            withAnimation(.easeInOut(duration: 0.2)) { idleHappy = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                withAnimation(.easeInOut(duration: 0.25)) { idleHappy = false }
            }
        }
    }

    private func spinOnce() {
        guard !spinPet else { return }
        withAnimation(.easeInOut(duration: 0.6)) { spinPet = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.62) { spinPet = false }
        Haptics.tap(strong: false)
        spawnHearts(count: 3)
    }

    // MARK: - 主内容

    private var content: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                header.padding(.top, 6)
                stage
                statsBlock.padding(.top, 2)
                actionRow.padding(.top, 16)
                questPeek.padding(.top, 16)
                liveCard.padding(.top, 12)
                footerStats.padding(.top, 14)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 96)
        }
    }

    // MARK: - 顶部

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(pet.name)
                        .font(.system(size: 25, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    LevelBadge(level: pet.level, name: pet.stageName)
                }
                Text("\(pet.species.displayName) · \(pet.stageTitle) · \(pet.bondTitle) · 陪伴第 \(pet.days) 天")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.40))
            }

            Spacer()

            CoinPill(coins: pet.coins)
        }
    }

    // MARK: - 舞台

    private var stage: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                AmbientDust(color: Color(hex: 0xC9CEE0))
                    .frame(width: w, height: h)
                    .offset(x: -motion.offset.width * 0.25, y: -motion.offset.height * 0.25)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [pet.species.accent.opacity(0.16), pet.species.accent.opacity(0.0)],
                            center: .center,
                            startRadius: 10,
                            endRadius: 150
                        )
                    )
                    .frame(width: 290, height: 290)
                    .scaleEffect(halo ? 1.12 : 0.90)
                    .offset(x: -motion.offset.width * 0.5, y: -12 - motion.offset.height * 0.5)

                AshParticles(
                    size: 280,
                    color: pet.species.accent,
                    count: expression == .excited || expression == .loved ? 30 : 16,
                    intensity: expression == .excited ? 1.4 : 1.0
                )
                .offset(x: motion.offset.width * 0.7, y: -10 + motion.offset.height * 0.7)

                petFigure

                ForEach(ripples) { _ in
                    RippleView(color: pet.species.accent, maxScale: 2.2)
                        .frame(width: 170, height: 170)
                }

                ForEach(hearts) { hp in
                    HeartParticleView(p: hp)
                        .offset(y: -100 + motion.offset.height * 1.3)
                }

                if showFood {
                    FoodDropView().offset(y: -26 + motion.offset.height * 1.2)
                }

                if showBubbles {
                    BubblesView().offset(y: -20)
                }

                if showZzz {
                    FloatingZzz().offset(x: 70, y: -60)
                }

                VStack {
                    Spacer()
                    wordBubble.padding(.bottom, 2)
                }
            }
            .frame(width: w, height: h)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        dragging = true
                        let nx = (v.location.x - w / 2) / (w / 2)
                        let ny = (v.location.y - h / 2) / (h / 2)
                        gaze = CGPoint(x: max(-1, min(1, nx)), y: max(-1, min(1, ny)))
                    }
                    .onEnded { _ in
                        dragging = false
                        withAnimation(.easeOut(duration: 0.7)) { gaze = .zero }
                    }
            )
        }
        .frame(height: 310)
    }

    private var petFigure: some View {
        let shownExpr: PetExpression = idleHappy ? .happy : expression
        return ZStack {
            PetFigure(
                species: pet.species,
                expression: shownExpr,
                stage: pet.stage,
                size: 200,
                animated: true,
                glow: pet.stage >= 1,
                gaze: dragging ? gaze : idleLook
            )
            AccessoryOverlay(accessories: pet.equippedList, size: 200, animated: true)
        }
        .scaleEffect(bump ? 1.05 : 1.0)
        .animation(.spring(response: 0.32, dampingFraction: 0.45), value: bump)
        .rotationEffect(.degrees(idleTilt + (spinPet ? 360 : 0)))
        .rotation3DEffect(
            .degrees(motion.roll * 22),
            axis: (x: 0, y: 1, z: 0),
            perspective: 0.45
        )
        .offset(x: motion.offset.width + idleLook.x * 5, y: motion.offset.height - (idleHop ? 12 : 0))
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { spinOnce() }
        .onTapGesture { patHead() }
    }

    private var wordBubble: some View {
        Text(pet.word(now: store.now))
            .font(.system(size: 13, weight: .medium))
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

    // MARK: - 五条状态

    private var statsBlock: some View {
        VStack(spacing: 9) {
            StatBar(symbol: "fork.knife", label: "饱食", value: pet.hunger, color: Pal.bar(pet.hunger))
            StatBar(symbol: "heart.fill", label: "心情", value: pet.mood, color: Pal.bar(pet.mood))
            StatBar(symbol: "drop.fill", label: "清洁", value: pet.cleanliness, color: Pal.bar(pet.cleanliness))
            StatBar(symbol: "bolt.fill", label: "精力", value: pet.energy, color: Pal.bar(pet.energy))
            StatBar(symbol: "sparkles", label: "亲密", value: pet.bond, color: Pal.ember)
        }
    }

    // MARK: - 九个动作

    private var actionRow: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 10) {
            ActionButton(icon: "fork.knife", label: "喂食", tint: Pal.gold) { feed() }
            ActionButton(icon: "hand.tap.fill", label: "摸摸", tint: Pal.mint) { patHead() }
            ActionButton(icon: "tennisball.fill", label: "逗它", tint: Color(hex: 0x8FB8FF)) { play() }
            ActionButton(icon: "bolt.fill", label: "训练", tint: Color(hex: 0xFF7A6B)) { train() }
            ActionButton(icon: "bubble.left.fill", label: "聊天", tint: Color(hex: 0x7FE0C2)) { chat() }
            ActionButton(icon: "music.note", label: "跳舞", tint: Color(hex: 0xD68CFF)) { dance() }
            ActionButton(icon: "book.fill", label: "看书", tint: Color(hex: 0x9FD0FF)) { read() }
            ActionButton(icon: "drop.fill", label: "洗澡", tint: Color(hex: 0x7FD8F0)) { bath() }
            ActionButton(icon: "moon.zzz.fill", label: "哄睡", tint: Color(hex: 0xB49CFF)) { sleep() }
        }
    }

    // MARK: - 任务预览

    private var questPeek: some View {
        let pending = DailyQuest.all.filter { !store.questClaimed($0) }.first
        return Group {
            if let q = pending {
                HStack(spacing: 11) {
                    Image(systemName: q.icon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Pal.gold)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Pal.gold.opacity(0.13)))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(q.title)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white.opacity(0.85))
                        Text("今日任务 \(store.questCount(q))/\(q.target) · 奖励 \(q.reward) 金币")
                            .font(.system(size: 10.5))
                            .foregroundColor(.white.opacity(0.38))
                    }

                    Spacer(minLength: 6)

                    if store.questDone(q) {
                        Button {
                            store.claimQuest(q)
                        } label: {
                            Text("领取")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(Color(hex: 0x1A1205))
                                .padding(.horizontal, 13)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(Pal.gold))
                        }
                    } else {
                        Text("\(store.questCount(q))/\(q.target)")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.35))
                    }
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(Color.white.opacity(0.035))
                        .overlay(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .stroke(Color.white.opacity(0.07), lineWidth: 0.8)
                        )
                )
            }
        }
    }

    // MARK: - 灵动岛开关

    private var liveCard: some View {
        HStack(spacing: 13) {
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
                Text(store.liveRunning ? "在岛上待着" : "待在窝里")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(.white.opacity(0.88))
                Text(store.liveRunning ? "长按灵动岛展开" : "打开开关，让它上岛")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.38))
            }

            Spacer(minLength: 6)

            Toggle("", isOn: Binding(
                get: { store.liveRunning },
                set: { on in
                    if on { store.startLive() } else { store.stopLive() }
                }
            ))
            .labelsHidden()
            .tint(Pal.mint)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(Color.white.opacity(0.03))
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .stroke(Color.white.opacity(0.06), lineWidth: 0.8)
                )
        )
    }

    // MARK: - 底部统计

    private var footerStats: some View {
        HStack(spacing: 16) {
            footerItem("fork.knife", "\(pet.totalFed)")
            footerItem("hand.tap", "\(pet.totalPets)")
            footerItem("tennisball", "\(pet.totalPlayed)")
            footerItem("drop", "\(pet.totalBaths)")
            footerItem("moon.zzz", "\(pet.totalSleeps)")
        }
        .frame(maxWidth: .infinity)
    }

    private func footerItem(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon).font(.system(size: 9))
            Text(text).font(.system(size: 10.5, weight: .medium, design: .rounded))
        }
        .foregroundColor(.white.opacity(0.28))
    }

    // MARK: - 顶部提示

    private var topNotices: some View {
        VStack(spacing: 8) {
            if let ev = store.evolutionNotice {
                noticeChip(ev, icon: "sparkles", gold: true)
            }
            if let ac = store.achievementPopup {
                noticeChip(ac, icon: "trophy.fill", gold: false)
            }
            if let t = store.toast {
                Text(t)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(Color.black.opacity(0.6))
                            .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 0.8))
                    )
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(.top, 4)
    }

    private func noticeChip(_ text: String, icon: String, gold: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 12, weight: .bold))
            Text(text).font(.system(size: 13, weight: .bold))
        }
        .foregroundColor(gold ? Color(hex: 0x1A1205) : .white)
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .background(
            Capsule().fill(
                gold
                ? LinearGradient(colors: [Pal.gold, Pal.ember], startPoint: .leading, endPoint: .trailing)
                : LinearGradient(colors: [Color(hex: 0x6B4BD1), Color(hex: 0x3E2A8F)],
                                 startPoint: .leading, endPoint: .trailing)
            )
        )
        .shadow(color: (gold ? Pal.ember : Color(hex: 0x6B4BD1)).opacity(0.5), radius: 12, y: 3)
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    // MARK: - 动作实现

    private func patHead() {
        let before = store.pet.totalPets
        store.headpat()
        guard store.pet.totalPets != before else { return }

        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { bump = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { bump = false }
        }

        let rp = TapRipple()
        ripples.append(rp)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            ripples.removeAll { $0.id == rp.id }
        }

        spawnHearts(count: 7)
    }

    private func spawnHearts(count: Int) {
        let base = CGFloat.random(in: -46...46)
        for i in 0..<count {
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

    private func bumpOnce() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { bump = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { bump = false }
        }
    }

    private func train() {
        let before = store.pet.totalTrains
        store.train()
        guard store.pet.totalTrains != before else { return }
        bumpOnce()
        spawnHearts(count: 4)
    }

    private func chat() {
        let before = store.pet.totalChats
        store.chat()
        guard store.pet.totalChats != before else { return }
        bumpOnce()
    }

    private func dance() {
        let before = store.pet.totalDances
        store.dance()
        guard store.pet.totalDances != before else { return }
        bumpOnce()
        spawnHearts(count: 6)
    }

    private func read() {
        let before = store.pet.totalReads
        store.read()
        guard store.pet.totalReads != before else { return }
        bumpOnce()
    }

    private func feed() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { showFood = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            store.feed()
            withAnimation(.easeOut(duration: 0.2)) { showFood = false }
        }
    }

    private func play() {
        store.play()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { bump = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) { bump = false }
        }
    }

    private func bath() {
        store.bath()
        showBubbles = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { showBubbles = false }
    }

    private func sleep() {
        store.sleep()
        showZzz = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { showZzz = false }
    }
}

// MARK: - 通用组件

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

struct CoinPill: View {
    var coins: Int

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "circle.fill")
                .font(.system(size: 9))
                .foregroundColor(Pal.gold)
            Text("\(coins)")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(Pal.gold)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(Pal.gold.opacity(0.12))
                .overlay(Capsule().stroke(Pal.gold.opacity(0.25), lineWidth: 0.7))
        )
    }
}

struct StatBar: View {
    var symbol: String
    var label: String
    var value: Double
    var color: Color

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: symbol)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundColor(color.opacity(0.85))
                .frame(width: 15)

            Text(label)
                .font(.system(size: 11.5))
                .foregroundColor(.white.opacity(0.48))
                .frame(width: 28, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.065))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [color.opacity(0.72), color],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(7, geo.size.width * max(0, min(1, value / 100))))
                        .shadow(color: color.opacity(0.42), radius: 3)
                }
            }
            .frame(height: 6)
            .animation(.easeOut(duration: 0.45), value: value)

            Text("\(Int(value))")
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.32))
                .frame(width: 20, alignment: .trailing)
        }
    }
}

struct ActionButton: View {
    var icon: String
    var label: String
    var tint: Color
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                ZStack {
                    Circle()
                        .fill(tint.opacity(0.14))
                        .overlay(Circle().stroke(tint.opacity(0.30), lineWidth: 0.9))
                        .frame(width: 48, height: 48)
                    Image(systemName: icon)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(tint)
                }
                Text(label)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(.white.opacity(0.55))
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PressStyle())
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - 特效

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
                withAnimation(.easeOut(duration: 1.05).delay(p.delay)) { fly = true }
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
            withAnimation(.easeIn(duration: 0.45)) { drop = true }
        }
    }
}

/// 洗澡泡泡
struct BubblesView: View {
    @State private var rise = false

    var body: some View {
        ZStack {
            ForEach(0..<14, id: \.self) { i in
                BubbleDot(index: i, rise: rise)
            }
        }
        .onAppear { rise = true }
    }
}

struct BubbleDot: View {
    var index: Int
    var rise: Bool

    private var angle: Double { Double(index) / 14.0 * Double.pi * 2 }
    private var radius: CGFloat { CGFloat(50 + (index * 17) % 45) }
    private var sz: CGFloat { CGFloat(5 + (index * 3) % 9) }

    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [Color.white.opacity(0.75), Color(hex: 0x7FD8F0).opacity(0.22)],
                    center: UnitPoint(x: 0.3, y: 0.3),
                    startRadius: 0,
                    endRadius: sz
                )
            )
            .frame(width: sz, height: sz)
            .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 0.5))
            .offset(
                x: CGFloat(cos(angle)) * radius * (rise ? 1.15 : 0.35),
                y: CGFloat(sin(angle)) * radius * (rise ? 1.15 : 0.35) - (rise ? 20 : 0)
            )
            .opacity(rise ? 0 : 1)
            .animation(.easeOut(duration: 1.4).delay(Double(index) * 0.02), value: rise)
    }
}

/// 哄睡 Zzz
struct FloatingZzz: View {
    @State private var fly = false

    var body: some View {
        ZStack {
            Text("z").font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundColor(.white.opacity(0.9))
                .offset(x: fly ? 12 : 0, y: fly ? -46 : 0)
                .opacity(fly ? 0 : 1)
            Text("z").font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundColor(.white.opacity(0.65))
                .offset(x: fly ? -4 : 0, y: fly ? -34 : 0)
                .opacity(fly ? 0 : 1)
            Text("z").font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .offset(x: fly ? -14 : 0, y: fly ? -24 : 0)
                .opacity(fly ? 0 : 1)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 2.0)) { fly = true }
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
                colors: [Pal.ember.opacity(0.065), Color.clear],
                center: UnitPoint(x: 0.5, y: 0.16),
                startRadius: 4,
                endRadius: 360
            )
            StarField().opacity(0.9)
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
