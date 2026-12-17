import Photos
import Observation

/// Only the selected asset is copied into draft storage. The grid uses small PhotoKit thumbnails.
@MainActor @Observable
final class PhotoLibraryService: NSObject, PHPhotoLibraryChangeObserver {
  private(set) var assets: [PHAsset] = []
  private(set) var status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
  private(set) var loading = true
  private var observing = false
  private var requesting = false

  func refresh() async {
    guard !requesting else { return }
    requesting = true
    defer {
      requesting = false
      loading = false
    }
    status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    if status == .notDetermined {
      status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
    }
    guard status == .authorized || status == .limited else {
      assets = []
      stop()
      return
    }
    guard !Task.isCancelled else { return }
    if !observing {
      PHPhotoLibrary.shared().register(self)
      observing = true
    }
    let options = PHFetchOptions()
    options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
    options.fetchLimit = 120
    let result = PHAsset.fetchAssets(with: .image, options: options)
    assets = (0..<result.count).map { result.object(at: $0) }
  }

  func stop() {
    if observing { PHPhotoLibrary.shared().unregisterChangeObserver(self) }
    observing = false
  }

  nonisolated func photoLibraryDidChange(_ changeInstance: PHChange) {
    Task { @MainActor [weak self] in
      guard let self, self.observing else { return }
      await self.refresh()
    }
  }

  func data(for asset: PHAsset) async throws -> Data {
    let options = PHImageRequestOptions()
    options.deliveryMode = .highQualityFormat
    options.version = .current
    options.isNetworkAccessAllowed = true
    return try await withCheckedThrowingContinuation { continuation in
      PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) {
        data, _, _, info in
        if let data {
          continuation.resume(returning: data)
        } else {
          continuation.resume(
            throwing: info?[PHImageErrorKey] as? Error ?? CocoaError(.fileReadUnknown))
        }
      }
    }
  }
}
