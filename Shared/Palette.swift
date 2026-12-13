import SwiftUI

extension Color {
    /// Farbe aus einem 24-Bit-Hexwert, z. B. `Color(hex: 0x4CC38A)`.
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

/// Planxes-Farbpalette (Entwurf v1, siehe CLAUDE.md).
enum PX {
    static let background = Color(hex: 0x0A0C0D)
    static let surface = Color(hex: 0x121617)
    static let elevated = Color(hex: 0x191E20)
    static let hairline = Color(hex: 0x262C2E)
    static let textPrimary = Color(hex: 0xF2F4F3)
    static let textSecondary = Color(hex: 0xA1AAA7)
    static let textTertiary = Color(hex: 0x6A7370)

    static let greenDeep = Color(hex: 0x0B5E3E)
    static let green = Color(hex: 0x4CC38A)
    static let onGreen = Color(hex: 0x06281A)

    static let iceDeep = Color(hex: 0x1E3A46)
    static let ice = Color(hex: 0xA9DCF0)

    static let cherry = Color(hex: 0xC8102E)
    static let cherryText = Color(hex: 0xE2475E)

    // v2 – nach Nutzer-Referenz (dunkles Grün, Mint-Ring, Kirschrot-Aktion)
    static let canvas = Color(hex: 0x070909)
    static let card = Color(hex: 0x0E1312)
    static let cardTint = Color(hex: 0x10201A)
    static let stroke = Color(hex: 0x1D2824)
    static let segment = Color(hex: 0x0E4A33)
    static let check = Color(hex: 0x3FBF7F)
    static let mint = Color(hex: 0x6FE0BE)
    static let teal = Color(hex: 0x3BB8C4)
    static let ringTrack = Color(hex: 0x14302B)
    static let cherryBright = Color(hex: 0xA3172F)
    static let cherryDeep = Color(hex: 0x5E0A17)
}
