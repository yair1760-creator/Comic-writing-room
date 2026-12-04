import SwiftUI

// MARK: - Shape + font recipe per genre (non-color tokens)
struct CWRShape {
    var inkWidth: CGFloat; var cardRadius: CGFloat; var controlRadius: CGFloat
    var shadowOffset: CGFloat            // hard offset shadow (0 = none)
    var displayFontName: String?         // bundled OFL font (PostScript name); nil = native system option
    var uppercaseHeadings: Bool
}
extension CWRGenre {
    var displayName: String { switch self { case .midnight: "Midnight Ink"; case .chill: "Chill"; case .horror: "Horror"
        case .action: "Action"; case .scifi: "Sci-fi"; case .noir: "Noir" } }
    var shape: CWRShape { switch self {
        case .midnight: .init(inkWidth: 2,   cardRadius: 12, controlRadius: 8,  shadowOffset: 4, displayFontName: "Bangers-Regular",   uppercaseHeadings: true)
        case .chill:    .init(inkWidth: 2,   cardRadius: 20, controlRadius: 14, shadowOffset: 3, displayFontName: "Fredoka_600wght",  uppercaseHeadings: false)
        case .horror:   .init(inkWidth: 3,   cardRadius: 4,  controlRadius: 3,  shadowOffset: 5, displayFontName: "Creepster-Regular", uppercaseHeadings: false)
        case .action:   .init(inkWidth: 4,   cardRadius: 6,  controlRadius: 6,  shadowOffset: 6, displayFontName: "Bangers-Regular",   uppercaseHeadings: true)
        case .scifi:    .init(inkWidth: 1.5, cardRadius: 2,  controlRadius: 2,  shadowOffset: 0, displayFontName: "Orbitron_700wght", uppercaseHeadings: true)
        case .noir:     .init(inkWidth: 3,   cardRadius: 2,  controlRadius: 2,  shadowOffset: 6, displayFontName: "SpecialElite-Regular", uppercaseHeadings: false) } }
}

// MARK: - The environment theme
struct CWRTheme {
    var genre: CWRGenre = .midnight
    var palette: CWRPalette = .midnightDark
    var shape: CWRShape { genre.shape }
    var useSystemDisplayFont = false     // "Native look" switch: SF Rounded Heavy instead of bundled comic font
    func displayFont(size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        if useSystemDisplayFont || shape.displayFontName == nil {
            return .system(size: size, weight: .heavy, design: .rounded)       // Apple-native, supports Dynamic Type via .dynamicTypeSize
        }
        return .custom(shape.displayFontName!, size: size, relativeTo: style)  // scales with Dynamic Type
    }
}
private struct CWRThemeKey: EnvironmentKey { static let defaultValue = CWRTheme() }
extension EnvironmentValues { var cwrTheme: CWRTheme { get { self[CWRThemeKey.self] } set { self[CWRThemeKey.self] = newValue } } }

/// Apply at the project root: .cwrGenre(project.genre)
struct CWRGenreModifier: ViewModifier {
    let genre: CWRGenre; var nativeFont = false
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        let theme = CWRTheme(genre: genre, palette: genre.palette(scheme), useSystemDisplayFont: nativeFont)
        content
            .environment(\.cwrTheme, theme)
            .tint(theme.palette.accent)
            .background(theme.palette.canvas.ignoresSafeArea())
            .animation(.easeOut(duration: 0.32), value: genre)           // theme cross-fade
    }
}
extension View { func cwrGenre(_ g: CWRGenre, nativeFont: Bool = false) -> some View { modifier(CWRGenreModifier(genre: g, nativeFont: nativeFont)) } }

// MARK: - Panel-frame card (thick ink outline + hard offset shadow)
struct CWRPanelFrame: ViewModifier {
    @Environment(\.cwrTheme) private var t
    func body(content: Content) -> some View {
        let r = RoundedRectangle(cornerRadius: t.shape.cardRadius, style: .continuous)
        content
            .padding(CWRSpace.s4)
            .background(t.palette.surface, in: r)
            .overlay(r.strokeBorder(t.palette.ink, lineWidth: t.shape.inkWidth))
            .background(r.fill(t.palette.ink.opacity(0.9)).offset(x: t.shape.shadowOffset, y: t.shape.shadowOffset)) // hard shadow
    }
}
extension View { func cwrPanelFrame() -> some View { modifier(CWRPanelFrame()) } }

