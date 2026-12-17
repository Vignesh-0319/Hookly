import SwiftUI

struct CreativeMedia: View {
  let draft: AdDraft
  var focus: Binding<UUID?>? = nil
  @State private var current: UUID?
  @State var audio = PreviewAudioViewModel()
  private var playing: Bool { audio.playing }
  var body: some View {
    ZStack {
      if let photo = draft.photos.first {
        if draft.photos.count == 1 {
          ProductArt(photo: photo).scaleEffect(playing ? 1.12 : 1)
            .animation(
              playing ? .easeInOut(duration: 4).repeatForever(autoreverses: true) : .default,
              value: playing)
          if draft.format == .dynamicVideo {
            Button {
              if playing {
                audio.stop()
              } else if let settings = draft.videoSettings {
                audio.play(settings)
              }
            } label: {
              Image(systemName: playing ? "pause.fill" : "play.fill").foregroundStyle(.white)
                .padding().background(.black.opacity(0.45), in: Circle())
            }.accessibilityLabel("Play or pause demo video")
          }
        } else {
          TabView(selection: focus ?? $current) {
            ForEach(draft.photos) { item in ProductArt(photo: item).tag(Optional(item.id)) }
          }.tabViewStyle(.page).onAppear { current = photo.id }
        }
      } else {
        Color.mintPanel.overlay { Text("Choose a photo") }
      }
    }.clipped()
      .onDisappear { audio.stop() }
      .alert(
        "Audio preview unavailable",
        isPresented: Binding(
          get: { audio.playbackError != nil }, set: { if !$0 { audio.playbackError = nil } }
        )
      ) {
        Button("OK") {}
      } message: {
        Text(audio.playbackError ?? "")
      }
  }
}
