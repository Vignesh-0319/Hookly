// Foundation provides UUID for identity and Date for the last connection check.
import Foundation

// Hookly uses these three values to describe the status reported by its backend.
// String gives each case a text value. Codable lets Swift save and load that value.
enum ConnectionStatus: String, Codable {
    case connected      // The backend reported an active connection.
    case needsReconnect // The seller needs to connect to Meta again.
    case disconnected   // This previously linked account is disconnected.
}

// One record describes one Hookly seller's link to one Meta identity.
// Identifiable exposes its id. Codable supports JSON. Equatable compares its fields.
struct MetaConnection: Identifiable, Codable, Equatable {
    let id: UUID               // Hookly ID for this particular connection.
    let userID: UUID           // The id of the UserProfile that owns the connection.
    let externalUserID: String // The user's identifier supplied by Meta.
    let status: ConnectionStatus // The status at the time of this snapshot.
    let lastCheckedAt: Date?   // nil means the last check time is unknown.

    // Supply the existing id when constructing a refreshed snapshot.
    init(
        id: UUID = UUID(),          // Generate an ID for a new connection.
        userID: UUID,               // Use the existing seller's profile ID.
        externalUserID: String,     // Preserve Meta's identifier as text.
        status: ConnectionStatus,   // Explicit so a new record never assumes success.
        lastCheckedAt: Date? = nil  // The backend can supply its check time.
    ) {
        // self refers to this record. Each right-hand name is an initializer input.
        self.id = id
        self.userID = userID
        self.externalUserID = externalUserID
        self.status = status
        self.lastCheckedAt = lastCheckedAt
    }
}
