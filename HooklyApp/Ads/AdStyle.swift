import SwiftUI

extension Color {
  init(rgb: Int) {
    self.init(
      red: Double((rgb >> 16) & 255) / 255, green: Double((rgb >> 8) & 255) / 255,
      blue: Double(rgb & 255) / 255)
  }
  static let adMuted = Color(
    uiColor: UIColor {
      $0.userInterfaceStyle == .dark
        ? .lightGray : UIColor(red: 0.39, green: 0.46, blue: 0.42, alpha: 1)
    })
}

func amount(_ paise: Int) -> String {
  rupees(paise).replacingOccurrences(of: ".00", with: "")
}

struct AdButton: ButtonStyle {
  var fill: Color = .forest
  var text: Color = .white
  var compact = false
  var expand = true
  @Environment(\.isEnabled) private var enabled
  static var secondary: Self { Self(fill: .mintPanel, text: .ink) }
  static func chip(_ selected: Bool = false, expand: Bool = true) -> Self {
    Self(
      fill: selected ? .forest : .mintPanel, text: selected ? .white : .ink, compact: true,
      expand: expand)
  }
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.font(.system(size: compact ? 14 : 17, weight: .semibold))
      .foregroundStyle(enabled ? text : Color.adMuted)
      .minimumScaleFactor(0.8).multilineTextAlignment(.center)
      .padding(.horizontal, compact && expand ? 4 : 12)
      .frame(maxWidth: expand ? .infinity : nil, minHeight: compact ? 44 : 50)
      .background(
        enabled ? fill : Color.mintPanel, in: RoundedRectangle(cornerRadius: compact ? 14 : 25)
      )
      .opacity(configuration.isPressed ? 0.72 : 1)
  }
}

struct AdHeader: View {
  let seller: UserProfile
  let profile: () -> Void
  var body: some View {
    HStack {
      Text("hookly.").font(.headline)
      Spacer()
      Button(action: profile) {
        AsyncImage(url: seller.facebookPictureURL) { phase in
          if let image = phase.image {
            image.resizable().scaledToFill()
          } else {
            Text(
              seller.displayName.split(separator: " ").prefix(2).compactMap(\.first).map(
                String.init
              ).joined()
            ).font(.footnote.bold())
          }
        }.frame(width: 44, height: 44).background(Color.mintPanel).clipShape(Circle())
      }.accessibilityLabel("Profile")
    }.padding(.top, 8)
  }
}

struct AdBack: View {
  var action: (() -> Void)? = nil
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    Button {
      if let action { action() } else { dismiss() }
    } label: {
      HStack(spacing: 5) {
        Image(systemName: "chevron.left").fontWeight(.medium)
        Text("Back")
      }.frame(minHeight: 44)
    }.foregroundStyle(Color.ink)
  }
}

extension View {
  func adTitle(_ size: CGFloat = 34) -> some View {
    font(.system(size: size, weight: .bold)).tracking(-0.9).foregroundStyle(Color.ink)
      .frame(maxWidth: .infinity, alignment: .leading)
  }
  func adScreen() -> some View {
    frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .background(Color.canvas.ignoresSafeArea()).foregroundStyle(Color.ink)
      .toolbar(.hidden, for: .navigationBar).scrollDismissesKeyboard(.interactively)
  }
  func dockAction() -> some View {
    padding(.horizontal, 20).padding(.vertical, 14).background(Color.canvas)
  }
}

extension AdDraft {
  var destinationText: String {
    switch destination {
    case .website(let url): url.absoluteString
    case .messaging: "WhatsApp Business"
    case nil: "Choose a website or messaging inbox"
    }
  }
  var cta: String { if case .messaging = destination { "Send message" } else { "Shop now" } }
  @MainActor var accountText: String {
    [AdSetupViewModel.pages.first { $0.id == pageID }?.name, selectedAccount?.name].compactMap {
      $0
    }.joined(separator: " · ")
  }
  var schedule: String {
    guard let dailyBudgetPaise, let durationDays else {
      return "Choose a daily budget and duration"
    }
    return "\(amount(dailyBudgetPaise))/day · \(durationDays) days"
  }
}
