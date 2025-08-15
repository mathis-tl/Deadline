import SwiftUI

struct ProfileView: View {
    @ObservedObject var store: DeadlineStore

    // MARK: - Stats
    private var doneThis: Int { store.completedCount(inMonth: 0) }
    private var totalThis: Int { store.totalCount(inMonth: 0) }
    private var doneLast: Int { store.completedCount(inMonth: -1) }
    private var totalLast: Int { store.totalCount(inMonth: -1) }

    private var ratio: Double {
        guard totalThis > 0 else { return 0 }
        return Double(doneThis) / Double(totalThis)
    }
    private var delta: Int { doneThis - doneLast }

    private var mood: (text: String, color: Color, symbol: String) {
        if delta > 0 {
            return ("Mieux que le mois dernier (+\(delta))", DS.Palette.success, "face.smiling")
        } else if delta < 0 {
            return ("Moins bien que le mois dernier (\(delta))", DS.Palette.danger, "exclamationmark.triangle.fill")
        } else {
            return ("Au même niveau que le mois dernier", .secondary, "equal")
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                // Header
                Text("Profil")
                    .font(DS.Typo.display)
                    .padding(.horizontal)

                Text("Petit coup d’œil sur tes progrès")
                    .font(DS.Typo.bodySmall)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)

                // Jauge - carte noire texte blanc
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Réussites ce mois")
                            .font(DS.Typo.title)
                        Spacer()
                        Text("\(doneThis)/\(max(totalThis, 1))")
                            .font(DS.Typo.number)
                    }
                    Gauge(value: ratio) { EmptyView() } currentValueLabel: {
                        Text("\(Int((ratio * 100).rounded()))%").monospacedDigit()
                            .font(DS.Typo.bodySmall)
                    }
                    .gaugeStyle(.accessoryLinearCapacity)
                    .tint(DS.Palette.accent)
                }
                .padding(16)
                .background(DS.Palette.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(DS.Palette.stroke, lineWidth: 1)
                )
                .foregroundStyle(DS.Palette.onCard)
                .padding(.horizontal)

                // Cartes de stats
                VStack(spacing: 14) {
                    SmallStatCard(
                        title: "Terminées ce mois",
                        value: "\(doneThis)",
                        systemImage: "checkmark.seal.fill",
                        accent: DS.Palette.success
                    )

                    SmallStatCard(
                        title: "Prévu ce mois",
                        value: "\(totalThis)",
                        systemImage: "calendar",
                        accent: DS.Palette.onCard.opacity(0.85)
                    )

                    SmallStatCard(
                        title: "Mois dernier",
                        value: "\(doneLast)/\(max(totalLast, 1))",
                        systemImage: "bell.badge.fill",
                        accent: DS.Palette.warning
                    )
                }
                .padding(.horizontal)

                // Bouton-carte : Réglages notifications (→ ouvre l'écran dédié)
                NavigationLink {
                    NotificationSettingsView(store: store)
                } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.blue.opacity(0.18))     // fond bleu léger
                                .frame(width: 44, height: 44)
                            Image(systemName: "bell.badge.fill")     // cloche de notif
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.blue)               // icône bleue
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Réglages notifications").font(DS.Typo.title)
                            Text("Personnalise la cadence par priorité")
                                .font(DS.Typo.bodySmall)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .background(DS.Palette.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(DS.Palette.stroke, lineWidth: 1)
                    )
                    .foregroundStyle(DS.Palette.onCard)
                    .padding(.horizontal)
                }


                // Mood pill
                StatusPill(text: mood.text, color: mood.color, symbol: mood.symbol)
                    .padding(.horizontal)
                    .padding(.top, 4)

                Spacer(minLength: 24)
            }
            .padding(.top, 8)
        }
        .scrollIndicators(.hidden)
    }
}

// MARK: - Subviews

private struct SmallStatCard: View {
    let title: String
    let value: String
    let systemImage: String
    let accent: Color

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(accent.opacity(0.18))
                    .frame(width: 44, height: 44)
                Image(systemName: systemImage)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(accent)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(DS.Typo.bodySmall)
                Text(value).font(DS.Typo.title)
            }
            .foregroundStyle(DS.Palette.onCard)

            Spacer()
        }
        .padding(16)
        .background(DS.Palette.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(DS.Palette.stroke, lineWidth: 1)
        )
    }
}

private struct StatusPill: View {
    let text: String
    let color: Color
    var symbol: String = "face.smiling"

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
            Text(text)
                .font(DS.Typo.bodySmall)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(color.opacity(0.18), in: Capsule())
        .foregroundStyle(color)
    }
}

#Preview {
    ProfileView(store: DeadlineStore())
}
