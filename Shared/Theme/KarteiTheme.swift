import SwiftUI

/// Visual tokens matching `WortBlick Kartei System` (Light Warm Alabaster in-app + Full-RGB Lock Screen neon rails).
public enum KarteiTheme {
    // App Surfaces
    public static let warmAlabaster = Color(hex: 0xF6F4EF)
    public static let porcelain = Color(hex: 0xFFFFFF)
    public static let softStone = Color(hex: 0xECE8DF)
    public static let subtleBorder = Color(hex: 0xE2DDD3)
    public static let obsidian = Color(hex: 0x18181B)
    public static let mutedInk = Color(hex: 0x6B6862)
    public static let secondaryInk = Color(hex: 0x47464B)

    // In-App Grammatical Colors (High Contrast on Alabaster/Porcelain)
    public static let derInk = Color(hex: 0x0B6FA8)
    public static let derTint = Color(hex: 0xE0F2FE)
    public static let dieInk = Color(hex: 0xD93848)
    public static let dieTint = Color(hex: 0xFFE4E6)
    public static let dasInk = Color(hex: 0x15803D)
    public static let dasTint = Color(hex: 0xDCFCE7)
    public static let adjInk = Color(hex: 0xD97706)
    public static let adjTint = Color(hex: 0xFEF3C7)
    public static let verbInk = Color(hex: 0x7C3AED)
    public static let verbTint = Color(hex: 0xEDE9FE)
    public static let pluralInk = Color(hex: 0x7E22CE)
    public static let pluralTint = Color(hex: 0xF3E8FF)

    // Lock Screen Luminous Transparent Typography Colors
    public static let lockDer = Color(hex: 0x38BDF8)      // Sky Blue
    public static let lockDie = Color(hex: 0xFB7185)      // Coral Rose
    public static let lockDas = Color(hex: 0x4ADE80)      // Emerald Mint
    public static let lockAdj = Color(hex: 0xFCD34D)      // Amber Gold
    public static let lockAdjWord = Color(hex: 0xFDE68A)  // Soft Warm Gold
    public static let lockVerb = Color(hex: 0xA78BFA)     // Violet Glow
    public static let lockPlural = Color(hex: 0xD8B4FE)   // Soft Lavender
    public static let lockSynonym = Color(hex: 0x86EFAC)  // Soft Mint
    public static let lockAntonym = Color(hex: 0xFDA4AF)  // Soft Rose
    public static let lockSky = Color(hex: 0x93C5FD)      // Soft Sky

    public static func inAppColor(for accent: AccentKind) -> Color {
        switch accent {
        case .masculine: return derInk
        case .feminine: return dieInk
        case .neuter: return dasInk
        case .adjective: return adjInk
        case .verb: return verbInk
        }
    }

    public static func inAppTint(for accent: AccentKind) -> Color {
        switch accent {
        case .masculine: return derTint
        case .feminine: return dieTint
        case .neuter: return dasTint
        case .adjective: return adjTint
        case .verb: return verbTint
        }
    }

    public static func lockColor(for accent: AccentKind) -> Color {
        switch accent {
        case .masculine: return lockDer
        case .feminine: return lockDie
        case .neuter: return lockDas
        case .adjective: return lockAdj
        case .verb: return lockVerb
        }
    }

    public static func widgetSurfaceColors(for theme: WidgetTheme) -> (bg: Color, text: Color, subtext: Color, pillBg: Color) {
        switch theme {
        case .warmKartei:
            return (porcelain, obsidian, mutedInk, warmAlabaster)
        case .oledDark:
            return (Color(hex: 0x111216), Color(hex: 0xF8FAFC), Color(hex: 0x94A3B8), Color(hex: 0x1E293B))
        case .pastelMinimal:
            return (Color(hex: 0xF1F5F9), Color(hex: 0x0F172A), Color(hex: 0x475569), Color(hex: 0xFFFFFF))
        }
    }
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
