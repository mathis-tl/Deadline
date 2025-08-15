import Foundation

@MainActor
final class DeadlineStore: ObservableObject {
    @Published private(set) var items: [DeadlineItem] = [] {
        didSet { Task { await save() } }
    }
    
    // MARK: - Archive d’accueil (fausse suppression)
    @Published var homeHiddenIDs: Set<UUID> = {
        if let arr = UserDefaults.standard.array(forKey: "homeHiddenIDs") as? [String] {
            return Set(arr.compactMap(UUID.init(uuidString:)))
        }
        return []
    }()

    private func persistHomeHidden() {
        UserDefaults.standard.set(Array(homeHiddenIDs).map(\.uuidString), forKey: "homeHiddenIDs")
    }

    func isHiddenOnHome(_ item: DeadlineItem) -> Bool {
        homeHiddenIDs.contains(item.id)
    }

    /// Cache toutes les deadlines validées OU échues de l’accueil (non destructif)
    func archiveDoneAndOverdueOnHome() {
        let ids = items
            .filter { $0.isFullyDone || $0.isOverdue }
            .map(\.id)
        guard !ids.isEmpty else { return }
        homeHiddenIDs.formUnion(ids)
        persistHomeHidden()
    }

    /// Ré-affiche tout sur l’accueil (si jamais tu veux annuler)
    func unarchiveAllOnHome() {
        homeHiddenIDs.removeAll()
        persistHomeHidden()
    }

    // MARK: - Load / Save (JSON)
    func load() async {
        do {
            let url = try fileURL()
            guard FileManager.default.fileExists(atPath: url.path) else { return }
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode([DeadlineItem].self, from: data)
            items = decoded.sorted { $0.dueDate < $1.dueDate }
        } catch {
            print("Load failed: \(error)")
        }
    }

    private func save() async {
        do {
            let url = try fileURL()
            let data = try JSONEncoder().encode(items)
            try data.write(to: url, options: .atomic)
        } catch {
            print("Save failed: \(error)")
        }
    }

    private func fileURL() throws -> URL {
        let dir = try FileManager.default.url(for: .documentDirectory, in: .userDomainMask,
                                              appropriateFor: nil, create: true)
        return dir.appendingPathComponent("deadlines.json")
    }

    // MARK: - CRUD Deadline
    func add(title: String,
             dueDate: Date,
             subtasks: [Subtask] = [],
             reminderOffset: TimeInterval? = nil,
             priority: DeadlinePriority = .medium) async
    {
        var adjusted = dueDate
        if adjusted <= Date() { adjusted = Date().addingTimeInterval(30) }

        let item = DeadlineItem(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            dueDate: adjusted,
            subtasks: subtasks,
            completedAt: nil,
            reminderOffset: reminderOffset,   // on garde pour compat modèle, mais non utilisé
            priority: priority
        )
        items.append(item)
        sortInPlace()

        // Planifie escalade + rush ≤ 1h
        await NotificationManager.shared.scheduleEscalatingNotifications(for: item)
    }
    
    func setPriority(itemID: UUID, priority: DeadlinePriority, undoManager: UndoManager?) {
        guard let i = items.firstIndex(where: { $0.id == itemID }) else { return }
        let old = items[i].priority
        items[i].priority = priority

        Task {
            await NotificationManager.shared.scheduleEscalatingNotifications(for: items[i])
        }

        undoManager?.registerUndo(withTarget: self) { store in
            store.setPriority(itemID: itemID, priority: old, undoManager: undoManager)
        }
    }

    func update(itemID: UUID,
                title: String,
                dueDate: Date,
                reminderOffset: TimeInterval?,
                undoManager: UndoManager?)
    {
        guard let i = items.firstIndex(where: { $0.id == itemID }) else { return }
        let old = items[i]

        let newTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        var newDate = dueDate
        if newDate <= Date() { newDate = Date().addingTimeInterval(30) }

        items[i].title = newTitle.isEmpty ? old.title : newTitle
        items[i].dueDate = newDate
        items[i].reminderOffset = reminderOffset   // OK (compat), mais non utilisé
        sortInPlace()

        Task { await NotificationManager.shared.scheduleEscalatingNotifications(for: items[i]) }

        undoManager?.registerUndo(withTarget: self) { store in
            store.update(itemID: old.id,
                         title: old.title,
                         dueDate: old.dueDate,
                         reminderOffset: old.reminderOffset,
                         undoManager: undoManager)
        }
    }

