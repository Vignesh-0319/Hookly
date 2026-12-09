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
    var campaign: Campaign
    let adSet: AdSet
    let creative: CreativeSnapshot
    let payment: Payment
    var ad: PublishedAd?
}

@MainActor @Observable
final class DemoCampaignService {
    enum SampleCard { case approved, declined }
    private(set) var drafts: [AdDraft] = []
    private(set) var accountErrors: [AdDraft] = []

    func saveDraft(_ draft: AdDraft) {
        guard launches[draft.id] == nil else { return }
        if let index = accountErrors.firstIndex(where: { $0.id == draft.id }) {
            accountErrors[index] = draft
        } else if let index = drafts.firstIndex(where: { $0.id == draft.id }) {
            drafts[index] = draft
        } else {
            drafts.append(draft)
        }
    }

    func loadDraft(_ id: UUID) throws -> AdDraft {
        guard let draft = (accountErrors + drafts).first(where: { $0.id == id }) else {
            throw CocoaError(.fileNoSuchFile)
        }
        return draft
    }

    func reset() {
        drafts.removeAll()
        accountErrors.removeAll()
        launches.removeAll()
        failNextSubmission = false
    }

    enum Failure: LocalizedError {
        case cardDeclined, accountRequired, invalidDraft, changedDraft, renderRequired, checkoutRequired, submissionFailed

        var errorDescription: String? {
            switch self {
            case .cardDeclined: return "This sample card was declined. Choose another card and try again."
            case .accountRequired: return "Choose a connected Page and ad account. No payment was taken."
            case .invalidDraft: return "Check the ad setup, budget and duration before checkout."
            case .changedDraft: return "This draft differs from the paid version. Open the paid version to retry, or use a new draft for the changes."
            case .renderRequired: return "Finish rendering the current video before checkout."
            case .checkoutRequired: return "Complete demo checkout before submitting."
            case .submissionFailed: return "Submission failed. Your demo payment is recorded. You can retry."
            }
        }
    }
    private var launches: [UUID: DemoLaunch] = [:]
    var campaignRecords: [DemoLaunch] {
        launches.values.sorted { $0.campaign.createdAt > $1.campaign.createdAt }
    }

    func perform(_ action: CampaignManagementViewModel.Action, campaignID: UUID) throws {
        guard let (draftID, record) = launches.first(where: { $0.value.campaign.id == campaignID }) else {
            throw CampaignManagementViewModel.ActionError.campaignMissing
        }
        var updated = record
        switch (record.managementStatus, action) {
        case (.paused, .activate), (.failed, .retry):
            if record.ad == nil {
                let draft = try JSONDecoder().decode(AdDraft.self, from: record.reviewedDraft)
                _ = try submit(draft)
                return
            }
            updated.ad?.reviewStatus = .pending
            updated.ad?.deliveryStatus = .paused
            updated.campaign.status = .creating
        case (.inReview, .approveDemoReview):
            updated.ad?.reviewStatus = .approved
            updated.ad?.deliveryStatus = .delivering
            updated.campaign.status = .active
        case (.active, .pause):
            updated.ad?.deliveryStatus = .paused
            updated.campaign.status = .paused
        default:
            throw CampaignManagementViewModel.ActionError.invalidTransition
        }
        launches[draftID] = updated
    }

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

    func checkout(_ draft: AdDraft, card: SampleCard = .approved) throws -> DemoLaunch {
        if let existing = try launch(for: draft) { return existing }
        guard let page = draft.pageID, AdSetupViewModel.pages.contains(where: { $0.id == page }),
              let account = AdSetupViewModel.accounts.first(where: { $0.id == draft.adAccountID && $0.isSelectable }) else {
            drafts.removeAll { $0.id == draft.id }
            accountErrors.removeAll { $0.id == draft.id }
            accountErrors.append(draft)
            throw Failure.accountRequired
        }
        guard draft.canPreview, let budget = draft.dailyBudgetPaise, let days = draft.durationDays,
              let location = draft.location, let destination = draft.destination
        else { throw Failure.invalidDraft }
        let (total, overflow) = budget.multipliedReportingOverflow(by: days)
        let start = Date()
        guard !overflow, let end = Calendar.current.date(byAdding: .day, value: days, to: start) else { throw Failure.invalidDraft }
        var campaign = Campaign(ownerID: ownerID, adAccountID: account.id,
                                name: draft.productName.isEmpty ? "Ad campaign" : draft.productName, objective: "Promote product")
        campaign.status = .paused
        let adSet = try AdSet(campaign: campaign, account: account, location: location, ageRange: draft.ageRange,
                              placements: draft.placements, dailyBudgetPaise: budget, startsAt: start, endsAt: end)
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
                                        pageID: page, mediaReferences: media,
                                        photos: draft.format == .dynamicVideo ? nil : draft.photos)
        var payment = try Payment(campaignID: campaign.id, amountMinor: total, currencyCode: account.currencyCode)
        guard card == .approved else {
            accountErrors.removeAll { $0.id == draft.id }
            saveDraft(draft)
            throw Failure.cardDeclined
        }
        try payment.recordSuccess(providerRef: "demo-" + payment.id.uuidString, paidAt: start)
        let result = DemoLaunch(reviewedDraft: try snapshot(draft), campaign: campaign, adSet: adSet, creative: creative, payment: payment)
        drafts.removeAll { $0.id == draft.id }
        accountErrors.removeAll { $0.id == draft.id }
        launches[draft.id] = result
        return result
    }

    func submit(_ draft: AdDraft) throws -> DemoLaunch {
        guard var result = try launch(for: draft) else { throw Failure.checkoutRequired }
        let id = draft.id
        if result.ad != nil { return result }
        if failNextSubmission {
            failNextSubmission = false
            result.campaign.status = .failed
            launches[id] = result
            throw Failure.submissionFailed
        }
        result.campaign.status = .creating
        result.ad = PublishedAd(adSetID: result.adSet.id, sourceDraftID: id, creative: result.creative)
        launches[id] = result
        return result
    }

    func reports() throws -> [CampaignReport] {
        try campaignRecords.map { result in
            let conversations: Int?
            if case .messaging = result.creative.destination { conversations = 0 } else { conversations = nil }
            let report = try AdInsights(subject: .campaign(result.campaign.id), periodStart: result.adSet.startsAt,
                                        periodEnd: result.adSet.endsAt, impressions: 0, linkClicks: 0,
                                        conversationsStarted: conversations, spendMinor: 0, currencyCode: result.payment.currencyCode)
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
    var sampleCard = DemoCampaignService.SampleCard.approved
    private(set) var checkoutFailure: DemoCampaignService.Failure?

    func checkout() {
        checkoutFailure = nil
        do { result = try service.checkout(draft, card: sampleCard); message = nil }
        catch let error as DemoCampaignService.Failure {
            checkoutFailure = error
            message = error.localizedDescription
        }
        catch { message = error.localizedDescription }
    }
    func submit() {
        do { result = try service.submit(draft); message = nil }
        catch { message = error.localizedDescription }
    }
}
