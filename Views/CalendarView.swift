import SwiftUI

/// Calendrier :
/// - Bleu : aujourd’hui
/// - Vert : toutes les deadlines du jour terminées
/// - Rouge : au moins une non terminée
struct CalendarView: View {
    @ObservedObject var store: DeadlineStore

    // Mois affiché (ancré au 1er du mois)
    @State private var monthAnchor: Date = {
        var cal = Calendar.current
        cal.timeZone = .current
        let comps = cal.dateComponents([.year, .month], from: Date())
        return cal.date(from: comps) ?? Date()
    }()

    @State private var selectedDate: Date? = nil
    @State private var tappedDate: Date? = nil
    @State private var showSheet: Bool = false
    
    @State private var showAddForDay = false
    @State private var addPresetDate: Date? = nil
    @State private var menuDay: Date? = nil
    @State private var showDayMenu: Bool = false



    private var cal: Calendar {
        var c = Calendar.current
        c.firstWeekday = 2 // Lundi
        c.locale = Locale(identifier: "fr_FR") // ← FR forcé
        return c
    }
    private let fr = Locale(identifier: "fr_FR")



    private let columns = Array(repeating: GridItem(.flexible(), spacing: 7), count: 7)

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                header
                weekdayHeader

                LazyVGrid(columns: columns, spacing: 6) {
                    let grid = daysGrid()
                    ForEach(Array(grid.enumerated()), id: \.offset) { _, day in
                        if let day {
                            let count = items(for: day).count
                            DayCell(
                                date: day,
                                border: borderColor(for: day),
                                isToday: cal.isDateInToday(day),
                                isSelected: (tappedDate.map { cal.isDate($0, inSameDayAs: day) } ?? false),
                                count: count
                            )
                            // Tap simple : inchangé
                            .onTapGesture {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                tappedDate = day
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { tappedDate = nil }
                                selectedDate = day
                                if count > 0 { showSheet = true }
                            }
                            // Appui long : plus de contextMenu → pas de halo carré
                            .onLongPressGesture(minimumDuration: 0.35) {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                menuDay = day
                                showDayMenu = true
                            }
                        } else {
                            Color.clear.frame(height: 54)
                        }
 

                          
                    }
                }
                legend

                .padding(.horizontal, 0)
                .padding(.bottom, 24)
            }
            .padding(.top, 8)
            
        }
        .safeAreaPadding(.horizontal, 16)   // marge près des bords
        .safeAreaPadding(.bottom, 12)


        
        .background(DS.Palette.bg.ignoresSafeArea())
        .sheet(isPresented: $showSheet) {
            let d = selectedDate ?? Date()
            DayDetailSheet(store: store, date: d, items: items(for: d))
                .presentationDetents([.fraction(0.35), .medium, .large])
        }
        .sheet(isPresented: $showAddForDay) {
            NavigationStack {
                AddDeadlineView(store: store, presetDate: addPresetDate)
            }
        }
        .confirmationDialog(
            menuDay.map { $0.formatted(.dateTime.weekday(.wide).day().month(.wide)) } ?? "Actions",
            isPresented: $showDayMenu,
            presenting: menuDay
        ) { day in
            Button("Ajouter une deadline ce jour (9h)", systemImage: "plus") {
                if let d9 = cal.date(bySettingHour: 9, minute: 0, second: 0, of: day) {
                    addPresetDate = d9
                    showAddForDay = true
                }
            }
            Button("Voir la journée", systemImage: "calendar") {
                selectedDate = day
                showSheet = true
            }
            Button("Annuler", role: .cancel) { }
        }


        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Calendrier")
                    .font(DS.Typo.display)   // ← ta police titre
            }
        }

    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) {
                        monthAnchor = cal.date(byAdding: .month, value: -1, to: monthAnchor) ?? monthAnchor
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .padding(10)
                        .background(.ultraThinMaterial, in: Circle())
                }

                VStack(spacing: 2) {
                    Text(monthAnchor.formatted(.dateTime.month(.wide).locale(fr)))
                        .font(DS.Typo.title)

                    Text(monthAnchor.formatted(.dateTime.year().locale(fr)))
                        .font(DS.Typo.bodySmall)
                        .foregroundStyle(.secondary)

                }
                .frame(maxWidth: .infinity)

                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) {
                        monthAnchor = cal.date(byAdding: .month, value: 1, to: monthAnchor) ?? monthAnchor
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 17, weight: .semibold))
                        .padding(10)
                        .background(.ultraThinMaterial, in: Circle())
                }
            }

            // Chip "Aujourd'hui"
            HStack {
                Button {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                        // revien au mois courant
                        let comps = cal.dateComponents([.year, .month], from: Date())
                        monthAnchor = cal.date(from: comps) ?? Date()
                    }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Label("Aujourd’hui", systemImage: "target")
                        .font(DS.Typo.chip)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(.ultraThinMaterial, in: Capsule())
                }
                Spacer()
            }
        }
        .padding(.horizontal)
    }


    private var weekdayHeader: some View {
        let symbols = weekdaySymbolsStartingMonday(calendar: cal)
        return HStack {
            ForEach(symbols, id: \.self) { s in
                Text(s.uppercased())
                    .font(DS.Typo.bodySmall)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 2)
    }
    
    private var legend: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "info.circle")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text("Légende")
                    .font(DS.Typo.bodySmall)
                    .foregroundStyle(.secondary)
            }

            LegendItem(color: .blue, label: "Aujourd’hui")
            LegendItem(color: DS.Palette.success, label: "Toutes les deadlines du jour terminées")
            LegendItem(color: DS.Palette.danger, label: "Au moins une deadline à faire")
            LegendItem(color: DS.Palette.stroke.opacity(0.6), label: "Aucune deadline")
        }
        .padding(.horizontal)
    }

    private struct LegendItem: View {
        let color: Color
        let label: String

        var body: some View {
            HStack(spacing: 10) {
                // Un petit échantillon qui rappelle ton contour
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(color, lineWidth: 2)
                    .frame(width: 24, height: 16)

                Text(label)
                    .font(DS.Typo.bodySmall)
                    .foregroundStyle(.secondary)
            }
        }
    }


    // MARK: - Data helpers

    private func items(for date: Date) -> [DeadlineItem] {
        store.items.filter { cal.isDate($0.dueDate, inSameDayAs: date) }
    }

    private func borderColor(for date: Date) -> Color {
        if cal.isDateInToday(date) { return .blue }

        let dayItems = items(for: date)
        guard !dayItems.isEmpty else {
            return DS.Palette.stroke.opacity(0.6) // jour sans deadline
        }
        let allDone = dayItems.allSatisfy { $0.isFullyDone }
        return allDone ? DS.Palette.success : DS.Palette.danger
    }

    private func daysGrid() -> [Date?] {
        // 1) Premier du mois
        let start = cal.date(from: cal.dateComponents([.year,.month], from: monthAnchor)) ?? monthAnchor
        // 2) Nombre de jours
        let daysCount = cal.range(of: .day, in: .month, for: start)?.count ?? 30
        // 3) Indice (1..7) si 1 = lundi
        let weekday = cal.component(.weekday, from: start) // 1..7 avec 1 = dimanche
        let mondayIndex = ((weekday + 5) % 7) + 1
        // 4) Cases vides avant le 1er
        var result: [Date?] = Array(repeating: nil, count: mondayIndex - 1)
        // 5) Tous les jours du mois
        for d in 0..<daysCount {
            if let day = cal.date(byAdding: .day, value: d, to: start) {
                result.append(day)
            }
        }
        // 6) Compléter la dernière ligne (multiple de 7)
        let remainder = result.count % 7
        if remainder != 0 {
            result.append(contentsOf: Array(repeating: nil, count: 7 - remainder))
        }
        return result
    }
}