    func remove(_ item: DeadlineItem) {
        items.removeAll { $0.id == item.id }
        // Annule toute notif liée
        NotificationManager.shared.cancelNotification(id: item.id)
    }

    // MARK: - Terminer / Annuler terminé (avec Undo)
    func toggleCompleted(itemID: UUID, undoManager: UndoManager?) {
        guard let i = items.firstIndex(where: { $0.id == itemID }) else { return }
        let oldSubtasks = items[i].subtasks
        let oldCompletedAt = items[i].completedAt
        let id = items[i].id

        if items[i].isFullyDone {
            // Annuler terminé : on décoche tout si checklist existante, et on enlève completedAt
            items[i].completedAt = nil
            for idx in items[i].subtasks.indices { items[i].subtasks[idx].isDone = false }
        } else {
            // Marquer terminé maintenant
            for idx in items[i].subtasks.indices { items[i].subtasks[idx].isDone = true }
            items[i].completedAt = Date()
        }

        Task { await NotificationManager.shared.scheduleEscalatingNotifications(for: items[i]) }

        undoManager?.registerUndo(withTarget: self) { store in
            guard let j = store.items.firstIndex(where: { $0.id == itemID }) else { return }
            store.items[j].subtasks = oldSubtasks
            store.items[j].completedAt = oldCompletedAt
            Task { await NotificationManager.shared.scheduleEscalatingNotifications(for: store.items[j]) }
        }
    }

    // MARK: - Subtasks + Undo
    func toggleSubtask(itemID: UUID, subtaskID: UUID, isDone: Bool, undoManager: UndoManager?) {
        guard let i = items.firstIndex(where: { $0.id == itemID }),
              let j = items[i].subtasks.firstIndex(where: { $0.id == subtaskID }) else { return }

        let prev = items[i].subtasks[j].isDone
        items[i].subtasks[j].isDone = isDone

        // met à jour completedAt selon l'état global
        if items[i].subtasks.allSatisfy({ $0.isDone }) {
            items[i].completedAt = items[i].completedAt ?? Date()
        } else {
            items[i].completedAt = nil
        }

        Task { await NotificationManager.shared.scheduleEscalatingNotifications(for: items[i]) }

        undoManager?.registerUndo(withTarget: self) { store in
            store.toggleSubtask(itemID: itemID, subtaskID: subtaskID, isDone: prev, undoManager: undoManager)
        }
    }

    func addSubtask(itemID: UUID, text: String, undoManager: UndoManager?) {
        guard let i = items.firstIndex(where: { $0.id == itemID }) else { return }
        let new = Subtask(text: text)
        items[i].subtasks.append(new)

        if !items[i].subtasks.allSatisfy({ $0.isDone }) {
            items[i].completedAt = nil
        }

        Task { await NotificationManager.shared.scheduleEscalatingNotifications(for: items[i]) }

        undoManager?.registerUndo(withTarget: self) { store in
            store.deleteSubtasks(itemID: itemID, subtaskIDs: [new.id], undoManager: undoManager)
        }
    }

