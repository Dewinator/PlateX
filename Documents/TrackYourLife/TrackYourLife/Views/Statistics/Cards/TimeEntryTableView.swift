import SwiftUI

struct TimeEntryTableView: View {
    let project: Project
    
    @Environment(\.dataManager) var dataManager: DataManager?
    @Environment(\.colorScheme) private var colorScheme  // 🔄 ADAPTIVE Detection
    @State private var timeEntries: [TimeEntry] = []
    @State private var filteredEntries: [TimeEntry] = []
    @State private var selectedFilter: TimeFilter = .all
    @State private var sortOption: SortOption = .dateDescending
    @State private var showingEditEntry: TimeEntry?
    @State private var entryToDelete: TimeEntry?
    @State private var showingDeleteAlert = false
    @State private var showingCustomDateRange = false
    @State private var customStartDate = Date()
    @State private var customEndDate = Date()
    @State private var showingFilterMenu = false
    @State private var showingSortMenu = false
    @State private var showingAddEntry = false
    // 🎨 ADAPTIVE Colors
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    enum TimeFilter: String, CaseIterable {
        case today = "Heute"
        case week = "7 Tage"
        case month = "30 Tage"
        case all = "Alle"
        case custom = "Zeitraum wählen"
        
        var icon: String {
            switch self {
            case .today: return "calendar.day.timeline.left"
            case .week: return "calendar.weekofyear"
            case .month: return "calendar.month"
            case .all: return "calendar"
            case .custom: return "calendar.badge.clock"
            }
        }
    }
    
    enum SortOption: String, CaseIterable {
        case dateDescending = "Neueste zuerst"
        case dateAscending = "Älteste zuerst"
        case durationDescending = "Längste zuerst"
        case durationAscending = "Kürzeste zuerst"
        case categoryName = "Nach Kategorie"
        
        var icon: String {
            switch self {
            case .dateDescending: return "arrow.down"
            case .dateAscending: return "arrow.up"
            case .durationDescending: return "clock.arrow.circlepath"
            case .durationAscending: return "clock.arrow.circlepath"
            case .categoryName: return "tag"
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Filter & Sort Header - ADAPTIVE
            filterSortHeaderWithAdd
            
            // Table Content
            if filteredEntries.isEmpty {
                emptyStateViewWithAdd
            } else {
                tableContent
            }
        }
        .onAppear {
            loadTimeEntries()
        }
        .sheet(item: $showingEditEntry) { entry in
            TimeEntryEditView(timeEntry: entry, project: project) {
                loadTimeEntries()
            }
        }
        .sheet(isPresented: $showingCustomDateRange) {
            CustomDateRangeView(
                startDate: $customStartDate,
                endDate: $customEndDate,
                onApply: {
                    selectedFilter = .custom
                    applyFilter()
                }
            )
        }
        .sheet(isPresented: $showingFilterMenu) {
            FilterMenuView(
                selectedFilter: $selectedFilter,
                onSelect: { filter in
                    if filter == .custom {
                        showingCustomDateRange = true
                    } else {
                        selectedFilter = filter
                        applyFilter()
                    }
                    showingFilterMenu = false
                }
            )
            .presentationDetents([.height(400)])
            .presentationDragIndicator(.hidden)
        }
        .sheet(isPresented: $showingAddEntry) {
            AddTimeEntryView(project: project) {
                loadTimeEntries()
            }
        }
        .sheet(isPresented: $showingSortMenu) {
            SortMenuView(
                selectedOption: $sortOption,
                onSelect: { option in
                    sortOption = option
                    applySorting()
                    showingSortMenu = false
                }
            )
            .presentationDetents([.height(350)])
            .presentationDragIndicator(.hidden)
        }
        .alert("Eintrag löschen", isPresented: $showingDeleteAlert, presenting: entryToDelete) { entry in
            Button("Abbrechen", role: .cancel) { }
            Button("Löschen", role: .destructive) {
                deleteEntry(entry)
            }
        } message: { entry in
            Text("Möchten Sie diesen Zeiteintrag wirklich löschen?")
        }
    }
    
