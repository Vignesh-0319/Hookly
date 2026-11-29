// Foundation supplies URL, the type used for the Page's profile picture address.
import Foundation

// One instance represents one business Page the seller can choose for an ad.
// Identifiable lets a picker distinguish Pages by ID, even if their names match.
// Codable supports saving and loading the Page. Equatable compares all three fields.
struct FacebookPage: Identifiable, Codable, Equatable {
    let id: String      // Keep the exact Page ID supplied by Meta. A draft stores this value.
    let name: String    // The business name shown above the sponsored ad.
    let imageURL: URL?  // The picture's address, or nil when a picture is unavailable.

    // A Page can appear in the picker as soon as its ID and name are available.
    init(id: String, name: String, imageURL: URL? = nil) {
        self.id = id             // Assign the incoming Page ID to this instance.
        self.name = name         // Store its display name.
        self.imageURL = imageURL // Store the optional address.
    }
}
