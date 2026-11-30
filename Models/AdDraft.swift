import Foundation

enum AdFormat: String, Codable {
    case singlePhoto, carousel, dynamicVideo
}

enum AdDestination: Codable {
    case website(URL)
    case messaging(inboxID: String)

    var isValid: Bool {
        switch self {
        case .website(let url):
            return ["http", "https"].contains(url.scheme?.lowercased() ?? "") && !clean(url.host).isEmpty
        case .messaging(let id):
            return !clean(id).isEmpty
        }
    }
}

private func clean(_ value: String?) -> String {
    (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
}

struct AdDraft: Identifiable, Codable {
    enum EditError: Error { case photoLimit, duplicatePhoto, missingPhoto, incompatibleFormat }
    enum Requirement: CaseIterable {
        case photos, caption, destination, location, budgetAndDuration, pageAndAccount
    }

    let id: UUID
    private(set) var format: AdFormat
    private(set) var photos: [DraftPhoto] = []
    var caption = ""
    var destination: AdDestination?
    var location: String?
    var dailyBudgetPaise: Int?
    var durationDays: Int?
    var pageID: String?
    var adAccountID: String?
    var videoSettings: VideoSettings?

    init(id: UUID = UUID(), format: AdFormat = .singlePhoto) {
        self.id = id
        self.format = format
    }

    private func limit(for format: AdFormat) -> Int {
        format == .carousel ? 4 : 1
    }

    mutating func changeFormat(to newFormat: AdFormat) throws {
        guard photos.count <= limit(for: newFormat) else { throw EditError.incompatibleFormat }
        format = newFormat
    }

    mutating func add(_ photo: DraftPhoto) throws {
        guard !photos.contains(where: { $0.id == photo.id || $0.imagePath == photo.imagePath })
        else { throw EditError.duplicatePhoto }
        guard photos.count < limit(for: format) else { throw EditError.photoLimit }
        var appended = photo
        appended.assignPosition(photos.count)
        photos.append(appended)
    }

    mutating func remove(photoID: UUID) {
        photos.removeAll { $0.id == photoID }
        for index in photos.indices { photos[index].assignPosition(index) }
    }

    mutating func setBackground(_ background: PhotoBackground?, for photoID: UUID) throws {
        guard let index = photos.firstIndex(where: { $0.id == photoID }) else { throw EditError.missingPhoto }
        photos[index].background = background
    }

    mutating func applyBackgroundToAll(from photoID: UUID) throws {
        guard let source = photos.first(where: { $0.id == photoID }) else { throw EditError.missingPhoto }
        for index in photos.indices { photos[index].background = source.background }
    }

    func isComplete(_ requirement: Requirement) -> Bool {
        switch requirement {
        case .photos:
            let minimum = format == .carousel ? 2 : 1
            return (minimum...limit(for: format)).contains(photos.count)
                && photos.allSatisfy { !clean($0.imagePath).isEmpty }
        case .caption: return format != .carousel || !clean(caption).isEmpty
        case .destination: return destination?.isValid == true
        case .location: return !clean(location).isEmpty
        case .budgetAndDuration: return (dailyBudgetPaise ?? 0) > 0 && (durationDays ?? 0) > 0
        case .pageAndAccount: return !clean(pageID).isEmpty && !clean(adAccountID).isEmpty
        }
    }

    var canPreview: Bool { Requirement.allCases.allSatisfy(isComplete) }
}
