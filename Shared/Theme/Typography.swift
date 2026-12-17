import SwiftUI

extension View {
  func adTitle(_ size: CGFloat = 34) -> some View {
    font(.system(size: size, weight: .bold)).tracking(-0.9).foregroundStyle(Color.ink)
      .frame(maxWidth: .infinity, alignment: .leading)
  }
}
