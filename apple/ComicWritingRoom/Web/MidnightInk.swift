import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// Midnight Ink tokens. Same names as the website.
// Light and dark values switch with the system appearance.
extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    static func adaptive(light: UInt32, dark: UInt32, lightOpacity: Double = 1, darkOpacity: Double = 1) -> Color {
        #if canImport(UIKit)
        return Color(UIColor { traits in
            let darkMode = traits.userInterfaceStyle == .dark
            return Self.platform(hex: darkMode ? dark : light, opacity: darkMode ? darkOpacity : lightOpacity)
        })
        #elseif canImport(AppKit)
        return Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            let darkMode = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let hex = darkMode ? dark : light
            let opacity = darkMode ? darkOpacity : lightOpacity
            return NSColor(
                srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: CGFloat(opacity)
            )
        }))
        #else
        return Color(hex: dark, opacity: darkOpacity)
        #endif
    }

    #if canImport(UIKit)
    private static func platform(hex: UInt32, opacity: Double) -> UIColor {
        UIColor(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: CGFloat(opacity)
        )
    }
    #endif

    enum CWR {
        static let bgCanvas = Color.adaptive(light: 0xF4EBDB, dark: 0x0E0A0B)
        static let bgSidebar = Color.adaptive(light: 0xEBDFC9, dark: 0x130E0F)
        static let bgSurface = Color.adaptive(light: 0xFBF5E9, dark: 0x1A1314)
        static let bgRaised = Color.adaptive(light: 0xFFFBF2, dark: 0x241A1B)
        static let bgInput = Color.adaptive(light: 0xFFFDF7, dark: 0x171112)
        static let textPrimary = Color.adaptive(light: 0x1C1411, dark: 0xF2E9DC)
        static let textSecondary = Color.adaptive(light: 0x43342C, dark: 0xCFC2B2)
        static let textMuted = Color.adaptive(light: 0x675548, dark: 0xA39587)
        static let accent = Color.adaptive(light: 0xA33B12, dark: 0xE8743B)
        static let onAccent = Color.adaptive(light: 0xFFFFFF, dark: 0x1A0F0B)
        static let accentSoft = Color.adaptive(light: 0xA33B12, dark: 0xE8743B, lightOpacity: 0.10, darkOpacity: 0.16)
        static let link = Color.adaptive(light: 0x8A3010, dark: 0xF0A070)
        static let moon = Color.adaptive(light: 0x3A2C26, dark: 0xE6D5BE)
        static let borderSubtle = Color.adaptive(light: 0xD6C4A8, dark: 0x2E2224)
        static let borderStrong = Color.adaptive(light: 0x8F6F55, dark: 0x94695F)
        static let focus = Color.adaptive(light: 0xA33B12, dark: 0xF0A070)
        static let danger = Color.adaptive(light: 0x9B1D16, dark: 0xF08A80)
        static let dangerFill = Color.adaptive(light: 0x9B1D16, dark: 0xC4382F)
        static let success = Color.adaptive(light: 0x2A6840, dark: 0x8FCB9B)
        static let warning = Color.adaptive(light: 0x6F5020, dark: 0xD2B27A)
    }
}

enum CWRSpace {
    static let s1: CGFloat = 4
    static let s2: CGFloat = 8
    static let s3: CGFloat = 12
    static let s4: CGFloat = 16
    static let s5: CGFloat = 20
    static let s6: CGFloat = 24
    static let s8: CGFloat = 32
    static let s10: CGFloat = 40
    static let s12: CGFloat = 48
    static let s16: CGFloat = 64
}

enum CWRRadius {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 22
}

enum CWRMotion {
    static let fast = Animation.easeOut(duration: 0.15)
    static let base = Animation.easeOut(duration: 0.22)
    static let sheet = Animation.spring(response: 0.35, dampingFraction: 0.85)
}

extension Font {
    enum CWR {
        static let display = Font.system(.largeTitle, design: .serif).weight(.semibold)
        static let title1 = Font.system(.title, design: .serif).weight(.semibold)
        static let title2 = Font.system(.title2, design: .serif).weight(.semibold)
        static let title3 = Font.system(.title3).weight(.semibold)
        static let headline = Font.headline
        static let editor = Font.system(.body, design: .serif)
        static let body = Font.body
        static let callout = Font.callout.weight(.medium)
        static let footnote = Font.footnote
        static let caption = Font.caption.weight(.medium)
    }
}

extension View {
    func cwrEditorStyle() -> some View {
        modifier(CWREditorStyle())
    }
}

private struct CWREditorStyle: ViewModifier {
    @ScaledMetric(relativeTo: .body) private var lineGap: CGFloat = 8

    func body(content: Content) -> some View {
        content
            .font(Font.CWR.editor)
            .lineSpacing(lineGap)
            .foregroundStyle(Color.CWR.textPrimary)
            .padding(CWRSpace.s4)
            .background(Color.CWR.bgInput, in: RoundedRectangle(cornerRadius: CWRRadius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: CWRRadius.md, style: .continuous)
                    .strokeBorder(Color.CWR.borderStrong, lineWidth: 1)
            )
    }
}

struct CWRPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Font.CWR.callout.weight(.semibold))
            .foregroundStyle(Color.CWR.onAccent)
            .padding(.vertical, 10)
            .padding(.horizontal, CWRSpace.s4)
            .frame(minHeight: 44)
            .background(
                Color.CWR.accent.opacity(configuration.isPressed ? 0.88 : 1),
                in: RoundedRectangle(cornerRadius: CWRRadius.sm, style: .continuous)
            )
            .opacity(enabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(CWRMotion.fast, value: configuration.isPressed)
    }
}
