import Photos
import SwiftUI

/// Only the selected asset is copied into draft storage. The grid uses small PhotoKit thumbnails.
@MainActor @Observable
final class DeviceRecents: NSObject, PHPhotoLibraryChangeObserver {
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

struct DeviceThumbnail: View {
  let asset: PHAsset
  @State private var image: UIImage?
  @State private var failed = false
  var body: some View {
    Color(uiColor: .secondarySystemFill).aspectRatio(1, contentMode: .fit)
      .overlay {
        if let image {
          Image(uiImage: image).resizable().scaledToFill()
        } else if failed {
          Image(systemName: "icloud.and.arrow.down")
        } else {
          ProgressView()
        }
      }.clipped()
      .task(id: asset.localIdentifier) {
        image = nil
        failed = false
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true
        let (stream, continuation) = AsyncStream<UIImage>.makeStream(
          bufferingPolicy: .bufferingNewest(1))
        let manager = PHImageManager.default()
        let request = manager.requestImage(
          for: asset, targetSize: CGSize(width: 360, height: 360), contentMode: .aspectFill,
          options: options
        ) { result, info in
          if let result { continuation.yield(result) }
          if info?[PHImageResultIsDegradedKey] as? Bool != true || result == nil {
            continuation.finish()
          }
        }
        defer { manager.cancelImageRequest(request) }
        for await result in stream {
          guard !Task.isCancelled else { return }
          image = result
        }
        if !Task.isCancelled { failed = image == nil }
      }
  }
}
