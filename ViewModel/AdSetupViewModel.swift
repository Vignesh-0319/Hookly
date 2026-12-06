import Foundation
import Observation

@MainActor @Observable
final class AdSetupViewModel {
    enum InputError: Error { case invalidDestination, unknownPage, draftChanged }
    enum Target { case website, messages }
    static let pages = [FacebookPage(id: "studio", name: "Studio Store"), FacebookPage(id: "campus", name: "Campus Goods")]
    static let accounts = [
        AdAccount(id: "demo-inr", name: "Studio INR", currencyCode: "INR", timeZoneID: "Asia/Kolkata", availability: .usable),
        AdAccount(id: "demo-paused", name: "Paused account", currencyCode: "INR", timeZoneID: "Asia/Kolkata", availability: .unavailable)
    ]
    private let draftID: UUID
    private let decimalSeparator: String
    var pageID: String
    var accountID: String
    var target = Target.website
    var destination = ""
    var location: String
    var budget: String
    var days: String

    init(draft: AdDraft, locale: Locale = .current) {
        draftID = draft.id
        decimalSeparator = locale.decimalSeparator ?? "."
        pageID = draft.pageID ?? ""
        accountID = draft.adAccountID
        location = draft.location ?? ""
        days = draft.durationDays.map(String.init) ?? ""
        if let paise = draft.dailyBudgetPaise {
            let fraction = abs(paise % 100)
            let sign = paise < 0 ? "-" : ""
            budget = sign + String(abs(paise / 100))
            if fraction != 0 {
                budget += decimalSeparator + (fraction < 10 ? "0" : "") + String(fraction)
            }
        } else {
            budget = ""
        }
        switch draft.destination {
        case .website(let url): destination = url.absoluteString
        case .messaging(let id): target = .messages; destination = id
        case nil: break
        }
    }

    func apply(to composer: AdComposerViewModel) throws {
        guard composer.draft.id == draftID else { throw InputError.draftChanged }
        guard Self.pages.contains(where: { $0.id == pageID }) else { throw InputError.unknownPage }
        guard Self.accounts.contains(where: { $0.id == accountID && $0.isSelectable }) else {
            throw AdSet.SetupError.unavailableAccount
        }
        let address = destination.trimmingCharacters(in: .whitespacesAndNewlines)
        let result: AdDestination? = target == .website ? URL(string: address).map(AdDestination.website) : .messaging(inboxID: address)
        guard let result, result.isValid else { throw InputError.invalidDestination }
        let area = location.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !area.isEmpty else { throw AdSet.SetupError.missingLocation }
        let paise = try budgetInPaise()
        guard let duration = Int(days.trimmingCharacters(in: .whitespacesAndNewlines)), duration > 0 else {
            throw AdSet.SetupError.invalidSchedule
        }
        composer.draft.pageID = pageID
        composer.draft.adAccountID = accountID
        composer.draft.destination = result
        composer.draft.location = area
        composer.draft.dailyBudgetPaise = paise
        composer.draft.durationDays = duration
    }

    private func budgetInPaise() throws -> Int {
        let parts = budget.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: decimalSeparator)
        guard parts.count <= 2, !parts[0].isEmpty else { throw AdSet.SetupError.invalidBudget }
        let fraction = parts.count == 2 ? parts[1] : ""
        guard parts.count == 1 || (1...2).contains(fraction.count) else { throw AdSet.SetupError.invalidBudget }

        // Assemble minor units directly so locale parsing cannot round or accept a partial input.
        let digits = parts[0] + fraction.padding(toLength: 2, withPad: "0", startingAt: 0)
        var normalized = ""
        for scalar in digits.unicodeScalars {
            guard scalar.properties.numericType == .decimal, let digit = scalar.properties.numericValue else {
                throw AdSet.SetupError.invalidBudget
            }
            normalized += String(Int(digit))
        }
        guard let paise = Int(normalized), paise > 0 else { throw AdSet.SetupError.invalidBudget }
        return paise
    }
}
