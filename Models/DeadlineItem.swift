import Foundation

// Priorité d'une deadline (sert pour l’escalade des rappels)
enum DeadlinePriority: String, Codable, CaseIterable, Equatable, Identifiable {
    case low     = "Basse"
    case medium  = "Moyenne"
    case high    = "Haute"

    var id: String { rawValue }

    // (facultatif) un petit poids pour classer si besoin
    var weight: Int {
        switch self {
        case .low: return 0
        case .medium: return 1
        case .high: return 2
        }
    }
}

struct Subtask: Identifiable, Codable, Equatable {
    var id = UUID()
    var text: String
    var isDone: Bool = false
}

struct DeadlineItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var dueDate: Date
    var subtasks: [Subtask] = []
    var completedAt: Date? = nil
    var reminderOffset: TimeInterval? = nil    // rappel spécifique (sinon rappel global)
    var priority: DeadlinePriority = .medium   // ✅ nouveau champ priorité

    // Vrai si toutes les étapes sont cochées OU si pas de checklist mais marqué terminé
    var isFullyDone: Bool {
        if !subtasks.isEmpty {
            return subtasks.allSatisfy { $0.isDone }
        }
        return completedAt != nil
    }

    // Nombre d’étapes cochées
    var completedCount: Int { subtasks.filter { $0.isDone }.count }

    // Aide : échue (date passée et non terminée)
    var isOverdue: Bool { Date() > dueDate && !isFullyDone }

    // Aide : terminée à temps (si completedAt existe et avant l’échéance)
    var isCompletedOnTime: Bool {
        if let completion = completedAt { return completion <= dueDate }
        return false
    }
}
