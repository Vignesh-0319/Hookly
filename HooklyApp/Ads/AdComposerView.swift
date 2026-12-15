import PhotosUI
import SwiftUI

struct AdComposerView: View {
    let service: DemoCampaignService
    let finish: () -> Void
    @State private var composer: AdComposerViewModel
    @State private var setup: AdSetupViewModel
    @State private var picks: [PhotosPickerItem] = []
    @State private var cameraOpen = false
    @State private var importing = false
    @State private var problem: String?
    @State private var preview: AdDraft?
    @State private var discard = false
    @Environment(\.dismiss) private var dismiss
    private let storedPaths: Set<String>
    @State private var importedPaths: Set<String> = []

    init(draft: AdDraft, seller: UserProfile, service: DemoCampaignService, finish: @escaping () -> Void) {
        self.service = service
        self.finish = finish
        storedPaths = Set(draft.photos.map(\.imagePath))
        _composer = State(
            initialValue: AdComposerViewModel(
                draft: draft, service: service,
                available: { false }, generate: { _ in "" }))
        let setup = AdSetupViewModel(draft: draft, profile: seller)
        if setup.budget.isEmpty { setup.budget = "500" }
        if setup.days.isEmpty { setup.days = "7" }
        _setup = State(initialValue: setup)
    }

    private var capacity: Int { (composer.draft.format == .carousel ? 4 : 1) - composer.draft.photos.count }

    var body: some View {
        NavigationStack {
            Form {
                media
                Section("Ad details") {
                    TextField("Ad name", text: $composer.draft.productName)
                    TextField("Caption", text: $composer.draft.caption, axis: .vertical).lineLimit(2...5)
                }
                SetupFields(setup: setup, draft: composer.draft)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollContentBackground(.hidden).background(Color.canvas)
            .navigationTitle("Create ad").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { discard = true } }
                ToolbarItem(placement: .confirmationAction) { Button("Save draft") { save() } }
            }
            .safeAreaInset(edge: .bottom) {
                Button("Preview ad") { preview = composer.draft }
                    .buttonStyle(PrimaryButton()).disabled(!composer.canPreview)
                    .padding().background(.regularMaterial)
            }
            .disabled(importing)
            .onChange(of: setup.inputs, initial: true) { setup.syncDraft(in: composer) }
            .navigationDestination(
                isPresented: Binding(get: { preview != nil }, set: { if !$0 { preview = nil } })
            ) {
                if let preview { AdPreviewView(draft: preview, service: service) { close(saved: true) } }
            }
            .confirmationDialog("Discard unsaved changes?", isPresented: $discard, titleVisibility: .visible) {
                Button("Discard changes", role: .destructive) { close(saved: false) }
                Button("Save draft") { save() }
            }
            .alert(
                "Check your ad", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })
            ) {
                Button("OK") {}
            } message: {
                Text(problem ?? "")
            }
        }
        .fullScreenCover(isPresented: $cameraOpen) {
            CameraView { photo in
                cameraOpen = false
                guard let photo else { return }
                importing = true
                Task {
                    defer { importing = false }
                    do { try await addPhoto(photo) } catch {
                        problem = "Couldn’t save this photo. Please try again."
                    }
                }
            }.ignoresSafeArea()
        }
    }

    private func close(saved: Bool) {
        let retained = (try? service.loadDraft(composer.draft.id))?.photos.map(\.imagePath)
        let unused = importedPaths.union(storedPaths).subtracting(retained.map(Set.init) ?? storedPaths)
        Task { await PhotoStore.shared.discard(unused) }
        if saved { finish() } else { dismiss() }
    }

    private var media: some View {
        Section("Product photos") {
            Picker(
                "Format",
                selection: Binding(
                    get: { composer.draft.format },
                    set: { format in
                        do { try composer.changeFormat(format) } catch {
                            problem = "Remove extra photos before switching to single photo."
                        }
                    })
            ) {
                Text("Single photo").tag(AdFormat.singlePhoto)
                Text("Carousel").tag(AdFormat.carousel)
            }.pickerStyle(.segmented)
            ForEach(composer.draft.photos) { photo in
                HStack {
                    PhotoView(path: photo.imagePath).frame(width: 84, height: 84)
                    if photo.id == composer.draft.photos.first?.id {
                        Text("Cover").font(.caption)
                    } else {
                        Button("Make cover") {
                            do { try composer.makeCover(photo.id) } catch { problem = "Photo missing." }
                        }
                    }
                    Spacer()
                    Button("Remove", systemImage: "minus.circle.fill", role: .destructive) {
                        composer.remove(photo.id)
                    }.labelStyle(.iconOnly)
                }.buttonStyle(.borderless)
            }
            if capacity > 0 {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button("Take photo", systemImage: "camera") { cameraOpen = true }
                }
                PhotosPicker(
                    selection: $picks, maxSelectionCount: capacity, selectionBehavior: .ordered, matching: .images
                ) {
                    Label("Choose from photos", systemImage: "photo.on.rectangle")
                }.onChange(of: picks) { _, items in
                    guard !items.isEmpty else { return }
                    importing = true
                    Task { await importPhotos(items) }
                }
            }
            if importing { ProgressView("Importing…") }
            if composer.draft.format == .carousel { Text("Choose 2–4 photos and add a caption.").font(.caption) }
        }
    }

    private func importPhotos(_ items: [PhotosPickerItem]) async {
        defer {
            importing = false
            picks = []
        }
        do {
            for item in items {
                guard let data = try await item.loadTransferable(type: Data.self) else {
                    throw CocoaError(.fileReadUnknown)
                }
                try await addPhoto(data)
            }
        } catch { problem = "Couldn’t import a photo. Choose another image." }
    }

    private func addPhoto(_ data: Data) async throws {
        let path = try await PhotoStore.shared.store(data)
        importedPaths.insert(path)
        try composer.add(DraftPhoto(imagePath: path))
    }

    private func save() {
        do {
            try composer.save()
            close(saved: true)
        } catch { problem = "Couldn’t save your draft. Try again." }
    }
}
