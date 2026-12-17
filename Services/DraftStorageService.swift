import Foundation

/// Drafts and paid snapshots share a single per-seller record so checkout only writes once.
struct DraftStorageService {
    struct State: Codable {
        var drafts: [AdDraft] = []
        var accountErrors: [AdDraft] = []
        var launches: [UUID: CampaignRecord] = [:]
    }

    let defaults: UserDefaults

    private func key(for sellerID: UUID) -> String {
        "hookly.demo.campaigns." + sellerID.uuidString
    }

    func load(for sellerID: UUID) throws -> State {
        guard let data = defaults.data(forKey: key(for: sellerID)) else { return State() }
        return try JSONDecoder().decode(State.self, from: data)
    }

    func save(_ state: State, for sellerID: UUID) throws {
        defaults.set(try JSONEncoder().encode(state), forKey: key(for: sellerID))
    }

    func remove(for sellerID: UUID) {
        defaults.removeObject(forKey: key(for: sellerID))
    }
}
