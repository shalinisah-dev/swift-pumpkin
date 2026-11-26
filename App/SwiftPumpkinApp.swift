import SwiftUI

@main
struct SwiftPumpkinApp: App {
    // Composition root: the ONE place real dependencies are created.
    // Everything below receives them; nothing reaches for a global.
    @State private var container = AppContainer.live()

    var body: some Scene {
        WindowGroup {
            PatternCatalogView()
                .environment(container)
        }
    }
}
