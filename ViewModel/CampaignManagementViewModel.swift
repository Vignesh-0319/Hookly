import Foundation
import Observation

extension DemoLaunch {
    var managementStatus: CampaignManagementViewModel.Status {
        if campaign.status == .failed || ad?.reviewStatus == .rejected { return .failed }
        if ad?.deliveryStatus == .delivering { return .active }
        if ad?.reviewStatus == .pending { return .inReview }
        return .paused
    }
}

@MainActor @Observable
final class CampaignManagementViewModel {
    enum Status: CaseIterable { case paused, inReview, active, failed }
    enum Action { case activate, approveDemoReview, pause, retry }
    enum ActionError: Error { case campaignMissing, invalidTransition }

    private let service: DemoCampaignService
    var filter: Status?
    var selectedCampaignID: UUID?

    init(service: DemoCampaignService) {
        self.service = service
    }

    // Unpaid entries use the draft ID so account review reopens the editable draft.
    var visibleDrafts: [AdDraft] { filter == nil ? service.drafts : [] }
    var visibleAccountErrors: [AdDraft] {
        filter == nil || filter == .failed ? service.accountErrors : []
    }

    func reopenForReview(_ draftID: UUID, in composer: AdComposerViewModel) throws {
        try composer.reopen(draftID)
    }

    var visibleCampaigns: [DemoLaunch] {
        guard let filter else { return service.campaignRecords }
        return service.campaignRecords.filter { $0.managementStatus == filter }
    }

    var selectedCampaign: DemoLaunch? {
        service.campaignRecords.first { $0.campaign.id == selectedCampaignID }
    }

    func count(for status: Status) -> Int {
        service.campaignRecords.filter { $0.managementStatus == status }.count
            + (status == .failed ? service.accountErrors.count : 0)
    }

    func perform(_ action: Action, on campaignID: UUID) throws {
        try service.perform(action, campaignID: campaignID)
    }
}
