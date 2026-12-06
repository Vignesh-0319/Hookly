import Foundation

struct AdDraftStore {
    let directory: URL

    func save(_ draft: AdDraft) throws {
        let data = try JSONEncoder().encode(draft)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: fileURL(for: draft.id), options: .atomic)
    }

    func load(id: UUID) throws -> AdDraft {
        let data = try Data(contentsOf: fileURL(for: id))
        let draft = try JSONDecoder().decode(AdDraft.self, from: data)
        guard draft.id == id else { throw CocoaError(.fileReadCorruptFile) }
        return draft
    }

    private func fileURL(for id: UUID) -> URL {
        directory.appendingPathComponent(id.uuidString + ".json")
    }
}
