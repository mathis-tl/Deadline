import SwiftUI

struct FloatingAddButton: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
                .padding(18)
                .background(DS.Palette.accent, in: Circle()) // noir
                .shadow(color: .black.opacity(0.15), radius: 10, y: 6)
        }
        .padding(.trailing, 16)
        .padding(.bottom, 20)
        .accessibilityLabel("Ajouter une deadline")
    }
}
