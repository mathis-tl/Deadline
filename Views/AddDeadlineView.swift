import SwiftUI

struct AddDeadlineView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: DeadlineStore

    // Détails
    @State private var title: String = ""
    @State private var date: Date = Date().addingTimeInterval(3600) // +1h par défaut

    // Priorité
    @State private var priority: DeadlinePriority = .medium

    // Checklist (brouillon avant enregistrement)
    @State private var draftSubtasks: [Subtask] = []
    @State private var newStepText: String = ""

    // Focus
    @FocusState private var focusTitle: Bool
    @FocusState private var focusNewStep: Bool

    // Locale FR + fond beige clair
    private let fr = Locale(identifier: "fr_FR")
    private let beigeBG = Color(red: 0.97, green: 0.95, blue: 0.90) // beige doux

    // Initialisation avec date préremplie (depuis Calendrier)
    init(store: DeadlineStore, presetDate: Date? = nil) {
        self._store = ObservedObject(wrappedValue: store)
        if let presetDate { self._date = State(initialValue: presetDate) }
    }

    var body: some View {
        NavigationStack {
            List {
                // Titre de page (centré et plus bas que la barre)
                Section {
                    HStack {
                        Spacer()
                        Text("Nouvelle Deadline")
                            .font(DS.Typo.display)
                            .foregroundStyle(.primary)
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(.init(top: 8, leading: 0, bottom: 0, trailing: 0)) // pas de marge latérale
                .listRowSeparator(.hidden)


                // DÉTAILS
                Section {
                    Card {
                        Text("Détails")
                            .font(DS.Typo.bodySmall)
                            .foregroundStyle(DS.Palette.onCard.opacity(0.7))

                        // Titre avec placeholder lisible
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Titre")
                                .font(DS.Typo.bodySmall)
                                .foregroundStyle(DS.Palette.onCard.opacity(0.7))

                            ZStack(alignment: .leading) {
                                if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    Text("Ex. : Rendre le dossier")
                                        .font(DS.Typo.title)
                                        .foregroundStyle(DS.Palette.onCard.opacity(0.5))
                                }
                                TextField("", text: $title)
                                    .textInputAutocapitalization(.sentences)
                                    .submitLabel(.done)
                                    .focused($focusTitle)
                                    .font(DS.Typo.title)
                                    .tint(Color.blue)
                                    .foregroundStyle(DS.Palette.onCard)
                            }
                        }

                        // Date & heure lisibles
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Date & heure")
                                .font(DS.Typo.bodySmall)
                                .foregroundStyle(DS.Palette.onCard.opacity(0.7))

                            Text("Date & heure")
                                .font(DS.Typo.bodySmall)
                                .foregroundStyle(DS.Palette.onCard.opacity(0.7))

                            DateTimePills(date: $date)    // <- au lieu du DatePicker compact


                        }
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(.init(top: 8, leading: 16, bottom: 4, trailing: 16))
                .listRowSeparator(.hidden)

                // PRIORITÉ — segmented (comme avant) et lisible
                Section {
                    Card {
                        Text("Priorité")
                            .font(DS.Typo.bodySmall)
                            .foregroundStyle(DS.Palette.onCard.opacity(0.7))

                        Picker("", selection: $priority) {
                            Text("Basse").tag(DeadlinePriority.low)
                            Text("Moyenne").tag(DeadlinePriority.medium)
                            Text("Haute").tag(DeadlinePriority.high)
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                        .tint(DS.Palette.accent)
                        .font(DS.Typo.body)
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(.init(top: 4, leading: 16, bottom: 4, trailing: 16))
                .listRowSeparator(.hidden)

                // CHECKLIST
                Section {
                    Card {
                        Text("Checklist")
                            .font(DS.Typo.bodySmall)
                            .foregroundStyle(DS.Palette.onCard.opacity(0.7))

                        if draftSubtasks.isEmpty {
                            Text("Ajoute des étapes pour suivre ta progression.")
                                .font(DS.Typo.bodySmall)
                                .foregroundStyle(DS.Palette.onCard.opacity(0.7))
                        } else {
                            VStack(spacing: 0) {
                                ForEach(draftSubtasks) { st in
                                    HStack(spacing: 10) {
                                        Image(systemName: st.isDone ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(st.isDone ? DS.Palette.success : DS.Palette.onCard.opacity(0.6))
                                            .imageScale(.large)
                                        Text(st.text)
                                            .font(DS.Typo.body)
                                            .foregroundStyle(DS.Palette.onCard)
                                            .lineLimit(2)
                                        Spacer()
                                        Button(role: .destructive) {
                                            if let idx = draftSubtasks.firstIndex(where: { $0.id == st.id }) {
                                                withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                                    draftSubtasks.remove(at: idx)
                                                }
                                            }
                                        } label: { Image(systemName: "trash") }
                                        .buttonStyle(.plain)
                                        .foregroundStyle(DS.Palette.onCard.opacity(0.7))
                                    }
                                    .padding(.vertical, 8)
                                    Divider().overlay(DS.Palette.onCard.opacity(0.08))
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        // Ajout d’étape
                        HStack(spacing: 10) {
                            TextField("Nouvelle étape", text: $newStepText)
                                .submitLabel(.done)
                                .onSubmit(addStep)
                                .tint(Color.blue)
                                .foregroundStyle(DS.Palette.onCard)

                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                addStep()
                            } label: {
                                Label("Ajouter", systemImage: "plus.circle.fill")
                            }
                            .disabled(newStepText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                        .font(DS.Typo.body)
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(.init(top: 4, leading: 16, bottom: 4, trailing: 16))
                .listRowSeparator(.hidden)

                // ENREGISTRER
                Section {
                    Button {
                        Task {
                            let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
                            let safeTitle = t.isEmpty ? "Deadline" : t
                            var safeDate = date
                            if safeDate <= Date() { safeDate = Date().addingTimeInterval(60) }

                            await store.add(
                                title: safeTitle,
                                dueDate: safeDate,
                                subtasks: draftSubtasks,
                                priority: priority       // ⬅️ plus d’offset spécifique
                            )
                            dismiss()
                        }
                    } label: {
                        Text("Enregistrer")
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(DS.Palette.accent)
                    .font(DS.Typo.title)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(.init(top: 0, leading: 16, bottom: 20, trailing: 16))
                .listRowSeparator(.hidden)
            }
            .font(DS.Typo.body)
            .environment(\.locale, fr)
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(beigeBG.ignoresSafeArea())   // fond beige clair
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annuler") { dismiss() }
                        .font(DS.Typo.body)
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { focusTitle = true }
            }
            .tint(DS.Palette.accent)
        }
    }

    // MARK: - Helpers

    private func addStep() {
        let trimmed = newStepText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            draftSubtasks.append(Subtask(text: trimmed))
        }
        newStepText = ""
    }
}

// MARK: - Carte DS (fichier local)
fileprivate struct Card<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(16)
            .background(DS.Palette.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(DS.Palette.stroke, lineWidth: 1)
            )
            .foregroundStyle(DS.Palette.onCard) // texte lisible
            .environment(\.colorScheme, .dark)  // contrôles/labels clairs sur carte sombre
    }
}
