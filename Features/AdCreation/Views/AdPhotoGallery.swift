import Photos
import PhotosUI
import SwiftUI

struct AdPhotoGallery: View {
  // Keep imports and source identities when navigating back from the editor.
  @MainActor @Observable
  final class Session {
    var recent: [DraftPhoto]
    var sources: [String: DraftPhoto] = [:]
    var pendingAssets: [PHAsset] = []
    var importing = false

    init(photos: [DraftPhoto]) {
      recent = photos
    }

    var hasPendingImports: Bool { !pendingAssets.isEmpty }
  }

  let composer: AdComposerViewModel
  let session: Session
  @Binding var problem: String?
  @Environment(\.scenePhase) private var phase
  @State private var device = PhotoLibraryService()
  @State private var camera = CameraService()
  @State private var cameraState = CameraService.State.idle
  @State private var picks: [PhotosPickerItem] = []
  @State private var library = false
  @State private var showLimit = false

  private var draft: AdDraft { composer.draft }
  private var multi: Bool { draft.format == .carousel }
  private var dynamic: Bool { draft.format == .dynamicVideo }
  private var selectionCount: Int { draft.photos.count + session.pendingAssets.count }
  private var atCapacity: Bool { multi && selectionCount >= draft.format.photoLimit }
  private var cameraActive: Bool { phase == .active && !library && !device.loading }

  var body: some View {
    GeometryReader { geo in
      // Reserve space for two full rows on portrait phones. Smaller screens can scroll.
      let spacing: CGFloat = 4
      let toolbarHeight: CGFloat = 56
      let shutterHeight: CGFloat = 84
      let tile = (geo.size.width - 2 * spacing) / 3
      let available = geo.size.height - toolbarHeight - shutterHeight - 2 * tile - spacing
      let previewHeight = min(geo.size.width * 0.86, max(geo.size.height * 0.34, available))
      VStack(spacing: 0) {
        cameraPreview(height: previewHeight)
        toolbar.frame(height: toolbarHeight).disabled(session.hasPendingImports)
        photoGrid(spacing: spacing)
        shutter.frame(height: shutterHeight)
      }
    }
    .padding(.horizontal, 20)
    .task { await device.refresh() }
    .task(id: session.pendingAssets.first?.localIdentifier) {
      if let asset = session.pendingAssets.first { await importNext(asset) }
    }
    .onChange(of: phase) { _, newPhase in
      if newPhase == .active { Task { await device.refresh() } }
    }
    .onDisappear { device.stop() }
    .photosPicker(
      isPresented: $library, selection: $picks,
      maxSelectionCount: max(1, draft.format.photoLimit - selectionCount),
      selectionBehavior: .ordered, matching: .images, photoLibrary: .shared()
    )
    .onChange(of: picks) { _, items in
      guard !items.isEmpty else { return }
      session.importing = true
      Task { await importPickedPhotos(items) }
    }
  }

  private func cameraPreview(height: CGFloat) -> some View {
    CameraView(camera: camera)
      .frame(maxWidth: .infinity)
      .frame(height: height)
      .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
      .accessibilityLabel("Camera preview")
      .task(id: cameraActive) {
        guard cameraActive else {
          camera.stop()
          cameraState = .idle
          return
        }
        let state = await camera.start()
        if !Task.isCancelled { cameraState = state }
      }
      .onDisappear {
        camera.stop()
        cameraState = .idle
      }
  }

