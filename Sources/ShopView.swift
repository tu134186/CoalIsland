import SwiftUI

struct ShopView: View {
    @ObservedObject var store: PetStore
    @State private var preview: Accessory?

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        ZStack {
            StageBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    previewStage
                    goodsGrid
                    tipText
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 100)
            }
        }
        .onAppear { preview = nil }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("打扮一下")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("点一下试戴，再点买下")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.38))
            }
            Spacer()
            CoinPill(coins: store.pet.coins)
        }
    }

    // MARK: - 试戴台

    private var previewStage: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.05), Color.white.opacity(0.015)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.white.opacity(0.07), lineWidth: 0.8)
                )

            ZStack {
                PetFigure(
                    species: store.pet.species,
                    expression: .happy,
                    stage: store.pet.stage,
                    size: 150,
                    animated: true,
                    glow: true
                )
                AccessoryOverlay(accessories: shownAccessories, size: 150, animated: true)
            }
            .padding(.vertical, 10)

            if let p = preview, !store.owns(p) {
                VStack {
                    Spacer()
                    HStack(spacing: 8) {
                        Text("试戴：\(p.displayName)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.white.opacity(0.6))
                        Button {
                            withAnimation { preview = nil }
                        } label: {
                            Text("取消")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(Pal.ember)
                        }
                    }
                    .padding(.bottom, 9)
                }
            }
        }
        .frame(height: 196)
    }

    /// 台上展示的饰品：已戴上的 + 试戴的那件（同部位把旧的挡住）
    private var shownAccessories: [Accessory] {
        var list = store.pet.equippedList
        if let p = preview, !store.owns(p) {
            list.removeAll { $0.slot == p.slot }
            list.append(p)
        }
        return list
    }

    // MARK: - 商品

    private var goodsGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("货架")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.72))
                Spacer()
                Text("\(store.pet.ownedAccessories.count)/\(Accessory.allCases.count) 已拥有")
                    .font(.system(size: 10.5))
                    .foregroundColor(.white.opacity(0.3))
            }

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(Accessory.allCases) { item in
                    goodsCell(item)
                }
            }
        }
    }

    private func goodsCell(_ item: Accessory) -> some View {
        let owned = store.owns(item)
        let equipped = store.isEquipped(item)
        let affordable = store.pet.coins >= item.price

        return Button {
            if owned {
                store.equip(item)
                preview = nil
            } else {
                withAnimation(.easeOut(duration: 0.15)) {
                    preview = (preview == item) ? nil : item
                }
                Haptics.tap(strong: false)
            }
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.05))
                        .frame(width: 52, height: 52)
                    Image(systemName: item.icon)
                        .font(.system(size: 21, weight: .medium))
                        .foregroundColor(owned ? Pal.gold : .white.opacity(0.72))
                }

                VStack(spacing: 2) {
                    Text(item.displayName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.88))
                    Text("\(item.slotTitle) · \(item.blurb)")
                        .font(.system(size: 9.5))
                        .foregroundColor(.white.opacity(0.3))
                        .lineLimit(1)
                }

                if owned {
                    Text(equipped ? "已戴上" : "已拥有")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(equipped ? Pal.mint : .white.opacity(0.35))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            Capsule().fill(equipped ? Pal.mint.opacity(0.15) : Color.white.opacity(0.06))
                        )
                } else {
                    HStack(spacing: 3) {
                        Image(systemName: "circle.fill").font(.system(size: 7))
                        Text("\(item.price)")
                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(affordable ? Pal.gold : Color(hex: 0xFF7B6B).opacity(0.8))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        Capsule().fill(
                            (affordable ? Pal.gold : Color(hex: 0xFF7B6B)).opacity(0.12)
                        )
                    )
                }
            }
            .padding(.vertical, 13)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(preview == item && !owned ? Pal.gold.opacity(0.07) : Color.white.opacity(0.03))
                    .overlay(
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .stroke(
                                preview == item && !owned
                                    ? Pal.gold.opacity(0.4)
                                    : Color.white.opacity(0.06),
                                lineWidth: 0.9
                            )
                    )
            )
        }
        .buttonStyle(PressStyle())
        .overlay(alignment: .bottom) {
            if preview == item && !owned {
                Button {
                    store.buy(item)
                    preview = nil
                } label: {
                    Text(affordable ? "买下 · \(item.price) 金币" : "还差 \(item.price - store.pet.coins)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(affordable ? Color(hex: 0x1A1205) : .white.opacity(0.5))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(
                            Capsule().fill(affordable ? Pal.gold : Color.white.opacity(0.10))
                        )
                }
                .offset(y: 16)
            }
        }
    }

    private var tipText: some View {
        Text("可以同时戴多件：头饰 / 眼镜 / 颈部 / 光环 各一件；同部位会自动替换。\n金币怎么来：喂食 +2、摸摸 +1、逗它 +3、洗澡 +3、哄睡 +2、完成任务 10–15、解锁成就 10。")
            .font(.system(size: 10.5))
            .foregroundColor(.white.opacity(0.26))
            .fixedSize(horizontal: false, vertical: true)
    }
}
