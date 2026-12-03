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
