import Foundation

struct CampaignReport: Identifiable {
    let campaign: Campaign
    let delivery: DeliveryStatus?
    let insights: AdInsights
    var id: UUID { campaign.id }
}
