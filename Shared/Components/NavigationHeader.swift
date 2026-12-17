import SwiftUI

struct NavigationHeader: View {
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
    }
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
