// Hookly's summary of the backend's latest account check.
// String gives each choice a text value that Codable can save and load.
enum AccountAvailability: String, Codable {
    case usable       // The latest check says this account can run ads.
    case unavailable  // The latest check says it cannot run ads.
}

// One advertising account appears as one choice in the seller's account picker.
// Identifiable uses id to distinguish accounts, even when their names match.
// Codable supports storing a snapshot. Equatable compares all stored fields.
struct AdAccount: Identifiable, Codable, Equatable {
    let id: String                        // Meta's account ID, also stored in AdDraft.adAccountID.
    let name: String                      // The label the seller sees in the picker.
    let currencyCode: String              // The account's currency, such as INR.
    let timeZoneID: String                // The account's time zone, such as Asia/Kolkata.
    let availability: AccountAvailability // The most recent status supplied by the backend.

    // Swift creates the initializer from the five stored fields above.
    // The picker can read this computed property whenever it displays an account.
    var isSelectable: Bool {
        // Draft budgets use paise, so the current flow supports usable INR accounts.
        availability == .usable && currencyCode.uppercased() == "INR"
    }
}
