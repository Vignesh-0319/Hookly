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

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            id: values.decode(UUID.self, forKey: .id),
            campaignID: values.decode(UUID.self, forKey: .campaignID),
            amountMinor: values.decode(Int.self, forKey: .amountMinor),
            currencyCode: values.decode(String.self, forKey: .currencyCode),
            createdAt: values.decode(Date.self, forKey: .createdAt)
        )
        let savedStatus = try values.decode(PaymentStatus.self, forKey: .status)
        if savedStatus == .succeeded {
            try recordSuccess(
                providerRef: values.decode(String.self, forKey: .providerRef),
                paidAt: values.decode(Date.self, forKey: .paidAt),
                receiptRef: values.decodeIfPresent(String.self, forKey: .receiptRef)
            )
        } else {
            for key in [CodingKeys.paidAt, .receiptRef] where values.contains(key) {
                guard try values.decodeNil(forKey: key) else {
                    throw DecodingError.dataCorruptedError(forKey: key, in: values,
                        debugDescription: "Only a succeeded payment can have payment confirmation details.")
                }
            }
            if let reference = try values.decodeIfPresent(String.self, forKey: .providerRef) {
                try bindProviderReference(reference)
            }
            status = savedStatus
        }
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
