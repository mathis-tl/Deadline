import SwiftUI

struct ContentView: View {
    @ObservedObject var store: DeadlineStore
    @State private var showingAdd = false
    @State private var showCleanInfo = false
    @Environment(\.undoManager) private var undoManager


    // MARK: - Sections (filtrage)
    private var upcoming: [DeadlineItem] {
        store.items
            .filter { $0.dueDate > Date() && !$0.isFullyDone }
            .sorted { $0.dueDate < $1.dueDate }
    }

    private var finishedEarly: [DeadlineItem] {
        store.items
            .filter { $0.dueDate > Date() && $0.isFullyDone }
            .sorted { $0.dueDate < $1.dueDate }
    }

    /// Validées (passées) mais **peuvent être masquées** de l’accueil
    private var validated: [DeadlineItem] {
        store.items
            .filter { $0.dueDate <= Date() && $0.isFullyDone && !store.isHiddenOnHome($0) }
            .sorted { $0.dueDate > $1.dueDate }
    }

    /// Échues (non terminées) mais **peuvent être masquées** de l’accueil
    private var expired: [DeadlineItem] {
        store.items
            .filter { $0.dueDate <= Date() && !$0.isFullyDone && !store.isHiddenOnHome($0) }
            .sorted { $0.dueDate > $1.dueDate }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            if store.items.isEmpty {
                // État vide
                VStack(spacing: 20) {
                    Text("Aucune deadline")
                        .font(DS.Typo.title)
                    Text("Ajoute ta première deadline avec le bouton +")
                        .font(DS.Typo.bodySmall)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.horizontal)
            } else {
                List {
                    // À venir
                    if !upcoming.isEmpty {
                        Section {
                            SectionHeader(title: "À venir")
                            ForEach(upcoming) { item in
                                row(for: item)
                            }
                        }
                    }

                    // Terminées en avance
                    if !finishedEarly.isEmpty {
                        Section {
                            SectionHeader(title: "Terminées en avance")
                            ForEach(finishedEarly) { item in
                                row(for: item)
                            }
                        }
                    }

                    // Validées
                    if !validated.isEmpty {
                        Section {
                            SectionHeader(title: "Validées")
                            ForEach(validated) { item in
                                row(for: item)
                            }
                        }
                    }

                    // Échues
                    if !expired.isEmpty {
                        Section {
                            SectionHeader(title: "Échues")
                            ForEach(expired) { item in
                                row(for: item)
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollIndicators(.hidden)
                .scrollContentBackground(.hidden)
                .background(DS.Palette.bg)
            }

            // Bouton flottant +
            FloatingAddButton { showingAdd = true }
        }
        // Coussin sous le header/logo
        .safeAreaInset(edge: .top) { Spacer().frame(height: 20) }
        .background(DS.Palette.bg.ignoresSafeArea())

        // Ajout
        .sheet(isPresented: $showingAdd) {
            NavigationStack {
                AddDeadlineView(store: store)
            }
        }
        

        // Toolbar (logo + menu nettoyage)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                HeaderHero()
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        store.archiveDoneAndOverdueOnHome()
                        showCleanInfo = true
                    } label: {
                        Label("Nettoyer validées & échues", systemImage: "trash.slash")
                    }

                    if !store.homeHiddenIDs.isEmpty {
                        Button {
                            store.unarchiveAllOnHome()
                        } label: {
                            Label("Tout réafficher", systemImage: "arrow.uturn.backward")
                        }
                    }
                    Button {
                            UserDefaults.standard.set(false, forKey: "hasSeenTutorial")
                            NotificationCenter.default.post(name: .showOnboarding, object: nil)
                        } label: {
                            Label("Voir le tutoriel", systemImage: "book.fill")
                        }

                }
                
                label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        // Message d’info après “fausse” suppression
        .alert("Nettoyage effectué", isPresented: $showCleanInfo) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Les deadlines validées et échues ont été retirées de l’accueil. Tu peux toujours les retrouver dans l’onglet Calendrier.")
        }
    }

    // MARK: - Row
    @ViewBuilder
    private func row(for item: DeadlineItem) -> some View {
        NavigationLink(destination: DeadlineDetailView(store: store, itemID: item.id)) {
            DeadlineCardView(item: item)
        }
        // Swipe gauche : supprimer
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                store.remove(item)
            } label: {
                Label("Supprimer", systemImage: "trash")
            }
        }
        // Swipe droite : (dé)valider
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            let willComplete = !item.isFullyDone
            Button {
                store.toggleCompleted(itemID: item.id, undoManager: undoManager)
            } label: {
                Label(willComplete ? "Valider" : "Annuler", systemImage: willComplete ? "checkmark.circle.fill" : "arrow.uturn.backward")
            }
            .tint(willComplete ? DS.Palette.success : DS.Palette.warning)
        }
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }
}

// MARK: - Header de section custom (non épinglé, pas de fond gris)

#Preview {
    ContentView(store: DeadlineStore())
}
