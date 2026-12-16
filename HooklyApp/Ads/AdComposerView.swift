import Photos
import PhotosUI
import SwiftUI

struct AdComposerView: View {
  enum Step { case gallery, edit, video, details }
  let service: DemoCampaignService
  let seller: UserProfile
  let finish: () -> Void
  @State private var composer: AdComposerViewModel
  @State private var video: VideoEditorViewModel
  @State private var step: Step
  @State private var picks: [PhotosPickerItem] = []
  @State private var cameraOpen = false
  @State private var library = false
  @State private var importing = false
  @State private var problem: String?
  @State private var preview = false
  @State private var discard = false
  @State private var recent: [DraftPhoto]
  @State private var device = DeviceRecents()
  @State private var sources: [String: DraftPhoto] = [:]
  @Environment(\.scenePhase) private var phase
  @State private var touched = false
  @Environment(\.dismiss) private var dismiss
  private let storedPaths: Set<String>
  @State private var importedPaths: Set<String> = []
  @State private var limit = false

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
    _recent = State(initialValue: draft.photos)
    _touched = State(initialValue: !fresh)
  }

  var draft: AdDraft { composer.draft }
  var multi: Bool { draft.format == .carousel }
  var dynamic: Bool { draft.format == .dynamicVideo }
  var focused: DraftPhoto? {
    draft.photos.first { $0.id == composer.focusedPhotoID } ?? draft.photos.first
  }
  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        HStack {
          AdBack(action: back)
          Spacer()
          if step == .gallery {
            Button("Next") {
              touched = true
              step = .edit
            }.font(.headline).foregroundStyle(.white)
              .frame(width: 83, height: 44).background(Color(rgb: 0x356449), in: Capsule())
              .disabled(!draft.isComplete(.photos)).opacity(draft.isComplete(.photos) ? 1 : 0.45)
          } else {
            Button("Cancel") { discard = true }
          }
        }.padding(.horizontal, 20).padding(.top, 6).padding(.bottom, 14)
        switch step {
        case .gallery:
          gallery
            .task { await device.refresh() }
            .onChange(of: phase) { _, newPhase in
              if newPhase == .active && step == .gallery { Task { await device.refresh() } }
            }
            .onDisappear { device.stop() }
        case .edit:
          Text("Edit ad").adTitle(30).padding(.horizontal, 20).padding(.bottom, 6)
          PhotoEditor(composer: composer) { step = .gallery }
          Button("Continue") { step = dynamic ? .video : .details }.buttonStyle(AdButton())
            .dockAction().disabled(!draft.isComplete(.photos))
        case .video:
          VideoTools(editor: video, composer: composer) { step = .details }
        case .details: details
        }
      }.adScreen().disabled(importing).overlay {
        if importing { ProgressView().padding().background(.regularMaterial, in: Circle()) }
      }
      .navigationDestination(isPresented: $preview) {
        AdPreviewView(draft: draft, service: service, finish: { close(saved: true) })
      }
      .confirmationDialog(
        "Discard unsaved changes?", isPresented: $discard, titleVisibility: .visible
      ) {
        Button("Discard changes", role: .destructive) { close(saved: false) }
        Button("Save draft") {
          do {
            try composer.save()
            close(saved: true)
          } catch { problem = error.localizedDescription }
        }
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
    .fullScreenCover(isPresented: $cameraOpen) {
      CameraView { data in
        cameraOpen = false
        if let data {
          importing = true
          Task {
            defer { importing = false }
            await store(data)
          }
        }
      }.ignoresSafeArea()
    }
    .photosPicker(
      isPresented: $library, selection: $picks,
      maxSelectionCount: multi ? max(1, 4 - draft.photos.count) : 1, selectionBehavior: .ordered,
      matching: .images
    )
    .onChange(of: picks) { _, items in
      guard !items.isEmpty else { return }
      importing = true
      Task {
        defer {
          importing = false
          picks = []
        }
        for item in items {
          if let key = item.itemIdentifier, let existing = sources[key] {
            if !draft.photos.contains(where: { $0.imagePath == existing.imagePath }) {
              select(existing)
            }
          } else if let data = try? await item.loadTransferable(type: Data.self) {
            await store(data, source: item.itemIdentifier)
          } else {
            problem = "Couldn’t import this photo."
          }
        }
      }
    }
  }

  var gallery: some View {
    GeometryReader { geo in
      VStack(spacing: 0) {
        ZStack(alignment: .topTrailing) {
          if let focused {
            ProductArt(photo: focused, camera: true)
          } else {
            Button(action: openLibrary) {
              Color.mintPanel.overlay {
                VStack(spacing: 10) {
                  Image(systemName: "photo.badge.plus").font(.largeTitle)
                  Text("Choose from Photos").font(.headline)
                }
              }
            }.buttonStyle(.plain)
          }
          Button {
            if draft.photos.count > 1 {
              problem = "Select one photo for dynamic video."
              return
            }
            try? composer.changeFormat(dynamic ? .singlePhoto : .dynamicVideo)
          } label: {
            Image(systemName: dynamic ? "play.rectangle.fill" : "play.rectangle")
              .foregroundStyle(dynamic ? Color.white : .forest)
              .frame(width: 36, height: 36).background(
                dynamic ? Color.forest : .white, in: Circle())
          }.padding(12).accessibilityLabel("Dynamic video")
        }.frame(height: min(geo.size.height * 0.44, geo.size.width * 0.856)).clipShape(
          RoundedRectangle(cornerRadius: 16))
        HStack {
          Button(action: openLibrary) {
            HStack(spacing: 6) {
              Text("Recents").font(.title3.bold())
              Image(systemName: "chevron.down").font(.caption.bold())
            }
          }.accessibilityLabel("Browse all photos")
          Spacer()
          Button {
            if multi && draft.photos.count > 1 {
              problem = "Remove extra selections to switch to a single photo."
              return
            }
            try? composer.changeFormat(multi ? .singlePhoto : .carousel)
          } label: {
            Label(
              multi ? "Select \(draft.photos.count)/4" : "Select", systemImage: "square.on.square"
            )
            .font(.subheadline.weight(.medium)).padding(.horizontal, 12).frame(height: 36)
            .foregroundStyle(multi ? Color.white : .ink).background(
              multi ? Color.forest : .mintPanel, in: Capsule())
          }
        }.frame(height: 57)
        ScrollView {
          if device.loading {
            ProgressView("Loading photos…").padding()
          } else if device.assets.isEmpty {
            VStack(spacing: 8) {
              Text(
                device.status == .denied || device.status == .restricted
                  ? "Photo access is off. You can still choose individual photos."
                  : "No recent photos available."
              )
              .font(.footnote).foregroundStyle(Color.adMuted).multilineTextAlignment(.center)
              Button("Choose from Photos", action: openLibrary).buttonStyle(
                AdButton.chip(expand: false))
            }.padding(.vertical, 10)
          }
          LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 3), spacing: 4
          ) {
            ForEach(
              recent.filter { photo in
                !device.assets.contains { sources[$0.localIdentifier]?.id == photo.id }
              }
            ) { photo in
              Button {
                select(photo)
              } label: {
                Color.clear.aspectRatio(1, contentMode: .fit).overlay {
                  ProductArt(photo: photo, thumbnail: true)
                }
                .overlay {
                  if draft.photos.contains(where: { $0.imagePath == photo.imagePath }) {
                    Color.black.opacity(0.26)
                  }
                }
                .clipShape(RoundedRectangle(cornerRadius: 8))
              }.accessibilityLabel(
                ProductArt.index(photo.imagePath).map { ProductArt.names[$0] } ?? "Imported photo")
            }
            ForEach(device.assets, id: \.localIdentifier) { asset in
              let selected =
                sources[asset.localIdentifier].map { entry in
                  draft.photos.contains(where: { $0.id == entry.id })
                } ?? false
              Button {
                choose(asset)
              } label: {
                DeviceThumbnail(asset: asset)
                  .overlay { if selected { Color.black.opacity(0.26) } }
                  .clipShape(RoundedRectangle(cornerRadius: 8))
              }.buttonStyle(.plain).accessibilityLabel("Device photo")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
            Button {
              openLibrary()
            } label: {
              Image(systemName: "photo.badge.plus").font(.title).frame(maxWidth: .infinity)
                .aspectRatio(1, contentMode: .fit).background(
                  Color.mintPanel, in: RoundedRectangle(cornerRadius: 8))
            }.accessibilityLabel("Choose from photos")
          }
        }.scrollIndicators(.hidden).overlay(alignment: .bottom) {
          if limit {
            Text("You can select up to 4 photos.").font(.subheadline.bold()).padding().background(
              .regularMaterial, in: Capsule()
            )
            .task {
              try? await Task.sleep(for: .seconds(2))
              limit = false
            }
          }
        }
        ZStack {
          Button {
            if multi && draft.photos.count == 4 {
              limit = true
            } else if UIImagePickerController.isSourceTypeAvailable(.camera) {
              cameraOpen = true
            } else {
              openLibrary()
            }
          } label: {
            Circle().fill(Color(rgb: 0x356449)).padding(7).overlay {
              Circle().strokeBorder(Color(rgb: 0x356449), lineWidth: 3)
            }.frame(width: 60, height: 60)
          }
          .accessibilityLabel("Take photo or choose from library")
          if let last = recent.first, importedPaths.contains(last.imagePath) {
            HStack {
              Spacer()
              Button {
                select(last)
              } label: {
                ProductArt(photo: last).frame(width: 58, height: 58).clipShape(
                  RoundedRectangle(cornerRadius: 10))
              }
            }
          }
        }.frame(height: 88)
      }
    }.padding(.horizontal, 20)
  }

  @ViewBuilder var details: some View {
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
                guard let raw = ids.first, let id = UUID(uuidString: raw),
                  draft.photos.contains(where: { $0.id == id })
                else { return false }
                var order = draft.photos.map(\.id)
                guard let from = order.firstIndex(of: id), let to = order.firstIndex(of: photo.id)
                else { return false }
                order.insert(order.remove(at: from), at: to)
                for key in order.reversed() { try? composer.makeCover(key) }
                composer.focusedPhotoID = id
                return true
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
        if dynamic { Button("Make dynamic video") { step = .video }.buttonStyle(AdButton.chip()) }
        VStack(alignment: .leading, spacing: 5) {
          Text("Caption").font(.footnote.weight(.semibold))
          TextField("Write your ad caption…", text: $composer.draft.caption, axis: .vertical)
            .lineLimit(3...8)
        }.card()
        SetupFields(composer: composer, seller: seller)
        if multi { Text("Caption is required for carousel ads.").font(.footnote) }
        Button("Save draft") {
          do {
            try composer.save()
            close(saved: true)
          } catch { problem = error.localizedDescription }
        }.buttonStyle(AdButton.secondary)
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

  func back() {
    switch step {
    case .gallery:
      if touched || !storedPaths.isEmpty || draft.videoSettings != nil || draft.destination != nil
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
  func openLibrary() {
    if multi && draft.photos.count == 4 { limit = true } else { library = true }
  }
  func select(_ photo: DraftPhoto) {
    touched = true
    if let existing = draft.photos.first(where: { $0.imagePath == photo.imagePath }) {
      if multi { composer.remove(existing.id) }
      return
    }
    if multi && draft.photos.count == 4 {
      limit = true
      return
    }
    if !multi, let first = draft.photos.first { composer.remove(first.id) }
    do { try composer.add(photo) } catch { problem = error.localizedDescription }
  }
  func choose(_ asset: PHAsset) {
    if let existing = sources[asset.localIdentifier] {
      select(existing)
      return
    }
    if multi && draft.photos.count == 4 {
      limit = true
      return
    }
    guard !importing else { return }
    importing = true
    Task {
      defer { importing = false }
      do {
        let data = try await device.data(for: asset)
        await store(data, source: asset.localIdentifier)
      } catch {
        problem = "Couldn’t load this photo. Check your connection or choose another image."
      }
    }
  }

  func store(_ data: Data, source: String? = nil) async {
    do {
      let path = try await PhotoStore.shared.store(data)
      importedPaths.insert(path)
      let photo = DraftPhoto(imagePath: path)
      if let source { sources[source] = photo }
      recent.insert(photo, at: 0)
      select(photo)
    } catch { problem = "Couldn’t save this photo. Please try again." }
  }
  func close(saved: Bool) {
    let retained = (try? service.loadDraft(draft.id))?.photos.map(\.imagePath)
    let unused = importedPaths.union(storedPaths).subtracting(retained.map(Set.init) ?? storedPaths)
    Task { await PhotoStore.shared.discard(unused) }
    if saved { finish() } else { dismiss() }
  }
}
