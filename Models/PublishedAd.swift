import Foundation

struct CreativeSnapshot: Codable {
    let format: AdFormat
    let caption: String
    let destination: AdDestination
    let pageID: String
    let mediaReferences: [String]
    // Older snapshots and rendered videos carry only media references.
    private(set) var photos: [DraftPhoto]? = nil
}

enum ReviewStatus: String, Codable { case pending, approved, rejected }
enum DeliveryStatus: String, Codable { case paused, delivering }

struct PublishedAd: Identifiable, Codable {
    let id: UUID
    let adSetID: UUID
    var externalID: String?
    let sourceDraftID: UUID?
    let creative: CreativeSnapshot
    var reviewStatus: ReviewStatus
    var deliveryStatus: DeliveryStatus
    var statusReason: String?

    init(id: UUID = UUID(), adSetID: UUID, sourceDraftID: UUID? = nil, creative: CreativeSnapshot) {
        self.id = id
        self.adSetID = adSetID
        self.sourceDraftID = sourceDraftID
        self.creative = creative
        reviewStatus = .pending
        deliveryStatus = .paused
    }
}
