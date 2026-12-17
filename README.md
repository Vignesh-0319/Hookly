# Hookly for iPhone

Hookly is a SwiftUI demo for creating product ads, reviewing a budget and managing campaigns. It runs locally without Facebook credentials or real charges.

## Run and test

Open `Hookly.xcodeproj` in Xcode, choose **HooklyApp** and run on an iPhone or simulator with iOS 17 or later. For a physical device, select your development team in Signing & Capabilities. Use an iPhone to check live camera capture.

Run `swift test` at the repository root on macOS to exercise the shared logic. The tests include a saved draft and a paid campaign from the previous layout to verify that reopening a campaign preserves its receipt.

## Find the code

| Folder | Responsibility |
| --- | --- |
| `App` | App entry point, session state, routing and the tab bar |
| `Models` | User, creative and campaign data, validation and saved campaign snapshots |
| `Features` | Screens and view models grouped by feature. Authentication uses the app session. |
| `Services` | Draft persistence and offline caption generation. Media services handle camera capture, PhotoKit, image processing and audio. |
| `Shared` | Reusable components, preview audio state, colors, typography and display formatting |
| `Resources` | Image catalog and bundled audio tracks |
| `MockData` | Demo accounts, sample ads, music metadata, analytics and the simulated campaign service |
| `Tests` | Model, service, view model and end-to-end business logic tests with test-only fixtures |

Start in `App/RootView.swift` for sign-in and `App/MainTabView.swift` for Home, Meta ads and My ads. To follow ad creation, open `Features/AdCreation/Views/AdComposerView.swift` and its view models. Preview and checkout live in `Features/AdPreview`. Saved and submitted campaigns appear in `Features/MyAds`.

The Xcode **HooklyApp** target includes the UI and media services. The **Hookly** library and Swift package share the platform-independent sources. When adding a view or an iOS-only service, include it only in **HooklyApp**. For a new feature, add its views folder to the exclusions in `Package.swift`.

## Try the demo

1. Complete the simulated Facebook connection and select a Page and an INR ad account.
2. Tap **Create ad**. Import a photo or use the camera. For a carousel, tap **Select**, choose two to four photos and enter a caption. Drag thumbnails on the details screen to reorder them.
3. Review the destination, audience, budget and account. Save a draft to reopen from **My ads**, or preview the ad.
4. Choose the declined sample card to test recovery, then retry with the approved card. The campaign starts paused.
5. In **My ads**, activate the campaign and approve the demo review. You can then pause the ad.
6. Change appearance and account defaults from the profile screen. Signing out keeps the demo seller’s drafts and preferences.

## Local data and demo limits

Imported photos and voice recordings use Application Support. Drafts, preferences and demo records use local defaults. Facebook connection, checkout, campaign delivery and analytics are simulated. Captions use an offline template. Dynamic video previews play locally with voice and music and do not export an MP4.