// MARK: - Speech bubble (Saved toast, tooltips)
struct CWRBubble: Shape {
    var radius: CGFloat = 16; var tail: CGFloat = 10
    func path(in rect: CGRect) -> Path {
        var p = Path(roundedRect: CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height - tail), cornerRadius: radius, style: .continuous)
        let x = rect.minX + 24                                                      // leading tail (flips in RTL via .flipsForRightToLeftLayoutDirection)
        p.move(to: CGPoint(x: x, y: rect.maxY - tail)); p.addLine(to: CGPoint(x: x + 6, y: rect.maxY)); p.addLine(to: CGPoint(x: x + 16, y: rect.maxY - tail))
        return p
    }
}
struct CWRSavedToast: View {
    @Environment(\.cwrTheme) private var t
    var body: some View {
        Label("Saved", systemImage: "checkmark.circle.fill").font(.callout.weight(.semibold))
            .foregroundStyle(t.palette.text).padding(.horizontal, 14).padding(.vertical, 8).padding(.bottom, 10)
            .background(CWRBubble().fill(t.palette.raised))
            .overlay(CWRBubble().stroke(t.palette.ink, lineWidth: t.shape.inkWidth))
            .accessibilityAddTraits(.updatesFrequently)
    }
}

// MARK: - POW pop when adding a panel (respects Reduce Motion)
struct CWRPowPop: ViewModifier {
    let trigger: Int                                    // increment when a panel is added
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.cwrTheme) private var t
    func body(content: Content) -> some View {
        content
            .keyframeAnimator(initialValue: CGFloat(1), trigger: trigger) { view, scale in
                view.scaleEffect(reduce ? 1 : scale)
            } keyframes: { _ in
                KeyframeTrack { CubicKeyframe(0.92, duration: 0.01); SpringKeyframe(1.04, duration: 0.18); SpringKeyframe(1.0, duration: 0.14) }
            }
            #if os(iOS)
            .sensoryFeedback(.impact(weight: .light), trigger: trigger)
            #endif
            .overlay { PowBurst(trigger: trigger, reduce: reduce, color: t.palette.accent2) }
    }
}
private struct PowBurst: View {
    let trigger: Int; let reduce: Bool; let color: Color
    @State private var show = false
    var body: some View {
        Image(systemName: "burst.fill").resizable().scaledToFit().frame(width: 64).foregroundStyle(color)
            .opacity(show && !reduce ? 1 : 0).scaleEffect(show ? 1.25 : 0.6).allowsHitTesting(false).accessibilityHidden(true)
            .onChange(of: trigger) { _, _ in show = true; withAnimation(.easeOut(duration: 0.45)) { show = false } }
    }
}
extension View { func cwrPowPop(trigger: Int) -> some View { modifier(CWRPowPop(trigger: trigger)) } }

// MARK: - Page turn transition (cross-fade when Reduce Motion is on)
struct CWRPageTurn: ViewModifier {
    var active: Bool                                    // false = resting
    var forward = true
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.layoutDirection) private var dir
    func body(content: Content) -> some View {
        let sign: Double = (forward ? -1 : 1) * (dir == .rightToLeft ? -1 : 1)
        content
            .rotation3DEffect(.degrees(reduce || !active ? 0 : 65 * sign), axis: (0, 1, 0), anchor: dir == .rightToLeft ? .trailing : .leading, perspective: 0.6)
            .opacity(active ? 0 : 1)
    }
}
extension AnyTransition {
    static var cwrPageTurn: AnyTransition { .modifier(active: CWRPageTurn(active: true), identity: CWRPageTurn(active: false)) }
}

// MARK: - Per-project genre (SwiftData / Codable)
// @Model final class ComicProject { var title = ""; var genreRaw = CWRGenre.midnight.rawValue
//     var genre: CWRGenre { get { .init(rawValue: genreRaw) ?? .midnight } set { genreRaw = newValue.rawValue } } }
// Root:  ProjectView(project).cwrGenre(project.genre)
// Picker: Picker("Genre", selection: $project.genre) { ForEach(CWRGenre.allCases) { Text($0.displayName).tag($0) } }
