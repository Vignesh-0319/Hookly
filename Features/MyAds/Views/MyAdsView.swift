import SwiftUI

extension CampaignManagementViewModel.Status {
  var label: String {
    switch self {
    case .paused: "Paused"
    case .active: "Active"
    case .inReview: "In review"
    case .failed: "Error"
    }
  }
}

struct MyAdsView: View {
  typealias Status = CampaignManagementViewModel.Status
  let seller: UserProfile
  let profile: () -> Void
  let edit: (AdDraft) -> Void
  @State private var model: CampaignManagementViewModel
  @State private var path: [UUID] = []

  init(
    seller: UserProfile, profile: @escaping () -> Void, service: DemoCampaignService,
    edit: @escaping (AdDraft) -> Void
  ) {
    self.seller = seller
    self.profile = profile
    _model = State(initialValue: CampaignManagementViewModel(service: service))
    self.edit = edit
  }

  private var summary: String {
    if let filter = model.filter {
      let n = model.count(for: filter)
      return n == 0 ? "No \(filter.label.lowercased()) ads" : "\(filter.label) \(n)"
    }
    return Status.allCases.map { "\($0.label) \(model.count(for:$0))" }.joined(separator: " · ")
  }

  var body: some View {
    NavigationStack(path: $path) {
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          NavigationHeader(seller: seller, profile: profile).padding(.top, 8)
          Text("My ads").adTitle()
          Text(summary).font(.footnote).foregroundStyle(Color.adMuted)
          HStack(spacing: 4) {
            ForEach([nil] + Status.allCases.map(Optional.some), id: \.self) { status in
              let current = status == model.filter
              Button {
                model.filter = status
              } label: {
                Text(status?.label ?? "All").font(.caption.weight(current ? .semibold : .regular))
                  .minimumScaleFactor(0.75).lineLimit(1).frame(maxWidth: .infinity, minHeight: 40)
                  .background(
                    current ? Color.mintPanel : Color.panel, in: RoundedRectangle(cornerRadius: 9)
                  )
                  .overlay {
                    if current {
                      RoundedRectangle(cornerRadius: 9).stroke(Color.ink, lineWidth: 1.4)
                    }
                  }
              }.accessibilityAddTraits(current ? .isSelected : [])
            }
          }.padding(3).background(Color.mintPanel, in: RoundedRectangle(cornerRadius: 12))
          ForEach(model.visibleAccountErrors) { draft in
            listing(draft, "Error · Not submitted · No charge", "See what happened", error: true) {
              path.append(draft.id)
            }
          }
          ForEach(model.visibleDrafts) { draft in
            listing(draft, "Draft", "Continue editing") { edit(draft) }
          }
          ForEach(model.visibleCampaigns, id: \.campaign.id) { record in
            if let draft = record.draft {
              let status = record.managementStatus
              listing(
                draft, status.label + " · Demo",
                status == .failed ? "See what happened" : "View ad details",
                error: status == .failed
              ) { path.append(record.campaign.id) }
            }
          }
          Button("Create another ad") {
            model.filter = nil
            edit(AdDraft())
          }.buttonStyle(AdButton())
        }.padding(.horizontal, 20).padding(.bottom, 16)
      }.adScreen()
        .navigationDestination(for: UUID.self) { id in
          CampaignDetailView(model: model, id: id) { draft in
            path = []
            model.filter = nil
            edit(draft)
          }
        }
    }
  }

  func listing(
    _ draft: AdDraft, _ status: String, _ action: String, error: Bool = false,
    tap: @escaping () -> Void
  ) -> some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(draft.productName.isEmpty ? "Your product · Sample ad" : draft.productName)
      Text(status).font(.footnote).foregroundStyle(error ? Color.red : .ink)
      if let daily = draft.dailyBudgetPaise, let days = draft.durationDays,
        draft.isComplete(.budgetAndDuration)
      {
        Text("\(draft.schedule)\n\(amount(daily * days)) max spend · ₹0 spent").font(.footnote)
      }
      Button(action, action: tap).buttonStyle(AdButton.secondary)
    }.card().overlay { RoundedRectangle(cornerRadius: 18).stroke(.secondary.opacity(0.12)) }
  }
}

