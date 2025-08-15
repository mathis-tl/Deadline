import SwiftUI

/// Fond pastel doux, génératif, qui s'adapte au mode clair/sombre.
/// Utilise plusieurs taches (radial gradients) floutées, mélangées en additif.
struct PastelBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Couleur de base (très claire) pour éviter toute zone vide
                baseColor
                    .ignoresSafeArea()

                // Blobs/taches colorées
                Group {
                    // Haut gauche — vert menthe
                    blob(colorA, x: 0.15, y: 0.15, scale: 0.9, in: geo)
                    // Diagonale — pêche
                    blob(colorB, x: 0.65, y: 0.35, scale: 1.2, in: geo)
                    // Bas droit — bleu ciel
                    blob(colorC, x: 0.85, y: 0.80, scale: 1.0, in: geo)
                    // Accent léger — citron
                    blob(colorD, x: 0.35, y: 0.80, scale: 0.8, in: geo)
                }
                .blendMode(.plusLighter) // mélange additif = rendu pastel lumineux
                .blur(radius: blurRadius)
                .opacity(opacity)
            }
            .allowsHitTesting(false) // ne capte aucun tap
            .ignoresSafeArea()
        }
    }

    // MARK: - Style (clair/sombre)

    private var baseColor: Color {
        scheme == .dark
        ? Color(red: 0.17, green: 0.12, blue: 0.10)      // brun pêche très sombre
        : Color(red: 1.00, green: 0.96, blue: 0.95)      // crème pêche
    }

    // Menthe, Pêche, Bleu ciel, Citron — versions light/dark
    private var colorA: Color { // mint
        scheme == .dark
        ? Color(red: 0.45, green: 0.75, blue: 0.62)
        : Color(red: 0.74, green: 0.92, blue: 0.82)
    }
    private var colorB: Color { // peach
        scheme == .dark
        ? Color(red: 0.96, green: 0.63, blue: 0.59)
        : Color(red: 1.00, green: 0.78, blue: 0.72)
    }
    private var colorC: Color { // sky
        scheme == .dark
        ? Color(red: 0.50, green: 0.69, blue: 0.95)
        : Color(red: 0.73, green: 0.88, blue: 1.00)
    }
    private var colorD: Color { // lemon
        scheme == .dark
        ? Color(red: 0.95, green: 0.78, blue: 0.45)
        : Color(red: 1.00, green: 0.91, blue: 0.62)
    }

    private var blurRadius: CGFloat { scheme == .dark ? 60 : 50 }
    private var opacity: Double { scheme == .dark ? 0.85 : 0.9 }

    // MARK: - Helpers

    /// Une tache radiale positionnée en pourcentage de l’écran
    private func blob(_ color: Color, x: CGFloat, y: CGFloat, scale: CGFloat, in geo: GeometryProxy) -> some View {
        let size = max(geo.size.width, geo.size.height) * scale
        return RadialGradient(
            colors: [color, .clear],
            center: .center,
            startRadius: size * 0.05,
            endRadius: size * 0.55
        )
        .frame(width: size, height: size)
        .position(x: geo.size.width * x, y: geo.size.height * y)
    }
}