  private var toolbar: some View {
    HStack(spacing: 8) {
      Button(action: openLibrary) {
        HStack(spacing: 6) {
          Text("Recents").font(.title3.bold())
          Image(systemName: "chevron.down").font(.caption.bold())
        }.frame(minHeight: 44).contentShape(Rectangle())
      }.accessibilityLabel("Browse all photos")
      Spacer(minLength: 0)
      Button {
        toggleFormat(.dynamicVideo)
      } label: {
        Image(systemName: dynamic ? "play.rectangle.fill" : "play.rectangle")
          .foregroundStyle(dynamic ? Color.white : .ink)
          .frame(width: 36, height: 36)
          .background(dynamic ? Color.forest : .mintPanel, in: Circle())
          .frame(width: 44, height: 44).contentShape(Rectangle())
      }.accessibilityLabel("Dynamic video")
        .accessibilityAddTraits(dynamic ? .isSelected : [])
      Button {
        toggleFormat(.carousel)
      } label: {
        Label(
          multi ? "Select \(selectionCount)/\(draft.format.photoLimit)" : "Select",
          systemImage: "square.on.square"
        )
        .font(.subheadline.weight(.medium)).padding(.horizontal, 12).frame(height: 36)
        .foregroundStyle(multi ? Color.white : .ink).background(
          multi ? Color.forest : .mintPanel, in: Capsule())
      }
    }
  }

  private func photoGrid(spacing: CGFloat) -> some View {
    let sources = session.sources
    let devicePhotoIDs = Set(device.assets.compactMap { sources[$0.localIdentifier]?.id })
    let extraPhotos = session.recent.filter { !devicePhotoIDs.contains($0.id) }
    return ScrollView {
      if device.loading {
        ProgressView("Loading photos…").padding()
      } else if device.assets.isEmpty && session.recent.isEmpty {
        Text(
          device.status == .denied || device.status == .restricted
            ? "Photo access is off. Tap Recents to choose photos."
            : "No recent photos. Tap Recents to browse."
        )
        .font(.footnote).foregroundStyle(Color.adMuted).multilineTextAlignment(.center).padding(
          .vertical, 10)
      }
      LazyVGrid(
        columns: Array(repeating: GridItem(.flexible(), spacing: spacing), count: 3),
        spacing: spacing
      ) {
        ForEach(extraPhotos) { photo in
          let selected =
            (multi || !session.hasPendingImports) && draft.photos.contains { $0.id == photo.id }
          Button {
            select(photo)
          } label: {
            Color.clear.aspectRatio(1, contentMode: .fit).overlay {
              ProductArt(photo: photo, thumbnail: true)
            }
            .modifier(SelectionShade(selected: selected))
          }.buttonStyle(.plain).disabled(session.hasPendingImports).accessibilityLabel(
            ProductArt.index(photo.imagePath).map { ProductArt.names[$0] } ?? "Imported photo"
          )
          .accessibilityAddTraits(selected ? .isSelected : [])
        }
        ForEach(device.assets, id: \.localIdentifier) { asset in
          let pending = session.pendingAssets.contains {
            $0.localIdentifier == asset.localIdentifier
          }
          let selected = pending || ((multi || !session.hasPendingImports) && isSelected(asset))
          Button {
            choose(asset)
          } label: {
            DeviceThumbnail(asset: asset)
              .modifier(SelectionShade(selected: selected))
              .overlay { if pending { ProgressView().tint(.white).controlSize(.small) } }
          }.buttonStyle(.plain).accessibilityLabel("Device photo")
            .accessibilityAddTraits(selected ? .isSelected : [])
        }
      }
    }.scrollIndicators(.hidden).overlay(alignment: .bottom) {
      if showLimit {
        Text("You can select up to \(draft.format.photoLimit) photos.").font(.subheadline.bold())
          .padding().background(
            .regularMaterial, in: Capsule()
          )
          .task {
            try? await Task.sleep(for: .seconds(2))
            showLimit = false
          }
      }
    }
  }

  private var shutter: some View {
    Button(action: takePhoto) {
      Circle().fill(Color.forest).padding(7).overlay {
        Circle().strokeBorder(Color.forest, lineWidth: 3)
      }.frame(width: 60, height: 60)
    }
    .buttonStyle(.plain)
    .disabled(session.hasPendingImports || cameraState == .idle || cameraState == .unavailable)
    .opacity(cameraState == .ready ? 1 : 0.45)
    .accessibilityLabel("Take photo")
  }

