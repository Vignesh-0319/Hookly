import Foundation
import Observation

/// Local, single-seller demo session. Stores no passwords or provider tokens.
@MainActor @Observable
final class AppSessionViewModel {
    enum Route: Equatable {
        case signIn
        case connectFacebook(UserProfile)
        case chooseAccount(UserProfile)
        case resumeLaunch(UUID)
        case home(UserProfile)
    }

    private enum Key {
        static let activeSeller = "hookly.demo.activeSeller"
        static let sellerID = "hookly.demo.sellerID"
    }

    enum SignInError: Error { case missingName }

    private(set) var connection: MetaConnection?
    private var currentPictureURL: URL?
    private var pendingLaunchID: UUID?
    private(set) var resumedDraft: AdDraft?
    let campaigns: DemoCampaignService
    private let defaults: UserDefaults
    private(set) var route: Route = .signIn

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        campaigns = DemoCampaignService(defaults: defaults)
        if let seller = storedSeller,
           seller.id.uuidString == defaults.string(forKey: Key.sellerID) {
            campaigns.selectSeller(seller.id)
            connection = Self.demoConnection(for: seller)
            route = .home(savedProfile(for: seller))
        }
    }

    func signInForDemo(displayName: String) throws {
        let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw SignInError.missingName }
        let id = defaults.string(forKey: Key.sellerID).flatMap(UUID.init(uuidString:)) ?? UUID()
        let seller = UserProfile(id: id, displayName: name)
        pendingLaunchID = nil
        route = .connectFacebook(seller)
    }

    private static func demoConnection(for seller: UserProfile) -> MetaConnection {
        MetaConnection(userID: seller.id, externalUserID: "demo-" + seller.id.uuidString,
                       status: .connected, lastCheckedAt: Date())
    }

    func connectForLaunch(_ draft: AdDraft, seller: UserProfile) {
        resumedDraft = nil
        pendingLaunchID = draft.id
        route = .connectFacebook(seller)
    }

    func backToConnection() {
        guard case .chooseAccount(let seller) = route else { return }
        route = .connectFacebook(seller)
    }

    func confirmFacebookConnection(pictureURL: URL? = nil) {
        guard case .connectFacebook(var seller) = route else { return }
        if let pictureURL, pictureURL.scheme?.lowercased() == "https", pictureURL.host != nil {
            seller.facebookPictureURL = pictureURL
        }
        currentPictureURL = seller.facebookPictureURL
        connection = Self.demoConnection(for: seller)
        route = .chooseAccount(seller)
    }

    func chooseAccount(pageID: String, accountID: String, composer: AdComposerViewModel? = nil) throws {
        guard case .chooseAccount(let seller) = route else { return }
        if let id = pendingLaunchID, composer?.draft.id != id { throw AdSetupViewModel.InputError.draftChanged }
        try AdSetupViewModel.validateAccount(pageID: pageID, accountID: accountID)
        let editor = try profileEditor(for: seller)
        editor.defaultPageID = pageID
        editor.defaultAdAccountID = accountID
        try editor.save()
        let profile = editor.profile
        let data = try JSONEncoder().encode(profile)
        defaults.set(profile.id.uuidString, forKey: Key.sellerID)
        defaults.set(data, forKey: Key.activeSeller)
        campaigns.selectSeller(profile.id)
        if let id = pendingLaunchID {
            composer?.draft.pageID = pageID
            composer?.draft.adAccountID = accountID
            resumedDraft = composer?.draft
            route = .resumeLaunch(id)
        } else {
            route = .home(profile)
        }
        pendingLaunchID = nil
    }

    func returnHome() {
        resumedDraft = nil
        guard let seller = storedSeller else {
            pendingLaunchID = nil
            connection = nil
            route = .signIn
            return
        }
        pendingLaunchID = nil
        route = .home(savedProfile(for: seller))
    }

    private var storedSeller: UserProfile? {
        guard let data = defaults.data(forKey: Key.activeSeller) else { return nil }
        var seller = try? JSONDecoder().decode(UserProfile.self, from: data)
        if connection?.userID == seller?.id { seller?.facebookPictureURL = currentPictureURL }
        return seller
    }

    private func savedProfile(for seller: UserProfile) -> UserProfile {
        (try? profileEditor(for: seller).profile) ?? seller
    }

    func profileEditor(for seller: UserProfile) throws -> ProfileViewModel {
        try ProfileViewModel(profile: seller, defaults: defaults, service: campaigns)
    }

    func resetDemo() {
        if let id = defaults.string(forKey: Key.sellerID).flatMap(UUID.init(uuidString:)) {
            defaults.removeObject(forKey: ProfileViewModel.storageKey(for: id))
            campaigns.reset(sellerID: id)
        }
        defaults.removeObject(forKey: Key.sellerID)
        signOut()
    }

    func signOut() {
        resumedDraft = nil
        currentPictureURL = nil
        campaigns.selectSeller(nil)
        connection = nil
        pendingLaunchID = nil
        defaults.removeObject(forKey: Key.activeSeller)
        route = .signIn
    }
}
