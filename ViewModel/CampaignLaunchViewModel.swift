import Foundation
import Observation

struct CampaignReport: Identifiable {
    let campaign: Campaign
    let delivery: DeliveryStatus?
    let insights: AdInsights
    var id: UUID { campaign.id }
}

struct DemoLaunch {
    fileprivate let reviewedDraft: Data
    let campaign: Campaign
    let adSet: AdSet
    let creative: CreativeSnapshot
    let payment: Payment
    var ad: PublishedAd?
}

@MainActor
final class DemoCampaignService {
    enum Failure: LocalizedError {
        case invalidDraft, changedDraft, renderRequired, checkoutRequired, submissionFailed

        var errorDescription: String? {
            switch self {
            case .invalidDraft: return "Check the ad setup, budget and duration before checkout."
            case .changedDraft: return "This draft differs from the paid version. Open the paid version to retry, or use a new draft for the changes."
            case .renderRequired: return "Finish rendering the current video before checkout."
            case .checkoutRequired: return "Complete demo checkout before submitting."
            case .submissionFailed: return "Submission failed. Your demo payment is recorded. You can retry."
            }
        }
    }
    private var launches: [UUID: DemoLaunch] = [:]
    private let ownerID = UUID()
    var failNextSubmission = false

    private func snapshot(_ draft: AdDraft) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try encoder.encode(draft)
    }

    func launch(for draft: AdDraft) throws -> DemoLaunch? {
        guard let existing = launches[draft.id] else { return nil }
        guard try snapshot(draft) == existing.reviewedDraft else { throw Failure.changedDraft }
        return existing
    }

    func checkout(_ draft: AdDraft) throws -> DemoLaunch {
        if let existing = try launch(for: draft) { return existing }
        guard draft.canPreview, let budget = draft.dailyBudgetPaise, let days = draft.durationDays,
              let location = draft.location, let destination = draft.destination, let page = draft.pageID,
              AdSetupViewModel.pages.contains(where: { $0.id == page }),
              let account = AdSetupViewModel.accounts.first(where: { $0.id == draft.adAccountID && $0.isSelectable })
        else { throw Failure.invalidDraft }
        let (total, overflow) = budget.multipliedReportingOverflow(by: days)
        let start = Date()
        guard !overflow, let end = Calendar.current.date(byAdding: .day, value: days, to: start) else { throw Failure.invalidDraft }
        let campaign = Campaign(ownerID: ownerID, adAccountID: account.id,
                                name: draft.productName.isEmpty ? "Ad campaign" : draft.productName, objective: "Promote product")
        let adSet = try AdSet(campaign: campaign, account: account, location: location, ageRange: .adults18Plus,
                              placements: .automatic, dailyBudgetPaise: budget, startsAt: start, endsAt: end)
        let media: [String]
        if draft.format == .dynamicVideo {
            guard let rendered = draft.videoSettings?.renderedVideoRef,
                  !rendered.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw Failure.renderRequired
            }
            media = [rendered]
        } else {
            media = draft.photos.map(\.imagePath)
        }
        let creative = CreativeSnapshot(format: draft.format, caption: draft.caption, destination: destination,
                                        pageID: page, mediaReferences: media)
        var payment = try Payment(campaignID: campaign.id, amountMinor: total, currencyCode: account.currencyCode)
        try payment.recordSuccess(providerRef: "demo-" + payment.id.uuidString, paidAt: start)
        let result = DemoLaunch(reviewedDraft: try snapshot(draft), campaign: campaign, adSet: adSet, creative: creative, payment: payment)
        launches[draft.id] = result
        return result
    }

    func submit(_ draft: AdDraft) throws -> DemoLaunch {
        guard var result = try launch(for: draft) else { throw Failure.checkoutRequired }
        let id = draft.id
        if result.ad != nil { return result }
        if failNextSubmission {
            failNextSubmission = false
            throw Failure.submissionFailed
        }
        result.ad = PublishedAd(adSetID: result.adSet.id, sourceDraftID: id, creative: result.creative)
        launches[id] = result
        return result
    }

    func reports() throws -> [CampaignReport] {
        try launches.values.sorted { $0.campaign.createdAt > $1.campaign.createdAt }.map { result in
            let report = try AdInsights(subject: .campaign(result.campaign.id), periodStart: result.adSet.startsAt,
                                        periodEnd: result.adSet.endsAt, impressions: 0, linkClicks: 0,
                                        spendMinor: 0, currencyCode: result.payment.currencyCode)
            return CampaignReport(campaign: result.campaign, delivery: result.ad?.deliveryStatus, insights: report)
        }
    }
}

@MainActor @Observable
final class CampaignLaunchViewModel {
    private let service: DemoCampaignService
    let draft: AdDraft
    private(set) var result: DemoLaunch?
    private(set) var message: String?

    init(draft: AdDraft, service: DemoCampaignService) {
        self.draft = draft
        self.service = service
        do { result = try service.launch(for: draft) }
        catch { message = error.localizedDescription }
    }
    func checkout() {
        do { result = try service.checkout(draft); message = nil }
        catch { message = error.localizedDescription }
    }
    func submit() {
        do { result = try service.submit(draft); message = nil }
        catch { message = error.localizedDescription }
    }
}
