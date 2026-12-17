import Foundation
import Observation

@MainActor @Observable
final class CampaignLaunchViewModel {
    private let service: DemoCampaignService
    let draft: AdDraft
    var result: CampaignRecord? { try? service.launch(for: draft) }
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
