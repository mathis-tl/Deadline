import Foundation
import UserNotifications

@MainActor
final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()
    private let center = UNUserNotificationCenter.current()
    private override init() { super.init() }

    // À appeler au lancement de l’app (ex: dans DeadlineApp.init())
    func configure() {
        center.delegate = self
    }

    // MARK: - Permission
    func requestPermission() async {
        do {
            _ = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            print("Erreur permission notifications : \(error)")
        }
    }

    // MARK: - API publique (compat + escalade)
    /// Compat historique. On ignore l’offset custom (UI retirée).
    func scheduleNotification(for item: DeadlineItem, reminderOffset: TimeInterval? = nil) async {
        await scheduleEscalatingNotifications(for: item, extraSingleOffset: nil)
    }

    /// Nouvelle API : escalade existante + "rush" ≤ 1 h
    func scheduleEscalatingNotifications(for item: DeadlineItem, extraSingleOffset: TimeInterval? = nil) async {
        // Si terminé ou déjà passé → on nettoie et on sort
        guard !item.isFullyDone, item.dueDate > Date() else {
            await cancelAllNotifications(for: item.id)
            return
        }

        // On repart propre
        await cancelAllNotifications(for: item.id)

        // 1) Cadence “classique” (jours/heures) via NotificationCadenceBuilder (inchangée)
        var nodes = generateEscalationSchedule(dueDate: item.dueDate,
                                               priority: item.priority,
                                               title: item.title)

        // 2) Ajout des notifs “rush ≤ 1h” selon priorités (T-10 pour tous ; +T-30 ; +T-60)
        let rush = makeRushNodes(dueDate: item.dueDate,
                                 priority: item.priority,
                                 title: item.title)

        // Évite les doublons exacts de timestamp
        for n in rush where !nodes.contains(where: { abs($0.fireDate.timeIntervalSince1970 - n.fireDate.timeIntervalSince1970) < 0.5 }) {
            nodes.append(n)
        }

        // 3) (Compat) offset custom : ignoré désormais

        // 4) Programmation effective
        await addRequests(for: item, nodes: nodes)
    }

    /// Annule toutes les notifs d’une deadline (y compris anciens IDs simples)
    func cancelNotification(id: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [id.uuidString])
        Task { await cancelAllNotifications(for: id) }
    }

    // MARK: - Phases / libellés “classiques”

    private enum Phase: String {
        case far, mid, near, lastDay, lastHours
    }

    private func makeMessage(_ phase: Phase, title: String) -> String {
        switch phase {
        case .far:
            return "« \(title) » : tu peux prendre un peu d’avance 📅"
        case .mid:
            return "« \(title) » : on continue, garde le rythme ⚡"
        case .near:
            return "« \(title) » : ça approche vite, organise tes dernières étapes 🧩"
        case .lastDay:
            return "« \(title) » : dernière ligne droite ! 🚀"
        case .lastHours:
            return "« \(title) » : il ne reste plus beaucoup de temps — accélère 🏃‍♂️💨"
        }
    }

    // MARK: - Nodes

    private enum NodeKind: String, Hashable {
        case escalated   // calendrier “classique” (NotificationCadenceBuilder)
        case rush        // <= 1h : 60/30/10 min
    }

    private struct NotificationNode: Hashable {
        let fireDate: Date
        let title: String
        let body: String
        let kind: NodeKind
    }

    // Cadence “classique” conservée (jours/heures avant)
    private func generateEscalationSchedule(dueDate: Date,
                                            priority: DeadlinePriority,
                                            title: String) -> [NotificationNode] {
        let now = Date()

        let dates = NotificationCadenceBuilder.makeSchedule(
            due: dueDate,
            priority: priority,
            customOffsetSeconds: nil
        )

        guard !dates.isEmpty else { return [] }

        func phase(for d: Date) -> Phase {
            let delta = dueDate.timeIntervalSince(d)
            if delta <= 12 * 3600 { return .lastHours }
            if delta <= 24 * 3600 { return .lastDay }
            if delta <= 5  * 86400 { return .near }
            if delta <= 15 * 86400 { return .mid }
            return .far
        }

        var nodes: [NotificationNode] = []
        for d in dates {
            guard d > now else { continue }

            let p = phase(for: d)
            let titleText = "⏳ \(title)"
            let bodyText = makeMessage(p, title: title)

            nodes.append(NotificationNode(
                fireDate: d,
                title: titleText,
                body: bodyText,
                kind: .escalated
            ))
        }

        // Déduplique + tri + limite
        let unique = Array(Set(nodes)).sorted { $0.fireDate < $1.fireDate }
        return Array(unique.prefix(16))
    }

    // Règle “rush” (≤ 1h) demandée :
    // - Basse : T-10
    // - Moyenne : T-30, T-10
    // - Haute : T-60, T-30, T-10
    private func makeRushNodes(dueDate: Date,
                               priority: DeadlinePriority,
                               title: String) -> [NotificationNode] {
        let now = Date()
        let offsets: [TimeInterval]
        switch priority {
        case .low:
            offsets = [TimeInterval(10 * 60)]
        case .medium:
            offsets = [TimeInterval(30 * 60), TimeInterval(10 * 60)]
        case .high:
            offsets = [TimeInterval(60 * 60), TimeInterval(30 * 60), TimeInterval(10 * 60)]
        }

        return offsets.compactMap { off in
            guard off <= 3600 else { return nil } // uniquement la dernière heure
            let fire = dueDate.addingTimeInterval(-off)
            guard fire > now else { return nil }  // pas d’événement passé

            let minutes = Int(off / 60)
            let body = "Dépêche-toi, il ne te reste que \(minutes) minute\(minutes > 1 ? "s" : "")"
            return NotificationNode(fireDate: fire,
                                    title: "⏳ \(title)",
                                    body: body,
                                    kind: .rush)
        }
    }

    // MARK: - Programmation

    private func addRequests(for item: DeadlineItem, nodes: [NotificationNode]) async {
        guard !nodes.isEmpty else { return }

        for node in nodes.sorted(by: { $0.fireDate < $1.fireDate }) {
            let id = makeIdentifier(itemID: item.id, date: node.fireDate, kind: node.kind)

            let content = UNMutableNotificationContent()
            content.title = node.title
            content.body = node.body
            content.sound = .default

            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second],
                                                        from: node.fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)

            let req = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
            do {
                try await center.add(req)
            } catch {
                print("Erreur ajout notif \(id): \(error)")
            }
        }
    }

    // MARK: - Annulation

    private func cancelAllNotifications(for itemID: UUID) async {
        let all = await pendingRequests()
        let prefix = prefixFor(itemID: itemID)
        let ids = all
            .map { $0.identifier }
            .filter { $0.hasPrefix(prefix) || $0 == itemID.uuidString }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    private func pendingRequests() async -> [UNNotificationRequest] {
        await withCheckedContinuation { cont in
            center.getPendingNotificationRequests { reqs in
                cont.resume(returning: reqs)
            }
        }
    }

    // MARK: - Foreground (afficher même si l’app est ouverte)
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .badge])
    }

    // MARK: - Identifiants

    private func makeIdentifier(itemID: UUID, date: Date, kind: NodeKind) -> String {
        let ts = Int(date.timeIntervalSince1970)
        return "\(prefixFor(itemID: itemID))#\(ts)#\(kind.rawValue)"
    }

    private func prefixFor(itemID: UUID) -> String {
        "deadline-\(itemID.uuidString)"
    }
}
