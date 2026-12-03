import Foundation

enum CampaignStatus: String, Codable {
    case creating
    case paused
    case active
    case failed
}

struct Campaign: Identifiable, Codable, Equatable {
    let id: UUID
    let ownerID: UUID
    let adAccountID: String
    var externalID: String?
    var name: String
    var objective: String
    var status: CampaignStatus = .creating
    let createdAt: Date

    init(id: UUID = UUID(), ownerID: UUID, adAccountID: String, name: String,
         objective: String, createdAt: Date = Date()) {
        self.id = id
        self.ownerID = ownerID
        self.adAccountID = adAccountID
        self.name = name
        self.objective = objective
        self.createdAt = createdAt
    }
}
