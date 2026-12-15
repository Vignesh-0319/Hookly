import Foundation
import Testing
@testable import Hookly

@MainActor
struct FigmaFlowTests {
    @Test func correctedAccountAndVideoPreview() throws {
        let service = DemoCampaignService()
        var draft = AdDraft()
        try draft.add(DraftPhoto(imagePath: "photo.jpg"))
        draft.location = "Across India"
        draft.destination = .messaging(inboxID: "store")
        draft.pageID = "studio"
        draft.adAccountID = "demo-paused"
        draft.dailyBudgetPaise = 50000
        draft.durationDays = 7
        #expect(!draft.canPreview)
        #expect(throws: DemoCampaignService.Failure.accountRequired) { try service.checkout(draft) }
        try service.saveDraft(draft)
        #expect(service.accountErrors.count == 1 && service.drafts.isEmpty)
        draft.adAccountID = "demo-inr"
        try service.saveDraft(draft)
        try service.saveDraft(draft)
        #expect(service.accountErrors.isEmpty && service.drafts.map(\.id) == [draft.id])
        #expect(draft.canPreview)
        try draft.changeFormat(to: .dynamicVideo)
        #expect(!draft.canPreview)
        #expect(throws: DemoCampaignService.Failure.renderRequired) { try service.checkout(draft) }
        var settings = VideoSettings()
        let request = settings.beginRender()
        settings.finishRender(requestID: request, videoReference: "preview.mp4")
        draft.videoSettings = settings
        #expect(draft.canPreview)
        draft.videoSettings?.musicTrackID = "sunlit"
        #expect(!draft.canPreview)
    }

    @Test func setupRecoveryCheckoutAndReceipts() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let session = AppSessionViewModel(defaults: defaults)
        try session.signInForDemo(displayName: "Seller")
        guard case .connectFacebook = session.route else { Issue.record("Missing connect step"); return }
        let photo = try #require(URL(string: "https://example.org/avatar.jpg"))
        session.confirmFacebookConnection(pictureURL: photo)
        guard case .chooseAccount = session.route else { Issue.record("Missing account picker"); return }
        try session.chooseAccount(pageID: "studio", accountID: "demo-inr")
        guard case .home(let seller) = session.route else { Issue.record("Missing Home"); return }
        #expect(seller.facebookPictureURL == photo)
        session.returnHome()
        #expect(session.route == .home(seller))
        var restoredSeller = seller
        restoredSeller.facebookPictureURL = nil
        #expect(AppSessionViewModel(defaults: defaults).route == .home(restoredSeller))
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
        let restored = AppSessionViewModel(defaults: defaults)
        let restoredDraft = try restored.campaigns.loadDraft(composer.draft.id)
        #expect(restoredDraft.photos.map(\.id) == composer.draft.photos.map(\.id))
        #expect(restoredDraft.dailyBudgetPaise == 1250)
        let unpaid = CampaignLaunchViewModel(draft: composer.draft, service: service)
        unpaid.checkout()
        #expect(unpaid.checkoutFailure == .accountRequired && profile.latestReceipt == nil)
        #expect(management.visibleDrafts.isEmpty && management.count(for: .failed) == 1)
        try management.reopenForReview(composer.draft.id, in: composer)
        session.connectForLaunch(composer.draft, seller: seller)
        session.confirmFacebookConnection()
        try session.chooseAccount(pageID: "campus", accountID: "demo-personal", composer: composer)
        #expect(session.route == .resumeLaunch(composer.draft.id))
        #expect(session.resumedDraft?.pageID == "campus")
        #expect(session.resumedDraft?.adAccountID == "demo-personal")
        let launch = CampaignLaunchViewModel(draft: composer.draft, service: service)
        launch.sampleCard = .declined
        launch.checkout()
        #expect(launch.checkoutFailure == .cardDeclined && profile.latestReceipt == nil)
        launch.sampleCard = .approved
        launch.checkout()
        let paid = try #require(launch.result)
        #expect(paid.campaign.ownerID == seller.id)
        let restoredPaid = AppSessionViewModel(defaults: defaults)
        #expect(try restoredPaid.campaigns.checkout(composer.draft).payment.id == paid.payment.id)
        let paidCaption = composer.draft.caption
        composer.draft.caption = "New caption after checkout"
        #expect(throws: DemoCampaignService.Failure.changedDraft) { try composer.save() }
        try composer.reopen(composer.draft.id)
        #expect(composer.draft.caption == paidCaption)
        #expect(paid.adSet.ageRange == .ages25To44 && paid.adSet.placements == .storiesAndReels)
        #expect(paid.payment.amountMinor == 3750 && management.visibleDrafts.isEmpty)
        #expect(profile.latestReceipt?.payment.id == paid.payment.id)
        service.failNextSubmission = true
        launch.submit()
        #expect(launch.result?.managementStatus == .failed)
        #expect(management.count(for: .failed) == 1 && management.visibleAccountErrors.isEmpty)
        try management.perform(.retry, on: paid.campaign.id)
        #expect(launch.result?.managementStatus == .inReview)
        #expect(launch.result?.payment.id == paid.payment.id)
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
        let resetSession = AppSessionViewModel(defaults: defaults)
        resetSession.campaigns.selectSeller(seller.id)
        #expect(resetSession.campaigns.campaignRecords.isEmpty)
        #expect(resetSession.campaigns.drafts.isEmpty)
    }

    @Test func signingInAgainKeepsPreferencesAndUsesFreshName() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let session = AppSessionViewModel(defaults: defaults)
        func signIn(_ name: String) throws -> UserProfile {
            try session.signInForDemo(displayName: name)
            session.confirmFacebookConnection()
            try session.chooseAccount(pageID: "studio", accountID: "demo-inr")
            guard case .home(let seller) = session.route else {
                throw CocoaError(.fileReadUnknown)
            }
            return seller
        }

        let original = try signIn("Original")
        let editor = try session.profileEditor(for: original)
        editor.theme = .dark
        try editor.save()
        let draft = AdDraft()
        try session.campaigns.saveDraft(draft)
        session.signOut()
        #expect(session.campaigns.drafts.isEmpty)

        let renamed = try signIn("Updated")
        #expect(renamed.id == original.id)
        #expect(renamed.displayName == "Updated")
        #expect(renamed.theme == .dark)
        #expect(try session.campaigns.loadDraft(draft.id).id == draft.id)
        #expect(AppSessionViewModel(defaults: defaults).route == .home(renamed))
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
        discovery.category = "Skincare"
        #expect(discovery.filteredAds.map(\.brandName) == ["Dew & Day"])
        discovery.searchText = "dew"
        let inspiration = try #require(discovery.filteredAds.first)
        #expect(inspiration.callToAction == "Shop now" && inspiration.whyThisWorks != nil)
        discovery.resetFilters()
        let video = VideoEditorViewModel(composer: composer)
        #expect(video.tracks.map(\.subtitle) == ["Soft electronic", "Warm pop", "Minimal ambient"])
        video.selectedTrack = video.tracks.first
        #expect(composer.draft.videoSettings?.musicTrackID == "sunlit")
        video.selectedTrack = nil
        #expect(video.settings.musicTrackID == nil)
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
