import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: PetStore
    @Environment(\.dismiss) private var dismiss
    @State private var draftName = ""
    @State private var confirmReset = false

    var body: some View {
        NavigationView {
            screen
                .navigationTitle("设置")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("完成") { dismiss() }
                            .foregroundColor(Pal.ember)
                    }
                }
                .alert("确定重新领养？", isPresented: $confirmReset) {
                    Button("取消", role: .cancel) { }
                    Button("重新开始", role: .destructive) {
                        store.resetAll()
                        dismiss()
                    }
                } message: {
                    Text("现在的 \(store.pet.name) 会消失，等级和陪伴天数都清零，找不回来了。")
                }
        }
        .onAppear {
            draftName = store.pet.name
        }
    }

    private var screen: some View {
        ZStack {
            Pal.bg.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    nameSection
                    liveSection
                    profileSection
                    resetButton
                    footerNote
                }
                .padding(20)
            }
        }
    }

    // MARK: 名字

    private var nameSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("名字")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.4))
            nameRow
            Text("最多 6 个字")
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.28))
        }
        .cardBox()
    }

    private var nameRow: some View {
        HStack(spacing: 10) {
            TextField("给它起个名字", text: $draftName)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                )
            Button("保存") {
                store.rename(draftName)
                dismiss()
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(Pal.ember)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Pal.ember.opacity(0.14))
            )
        }
    }

    // MARK: 灵动岛

    private var liveSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("灵动岛")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white.opacity(0.9))
                    Text(store.liveRunning ? "正在台上" : "没上台")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.35))
                }
                Spacer()
                Toggle("", isOn: liveBinding)
                    .labelsHidden()
                    .tint(Pal.mint)
            }

            Divider().background(Color.white.opacity(0.08))

            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text("岛宽度")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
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

                Text("灵动岛的宽度是内容撑出来的，档位改完立刻生效，不用重开。")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.30))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider().background(Color.white.opacity(0.08))

            Text("系统限制：实时活动最多挂 8 小时，到点会被收走。想让它一直在，回来点一下开关就行。")
                .font(.system(size: 11.5))
                .foregroundColor(.white.opacity(0.32))
                .fixedSize(horizontal: false, vertical: true)
        }
        .cardBox()
    }

    private var liveBinding: Binding<Bool> {
        Binding(
            get: { store.liveRunning },
            set: { on in
                if on {
                    store.startLive()
                } else {
                    store.stopLive()
                }
            }
        )
    }

    // MARK: 档案

    private var profileSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("它的档案")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.4))
            InfoRow(key: "物种", value: "\(store.pet.species.displayName) · \(store.pet.stageName)")
            InfoRow(key: "生日", value: dateText(store.pet.bornAt))
            InfoRow(key: "陪伴", value: "\(store.pet.days) 天")
            InfoRow(key: "等级", value: "Lv.\(store.pet.level) · \(store.pet.levelName)")
            InfoRow(key: "喂食", value: "\(store.pet.totalFed) 次")
            InfoRow(key: "摸头", value: "\(store.pet.totalPets) 次")
        }
        .cardBox()
    }

    // MARK: 重置

    private var resetButton: some View {
        Button {
            confirmReset = true
        } label: {
            Text("重新领养一只")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Color(hex: 0xFF7B6B))
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(hex: 0xFF7B6B).opacity(0.10))
                )
        }
    }

    private var footerNote: some View {
        Text("煤球岛 v1.0.0 · 数据只存在这台手机上")
            .font(.system(size: 10.5))
            .foregroundColor(.white.opacity(0.2))
            .padding(.top, 4)
    }

    private func dateText(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy.M.d"
        return f.string(from: d)
    }
}

// MARK: - 零件

struct InfoRow: View {
    var key: String
    var value: String

    var body: some View {
        HStack {
            Text(key)
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.4))
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white.opacity(0.8))
        }
    }
}

struct CardBox: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.035))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.white.opacity(0.07), lineWidth: 0.8)
                    )
            )
    }
}

extension View {
    func cardBox() -> some View {
        modifier(CardBox())
    }
}
