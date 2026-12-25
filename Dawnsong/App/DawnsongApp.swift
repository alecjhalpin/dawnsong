import SwiftUI

@main
struct DawnsongApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .tint(Theme.accent)
                .task { await model.store.start() }
                .onChange(of: phase) { _, now in
                    if now == .active { model.becameActive() } else { model.resignedActive() }
                }
        }
    }
}
