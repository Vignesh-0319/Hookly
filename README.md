# Hookly for iPhone

Hookly is a local SwiftUI demo for creating a photo ad, reviewing its budget and managing a campaign.

## Run

Open `Hookly.xcodeproj` in Xcode. Choose the **HooklyApp** scheme and an iOS 17 or newer simulator or iPhone. For a physical device, select your development team in Signing & Capabilities. Run `swift test` on macOS to test the shared logic.

## Try the demo

1. Continue through the simulated Facebook connection. Select a Page and an INR ad account. Hookly remembers your choices after relaunch.
2. Tap **Create ad**. Import a photo or use the camera on a supported device. For a carousel, select two to four photos and enter a caption. Use **Make cover** to move a photo to the front.
3. Enter a website such as `https://example.com` or choose Messages and enter an inbox ID. Review the audience, budget and account. Save a draft to reopen it from **My ads**, or preview the ad.
4. Select the declined sample card to test recovery. Choose the approved card and retry. The campaign starts paused.
5. Open **My ads** and activate the campaign. Use **Approve demo review** to simulate approval, then pause the ad.
6. Use the profile button to change appearance or account defaults, or to sign out. Signing out preserves the single demo seller’s drafts and preferences.

## Scope

The app stores imported photos in Application Support. Drafts, preferences and demo records use local defaults. The Facebook connection, payments, campaign delivery and analytics are simulated. Account setup links open external Facebook pages. No credentials are required in Hookly. The dynamic video editor and background editing UI are still pending.
