import Foundation

enum PaymentStatus: String, Codable { case pending, succeeded, failed }

struct Payment: Identifiable, Codable {
    enum PaymentError: Error { case invalidAmount, missingCurrency, missingProviderRef, conflictingProviderRef }

    let id: UUID
    let campaignID: UUID
    let amountMinor: Int
    let currencyCode: String
    let createdAt: Date
    private(set) var providerRef: String?
    private(set) var status: PaymentStatus = .pending
    private(set) var paidAt: Date?
    private(set) var receiptRef: String?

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

    mutating func recordFailure(providerRef: String? = nil) throws {
        if let providerRef = providerRef { try bindProviderReference(providerRef) }
        if status != .succeeded { status = .failed }
    }

    mutating func recordSuccess(providerRef: String, paidAt: Date, receiptRef: String? = nil) throws {
        try bindProviderReference(providerRef)
        status = .succeeded
        if self.paidAt == nil { self.paidAt = paidAt }
        if self.receiptRef == nil { self.receiptRef = receiptRef }
    }

    private mutating func bindProviderReference(_ reference: String) throws {
        let value = reference.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw PaymentError.missingProviderRef }
        guard providerRef == nil || providerRef == value else { throw PaymentError.conflictingProviderRef }
        providerRef = value
    }
}
