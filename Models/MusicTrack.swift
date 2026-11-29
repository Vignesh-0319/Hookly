// Foundation provides URL, the type used for a preview link.
import Foundation

// One track in the shared music catalog. VideoSettings stores its id when selected.
// Identifiable lets the picker distinguish tracks, even if their titles match.
// Codable supports saving and loading catalog entries. Equatable compares their fields.
struct MusicTrack: Identifiable, Codable, Equatable {
    let id: String           // Stable catalog key, such as "demo:sunlit". Include the source when combining catalogs.
    let title: String        // Name displayed in the music picker.
    let provider: String     // Catalog or service supplying the track.
    var previewURL: URL?     // A sample link that can be refreshed. nil means no preview is available.
    let audioRef: String     // Reference the renderer uses to find the full audio.
    let attribution: String? // Credit text to carry into the ad when applicable.

    // Swift creates the initializer from the fields above.
}
