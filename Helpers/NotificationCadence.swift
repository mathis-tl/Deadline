import Foundation
import Combine

// MARK: - Modèle de cadence

struct CadenceConfig: Codable, Equatable {
    /// Intervalle (en jours) quand l’échéance est à plus de 15 jours
    var farDays: Int?       // nil = désactivé
    /// Intervalle (en jours) entre J-15 et J-5
    var midDays: Int?       // nil = désactivé
    /// Intervalle (en heures) en approche (J-5 → J-1)
    var nearHours: Int?     // nil = désactivé
    /// Intervalle (en heures) le dernier jour (J-24h → J)
    var lastDayHours: Int?  // nil = désactivé
    /// Intervalle (en heures) dans les 12 dernières heures
    var lastHours: Int?     // nil = désactivé
}

struct CadenceSet: Codable, Equatable {
    var low: CadenceConfig
    var medium: CadenceConfig
    var high: CadenceConfig
}

// MARK: - Defaults (reflète ta logique actuelle)

extension CadenceSet {
    static let `default` = CadenceSet(
        low: CadenceConfig(
            farDays: 7,
            midDays: 2,
            nearHours: 24,
            lastDayHours: 12,
            lastHours: nil
        ),
        medium: CadenceConfig(
            farDays: 3,
            midDays: 1,
            nearHours: 12,
            lastDayHours: 6,
            lastHours: nil
        ),
        high: CadenceConfig(
            farDays: 2,
            midDays: 1,
            nearHours: 12,
            lastDayHours: 6,
            lastHours: 2
        )
    )
}

// MARK: - Store (UserDefaults)

final class CadenceStore: ObservableObject {
    static let shared = CadenceStore()

    private let key = "notifCadence_v1"
    @Published var set: CadenceSet {
        didSet { save() }
    }

    private init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode(CadenceSet.self, from: data) {
            self.set = decoded
        } else {
            self.set = .default
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(set) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func resetToDefault() {
        set = .default
    }
}

// MARK: - Générateur d’échéancier

enum NotificationCadenceBuilder {
    static func makeSchedule(due: Date,
                             priority: DeadlinePriority,
                             customOffsetSeconds: TimeInterval?) -> [Date] {

        // On récupère la config pour la priorité demandée
        let cfg: CadenceConfig = {
            switch priority {
            case .low:    return CadenceStore.shared.set.low
            case .medium: return CadenceStore.shared.set.medium
            case .high:   return CadenceStore.shared.set.high
            }
        }()

        let now = Date()
        guard due > now else { return [] }

        var dates: [Date] = []

        func addEveryDays(_ step: Int, from start: Date, to end: Date) {
            guard step > 0, end > start else { return }
            var t = start
            while t <= end {
                if t > now { dates.append(t) }
                t = Calendar.current.date(byAdding: .day, value: step, to: t)!
            }
        }
        func addEveryHours(_ step: Int, from start: Date, to end: Date) {
            guard step > 0, end > start else { return }
            var t = start
            while t <= end {
                if t > now { dates.append(t) }
                t = Calendar.current.date(byAdding: .hour, value: step, to: t)!
            }
        }

        // Fenêtres (bornes)
        let farEnd    = Calendar.current.date(byAdding: .day, value: -15, to: due)!
        let midStart  = farEnd
        let midEnd    = Calendar.current.date(byAdding: .day, value: -5, to: due)!
        let nearStart = midEnd
        let nearEnd   = Calendar.current.date(byAdding: .day, value: -1, to: due)!
        let lastStart = Calendar.current.date(byAdding: .day, value: -1, to: due)!
        let last12h   = Calendar.current.date(byAdding: .hour, value: -12, to: due)!

        // 1) > 15 jours (on aligne sur début de journée pour éviter les “minutes cheloues”)
        if let d = cfg.farDays {
            let align = Calendar.current.startOfDay(for: now)
            addEveryDays(d, from: align, to: farEnd)
        }
        // 2) 15 → 5 jours
        if let d = cfg.midDays {
            addEveryDays(d, from: midStart, to: midEnd)
        }
        // 3) 5 → 1 jour
        if let h = cfg.nearHours {
            addEveryHours(h, from: nearStart, to: nearEnd)
        }
        // 4) Dernier jour (24 h)
        if let h = cfg.lastDayHours {
            addEveryHours(h, from: lastStart, to: due)
        }
        // 5) Dernières heures (< 12 h)
        if let h = cfg.lastHours {
            addEveryHours(h, from: last12h, to: due)
        }

        // Rappel personnalisé (si défini sur la deadline)
        if let off = customOffsetSeconds {
            let d = due.addingTimeInterval(-off)
            if d > now { dates.append(d) }
        }

        // À l’échéance, toujours
        dates.append(due)

        // Déduplique + trie + limite (UNUserNotificationCenter peut limiter)
        let uniq = Array(Set(dates.map { $0.timeIntervalSince1970 }))
            .sorted()
            .map(Date.init(timeIntervalSince1970:))
        return Array(uniq.prefix(16))
    }
}