    // MARK: - ADAPTIVE Filter & Sort Header
    private var filterSortHeaderWithAdd: some View {
        VStack(spacing: 12) {
            HStack(spacing: 16) {
                // Filter Button - nur Icon
                Button {
                    showingFilterMenu = true
                } label: {
                    Image(systemName: selectedFilter.icon)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(colors.primaryText)
                        .frame(width: 44, height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(colors.cardBackground)
                                .stroke(colors.borderColor, lineWidth: 1)
                        )
                }
                
                // Sort Button - nur Icon
                Button {
                    showingSortMenu = true
                } label: {
                    Image(systemName: sortOption.icon)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(colors.primaryText)
                        .frame(width: 44, height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(colors.cardBackground)
                                .stroke(colors.borderColor, lineWidth: 1)
                        )
                }
                
                Spacer()
                
                // Add Entry Button - nur Icon, aber auffällig
                Button {
                    showingAddEntry = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 44, height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(project.color)
                                .shadow(color: project.color.opacity(0.3), radius: 4, x: 0, y: 2)
                        )
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            
            // Bestehender Table Header (unverändert)
            tableHeader
        }
    }
    
    private var currentFilterDisplayText: String {
        if selectedFilter == .custom {
            let formatter = DateFormatter()
            formatter.dateFormat = "dd.MM.yy"
            return "\(formatter.string(from: customStartDate)) - \(formatter.string(from: customEndDate))"
        }
        return selectedFilter.rawValue
    }
    
    private var currentFilterText: String {
        if selectedFilter == .custom {
            let formatter = DateFormatter()
            formatter.dateFormat = "dd.MM.yy"
            return "\(formatter.string(from: customStartDate)) - \(formatter.string(from: customEndDate))"
        }
        return selectedFilter.rawValue
    }
    
    // MARK: - ADAPTIVE Table Content
    private var tableContent: some View {
        VStack(spacing: 0) {
            // Table Header - ADAPTIVE
            
            
            // Table List
            List {
                ForEach(Array(filteredEntries.enumerated()), id: \.element.id) { index, entry in
                    TimeEntryRow(
                        entry: entry,
                        project: project,
                        isEven: index % 2 == 0,
                        onEdit: { showingEditEntry = entry },
                        onDelete: {
                            entryToDelete = entry
                            showingDeleteAlert = true
                        }
                    )
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets())
                    .onTapGesture {
                        showingEditEntry = entry
                    }
                }
            }
            .listStyle(PlainListStyle())
            .scrollContentBackground(.hidden)
            .background(Color.clear)
        }
    }
    
    // MARK: - ADAPTIVE Table Header
    private var tableHeader: some View {
        HStack {
            Text("DATUM/ZEIT")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                .tracking(1.0)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("KATEGORIE")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                .tracking(1.0)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("DAUER")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                .tracking(1.0)
                .frame(width: 80, alignment: .trailing)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(colors.cardBackground.opacity(0.8))  // 🎨 ADAPTIVE statt Color.white.opacity(0.05)
    }
    
    // MARK: - ADAPTIVE Empty State
    private var emptyStateViewWithAdd: some View {
        VStack(spacing: 20) {
            VStack(spacing: 16) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 40))
                    .foregroundColor(colors.secondaryText)
                
                Text("Keine Zeiteinträge")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(colors.primaryText)
                
                Text("Für den gewählten Zeitraum wurden keine Zeiteinträge gefunden.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(colors.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            
            // NEU: Add Entry Button in Empty State
            Button {
                showingAddEntry = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 16, weight: .bold))
                    Text("Ersten Eintrag hinzufügen")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(project.color)
                        .shadow(color: project.color.opacity(0.3), radius: 6, x: 0, y: 3)
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 60)
    }
    
