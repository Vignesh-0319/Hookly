import Foundation

/// A reusable Discover example that sellers can use to start an ad.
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

    /// Starts a fresh draft with the suggested caption for “Use this idea”.
    func makeDraft() -> AdDraft {
        var draft = AdDraft()
        draft.caption = suggestedCopy
        return draft
    }
}
