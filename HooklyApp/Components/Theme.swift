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

extension View {
    func card(fill: Color = .panel) -> some View {
        padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: 18))
    }
}
