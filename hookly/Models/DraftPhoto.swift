import Foundation

struct PhotoBackground: Codable, Equatable {
    /// Packed 0xRRGGBB values in sRGB.
    var startRGB: UInt32
    var endRGB: UInt32
}

struct DraftPhoto: Identifiable, Codable, Equatable {
    let id: UUID
    /// Relative to the app's media directory.
    let imagePath: String
    fileprivate(set) var position: Int
    var background: PhotoBackground?

    init(id: UUID = UUID(), imagePath: String) {
        self.id = id
        self.imagePath = imagePath
        self.position = 0
    }

    mutating func assignPosition(_ value: Int) {
        position = value
    }
}
