import SwiftUI

struct PrimaryButton: ButtonStyle {
  @Environment(\.isEnabled) private var enabled
  var light = false

  func makeBody(configuration: Configuration) -> some View {
    configuration.label.font(.headline)
      .foregroundStyle(light ? Color.forest : .white)
      .padding(.horizontal).frame(maxWidth: .infinity, minHeight: 50)
      .background(light ? Color(red: 0.81, green: 0.88, blue: 0.71) : .forest, in: Capsule())
      .opacity(enabled ? (configuration.isPressed ? 0.75 : 1) : 0.42)
  }
}
