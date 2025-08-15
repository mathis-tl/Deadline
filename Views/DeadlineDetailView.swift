import SwiftUI

struct DeadlineDetailView: View {
    @ObservedObject var store: DeadlineStore
    let itemID: UUID

    @Environment(\.undoManager) private var undoManager

    // Checklist : ajout inline
    @State private var isAddingStep = false
    @State private var newStepText = ""
    @FocusState private var addFieldFocused: Bool

    // Renommage (deadline ou subtask)
    @State private var isRenamingSheet = false
    @State private var renameText = ""
    @State private var renamingSubtaskID: UUID? = nil

    // Edition méta
    @State private var isEditingMeta = false
    @State private var editDueDate = Date()
    @State private var editPriority: DeadlinePriority = .medium

    // Locale + fond
    private let fr = Locale(identifier: "fr_FR")
    private let beigeBG = Color(red: 0.97, green: 0.95, blue: 0.90)

    // Récup item
    private var item: DeadlineItem? {
        store.items.first(where: { $0.id == itemID })
    }

    var body: some View {
        Group {
            if let item {
                content(for: item)
            } else {
                notFound
            }
        }
        .background(beigeBG.ignoresSafeArea())
    }

    // MARK: - Content
    private func content(for item: DeadlineItem) -> some View {
        NavigationStack {
            List {
                // ---- Titre centré SOUS la barre ----
                pageTitleSection("Détails")

                headerSection(item)
                checklistSection(item)
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .environment(\.locale, fr)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // ⬇️ on NE met plus de titre centré dans la barre
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button("Modifier") {
                        editDueDate = item.dueDate
                        editPriority = item.priority
                        isEditingMeta = true
                    }
                    .font(DS.Typo.body)

                    Button("Renommer") {
                        renamingSubtaskID = nil
                        renameText = item.title
                        isRenamingSheet = true
                    }
                    .font(DS.Typo.body)
                }
            }
            // Sheet : renommer (deadline ou subtask)
            .sheet(isPresented: $isRenamingSheet) {
                NavigationStack {
                    Form {
                        Section(renamingSubtaskID == nil ? "Renommer la deadline" : "Renommer l’étape") {
                            TextField("Nouveau titre", text: $renameText)
                                .textInputAutocapitalization(.sentences)
                                .font(DS.Typo.title)
                        }
                    }
                    .font(DS.Typo.body)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .principal) {
                            Text("Renommer").font(DS.Typo.display)
                        }
                        ToolbarItem(placement: .navigationBarLeading) {
                            Button("Annuler") { isRenamingSheet = false }.font(DS.Typo.body)
                        }
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("Enregistrer") {
                                let trimmed = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard !trimmed.isEmpty else { return }
                                if let sid = renamingSubtaskID {
                                    store.renameSubtask(itemID: item.id,
                                                        subtaskID: sid,
                                                        newText: trimmed,
                                                        undoManager: undoManager)
                                } else {
                                    store.renameDeadline(itemID: item.id,
                                                         newTitle: trimmed,
                                                         undoManager: undoManager)
                                }
                                isRenamingSheet = false
                            }
                            .disabled(renameText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            .font(DS.Typo.body)
                        }
                    }
                }
                .presentationDetents([.medium])
            }
            // Sheet : modifier (date / priorité) — plus de rappel spécifique
            .sheet(isPresented: $isEditingMeta) {
                NavigationStack {
                    Form {
                        // ---- Titre centré SOUS la barre ----
                        formTitleSection("Modifier")

                        Section("Nouvelle échéance") {
                            Section("Nouvelle échéance") {
                                DateTimePills(date: $editDueDate)
                                    .font(DS.Typo.body)
                            }

                        }

                        Section("Priorité") {
                            Picker("Niveau", selection: $editPriority) {
                                Text("Basse").tag(DeadlinePriority.low)
                                Text("Moyenne").tag(DeadlinePriority.medium)
                                Text("Haute").tag(DeadlinePriority.high)
                            }
                            .pickerStyle(.segmented)
                            .tint(DS.Palette.accent)
                            .font(DS.Typo.body)
                        }
                    }
                    .font(DS.Typo.body)
                    .environment(\.locale, fr)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        // ⬇️ plus de titre centré dans la barre
                        ToolbarItem(placement: .navigationBarLeading) {
                            Button("Annuler") { isEditingMeta = false }.font(DS.Typo.body)
                        }
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("Enregistrer") {
                                var safeDate = editDueDate
                                if safeDate <= Date() { safeDate = Date().addingTimeInterval(60) }

                                store.update(itemID: item.id,
                                             title: item.title,
                                             dueDate: safeDate,
                                             reminderOffset: nil,     // compat, ignoré par la planif
                                             undoManager: undoManager)

                                if editPriority != item.priority {
                                    store.setPriority(itemID: item.id,
                                                      priority: editPriority,
                                                      undoManager: undoManager)
                                }

                                isEditingMeta = false
                            }
                            .font(DS.Typo.body)
                        }
                    }
                }
                .presentationDetents([.medium, .large])
            }
        }
    }

    // MARK: - Sections

    private func headerSection(_ item: DeadlineItem) -> some View {
        Section {
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Détails")
                        .font(DS.Typo.bodySmall)
                        .foregroundStyle(DS.Palette.onCard.opacity(0.7))

                    HStack(alignment: .firstTextBaseline) {
                        Text(item.title).font(DS.Typo.title)
                        Spacer()
                        if item.isFullyDone {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(DS.Palette.success)
                        }
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "calendar")
                        Text(item.dueDate.formatted(.dateTime.day().month(.wide).year().locale(fr)))
                        Text("•")
                        Text(item.dueDate.formatted(.dateTime.hour().minute().locale(fr)))
                    }
                    .font(DS.Typo.bodySmall)
                    .foregroundStyle(DS.Palette.onCard.opacity(0.7))

                    HStack(spacing: 12) {
                        let (pLabel, pColor): (String, Color) = {
                            switch item.priority {
                            case .high:   return ("Haute", DS.Palette.danger)
                            case .medium: return ("Moyenne", DS.Palette.warning)
                            case .low:    return ("Basse", .blue)
                            }
                        }()
                        Text(pLabel)
                            .font(DS.Typo.chip)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(pColor.opacity(0.22), in: Capsule())
                            .foregroundStyle(pColor)

                        Text("Rappels automatiques activés (escalade + rush ≤ 1 h)")
                            .font(DS.Typo.bodySmall)
                            .foregroundStyle(DS.Palette.onCard.opacity(0.7))
                    }

                    if !item.subtasks.isEmpty {
                        ProgressView(value: Double(item.completedCount),
                                     total: Double(item.subtasks.count))
                    }
                }
            }
        }
        .listRowBackground(Color.clear)
        .listRowInsets(.init(top: 8, leading: 16, bottom: 4, trailing: 16))
        .listRowSeparator(.hidden)
    }

    private func checklistSection(_ item: DeadlineItem) -> some View {
        Section {
            Card {
                Text("Checklist")
                    .font(DS.Typo.bodySmall)
                    .foregroundStyle(DS.Palette.onCard.opacity(0.7))

                if item.subtasks.isEmpty {
                    Text("Aucune étape. Ajoute-en ci-dessous.")
                        .foregroundStyle(DS.Palette.onCard.opacity(0.7))
                        .font(DS.Typo.bodySmall)
                } else {
                    VStack(spacing: 0) {
                        ForEach(item.subtasks) { st in
                            HStack {
                                Button {
                                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                                    store.toggleSubtask(itemID: item.id,
                                                        subtaskID: st.id,
                                                        isDone: !st.isDone,
                                                        undoManager: undoManager)
                                } label: {
                                    Image(systemName: st.isDone ? "checkmark.circle.fill" : "circle")
                                        .imageScale(.large)
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(st.isDone ? DS.Palette.success
                                                           : DS.Palette.onCard.opacity(0.7))

                                Text(st.text)
                                    .font(DS.Typo.body)
                                    .foregroundStyle(DS.Palette.onCard)
                                    .lineLimit(2)
                                Spacer()

                                Button {
                                    renamingSubtaskID = st.id
                                    renameText = st.text
                                    isRenamingSheet = true
                                } label: {
                                    Image(systemName: "pencil")
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(DS.Palette.onCard.opacity(0.7))

                                Button(role: .destructive) {
                                    store.deleteSubtasks(itemID: item.id,
                                                         subtaskIDs: [st.id],
                                                         undoManager: undoManager)
                                } label: { Image(systemName: "trash") }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 8)
                            Divider().overlay(DS.Palette.onCard.opacity(0.08))
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                // Ajout inline
                if isAddingStep {
                    HStack(spacing: 10) {
                        TextField("Nouvelle étape", text: $newStepText)
                            .submitLabel(.done)
                            .onSubmit(commitAddStep)
                            .tint(DS.Palette.accent)
                            .foregroundStyle(DS.Palette.onCard)
                            .focused($addFieldFocused)

                        Button { commitAddStep() } label: {
                            Label("Ajouter", systemImage: "plus.circle.fill")
                        }
                        .disabled(newStepText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                isAddingStep = false
                                newStepText = ""
                            }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                        }
                        .foregroundStyle(DS.Palette.onCard.opacity(0.7))
                    }
                    .font(DS.Typo.body)
                    .onAppear { addFieldFocused = true }
                } else {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            isAddingStep = true
                        }
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Ajouter une étape")
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)
                    .font(DS.Typo.body)
                    .foregroundStyle(DS.Palette.onCard)
                }
            }
        }
        .listRowBackground(Color.clear)
        .listRowInsets(.init(top: 4, leading: 16, bottom: 16, trailing: 16))
        .listRowSeparator(.hidden)
    }

    // MARK: - Fallback
    private var notFound: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
            Text("Introuvable").font(DS.Typo.title)
            Text("Cette deadline n'existe plus.")
                .foregroundStyle(.secondary)
                .font(DS.Typo.bodySmall)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Helpers
    private func commitAddStep() {
        let t = newStepText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, let current = item else { return }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            store.addSubtask(itemID: current.id, text: t, undoManager: undoManager)
        }
        newStepText = ""
        isAddingStep = false
    }

    // Titre centré réutilisable (List)
    private func pageTitleSection(_ text: String) -> some View {
        Section {
            HStack {
                Spacer()
                Text(text)
                    .font(DS.Typo.display)
                    .foregroundStyle(.primary)
                Spacer()
            }
            .padding(.vertical, 6)
        }
        .listRowBackground(Color.clear)
        .listRowInsets(.init(top: 8, leading: 0, bottom: 0, trailing: 0))
        .listRowSeparator(.hidden)
    }

    // Titre centré réutilisable (Form dans sheet)
    private func formTitleSection(_ text: String) -> some View {
        Section {
            HStack {
                Spacer()
                Text(text)
                    .font(DS.Typo.display)
                    .foregroundStyle(.primary)
                Spacer()
            }
            .padding(.vertical, 6)
        }
        .listRowBackground(Color.clear)
        .listRowInsets(.init(top: 8, leading: 0, bottom: 0, trailing: 0))
        .listRowSeparator(.hidden)
    }
}

// MARK: - Carte DS locale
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
            .foregroundStyle(DS.Palette.onCard)
            .environment(\.colorScheme, .dark)
    }
}
