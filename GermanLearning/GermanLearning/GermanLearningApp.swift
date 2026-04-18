import SwiftUI

@main
struct GermanLearningApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                #if os(macOS)
                .frame(minWidth: 920, minHeight: 620)
                #endif
        }
        #if os(macOS)
        .windowResizability(.automatic)
        #endif
    }
}

