import SwiftUI

struct NotificationSettingsView: View {
    @ObservedObject var store: DeadlineStore
    @StateObject private var cadence = CadenceStore.shared

    @State private var isReplanning = false
    @State private var showSaved = false

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Rappels intelligents")
                        .font(DS.Typo.title)
                    Text("Choisis à quelle fréquence tu veux être rappelé selon la priorité. Ces réglages s’appliquent par défaut, et tu peux les changer à tout moment.")
                        .font(DS.Typo.bodySmall)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .listRowBackground(Color.clear)
            }

            CadenceSectionView(title: "Priorité haute", color: DS.Palette.danger, config: $cadence.set.high)
            CadenceSectionView(title: "Priorité moyenne", color: DS.Palette.warning, config: $cadence.set.medium)
            CadenceSectionView(title: "Priorité basse", color: .blue, config: $cadence.set.low)

            Section {
                Button(role: .destructive) {
                    cadence.resetToDefault()
                } label: {
                    Label("Réinitialiser les réglages", systemImage: "arrow.counterclockwise")
                }

                Button {
                    Task {
                        isReplanning = true
                        let now = Date()
                        // Replanifie seulement ce qui est à venir et pas encore terminé
                        for item in store.items where item.dueDate > now && !item.isFullyDone {
                            // Annule proprement (API publique dispo dans ton manager)
                            NotificationManager.shared.cancelNotification(id: item.id)
                            // Reprogramme selon la cadence + offset perso éventuel
                            await NotificationManager.shared.scheduleNotification(for: item,
                                                                                  reminderOffset: item.reminderOffset)
                        }
                        isReplanning = false
                        showSaved = true
                    }
                } label: {
                    Label("Appliquer aux deadlines existantes", systemImage: "bell.badge")
                }
            } footer: {
                Text("Astuce : sans replanifier, ces réglages s’appliquent déjà aux nouvelles deadlines et à celles que tu modifies.")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(DS.Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Notifications").font(DS.Typo.display)
            }
        }
        .overlay {
            if isReplanning {
                ProgressView("Replanification…")
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
        .alert("Réglages appliqués", isPresented: $showSaved) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Les notifications à venir ont été reprogrammées selon tes préférences.")
        }
    }
}

// MARK: - Sous-vue : section de réglages pour une priorité

private struct CadenceSectionView: View {
    let title: String
    let color: Color
    @Binding var config: CadenceConfig

    var body: some View {
        Section {
            // > 15 jours (en jours)
            PickerRow(title: "Loin (> 15 jours)",
                      binding: Binding(get: { config.farDays ?? 0 },
                                       set: { config.farDays = $0 == 0 ? nil : $0 }),
                      options: [
                        (0, "Désactivé"),
                        (7, "Tous les 7 jours"),
                        (3, "Tous les 3 jours"),
                        (2, "Tous les 2 jours"),
                        (1, "Tous les jours")
                      ])

            // 15 → 5 jours (en jours)
            PickerRow(title: "15 → 5 jours",
                      binding: Binding(get: { config.midDays ?? 0 },
                                       set: { config.midDays = $0 == 0 ? nil : $0 }),
                      options: [
                        (0, "Désactivé"),
                        (2, "Tous les 2 jours"),
                        (1, "Tous les jours")
                      ])

            // 5 → 1 jour (en heures)
            PickerRow(title: "Proche (5 → 1 jour)",
                      binding: Binding(get: { config.nearHours ?? 0 },
                                       set: { config.nearHours = $0 == 0 ? nil : $0 }),
                      options: [
                        (0, "Désactivé"),
                        (24, "Chaque 24 h"),
                        (12, "Chaque 12 h")
                      ])

            // Dernier jour (en heures)
            PickerRow(title: "Dernier jour (24 h)",
                      binding: Binding(get: { config.lastDayHours ?? 0 },
                                       set: { config.lastDayHours = $0 == 0 ? nil : $0 }),
                      options: [
                        (0, "Désactivé"),
                        (12, "Chaque 12 h"),
                        (6, "Chaque 6 h"),
                        (3, "Chaque 3 h")
                      ])

            // Dernières heures (< 12 h, en heures)
            PickerRow(title: "Dernières heures (< 12 h)",
                      binding: Binding(get: { config.lastHours ?? 0 },
                                       set: { config.lastHours = $0 == 0 ? nil : $0 }),
                      options: [
                        (0, "Désactivé"),
                        (2, "Chaque 2 h"),
                        (1, "Chaque heure")
                      ])
        } header: {
            HStack(spacing: 8) {
                Circle().fill(color).frame(width: 10, height: 10)
                Text(title)
            }
        }
    }
}

// MARK: - Sous-vue : une ligne Picker simple (évite la complexité du type-check)

private struct PickerRow: View {
    let title: String
    let binding: Binding<Int>
    let options: [(Int, String)]

    var body: some View {
        Picker(title, selection: binding) {
            ForEach(options, id: \.0) { value, label in
                Text(label).tag(value)
            }
        }
    }
}
