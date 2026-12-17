import SwiftUI

@main
struct HooklyApp: App {
    @State private var session = AppSessionViewModel()

    var body: some Scene {
        WindowGroup {
            RootView(session: session)
                .tint(.ink)
                .foregroundStyle(Color.ink)
        }
    }
}
