import Combine
import SwiftUI

@main
struct CoalIslandApp: App {
    @StateObject private var store = PetStore.shared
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
