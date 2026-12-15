import SwiftUI

struct AdPreviewView: View {
    let draft: AdDraft
    let service: DemoCampaignService
    let finish: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(AdSetupViewModel.pages.first { $0.id == draft.pageID }?.name ?? "Page").font(.headline)
                Text("Sponsored").font(.caption).foregroundStyle(.secondary)
                Text(draft.caption)
                TabView {
                    ForEach(draft.photos) { PhotoView(path: $0.imagePath) }
                }.tabViewStyle(.page(indexDisplayMode: draft.photos.count > 1 ? .always : .never))
                    .aspectRatio(1, contentMode: .fit).background(Color.mintPanel)
                if case .website(let url) = draft.destination {
                    Text(url.absoluteString).font(.footnote)
                    Text("Shop now").bold()
                } else {
                    Text("Send message").bold()
                }
            }.card().padding()
        }.navigationTitle("Ad preview").background(Color.canvas)
            .safeAreaInset(edge: .bottom) {
                NavigationLink("Continue to checkout") {
                    CheckoutView(draft: draft, service: service, finish: finish)
                }.buttonStyle(PrimaryButton()).padding()
            }
    }
}

private struct CheckoutView: View {
    @State private var launch: CampaignLaunchViewModel
    let finish: () -> Void

    init(draft: AdDraft, service: DemoCampaignService, finish: @escaping () -> Void) {
        _launch = State(initialValue: CampaignLaunchViewModel(draft: draft, service: service))
        self.finish = finish
    }

    var body: some View {
        Form {
            if let result = launch.result {
                Section("Payment confirmed") {
                    Label("Paused · ₹0 spent", systemImage: "checkmark.circle.fill")
                    Text(rupees(result.payment.amountMinor))
                    Text("Your demo campaign is ready. Activate it from My ads.")
                    Button("Go to My ads", action: finish).buttonStyle(PrimaryButton())
                }
            } else if let daily = launch.draft.dailyBudgetPaise, let days = launch.draft.durationDays {
                let total = daily.multipliedReportingOverflow(by: days)
                Section("Campaign") {
                    LabeledContent("Daily budget", value: rupees(daily))
                    LabeledContent("Days", value: String(days))
                    LabeledContent(
                        "Maximum spend", value: total.overflow ? "Invalid budget" : rupees(total.partialValue))
                }
                Section("Demo payment") {
                    Picker("Sample card", selection: $launch.sampleCard) {
                        Text("Approved").tag(DemoCampaignService.SampleCard.approved)
                        Text("Declined").tag(DemoCampaignService.SampleCard.declined)
                    }
                    Text("No money is charged and no ad is sent to Meta.")
                    if let message = launch.message { Text(message).foregroundStyle(.red) }
                    Button(
                        launch.checkoutFailure == nil ? "Confirm demo payment" : "Retry payment",
                        action: launch.checkout
                    )
                    .buttonStyle(PrimaryButton()).disabled(total.overflow)
                }
            }
        }.navigationTitle("Checkout").navigationBarBackButtonHidden(launch.result != nil)
    }
}
