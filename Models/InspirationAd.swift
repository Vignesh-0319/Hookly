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

    static let samples: [Self] = [
        sample("Dew & Day", "A little daily glow", "Less routine. More radiance.", "One nourishing drop. A softer start. Meet the everyday face oil that makes a quiet moment feel like yours.", "Skincare"),
        sample("Sunday Objects", "Make room for slow", "Your corner of calm.", "Make room for slow. Your corner of calm. Discover Sunday Objects.", "Sample brand"),
        sample("Good Ground", "Better mornings, brewed", "Small batch. Big morning.", "Better mornings, brewed. Small batch. Big morning. Discover Good Ground.", "Sample brand"),
        sample("Thread Theory", "Wear it your way", "One layer. Every kind of day.", "Wear it your way. One layer. Every kind of day. Discover Thread Theory.", "Sample brand"),
        sample("Still Studio", "Five minutes for you", "Start small. Feel present.", "Five minutes for you. Start small. Feel present. Discover Still Studio.", "Sample brand"),
        sample("Carry Kindly", "Room for your everyday", "Carry less worry.", "Room for your everyday. Carry less worry. Discover Carry Kindly.", "Sample brand"),
        sample("Little Orchard", "Nothing but the good stuff", "A brighter kind of break.", "Nothing but the good stuff. A brighter kind of break. Discover Little Orchard.", "Sample brand"),
        sample("Soft Form", "A gentler evening ritual", "Let the day melt away.", "A gentler evening ritual. Let the day melt away. Discover Soft Form.", "Sample brand")
    ]

    private static func sample(_ brand: String, _ title: String, _ headline: String, _ copy: String, _ category: String) -> Self {
        Self(id: brand, brandName: brand, headline: headline, category: category, platform: .facebook,
             suggestedCopy: copy, previewMediaRef: nil, sourceURL: nil, additionalPlatforms: [.instagram],
             callToAction: "Shop now", whyThisWorks: "A single product benefit and a small daily ritual make the message easy to remember.",
             title: title, destinationLabel: brand + " · sample product page")
    }

    func applyScript(to draft: inout AdDraft) -> String? {
        guard draft.format == .dynamicVideo else { return nil }

        var settings = draft.videoSettings ?? VideoSettings()
        let previousScript = settings.script
        settings.script = suggestedCopy
        draft.videoSettings = settings
        return previousScript
    }
}