    func deleteSubtasks(itemID: UUID, subtaskIDs: [UUID], undoManager: UndoManager?) {
        guard let i = items.firstIndex(where: { $0.id == itemID }) else { return }
        let removed = items[i].subtasks.filter { subtaskIDs.contains($0.id) }
        items[i].subtasks.removeAll { subtaskIDs.contains($0.id) }

        if items[i].subtasks.isEmpty {
            // plus de checklist → on considère non terminé sauf si completedAt déjà posé
            if items[i].completedAt == nil {
                // rien
            }
        } else if items[i].subtasks.allSatisfy({ $0.isDone }) {
            items[i].completedAt = items[i].completedAt ?? Date()
        } else {
            items[i].completedAt = nil
        }

        Task { await NotificationManager.shared.scheduleEscalatingNotifications(for: items[i]) }

        undoManager?.registerUndo(withTarget: self) { store in
            guard let k = store.items.firstIndex(where: { $0.id == itemID }) else { return }
            store.items[k].subtasks.append(contentsOf: removed)
            if store.items[k].subtasks.allSatisfy({ $0.isDone }) {
                store.items[k].completedAt = store.items[k].completedAt ?? Date()
            } else {
                store.items[k].completedAt = nil
            }
            Task { await NotificationManager.shared.scheduleEscalatingNotifications(for: store.items[k]) }
        }
    }

    // Réordonner les étapes
    func moveSubtasks(itemID: UUID, from source: IndexSet, to destination: Int, undoManager: UndoManager?) {
        guard let i = items.firstIndex(where: { $0.id == itemID }) else { return }
        let old = items[i].subtasks
        var copy = items[i].subtasks
        copy.move(fromOffsets: source, toOffset: destination)
        items[i].subtasks = copy

        if items[i].subtasks.allSatisfy({ $0.isDone }) {
            items[i].completedAt = items[i].completedAt ?? Date()
        } else {
            items[i].completedAt = nil
        }

        Task { await NotificationManager.shared.scheduleEscalatingNotifications(for: items[i]) }

        undoManager?.registerUndo(withTarget: self) { store in
            guard let j = store.items.firstIndex(where: { $0.id == itemID }) else { return }
            store.items[j].subtasks = old
            if store.items[j].subtasks.allSatisfy({ $0.isDone }) {
                store.items[j].completedAt = store.items[j].completedAt ?? Date()
            } else {
                store.items[j].completedAt = nil
            }
            Task { await NotificationManager.shared.scheduleEscalatingNotifications(for: store.items[j]) }
        }
    }

    // Renommer une étape
    func renameSubtask(itemID: UUID, subtaskID: UUID, newText: String, undoManager: UndoManager?) {
        guard let i = items.firstIndex(where: { $0.id == itemID }),
              let j = items[i].subtasks.firstIndex(where: { $0.id == subtaskID }) else { return }
        let old = items[i].subtasks[j].text
        items[i].subtasks[j].text = newText.trimmingCharacters(in: .whitespacesAndNewlines)

        undoManager?.registerUndo(withTarget: self) { store in
            store.renameSubtask(itemID: itemID, subtaskID: subtaskID, newText: old, undoManager: undoManager)
        }
    }

    // Renommer la deadline (met à jour les titres des notifs futures)
    func renameDeadline(itemID: UUID, newTitle: String, undoManager: UndoManager?) {
        guard let index = items.firstIndex(where: { $0.id == itemID }) else { return }
        let old = items[index].title
        items[index].title = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)

        Task { await NotificationManager.shared.scheduleEscalatingNotifications(for: items[index]) }

        undoManager?.registerUndo(withTarget: self) { store in
            store.renameDeadline(itemID: itemID, newTitle: old, undoManager: undoManager)
        }
    }

    // MARK: - Helpers
    private func sortInPlace() {
        items.sort { $0.dueDate < $1.dueDate }
    }

    // Stats (Profil)
    func completedCount(inMonth offset: Int = 0,
                        now: Date = .now,
                        calendar: Calendar = .current) -> Int {
        guard let date = calendar.date(byAdding: .month, value: offset, to: now) else { return 0 }
        return items.filter {
            $0.isFullyDone && calendar.isDate($0.dueDate, equalTo: date, toGranularity: .month)
        }.count
    }

    func totalCount(inMonth offset: Int = 0,
                    now: Date = .now,
                    calendar: Calendar = .current) -> Int {
        guard let date = calendar.date(byAdding: .month, value: offset, to: now) else { return 0 }
        return items.filter {
            calendar.isDate($0.dueDate, equalTo: date, toGranularity: .month)
        }.count
    }
}
