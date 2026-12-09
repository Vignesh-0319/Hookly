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
    private var pendingLaunchID: UUID?
    let campaigns = DemoCampaignService()
    private let defaults: UserDefaults
    private(set) var route: Route = .signIn

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Key.activeSeller),
           let seller = try? JSONDecoder().decode(UserProfile.self, from: data),
           seller.id.uuidString == defaults.string(forKey: Key.sellerID) {
            connection = Self.demoConnection(for: seller)
            let savedProfile = try? ProfileViewModel(profile: seller, defaults: defaults).profile
            route = .home(savedProfile ?? seller)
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
        pendingLaunchID = draft.id
        route = .connectFacebook(seller)
    }

    func confirmFacebookConnection() {
        guard case .connectFacebook(let seller) = route else { return }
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
        if let id = pendingLaunchID {
            composer?.draft.pageID = pageID
            composer?.draft.adAccountID = accountID
            route = .resumeLaunch(id)
        } else {
            route = .home(profile)
        }
        pendingLaunchID = nil
    }

    func returnHome() {
        guard let data = defaults.data(forKey: Key.activeSeller),
              let seller = try? JSONDecoder().decode(UserProfile.self, from: data) else {
            pendingLaunchID = nil
            connection = nil
            route = .signIn
            return
        }
        pendingLaunchID = nil
        let profile = try? profileEditor(for: seller).profile
        route = .home(profile ?? seller)
    }

    func profileEditor(for seller: UserProfile) throws -> ProfileViewModel {
        try ProfileViewModel(profile: seller, defaults: defaults, service: campaigns)
    }

    func resetDemo() {
        if let id = defaults.string(forKey: Key.sellerID) {
            defaults.removeObject(forKey: "hookly.profile." + id)
        }
        defaults.removeObject(forKey: Key.sellerID)
        signOut()
    }

    func signOut() {
        campaigns.reset()
        connection = nil
        pendingLaunchID = nil
        defaults.removeObject(forKey: Key.activeSeller)
        route = .signIn
    }
}
