import Foundation
import Observation

@MainActor @Observable
final class VideoEditorViewModel {
    private let composer: AdComposerViewModel

    init(composer: AdComposerViewModel) {
        self.composer = composer
    }

    var settings: VideoSettings {
        get { composer.draft.videoSettings ?? VideoSettings() }
        set { composer.draft.videoSettings = newValue }
    }

    func beginRender() -> UUID {
        settings.beginRender()
    }

    func finishRender(requestID: UUID, reference: String?) {
        // A late callback must not create settings on a newly opened draft.
        guard composer.draft.videoSettings?.renderState == .rendering(requestID: requestID) else { return }
        composer.draft.videoSettings?.finishRender(requestID: requestID, videoReference: reference)
    }
}
