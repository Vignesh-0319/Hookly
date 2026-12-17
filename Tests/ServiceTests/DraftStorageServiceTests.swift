import Foundation
import Testing
@testable import Hookly

@MainActor
struct DraftStorageServiceTests {
    // Generated with the pre-refactor app logic at 313485c, using a test-only seller.
    @Test func previousDraftAndPaidRecordReopenWithoutAnotherPayment() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let seller = try #require(UUID(uuidString: "53C8A190-F3D1-44FD-94FA-50963041401A"))
        let fixture = try #require(Bundle.module.url(
            forResource: "LegacyCampaigns", withExtension: "json", subdirectory: "Fixtures"
        ))
        defaults.set(try Data(contentsOf: fixture), forKey: "hookly.demo.campaigns." + seller.uuidString)
        let service = DemoCampaignService(defaults: defaults)
        service.selectSeller(seller)
        #expect(service.drafts.first?.caption == "Still editing")
        let paid = try #require(service.campaignRecords.first)
        let draft = try paid.restoreDraft()
        #expect(draft.caption == "Previous checkout")
        #expect(draft.photos.first?.imagePath == "previous-photo")
        #expect(paid.payment.amountMinor == 15000)
        let retry = try service.checkout(draft)
        #expect(retry.payment.id == paid.payment.id)
        #expect(service.campaignRecords.count == 1)
    }

    @Test func draftsStayWithTheirSellerAfterSwitchAndReset() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let service = DemoCampaignService(defaults: defaults)
        let first = UUID()
        let second = UUID()
        let draft = AdDraft()

        service.selectSeller(first)
        try service.saveDraft(draft)
        service.selectSeller(second)
        #expect(service.drafts.isEmpty)
        try service.saveDraft(AdDraft())
        service.reset(sellerID: second)
        #expect(service.drafts.isEmpty)

        service.selectSeller(first)
        #expect(try service.loadDraft(draft.id).id == draft.id)
        service.selectSeller(second)
        #expect(service.drafts.isEmpty)
    }

    @Test func corruptRecordCannotBeOverwrittenByASave() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let seller = UUID()
        let key = "hookly.demo.campaigns." + seller.uuidString
        let original = Data("incomplete record".utf8)
        defaults.set(original, forKey: key)

        let service = DemoCampaignService(defaults: defaults)
        service.selectSeller(seller)
        #expect(throws: CocoaError(.fileReadCorruptFile)) { try service.saveDraft(AdDraft()) }
        #expect(defaults.data(forKey: key) == original)
        service.reset(sellerID: seller)
        try service.saveDraft(AdDraft())
        #expect(service.drafts.count == 1)
    }
}
