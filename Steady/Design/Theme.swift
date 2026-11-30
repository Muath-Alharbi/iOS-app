import SwiftUI
import UIKit

/// Calm, low-contrast palette. Dark mode is the default appearance; every token also has a
/// light variant so the app respects a light-mode preference.
enum Theme {
    static let background = Color(light: 0xF3F4F8, dark: 0x090D16)
    static let surface = Color(light: 0xFFFFFF, dark: 0x121925)
    static let surfaceRaised = Color(light: 0xE9EDF3, dark: 0x1A2332)
    static let stroke = Color(light: 0x0B1220, dark: 0xFFFFFF, lightAlpha: 0.07, darkAlpha: 0.07)

    /// Sea-glass teal: the primary accent.
    static let accent = Color(light: 0x23877A, dark: 0x72D7C6)
    /// Text/icons drawn on top of `accent`.
    static let onAccent = Color(light: 0xFFFFFF, dark: 0x05231E)
    static let lavender = Color(light: 0x6253C9, dark: 0xA99DFF)
    static let amber = Color(light: 0xB86E22, dark: 0xF3BE82)
    static let rose = Color(light: 0xB84D63, dark: 0xF199A9)
    static let night = Color(light: 0x2C3E66, dark: 0x8FA6E0)

    static let cornerRadius: CGFloat = 22
    static let spacing: CGFloat = 16

    static var accentGradient: LinearGradient {
        LinearGradient(colors: [accent, lavender], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var nightGradient: LinearGradient {
        LinearGradient(
            colors: [Color(light: 0x1D2747, dark: 0x0E1530), Color(light: 0x0F1630, dark: 0x05070F)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// Calm-to-warm color for a 0–10 intensity. Never alarm-red, to avoid a sense of danger.
    static func intensityColor(_ value: Int) -> Color {
        switch value {
        case ..<4: accent
        case 4..<7: lavender
        case 7..<9: amber
        default: rose
        }
    }

    static func intensityLabel(_ value: Int) -> String {
        switch value {
        case 0: "None"
        case 1...3: "Mild"
        case 4...6: "Moderate"
        case 7...8: "Strong"
        default: "Very strong"
        }
    }
}

extension Color {
    /// A dynamic color that adapts to light and dark appearance.
    init(light: UInt32, dark: UInt32, lightAlpha: Double = 1, darkAlpha: Double = 1) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(hex: dark, alpha: darkAlpha)
                : UIColor(hex: light, alpha: lightAlpha)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: Double) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: CGFloat(alpha)
        )
    }
}

extension AppearancePreference {
    var colorScheme: ColorScheme? {
        switch self {
        case .dark: .dark
        case .light: .light
        case .system: nil
        }
    }
}

// MARK: - Modifiers

struct CardModifier: ViewModifier {
    var padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .strokeBorder(Theme.stroke, lineWidth: 1)
            }
    }
}

extension View {
    func card(padding: CGFloat = 18) -> some View {
        modifier(CardModifier(padding: padding))
    }

    /// Standard screen background for scroll views.
    func screenBackground() -> some View {
        background(Theme.background.ignoresSafeArea())
    }

    /// Standard look for `Form` / `List` screens.
    func listScreenStyle() -> some View {
        scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
    }
}

// MARK: - Button styles

struct PrimaryButtonStyle: ButtonStyle {
    var tint: Color = Theme.accent
    var foreground: Color = Theme.onAccent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity, minHeight: 54)
            .padding(.horizontal, 16)
            .background(tint, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, minHeight: 50)
            .padding(.horizontal, 16)
            .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}

/// Subtle press feedback for tappable cards.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}
