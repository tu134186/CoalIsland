import Combine
import SwiftUI

@main
struct CoalIslandApp: App {
    @StateObject private var store = PetStore.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            HomeView(store: store)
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
