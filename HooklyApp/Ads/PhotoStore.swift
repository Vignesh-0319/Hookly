import ImageIO
import SwiftUI

actor PhotoStore {
    static let shared = PhotoStore()

    private func url(_ name: String) throws -> URL {
        guard UUID(uuidString: name) != nil else { throw CocoaError(.fileReadInvalidFileName) }
        let folder = URL.applicationSupportDirectory.appending(path: "AdPhotos", directoryHint: .isDirectory)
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

    func discard(_ names: Set<String>) {
        for name in names { try? FileManager.default.removeItem(at: url(name)) }
    }
}

struct PhotoView: View {
    let path: String
    @State private var image: UIImage?
    @State private var failed = false

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFit()
            } else if failed {
                Label("Photo unavailable", systemImage: "photo")
            } else {
                ProgressView()
            }
        }.frame(maxWidth: .infinity).task(id: path) {
            failed = false
            image = nil
            let data = try? await PhotoStore.shared.load(path)
            guard !Task.isCancelled else { return }
            image = data.flatMap { UIImage(data: $0) }
            failed = image == nil
        }
    }
}
