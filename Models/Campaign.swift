// Foundation provides UUID for Hookly identifiers and Date for creation time.
import Foundation

// Hookly uses these values to show a campaign's status in My Ads.
// Codable lets Swift save each status as its String value and read it back.
enum CampaignStatus: String, Codable {
    case creating // Launch is in progress.
    case paused   // Campaign delivery is paused.
    case active   // The campaign is active.
    case failed   // The launch failed.
}

// One campaign groups advertising work for a goal such as receiving messages.
// Identifiable uses id in lists, Codable supports storage, and Equatable compares records.
struct Campaign: Identifiable, Codable, Equatable {
    let id: UUID            // Stable Hookly ID, even before Meta responds.
    let ownerID: UUID       // The seller's UserProfile.id.
    let adAccountID: String // The selected AdAccount.id.
    var externalID: String? // Meta's campaign ID once available; starts as nil.
    var name: String        // Label the seller sees in My Ads.
    var objective: String   // Intended outcome, such as "messages".
    var status: CampaignStatus = .creating // A new launch starts in progress.
    let createdAt: Date     // When Hookly first created this record.

    // Create a local campaign as soon as launch begins.
    init(id: UUID = UUID(), ownerID: UUID, adAccountID: String, name: String,
         objective: String, createdAt: Date = Date()) {
        self.id = id                   // Use the supplied ID or generate one.
        self.ownerID = ownerID         // Link this campaign to its seller.
        self.adAccountID = adAccountID // Link it to its advertising account.
        self.name = name               // Save the display label.
        self.objective = objective     // Save the goal.
        self.createdAt = createdAt     // Keep the original creation time across updates.
    }
}
