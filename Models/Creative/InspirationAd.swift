import Foundation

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

    var additionalPlatforms: Set<Platform>? = nil
    var callToAction: String? = nil
    var whyThisWorks: String? = nil
    var title: String? = nil
    var destinationLabel: String? = nil
    var platforms: Set<Platform> { (additionalPlatforms ?? []).union([platform]) }

    func applyScript(to draft: inout AdDraft) -> String? {
        guard draft.format == .dynamicVideo else { return nil }

        var settings = draft.videoSettings ?? VideoSettings()
        let previousScript = settings.script
        settings.script = suggestedCopy
        draft.videoSettings = settings
        return previousScript
    }
}
