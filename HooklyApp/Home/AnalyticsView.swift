import Charts
import SwiftUI

struct AnalyticsView: View {
    @State private var sample = try? AnalyticsViewModel.sample()
    @State private var expanded = false

    var body: some View {
        if let sample {
            VStack(alignment: .leading, spacing: 18) {
                Button {
                    withAnimation { expanded.toggle() }
                } label: {
                    HStack {
                        Text("Analytics").font(.headline)
                        Spacer()
                        Image(systemName: expanded ? "chevron.up" : "chevron.down")
                    }.frame(minHeight: 34).contentShape(Rectangle())
                }
                Text("Last 7 days · Sample data").font(.caption).foregroundStyle(.secondary)
                LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 14) {
                    metric("Impressions", sample.totalImpressions.formatted())
                    metric("Reach", sample.accountReach?.formatted() ?? "—")
                    metric("Link clicks", sample.totalClicks.formatted())
                    metric(
                        "CTR",
                        (sample.clickThroughRatePercent ?? 0).formatted(.number.precision(.fractionLength(2)))
                            + "%")
                }
                if expanded { details(sample) }
            }.card()
        } else {
            Text("Analytics unavailable").card()
        }
    }

    private func metric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading) {
            Text(value).font(.title2.bold())
            Text(label).font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func details(_ model: AnalyticsViewModel) -> some View {
        @Bindable var model = model
        return VStack(alignment: .leading, spacing: 16) {
            Divider()
            Text("Spent overview").font(.headline)
            HStack {
                metric("Amount spent", rupees(model.totalSpendMinor))
                metric("Cost per click", rupees(Int((model.costPerClickMinor ?? 0).rounded())))
            }
            Text("Link clicks over time").font(.headline)
            Chart(model.dailyClicks) { day in
                BarMark(x: .value("Day", day.date, unit: .day), y: .value("Clicks", day.clicks))
                    .foregroundStyle(.green.gradient).cornerRadius(4)
            }.frame(height: 150)
            Picker("Performance", selection: $model.selectedTab) {
                Text("Campaigns").tag(AnalyticsViewModel.Tab.campaigns)
                Text("Ad sets").tag(AnalyticsViewModel.Tab.adSets)
                Text("Ads").tag(AnalyticsViewModel.Tab.ads)
            }.pickerStyle(.segmented)
            ScrollView(.horizontal) {
                Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 12) {
                    GridRow {
                        Text("Name")
                        Text("Clicks")
                        Text("Spend")
                        Text("Impressions")
                        Text("Reach")
                    }.bold()
                    ForEach(model.rows) { row in
                        GridRow {
                            Text(row.name)
                            Text(row.insights.linkClicks.formatted())
                            Text(rupees(row.insights.spendMinor))
                            Text(row.insights.impressions.formatted())
                            Text(row.insights.reach?.formatted() ?? "—")
                        }
                    }
                }.font(.footnote).padding(.bottom, 8)
            }
        }
    }
}

func rupees(_ paise: Int) -> String {
    (Decimal(paise) / 100).formatted(.currency(code: "INR").locale(Locale(identifier: "en_IN")))
}
