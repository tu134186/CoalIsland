import SwiftUI

enum MainTab: String, CaseIterable {
    case home = "主页"
    case quest = "任务"
    case shop = "商店"
    case profile = "档案"

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .quest: return "checklist"
        case .shop: return "bag.fill"
        case .profile: return "person.fill"
        }
    }
}

struct MainTabView: View {
    @ObservedObject var store: PetStore
    @State private var tab: MainTab = .home

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .home:
                    HomeView(store: store)
                case .quest:
                    QuestView(store: store)
                case .shop:
                    ShopView(store: store)
                case .profile:
                    ProfileView(store: store)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            tabBar
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(MainTab.allCases, id: \.self) { t in
                Button {
                    if tab != t { Haptics.tap(strong: false) }
                    withAnimation(.easeOut(duration: 0.18)) { tab = t }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: t.icon)
                            .font(.system(size: 17, weight: .semibold))
                        Text(t.rawValue)
                            .font(.system(size: 9.5, weight: .medium))
                    }
                    .foregroundColor(tab == t ? Pal.ember : .white.opacity(0.32))
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 22)
        .background(
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                Rectangle().fill(Color(hex: 0x0C0C10).opacity(0.72))
                VStack {
                    Rectangle()
                        .fill(Color.white.opacity(0.07))
                        .frame(height: 0.7)
                    Spacer()
                }
            }
        )
    }
}
