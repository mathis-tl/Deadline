import SwiftUI
extension Notification.Name {
    static let showOnboarding = Notification.Name("showOnboarding")
}


struct RootView: View {
    @ObservedObject var store: DeadlineStore
    @AppStorage("hasSeenTutorial") private var hasSeenTutorial = false
    @State private var showOnboarding = false
    @State private var selectedTab = 0

    var body: some View {
        ZStack {
            DS.Palette.bg.ignoresSafeArea()   // ← fond clair/sombre natif

            TabView(selection: $selectedTab) {
                NavigationStack {
                    ContentView(store: store)
                }
                .tabItem {  Image("tab_deadline").renderingMode(.template) 
                    Text("Deadlines") }
                .tag(0)
                
                NavigationStack {
                        CalendarView(store: store)
                    }
                .tabItem { Label("Calendrier", systemImage: "calendar") }
                .tag(1)


                NavigationStack {
                    ProfileView(store: store)
                }
                .tabItem { Label("Profil", systemImage: "person.crop.circle") }
                .tag(2)
            }
            .tint(.primary) // ou DS.Palette.accent si tu veux noir partout
        }
        .onAppear { if !hasSeenTutorial { showOnboarding = true } }
        .onReceive(NotificationCenter.default.publisher(for: .showOnboarding)) { _ in
            showOnboarding = true
        }
        .sheet(isPresented: $showOnboarding) { OnboardingView() }
    }
}
