import Foundation
import Testing
@testable import Hookly

@MainActor
struct FoundationFlowTests {
    @Test func accountBackAndCancelLeaveNoSession() throws {
        let key = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: key))
        defer { defaults.removePersistentDomain(forName: key) }
        let session = AppSessionViewModel(defaults: defaults)
        try session.signInForDemo(displayName: "Demo")
        let connect = session.route
        session.confirmFacebookConnection()
        #expect(throws: AdSet.SetupError.unavailableAccount) {
            try session.chooseAccount(pageID: "studio", accountID: "demo-paused")
        }
        session.backToConnection()
        #expect(session.route == connect)
        session.returnHome()
        #expect(session.connection == nil)
        #expect(session.route == .signIn)
        #expect(AppSessionViewModel(defaults: defaults).route == .signIn)
    }

    @Test func editingSetupCannotPreviewAnOldValue() throws {
        let service = DemoCampaignService()
        let composer = AdComposerViewModel(service: service, available: { false }, generate: { _ in "" })
        try composer.add(DraftPhoto(imagePath: "photo"))
        let setup = AdSetupViewModel(draft: composer.draft, locale: Locale(identifier: "en_IN"))
        setup.pageID = "studio"
        setup.accountID = "demo-inr"
        setup.destination = "https://example.com"
        setup.budget = "500"
        setup.days = "7"
        setup.syncDraft(in: composer)
        #expect(composer.canPreview)
        setup.destination = "https://"
        setup.syncDraft(in: composer)
        #expect(composer.draft.destination == nil)
        #expect(!composer.canPreview)
        setup.destination = "https://example.com"
        setup.days = ""
        setup.syncDraft(in: composer)
        #expect(!composer.canPreview)
        setup.days = "7"
        setup.budget = "92233720368547758"
        setup.syncDraft(in: composer)
        #expect(!composer.canPreview)
        setup.budget = "500"
        setup.syncDraft(in: composer)
        #expect(try service.checkout(composer.draft).payment.amountMinor == 350000)
        composer.draft = AdDraft()
        setup.syncDraft(in: composer)
        #expect(composer.draft.pageID == nil)
    }
}