private struct CampaignDetailView: View {
  let model: CampaignManagementViewModel
  let id: UUID
  let edit: (AdDraft) -> Void
  @State private var problem: String?
  @State private var confirm = false
  @State private var creative = false
  @State private var review = false
  private var record: CampaignRecord? {
    model.selectedCampaign?.campaign.id == id ? model.selectedCampaign : nil
  }
  private var status: CampaignManagementViewModel.Status { record?.managementStatus ?? .failed }
  private var message: (String, String) {
    switch status {
    case .paused:
      (
        "Paid · Ready to activate",
        "Payment and activation are separate. Activate this ad when you’re ready to start its simulated review."
      )
    case .inReview:
      ("Your ad is in review", "Simulated review in progress. Your ad isn’t live yet.")
    case .active: ("Active in the demo", "Simulated delivery only. No real money is being spent.")
    case .failed:
      record == nil
        ? (
          "Not submitted · No charge",
          "Check which Page and ad account to use. Then review your ad and retry."
        ) : ("Submission failed", "Retry your demo submission without paying again.")
    }
  }
  var body: some View {
    VStack(spacing: 0) {
      HStack {
        AdBack()
        Spacer()
      }.padding(.horizontal, 20).padding(.top, 6)
      if let draft = record?.draft ?? model.visibleAccountErrors.first(where: { $0.id == id }) {
        ScrollView {
          VStack(alignment: .leading, spacing: 20) {
            Text("Ad details").adTitle()
            Text("Campaign").font(.footnote).foregroundStyle(Color.adMuted)
            Text(draft.productName.isEmpty ? "Your product · Ad 1" : draft.productName).font(
              .title2.bold())
            Text(status.label).font(.footnote.bold()).foregroundStyle(
              status == .failed ? Color.red : .ink)
            Text(draft.accountText).font(.footnote).foregroundStyle(Color.adMuted)
            VStack(alignment: .leading, spacing: 12) {
              Text(message.0).font(.headline)
              Text(message.1).font(.footnote)
            }.card(fill: .mintPanel)
            if !draft.photos.isEmpty {
              CreativeMedia(draft: draft).frame(height: 209).clipShape(
                RoundedRectangle(cornerRadius: 18))
            }
            VStack(spacing: 14) {
              LabeledContent("Daily budget", value: draft.dailyBudgetPaise.map(amount) ?? "—")
              LabeledContent("Campaign length", value: "\(draft.durationDays ?? 0) days")
              LabeledContent(
                "Max spend", value: record.map { amount($0.payment.amountMinor) } ?? "—")
              LabeledContent("Amount spent", value: "₹0")
              Button("Creative & caption  ›") { creative = true }.buttonStyle(AdButton.secondary)
            }.card()
            Text("Created → Paused → Activated\nIn review → Active").font(.footnote)
              .foregroundStyle(Color.adMuted)
            if let problem { Text(problem).foregroundStyle(.red) }
          }.padding(.horizontal, 20).padding(.vertical, 14)
        }
        Group {
          switch status {
          case .paused: Button("Activate ad") { confirm = true }
          case .inReview: Button("View status") { review = true }
          case .active: Button("Pause ad") { perform(.pause) }
          case .failed:
            Button(record == nil ? "Review account" : "Retry submission") {
              if record == nil { edit(draft) } else { perform(.retry) }
            }
          }
        }.buttonStyle(AdButton()).padding(.horizontal, 20).padding(.vertical, 8)
          .sheet(isPresented: $confirm) {
            VStack(spacing: 20) {
              HStack {
                Button("Close") { confirm = false }
                Spacer()
                Text("Start demo review?").font(.headline)
                Spacer()
              }
              VStack(alignment: .leading, spacing: 12) {
                Text(
                  "Planned budget · \(amount(record?.payment.amountMinor ?? 0)) over \(draft.durationDays ?? 0) days"
                ).font(.headline)
                Text("Submit this demo ad for review.\nDelivery spend is still ₹0.")
                Button("Not yet") { confirm = false }.buttonStyle(AdButton.secondary)
              }.card()
              Spacer(minLength: 0)
              Button("Simulate review") {
                confirm = false
                perform(.activate)
              }.buttonStyle(AdButton())
            }.padding(20).padding(.top, 14).adScreen().presentationDetents([.height(380), .large])
              .presentationDragIndicator(.visible)
          }
          .alert("Your ad is in review", isPresented: $review) {
            Button("Approve demo review") { perform(.approveDemoReview) }
            Button("Close", role: .cancel) {}
          } message: {
            Text(message.1)
          }
          .fullScreenCover(isPresented: $creative) {
            ScrollView {
              VStack(alignment: .leading, spacing: 20) {
                AdBack()
                Text("Campaign creative").adTitle()
                VStack(alignment: .leading, spacing: 20) {
                  LabeledContent("Caption", value: draft.caption)
                  LabeledContent("Call to action", value: draft.cta)
                  LabeledContent("Destination", value: draft.destinationText)
                  LabeledContent(
                    "Background",
                    value: draft.photos.contains { $0.background != nil } ? "Custom" : "Original")
                }.card().padding(.top, 80)
                Button("Back to ad") { creative = false }.buttonStyle(AdButton())
              }.padding(20)
            }.adScreen()
          }
      }
    }.adScreen().onAppear { model.selectedCampaignID = id }
  }

  private func perform(_ action: CampaignManagementViewModel.Action) {
    do {
      try model.perform(action, on: id)
      problem = nil
    } catch { problem = error.localizedDescription }
  }
}
