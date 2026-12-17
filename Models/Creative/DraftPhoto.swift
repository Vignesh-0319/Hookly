import Foundation

struct PhotoBackground: Codable, Equatable {
    var startRGB: Int
    var endRGB: Int
}

struct DraftPhoto: Identifiable, Codable, Equatable {
    let id: UUID
    let imagePath: String
    var background: PhotoBackground?

    init(id: UUID = UUID(), imagePath: String) {
        self.id = id
        self.imagePath = imagePath
    }
}
