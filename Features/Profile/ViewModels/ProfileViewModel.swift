import Foundation
import Observation

@MainActor @Observable
final class ProfileViewModel {
    private let service: DemoCampaignService?
    var latestReceipt: CampaignRecord? { service?.campaignRecords.first }
    private let defaults: UserDefaults
    private let key: String
    private(set) var profile: UserProfile
    var theme: ThemePreference
    var defaultPageID: String?
    var defaultAdAccountID: String?

    static func storageKey(for sellerID: UUID) -> String {
        "hookly.profile." + sellerID.uuidString
    }

    init(profile initialProfile: UserProfile, defaults: UserDefaults = .standard, service: DemoCampaignService? = nil) throws {
        self.service = service
        self.defaults = defaults
        let key = Self.storageKey(for: initialProfile.id)
        self.key = key
        var profile: UserProfile
        if let data = defaults.data(forKey: key) {
            let saved = try JSONDecoder().decode(UserProfile.self, from: data)
            guard saved.id == initialProfile.id else { throw CocoaError(.fileReadCorruptFile) }
            profile = UserProfile(id: saved.id, displayName: initialProfile.displayName, theme: saved.theme,
                                  defaultPageID: saved.defaultPageID, defaultAdAccountID: saved.defaultAdAccountID)
        } else {
            profile = initialProfile
        }
        profile.facebookPictureURL = initialProfile.facebookPictureURL
        self.profile = profile
        theme = profile.theme
        defaultPageID = profile.defaultPageID
        defaultAdAccountID = profile.defaultAdAccountID
    }

    func setup(for draft: AdDraft) -> AdSetupViewModel {
        AdSetupViewModel(draft: draft, profile: profile)
    }

    func save() throws {
        if let defaultPageID, !AdSetupViewModel.pages.contains(where: { $0.id == defaultPageID }) {
            throw AdSetupViewModel.InputError.unknownPage
        }
        if let defaultAdAccountID, !AdSetupViewModel.accounts.contains(where: { $0.id == defaultAdAccountID && $0.isSelectable }) {
            throw AdSet.SetupError.unavailableAccount
        }
        var updated = profile
        updated.theme = theme
        updated.defaultPageID = defaultPageID
        updated.defaultAdAccountID = defaultAdAccountID
        defaults.set(try JSONEncoder().encode(updated), forKey: key)
        profile = updated
    }
}
