import Foundation

/// A Discover example with a script sellers can use in a video ad.
struct InspirationAd: Identifiable, Codable, Equatable {
    enum Platform: String, Codable {
        case facebook
        case instagram
    }

    let id: String
    let brandName: String
    let headline: String
    let category: String
    let platform: Platform
    let suggestedCopy: String
    let previewMediaRef: String?
    let sourceURL: URL?

    /// Applies the script and returns the previous script for Undo.
    /// Returns nil when the draft is not a dynamic video.
    func applyScript(to draft: inout AdDraft) -> String? {
        guard draft.format == .dynamicVideo else { return nil }

        var settings = draft.videoSettings ?? VideoSettings()
        let previousScript = settings.script
        settings.script = suggestedCopy
        draft.videoSettings = settings
        return previousScript
    }
}
