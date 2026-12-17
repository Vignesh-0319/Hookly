/// Generates the same offline product caption used by the demo.
enum CaptionService {
    static func generate(for name: String) -> String {
        "A closer look at the \(name). See the details and shop online."
    }
}
