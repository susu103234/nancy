import SwiftUI

@main
struct NancyApp: App {
    @State private var store = NancyAppStore()

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environment(store)
                .preferredColorScheme(.dark)
        }
    }
}
