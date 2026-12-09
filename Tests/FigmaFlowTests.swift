import Foundation
import Testing
@testable import Hookly

@MainActor
struct FigmaFlowTests {
    @Test func setupRecoveryCheckoutAndReceipts() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let session = AppSessionViewModel(defaults: defaults)
        try session.signInForDemo(displayName: "Seller")
        guard case .connectFacebook = session.route else { Issue.record("Missing connect step"); return }
        session.confirmFacebookConnection()
        guard case .chooseAccount = session.route else { Issue.record("Missing account picker"); return }
        try session.chooseAccount(pageID: "studio", accountID: "demo-inr")
        guard case .home(let seller) = session.route else { Issue.record("Missing Home"); return }
        #expect(AppSessionViewModel(defaults: defaults).route == .home(seller))
        let profile = try session.profileEditor(for: seller)
        let service = session.campaigns
        let composer = AdComposerViewModel(service: service, available: { false }, generate: { _ in "" })
        let management = CampaignManagementViewModel(service: service)
        let setup = profile.setup(for: composer.draft)
        #expect(setup.pageID == "studio" && setup.accountID == "demo-inr")
        setup.budget = "12.50"
        setup.days = "٣"
        try setup.apply(.budget, to: composer)
        #expect(composer.draft.dailyBudgetPaise == 1250 && composer.draft.pageID == nil)
        setup.ageRange = .ages25To44
        setup.placements = .storiesAndReels
        try setup.apply(.audience, to: composer)
        setup.target = .messages
        setup.destination = "store"
        try setup.apply(.destination, to: composer)
        try composer.add(DraftPhoto(imagePath: "hoodie.jpg"))
        try composer.save()
        #expect(management.visibleDrafts.count == 1)
        let unpaid = CampaignLaunchViewModel(draft: composer.draft, service: service)
        unpaid.checkout()
        #expect(unpaid.checkoutFailure == .accountRequired && profile.latestReceipt == nil)
        #expect(management.visibleDrafts.isEmpty && management.count(for: .failed) == 1)
        try management.reopenForReview(composer.draft.id, in: composer)
        session.connectForLaunch(composer.draft, seller: seller)
        session.confirmFacebookConnection()
        try session.chooseAccount(pageID: "campus", accountID: "demo-personal", composer: composer)
        #expect(session.route == .resumeLaunch(composer.draft.id))
        let launch = CampaignLaunchViewModel(draft: composer.draft, service: service)
        launch.sampleCard = .declined
        launch.checkout()
        #expect(launch.checkoutFailure == .cardDeclined && profile.latestReceipt == nil)
        launch.sampleCard = .approved
        launch.checkout()
        let paid = try #require(launch.result)
        #expect(paid.adSet.ageRange == .ages25To44 && paid.adSet.placements == .storiesAndReels)
        #expect(paid.payment.amountMinor == 3750 && management.visibleDrafts.isEmpty)
        #expect(profile.latestReceipt?.payment.id == paid.payment.id)
        service.failNextSubmission = true
        launch.submit()
        #expect(management.count(for: .failed) == 1 && management.visibleAccountErrors.isEmpty)
        try management.perform(.retry, on: paid.campaign.id)
        try management.perform(.approveDemoReview, on: paid.campaign.id)
        try management.perform(.pause, on: paid.campaign.id)
        launch.checkout()
        #expect(launch.result?.payment.id == paid.payment.id)
        let report = try #require(service.reports().first)
        #expect(report.insights.conversationsStarted == 0 && report.insights.costPerConversationMinor == nil)
        session.resetDemo()
        #expect(profile.latestReceipt == nil && session.route == .signIn)
        #expect(AppSessionViewModel(defaults: defaults).route == .signIn)
        #expect(try session.profileEditor(for: seller).defaultPageID == seller.defaultPageID)
    }

    @Test func coverDiscoveryRecordingAndUndo() throws {
        let composer = AdComposerViewModel(draft: AdDraft(format: .carousel), service: DemoCampaignService(),
                                           available: { false }, generate: { _ in "" })
        let first = DraftPhoto(imagePath: "first")
        let last = DraftPhoto(imagePath: "last")
        try composer.add(first)
        try composer.add(last)
        try composer.makeCover(last.id)
        #expect(composer.draft.photos.map(\.id) == [last.id, first.id])
        try composer.save()
        try composer.reopen(composer.draft.id)
        #expect(composer.focusedPhotoID == last.id)
        composer.remove(first.id)
        try composer.changeFormat(.dynamicVideo)
        let discovery = DiscoverViewModel()
        for platform in [InspirationAd.Platform.facebook, .instagram] {
            discovery.platform = platform
            #expect(discovery.filteredAds.count == 8)
        }
        discovery.searchText = "dew"
        let inspiration = try #require(discovery.filteredAds.first)
        #expect(inspiration.callToAction == "Shop now" && inspiration.whyThisWorks != nil)
        discovery.resetFilters()
        let video = VideoEditorViewModel(composer: composer)
        video.settings.script = "Original"
        video.startRecording()
        video.stopRecording()
        #expect(video.settings.voice == nil)
        video.startRecording()
        video.stopRecording()
        video.useRecording()
        let voice = try #require(video.settings.voice)
        video.applyInspiration(inspiration)
        #expect(video.settings.script == inspiration.suggestedCopy && video.canUndoScript)
        video.undoScriptReplacement()
        #expect(video.settings.script == "Original" && video.settings.voice == voice)
        let request = video.beginRender()
        try composer.background(PhotoBackground(startRGB: 1, endRGB: 2))
        video.finishRender(requestID: request, reference: "stale.mp4")
        #expect(video.settings.renderState == .idle)
    }

    @Test func legacyDraftAndSinglePlatformAdDecode() throws {
        let decoder = JSONDecoder()
        let data = try JSONEncoder().encode(AdDraft())
        var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        json.removeValue(forKey: "ageRange")
        json.removeValue(forKey: "placements")
        let draft = try decoder.decode(AdDraft.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(draft.ageRange == .adults18Plus && draft.placements == .automatic)
        let old = #"{"id":"old","brandName":"Studio","headline":"Old","category":"Lifestyle","platform":"facebook","suggestedCopy":"script"}"#
        let ad = try decoder.decode(InspirationAd.self, from: Data(old.utf8))
        #expect(ad.platforms == [.facebook])
    }
}
