import Foundation
import Observation

@MainActor @Observable
final class CampaignManagementViewModel {
    typealias Status = CampaignRecord.Status
    typealias Action = CampaignRecord.Action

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

    var visibleCampaigns: [CampaignRecord] {
        guard let filter else { return service.campaignRecords }
        return service.campaignRecords.filter { $0.managementStatus == filter }
    }

    var selectedCampaign: CampaignRecord? {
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
