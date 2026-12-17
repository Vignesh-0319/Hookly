import Foundation

struct CampaignRecord: Codable {
    enum Status: CaseIterable { case paused, inReview, active, failed }
    enum Action { case activate, approveDemoReview, pause, retry }
    enum ActionError: Error { case campaignMissing, invalidTransition }

    private let reviewedDraft: Data
    var draft: AdDraft? { try? restoreDraft() }
    var campaign: Campaign
    let adSet: AdSet
    let creative: CreativeSnapshot
    let payment: Payment
    var ad: PublishedAd?

    init(draft: AdDraft, campaign: Campaign, adSet: AdSet, creative: CreativeSnapshot, payment: Payment) throws {
        reviewedDraft = try Self.snapshot(draft)
        self.campaign = campaign
        self.adSet = adSet
        self.creative = creative
        self.payment = payment
    }

    // Keep the sorted encoding used by previously paid drafts.
    private static func snapshot(_ draft: AdDraft) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try encoder.encode(draft)
    }

    func restoreDraft() throws -> AdDraft {
        try JSONDecoder().decode(AdDraft.self, from: reviewedDraft)
    }

    func matches(_ draft: AdDraft) throws -> Bool {
        try Self.snapshot(draft) == reviewedDraft
    }

    var managementStatus: Status {
        if campaign.status == .failed || ad?.reviewStatus == .rejected { return .failed }
        if ad?.deliveryStatus == .delivering { return .active }
        if ad?.reviewStatus == .pending { return .inReview }
        return .paused
    }
}
