import SwiftUI

@main
struct DeadlineApp: App {
    @StateObject private var store = DeadlineStore()

    init() {
        NotificationManager.shared.configure()
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()   // fond transparent
        appearance.backgroundColor = .clear
        appearance.shadowColor = .clear                   // ⬅️ supprime le trait/hairline

        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
    }

    var body: some Scene {
        WindowGroup {
            RootView(store: store)
                .task {
                  

                    await NotificationManager.shared.requestPermission()
                    if UserDefaults.standard.object(forKey: "globalReminderOffset") == nil {
                        UserDefaults.standard.set(3600.0, forKey: "globalReminderOffset")
                    }
                    await store.load()
                }
        }
    }
}
