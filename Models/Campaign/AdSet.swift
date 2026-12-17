import Foundation

struct AdSet: Identifiable, Codable, Equatable {
    enum AgeRange: String, Codable { case adults18Plus, ages25To44, ages45Plus }
    enum Placements: String, Codable { case automatic, feeds, storiesAndReels }

    enum SetupError: Error { case unavailableAccount, missingLocation, invalidBudget, invalidSchedule }

    let id: UUID
    let campaignID: UUID
    var externalID: String?
    let location: String
    let ageRange: AgeRange
    let placements: Placements
    let dailyBudgetPaise: Int
    let startsAt: Date
    let endsAt: Date

    init(campaign: Campaign, account: AdAccount, location: String, ageRange: AgeRange,
         placements: Placements, dailyBudgetPaise: Int, startsAt: Date, endsAt: Date) throws {
        guard campaign.adAccountID == account.id, account.isSelectable else { throw SetupError.unavailableAccount }
        try self.init(id: UUID(), campaignID: campaign.id, location: location, ageRange: ageRange,
                      placements: placements, dailyBudgetPaise: dailyBudgetPaise, startsAt: startsAt, endsAt: endsAt)
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            id: values.decode(UUID.self, forKey: .id),
            campaignID: values.decode(UUID.self, forKey: .campaignID),
            location: values.decode(String.self, forKey: .location),
            ageRange: values.decode(AgeRange.self, forKey: .ageRange),
            placements: values.decode(Placements.self, forKey: .placements),
            dailyBudgetPaise: values.decode(Int.self, forKey: .dailyBudgetPaise),
            startsAt: values.decode(Date.self, forKey: .startsAt),
            endsAt: values.decode(Date.self, forKey: .endsAt)
        )
        externalID = try values.decodeIfPresent(String.self, forKey: .externalID)
    }

    private init(id: UUID, campaignID: UUID, location: String, ageRange: AgeRange,
                 placements: Placements, dailyBudgetPaise: Int, startsAt: Date, endsAt: Date) throws {
        let area = location.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !area.isEmpty else { throw SetupError.missingLocation }
        guard dailyBudgetPaise > 0 else { throw SetupError.invalidBudget }
        guard endsAt > startsAt else { throw SetupError.invalidSchedule }

        self.id = id
        self.campaignID = campaignID
        self.location = area
        self.ageRange = ageRange
        self.placements = placements
        self.dailyBudgetPaise = dailyBudgetPaise
        self.startsAt = startsAt
        self.endsAt = endsAt
    }
}
