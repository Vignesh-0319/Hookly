import Foundation

enum ThemePreference: String, Codable {
    case system
    case light
    case dark
}

struct UserProfile: Identifiable, Codable, Equatable {
    let id: UUID
    let displayName: String
    // Facebook supplies the image for the current session. Never persist signed URLs.
    var facebookPictureURL: URL? = nil
    var theme: ThemePreference
    var defaultPageID: String?
    var defaultAdAccountID: String?

    init(
        id: UUID = UUID(),
        displayName: String,
        theme: ThemePreference = .system,
        defaultPageID: String? = nil,
        defaultAdAccountID: String? = nil
    ) {
        self.id = id
        self.displayName = displayName
        self.theme = theme
        self.defaultPageID = defaultPageID
        self.defaultAdAccountID = defaultAdAccountID
    }

    private enum CodingKeys: String, CodingKey {
        case id, displayName, theme, defaultPageID, defaultAdAccountID
    }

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
