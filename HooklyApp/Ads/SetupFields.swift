import SwiftUI

extension AdSetupViewModel.Sheet: Identifiable {
  var id: Self { self }
  var label: String {
    switch self {
    case .destination: "Destination"
    case .audience: "Ad locations"
    case .budget: "Budget and duration"
    case .account: "Page and ad account"
    }
  }
}

struct SetupFields: View {
  let composer: AdComposerViewModel
  let seller: UserProfile
  @State private var sheet: AdSetupViewModel.Sheet?
  var body: some View {
    let draft = composer.draft
    row(.destination, draft.destinationText, draft.isComplete(.destination))
    row(.audience, draft.location ?? "Across India", draft.isComplete(.location))
    row(.budget, draft.schedule, draft.isComplete(.budgetAndDuration))
    row(
      .account,
      draft.isComplete(.pageAndAccount) ? draft.accountText : "Choose a connected Page and account",
      draft.isComplete(.pageAndAccount)
    )
    .sheet(item: $sheet) { section in
      SetupSheet(section: section, composer: composer, seller: seller)
    }
  }

  func row(_ section: AdSetupViewModel.Sheet, _ value: String, _ done: Bool) -> some View {
    Button {
      sheet = section
    } label: {
      HStack {
        VStack(alignment: .leading, spacing: 5) {
          Text(section.label + " · Required").font(.footnote.weight(.semibold))
          Text(value).foregroundStyle(Color.adMuted)
        }
        Spacer()
        if done {
          Image(systemName: "checkmark.circle.fill").foregroundStyle(Color(rgb: 0x1b6b40))
            .accessibilityLabel("Complete")
        } else {
          Image(systemName: "chevron.right").font(.caption)
        }
      }.padding(14).background(Color.panel, in: RoundedRectangle(cornerRadius: 14))
    }.buttonStyle(.plain)
  }
}

private struct SetupSheet: View {
  let section: AdSetupViewModel.Sheet
  let composer: AdComposerViewModel
  @State private var setup: AdSetupViewModel
  @State private var entering = false
  @State private var error: String?
  @FocusState private var focus: Bool
  @Environment(\.dismiss) private var dismiss
  init(section: AdSetupViewModel.Sheet, composer: AdComposerViewModel, seller: UserProfile) {
    self.section = section
    self.composer = composer
    let input = AdSetupViewModel(draft: composer.draft, profile: seller)
    if input.days.isEmpty { input.days = "7" }
    if input.budget.isEmpty { input.budget = "500" }
    if input.pageID.isEmpty { input.pageID = AdSetupViewModel.pages.first?.id ?? "" }
    if !AdSetupViewModel.accounts.contains(where: { $0.id == input.accountID && $0.isSelectable }) {
      input.accountID = AdSetupViewModel.accounts.first(where: \.isSelectable)?.id ?? ""
    }
    _setup = State(initialValue: input)
  }

  var height: CGFloat {
    if entering { return 360 }
    switch section {
    case .destination: return 250
    case .audience: return 405
    default: return 320
    }
  }
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 14) {
        HStack {
          Text(
            entering ? (section == .destination ? "Website URL" : "City or state") : section.label
          ).font(.title2.bold())
          Spacer()
          Button {
            dismiss()
          } label: {
            Image(systemName: "xmark").frame(width: 44, height: 44).background(
              Color.mintPanel, in: Circle())
          }.accessibilityLabel("Close")
        }
        if entering {
          entry
        } else {
          switch section {
          case .destination:
            Text("Choose where buyers go when they tap your ad.").font(.subheadline)
              .foregroundStyle(Color.adMuted)
            Button("Visit my website") {
              if setup.target != .website { setup.destination = "" }
              setup.target = .website
              entering = true
            }.buttonStyle(AdButton.chip())
            Button("Use WhatsApp Business") {
              setup.target = .messages
              setup.destination = "whatsapp-business"
              save()
            }.buttonStyle(AdButton.chip(true))
          case .audience:
            Text("Choose where your ad should run.").font(.subheadline).foregroundStyle(
              Color.adMuted)
            HStack {
              Button("Across India") { setup.location = "Across India" }.buttonStyle(
                AdButton.chip(setup.location == "Across India"))
              Button(setup.location == "Across India" ? "Choose city or state" : setup.location) {
                if setup.location == "Across India" { setup.location = "" }
                entering = true
              }.buttonStyle(AdButton.chip(setup.location != "Across India"))
            }
            choices(
              "Audience age", ["18+", "25–44", "45+"], [.adults18Plus, .ages25To44, .ages45Plus],
              $setup.ageRange)
            choices(
              "Placements", ["Automatic", "Feeds", "Stories & Reels"],
              [.automatic, .feeds, .storiesAndReels], $setup.placements)
            Button("Save audience", action: save).buttonStyle(AdButton.chip(true))
          case .budget:
            choices(
              "Daily budget", ["₹100", "₹300", "₹500", "₹1,000"], ["100", "300", "500", "1000"],
              $setup.budget)
            choices(
              "Duration", ["3 days", "7 days", "14 days", "30 days"], ["3", "7", "14", "30"],
              $setup.days)
            Button("Save budget", action: save).buttonStyle(AdButton.chip(true)).padding(.top, 8)
          case .account:
            let pages = AdSetupViewModel.pages
            let accounts = AdSetupViewModel.accounts.filter(\.isSelectable)
            choices("Facebook Page", pages.map(\.name), pages.map(\.id), $setup.pageID)
            choices("Ad account", accounts.map(\.name), accounts.map(\.id), $setup.accountID)
            Button("Save account", action: save).buttonStyle(AdButton.chip(true)).padding(.top, 8)
          }
        }
        if let error { Text(error).foregroundStyle(.red).font(.footnote) }
      }.padding(20).padding(.top, 4)
    }.adScreen().presentationDetents([.height(height), .large]).presentationDragIndicator(.visible)
      .presentationCornerRadius(28)
  }
  @ViewBuilder var entry: some View {
    let website = section == .destination
    Text(
      website
        ? "Enter the page buyers should open, or use the example below."
        : "Enter a city or state in India."
    ).foregroundStyle(Color.adMuted)
    TextField("", text: website ? $setup.destination : $setup.location, axis: .vertical)
      .accessibilityLabel(website ? "Website URL" : "City or state")
      .textInputAutocapitalization(website ? .never : .words).autocorrectionDisabled().keyboardType(
        website ? .URL : .default
      )
      .focused($focus).frame(minHeight: 76, alignment: .top).card().onAppear { focus = true }
    Button(website ? "Use example link" : "Jaipur") {
      if website { setup.destination = "https://example.com" } else { setup.location = "Jaipur" }
    }.buttonStyle(AdButton.chip(expand: false))
    Button(website ? "Save website" : "Save location", action: save).buttonStyle(
      AdButton.chip(true))
  }

  func choices<T: Equatable>(
    _ title: String, _ labels: [String], _ values: [T], _ selection: Binding<T>
  ) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(title).font(.subheadline.bold())
      HStack(spacing: 4) {
        ForEach(values.indices, id: \.self) { i in
          Button(labels[i]) { selection.wrappedValue = values[i] }.buttonStyle(
            AdButton.chip(selection.wrappedValue == values[i]))
        }
      }
    }
  }
  func save() {
    do {
      try setup.apply(section, to: composer)
      dismiss()
    } catch {
      self.error =
        section == .destination
        ? "Enter a valid website starting with https:// or http://"
        : "Check your selection and try again."
      focus = false
    }
  }
}
