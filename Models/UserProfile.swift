// Foundation provides UUID, the type we use to identify each seller.
import Foundation

// Appearance choices shown in the Profile selector.
enum ThemePreference: String, Codable {
    case system
    case light
    case dark
}

// One profile holds the seller’s identity, appearance, and default advertising selections.
// Identifiable exposes the id, Codable supports saving and loading,
// and Equatable lets us compare two profiles by their stored values.
struct UserProfile: Identifiable, Codable, Equatable {
    let id: UUID // Hookly’s stable ID for this seller.
    let displayName: String // Name from sign-in, shown on Home and Profile.
    var theme: ThemePreference // The seller can change this under Appearance.
    var defaultPageID: String?  // nil until the seller chooses a Facebook Page.
    var defaultAdAccountID: String? // nil until they choose an ad account.

    // Supply the sign-in name and any saved advertising selections.
    init(
        id: UUID = UUID(),
        displayName: String,
        theme: ThemePreference = .system,
        defaultPageID: String? = nil,
        defaultAdAccountID: String? = nil
    ) {
        // self refers to the profile being created. The right side is the input.
        self.id = id
        self.displayName = displayName
        self.theme = theme
        self.defaultPageID = defaultPageID
        self.defaultAdAccountID = defaultAdAccountID
    }

    private enum CodingKeys: String, CodingKey {
        case id, displayName, theme, defaultPageID, defaultAdAccountID
    }

    // Profiles saved while theme was absent should still open in System mode.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try values.decode(UUID.self, forKey: .id),
            displayName: try values.decode(String.self, forKey: .displayName),
            theme: try values.decodeIfPresent(ThemePreference.self, forKey: .theme) ?? .system,
            defaultPageID: try values.decodeIfPresent(String.self, forKey: .defaultPageID),
            defaultAdAccountID: try values.decodeIfPresent(String.self, forKey: .defaultAdAccountID)
        )
    }
}
