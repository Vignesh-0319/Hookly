import SwiftUI

extension Color {
  static let forest = Color(red: 44 / 255, green: 88 / 255, blue: 62 / 255)
  static let canvas = Color(
    uiColor: UIColor { traits in
      traits.userInterfaceStyle == .dark
        ? UIColor(red: 0.06, green: 0.11, blue: 0.09, alpha: 1)
        : UIColor(red: 245 / 255, green: 248 / 255, blue: 245 / 255, alpha: 1)
    })
  static let ink = Color(
    uiColor: UIColor { traits in
      traits.userInterfaceStyle == .dark
        ? .white : UIColor(red: 35 / 255, green: 58 / 255, blue: 48 / 255, alpha: 1)
    })
  static let panel = Color(uiColor: .secondarySystemGroupedBackground)
  static let mintPanel = Color(
    uiColor: UIColor { traits in
      traits.userInterfaceStyle == .dark
        ? UIColor(red: 0.14, green: 0.25, blue: 0.2, alpha: 1)
        : UIColor(red: 213 / 255, green: 230 / 255, blue: 217 / 255, alpha: 1)
    })
}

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