    // MARK: - Data Loading & Filtering
    private func loadTimeEntries() {
        guard let dataManager = dataManager else { return }
        
        timeEntries = dataManager.fetchTimeEntries()
            .filter { $0.projectId == project.id }
            .sorted { $0.startTime > $1.startTime }
        
        applyFilter()
    }
    
    private func applyFilter() {
        let calendar = Calendar.current
        let now = Date()
        
        switch selectedFilter {
        case .today:
            let startOfDay = calendar.startOfDay(for: now)
            let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? now
            filteredEntries = timeEntries.filter {
                $0.startTime >= startOfDay && $0.startTime < endOfDay
            }
        case .week:
            let weekAgo = calendar.date(byAdding: .day, value: -7, to: now) ?? now
            filteredEntries = timeEntries.filter { $0.startTime >= weekAgo }
        case .month:
            let monthAgo = calendar.date(byAdding: .day, value: -30, to: now) ?? now
            filteredEntries = timeEntries.filter { $0.startTime >= monthAgo }
        case .all:
            filteredEntries = timeEntries
        case .custom:
            filteredEntries = timeEntries.filter {
                $0.startTime >= customStartDate && $0.startTime <= customEndDate
            }
        }
        
        applySorting()
    }
    
    private func applySorting() {
        switch sortOption {
        case .dateDescending:
            filteredEntries.sort { $0.startTime > $1.startTime }
        case .dateAscending:
            filteredEntries.sort { $0.startTime < $1.startTime }
        case .durationDescending:
            filteredEntries.sort { $0.duration > $1.duration }
        case .durationAscending:
            filteredEntries.sort { $0.duration < $1.duration }
        case .categoryName:
            filteredEntries.sort {
                getCategoryName($0.categoryId) < getCategoryName($1.categoryId)
            }
        }
    }
    
    private func getCategoryName(_ categoryId: UUID) -> String {
        project.categories.first { $0.id == categoryId }?.name ?? "Unbekannt"
    }
    
    private func deleteEntry(_ entry: TimeEntry) {
        guard let dataManager = dataManager else { return }
        
        // Delete from DataManager
        dataManager.deleteTimeEntry(entry)
        
        // Remove from timeEntries array
        timeEntries.removeAll { $0.id == entry.id }
        
        applyFilter() // Refresh filtered entries
    }
}

// MARK: - ADAPTIVE Time Entry Row
struct TimeEntryRow: View {
    let entry: TimeEntry
    let project: Project
    let isEven: Bool
    let onEdit: () -> Void
    let onDelete: () -> Void
    
    @Environment(\.colorScheme) private var colorScheme  // 🔄 ADAPTIVE Detection
    
