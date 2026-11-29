// Foundation provides UUID, the type we use to identify each seller.
import Foundation

// An enum limits the appearance setting to the choices Hookly supports.
// String gives each choice a text value that Codable can save and read back.
enum ThemePreference: String, Codable {
    case system // Follow the device's appearance.
    case light  // Use light appearance.
    case dark   // Use dark appearance.
}

// One profile holds one seller's preferences.
// Identifiable exposes the id, Codable supports saving and loading,
// and Equatable lets us compare two profiles by their stored values.
struct UserProfile: Identifiable, Codable, Equatable {
    let id: UUID                // Stays the same when the seller edits their profile.
    var displayName: String     // The name shown on Home and Profile.
    var theme: ThemePreference  // The seller can change this in Profile.
    var defaultPageID: String?  // nil until the seller chooses a Facebook Page.
    var defaultAdAccountID: String? // nil until they choose an ad account.

    // A new seller needs only a display name. Callers can also supply saved values.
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
}
