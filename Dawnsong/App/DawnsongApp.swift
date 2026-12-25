import SwiftUI

@main
struct DawnsongApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var phase

    init() {
        // Navigation titles use the same serif as the rest of the game.
        func serif(_ style: UIFont.TextStyle) -> UIFont {
            let d = UIFontDescriptor.preferredFontDescriptor(withTextStyle: style)
            let bold = d.withDesign(.serif)?.withSymbolicTraits(.traitBold) ?? d
            return UIFont(descriptor: bold, size: 0)
        }
        let bar = UINavigationBar.appearance()
        bar.largeTitleTextAttributes = [.font: serif(.largeTitle), .foregroundColor: UIColor(Theme.ink)]
        bar.titleTextAttributes = [.font: serif(.headline), .foregroundColor: UIColor(Theme.ink)]
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .tint(Theme.accent)
                .task { await model.sound.warmUp() }
                .task { await model.store.start() }
                .onChange(of: phase) { _, now in
                    if now == .active { model.becameActive() } else { model.resignedActive() }
                }
        }
    }
}
