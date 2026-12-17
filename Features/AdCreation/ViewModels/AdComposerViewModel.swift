import Foundation
import Observation

@MainActor @Observable
final class AdComposerViewModel {
    var draft: AdDraft
    var focusedPhotoID: UUID?
    private let service: DemoCampaignService

    init(draft: AdDraft, service: DemoCampaignService) {
        self.service = service
        self.draft = draft
        focusedPhotoID = draft.photos.first?.id

        // A saved draft can't resume an interrupted video render.
        if case .rendering = draft.videoSettings?.renderState {
            self.draft.videoSettings?.invalidateRender()
        }
    }

    func generateCaption() -> Bool {
        let name = draft.productName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return false }
        draft.caption = CaptionService.generate(for: name)
        return true
    }

    func save() throws {
        try service.saveDraft(draft)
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
}
