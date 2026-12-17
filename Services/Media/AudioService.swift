import AVFoundation

// Session activation, player and recorder calls can all block. Keep them on one
// dedicated queue, including implicit activation inside play() and record().
actor AudioService {
  private nonisolated let queue = DispatchSerialQueue(label: "Hookly.AdAudio", qos: .userInitiated)
  nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

  private var owner: UUID?
  private var speech: AVSpeechSynthesizer?
  private var player: AVAudioPlayer?
  private var music: AVAudioPlayer?
  private var recorder: AVAudioRecorder?

  private func url(_ id: UUID) -> URL {
    URL.applicationSupportDirectory.appendingPathComponent(id.uuidString + ".m4a")
  }

  func stop(_ id: UUID?, discarding capture: UUID?) {
    // A disappearing sheet must not stop a preview that started after it.
    if let owner, owner == id || owner == capture { reset() }
    if let capture { try? FileManager.default.removeItem(at: url(capture)) }
  }

  private func reset() {
    guard owner != nil else { return }
    dispatchPrecondition(condition: .onQueue(queue))
    speech?.stopSpeaking(at: .immediate)
    player?.stop()
    music?.stop()
    recorder?.stop()
    player = nil
    music = nil
    recorder = nil
    owner = nil
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }

  func record(_ id: UUID) throws {
    dispatchPrecondition(condition: .onQueue(queue))
    try Task.checkCancellation()
    reset()
    owner = id
    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playAndRecord, mode: .default, options: .defaultToSpeaker)
      try session.setActive(true)
      try FileManager.default.createDirectory(
        at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
      let input = try AVAudioRecorder(
        url: url(id),
        settings: [
          AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1,
        ])
      recorder = input
      try Task.checkCancellation()
      guard input.record() else { throw CocoaError(.fileWriteUnknown) }
    } catch {
      stop(id, discarding: id)
      throw error
    }
  }

  func play(_ settings: VideoSettings, id: UUID) throws {
    dispatchPrecondition(condition: .onQueue(queue))
    try Task.checkCancellation()
    reset()
    owner = id
    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playback)
      try session.setActive(true)
      if let track = settings.musicTrackID,
        let file = Bundle.main.url(forResource: track, withExtension: "wav")
      {
        let backing = try AVAudioPlayer(contentsOf: file)
        backing.volume = 0.22
        backing.numberOfLoops = -1
        music = backing
      }
      try Task.checkCancellation()
      if let music, !music.play() { throw AudioError.playbackFailed }
      switch settings.voice {
      case .recorded(let name):
        guard let recording = UUID(uuidString: name) else { throw AudioError.playbackFailed }
        let voice = try AVAudioPlayer(contentsOf: url(recording))
        player = voice
        guard voice.play() else { throw AudioError.playbackFailed }
      case .generated(let voiceID):
        let words = AVSpeechUtterance(string: settings.script)
        words.voice = AVSpeechSynthesisVoice(language: voiceID == "Nova" ? "en-US" : "en-IN")
        words.pitchMultiplier = voiceID == "Arjun" ? 0.8 : 1.08
        words.rate = voiceID == "Nova" ? 0.52 : 0.46
        if speech == nil { speech = AVSpeechSynthesizer() }
        speech?.speak(words)
      case nil: break
      }
    } catch {
      reset()
      throw error
    }
  }

  private enum AudioError: Error { case playbackFailed }
}
