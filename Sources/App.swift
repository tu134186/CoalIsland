import Combine
import SwiftUI
import UIKit

@main
struct CoalIslandApp: App {
    @StateObject private var store = PetStore.shared

    init() {
        // 滚动到顶/底不再回弹，上下有“限位”
        UIScrollView.appearance().bounces = false
        UIScrollView.appearance().alwaysBounceVertical = false
    }
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootSwitcher(store: store)
                .preferredColorScheme(.dark)
                .onReceive(Timer.publish(every: 2, on: .main, in: .common).autoconnect()) { _ in
                    store.tick()
                }
                .onChange(of: scenePhase) { phase in
                    if phase == .active {
                        store.syncExisting()
                        store.tick()
                    } else {
                        store.save()
                    }
                }
        }
    }
}

struct RootSwitcher: View {
    @ObservedObject var store: PetStore

    var body: some View {
        ZStack {
            if store.chosen {
                MainTabView(store: store)
                    .transition(.opacity)
            } else {
                SpeciesSelectView { species in
                    store.choose(species)
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: store.chosen)
    }
}