    // 🎨 ADAPTIVE Colors
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    private var category: Category? {
        project.categories.first { $0.id == entry.categoryId }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Date/Time Column - ADAPTIVE
            VStack(alignment: .leading, spacing: 2) {
                Text(formatDate(entry.startTime))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                
                Text(formatTime(entry.startTime))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            // Category Column - ADAPTIVE
            HStack(spacing: 8) {
                Circle()
                    .fill(colorScheme == .dark ? (category?.color ?? .gray) : colors.coverColor(for: category?.color ?? .gray))  // 🎨 ADAPTIVE Kategorie-Farbe
                    .frame(width: 8, height: 8)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(category?.name ?? "Unbekannt")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                        .lineLimit(1)
                    
                    Text(entry.timerFunction.rawValue)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor((colorScheme == .dark ? (category?.color ?? .gray) : colors.coverColor(for: category?.color ?? .gray)).opacity(0.8))  // 🎨 ADAPTIVE
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            // Duration Column - ADAPTIVE
            Text(formatDuration(entry.duration))
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                .frame(width: 80, alignment: .trailing)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(isEven ? colors.cardBackground.opacity(0.3) : Color.clear)  // 🎨 ADAPTIVE statt Color.white.opacity(0.02)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button {
                onDelete()
            } label: {
                Image(systemName: "trash")
            }
            .tint(.red)
            
            Button {
                onEdit()
            } label: {
                Image(systemName: "pencil")
            }
            .tint(.blue)
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy"
        return formatter.string(from: date)
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
    
    private func formatDuration(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = Int(seconds) % 3600 / 60
        
        if hours > 0 {
            return String(format: "%dh %02dm", hours, minutes)
        } else {
            return String(format: "%dm", minutes)
        }
    }
}

// MARK: - ADAPTIVE Custom Menu Views
struct FilterMenuView: View {
    @Binding var selectedFilter: TimeEntryTableView.TimeFilter
    let onSelect: (TimeEntryTableView.TimeFilter) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme  // 🔄 ADAPTIVE Detection
    
    // 🎨 ADAPTIVE Colors
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                // 🎨 ADAPTIVE Background statt Color.black
                colors.background.ignoresSafeArea(.all)
                
                VStack(spacing: 20) {
                    // Filter Options - ADAPTIVE
                    VStack(spacing: 12) {
                        ForEach(TimeEntryTableView.TimeFilter.allCases, id: \.self) { filter in
                            filterOptionButton(filter)
                        }
                    }
                    .padding(.horizontal, 20)
                    
                    Spacer()
                }
            }
            .navigationBarHidden(true)
        }
    }
    
    private func filterOptionButton(_ filter: TimeEntryTableView.TimeFilter) -> some View {
        Button {
            onSelect(filter)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: filter.icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(selectedFilter == filter ? .blue : colors.primaryText)  // 🎨 ADAPTIVE
                    .frame(width: 24)
                
                Text(filter.rawValue)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(selectedFilter == filter ? .blue : colors.primaryText)  // 🎨 ADAPTIVE
                
                Spacer()
                
                if selectedFilter == filter {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.blue)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(selectedFilter == filter ? Color.blue.opacity(colorScheme == .dark ? 0.2 : 0.1) : colors.cardBackground)  // 🎨 ADAPTIVE
                    .stroke(selectedFilter == filter ? Color.blue.opacity(colorScheme == .dark ? 0.5 : 0.3) : colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE
            )
        }
    }
}

struct SortMenuView: View {
    @Binding var selectedOption: TimeEntryTableView.SortOption
    let onSelect: (TimeEntryTableView.SortOption) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme  // 🔄 ADAPTIVE Detection
    
    // 🎨 ADAPTIVE Colors
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                // 🎨 ADAPTIVE Background statt Color.black
                colors.background.ignoresSafeArea(.all)
                
                VStack(spacing: 20) {
                    // Sort Options - ADAPTIVE
                    VStack(spacing: 12) {
                        ForEach(TimeEntryTableView.SortOption.allCases, id: \.self) { option in
                            sortOptionButton(option)
                        }
                    }
                    .padding(.horizontal, 20)
                    
                    Spacer()
                }
            }
            .navigationBarHidden(true)
        }
    }
    
    private func sortOptionButton(_ option: TimeEntryTableView.SortOption) -> some View {
        Button {
            onSelect(option)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: option.icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(selectedOption == option ? .blue : colors.primaryText)  // 🎨 ADAPTIVE
                    .frame(width: 24)
                
                Text(option.rawValue)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(selectedOption == option ? .blue : colors.primaryText)  // 🎨 ADAPTIVE
                
                Spacer()
                
                if selectedOption == option {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.blue)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(selectedOption == option ? Color.blue.opacity(colorScheme == .dark ? 0.2 : 0.1) : colors.cardBackground)  // 🎨 ADAPTIVE
                    .stroke(selectedOption == option ? Color.blue.opacity(colorScheme == .dark ? 0.5 : 0.3) : colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE
            )
        }
    }
}

#Preview {
    TimeEntryTableView(project: Project(name: "Test Project", color: .blue, categories: []))
        .preferredColorScheme(.light)
        .background(Color(red: 0.97, green: 0.98, blue: 0.99))
}
