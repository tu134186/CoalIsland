import SwiftUI

struct ProfileView: View {
    @ObservedObject var store: PetStore
    @State private var draftName = ""
    @State private var editingName = false
    @State private var confirmReset = false
    @State private var confirmSwitch = false

    private var pet: PetState { store.pet }

    var body: some View {
        ZStack {
            StageBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    topCard
                    growthCard
                    diaryCard
                    settingsCard
                    dangerZone
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 100)
            }
        }
        .alert("重新领养？", isPresented: $confirmReset) {
            Button("取消", role: .cancel) {}
            Button("重新开始", role: .destructive) {
                store.resetAll()
            }
        } message: {
            Text("现在的 \(pet.name) 会消失，等级、装扮、金币全清零，找不回来了。")
        }
        .alert("换一只养？", isPresented: $confirmSwitch) {
            Button("取消", role: .cancel) {}
            Button("换一只", role: .destructive) {
                store.resetAll()
            }
        } message: {
            Text("会回到选宠界面，现在的这只和它的东西都会消失。")
        }
    }

    // MARK: - 顶部

    private var topCard: some View {
        VStack(spacing: 12) {
            ZStack {
                PetFigure(
                    species: pet.species,
                    expression: .happy,
                    stage: pet.stage,
                    size: 110,
                    animated: true,
                    glow: true
                )
                AccessoryOverlay(accessories: pet.equippedList, size: 110, animated: true)
            }

            VStack(spacing: 5) {
                HStack(spacing: 8) {
                    if editingName {
                        TextField("名字", text: $draftName)
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .frame(width: 130)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color.white.opacity(0.08))
                            )
                    } else {
                        Text(pet.name)
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                    }

                    Button {
                        if editingName {
                            store.rename(draftName)
                            editingName = false
                        } else {
                            draftName = pet.name
                            editingName = true
                        }
                        Haptics.tap(strong: false)
                    } label: {
                        Image(systemName: editingName ? "checkmark" : "pencil")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(Pal.ember)
                            .frame(width: 26, height: 26)
                            .background(Circle().fill(Pal.ember.opacity(0.14)))
                    }
                }

                HStack(spacing: 5) {
                    Text("Lv.\(pet.level)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(Pal.ember)
                    Text(pet.stageName)
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.4))
                    Text("·")
                        .foregroundColor(.white.opacity(0.2))
                    Text("陪伴 \(pet.days) 天")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.4))
                }
            }

            HStack(spacing: 0) {
                miniStat("\(pet.totalFed)", "喂食")
                divider
                miniStat("\(pet.totalPets)", "摸头")
                divider
                miniStat("\(pet.totalPlayed)", "玩耍")
                divider
                miniStat("\(pet.totalBaths)", "洗澡")
                divider
                miniStat("\(pet.totalSleeps)", "入睡")
            }
            .padding(.top, 4)
        }
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
        .background(cardBg)
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.07))
            .frame(width: 0.7, height: 22)
    }

    private func miniStat(_ v: String, _ l: String) -> some View {
        VStack(spacing: 3) {
            Text(v)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.85))
            Text(l)
                .font(.system(size: 9.5))
                .foregroundColor(.white.opacity(0.3))
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 成长

    private var growthCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("成长")

            growthRow("物种", "\(pet.species.displayName) · \(pet.stageName)")

            if let next = pet.nextStageName {
                growthRow("下一形态", "\(next)（还差 \(pet.levelsToNextStage) 级）")
            } else {
                growthRow("下一形态", "已是最终形态")
            }

            growthRow("生日", dateText(pet.bornAt))
            growthRow("综合状态", "\(Int(pet.overall)) / 100")
            growthRow("金币", "\(pet.coins)")
            growthRow("拥有装扮", "\(pet.ownedAccessories.count) / \(Accessory.allCases.count)")
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBg)
    }

    private func growthRow(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k)
                .font(.system(size: 12.5))
                .foregroundColor(.white.opacity(0.38))
            Spacer()
            Text(v)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundColor(.white.opacity(0.78))
        }
    }

    // MARK: - 日记

    private var diaryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("它的小日记")

            if pet.diary.isEmpty {
                Text("还没有故事，去陪陪它吧")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.25))
                    .padding(.vertical, 6)
            } else {
                ForEach(pet.diary.prefix(8)) { e in
                    HStack(spacing: 9) {
                        Image(systemName: e.icon)
                            .font(.system(size: 11))
                            .foregroundColor(Pal.ember.opacity(0.8))
                            .frame(width: 16)
                        Text(e.text)
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.65))
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(timeText(e.date))
                            .font(.system(size: 9.5))
                            .foregroundColor(.white.opacity(0.22))
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBg)
    }

    // MARK: - 设置

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionTitle("设置")
                .padding(.bottom, 10)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("灵动岛")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundColor(.white.opacity(0.85))
                    Text(store.liveRunning ? "正在台上" : "没上台")
                        .font(.system(size: 10.5))
                        .foregroundColor(.white.opacity(0.32))
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { store.liveRunning },
                    set: { on in
                        if on { store.startLive() } else { store.stopLive() }
                    }
                ))
                .labelsHidden()
                .tint(Pal.mint)
            }
            .padding(.vertical, 8)

            Divider().background(Color.white.opacity(0.07))

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("岛宽度")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundColor(.white.opacity(0.85))
                    Spacer()
                    Text(["标准", "加宽", "超宽"][max(0, min(2, store.compactStyle))])
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(Pal.mint)
                }

                Picker("", selection: Binding(
                    get: { store.compactStyle },
                    set: { store.compactStyle = $0 }
                )) {
                    Text("标准").tag(0)
                    Text("加宽").tag(1)
                    Text("超宽").tag(2)
                }
                .pickerStyle(.segmented)

                Text("灵动岛的宽度是内容撑出来的，改完立刻生效，不用重开。")
                    .font(.system(size: 10.5))
                    .foregroundColor(.white.opacity(0.28))
            }
            .padding(.vertical, 8)

            Divider().background(Color.white.opacity(0.07))

            Text("系统限制：实时活动最多挂 8 小时，到点会被收走。下次打开 App 会自动重新挂上。")
                .font(.system(size: 10.5))
                .foregroundColor(.white.opacity(0.26))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 2)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBg)
    }

    // MARK: - 危险

    private var dangerZone: some View {
        VStack(spacing: 10) {
            Button {
                confirmSwitch = true
            } label: {
                Text("换一只养")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(Color(hex: 0xFFB86B))
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(Color(hex: 0xFFB86B).opacity(0.10))
                    )
            }

            Button {
                confirmReset = true
            } label: {
                Text("从零开始")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(Color(hex: 0xFF7B6B))
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(Color(hex: 0xFF7B6B).opacity(0.09))
                    )
            }
        }
    }

    // MARK: - 零件

    private func sectionTitle(_ t: String) -> some View {
        Text(t)
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(.white.opacity(0.68))
    }

    private var cardBg: some View {
        RoundedRectangle(cornerRadius: 17, style: .continuous)
            .fill(Color.white.opacity(0.035))
            .overlay(
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .stroke(Color.white.opacity(0.07), lineWidth: 0.8)
            )
    }

    private func dateText(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy.M.d"
        return f.string(from: d)
    }

    private func timeText(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "M.d"
        return f.string(from: d)
    }
}
