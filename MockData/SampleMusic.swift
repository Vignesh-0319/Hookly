import Foundation

extension MusicTrack {
    static let samples: [MusicTrack] = [
        sample("sunlit", "Sunlit", "Soft electronic"),
        sample("fresh-start", "Fresh start", "Warm pop"),
        sample("quiet-luxury", "Quiet luxury", "Minimal ambient")
    ]

    private static func sample(_ id: String, _ title: String, _ subtitle: String) -> MusicTrack {
        MusicTrack(id: id, title: title, provider: "Demo", audioRef: "demo-" + id,
                   attribution: nil, subtitle: subtitle)
    }
}