  private func importPickedPhotos(_ items: [PhotosPickerItem]) async {
    defer {
      session.importing = false
      picks = []
    }
    for item in items {
      if let key = item.itemIdentifier, let existing = session.sources[key] {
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

  private func takePhoto() {
    guard !session.importing else { return }
    guard cameraState == .ready else {
      if cameraState == .denied {
        problem = "Allow camera access in Settings to take a photo, or choose one from Recents."
      }
      return
    }
    guard !atCapacity else {
      showLimit = true
      return
    }
    session.importing = true
    Task {
      defer { session.importing = false }
      guard let data = await camera.takePhoto() else {
        problem = "Couldn’t take a photo. Try again or choose one from Recents."
        return
      }
      await store(data)
    }
  }

  private func openLibrary() {
    if atCapacity { showLimit = true } else { library = true }
  }

  private func toggleFormat(_ format: AdFormat) {
    do {
      try composer.changeFormat(draft.format == format ? .singlePhoto : format)
    } catch {
      problem =
        format == .dynamicVideo
        ? "Select one photo for dynamic video."
        : "Remove extra selections to switch to a single photo."
    }
  }

  private func select(_ photo: DraftPhoto) {
    do {
      try composer.togglePhoto(photo)
    } catch AdDraft.EditError.photoLimit {
      showLimit = true
    } catch {
      problem = error.localizedDescription
    }
  }

  private func isSelected(_ asset: PHAsset) -> Bool {
    guard let photo = session.sources[asset.localIdentifier] else { return false }
    return draft.photos.contains { $0.id == photo.id }
  }

  // Show the shade immediately. Import one item at a time to keep tap order even for iCloud photos.
  private func choose(_ asset: PHAsset) {
    let key = asset.localIdentifier
    if let index = session.pendingAssets.firstIndex(where: { $0.localIdentifier == key }) {
      session.pendingAssets.remove(at: index)
      return
    }
    if !multi { session.pendingAssets.removeAll() }
    if let existing = session.sources[key], isSelected(asset) {
      select(existing)
      return
    }
    guard !atCapacity else {
      showLimit = true
      return
    }
    session.pendingAssets.append(asset)
  }

  private func importNext(_ asset: PHAsset) async {
    let key = asset.localIdentifier
    defer {
      if !Task.isCancelled, session.pendingAssets.first?.localIdentifier == key {
        session.pendingAssets.removeFirst()
      }
    }
    guard !Task.isCancelled, session.pendingAssets.first?.localIdentifier == key else { return }
    if let existing = session.sources[key] {
      select(existing)
      return
    }
    do {
      let data = try await device.data(for: asset)
      guard !Task.isCancelled, session.pendingAssets.first?.localIdentifier == key else { return }
      await store(data, source: key)
    } catch {
      if !Task.isCancelled {
        problem = "Couldn’t load this photo. Check your connection or choose another image."
      }
    }
  }

  private func store(_ data: Data, source: String? = nil) async {
    do {
      let path = try await PhotoStorageService.shared.store(data)
      if Task.isCancelled
        || (source != nil && !session.importing
          && session.pendingAssets.first?.localIdentifier != source)
      {
        await PhotoStorageService.shared.discard([path])
        return
      }
      let photo = DraftPhoto(imagePath: path)
      if let source { session.sources[source] = photo }
      session.recent.insert(photo, at: 0)
      select(photo)
    } catch { problem = "Couldn’t save this photo. Please try again." }
  }
}

private struct SelectionShade: ViewModifier {
  let selected: Bool

  func body(content: Content) -> some View {
    content
      .saturation(selected ? 0.08 : 1)
      .overlay {
        if selected { Color(white: 0.20).opacity(0.55).allowsHitTesting(false) }
      }
      .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
      .contentShape(Rectangle())
  }
}
