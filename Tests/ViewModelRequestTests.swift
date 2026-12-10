import Testing
@testable import Hookly

@MainActor
struct ViewModelRequestTests {
    @Test func staleCaptionCannotOverwriteEditsOrStopTheNextRequest() async {
        let generation = Requests<String>()
        let composer = AdComposerViewModel(
            service: DemoCampaignService(), available: { true }, generate: { _ in await generation.wait() }
        )
        composer.draft.productName = "Blue Hoodie"

        let first = Task { await composer.generateCaption() }
        await generation.waitForCount(1)
        #expect(composer.isGenerating)

        composer.draft.caption = "My draft caption"
        #expect(!composer.isGenerating)
        let second = Task { await composer.generateCaption() }
        await generation.waitForCount(2)

        generation.complete(0, with: "Old caption")
        await first.value
        #expect(composer.draft.caption == "My draft caption")
        #expect(composer.isGenerating)

        generation.complete(1, with: "  Current caption  ")
        await second.value
        #expect(composer.draft.caption == "Current caption")
        #expect(!composer.isGenerating)
    }

    @Test func staleDashboardFailureCannotOverwriteTheLatestLoad() async {
        let fetches = Requests<Result<[CampaignReport], FetchError>>()
        let dashboard = CampaignDashboardViewModel(fetch: { try await fetches.wait().get() })

        let first = Task { await dashboard.load() }
        await fetches.waitForCount(1)
        let second = Task { await dashboard.load() }
        await fetches.waitForCount(2)

        fetches.complete(1, with: .success([]))
        await second.value
        fetches.complete(0, with: .failure(.unavailable))
        await first.value
        guard case .empty = dashboard.state else {
            Issue.record("The older failure replaced the latest successful load")
            return
        }
    }

    private enum FetchError: Error { case unavailable }

    @MainActor
    private final class Requests<Value: Sendable> {
        private var pending: [CheckedContinuation<Value, Never>] = []

        func wait() async -> Value {
            await withCheckedContinuation { pending.append($0) }
        }

        func waitForCount(_ count: Int) async {
            while pending.count < count { await Task.yield() }
        }

        func complete(_ index: Int, with value: Value) {
            pending[index].resume(returning: value)
        }
    }
}
