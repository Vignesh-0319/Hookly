import Foundation

// Keep the reporting level with the ID so results stay tied to the right tab.
enum InsightsSubject: Codable, Hashable {
    case campaign(UUID)
    case adSet(UUID)
    case ad(UUID)
}

struct AdInsights: Codable, Equatable {
    enum ReportError: Error {
        case invalidPeriod
        case negativeMetric
        case missingCurrency
    }

    let subject: InsightsSubject
    let periodStart: Date
    let periodEnd: Date
    let impressions: Int
    let reach: Int? // Use the provider's reach for this subject and period.
    let linkClicks: Int
    let spendMinor: Int
    let currencyCode: String
    let fetchedAt: Date

    // A report with no impressions has no click-through rate.
    var linkClickThroughRatePercent: Double? {
        guard impressions > 0 else { return nil }
        return Double(linkClicks) / Double(impressions) * 100
    }

    // The caller resolves reporting boundaries in the ad account's time zone.
    init(subject: InsightsSubject, periodStart: Date, periodEnd: Date,
         impressions: Int, reach: Int? = nil, linkClicks: Int, spendMinor: Int,
         currencyCode: String, fetchedAt: Date = Date()) throws {
        guard periodEnd > periodStart else { throw ReportError.invalidPeriod }
        guard impressions >= 0, (reach ?? 0) >= 0, linkClicks >= 0, spendMinor >= 0 else {
            throw ReportError.negativeMetric
        }
        let currency = currencyCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !currency.isEmpty else { throw ReportError.missingCurrency }

        self.subject = subject
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        self.impressions = impressions
        self.reach = reach
        self.linkClicks = linkClicks
        self.spendMinor = spendMinor
        self.currencyCode = currency.uppercased()
        self.fetchedAt = fetchedAt
    }
}
