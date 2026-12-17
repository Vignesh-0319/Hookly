import SwiftUI

struct PhotoView: View {
  let path: String
  var cutout = false
  @State private var image: UIImage?
  @State private var failed = false

  var body: some View {
    Group {
      if let image {
        Image(uiImage: image).resizable().aspectRatio(contentMode: cutout ? .fit : .fill)
      } else if failed {
        Label("Photo unavailable", systemImage: "photo")
      } else {
        ProgressView()
      }
    }.frame(maxWidth: .infinity, maxHeight: .infinity).clipped().task(
      id: path + (cutout ? "-mask" : "")
    ) {
      failed = false
      image = nil
      var data: Data?
      if cutout { data = try? await PhotoStorageService.shared.foreground(path) }
      if data == nil { data = try? await PhotoStorageService.shared.load(path) }
      guard !Task.isCancelled else { return }
      image = data.flatMap { UIImage(data: $0) }
      failed = image == nil
    }
  }
}
