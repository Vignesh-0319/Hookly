// UUID identifies an attempt; Date records when checkout started and was confirmed.
import Foundation

// String-backed cases have readable values when saved as JSON.
enum PaymentStatus: String, Codable { case pending, succeeded, failed }

// A fresh checkout attempt gets a fresh ID, even when it pays for the same campaign.
struct Payment: Identifiable, Codable {
    enum PaymentError: Error { case invalidAmount, missingCurrency, missingProviderRef, conflictingProviderRef }

    let id: UUID             // Hookly's identifier for this checkout attempt.
    let campaignID: UUID     // Groups attempts for the same campaign.
    let amountMinor: Int     // Store whole minor units: 350000 paise means ₹3,500.
    let currencyCode: String // Currency of the charge, such as INR.
    let createdAt: Date      // When checkout started.
    private(set) var providerRef: String? // The provider's ID for this payment.
    private(set) var status: PaymentStatus = .pending
    private(set) var paidAt: Date?       // Set on the first confirmed success.
    private(set) var receiptRef: String? // A receipt may arrive after confirmation.

    init(id: UUID = UUID(), campaignID: UUID, amountMinor: Int, currencyCode: String,
         createdAt: Date = Date()) throws {
        guard amountMinor > 0 else { throw PaymentError.invalidAmount }
        let currency = currencyCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !currency.isEmpty else { throw PaymentError.missingCurrency }
        self.id = id
        self.campaignID = campaignID
        self.amountMinor = amountMinor
        self.currencyCode = currency.uppercased()
        self.createdAt = createdAt
    }

    // Record a failure reported by the backend. A late failure cannot undo a success.
    mutating func recordFailure(providerRef: String? = nil) throws {
        if let providerRef = providerRef { try bindProviderReference(providerRef) }
        if status != .succeeded { status = .failed }
    }

    // Consume a confirmation from the backend. Repeated confirmations preserve
    // the original paid time and can fill in a receipt that arrived later.
    mutating func recordSuccess(providerRef: String, paidAt: Date, receiptRef: String? = nil) throws {
        try bindProviderReference(providerRef)
        status = .succeeded
        if self.paidAt == nil { self.paidAt = paidAt }
        if self.receiptRef == nil { self.receiptRef = receiptRef }
    }

    // Bind this attempt to one provider payment so updates cannot switch its identity.
    private mutating func bindProviderReference(_ reference: String) throws {
        let value = reference.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw PaymentError.missingProviderRef }
        guard providerRef == nil || providerRef == value else { throw PaymentError.conflictingProviderRef }
        providerRef = value
    }
}
