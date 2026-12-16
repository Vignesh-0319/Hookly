import SwiftUI

struct AdComposerView: View {
  enum Step { case gallery, edit, video, details }
  let service: DemoCampaignService
  let seller: UserProfile
  let finish: () -> Void
  @State private var composer: AdComposerViewModel
  @State private var video: VideoEditorViewModel
  @State private var step: Step
  @State private var gallery: AdPhotoGallery.Session
  @State private var problem: String?
  @State private var preview = false
  @State private var discard = false
  @Environment(\.dismiss) private var dismiss
  private let storedPaths: Set<String>

  init(
    draft: AdDraft, seller: UserProfile, service: DemoCampaignService, idea: InspirationAd? = nil,
    finish: @escaping () -> Void
  ) {
    self.service = service
    self.seller = seller
    self.finish = finish
    storedPaths = Set(draft.photos.map(\.imagePath))
    var input = draft
    let fresh = draft.photos.isEmpty
    if input.location == nil { input.location = "Across India" }
    let model = AdComposerViewModel(
      draft: input, service: service, available: { true },
      generate: { name in
        "A closer look at the \(name). See the details and shop online."
      })
    let editor = VideoEditorViewModel(composer: model)
    if let idea { editor.applyInspiration(idea) }
    _composer = State(initialValue: model)
    _video = State(initialValue: editor)
    _step = State(initialValue: fresh ? .gallery : idea == nil ? .details : .video)
    _gallery = State(initialValue: AdPhotoGallery.Session(photos: draft.photos))
  }

  private var draft: AdDraft { composer.draft }
  private var dynamic: Bool { draft.format == .dynamicVideo }

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        header
        switch step {
        case .gallery:
          AdPhotoGallery(composer: composer, session: gallery, problem: $problem)
        case .edit:
          Text("Edit ad").adTitle(30).padding(.horizontal, 20).padding(.bottom, 6)
          PhotoEditor(composer: composer) { step = .gallery }
          Button("Continue") { step = dynamic ? .video : .details }.buttonStyle(AdButton())
            .dockAction().disabled(!draft.isComplete(.photos))
        case .video:
          VideoTools(editor: video, composer: composer) { step = .details }
        case .details: details
        }
      }.adScreen().disabled(gallery.importing).overlay {
        if gallery.importing { ProgressView().padding().background(.regularMaterial, in: Circle()) }
      }
      .navigationDestination(isPresented: $preview) {
        AdPreviewView(draft: draft, service: service, finish: { close(saved: true) })
      }
      .confirmationDialog(
        "Discard unsaved changes?", isPresented: $discard, titleVisibility: .visible
      ) {
        Button("Discard changes", role: .destructive) { close(saved: false) }
        Button("Save draft", action: saveDraft)
      }
      .alert(
        "Check your ad",
        isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })
      ) {
        Button("OK") {}
      } message: {
        Text(problem ?? "")
      }
    }
  }

  private var header: some View {
    HStack {
      AdBack(action: back)
      Spacer()
      if step == .gallery {
        Button("Next") {
          composer.focusedPhotoID = draft.photos.first?.id
          step = .edit
        }.font(.headline).foregroundStyle(.white)
          .frame(width: 83, height: 44).background(Color(rgb: 0x356449), in: Capsule())
          .disabled(!draft.isComplete(.photos)).opacity(draft.isComplete(.photos) ? 1 : 0.45)
      } else {
        Button("Cancel") { discard = true }
      }
    }.disabled(gallery.hasPendingImports).padding(.horizontal, 20).padding(.top, 6).padding(
      .bottom, 14)
  }

  @ViewBuilder private var details: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 12) {
        Text("Ad details").adTitle(30)
        CreativeMedia(draft: draft, focus: $composer.focusedPhotoID).aspectRatio(
          353 / 233.0, contentMode: .fit
        ).clipShape(RoundedRectangle(cornerRadius: 18))
        HStack(spacing: 8) {
          ForEach(draft.photos) { photo in
            ProductArt(photo: photo).aspectRatio(82 / 63.0, contentMode: .fit)
              .clipShape(RoundedRectangle(cornerRadius: 9)).frame(maxWidth: 82)
              .onTapGesture { composer.focusedPhotoID = photo.id }
              .draggable(photo.id.uuidString)
              .dropDestination(for: String.self) { ids, _ in
                guard let raw = ids.first, let id = UUID(uuidString: raw) else { return false }
                return composer.movePhoto(id, to: photo.id)
              }
          }
        }
        VStack(alignment: .leading, spacing: 5) {
          Text("What is your product called?").font(.footnote.weight(.semibold))
          TextField("Enter product name", text: $composer.draft.productName)
        }.card()
        HStack {
          Button("Edit photos") { step = .edit }.buttonStyle(AdButton.chip(expand: false))
          Button("Generate caption") {
            if composer.canGenerate {
              Task { await composer.generateCaption() }
            } else {
              problem = "Enter a product name first."
            }
          }.buttonStyle(AdButton.chip(expand: false))
        }
        VStack(alignment: .leading, spacing: 5) {
          Text("Caption").font(.footnote.weight(.semibold))
          TextField("Write your ad caption…", text: $composer.draft.caption, axis: .vertical)
            .lineLimit(3...8)
        }.card()
        SetupFields(composer: composer, seller: seller)
        if draft.format == .carousel {
          Text("Caption is required for carousel ads.").font(.footnote)
        }
        Button("Save draft", action: saveDraft).buttonStyle(AdButton.secondary)
      }.padding(.horizontal, 20).padding(.bottom, 16)
    }
    VStack(spacing: 6) {
      Button("Preview Facebook ad") { preview = true }.buttonStyle(AdButton()).disabled(
        !composer.canPreview)
      if !composer.canPreview {
        Text("Complete the required fields to preview.").font(.caption).foregroundStyle(
          Color.adMuted)
      }
    }.padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 4)
  }

  private func back() {
    switch step {
    case .gallery:
      if !gallery.recent.isEmpty || draft.videoSettings != nil || draft.destination != nil
        || !draft.caption.isEmpty || !draft.productName.isEmpty
      {
        discard = true
      } else {
        close(saved: false)
      }
    case .edit: step = .gallery
    case .video: step = .edit
    case .details: step = dynamic ? .video : .edit
    }
  }

  private func saveDraft() {
    do {
      try composer.save()
      close(saved: true)
    } catch { problem = error.localizedDescription }
  }

  private func close(saved: Bool) {
    let retained = (try? service.loadDraft(draft.id))?.photos.map(\.imagePath)
    let unused = Set(gallery.recent.map(\.imagePath)).subtracting(
      retained.map(Set.init) ?? storedPaths)
    Task { await PhotoStore.shared.discard(unused) }
    if saved { finish() } else { dismiss() }
  }
}
