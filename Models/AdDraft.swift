import Foundation

enum AdFormat: String, Codable {
    case singlePhoto, carousel, dynamicVideo

    var photoLimit: Int { self == .carousel ? 4 : 1 }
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
    private(set) var photos: [DraftPhoto] = [] {
        didSet { if photos != oldValue { videoSettings?.invalidateRender() } }
    }
    var productName = ""
    var caption = ""
    var destination: AdDestination?
    var location: String?
    var ageRange: AdSet.AgeRange = .adults18Plus
    var placements: AdSet.Placements = .automatic
    var dailyBudgetPaise: Int?
    var durationDays: Int?
    var pageID: String?
    var adAccountID = ""
    var videoSettings: VideoSettings?

    init(id: UUID = UUID(), format: AdFormat = .singlePhoto) {
        self.id = id
        self.format = format
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            id: values.decode(UUID.self, forKey: .id),
            format: values.decode(AdFormat.self, forKey: .format)
        )
        for photo in try values.decode([DraftPhoto].self, forKey: .photos) {
            try add(photo)
        }
        productName = try values.decodeIfPresent(String.self, forKey: .productName) ?? ""
        caption = try values.decode(String.self, forKey: .caption)
        destination = try values.decodeIfPresent(AdDestination.self, forKey: .destination)
        location = try values.decodeIfPresent(String.self, forKey: .location)
        ageRange = try values.decodeIfPresent(AdSet.AgeRange.self, forKey: .ageRange) ?? .adults18Plus
        placements = try values.decodeIfPresent(AdSet.Placements.self, forKey: .placements) ?? .automatic
        dailyBudgetPaise = try values.decodeIfPresent(Int.self, forKey: .dailyBudgetPaise)
        durationDays = try values.decodeIfPresent(Int.self, forKey: .durationDays)
        pageID = try values.decodeIfPresent(String.self, forKey: .pageID)
        adAccountID = try values.decodeIfPresent(String.self, forKey: .adAccountID) ?? ""
        videoSettings = try values.decodeIfPresent(VideoSettings.self, forKey: .videoSettings)
    }

    mutating func changeFormat(to newFormat: AdFormat) throws {
        guard photos.count <= newFormat.photoLimit else { throw EditError.incompatibleFormat }
        format = newFormat
    }

    mutating func add(_ photo: DraftPhoto) throws {
        guard !photos.contains(where: { $0.id == photo.id || $0.imagePath == photo.imagePath })
        else { throw EditError.duplicatePhoto }
        guard photos.count < format.photoLimit else { throw EditError.photoLimit }
        photos.append(photo)
    }

    mutating func movePhoto(_ photoID: UUID, to targetID: UUID) throws {
        guard let from = photos.firstIndex(where: { $0.id == photoID }),
              let to = photos.firstIndex(where: { $0.id == targetID })
        else { throw EditError.missingPhoto }
        guard from != to else { return }

        var reordered = photos
        let photo = reordered.remove(at: from)
        reordered.insert(photo, at: to)
        photos = reordered
    }

    mutating func makeCover(photoID: UUID) throws {
        guard let first = photos.first else { throw EditError.missingPhoto }
        try movePhoto(photoID, to: first.id)
    }

    mutating func remove(photoID: UUID) {
        photos.removeAll { $0.id == photoID }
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
            return (minimum...format.photoLimit).contains(photos.count)
                && photos.allSatisfy { !clean($0.imagePath).isEmpty }
        case .caption: return format != .carousel || !clean(caption).isEmpty
        case .destination: return destination?.isValid == true
        case .location: return !clean(location).isEmpty
        case .budgetAndDuration:
            guard let dailyBudgetPaise, let durationDays, dailyBudgetPaise > 0, durationDays > 0 else { return false }
            return !dailyBudgetPaise.multipliedReportingOverflow(by: durationDays).overflow
        case .pageAndAccount: return selectedAccount != nil
        }
    }

    var selectedAccount: AdAccount? {
        DemoAccountCatalog.selectableAccount(pageID: pageID, accountID: adAccountID)
    }

    var setupComplete: Bool { Requirement.allCases.allSatisfy(isComplete) }
    var canPreview: Bool {
        setupComplete && (format != .dynamicVideo || !clean(videoSettings?.renderedVideoRef).isEmpty)
    }
}
