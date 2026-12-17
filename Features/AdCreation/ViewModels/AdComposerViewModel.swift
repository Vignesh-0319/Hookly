import Foundation
import Observation

@MainActor @Observable
final class AdComposerViewModel {
    var draft: AdDraft {
        didSet {
            if draft.id != oldValue.id || draft.caption != oldValue.caption || draft.productName != oldValue.productName {
                generationID = nil
            }
        }
    }
    var isGenerating: Bool { generationID != nil }
    var message: String?
    var focusedPhotoID: UUID?
    private var generationID: UUID?
    private let saveDraft: (AdDraft) throws -> Void
    private let loadDraft: (UUID) throws -> AdDraft
    private let available: () -> Bool
    private let generate: (String) async throws -> String

    init(draft: AdDraft = AdDraft(), saveDraft: @escaping (AdDraft) throws -> Void,
         loadDraft: @escaping (UUID) throws -> AdDraft,
         available: @escaping () -> Bool, generate: @escaping (String) async throws -> String) {
        self.draft = Self.restored(draft)
        self.saveDraft = saveDraft
        self.loadDraft = loadDraft
        self.available = available
        self.generate = generate
        focusedPhotoID = draft.photos.first?.id
    }

    convenience init(draft: AdDraft = AdDraft(), service: DemoCampaignService,
                     available: @escaping () -> Bool, generate: @escaping (String) async throws -> String) {
        self.init(draft: draft, saveDraft: service.saveDraft, loadDraft: service.loadDraft,
                  available: available, generate: generate)
    }

    var generatorAvailable: Bool { available() }
    private var name: String { draft.productName.trimmingCharacters(in: .whitespacesAndNewlines) }
    var canGenerate: Bool { generatorAvailable && !name.isEmpty && !isGenerating }
    var canPreview: Bool { draft.canPreview }

    func generateCaption() async {
        guard canGenerate else { return }
        let request = UUID()
        let input = name
        generationID = request
        message = nil
        // An edit or reopen clears the request ID, so a late result cannot overwrite the draft.
        defer {
            if generationID == request { generationID = nil }
        }
        do {
            let value = try await generate(input).trimmingCharacters(in: .whitespacesAndNewlines)
            guard generationID == request, !Task.isCancelled else { return }
            if value.isEmpty { message = "No caption returned. Try again or write your own." }
            else { draft.caption = value }
        } catch {
            guard generationID == request, !Task.isCancelled else { return }
            message = "Couldn’t generate a caption. You can still write your own."
        }
    }

    func add(_ photo: DraftPhoto) throws {
        try draft.add(photo)
        focusedPhotoID = photo.id
    }

    func togglePhoto(_ photo: DraftPhoto) throws {
        if let selected = draft.photos.first(where: { $0.imagePath == photo.imagePath }) {
            remove(selected.id)
            return
        }
        if draft.format.photoLimit == 1, let previous = draft.photos.first {
            remove(previous.id)
        }
        try add(photo)
    }

    func movePhoto(_ id: UUID, to targetID: UUID) -> Bool {
        do {
            try draft.movePhoto(id, to: targetID)
            focusedPhotoID = id
            return true
        } catch {
            return false
        }
    }

    func makeCover(_ id: UUID) throws {
        try draft.makeCover(photoID: id)
        focusedPhotoID = id
    }

    func remove(_ id: UUID) {
        guard let index = draft.photos.firstIndex(where: { $0.id == id }) else { return }
        draft.remove(photoID: id)
        if focusedPhotoID == id {
            focusedPhotoID = draft.photos.dropFirst(index).first?.id ?? draft.photos.last?.id
        }
    }

    func changeFormat(_ format: AdFormat) throws { try draft.changeFormat(to: format) }
    func background(_ value: PhotoBackground?) throws {
        guard let id = focusedPhotoID else { throw AdDraft.EditError.missingPhoto }
        try draft.setBackground(value, for: id)
    }
    func applyBackgroundToAll() throws {
        guard let id = focusedPhotoID else { throw AdDraft.EditError.missingPhoto }
        try draft.applyBackgroundToAll(from: id)
    }

    private static func restored(_ draft: AdDraft) -> AdDraft {
        var draft = draft
        if case .rendering = draft.videoSettings?.renderState {
            draft.videoSettings?.invalidateRender()
        }
        return draft
    }

    func save() throws { try saveDraft(draft) }
    func reopen(_ id: UUID) throws {
        let saved = try loadDraft(id)
        generationID = nil
        draft = Self.restored(saved)
        focusedPhotoID = saved.photos.first?.id
        message = nil
    }
}
