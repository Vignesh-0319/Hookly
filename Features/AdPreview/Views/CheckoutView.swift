import SwiftUI

struct CheckoutView: View {
  @State private var launch: CampaignLaunchViewModel
  @Environment(\.dismiss) private var dismiss
  let finish: () -> Void

  init(draft: AdDraft, service: DemoCampaignService, finish: @escaping () -> Void) {
    _launch = State(initialValue: CampaignLaunchViewModel(draft: draft, service: service))
    self.finish = finish
  }
  private var total: String {
    let value = (launch.draft.dailyBudgetPaise ?? 0).multipliedReportingOverflow(
      by: launch.draft.durationDays ?? 0)
    return value.overflow ? "Invalid budget" : amount(value.partialValue)
  }
  var body: some View {
    VStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          AdBack(action: launch.result == nil ? nil : finish)
          if launch.result != nil {
            Text("Payment confirmed.").adTitle()
            Text("Ready to activate. Your ad isn’t live yet.").font(.footnote).foregroundStyle(
              Color.adMuted)
            Image(systemName: "checkmark").font(.system(size: 54)).padding(.vertical, 14)
            VStack(alignment: .leading, spacing: 14) {
              Text("Paused").font(.headline)
              Text("Actual spend ₹0").font(.footnote)
            }.card()
            VStack(alignment: .leading, spacing: 12) {
              ForEach(
                [
                  "Campaign created", "Added to My ads", "Ready to activate · Paused",
                  "Not live yet",
                ], id: \.self
              ) { line in
                Text("•  " + line)
                Divider()
              }
            }.card()
          } else {
            Text("Stripe checkout").adTitle()
            if launch.checkoutFailure == .cardDeclined {
              Text("Sample checkout · No real charge.").font(.footnote)
              Text(total + " INR").adTitle()
              VStack(alignment: .leading, spacing: 12) {
                Text("Payment could not be completed.").font(.title3.bold()).foregroundStyle(.red)
                Text("This card was declined. Choose another card to continue.")
              }.card()
              Button(
                launch.sampleCard == .approved
                  ? "Sample card · ending 4242" : "Use another sample card"
              ) { launch.sampleCard = .approved }.buttonStyle(AdButton.secondary)
            } else {
              Text("stripe  Link").font(.title2.bold()).foregroundStyle(Color(rgb: 0x6953d1))
              Text("Hookly").font(.footnote).foregroundStyle(Color.adMuted)
              Text("Prepaid campaign budget")
              Text(total + " INR").adTitle()
              VStack(alignment: .leading, spacing: 14) {
                Text("Email").font(.caption).foregroundStyle(Color.adMuted)
                Text("vignesh@example.com")
                Menu {
                  Button("Approved · 4242") { launch.sampleCard = .approved }
                  Button("Declined · 0002") { launch.sampleCard = .declined }
                } label: {
                  Text(
                    "Stripe Link · ending \(launch.sampleCard == .approved ? "4242":"0002") (sample)"
                  ).font(.subheadline)
                }
              }.card()
              Text("Sample checkout · No real charge.").font(.footnote).foregroundStyle(
                Color.adMuted)
              Button("Back to summary") { dismiss() }.buttonStyle(AdButton.secondary)
              if let error = launch.message { Text(error).foregroundStyle(.red) }
            }
          }
        }.padding(.horizontal, 20).padding(.top, 6)
      }
      Group {
        if launch.result != nil {
          Button("See my ads", action: finish).buttonStyle(AdButton())
        } else if launch.checkoutFailure == .cardDeclined {
          Button("Try again", action: launch.checkout).buttonStyle(AdButton())
        } else {
          Button("Pay " + total, action: launch.checkout).buttonStyle(
            AdButton(fill: Color(rgb: 0x6654ca)))
        }
      }.dockAction()
    }.adScreen()
  }
}
