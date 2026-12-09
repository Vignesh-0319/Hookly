import Foundation

enum VoiceSource: Codable, Equatable {
    case generated(voiceID: String)
    case recorded(audioReference: String)
}

enum RenderState: Codable, Equatable {
    case idle
    case rendering(requestID: UUID)
    case ready(videoReference: String)
    case failed
}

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

    private(set) var renderState: RenderState = .idle

    var renderedVideoRef: String? {
        guard case .ready(let reference) = renderState else { return nil }
        return reference
    }

    init() {}

    mutating func invalidateRender() {
        renderState = .idle
    }

    mutating func beginRender() -> UUID {
        let requestID = UUID()
        renderState = .rendering(requestID: requestID)
        return requestID
    }

    mutating func finishRender(requestID: UUID, videoReference: String?) {
        guard renderState == .rendering(requestID: requestID) else { return }
        if let reference = videoReference, !reference.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            renderState = .ready(videoReference: reference)
        } else {
            renderState = .failed
        }
    }
}
