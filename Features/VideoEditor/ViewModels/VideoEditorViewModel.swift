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

    let tracks = MusicTrack.samples
    var selectedTrack: MusicTrack? {
        get { tracks.first { $0.id == settings.musicTrackID } }
        set { settings.musicTrackID = newValue?.id }
    }

    enum Recording: Equatable { case idle, recording, review(String) }
    private var recordingDraft: UUID?
    private var recordingStep = Recording.idle
    var recording: Recording { recordingDraft == composer.draft.id ? recordingStep : .idle }

    func startRecording() {
        guard composer.draft.format == .dynamicVideo else { return }
        recordingDraft = composer.draft.id
        recordingStep = .recording
    }

    func stopRecording() {
        guard recording == .recording else { return }
        recordingStep = .review("demo-recording-" + UUID().uuidString)
    }

    func useRecording() {
        guard composer.draft.format == .dynamicVideo, case .review(let reference) = recording else { return }
        settings.voice = .recorded(audioReference: reference)
        cancelRecording()
    }

    func cancelRecording() {
        recordingDraft = nil
        recordingStep = .idle
    }

    private var replacement: (draftID: UUID, previous: String, applied: String)?
    var canUndoScript: Bool {
        guard let replacement else { return false }
        return composer.draft.format == .dynamicVideo && replacement.draftID == composer.draft.id
            && replacement.applied == settings.script
    }

    func applyInspiration(_ ad: InspirationAd) {
        if let previous = ad.applyScript(to: &composer.draft) {
            replacement = (composer.draft.id, previous, ad.suggestedCopy)
        }
    }

    func undoScriptReplacement() {
        guard canUndoScript, let replacement else { return }
        settings.script = replacement.previous
        self.replacement = nil
    }

    func finishDemoPreview() {
        let request = beginRender()
        finishRender(requestID: request, reference: "demo-preview-" + request.uuidString)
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
