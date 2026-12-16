import Foundation
import Observation

struct CampaignReport: Identifiable {
    let campaign: Campaign
    let delivery: DeliveryStatus?
    let insights: AdInsights
    var id: UUID { campaign.id }
}

struct DemoLaunch: Codable {
    fileprivate let reviewedDraft: Data
    var draft: AdDraft? { try? JSONDecoder().decode(AdDraft.self, from: reviewedDraft) }
    var campaign: Campaign
    let adSet: AdSet
    let creative: CreativeSnapshot
    let payment: Payment
    var ad: PublishedAd?
}

@MainActor @Observable
final class DemoCampaignService {
    enum SampleCard { case approved, declined }
    private struct State: Codable {
        var drafts: [AdDraft] = []
        var accountErrors: [AdDraft] = []
        var launches: [UUID: DemoLaunch] = [:]
    }

    private let defaults: UserDefaults?
    private var ownerID: UUID?
    private var storageFailed = false
    private var state = State()
    var drafts: [AdDraft] { state.drafts }
    var accountErrors: [AdDraft] { state.accountErrors }

    init(defaults: UserDefaults? = nil) {
        self.defaults = defaults
        ownerID = defaults == nil ? UUID() : nil
    }

    private static func storageKey(for sellerID: UUID) -> String {
        "hookly.demo.campaigns." + sellerID.uuidString
    }

    func selectSeller(_ sellerID: UUID?) {
        guard sellerID != ownerID else { return }
        ownerID = sellerID
        state = State()
        storageFailed = false
        failNextSubmission = false
        guard let sellerID, let data = defaults?.data(forKey: Self.storageKey(for: sellerID)) else { return }
        do {
            state = try JSONDecoder().decode(State.self, from: data)
        } catch {
            storageFailed = true
        }
    }

    private func update(_ edit: (inout State) -> Void) throws {
        guard let ownerID else { throw Failure.sellerRequired }
        guard !storageFailed else { throw CocoaError(.fileReadCorruptFile) }
        var updated = state
        edit(&updated)
        if let defaults {
            let data = try JSONEncoder().encode(updated)
            defaults.set(data, forKey: Self.storageKey(for: ownerID))
        }
        state = updated
    }

    func saveDraft(_ draft: AdDraft) throws {
        if try launch(for: draft) != nil { return }
        try update { state in
            if let index = state.accountErrors.firstIndex(where: { $0.id == draft.id }) {
                guard draft.selectedAccount != nil else {
                    state.accountErrors[index] = draft
                    return
                }
                state.accountErrors.remove(at: index)
            }
            if let index = state.drafts.firstIndex(where: { $0.id == draft.id }) {
                state.drafts[index] = draft
            } else {
                state.drafts.append(draft)
            }
        }
    }

    func loadDraft(_ id: UUID) throws -> AdDraft {
        guard !storageFailed else { throw CocoaError(.fileReadCorruptFile) }
        if let launch = state.launches[id] {
            return try JSONDecoder().decode(AdDraft.self, from: launch.reviewedDraft)
        }
        guard let draft = (accountErrors + drafts).first(where: { $0.id == id }) else {
            throw CocoaError(.fileNoSuchFile)
        }
        return draft
    }

    func reset(sellerID: UUID) {
        defaults?.removeObject(forKey: Self.storageKey(for: sellerID))
        if ownerID == sellerID {
            state = State()
            storageFailed = false
            failNextSubmission = false
        }
    }

    enum Failure: LocalizedError {
        case cardDeclined, accountRequired, invalidDraft, changedDraft, renderRequired, checkoutRequired, submissionFailed, sellerRequired

        var errorDescription: String? {
            switch self {
            case .sellerRequired: return "Sign in before changing drafts or campaigns."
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
    var campaignRecords: [DemoLaunch] {
        state.launches.values.sorted { $0.campaign.createdAt > $1.campaign.createdAt }
    }

    func perform(_ action: CampaignManagementViewModel.Action, campaignID: UUID) throws {
        guard let (draftID, record) = state.launches.first(where: { $0.value.campaign.id == campaignID }) else {
            throw CampaignManagementViewModel.ActionError.campaignMissing
        }
        var updated = record
        switch (record.managementStatus, action) {
        case (.paused, .activate), (.failed, .retry):
            if record.ad == nil {
                _ = try submit(record, for: draftID)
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
        try update { $0.launches[draftID] = updated }
    }

    var failNextSubmission = false

    private func snapshot(_ draft: AdDraft) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try encoder.encode(draft)
    }

    func launch(for draft: AdDraft) throws -> DemoLaunch? {
        guard !storageFailed else { throw CocoaError(.fileReadCorruptFile) }
        guard let existing = state.launches[draft.id] else { return nil }
        guard try snapshot(draft) == existing.reviewedDraft else { throw Failure.changedDraft }
        return existing
    }

    func checkout(_ draft: AdDraft, card: SampleCard = .approved) throws -> DemoLaunch {
        guard let ownerID else { throw Failure.sellerRequired }
        if let existing = try launch(for: draft) { return existing }
        guard let page = draft.pageID, let account = draft.selectedAccount else {
            try update { state in
                state.drafts.removeAll { $0.id == draft.id }
                state.accountErrors.removeAll { $0.id == draft.id }
                state.accountErrors.append(draft)
            }
            throw Failure.accountRequired
        }
        guard draft.setupComplete, let budget = draft.dailyBudgetPaise, let days = draft.durationDays,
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
            try update { state in
                state.accountErrors.removeAll { $0.id == draft.id }
                state.drafts.removeAll { $0.id == draft.id }
                state.drafts.append(draft)
            }
            throw Failure.cardDeclined
        }
        try payment.recordSuccess(providerRef: "demo-" + payment.id.uuidString, paidAt: start)
        let result = DemoLaunch(reviewedDraft: try snapshot(draft), campaign: campaign, adSet: adSet, creative: creative, payment: payment)
        try update { state in
            state.drafts.removeAll { $0.id == draft.id }
            state.accountErrors.removeAll { $0.id == draft.id }
            state.launches[draft.id] = result
        }
        return result
    }

    func submit(_ draft: AdDraft) throws -> DemoLaunch {
        guard let record = try launch(for: draft) else { throw Failure.checkoutRequired }
        return try submit(record, for: draft.id)
    }

    private func submit(_ record: DemoLaunch, for id: UUID) throws -> DemoLaunch {
        var result = record
        if result.ad != nil { return result }
        if failNextSubmission {
            result.campaign.status = .failed
            try update { $0.launches[id] = result }
            failNextSubmission = false
            throw Failure.submissionFailed
        }
        result.campaign.status = .creating
        result.ad = PublishedAd(adSetID: result.adSet.id, sourceDraftID: id, creative: result.creative)
        try update { $0.launches[id] = result }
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
    var result: DemoLaunch? { try? service.launch(for: draft) }
    private(set) var message: String?

    init(draft: AdDraft, service: DemoCampaignService) {
        self.draft = draft
        self.service = service
        do { _ = try service.launch(for: draft) }
        catch { message = error.localizedDescription }
    }
    var sampleCard = DemoCampaignService.SampleCard.approved
    private(set) var checkoutFailure: DemoCampaignService.Failure?

    func checkout() {
        checkoutFailure = nil
        do { _ = try service.checkout(draft, card: sampleCard); message = nil }
        catch {
            checkoutFailure = error as? DemoCampaignService.Failure
            message = error.localizedDescription
        }
    }
    func submit() {
        do { _ = try service.submit(draft); message = nil }
        catch { message = error.localizedDescription }
    }
}
