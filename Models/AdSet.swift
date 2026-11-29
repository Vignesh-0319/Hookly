// Foundation provides UUID for identifiers and Date for schedule boundaries.
import Foundation

// One delivery plan within a campaign. Several ad sets can share a campaignID.
struct AdSet: Identifiable, Codable, Equatable {
    // These choices match the age and placement controls in Hookly.
    enum AgeRange: String, Codable { case adults18Plus, ages25To44, ages45Plus }
    enum Placements: String, Codable { case automatic, feeds, storiesAndReels }

    enum SetupError: Error { case unavailableAccount, missingLocation, invalidBudget, invalidSchedule }

    let id: UUID              // Hookly's stable ID for this delivery plan.
    let campaignID: UUID      // The campaign this plan belongs to.
    var externalID: String?   // Meta supplies this ID after creating the ad set.
    let location: String      // Audience area approved by the seller.
    let ageRange: AgeRange    // Which age group should see the ads.
    let placements: Placements // Where the ads may appear.
    let dailyBudgetPaise: Int // ₹500 per day is stored as 50000 paise.
    let startsAt: Date        // The moment delivery can begin.
    let endsAt: Date          // The moment delivery should end.

    // Capture the approved settings at launch so later draft edits are independent.
    init(campaign: Campaign, account: AdAccount, location: String, ageRange: AgeRange,
         placements: Placements, dailyBudgetPaise: Int, startsAt: Date, endsAt: Date) throws {
        // The account must belong to this campaign and support Hookly's INR budget.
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
