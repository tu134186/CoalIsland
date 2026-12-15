import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: PetStore
    @Environment(\.dismiss) private var dismiss
    @State private var draftName = ""
    @State private var confirmReset = false

    var body: some View {
        NavigationView {
            ZStack {
                Pal.bg.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        // 名字
                        card {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("名字")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(.white.opacity(0.4))

                                HStack {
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

                                Text("最多 6 个字")
                                    .font(.system(size: 11))
                                    .foregroundColor(.white.opacity(0.28))
                            }
                        }

                        // 实时活动
                        card {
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
                                    Toggle("", isOn: Binding(
                                        get: { store.liveRunning },
                                        set: { on in
                                            if on { store.startLive() } else { store.stopLive() }
                                        }
                                    ))
                                    .labelsHidden()
                                    .tint(Pal.mint)
                                }

                                Divider().background(Color.white.opacity(0.08))

                                Text("系统限制：实时活动最多挂 8 小时，到点会被收走。想让它一直在，回来点一下开关就行。")
                                    .font(.system(size: 11.5))
                                    .foregroundColor(.white.opacity(0.32))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        // 数据
                        card {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("它的档案")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(.white.opacity(0.4))

                                infoRow("生日", "\(dateText(store.pet.bornAt))")
                                infoRow("陪伴", "\(store.pet.days) 天")
                                infoRow("等级", "Lv.\(store.pet.level) · \(store.pet.levelName)")
                                infoRow("喂食", "\(store.pet.totalFed) 次")
                                infoRow("摸头", "\(store.pet.totalPets) 次")
                            }
                        }

                        // 重置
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

                        Text("煤球岛 v1.0.0 · 数据只存在这台手机上")
                            .font(.system(size: 10.5))
                            .foregroundColor(.white.opacity(0.2))
                            .padding(.top, 4)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                        .foregroundColor(Pal.ember)
                }
            }
            .alert("确定重新领养？", isPresented: $confirmReset) {
                Button("取消", role: .cancel) {}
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

    private func dateText(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy.M.d"
        return f.string(from: d)
    }

    private func infoRow(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k)
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.4))
            Spacer()
            Text(v)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white.opacity(0.8))
        }
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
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
