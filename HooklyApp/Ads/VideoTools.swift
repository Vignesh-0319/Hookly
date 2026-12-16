import AVFoundation
import SwiftUI

struct VideoTools: View {
  enum Tool: String, Identifiable {
    case script = "Edit your script"
    case voice = "Voice / video"
    case music = "Music"
    var id: Self { self }
  }
  let editor: VideoEditorViewModel
  let composer: AdComposerViewModel
  let done: () -> Void
  @State private var tool: Tool?
  @State private var previewAudio = AdAudio()
  private var voice: String {
    switch editor.settings.voice {
    case .recorded: "Your recording"
    case .generated(let id): id + " · " + (voiceChoices.first { $0.0 == id }?.1 ?? "")
    case nil: "Choose voice"
    }
  }
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 12) {
        Text("Make dynamic video").adTitle(28)
        CreativeMedia(draft: composer.draft, audio: previewAudio).aspectRatio(
          353 / 233.0, contentMode: .fit
        ).clipShape(
          RoundedRectangle(cornerRadius: 18))
        row(.script, "Voiceover script", editor.settings.script)
        if editor.canUndoScript {
          Button("Restore previous script") { editor.undoScriptReplacement() }.font(.footnote)
        }
        row(.voice, "Voice", voice)
        row(.music, "Music", editor.selectedTrack?.title ?? "No music")
        Text("Demo preview · Plays locally in Hookly").font(.caption).foregroundStyle(Color.adMuted)
      }.padding(.horizontal, 20)
    }
    Button("Done") {
      let request = editor.beginRender()
      editor.finishRender(requestID: request, reference: "demo-preview-" + request.uuidString)
      done()
    }.buttonStyle(AdButton()).dockAction()
      .sheet(item: $tool) { choice in VideoOptions(tool: choice, editor: editor) }
      .onAppear {
        if editor.settings.voice == nil {
          editor.settings.voice = .generated(voiceID: "Mira")
          editor.selectedTrack = editor.tracks.first
        }
        if editor.settings.script.isEmpty && !editor.canUndoScript {
          let name =
            composer.draft.photos.first.flatMap { ProductArt.index($0.imagePath) }.map {
              ProductArt.names[$0].lowercased()
            } ?? "product"
          editor.settings.script = "Meet the \(name)."
        }
      }
  }
  func row(_ key: Tool, _ title: String, _ value: String) -> some View {
    Button {
      previewAudio.stop()
      tool = key
    } label: {
      VStack(alignment: .leading, spacing: 4) {
        Text(title).font(.subheadline.bold())
        Text(value).font(.subheadline).foregroundStyle(Color.adMuted).lineLimit(2)
      }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 14).padding(
        .vertical, 10
      ).background(Color.panel, in: RoundedRectangle(cornerRadius: 14))
    }.buttonStyle(.plain)
  }
}

private let voiceChoices = [
  ("Mira", "Warm & friendly"), ("Arjun", "Clear & confident"), ("Nova", "Bright & energetic"),
]

private struct VideoOptions: View {
  let tool: VideoTools.Tool
  let editor: VideoEditorViewModel
  @Environment(\.dismiss) private var dismiss
  @State private var pending: VideoSettings
  @State private var audio = AdAudio()
  @State private var recording = false
  @State private var capture: UUID?
  @State private var review = false
  @State private var error: String?
  @State private var recordingTask: Task<Void, Never>?
  @FocusState private var focus: Bool

  init(tool: VideoTools.Tool, editor: VideoEditorViewModel) {
    self.tool = tool
    self.editor = editor
    _pending = State(initialValue: editor.settings)
  }

