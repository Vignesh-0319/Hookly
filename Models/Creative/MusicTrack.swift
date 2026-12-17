import Foundation

struct MusicTrack: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let provider: String
    var previewURL: URL?
    let audioRef: String
    let attribution: String?
    var subtitle: String? = nil
}
