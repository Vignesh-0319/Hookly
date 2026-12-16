import ImageIO
import SwiftUI
import Vision

actor PhotoStore {
  static let shared = PhotoStore()

  private func url(_ name: String) throws -> URL {
    guard UUID(uuidString: name) != nil else { throw CocoaError(.fileReadInvalidFileName) }
    let folder = URL.applicationSupportDirectory.appending(
      path: "AdPhotos", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder.appending(path: name + ".jpg")
  }

  func store(_ data: Data) throws -> String {
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: 2048,
    ]
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
      let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
      let jpeg = UIImage(cgImage: image).jpegData(compressionQuality: 0.9)
    else { throw CocoaError(.fileReadCorruptFile) }
    let name = UUID().uuidString
    try jpeg.write(to: url(name), options: .atomic)
    return name
  }

  func load(_ name: String) throws -> Data { try Data(contentsOf: url(name)) }

  private let masks = NSCache<NSString, NSData>()

  func foreground(_ name: String) throws -> Data {
    if let cached = masks.object(forKey: name as NSString) { return cached as Data }
    let data = try load(name)
    let isolated = UIImage(data: data).flatMap { Self.whiteCutout($0) }
    let output = isolated?.pngData() ?? (try? visionCutout(data)) ?? data
    masks.countLimit = 4
    masks.setObject(output as NSData, forKey: name as NSString)
    return output
  }

  static func whiteCutout(_ original: UIImage) -> UIImage? {
    guard let source = original.cgImage else { return nil }
    let w = source.width
    let h = source.height
    guard
      let context = CGContext(
        data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
      let buffer = context.data
    else { return nil }
    context.draw(source, in: CGRect(x: 0, y: 0, width: w, height: h))
    let bytes = UnsafeMutableBufferPointer(
      start: buffer.assumingMemoryBound(to: UInt8.self), count: w * h * 4)
    guard WhiteBackdrop.clear(bytes, width: w, height: h), let image = context.makeImage() else {
      return nil
    }
    return UIImage(cgImage: image)
  }

  private func visionCutout(_ data: Data) throws -> Data {
    let handler = VNImageRequestHandler(data: data)
    let request = VNGenerateForegroundInstanceMaskRequest()
    try handler.perform([request])
    guard let mask = request.results?.first, !mask.allInstances.isEmpty else { return data }
    let buffer = try mask.generateMaskedImage(
      ofInstances: mask.allInstances, from: handler, croppedToInstancesExtent: false)
    let ci = CIImage(cvPixelBuffer: buffer)
    guard let cg = CIContext().createCGImage(ci, from: ci.extent),
      let png = UIImage(cgImage: cg).pngData()
    else { return data }
    return png
  }

  func discard(_ names: Set<String>) {
    for name in names { try? FileManager.default.removeItem(at: url(name)) }
  }
}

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
      if cutout { data = try? await PhotoStore.shared.foreground(path) }
      if data == nil { data = try? await PhotoStore.shared.load(path) }
      guard !Task.isCancelled else { return }
      image = data.flatMap { UIImage(data: $0) }
      failed = image == nil
    }
  }
}

// For catalog shots on white, only clear near-white pixels connected to the edges.
// Preserve enclosed white labels and reject images without a consistent white border.
enum WhiteBackdrop {
  static func clear(_ pixels: UnsafeMutableBufferPointer<UInt8>, width: Int, height: Int) -> Bool {
    let count = width * height
    guard width > 2, height > 2, pixels.count == count * 4 else { return false }
    func white(_ p: Int) -> Bool {
      let i = p * 4
      return pixels[i + 3] != 0 && min(pixels[i], pixels[i + 1], pixels[i + 2]) >= 240
    }
    var border: [Int] = []
    for x in 0..<width {
      border.append(x)
      border.append(count - width + x)
    }
    for y in 1..<(height - 1) {
      border.append(y * width)
      border.append((y + 1) * width - 1)
    }
    guard border.filter(white).count * 100 >= border.count * 95 else { return false }
    var stack: [Int] = []
    func visit(_ p: Int) {
      guard white(p) else { return }
      let i = p * 4
      for j in i..<(i + 4) { pixels[j] = 0 }
      stack.append(p)
    }
    border.forEach(visit)
    var removed = 0
    while let p = stack.popLast() {
      removed += 1
      if p >= width { visit(p - width) }
      if p < count - width { visit(p + width) }
      if p % width > 0 { visit(p - 1) }
      if p % width < width - 1 { visit(p + 1) }
    }
    return removed * 100 < count * 99
  }
}