  var body: some View {
    VStack(spacing: 14) {
      HStack {
        Text(recording ? (review ? "Review recording" : "Record your voice") : tool.rawValue).font(
          .title2.bold())
        Spacer()
        Button("Cancel") { dismiss() }
      }
      if recording {
        Text(
          review
            ? "Your voiceover is ready."
            : capture == nil ? "Record a voiceover for this ad." : "Recording…"
        ).frame(maxWidth: .infinity, alignment: .leading)
        if let error { Text(error).foregroundStyle(.red) }
        if review, let capture {
          Button("Use recording") {
            pending.voice = .recorded(audioReference: capture.uuidString)
            self.capture = nil
            save()
          }.buttonStyle(AdButton())
          Button("Record again") {
            clear()
            start()
          }.buttonStyle(AdButton.secondary)
        } else {
          Button(capture == nil ? "Start recording" : "Stop recording") {
            if capture == nil {
              start()
            } else {
              finishRecording()
            }
          }.buttonStyle(AdButton()).disabled(recordingTask != nil)
        }
      } else {
        if tool == .script {
          Text("Write the words your audience will hear.").foregroundStyle(Color.adMuted)
          TextField("Script", text: $pending.script, axis: .vertical).lineLimit(4...7).focused(
            $focus
          ).card().onAppear { focus = true }
          Button("Meet the studio headphones.") { pending.script = "Meet the studio headphones." }
            .buttonStyle(AdButton.chip(expand: false))
        } else {
          ScrollView {
            VStack(spacing: 0) {
              if tool == .music {
                option("No music", "Voice only", pending.musicTrackID == nil) {
                  pending.musicTrackID = nil
                  audio.stop()
                }
                ForEach(editor.tracks) { track in
                  option(track.title, track.subtitle ?? "", pending.musicTrackID == track.id) {
                    pending.musicTrackID = track.id
                    var sample = pending
                    sample.voice = nil
                    audio.play(sample)
                  }
                }
              } else {
                ForEach(voiceChoices, id: \.0) { choice in
                  option(choice.0, choice.1, pending.voice == .generated(voiceID: choice.0)) {
                    pending.voice = .generated(voiceID: choice.0)
                    audio.play(pending)
                  }
                }
                option("Record your voice", "Original audio", false) {
                  audio.stop()
                  recording = true
                }
              }
            }.background(Color.panel, in: RoundedRectangle(cornerRadius: 16))
          }.frame(maxHeight: 270)
        }
        if let message = audio.playbackError { Text(message).foregroundStyle(.red) }
        Button(tool == .script ? "Save script" : "Save changes", action: save).buttonStyle(
          AdButton())
      }
      Spacer(minLength: 0)
    }.padding(20).padding(.top, 10).adScreen().presentationDetents([
      .height(recording ? 300 : 450), .large,
    ])
    .onDisappear { clear() }
  }
  func save() {
    editor.settings = pending
    dismiss()
  }
  func option(_ name: String, _ subtitle: String, _ selected: Bool, _ action: @escaping () -> Void)
    -> some View
  {
    Button(action: action) {
      HStack {
        VStack(alignment: .leading, spacing: 4) {
          Text(name).font(.headline)
          Text(subtitle).font(.footnote).foregroundStyle(Color.adMuted)
        }
        Spacer()
        if selected { Image(systemName: "checkmark") }
      }.padding(.horizontal, 16).frame(minHeight: 67).contentShape(Rectangle())
    }.buttonStyle(.plain)
  }

  private func start() {
    guard recordingTask == nil else { return }
    error = nil
    recordingTask = Task {
      defer { if !Task.isCancelled { recordingTask = nil } }
      let allowed = await AVAudioApplication.requestRecordPermission()
      guard !Task.isCancelled else { return }
      guard allowed else {
        error = "Enable microphone access in Settings."
        return
      }
      do {
        capture = try await audio.record()
      } catch {
        if !Task.isCancelled { self.error = "Couldn’t start recording." }
      }
    }
  }

  private func finishRecording() {
    let stopped = audio.stop()
    recordingTask = Task {
      await stopped.value
      guard !Task.isCancelled else { return }
      review = true
      recordingTask = nil
    }
  }

  private func clear() {
    recordingTask?.cancel()
    recordingTask = nil
    audio.stop(discarding: capture)
    capture = nil
    review = false
  }
}
