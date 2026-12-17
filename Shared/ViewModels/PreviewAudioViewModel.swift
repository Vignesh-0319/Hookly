import Foundation
import Observation

/// UI state belongs to each preview. The underlying audio session is shared by the app.
@MainActor @Observable
final class PreviewAudioViewModel {
  private static let engine = AudioService()
  private var playback: Task<Void, Never>?
  private var request: UUID?
  private(set) var playing = false
  var playbackError: String?

  func play(_ settings: VideoSettings) {
    if request != nil { stop() }
    let id = UUID()
    request = id
    playing = true
    playbackError = nil
    playback = Task {
      do {
        try await Self.engine.play(settings, id: id)
      } catch {
        guard request == id, !Task.isCancelled else { return }
        playing = false
        playbackError = "Couldn’t play this audio. Please try again."
      }
    }
  }

  func record() async throws -> UUID {
    if request != nil { stop() }
    let id = UUID()
    request = id
    try await Self.engine.record(id)
    guard request == id, !Task.isCancelled else {
      await Self.engine.stop(id, discarding: id)
      throw CancellationError()
    }
    return id
  }

  @discardableResult
  func stop(discarding capture: UUID? = nil) -> Task<Void, Never> {
    playback?.cancel()
    playback = nil
    playing = false
    playbackError = nil
    let id = request
    request = nil
    return Task { await Self.engine.stop(id, discarding: capture) }
  }
}
