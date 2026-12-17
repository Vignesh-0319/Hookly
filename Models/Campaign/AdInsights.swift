import Foundation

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
    let reach: Int?
    let linkClicks: Int
    let conversationsStarted: Int?
    var costPerConversationMinor: Double? {
        guard let conversationsStarted, conversationsStarted > 0 else { return nil }
        return Double(spendMinor) / Double(conversationsStarted)
    }
    let spendMinor: Int
    let currencyCode: String
    let fetchedAt: Date

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            subject: values.decode(InsightsSubject.self, forKey: .subject),
            periodStart: values.decode(Date.self, forKey: .periodStart),
            periodEnd: values.decode(Date.self, forKey: .periodEnd),
            impressions: values.decode(Int.self, forKey: .impressions),
            reach: values.decodeIfPresent(Int.self, forKey: .reach),
            linkClicks: values.decode(Int.self, forKey: .linkClicks),
            conversationsStarted: values.decodeIfPresent(Int.self, forKey: .conversationsStarted),
            spendMinor: values.decode(Int.self, forKey: .spendMinor),
            currencyCode: values.decode(String.self, forKey: .currencyCode),
            fetchedAt: values.decode(Date.self, forKey: .fetchedAt)
        )
    }

    var linkClickThroughRatePercent: Double? {
        guard impressions > 0 else { return nil }
        return Double(linkClicks) / Double(impressions) * 100
    }

    init(subject: InsightsSubject, periodStart: Date, periodEnd: Date,
         impressions: Int, reach: Int? = nil, linkClicks: Int, conversationsStarted: Int? = nil, spendMinor: Int,
         currencyCode: String, fetchedAt: Date = Date()) throws {
        guard periodEnd > periodStart else { throw ReportError.invalidPeriod }
        guard impressions >= 0, (reach ?? 0) >= 0, linkClicks >= 0, (conversationsStarted ?? 0) >= 0, spendMinor >= 0 else {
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
        self.conversationsStarted = conversationsStarted
        self.spendMinor = spendMinor
        self.currencyCode = currency.uppercased()
        self.fetchedAt = fetchedAt
    }
}
