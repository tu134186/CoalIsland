import ActivityKit
import SwiftUI
import WidgetKit

@main
struct CoalIslandLiveWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PetAttributes.self) { context in
            LockScreenCard(state: context.state)
                .activityBackgroundTint(Color(hex: 0x0B0B0F).opacity(0.92))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let s = context.state

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        IslandPet(state: s, size: 38)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(s.name)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                            Text("Lv.\(s.level) · \(s.stageName)")
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundColor(Pal.ember)
                        }
                    }
                    .padding(.leading, 2)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("第 \(s.days) 天")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.75))
                        Text("喂食 \(s.totalFed) 次")
                            .font(.system(size: 9))
                            .foregroundColor(.white.opacity(0.4))
                    }
                    .padding(.trailing, 2)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 5) {
                        HungerCountdownRow(state: s)
                        IslandBar(
                            symbol: "heart.fill",
                            value: Double(s.mood),
                            color: Pal.bar(Double(s.mood))
                        )
                        HStack {
                            Text(s.word)
                                .font(.system(size: 10.5))
                                .foregroundColor(.white.opacity(0.45))
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                    }
                    .padding(.horizontal, 2)
                }
            } compactLeading: {
                CompactLeading(state: s)
            } compactTrailing: {
                CompactTrailing(state: s)
            } minimal: {
                IslandPet(state: s, size: 19)
            }
            .widgetURL(URL(string: "coalisland://open"))
            .keylineTint(Pal.mint)
        }
    }
}

// MARK: - 紧凑态（宽度可调）

/// 灵动岛紧凑态宽度 = 内容撑开的。想让岛变长，就把内容做胖。
struct CompactLeading: View {
    var state: PetAttributes.ContentState

    private var style: Int { state.compactStyle ?? 1 }

    private var pad: CGFloat {
        switch style {
        case 0: return 1
        case 2: return 12
        default: return 6
        }
    }

    var body: some View {
        HStack(spacing: style == 0 ? 0 : 4) {
            IslandPet(state: state, size: style == 0 ? 23 : 24)
            if style >= 1 {
                Text("\(state.level)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(Pal.ember)
                    .fixedSize()
            }
        }
        .padding(.horizontal, pad)
        .frame(minWidth: style == 2 ? 46 : 0, alignment: .leading)
    }
}

struct CompactTrailing: View {
    var state: PetAttributes.ContentState

    private var style: Int { state.compactStyle ?? 1 }

    private var pad: CGFloat {
        switch style {
        case 0: return 1
        case 2: return 12
        default: return 6
        }
    }

    var body: some View {
        HStack(spacing: 3) {
            if style >= 2 {
                Text("\(state.hunger)%")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundColor(Pal.bar(Double(state.hunger)))
                    .fixedSize()
            }
            HungerRingLive(state: state)
                .frame(width: style == 0 ? 17 : 18, height: style == 0 ? 17 : 18)
        }
        .padding(.horizontal, pad)
        .frame(minWidth: style == 2 ? 44 : 0, alignment: .trailing)
    }
}

// MARK: - 锁屏卡片

struct LockScreenCard: View {
    var state: PetAttributes.ContentState

    var body: some View {
        HStack(spacing: 12) {
            IslandPet(state: state, size: 50)

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(state.name)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                    Text("Lv.\(state.level)")
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundColor(Pal.ember)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(Pal.ember.opacity(0.16)))
                    Spacer(minLength: 4)
                    Text("第 \(state.days) 天")
                        .font(.system(size: 9.5))
                        .foregroundColor(.white.opacity(0.42))
                }

                HungerCountdownRow(state: state)
                IslandBar(symbol: "heart.fill", value: Double(state.mood), color: Pal.bar(Double(state.mood)))

                Text(state.word)
                    .font(.system(size: 10.5))
                    .foregroundColor(.white.opacity(0.42))
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }
}

// MARK: - 岛内的煤球（带背光，避免黑上黑看不见）

struct IslandPet: View {
    var state: PetAttributes.ContentState
    var size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [state.species.accent.opacity(0.28), Color.white.opacity(0.02)],
                        center: .center,
                        startRadius: 0,
                        endRadius: size * 0.62
                    )
                )
                .frame(width: size * 1.45, height: size * 1.45)
            PetFigure(
                species: state.species,
                expression: state.expression,
                stage: state.stage,
                size: size
            )
            if let r = state.reaction, size >= 30 {
                Text(r)
                    .font(.system(size: max(11, size * 0.38)))
                    .padding(size * 0.07)
                    .background(Circle().fill(Color(hex: 0x15151F)))
                    .overlay(Circle().stroke(Pal.gold.opacity(0.65), lineWidth: 0.8))
                    .offset(x: size * 0.40, y: -size * 0.40)
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - 岛内细条

struct IslandBar: View {
    var symbol: String
    var value: Double
    var color: Color

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: symbol)
                .font(.system(size: 8, weight: .semibold))
                .foregroundColor(color.opacity(0.9))
                .frame(width: 10)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.12))
                    Capsule()
                        .fill(color)
                        .frame(width: max(3, geo.size.width * max(0, min(1, value / 100))))
                }
            }
            .frame(height: 4)
        }
        .frame(height: 10)
    }
}

// MARK: - 自动倒计时（系统自己走，不用 App 醒着）

/// 距离"饿扁"还剩多久；用系统 TimeInterval 控件，会自动刷新
struct HungerCountdownRow: View {
    var state: PetAttributes.ContentState

    private var deadline: Date {
        max(state.hungryAt, Date().addingTimeInterval(1))
    }

    private var starving: Bool {
        state.hungryAt <= Date()
    }

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: starving ? "exclamationmark.triangle.fill" : "fork.knife")
                .font(.system(size: 8, weight: .semibold))
                .foregroundColor(starving ? Color(hex: 0xFF7B6B) : Pal.bar(Double(state.hunger)).opacity(0.9))
                .frame(width: 10)

            if starving {
                Text("饿扁了，快喂它")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundColor(Color(hex: 0xFF7B6B))
            } else {
                Text("还有 ")
                    .font(.system(size: 9.5))
                    .foregroundColor(.white.opacity(0.40))
                Text(timerInterval: Date()...deadline, countsDown: true)
                    .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                    .foregroundColor(Pal.bar(Double(state.hunger)))
                Text(" 会饿")
                    .font(.system(size: 9.5))
                    .foregroundColor(.white.opacity(0.40))
            }

            Spacer(minLength: 0)
        }
        .frame(height: 10)
    }
}

/// 紧凑态那个小环：跟着系统时间自己走
struct HungerRingLive: View {
    var state: PetAttributes.ContentState

    private var deadline: Date {
        max(state.hungryAt, Date().addingTimeInterval(1))
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.20), lineWidth: 2.4)

            if state.hungryAt > Date() {
                ProgressView(timerInterval: Date()...deadline, countsDown: true)
                    .progressViewStyle(CircularProgressViewStyle(tint: Pal.bar(Double(state.hunger))))
                    .labelsHidden()
            } else {
                Circle()
                    .trim(from: 0, to: 0.999)
                    .stroke(Color(hex: 0xFF7B6B), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
    }
}

// MARK: - 饥饿小环

struct HungerRing: View {
    var value: Double

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.20), lineWidth: 2.4)
            Circle()
                .trim(from: 0, to: max(0, min(1, value / 100)))
                .stroke(
                    Pal.bar(value),
                    style: StrokeStyle(lineWidth: 2.4, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
        }
    }
}
