import SwiftUI

@main
struct HooklyCaptionApp: App {
    @State private var draft = AdDraft()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                ProductCaptionEditor(draft: $draft)
                    .navigationTitle("Ad caption")
            }
        }
    }
}
