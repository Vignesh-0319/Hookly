import SwiftUI

struct SetupFields: View {
    @Bindable var setup: AdSetupViewModel

    let draft: AdDraft

    private func heading(_ title: String, _ requirement: AdDraft.Requirement) -> some View {
        HStack {
            Text(title)
            if draft.isComplete(requirement) {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).accessibilityLabel("Complete")
            }
        }
    }

    var body: some View {
        Section {
            Picker("Goal", selection: $setup.target) {
                Text("Website").tag(AdSetupViewModel.Target.website)
                Text("Messages").tag(AdSetupViewModel.Target.messages)
            }.pickerStyle(.segmented).onChange(of: setup.target) { setup.destination = "" }
            TextField(setup.target == .website ? "https://example.com" : "Inbox ID", text: $setup.destination)
                .keyboardType(setup.target == .website ? .URL : .default)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
        } header: {
            heading("Destination", .destination)
        }
        Section {
            TextField("City or state", text: $setup.location)
            Picker("Age", selection: $setup.ageRange) {
                Text("18+").tag(AdSet.AgeRange.adults18Plus)
                Text("25–44").tag(AdSet.AgeRange.ages25To44)
                Text("45+").tag(AdSet.AgeRange.ages45Plus)
            }
            Picker("Placements", selection: $setup.placements) {
                Text("Automatic").tag(AdSet.Placements.automatic)
                Text("Feeds").tag(AdSet.Placements.feeds)
                Text("Stories and Reels").tag(AdSet.Placements.storiesAndReels)
            }
        } header: {
            heading("Audience", .location)
        }
        Section {
            LabeledContent("Daily budget (₹)") {
                TextField("Amount", text: $setup.budget).multilineTextAlignment(.trailing).keyboardType(
                    .decimalPad)
            }
            LabeledContent("Days") {
                TextField("Days", text: $setup.days).multilineTextAlignment(.trailing).keyboardType(.numberPad)
            }
        } header: {
            heading("Budget and duration", .budgetAndDuration)
        }
        Section {
            Picker("Page", selection: $setup.pageID) {
                ForEach(AdSetupViewModel.pages) { Text($0.name).tag($0.id) }
            }
            Picker("Account", selection: $setup.accountID) {
                ForEach(AdSetupViewModel.accounts.filter(\.isSelectable)) { Text($0.name).tag($0.id) }
            }
        } header: {
            heading("Advertising account", .pageAndAccount)
        }
    }
}
