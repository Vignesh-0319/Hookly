import Foundation

struct FacebookPage: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let imageURL: URL?

    init(id: String, name: String, imageURL: URL? = nil) {
        self.id = id
        self.name = name
        self.imageURL = imageURL
    }
}
