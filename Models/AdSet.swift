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
        let area = location.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !area.isEmpty else { throw SetupError.missingLocation }
        guard dailyBudgetPaise > 0 else { throw SetupError.invalidBudget }
        guard endsAt > startsAt else { throw SetupError.invalidSchedule }

        id = UUID()
        campaignID = campaign.id
        self.location = area
        self.ageRange = ageRange
        self.placements = placements
        self.dailyBudgetPaise = dailyBudgetPaise
        self.startsAt = startsAt
        self.endsAt = endsAt
    }
}
