import SwiftUI

struct TimeEntryEditView: View {
    let timeEntry: TimeEntry
    let project: Project
    let onSave: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dataManager) var dataManager: DataManager?
    @Environment(\.colorScheme) private var colorScheme  // 🔄 ADAPTIVE Detection
    
    @State private var selectedCategoryId: UUID
    @State private var startDate: Date
    @State private var duration: TimeInterval
    @State private var selectedTimerFunction: TimerFunction
    @State private var showingValidationError = false
    @State private var validationMessage = ""
    
    // Duration input helpers
    @State private var hours: Int = 0
    @State private var minutes: Int = 0
    
    // 🎨 ADAPTIVE Colors
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    init(timeEntry: TimeEntry, project: Project, onSave: @escaping () -> Void) {
        self.timeEntry = timeEntry
        self.project = project
        self.onSave = onSave
        
        _selectedCategoryId = State(initialValue: timeEntry.categoryId)
        _startDate = State(initialValue: timeEntry.startTime)
        _duration = State(initialValue: timeEntry.duration)
        _selectedTimerFunction = State(initialValue: timeEntry.timerFunction)
        
        let totalMinutes = Int(timeEntry.duration / 60)
        _hours = State(initialValue: totalMinutes / 60)
        _minutes = State(initialValue: totalMinutes % 60)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // 🎨 ADAPTIVE Background statt Color.black
                colors.background.ignoresSafeArea(.all)
                
                VStack(spacing: 0) {
                    // Content
                    ScrollView {
                        VStack(spacing: 24) {
                            headerSection
                            formSection
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 80)
                        .padding(.bottom, 120)
                    }
                    
                    // Bottom Navigation
                    bottomNavigation
                }
            }
            .navigationBarHidden(true)
        }
        .alert("Validierungsfehler", isPresented: $showingValidationError) {
            Button("OK") { }
        } message: {
            Text(validationMessage)
        }
        .onChange(of: hours) { _, _ in updateDuration() }
        .onChange(of: minutes) { _, _ in updateDuration() }
    }
    
    // MARK: - ADAPTIVE Header Section
    private var headerSection: some View {
        VStack(spacing: 15) {
            Text("ZEITEINTRAG BEARBEITEN")
                .font(.system(size: 24, weight: .black, design: .default))
                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                .tracking(2.0)
            
            Rectangle()
                .fill(colorScheme == .dark ? project.color : colors.coverColor(for: project.color))  // 🎨 ADAPTIVE Projekt-Farbe
                .frame(width: 120, height: 2)
            
            Text(project.name.uppercased())
                .font(.system(size: 12, weight: .bold, design: .default))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                .tracking(1.0)
        }
        .padding(.top, 60)
    }
    
    // MARK: - ADAPTIVE Form Section
    private var formSection: some View {
        VStack(spacing: 20) {
            // Category Selection - ADAPTIVE
            categorySelectionSection
            
            // Date & Time - ADAPTIVE
            dateTimeSection
            
            // Duration - ADAPTIVE
            durationSection
            
            // Timer Function - ADAPTIVE
            timerFunctionSection
        }
    }
    
    // MARK: - ADAPTIVE Category Selection Section
    private var categorySelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("KATEGORIE")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                .tracking(1.0)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                ForEach(project.categories, id: \.id) { category in
                    categoryButton(category)
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.05)
                .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
        )
    }
    
    private func categoryButton(_ category: Category) -> some View {
        Button {
            selectedCategoryId = category.id
        } label: {
            HStack(spacing: 8) {
                Circle()
                    .fill(colorScheme == .dark ? category.color : colors.coverColor(for: category.color))  // 🎨 ADAPTIVE Kategorie-Farbe
                    .frame(width: 12, height: 12)
                
                Text(category.name)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(selectedCategoryId == category.id ? colors.background : colors.primaryText)  // 🎨 ADAPTIVE Selected State
                    .lineLimit(1)
                
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(selectedCategoryId == category.id ? colors.primaryText : colors.cardBackground)  // 🎨 ADAPTIVE Background
                    .stroke((colorScheme == .dark ? category.color : colors.coverColor(for: category.color)).opacity(0.5), lineWidth: 1)  // 🎨 ADAPTIVE Border
            )
        }
    }
    
    // MARK: - ADAPTIVE Date & Time Section
    private var dateTimeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("STARTZEIT")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                .tracking(1.0)
            
            DatePicker(
                "Startzeit",
                selection: $startDate,
                displayedComponents: [.date, .hourAndMinute]
            )
            .datePickerStyle(WheelDatePickerStyle())
            .colorScheme(colorScheme)  // 🎨 ADAPTIVE DatePicker Color Scheme
            .labelsHidden()
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.05)
                .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
        )
    }
    
    // MARK: - ADAPTIVE Duration Section
    private var durationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("DAUER")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                .tracking(1.0)
            
            HStack(spacing: 20) {
                // Hours - ADAPTIVE
                VStack(spacing: 8) {
                    Text("STUNDEN")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                        .tracking(1.0)
                    
                    Picker("Stunden", selection: $hours) {
                        ForEach(0..<24, id: \.self) { hour in
                            Text("\(hour)")
                                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                        }
                    }
                    .pickerStyle(WheelPickerStyle())
                    .frame(height: 120)
                }
                .frame(maxWidth: .infinity)
                
                Text(":")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                    .padding(.top, 20)
                
                // Minutes - ADAPTIVE
                VStack(spacing: 8) {
                    Text("MINUTEN")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                        .tracking(1.0)
                    
                    Picker("Minuten", selection: $minutes) {
                        ForEach(0..<60, id: \.self) { minute in
                            Text(String(format: "%02d", minute))
                                .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                        }
                    }
                    .pickerStyle(WheelPickerStyle())
                    .frame(height: 120)
                }
                .frame(maxWidth: .infinity)
            }
            
            // Duration Preview - ADAPTIVE
            HStack {
                Text("GESAMTDAUER:")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.6)
                
                Spacer()
                
                Text(formatDuration(duration))
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(.blue)  // Blau als Akzentfarbe
            }
            .padding(.top, 8)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.05)
                .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
        )
    }
    
    // MARK: - ADAPTIVE Timer Function Section
    private var timerFunctionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("TIMER-TYP")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE statt .white.opacity(0.8)
                .tracking(1.0)
            
            HStack(spacing: 12) {
                ForEach([TimerFunction.timer, TimerFunction.stopwatch, TimerFunction.timeStamp], id: \.self) { timerFunction in
                    timerFunctionButton(timerFunction)
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colors.cardBackground)  // 🎨 ADAPTIVE statt Color.white.opacity(0.05)
                .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
        )
    }
    
    private func timerFunctionButton(_ timerFunction: TimerFunction) -> some View {
        Button {
            selectedTimerFunction = timerFunction
        } label: {
            VStack(spacing: 6) {
                Image(systemName: timerFunction.editIcon)
                    .font(.system(size: 16, weight: .bold))
                
                Text(timerFunction.rawValue)
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.5)
            }
            .foregroundColor(selectedTimerFunction == timerFunction ? colors.background : colors.primaryText)  // 🎨 ADAPTIVE Selected State
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(selectedTimerFunction == timerFunction ? colors.primaryText : colors.cardBackground)  // 🎨 ADAPTIVE Background
                    .stroke(colors.borderColor, lineWidth: 1)  // 🎨 ADAPTIVE Border
            )
        }
    }
    
    // MARK: - ADAPTIVE Bottom Navigation
    private var bottomNavigation: some View {
        VStack(spacing: 0) {
            // Subtle separator
            Rectangle()
                .fill(colors.borderColor)  // 🎨 ADAPTIVE statt Color.white.opacity(0.1)
                .frame(height: 1)
            
            HStack(spacing: 12) {
                // Abbrechen Button - ADAPTIVE Rot
                Button {
                    dismiss()
                } label: {
                    Text("Abbrechen")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.red.opacity(colorScheme == .dark ? 0.2 : 0.1))  // 🎨 ADAPTIVE Rot
                                .stroke(Color.red.opacity(colorScheme == .dark ? 0.4 : 0.3), lineWidth: 1)  // 🎨 ADAPTIVE Rot
                        )
                }
                .frame(maxWidth: .infinity)
                
                // Speichern Button - ADAPTIVE Grün
                Button {
                    saveEntry()
                } label: {
                    Text("Speichern")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE statt .white
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.green.opacity(colorScheme == .dark ? 0.2 : 0.1))  // 🎨 ADAPTIVE Grün
                                .stroke(Color.green.opacity(colorScheme == .dark ? 0.4 : 0.3), lineWidth: 1)  // 🎨 ADAPTIVE Grün
                        )
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .background(colors.background)  // 🎨 ADAPTIVE statt Color.black
        }
    }
    
    // MARK: - Helper Functions
    private func updateDuration() {
        duration = TimeInterval((hours * 3600) + (minutes * 60))
    }
    
    private func validateInput() -> Bool {
        // Check if category exists
        guard project.categories.contains(where: { $0.id == selectedCategoryId }) else {
            validationMessage = "Bitte wählen Sie eine gültige Kategorie."
            return false
        }
        
        // Check duration
        guard duration > 0 else {
            validationMessage = "Die Dauer muss größer als 0 Minuten sein."
            return false
        }
        
        // Check if start date is not in the future
        guard startDate <= Date() else {
            validationMessage = "Die Startzeit darf nicht in der Zukunft liegen."
            return false
        }
        
        return true
    }
    
    private func saveEntry() {
        guard validateInput() else {
            showingValidationError = true
            return
        }
        
        guard let dataManager = dataManager else { return }
        
        // Create updated time entry
        let updatedEntry = TimeEntry(
            projectId: timeEntry.projectId,
            categoryId: selectedCategoryId,
            startTime: startDate,
            timerFunction: selectedTimerFunction
        )
        updatedEntry.id = timeEntry.id
        updatedEntry.duration = duration
        
        // Update the time entry in DataManager
        dataManager.updateTimeEntry(
            timeEntry,
            categoryId: selectedCategoryId,
            startTime: startDate,
            duration: duration,
            timerFunction: selectedTimerFunction
        )
        
        onSave()
        dismiss()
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

// MARK: - Timer Function Extensions
extension TimerFunction {
    var editIcon: String {
        switch self {
        case .timer: return "timer"
        case .stopwatch: return "stopwatch"
        case .timeStamp: return "clock"
        }
    }
}

#Preview {
    let testEntry = TimeEntry(
        projectId: UUID(),
        categoryId: UUID(),
        startTime: Date(),
        timerFunction: .timer
    )
    testEntry.duration = 3600
    
    return VStack(spacing: 30) {
        Text("Time Entry Edit - Dark Mode")
            .font(.headline)
            .foregroundColor(.white)
        
        TimeEntryEditView(
            timeEntry: testEntry,
            project: Project(name: "Test Project", color: .blue, categories: []),
            onSave: { }
        )
        .preferredColorScheme(.dark)
        .frame(height: 400)
        
        Text("Time Entry Edit - Light Mode")
            .font(.headline)
            .foregroundColor(.black)
        
        TimeEntryEditView(
            timeEntry: testEntry,
            project: Project(name: "Test Project", color: .blue, categories: []),
            onSave: { }
        )
        .preferredColorScheme(.light)
        .frame(height: 400)
    }
}
