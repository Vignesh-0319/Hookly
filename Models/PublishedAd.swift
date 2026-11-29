// Foundation provides UUID for links between Hookly records.
import Foundation

// The exact creative submitted for review. Its fields are fixed after submission.
struct CreativeSnapshot: Codable {
    let format: AdFormat            // Single photo, carousel, or dynamic video.
    let caption: String             // The text approved by the seller.
    let destination: AdDestination // Where a customer goes after tapping the ad.
    let pageID: String              // The Facebook Page shown on the ad.
    let mediaReferences: [String]   // Durable references to final media in display order.
}

// Review and delivery are separate: an approved ad can still be paused.
enum ReviewStatus: String, Codable { case pending, approved, rejected }
enum DeliveryStatus: String, Codable { case paused, delivering }

// One submitted ad belongs to one delivery plan (AdSet).
struct PublishedAd: Identifiable, Codable {
    let id: UUID                 // Hookly's stable identifier for this submitted ad.
    let adSetID: UUID            // The parent AdSet's id.
    var externalID: String?      // Meta's identifier, once available.
    let sourceDraftID: UUID?     // A link back to the draft, when known.
    let creative: CreativeSnapshot // A copy the preview can use even after draft edits.
    var reviewStatus: ReviewStatus   // The provider's review decision.
    var deliveryStatus: DeliveryStatus // Whether the ad is currently running.
    var statusReason: String?    // An explanation supplied by the provider, if any.

    // The caller supplies the creative sent to Meta, including final photo or video
    // references retained by the backend independently of any local draft files.
    init(id: UUID = UUID(), adSetID: UUID, sourceDraftID: UUID? = nil, creative: CreativeSnapshot) {
        self.id = id
        self.adSetID = adSetID
        self.sourceDraftID = sourceDraftID
        self.creative = creative
        reviewStatus = .pending
        deliveryStatus = .paused
    }
}