// MARK: - Subviews
private struct DayCell: View {
    let date: Date
    let border: Color
    let isToday: Bool
    let isSelected: Bool
    let count: Int

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)

        ZStack {
            shape
                .fill(.thinMaterial)
                .overlay(
                    shape
                        .stroke(border, lineWidth: isToday ? 2.5 : 1.5)
                        .shadow(color: border.opacity(isSelected ? 0.55 : 0.0),
                                radius: isSelected ? 10 : 0)
                )

            Text("\(Calendar.current.component(.day, from: date))")
                .font(DS.Typo.title)
        }
        // ⬇️ Badge en BAS-DROITE, plus petit
        .overlay(alignment: .bottomTrailing) {
            if count > 0 {
                let text = count > 9 ? "9+" : "\(count)"
                Text(text)
                    .font(.system(size: 8, weight: .semibold)) // petit
                    .foregroundStyle(.white)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(DS.Palette.accent, in: Capsule())
                    .padding(3) // marge au bord
            }
        }
        .frame(height: 50)
        .clipShape(shape)
        .contentShape(shape)
    }
}








// MARK: - Bottom sheet du jour

private struct DayDetailSheet: View {
    @ObservedObject var store: DeadlineStore
    let date: Date
    let items: [DeadlineItem]

    var body: some View {
        NavigationStack {
            List {
                if items.isEmpty {
                    Text("Aucune deadline").foregroundStyle(.secondary)
                } else {
                    ForEach(items) { item in
                        NavigationLink(destination: DeadlineDetailView(store: store, itemID: item.id)) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(item.title)
                                        .font(DS.Typo.title)
                                        .foregroundStyle(DS.Palette.onCard)
                                    if item.isFullyDone {
                                        Image(systemName: "checkmark.seal.fill")
                                            .foregroundStyle(DS.Palette.success)
                                    }
                                }
                                HStack(spacing: 10) {
                                    Image(systemName: "clock")
                                    Text(item.dueDate.formatted(date: .omitted, time: .shortened))
                                    Spacer()
                                    PriorityTag(priority: item.priority)
                                }
                                .font(DS.Typo.bodySmall)
                                .foregroundStyle(.secondary)
                            }
                            .padding(10)
                            .background(DS.Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(DS.Palette.bg)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(date.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "fr_FR"))))
                        .font(DS.Typo.title)

                }
            }
        }
    }
}

// MARK: - Helpers

private func weekdaySymbolsStartingMonday(calendar: Calendar) -> [String] {
    var syms = calendar.shortStandaloneWeekdaySymbols // commence par dimanche
    if syms.count == 7 {
        let sunday = syms.removeFirst()
        syms.append(sunday) // décale pour commencer lundi
    }
    return syms
}

