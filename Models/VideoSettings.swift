// Foundation provides UUID, used to identify an individual render request.
import Foundation

// A seller can choose one voice source. Each choice carries its own identifier.
enum VoiceSource: Codable, Equatable {
    case generated(voiceID: String)       // A voice from Hookly's voice picker.
    case recorded(audioReference: String) // A saved recording that can be reopened.
}

// Keep each result together with the state in which it makes sense.
enum RenderState: Codable, Equatable {
    case idle                         // The current choices still need a render.
    case rendering(requestID: UUID)   // A specific render is in progress.
    case ready(videoReference: String) // The finished video can be located here.
    case failed                       // The seller can retry with the same choices.
}

// One dynamic video's editable choices. Codable supports saving and reopening them.
struct VideoSettings: Codable, Equatable {
    var script: String = "" {
        didSet { if script != oldValue { renderState = .idle } }
    }
    var voice: VoiceSource? = nil {
        didSet { if voice != oldValue { renderState = .idle } }
    }
    var musicTrackID: String? = nil {
        didSet { if musicTrackID != oldValue { renderState = .idle } }
    }

    // The three observers above discard an outdated result when a choice changes.
    // Only the model can update the state, so a result belongs to its request.
    private(set) var renderState: RenderState = .idle

    // Read the finished video's reference if the current choices have a ready result.
    var renderedVideoRef: String? {
        guard case .ready(let reference) = renderState else { return nil }
        return reference
    }

    // Start with an empty script, optional audio choices, and an idle renderer.
    init() {}

    // The caller keeps this ID and returns it when its rendering job finishes.
    mutating func beginRender() -> UUID {
        let requestID = UUID()
        renderState = .rendering(requestID: requestID)
        return requestID
    }

    // Ignore late callbacks after an edit or retry. A missing result means failure.
    mutating func finishRender(requestID: UUID, videoReference: String?) {
        guard renderState == .rendering(requestID: requestID) else { return }
        if let reference = videoReference, !reference.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            renderState = .ready(videoReference: reference)
        } else {
            renderState = .failed
        }
    }
}
