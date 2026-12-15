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
                            Text("Lv.\(s.level) · \(s.levelName)")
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
                        IslandBar(
                            symbol: "fork.knife",
                            value: Double(s.hunger),
                            color: Pal.bar(Double(s.hunger))
                        )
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
                IslandPet(state: s, size: 23)
                    .padding(.leading, 1)
            } compactTrailing: {
                HungerRing(value: Double(s.hunger))
                    .frame(width: 17, height: 17)
                    .padding(.trailing, 1)
            } minimal: {
                IslandPet(state: s, size: 19)
            }
            .widgetURL(URL(string: "coalisland://open"))
            .keylineTint(Pal.mint)
        }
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

                IslandBar(symbol: "fork.knife", value: Double(state.hunger), color: Pal.bar(Double(state.hunger)))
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
