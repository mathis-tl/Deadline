import SwiftUI

// MARK: - Badges

struct PriorityTag: View {
    let priority: DeadlinePriority

    var body: some View {
        let (label, icon, color): (String, String, Color) = {
            switch priority {
            case .high:
                return ("Haute", "exclamationmark.triangle.fill", DS.Palette.danger)   // rouge
            case .medium:
                return ("Moyenne", "exclamationmark.circle.fill", DS.Palette.warning) // orange
            case .low:
                return ("Basse", "arrow.down.circle.fill", .blue)                     // bleu
                // si tu préfères, remplace .blue par DS.Palette.accentBleu après l'ajout dans le DS
            }
        }()

        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(label)
        }
        .font(DS.Typo.chip)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(color.opacity(0.18), in: Capsule())           // fond léger
        .overlay(                                                  // trait pour le relief
            Capsule().stroke(color.opacity(0.65), lineWidth: 1)
        )
        .foregroundStyle(color)                                    // texte + icône colorés
    }
}


// Stats (Profil)
struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2.bold())
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(color, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(DS.Typo.chip).foregroundStyle(DS.Palette.subtle)
                Text(value).font(DS.Typo.number)
            }
            Spacer()
        }
        .dsCard()
        .background(DS.Palette.card.opacity(0.0)) // carte profil reste claire
    }
}

struct MoodPill: View {
    let text: String
    let color: Color
    let symbol: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
            Text(text)
        }
        .font(DS.Typo.chip)
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(color.opacity(0.12), in: Capsule())
        .foregroundStyle(color)
    }
}

struct ProgressBadge: View {
    let done: Int
    let total: Int
    var body: some View {
        HStack(spacing: 8) {
            ProgressView(value: Double(done), total: Double(max(total, 1)))
                .tint(DS.Palette.onCard)
                .frame(width: 90)
            Text("\(done)/\(total)")
                .font(DS.Typo.chip)
                .foregroundStyle(DS.Palette.onCardSubtle)
        }
        .accessibilityLabel("Progression \(done) sur \(total)")
    }
}

struct StatusChip: View {
    enum Kind { case upcoming, early, validated, expired }
    let kind: Kind
    var body: some View {
        let (text, fg): (String, Color) = {
            switch kind {
            case .upcoming:  return ("À venir", DS.Palette.onCard)
            case .early:     return ("En avance", DS.Palette.onCard)
            case .validated: return ("Validée", DS.Palette.success)
            case .expired:   return ("Échue", DS.Palette.danger)
            }
        }()
        return Text(text)
            .font(DS.Typo.chip)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(fg.opacity(0.14), in: Capsule())
            .foregroundStyle(fg)
    }
}

// MARK: - Carte Deadline (noire)



struct DeadlineCardView: View {
    let item: DeadlineItem
    private let fr = Locale(identifier: "fr_FR")

    private var status: StatusChip.Kind {
        if item.dueDate > Date() && !item.isFullyDone { return .upcoming }
        if item.dueDate > Date() && item.isFullyDone { return .early }
        if item.isFullyDone { return .validated }
        return .expired
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {

            // Titre + statut (inchangé)
            HStack(alignment: .firstTextBaseline) {
                Text(item.title)
                    .font(DS.Typo.title)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 8)
                StatusChip(kind: status)
            }

            // Date + heure → **FR** et **sans** compte à rebours
            HStack(spacing: 8) {
                Image(systemName: "calendar")
                Text(item.dueDate.formatted(.dateTime.day().month(.wide).year().locale(fr)))
                Text("•")
                Text(item.dueDate.formatted(.dateTime.hour().minute().locale(fr)))
                Spacer()
            }
            .font(DS.Typo.bodySmall)
            .foregroundStyle(DS.Palette.onCardSubtle)

            // Priorité colorée + progression (inchangé)
            HStack {
                PriorityTag(priority: item.priority)
                Spacer()
                if !item.subtasks.isEmpty {
                    ProgressBadge(done: item.completedCount, total: item.subtasks.count)
                }
            }
        }
        .dsCard()                                // fond noir + bord + ombre (ton helper)
        .foregroundStyle(DS.Palette.onCard)      // texte en blanc
    }
}



struct FormCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder _ content: () -> Content) { self.content = content() }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(16)
            .background(DS.Palette.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(DS.Palette.stroke, lineWidth: 1)
            )
            .foregroundStyle(DS.Palette.onCard)
    }
}



// MARK: - Section header (unique & tolérant)
struct SectionHeader: View {
    let text: String
    init(_ text: String) { self.text = text }          // sans label
    init(text: String) { self.text = text }            // label `text:`
    init(title: String) { self.text = title }          // label `title:` (compat)

    var body: some View {
        Text(text)
            .font(DS.Typo.bodySmall)
            .foregroundStyle(.secondary)
    }
}


// MARK: - Pilules Date & Heure (clair sur carte sombre)
struct DateTimePills: View {
    @Binding var date: Date
    @State private var showDate = false
    @State private var showTime = false

    var body: some View {
        HStack(spacing: 12) {
            PillButton(title: date.formatted(.dateTime.day().month(.wide).year())) {
                showDate = true
            }
            PillButton(title: date.formatted(.dateTime.hour().minute())) {
                showTime = true
            }
        }
        // Feuille choix DATE
        .sheet(isPresented: $showDate) {
            NavigationStack {
                VStack {
                    DatePicker("", selection: $date, displayedComponents: [.date])
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        .tint(DS.Palette.accent)
                        .padding()
                }
                .navigationTitle("Choisir une date")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("OK") { showDate = false }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
        // Feuille choix HEURE
        .sheet(isPresented: $showTime) {
            NavigationStack {
                VStack(spacing: 16) {
                    DatePicker("Heure", selection: $date, displayedComponents: [.hourAndMinute])
                        .datePickerStyle(.wheel)
                        .tint(DS.Palette.accent)
                        .labelsHidden()
                        .padding()
                }
                .navigationTitle("Choisir une heure")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("OK") { showTime = false }
                    }
                }
            }
            .presentationDetents([.fraction(0.35), .medium])
        }
    }
}

private struct PillButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(DS.Typo.body)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(.white.opacity(0.12))                // lisible sur carte noire
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(DS.Palette.stroke, lineWidth: 1)
                )
                .foregroundStyle(DS.Palette.onCard)                // texte blanc
        }
        .buttonStyle(.plain)
    }
}
