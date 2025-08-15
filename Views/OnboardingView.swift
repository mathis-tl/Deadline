import SwiftUI

struct OnboardingView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("hasSeenTutorial") private var hasSeenTutorial: Bool = false

    @State private var page: Int = 0

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            title: "Bienvenue dans Deadline",
            subtitle: "Organise tes échéances, coche tes étapes et ne rate plus rien.",
            systemImage: "calendar.badge.clock"
        ),
        OnboardingPage(
            title: "Checklist + Priorité",
            subtitle: "Ajoute des étapes, classe l’importance (Basse/Moyenne/Haute) et suis ta progression.",
            systemImage: "checklist"
        ),
        OnboardingPage(
            title: "Rappels intelligents",
            subtitle: "Les notifications s’intensifient quand l’échéance approche. Tu peux aussi fixer un rappel spécifique (ex. 1 h avant).",
            systemImage: "bell.badge"
        ),
        OnboardingPage(
            title: "Modifie à tout moment",
            subtitle: "Renomme, réordonne les étapes et change la date/heure d’une deadline facilement.",
            systemImage: "slider.horizontal.3"
        )
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Top bar: Skip
            HStack {
                Button("Ignorer") { finishOnboarding() }
                    .padding(.horizontal)
                    .opacity(page < pages.count ? 1 : 0)
                Spacer()
            }
            .frame(height: 44)

            TabView(selection: $page) {
                ForEach(Array(pages.enumerated()), id: \.offset) { idx, p in
                    VStack(spacing: 24) {
                        Image(systemName: p.systemImage)
                            .font(.system(size: 64, weight: .semibold))
                            .foregroundStyle(Color.accentColor) // <- fix

                        Text(p.title)
                            .font(.title.bold())
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)

                        Text(p.subtitle)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)

                        Spacer()

                        // Bouton permission notif utile à l’étape "Rappels intelligents"
                        if idx == 2 {
                            Button {
                                Task { await NotificationManager.shared.requestPermission() }
                            } label: {
                                Label("Autoriser les notifications", systemImage: "bell.badge")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .padding(.horizontal)
                        }

                        Spacer(minLength: 12)
                    }
                    .tag(idx)
                }

                // Dernière page “C’est parti !”
                VStack(spacing: 24) {
                    Image(systemName: "star.circle.fill")
                        .font(.system(size: 64, weight: .semibold))
                        .foregroundStyle(.yellow)

                    Text("C’est parti !")
                        .font(.title.bold())

                    Text("Tu es prêt·e à créer ta première deadline.")
                        .font(.body)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Button(action: finishOnboarding) {
                        Text("Commencer")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.horizontal)

                    Button {
                        Task { await NotificationManager.shared.requestPermission() }
                    } label: {
                        Label("Gérer les notifications", systemImage: "gear")
                    }
                    .padding(.top, 8)

                    Spacer(minLength: 12)
                }
                .tag(pages.count)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))

            // Bottom controls
            HStack {
                if page > 0 {
                    Button {
                        withAnimation { page -= 1 }
                    } label: {
                        Label("Précédent", systemImage: "chevron.left")
                    }
                } else {
                    Spacer().frame(width: 1)
                }

                Spacer()

                Button {
                    withAnimation {
                        if page < pages.count { page += 1 } else { finishOnboarding() }
                    }
                } label: {
                    HStack {
                        Text(page < pages.count ? "Suivant" : "Terminer")
                        Image(systemName: "chevron.right")
                    }
                }
            }
            .padding()
        }
        .interactiveDismissDisabled(true)
    }

    private func finishOnboarding() {
        hasSeenTutorial = true
        dismiss()
    }
}

private struct OnboardingPage {
    let title: String
    let subtitle: String
    let systemImage: String
}
