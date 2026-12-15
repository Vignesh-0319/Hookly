import Foundation
import Observation

@MainActor @Observable
final class AdSetupViewModel {
    enum InputError: Error { case invalidDestination, unknownPage, draftChanged }
    enum Sheet: CaseIterable { case account, destination, audience, budget }
    enum Target { case website, messages }
    static let pages = DemoAccountCatalog.pages
    static let accounts = DemoAccountCatalog.accounts
    private let draftID: UUID
    private let decimalSeparator: String
    var pageID: String
    var accountID: String
    var target = Target.website
    var destination = ""
    var location: String
    var ageRange: AdSet.AgeRange
    var placements: AdSet.Placements
    var budget: String
    var days: String

    init(draft: AdDraft, profile: UserProfile? = nil, locale: Locale = .current) {
        draftID = draft.id
        decimalSeparator = locale.decimalSeparator ?? "."
        pageID = draft.pageID ?? profile?.defaultPageID ?? ""
        accountID = draft.adAccountID.isEmpty ? profile?.defaultAdAccountID ?? "" : draft.adAccountID
        location = draft.location ?? "Across India"
        ageRange = draft.ageRange
        placements = draft.placements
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

    static func validateAccount(pageID: String, accountID: String) throws {
        guard pages.contains(where: { $0.id == pageID }) else { throw InputError.unknownPage }
        guard DemoAccountCatalog.selectableAccount(pageID: pageID, accountID: accountID) != nil else {
            throw AdSet.SetupError.unavailableAccount
        }
    }

    func apply(_ sheet: Sheet, to composer: AdComposerViewModel) throws {
        try apply([sheet], to: composer)
    }

    func apply(to composer: AdComposerViewModel) throws {
        try apply(Sheet.allCases, to: composer)
    }

    private func apply(_ sheets: [Sheet], to composer: AdComposerViewModel) throws {
        guard composer.draft.id == draftID else { throw InputError.draftChanged }
        var draft = composer.draft
        for sheet in sheets {
            switch sheet {
            case .account:
                try Self.validateAccount(pageID: pageID, accountID: accountID)
                draft.pageID = pageID
                draft.adAccountID = accountID
            case .destination:
                let address = destination.trimmingCharacters(in: .whitespacesAndNewlines)
                let result: AdDestination? = target == .website ? URL(string: address).map(AdDestination.website) : .messaging(inboxID: address)
                guard let result, result.isValid else { throw InputError.invalidDestination }
                draft.destination = result
            case .audience:
                let area = location.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !area.isEmpty else { throw AdSet.SetupError.missingLocation }
                draft.location = area
                draft.ageRange = ageRange
                draft.placements = placements
            case .budget:
                let text = days.trimmingCharacters(in: .whitespacesAndNewlines)
                let digits = text.hasPrefix("+") ? String(text.dropFirst()) : text
                guard let duration = positiveDecimalInteger(digits) else { throw AdSet.SetupError.invalidSchedule }
                draft.dailyBudgetPaise = try budgetInPaise()
                draft.durationDays = duration
            }
        }
        composer.draft = draft
    }

    private func budgetInPaise() throws -> Int {
        let parts = budget.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: decimalSeparator)
        guard parts.count <= 2, !parts[0].isEmpty else { throw AdSet.SetupError.invalidBudget }
        let fraction = parts.count == 2 ? parts[1] : ""
        guard parts.count == 1 || (1...2).contains(fraction.count) else { throw AdSet.SetupError.invalidBudget }

        // Assemble minor units directly so locale parsing cannot round or accept a partial input.
        let digits = parts[0] + fraction.padding(toLength: 2, withPad: "0", startingAt: 0)
        guard let paise = positiveDecimalInteger(digits) else { throw AdSet.SetupError.invalidBudget }
        return paise
    }

    private func positiveDecimalInteger(_ digits: String) -> Int? {
        var normalized = ""
        for scalar in digits.unicodeScalars {
            guard scalar.properties.numericType == .decimal, let digit = scalar.properties.numericValue else {
                return nil
            }
            normalized += String(Int(digit))
        }
        guard let value = Int(normalized), value > 0 else { return nil }
        return value
    }
}

extension AdSetupViewModel {
    var inputs: [String] {
        [pageID, accountID, target == .website ? "website" : "messages", destination,
         location, ageRange.rawValue, placements.rawValue, budget, days]
    }
    func syncDraft(in composer: AdComposerViewModel) {
        guard composer.draft.id == draftID else { return }
        for sheet in AdSetupViewModel.Sheet.allCases {
            do { try apply(sheet, to: composer) }
            catch {
                switch sheet {
                case .account: composer.draft.pageID = nil; composer.draft.adAccountID = ""
                case .destination: composer.draft.destination = nil
                case .audience: composer.draft.location = nil
                case .budget: composer.draft.dailyBudgetPaise = nil; composer.draft.durationDays = nil
                }
            }
        }
    }
}
