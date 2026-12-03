import Foundation

enum ConnectionStatus: String, Codable {
    case connected
    case needsReconnect
    case disconnected
}

struct MetaConnection: Identifiable, Codable, Equatable {
    let id: UUID
    let userID: UUID
    let externalUserID: String
    let status: ConnectionStatus
    let lastCheckedAt: Date?

    init(
        id: UUID = UUID(),
        userID: UUID,
        externalUserID: String,
        status: ConnectionStatus,
        lastCheckedAt: Date? = nil
    ) {
        self.id = id
        self.userID = userID
        self.externalUserID = externalUserID
        self.status = status
        self.lastCheckedAt = lastCheckedAt
    }
}
