import SwiftUI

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
