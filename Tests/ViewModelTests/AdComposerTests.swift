import Foundation
import Testing
@testable import Hookly

@MainActor
struct AdComposerTests {
    private func composer(_ format: AdFormat) -> AdComposerViewModel {
        AdComposerViewModel(
            draft: AdDraft(format: format), service: DemoCampaignService(),
            available: { false }, generate: { _ in "" }
        )
    }

    @Test(arguments: [AdFormat.singlePhoto, .dynamicVideo])
    func singleSelectionReplacesAndTogglesByPath(format: AdFormat) throws {
        let model = composer(format)
        let replacement = DraftPhoto(imagePath: "second")
        try model.togglePhoto(DraftPhoto(imagePath: "first"))
        try model.togglePhoto(replacement)
        #expect(model.draft.photos == [replacement])
        #expect(model.focusedPhotoID == replacement.id)

        try model.togglePhoto(DraftPhoto(imagePath: replacement.imagePath))
        #expect(model.draft.photos.isEmpty)
        #expect(model.focusedPhotoID == nil)
    }

    @Test func carouselEnforcesLimitAndAllowsReselection() throws {
        let model = composer(.carousel)
        let photos = (1...5).map { DraftPhoto(imagePath: "photo-\($0)") }
        for photo in photos.prefix(4) { try model.togglePhoto(photo) }

        #expect(throws: AdDraft.EditError.photoLimit) { try model.togglePhoto(photos[4]) }
        #expect(model.draft.photos == Array(photos.prefix(4)))
        #expect(model.focusedPhotoID == photos[3].id)
        try model.togglePhoto(photos[3])
        #expect(model.focusedPhotoID == photos[2].id)
        try model.togglePhoto(photos[4])
        #expect(model.draft.photos == [photos[0], photos[1], photos[2], photos[4]])
    }

    @Test func carouselMovesInBothDirectionsAndRejectsUnknownPhotos() throws {
        let model = composer(.carousel)
        let first = DraftPhoto(imagePath: "first")
        let second = DraftPhoto(imagePath: "second")
        let third = DraftPhoto(imagePath: "third")
        for photo in [first, second, third] { try model.add(photo) }

        #expect(model.movePhoto(first.id, to: third.id))
        #expect(model.draft.photos == [second, third, first])
        #expect(model.focusedPhotoID == first.id)
        #expect(model.movePhoto(third.id, to: second.id))
        #expect(model.draft.photos == [third, second, first])
        #expect(model.movePhoto(third.id, to: third.id))
        #expect(!model.movePhoto(UUID(), to: first.id))
        #expect(!model.movePhoto(first.id, to: UUID()))
        #expect(model.focusedPhotoID == third.id)
        #expect(model.draft.photos == [third, second, first])
    }
}
