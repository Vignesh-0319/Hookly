import Foundation
import Observation

@MainActor @Observable
final class AnalyticsViewModel {
    enum Tab: CaseIterable { case campaigns, adSets, ads }

    struct Row: Identifiable {
        let name: String
        let delivery: DeliveryStatus
        let insights: AdInsights
        var id: InsightsSubject { insights.subject }
        var costPerClickMinor: Double? {
            guard insights.linkClicks > 0 else { return nil }
            return Double(insights.spendMinor) / Double(insights.linkClicks)
        }
    }

    struct Day: Identifiable {
        let date: Date
        let clicks: Int
        var id: Date { date }
    }

    var selectedTab = Tab.campaigns
    let accountReach: Int?
    let dailyClicks: [Day]
    private let allRows: [Row]

    init(rows: [Row], dailyClicks: [Day], accountReach: Int? = nil) {
        self.accountReach = accountReach
        allRows = rows
        self.dailyClicks = dailyClicks.sorted { $0.date < $1.date }
    }

    var rows: [Row] {
        allRows.filter { row in
            switch (selectedTab, row.id) {
            case (.campaigns, .campaign), (.adSets, .adSet), (.ads, .ad): true
            default: false
            }
        }
    }

    // Account totals use the campaign level once across all three tabs.
    private var campaigns: [Row] { allRows.filter { if case .campaign = $0.id { true } else { false } } }
    var totalClicks: Int { campaigns.reduce(0) { $0 + $1.insights.linkClicks } }
    var totalSpendMinor: Int { campaigns.reduce(0) { $0 + $1.insights.spendMinor } }
    var totalImpressions: Int { campaigns.reduce(0) { $0 + $1.insights.impressions } }
    var costPerClickMinor: Double? {
        guard totalClicks > 0 else { return nil }
        return Double(totalSpendMinor) / Double(totalClicks)
    }
    var clickThroughRatePercent: Double? {
        guard totalImpressions > 0 else { return nil }
        return 100 * Double(totalClicks) / Double(totalImpressions)
    }

    static func sample(endingOn date: Date = Date(), calendar: Calendar = .current) throws -> AnalyticsViewModel {
        let lastDay = calendar.startOfDay(for: date)
        let clicks = [70, 100, 80, 140, 115, 155, 180]
        let days = try clicks.enumerated().map { index, clicks in
            guard let day = calendar.date(byAdding: .day, value: index - 6, to: lastDay) else {
                throw AdInsights.ReportError.invalidPeriod
            }
            return Day(date: day, clicks: clicks)
        }
        guard let start = days.first?.date, let end = calendar.date(byAdding: .day, value: 1, to: lastDay) else {
            throw AdInsights.ReportError.invalidPeriod
        }
        func row(_ subject: InsightsSubject, _ name: String, _ clicks: Int, _ spend: Int,
                 _ impressions: Int, _ reach: Int) throws -> Row {
            let insights = try AdInsights(subject: subject, periodStart: start, periodEnd: end,
                                         impressions: impressions, reach: reach, linkClicks: clicks,
                                         spendMinor: spend, currencyCode: "INR")
            return Row(name: name, delivery: .delivering, insights: insights)
        }
        let rows = try [
            row(.campaign(UUID()), "Product launch", 620, 248000, 28400, 22100),
            row(.campaign(UUID()), "Retargeting", 220, 72000, 9800, 7300),
            row(.adSet(UUID()), "Broad audience", 420, 168000, 19200, 15000),
            row(.adSet(UUID()), "Interest audience", 200, 80000, 9200, 7100),
            row(.adSet(UUID()), "Website visitors", 220, 72000, 9800, 7300),
            row(.ad(UUID()), "Product video", 310, 124000, 14200, 11050),
            row(.ad(UUID()), "Product image", 310, 124000, 14200, 11050),
            row(.ad(UUID()), "Reminder video", 220, 72000, 9800, 7300)
        ]
        return AnalyticsViewModel(rows: rows, dailyClicks: days, accountReach: 29400)
    }
}
