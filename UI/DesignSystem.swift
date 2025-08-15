import SwiftUI
import UIKit

enum DS {
    // Palette sobre (fond clair, cartes noires)
    enum Palette {
        static let accent   = Color.black
        static let success  = Color(hexLight: 0x34C759, hexDark: 0x30D158)
        static let danger   = Color(hexLight: 0xFF3B30, hexDark: 0xFF453A)
        static let warning  = Color(hexLight: 0xFF9500, hexDark: 0xFF9F0A)

        static let bg       = Color(UIColor.systemBackground) // fond écran
        static let card     = Color.black                      // cartes
        static let stroke   = Color.white.opacity(0.08)        // trait fin

        static let onCard        = Color.white                 // texte principal sur carte
        static let onCardSubtle  = Color.white.opacity(0.7)    // texte secondaire sur carte
        static let subtle        = Color.secondary             // texte secondaire hors carte
    }

    enum Radius {
        static let soft: CGFloat = 12
        static let hard: CGFloat = 16
    }

    // ---------- FONTS ----------
    enum Typo {
        static let display   = Avenir.heavy(28)         // Gros titres
        static let title     = Avenir.heavy(20)         // Titres de carte/section
        static let body      = Avenir.regular(16)       // Corps de texte
        static let chip      = Avenir.medium(12)        // Petites étiquettes
        static let number    = Avenir.heavy(17)         // Applique .monospacedDigit() dans la vue si besoin
        static let bodySmall = Avenir.regular(13)       // Texte secondaire
    }
}

// MARK: - Helpers & Styles

extension View {
    /// Carte noire sobre
    func dsCard() -> some View {
        self
            .padding(12)
            .background(DS.Palette.card, in: RoundedRectangle(cornerRadius: DS.Radius.hard, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.hard, style: .continuous)
                    .stroke(DS.Palette.stroke, lineWidth: 0.8)
            )
            .shadow(color: .black.opacity(0.12), radius: 10, y: 6)
    }

    /// Police par défaut de l'app
    func dsDefaultFont() -> some View { self.font(DS.Typo.body) }
}

extension Color {
    /// Couleur adaptive clair/sombre depuis deux hex
    init(hexLight: UInt, hexDark: UInt) {
        self = Color(UIColor { trait in
            let hex = (trait.userInterfaceStyle == .dark) ? hexDark : hexLight
            let r = CGFloat((hex >> 16) & 0xff) / 255
            let g = CGFloat((hex >> 8)  & 0xff) / 255
            let b = CGFloat((hex >> 0)  & 0xff) / 255
            return UIColor(red: r, green: g, blue: b, alpha: 1)
        })
    }
}

// MARK: - Avenir Next helpers (fallback SF Pro sûr)

enum Avenir {
    // Map propre de UIFont.Weight -> Font.Weight
    private static func map(_ w: UIFont.Weight) -> Font.Weight {
        switch w {
        case .ultraLight: return .ultraLight
        case .thin:       return .thin
        case .light:      return .light
        case .regular:    return .regular
        case .medium:     return .medium
        case .semibold:   return .semibold
        case .bold:       return .bold
        case .heavy:      return .heavy
        case .black:      return .black
        default:          return .regular
        }
    }

    // Fallback explicite, sans "design:" pour éviter l'overload ambigu
    private static func font(_ name: String, size: CGFloat, fallback w: UIFont.Weight) -> Font {
        if UIFont(name: name, size: size) != nil {
            return Font.custom(name, size: size) // <-- size toujours présent
        } else {
            let fw: Font.Weight = map(w)
            return Font.system(size: size, weight: fw) // <-- pas de param "design"
        }
    }

    static func regular(_ s: CGFloat) -> Font { font("AvenirNext-Regular",  size: s, fallback: .regular) }
    static func medium(_ s: CGFloat)  -> Font { font("AvenirNext-Medium",   size: s, fallback: .medium)  }
    static func demi(_ s: CGFloat)    -> Font { font("AvenirNext-DemiBold", size: s, fallback: .semibold)}
    static func heavy(_ s: CGFloat)   -> Font { font("AvenirNext-Heavy",    size: s, fallback: .heavy)   }
}



