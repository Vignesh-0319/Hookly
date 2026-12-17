import Photos
import SwiftUI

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
