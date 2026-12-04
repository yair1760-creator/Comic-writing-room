// Generated from themes_data.py — Comic Writing Room themes
import SwiftUI

struct CWRPalette {
    let canvas: Color
    let sidebar: Color
    let surface: Color
    let raised: Color
    let input: Color
    let text: Color
    let text2: Color
    let muted: Color
    let accent: Color
    let onAccent: Color
    let accent2: Color
    let onAccent2: Color
    let link: Color
    let ink: Color
    let border: Color
    let focus: Color
    let danger: Color
    let success: Color
}

enum CWRGenre: String, CaseIterable, Identifiable { case midnight, chill, horror, action, scifi, noir; var id: String { rawValue } }

extension CWRPalette {
    static let midnightDark = CWRPalette(canvas: Color(hex: 0x0E0A0B), sidebar: Color(hex: 0x130E0F), surface: Color(hex: 0x1A1314), raised: Color(hex: 0x241A1B), input: Color(hex: 0x171112), text: Color(hex: 0xF2E9DC), text2: Color(hex: 0xCFC2B2), muted: Color(hex: 0xA39587), accent: Color(hex: 0xE8743B), onAccent: Color(hex: 0x1A0F0B), accent2: Color(hex: 0xE6D5BE), onAccent2: Color(hex: 0x1A0F0B), link: Color(hex: 0xF0A070), ink: Color(hex: 0x94695F), border: Color(hex: 0x2E2224), focus: Color(hex: 0xF0A070), danger: Color(hex: 0xF08A80), success: Color(hex: 0x8FCB9B))
    static let midnightLight = CWRPalette(canvas: Color(hex: 0xF4EBDB), sidebar: Color(hex: 0xEBDFC9), surface: Color(hex: 0xFBF5E9), raised: Color(hex: 0xFFFBF2), input: Color(hex: 0xFFFDF7), text: Color(hex: 0x1C1411), text2: Color(hex: 0x43342C), muted: Color(hex: 0x675548), accent: Color(hex: 0xA33B12), onAccent: Color(hex: 0xFFFFFF), accent2: Color(hex: 0x3A2C26), onAccent2: Color(hex: 0xFFFFFF), link: Color(hex: 0x8A3010), ink: Color(hex: 0x8F6F55), border: Color(hex: 0xD6C4A8), focus: Color(hex: 0xA33B12), danger: Color(hex: 0x9B1D16), success: Color(hex: 0x2A6840))
    static let chillLight = CWRPalette(canvas: Color(hex: 0xFBF5EA), sidebar: Color(hex: 0xEEF3E8), surface: Color(hex: 0xFFFDF8), raised: Color(hex: 0xFFFFFF), input: Color(hex: 0xFFFFFF), text: Color(hex: 0x2B2A33), text2: Color(hex: 0x4A4856), muted: Color(hex: 0x686573), accent: Color(hex: 0x2F7A68), onAccent: Color(hex: 0xFFFFFF), accent2: Color(hex: 0xF6B8C4), onAccent2: Color(hex: 0x2B2A33), link: Color(hex: 0x1F6A8A), ink: Color(hex: 0x6F7A8C), border: Color(hex: 0xE3DCCB), focus: Color(hex: 0x1F6A8A), danger: Color(hex: 0xA8323A), success: Color(hex: 0x2B6B45))
    static let chillDark = CWRPalette(canvas: Color(hex: 0x1A1B27), sidebar: Color(hex: 0x1F2030), surface: Color(hex: 0x252739), raised: Color(hex: 0x2E3047), input: Color(hex: 0x20212F), text: Color(hex: 0xEDEBF6), text2: Color(hex: 0xCBC8DB), muted: Color(hex: 0xA5A2B8), accent: Color(hex: 0x9ED8C5), onAccent: Color(hex: 0x10231D), accent2: Color(hex: 0xF2B6C6), onAccent2: Color(hex: 0x2A1219), link: Color(hex: 0xA9CBFF), ink: Color(hex: 0x8A8DB0), border: Color(hex: 0x34364D), focus: Color(hex: 0xA9CBFF), danger: Color(hex: 0xFF9DA3), success: Color(hex: 0x9BDDB0))
    static let horrorDark = CWRPalette(canvas: Color(hex: 0x0A0506), sidebar: Color(hex: 0x0F0708), surface: Color(hex: 0x160A0B), raised: Color(hex: 0x221012), input: Color(hex: 0x120809), text: Color(hex: 0xF0E4DB), text2: Color(hex: 0xCDBBB0), muted: Color(hex: 0xB09C93), accent: Color(hex: 0xC8202A), onAccent: Color(hex: 0xFFFFFF), accent2: Color(hex: 0x8A9868), onAccent2: Color(hex: 0x0A0506), link: Color(hex: 0xFF6B5E), ink: Color(hex: 0xA8453F), border: Color(hex: 0x2E1214), focus: Color(hex: 0xFF8A7A), danger: Color(hex: 0xFF8A80), success: Color(hex: 0x9DCB8A))
    static let horrorLight = CWRPalette(canvas: Color(hex: 0xE8DFD2), sidebar: Color(hex: 0xDCD0BF), surface: Color(hex: 0xF2EADD), raised: Color(hex: 0xFAF4EA), input: Color(hex: 0xFBF6EC), text: Color(hex: 0x1A0F0E), text2: Color(hex: 0x40302C), muted: Color(hex: 0x62504A), accent: Color(hex: 0x8E1016), onAccent: Color(hex: 0xFFFFFF), accent2: Color(hex: 0x3B4A2A), onAccent2: Color(hex: 0xFFFFFF), link: Color(hex: 0x86100F), ink: Color(hex: 0x7A4A42), border: Color(hex: 0xC8B8A4), focus: Color(hex: 0x8E1016), danger: Color(hex: 0x8E1016), success: Color(hex: 0x2F6B3A))
    static let actionLight = CWRPalette(canvas: Color(hex: 0xFFF3C4), sidebar: Color(hex: 0xFFE79A), surface: Color(hex: 0xFFFFFF), raised: Color(hex: 0xFFFFFF), input: Color(hex: 0xFFFFFF), text: Color(hex: 0x111111), text2: Color(hex: 0x2A2A2A), muted: Color(hex: 0x4D4D4D), accent: Color(hex: 0xC91C1C), onAccent: Color(hex: 0xFFFFFF), accent2: Color(hex: 0xFFD400), onAccent2: Color(hex: 0x111111), link: Color(hex: 0x1646C8), ink: Color(hex: 0x111111), border: Color(hex: 0x111111), focus: Color(hex: 0x1646C8), danger: Color(hex: 0xB00020), success: Color(hex: 0x17692E))
    static let actionDark = CWRPalette(canvas: Color(hex: 0x0E1430), sidebar: Color(hex: 0x131B40), surface: Color(hex: 0x1A2352), raised: Color(hex: 0x232E66), input: Color(hex: 0x141B42), text: Color(hex: 0xFFF6D6), text2: Color(hex: 0xE4DDC0), muted: Color(hex: 0xB9BFE0), accent: Color(hex: 0xFFD400), onAccent: Color(hex: 0x111111), accent2: Color(hex: 0xFF4B3E), onAccent2: Color(hex: 0x111111), link: Color(hex: 0x8FB4FF), ink: Color(hex: 0xFFF6D6), border: Color(hex: 0x2C3878), focus: Color(hex: 0xFFD400), danger: Color(hex: 0xFF8A80), success: Color(hex: 0x7EE0A0))
    static let scifiDark = CWRPalette(canvas: Color(hex: 0x070B14), sidebar: Color(hex: 0x0A1120), surface: Color(hex: 0x0E1626), raised: Color(hex: 0x15203A), input: Color(hex: 0x0B1220), text: Color(hex: 0xE6F1FF), text2: Color(hex: 0xBFD0E6), muted: Color(hex: 0x8FA6C4), accent: Color(hex: 0x3DE0F0), onAccent: Color(hex: 0x04141A), accent2: Color(hex: 0xFF4FD8), onAccent2: Color(hex: 0x1A0414), link: Color(hex: 0x7FE9FF), ink: Color(hex: 0x2FB8C8), border: Color(hex: 0x1C2A44), focus: Color(hex: 0x7FE9FF), danger: Color(hex: 0xFF8FA0), success: Color(hex: 0x74F0B0))
    static let scifiLight = CWRPalette(canvas: Color(hex: 0xEEF4FA), sidebar: Color(hex: 0xE0EAF4), surface: Color(hex: 0xFAFCFF), raised: Color(hex: 0xFFFFFF), input: Color(hex: 0xFFFFFF), text: Color(hex: 0x0B1626), text2: Color(hex: 0x2A3B52), muted: Color(hex: 0x4E617A), accent: Color(hex: 0x0A6C85), onAccent: Color(hex: 0xFFFFFF), accent2: Color(hex: 0xB0159A), onAccent2: Color(hex: 0xFFFFFF), link: Color(hex: 0x0A5A8A), ink: Color(hex: 0x3E7C92), border: Color(hex: 0xC5D4E3), focus: Color(hex: 0x0A5A8A), danger: Color(hex: 0xB0203A), success: Color(hex: 0x1B6B45))
    static let noirDark = CWRPalette(canvas: Color(hex: 0x0C0C0D), sidebar: Color(hex: 0x111112), surface: Color(hex: 0x171718), raised: Color(hex: 0x212123), input: Color(hex: 0x131314), text: Color(hex: 0xEDEBE6), text2: Color(hex: 0xCAC7BF), muted: Color(hex: 0xA09D95), accent: Color(hex: 0xE2A93B), onAccent: Color(hex: 0x1A1204), accent2: Color(hex: 0xC8C5BD), onAccent2: Color(hex: 0x111111), link: Color(hex: 0xF0C060), ink: Color(hex: 0x8A877F), border: Color(hex: 0x2A2A2C), focus: Color(hex: 0xF0C060), danger: Color(hex: 0xFF8F85), success: Color(hex: 0x9DCB9A))
    static let noirLight = CWRPalette(canvas: Color(hex: 0xE9E6DF), sidebar: Color(hex: 0xDAD6CC), surface: Color(hex: 0xF4F2EC), raised: Color(hex: 0xFBFAF6), input: Color(hex: 0xFCFBF8), text: Color(hex: 0x151515), text2: Color(hex: 0x383838), muted: Color(hex: 0x575650), accent: Color(hex: 0x7A1F1F), onAccent: Color(hex: 0xFFFFFF), accent2: Color(hex: 0x2B2B2B), onAccent2: Color(hex: 0xFFFFFF), link: Color(hex: 0x6A1818), ink: Color(hex: 0x6B6860), border: Color(hex: 0xC3BFB4), focus: Color(hex: 0x7A1F1F), danger: Color(hex: 0x8A1A1A), success: Color(hex: 0x2D6238))
}

/// Pairs light/dark per genre. Genres with only one strong mode still ship both.
extension CWRGenre {
    func palette(_ scheme: ColorScheme) -> CWRPalette {
        switch (self, scheme) {
        case (.midnight, .dark): return .midnightDark
        case (.midnight, _): return .midnightLight
        case (.chill, .dark): return .chillDark
        case (.chill, _): return .chillLight
        case (.horror, .dark): return .horrorDark
        case (.horror, _): return .horrorLight
        case (.action, .dark): return .actionDark
        case (.action, _): return .actionLight
        case (.scifi, .dark): return .scifiDark
        case (.scifi, _): return .scifiLight
        case (.noir, .dark): return .noirDark
        case (.noir, _): return .noirLight
        }
    }
}
