import Foundation

extension AnalyticsViewModel {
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
