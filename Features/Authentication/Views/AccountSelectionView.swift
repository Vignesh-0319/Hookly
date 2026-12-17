import SwiftUI

struct AccountSelectionView: View {
    let session: AppSessionViewModel
    @State private var page = ""
    @State private var account = ""
    @State private var error: String?

    private var ready: Bool {
        (try? AdSetupViewModel.validateAccount(pageID: page, accountID: account)) != nil
    }

    private var heading: String {
        if ready { return "Review your selections" }
        if !page.isEmpty { return "Choose your ad account" }
        if !account.isEmpty { return "Choose your Page" }
        return "Choose your Page and ad account."
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Button(action: session.backToConnection) {
                    Label("Back", systemImage: "chevron.left").frame(minHeight: 44)
                }
                Text(heading).font(.largeTitle.bold()).tracking(-1)
                choices("Page", AdSetupViewModel.pages.map { ($0.id, $0.name) }, $page)
                choices(
                    "Ad account", AdSetupViewModel.accounts.filter(\.isSelectable).map { ($0.id, $0.name) },
                    $account)
                if let error { Text(error).foregroundStyle(.red) }
            }.padding(.horizontal, 20)
        }.safeAreaInset(edge: .bottom) {
            Button("Continue") {
                do { try session.chooseAccount(pageID: page, accountID: account) } catch {
                    self.error = "Couldn’t save your selection. Please try again."
                }
            }.buttonStyle(PrimaryButton()).disabled(!ready).padding(20)
        }.background(Color.canvas)
    }

    private func choices(_ title: String, _ values: [(String, String)], _ selection: Binding<String>) -> some View
    {
        VStack(alignment: .leading, spacing: 12) {
            Text(selection.wrappedValue.isEmpty ? title : title + " selected").font(.footnote).foregroundStyle(
                .secondary)
            VStack(spacing: 0) {
                ForEach(values, id: \.0) { id, name in
                    Button {
                        selection.wrappedValue = selection.wrappedValue == id ? "" : id
                    } label: {
                        HStack {
                            Text(name)
                            Spacer()
                            if selection.wrappedValue == id { Image(systemName: "checkmark") }
                        }.frame(minHeight: 46).contentShape(Rectangle())
                    }.accessibilityAddTraits(selection.wrappedValue == id ? .isSelected : [])
                    Divider()
                }
            }.card()
        }
    }
}
