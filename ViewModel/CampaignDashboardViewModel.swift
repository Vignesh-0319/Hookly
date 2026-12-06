import Foundation
import Observation

@MainActor @Observable
final class CampaignDashboardViewModel {
    enum State {
        case loading
        case empty
        case failed
        case populated([CampaignReport])
    }

    private(set) var state = State.loading
    private let fetch: @MainActor () async throws -> [CampaignReport]
    private var latestRequest: UUID?

    init(fetch: @escaping @MainActor () async throws -> [CampaignReport]) {
        self.fetch = fetch
    }

    func load() async {
        let request = UUID()
        latestRequest = request
        state = .loading

        do {
            let reports = try await fetch()
            guard latestRequest == request else { return }
            state = reports.isEmpty ? .empty : .populated(reports)
        } catch {
            guard latestRequest == request else { return }
            state = .failed
        }
    }
}
