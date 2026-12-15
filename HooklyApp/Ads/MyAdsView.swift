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
    @State private var model: CampaignManagementViewModel
    let edit: (AdDraft) -> Void

    init(service: DemoCampaignService, edit: @escaping (AdDraft) -> Void) {
        _model = State(initialValue: CampaignManagementViewModel(service: service))
        self.edit = edit
    }

    var body: some View {
        NavigationStack {
            List {
                Picker("Status", selection: $model.filter) {
                    Text("All").tag(CampaignManagementViewModel.Status?.none)
                    ForEach(CampaignManagementViewModel.Status.allCases, id: \.self) {
                        Text($0.label).tag(Optional($0))
                    }
                }.pickerStyle(.menu)
                ForEach(model.visibleAccountErrors) { draft in
                    Button("Review account · " + draft.productName) { edit(draft) }
                }
                ForEach(model.visibleDrafts) { draft in
                    Button {
                        edit(draft)
                    } label: {
                        LabeledContent(
                            draft.productName.isEmpty ? "Untitled ad" : draft.productName, value: "Draft")
                    }
                }
                ForEach(model.visibleCampaigns, id: \.campaign.id) { record in
                    NavigationLink {
                        CampaignDetailView(model: model, id: record.campaign.id)
                    } label: {
                        LabeledContent(record.campaign.name, value: record.managementStatus.label)
                    }
                }
                if model.visibleAccountErrors.isEmpty && model.visibleDrafts.isEmpty
                    && model.visibleCampaigns.isEmpty
                {
                    ContentUnavailableView("No ads here yet", systemImage: "rectangle.stack")
                }
            }.navigationTitle("My ads").scrollContentBackground(.hidden).background(Color.canvas)
        }
    }
}

private struct CampaignDetailView: View {
    let model: CampaignManagementViewModel
    let id: UUID
    @State private var problem: String?
    @State private var confirm = false

    var body: some View {
        Form {
            if let record = model.selectedCampaign {
                Section(record.campaign.name) {
                    LabeledContent("Status", value: record.managementStatus.label)
                    LabeledContent("Daily budget", value: rupees(record.adSet.dailyBudgetPaise))
                    LabeledContent("Max spend", value: rupees(record.payment.amountMinor))
                    LabeledContent("Area", value: record.adSet.location)
                    Text("Demo · ₹0 spent")
                }
                Section("Creative") {
                    ForEach(record.creative.mediaReferences, id: \.self) { PhotoView(path: $0) }
                    Text(record.creative.caption)
                }
                switch record.managementStatus {
                case .paused: Button("Activate") { confirm = true }
                case .inReview: Button("Approve demo review") { perform(.approveDemoReview) }
                case .active: Button("Pause ad") { perform(.pause) }
                case .failed: Button("Retry submission") { perform(.retry) }
                }
                if let problem { Text(problem).foregroundStyle(.red) }
            }
        }.navigationTitle("Ad details")
            .onAppear { model.selectedCampaignID = id }
            .confirmationDialog("Activate this demo ad?", isPresented: $confirm, titleVisibility: .visible) {
                Button("Activate") { perform(.activate) }
            }
    }

    private func perform(_ action: CampaignManagementViewModel.Action) {
        do {
            try model.perform(action, on: id)
            problem = nil
        } catch { problem = error.localizedDescription }
    }
}
