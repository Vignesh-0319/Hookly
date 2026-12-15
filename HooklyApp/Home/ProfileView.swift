import SwiftUI

struct ProfileView: View {
    let session: AppSessionViewModel
    let seller: UserProfile
    @Environment(\.dismiss) private var dismiss
    @State private var editor: ProfileViewModel?
    @State private var problem: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Demo profile") { Text(seller.displayName) }
                if let editor { preferences(editor) }
                if let problem { Text(problem).foregroundStyle(.red) }
                Section("Demo payments") {
                    if session.campaigns.campaignRecords.isEmpty { Text("No payments yet") }
                    ForEach(session.campaigns.campaignRecords, id: \.payment.id) { record in
                        LabeledContent(record.campaign.name, value: rupees(record.payment.amountMinor))
                    }
                }
                Button("Sign out", role: .destructive) { session.signOut() }
            }.navigationTitle("Profile")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
                .task {
                    do { editor = try session.profileEditor(for: seller) } catch {
                        problem = "Unable to load preferences."
                    }
                }
        }
    }

    private func preferences(_ editor: ProfileViewModel) -> some View {
        @Bindable var editor = editor
        return Section("Preferences") {
            Picker("Appearance", selection: $editor.theme) {
                Text("System").tag(ThemePreference.system)
                Text("Light").tag(ThemePreference.light)
                Text("Dark").tag(ThemePreference.dark)
            }
            Picker("Page", selection: $editor.defaultPageID) {
                ForEach(AdSetupViewModel.pages) { Text($0.name).tag(Optional($0.id)) }
            }
            Picker("Ad account", selection: $editor.defaultAdAccountID) {
                ForEach(AdSetupViewModel.accounts.filter(\.isSelectable)) { Text($0.name).tag(Optional($0.id)) }
            }
            Button("Save preferences") {
                do {
                    try editor.save()
                    session.returnHome()
                    dismiss()
                } catch { problem = "Unable to save preferences." }
            }
        }
    }
}
