import Foundation
import Testing
@testable import Hookly

struct AdDraftTests {
    @Test func carouselKeepsOrderAndBackgroundsAfterSaving() throws {
        var draft = AdDraft(format: .carousel)
        let first = DraftPhoto(imagePath: "front")
        let second = DraftPhoto(imagePath: "back")
        try draft.add(first)
        try draft.add(second)
        let color = PhotoBackground(startRGB: 0x123456, endRGB: 0xabcdef)
        try draft.setBackground(color, for: second.id)
        try draft.applyBackgroundToAll(from: second.id)
        try draft.movePhoto(second.id, to: first.id)

        let encoded = try JSONEncoder().encode(draft)
        let restored = try JSONDecoder().decode(AdDraft.self, from: encoded)
        #expect(restored.photos.map(\.id) == [second.id, first.id])
        #expect(restored.photos.allSatisfy { $0.background == color })
        #expect(restored.isComplete(.photos))
        #expect(!restored.isComplete(.caption))
    }
}
