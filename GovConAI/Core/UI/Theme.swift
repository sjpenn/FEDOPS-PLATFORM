import SwiftUI

struct Theme {
    struct Colors {
        // Core Palette (Professional Dark Mode)
        static let primary = Color(hex: "3B82F6")    // Action Blue
        static let secondary = Color(hex: "94A3B8")  // Muted Slate
        static let cta = Color(hex: "2563EB")        // Vibrant CTA
        static let background = Color(hex: "0F172A") // Deep Midnight Navy
        static let surface = Color(hex: "1E293B")    // Slate Surface
        static let text = Color(hex: "F8FAFC")       // Clean White
        
        // Semantic Colors
        static let success = Color(hex: "22C55E")
        static let warning = Color(hex: "F59E0B")
        static let danger = Color(hex: "EF4444")
        static let info = Color(hex: "3B82F6")
        
        // Progress / pWin Colors
        static let pWinLow = Color(hex: "EF4444")
        static let pWinMid = Color(hex: "F59E0B")
        static let pWinHigh = Color(hex: "10B981")
        
        // SAM.gov Replica Palette (Dark Optimization)
        struct SAM {
            static let primaryBlue = Color(hex: "60A5FA")     // Lighter Blue for Dark Mode
            static let agencyBackground = Color(hex: "1E293B") // Darker Bar
            static let sectionHeader = Color(hex: "3B82F6")    // Radiant Blue
            static let label = Color(hex: "94A3B8")            // Muted Labels
            static let value = Color(hex: "F1F5F9")            // Bright Text
            static let border = Color(hex: "334155")           // Subtle Slate Border
        }
    }
    
    struct Typography {
        static func headerFont(size: CGFloat) -> Font {
            .custom("Lexend-Bold", size: size).fallback(.headline.bold())
        }
        
        static func bodyFont(size: CGFloat) -> Font {
            .custom("SourceSans3-Regular", size: size).fallback(.body)
        }
        
        static func dataFont(size: CGFloat, weight: Font.Weight = .regular) -> Font {
            .system(size: size, weight: weight, design: .monospaced)
        }
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

extension Font {
    func fallback(_ font: Font) -> Font {
        // In a real app with custom fonts, we'd check availability
        // For now, we'll assume system fonts are the fallback
        return self
    }
}
