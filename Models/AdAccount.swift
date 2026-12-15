enum AccountAvailability: String, Codable {
    case usable
    case unavailable
}

struct AdAccount: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let currencyCode: String
    let timeZoneID: String
    let availability: AccountAvailability

    var isSelectable: Bool {
        availability == .usable && currencyCode.uppercased() == "INR"
    }
}

enum DemoAccountCatalog {
    static let pages = [FacebookPage(id: "studio", name: "Your business"), FacebookPage(id: "campus", name: "Vignesh Store")]
    static let accounts = [
        AdAccount(id: "demo-inr", name: "Your ad account (INR)", currencyCode: "INR", timeZoneID: "Asia/Kolkata", availability: .usable),
        AdAccount(id: "demo-personal", name: "Personal ad account", currencyCode: "INR", timeZoneID: "Asia/Kolkata", availability: .usable),
        AdAccount(id: "demo-paused", name: "Paused account", currencyCode: "INR", timeZoneID: "Asia/Kolkata", availability: .unavailable)
    ]

    static func selectableAccount(pageID: String?, accountID: String) -> AdAccount? {
        guard pages.contains(where: { $0.id == pageID }) else { return nil }
        return accounts.first { $0.id == accountID && $0.isSelectable }
    }
}
