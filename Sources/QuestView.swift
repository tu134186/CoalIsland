import SwiftUI

struct QuestView: View {
    @ObservedObject var store: PetStore

    private var unlockedCount: Int {
        store.pet.achievements.count
    }

    var body: some View {
        ZStack {
            StageBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    dailySection
                    achievementSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 100)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("任务与成就")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("每天刷新，攒金币")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.38))
            }
            Spacer()
            CoinPill(coins: store.pet.coins)
        }
    }

    // MARK: - 每日任务

    private var dailySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("今日任务", trailing: "\(claimedCount)/\(DailyQuest.all.count) 已领")

            ForEach(DailyQuest.all) { q in
                questRow(q)
            }
        }
    }

    private var claimedCount: Int {
        DailyQuest.all.filter { store.questClaimed($0) }.count
    }

    private func questRow(_ q: DailyQuest) -> some View {
        let count = store.questCount(q)
        let done = store.questDone(q)
        let claimed = store.questClaimed(q)
        let ratio = Double(count) / Double(max(1, q.target))

        return HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(done ? Pal.gold.opacity(0.16) : Color.white.opacity(0.05))
                    .frame(width: 38, height: 38)
                Image(systemName: claimed ? "checkmark" : q.icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(claimed ? Pal.mint : (done ? Pal.gold : .white.opacity(0.5)))
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(q.title)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(.white.opacity(claimed ? 0.35 : 0.88))
                progressBar(ratio: ratio, done: done)
            }

            Spacer(minLength: 4)

            trailingControl(q, count: count, done: done, claimed: claimed)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .background(cardBg)
    }

    @ViewBuilder
    private func trailingControl(_ q: DailyQuest, count: Int, done: Bool, claimed: Bool) -> some View {
        if claimed {
            Text("已领")
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(.white.opacity(0.28))
        } else if done {
            Button {
                store.claimQuest(q)
            } label: {
                Text("+\(q.reward)")
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .foregroundColor(Color(hex: 0x1A1205))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6.5)
                    .background(Capsule().fill(Pal.gold))
            }
        } else {
            Text("\(count)/\(q.target)")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.32))
        }
    }

    private func progressBar(ratio: Double, done: Bool) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.06))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: done
                                ? [Pal.gold.opacity(0.7), Pal.gold]
                                : [Pal.mint.opacity(0.55), Pal.mint],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(5, geo.size.width * min(1, ratio)))
            }
        }
        .frame(height: 4.5)
    }

    // MARK: - 成就

    private var achievementSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("成就", trailing: "\(unlockedCount)/\(Achievement.all.count)")

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(Achievement.all) { a in
                    achievementCell(a)
                }
            }
        }
    }

    private func achievementCell(_ a: Achievement) -> some View {
        let on = store.pet.achievements.contains(a.id)
        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Image(systemName: on ? a.icon : "lock.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(on ? Pal.gold : .white.opacity(0.20))
                Spacer()
                if on {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 11))
                        .foregroundColor(Pal.mint.opacity(0.8))
                }
            }
            Text(a.title)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundColor(on ? .white.opacity(0.88) : .white.opacity(0.28))
            Text(a.detail)
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(on ? 0.35 : 0.18))
                .lineLimit(1)
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(on ? Pal.gold.opacity(0.055) : Color.white.opacity(0.025))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(on ? Pal.gold.opacity(0.22) : Color.white.opacity(0.05), lineWidth: 0.8)
                )
        )
    }

    // MARK: - 零件

    private func sectionTitle(_ title: String, trailing: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white.opacity(0.72))
            Spacer()
            Text(trailing)
                .font(.system(size: 10.5))
                .foregroundColor(.white.opacity(0.3))
        }
    }

    private var cardBg: some View {
        RoundedRectangle(cornerRadius: 15, style: .continuous)
            .fill(Color.white.opacity(0.035))
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .stroke(Color.white.opacity(0.07), lineWidth: 0.8)
            )
    }
}
