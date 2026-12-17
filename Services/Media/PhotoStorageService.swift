import ImageIO
import UIKit
import Vision

actor PhotoStorageService {
  static let shared = PhotoStorageService()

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
