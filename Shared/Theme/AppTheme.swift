import SwiftUI

extension View {
  func card(fill: Color = .panel) -> some View {
    padding(16).frame(maxWidth: .infinity, alignment: .leading)
      .background(fill, in: RoundedRectangle(cornerRadius: 18))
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
