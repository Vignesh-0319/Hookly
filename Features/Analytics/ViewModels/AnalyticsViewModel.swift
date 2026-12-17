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
}
