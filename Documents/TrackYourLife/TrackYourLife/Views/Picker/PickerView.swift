import SwiftUI
import Foundation

// MARK: - Timer Manager für alle Timer-Funktionen
@Observable
class TimerManager {
    // Timer States für jede Kategorie
    private var timerStates: [UUID: TimerState] = [:]
    
    // Aktive Timer
    private var activeTimers: [UUID: Timer] = [:]
    
    // Zeit-Einträge für heute (Cache)
    private var todayEntries: [UUID: Int] = [:] // CategoryID: Minuten heute
    
    // DataManager für persistente Speicherung
    private var dataManager: DataManager?
    
    // Aktive TimeEntry für laufende Sessions
    private var activeTimeEntries: [UUID: TimeEntry] = [:] // CategoryID: TimeEntry
    
    init() {
        // Empty initializer
    }
    
    func configure(dataManager: DataManager) {
        self.dataManager = dataManager
        loadTodayMinutes()
    }
    
    private func loadTodayMinutes() {
        guard let dataManager = dataManager else { return }
        
        // Lade heute-Minuten aus der Datenbank für alle Kategorien
        todayEntries.removeAll()
        // Diese Funktion würde alle Kategorien durchgehen, aber das ist nicht effizient
        // Wir laden die Daten lazy wenn sie benötigt werden
    }
    
    func getTimerState(for categoryID: UUID) -> TimerState {
        if timerStates[categoryID] == nil {
            timerStates[categoryID] = TimerState()
        }
        return timerStates[categoryID]!
    }
    
    func getTodayMinutes(for categoryID: UUID) -> Int {
        // Erste Prüfung: Cache
        if let cached = todayEntries[categoryID] {
            return cached
        }
        
        // Zweite Prüfung: Aus Datenbank laden
        guard let dataManager = dataManager else { return 0 }
        let minutes = dataManager.getTodayMinutes(for: categoryID)
        todayEntries[categoryID] = minutes
        return minutes
    }
    
    private func addMinutes(_ minutes: Int, for categoryID: UUID) {
        todayEntries[categoryID] = (todayEntries[categoryID] ?? 0) + minutes
    }
    
    func getDefaultTimerDuration(for categoryID: UUID, category: Category) -> Int {
        // Prüfe ob bereits eine Zeit gesetzt wurde
        let state = getTimerState(for: categoryID)
        if state.totalSeconds > 0 {
            return state.totalSeconds
        }
        
        // Hole Kontingent für heute
        let today = Calendar.current.component(.weekday, from: Date())
        let weekday: Weekday
        
        switch today {
        case 2: weekday = .monday
        case 3: weekday = .tuesday
        case 4: weekday = .wednesday
        case 5: weekday = .thursday
        case 6: weekday = .friday
        case 7: weekday = .saturday
        case 1: weekday = .sunday
        default: weekday = .monday
        }
        
        // Hole Kontingent für heute
        if let quota = category.getQuota(for: weekday), quota.minutes > 0 {
            // Verwende Kontingent in Sekunden
            return quota.minutes * 60
        } else {
            // Fallback: 25 Minuten Pomodoro
            return 25 * 60
        }
    }
    
    func setTimerDuration(for categoryID: UUID, seconds: Int) {
        let state = getTimerState(for: categoryID)
        state.totalSeconds = seconds
        state.remainingSeconds = seconds
        // Reset the timer to clear any "paused" state when setting a new duration
        state.isRunning = false
        state.elapsedSeconds = 0
    }
    
    // KORRIGIERT: Nur für neue Timer
    func startTimer(for categoryID: UUID, duration: Int, onTick: @escaping (Int) -> Void, onComplete: @escaping () -> Void) {
        stopTimer(for: categoryID) // Stop existing timer
        
        let state = getTimerState(for: categoryID)
        state.isRunning = true
        state.totalSeconds = duration
        state.remainingSeconds = duration
        
        // Erstelle TimeEntry für Timer-Modus
        createTimeEntryForTimer(categoryID: categoryID, totalDuration: duration)
        
        activeTimers[categoryID] = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            state.remainingSeconds -= 1
            onTick(state.remainingSeconds)
            
            if state.remainingSeconds <= 0 {
                self.completeTimer(for: categoryID)
                state.isRunning = false
                onComplete()
            }
        }
    }
    
    // NEU: Separate Resume-Funktion
    func resumeTimer(for categoryID: UUID, onTick: @escaping (Int) -> Void, onComplete: @escaping () -> Void) {
        let state = getTimerState(for: categoryID)
        guard state.remainingSeconds > 0 else { return }
        
        state.isRunning = true
        
        // Wenn kein aktiver TimeEntry existiert, erstelle einen neuen
        // (Dies sollte normalerweise nicht passieren, da wir beim Pausieren nicht entfernen)
        if activeTimeEntries[categoryID] == nil {
            createTimeEntryForTimer(categoryID: categoryID, totalDuration: state.totalSeconds)
        }
        
        activeTimers[categoryID] = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            state.remainingSeconds -= 1
            onTick(state.remainingSeconds)
            
            if state.remainingSeconds <= 0 {
                self.completeTimer(for: categoryID)
                state.isRunning = false  
                onComplete()
            }
        }
    }
    
    // NEU: Hilfsfunktion: Prüft ob Timer pausiert ist
    func isTimerPaused(for categoryID: UUID) -> Bool {
        let state = getTimerState(for: categoryID)
        // Timer is only paused if it was started (remainingSeconds < totalSeconds) and then stopped
        return !state.isRunning && state.remainingSeconds > 0 && state.remainingSeconds < state.totalSeconds
    }
    
    func startStopwatch(for categoryID: UUID, onTick: @escaping (Int) -> Void) {
        stopTimer(for: categoryID)
        
        let state = getTimerState(for: categoryID)
        state.isRunning = true
        
        // Erstelle TimeEntry für Stopwatch-Modus
        createTimeEntryForStopwatch(categoryID: categoryID)
        
        activeTimers[categoryID] = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            state.elapsedSeconds += 1
            onTick(state.elapsedSeconds)
        }
    }
    
    func stopTimer(for categoryID: UUID) {
        activeTimers[categoryID]?.invalidate()
        activeTimers[categoryID] = nil
        
        let state = getTimerState(for: categoryID)
        if state.isRunning {
            // Schließe aktiven TimeEntry ab
            completeActiveTimeEntry(for: categoryID)
        }
        state.isRunning = false
    }
    
    func pauseTimer(for categoryID: UUID) {
        let state = getTimerState(for: categoryID)
        print("🔵 PAUSE - Vor Pause: remainingSeconds=\(state.remainingSeconds), totalSeconds=\(state.totalSeconds)")
        
        activeTimers[categoryID]?.invalidate()
        activeTimers[categoryID] = nil
        state.isRunning = false
        
        // Speichere den aktuellen Fortschritt
        if let timeEntry = activeTimeEntries[categoryID] {
            let elapsedTime = TimeInterval(state.totalSeconds - state.remainingSeconds)
            timeEntry.duration = elapsedTime
            
            // Speichere den teilweisen Fortschritt in der Datenbank
            dataManager?.updateTimeEntry(timeEntry, duration: elapsedTime)
            
            print("💾 Timer paused - Progress saved: \(elapsedTime)s")
        }
        
        print("🔵 PAUSE - Nach Pause: remainingSeconds=\(state.remainingSeconds), totalSeconds=\(state.totalSeconds)")
    }
    
    func resetTimer(for categoryID: UUID) {
        stopTimer(for: categoryID)
        let state = getTimerState(for: categoryID)
        state.remainingSeconds = state.totalSeconds
        state.elapsedSeconds = 0
        state.isRunning = false
    }
    
    func toggleTimeStamp(for categoryID: UUID) {
        let state = getTimerState(for: categoryID)
        
        if state.isRunning {
            // Clock out
            stopTimer(for: categoryID)
            state.clockOutTime = Date()
        } else {
            // Clock in
            state.clockInTime = Date()
            state.clockOutTime = nil
            // Erstelle TimeEntry für TimeStamp-Modus
            createTimeEntryForTimeStamp(categoryID: categoryID)
            startStopwatch(for: categoryID) { _ in }
        }
    }
    
    // MARK: - Persistente Speicherung Hilfsfunktionen
    
    private func createTimeEntryForTimer(categoryID: UUID, totalDuration: Int) {
        guard let dataManager = dataManager else { return }
        
        // Für Timer: Erstelle Eintrag mit erwarteter Dauer
        let timeEntry = dataManager.addTimeEntry(
            projectId: getProjectId(for: categoryID),
            categoryId: categoryID,
            startTime: Date(),
            timerFunction: .timer
        )
        
        // Speichere den aktiven TimeEntry
        activeTimeEntries[categoryID] = timeEntry
        
        print("💾 Created TimeEntry for Timer: \(categoryID) - Duration: \(totalDuration)s")
    }
    
    private func createTimeEntryForStopwatch(categoryID: UUID) {
        guard let dataManager = dataManager else { return }
        
        // Für Stopwatch: Erstelle Eintrag mit Start-Zeit
        let timeEntry = dataManager.addTimeEntry(
            projectId: getProjectId(for: categoryID),
            categoryId: categoryID,
            startTime: Date(),
            timerFunction: .stopwatch
        )
        
        // Speichere den aktiven TimeEntry
        activeTimeEntries[categoryID] = timeEntry
        
        print("💾 Created TimeEntry for Stopwatch: \(categoryID)")
    }
    
    private func createTimeEntryForTimeStamp(categoryID: UUID) {
        guard let dataManager = dataManager else { return }
        
        // Für TimeStamp: Erstelle Eintrag mit Start-Zeit
        let timeEntry = dataManager.addTimeEntry(
            projectId: getProjectId(for: categoryID),
            categoryId: categoryID,
            startTime: Date(),
            timerFunction: .timeStamp
        )
        
        // Speichere den aktiven TimeEntry
        activeTimeEntries[categoryID] = timeEntry
        
        print("💾 Created TimeEntry for TimeStamp: \(categoryID)")
    }
    
    private func completeTimer(for categoryID: UUID) {
        guard let dataManager = dataManager,
              let timeEntry = activeTimeEntries[categoryID] else { return }
        
        let state = getTimerState(for: categoryID)
        let actualDuration = TimeInterval(state.totalSeconds - state.remainingSeconds)
        
        // Update TimeEntry mit tatsächlicher Dauer
        timeEntry.duration = actualDuration
        dataManager.completeTimeEntry(timeEntry, endTime: Date())
        
        // Update Cache
        let minutesToAdd = Int(actualDuration / 60)
        addMinutes(minutesToAdd, for: categoryID)
        
        // Cleanup
        activeTimeEntries.removeValue(forKey: categoryID)
        
        print("💾 Timer completed: \(categoryID) - Actual Duration: \(actualDuration)s")
    }
    
    private func completeActiveTimeEntry(for categoryID: UUID) {
        guard let dataManager = dataManager,
              let timeEntry = activeTimeEntries[categoryID] else { return }
        
        let state = getTimerState(for: categoryID)
        
        // Berechne Dauer basierend auf Timer-Typ
        let duration: TimeInterval
        switch timeEntry.timerFunction {
        case .timer:
            // Timer: Berechne tatsächlich gelaufene Zeit
            duration = TimeInterval(state.totalSeconds - state.remainingSeconds)
        case .stopwatch, .timeStamp:
            // Stopwatch/TimeStamp: Verwende elapsed seconds
            duration = TimeInterval(state.elapsedSeconds)
        }
        
        // Update TimeEntry
        timeEntry.duration = duration
        dataManager.completeTimeEntry(timeEntry, endTime: Date())
        
        // Update Cache
        let minutesToAdd = Int(duration / 60)
        addMinutes(minutesToAdd, for: categoryID)
        
        // Cleanup
        activeTimeEntries.removeValue(forKey: categoryID)
        
        print("💾 TimeEntry completed: \(categoryID) - Duration: \(duration)s - Type: \(timeEntry.timerFunction)")
    }
    
    private func getProjectId(for categoryID: UUID) -> UUID {
        // Diese Funktion sollte die Project-ID für eine Kategorie finden
        // Da wir den DataManager haben, können wir alle Projekte durchsuchen
        guard let dataManager = dataManager else { return UUID() }
        
        let projects = dataManager.fetchProjects()
        for project in projects {
            for category in project.categories {
                if category.id == categoryID {
                    return project.id
                }
            }
        }
        
        // Fallback: Verwende eine leere UUID (sollte nicht passieren)
        print("⚠️ Could not find project for category: \(categoryID)")
        return UUID()
    }
    
    // MARK: - Spezial-Funktion für einzelne TimeStamps
    
    func createSingleTimeStamp(for categoryID: UUID) {
        guard let dataManager = dataManager else { return }
        
        // Erstelle einen sofortigen TimeEntry für den Stempel
        let timeEntry = dataManager.addTimeEntry(
            projectId: getProjectId(for: categoryID),
            categoryId: categoryID,
            startTime: Date(),
            timerFunction: .timeStamp,
            notes: "Einzelner Zeitstempel"
        )
        
        // Setze Endzeit sofort (Stempel-Dauer = 0, nur Zeitpunkt)
        dataManager.completeTimeEntry(timeEntry, endTime: Date())
        
        print("📝 Single TimeStamp created: \(categoryID) at \(Date())")
    }
}

@Observable
class TimerState {
    var isRunning = false
    var remainingSeconds = 0
    var totalSeconds = 0
    var elapsedSeconds = 0
    
    // Für TimeStamp
    var clockInTime: Date?
    var clockOutTime: Date?
}

// Simplified Drag State
struct DragState {
    var isActive = false
    var draggedProjectIndex: Int? = nil
    var draggedCategoryIndex: Int? = nil
    var currentOffset: CGSize = .zero
    var dropTargetProjectIndex: Int? = nil
    var dropTargetCategoryIndex: Int? = nil
    
    mutating func reset() {
        isActive = false
        draggedProjectIndex = nil
        draggedCategoryIndex = nil
        currentOffset = .zero
        dropTargetProjectIndex = nil
        dropTargetCategoryIndex = nil
    }
}

struct TwoDimensionalPickerView: View {
    @Environment(\.dataManager) private var dataManager: DataManager?
    @Environment(\.colorScheme) private var colorScheme  // 🔄 AUTO DETECTION
    // ÄNDERUNG: flippedCoverID wird von außen über Binding verwaltet
    @Binding var flippedCoverID: String?
    
    // State Management - KOMPLETT GEÄNDERT
    @State private var selectedProjectID: UUID?
    @State private var projectCategorySelections: [UUID: UUID] = [:]  // ProjectID: CategoryID
    @State private var refreshTrigger = false
    
    // NEU: Timer Manager
    @State private var timerManager = TimerManager()
    
    // NEU: Flag für initialen Setup-Status
    @State private var isInitialSetupComplete = false
    
    // Simplified Drag State
    @State private var dragState = DragState()
    
    // NEU: Flip Animation State - isFlipped bleibt lokal
    @State private var isFlipped = false
    
    // Initializer für Binding
    init(flippedCoverID: Binding<String?> = .constant(nil)) {
        self._flippedCoverID = flippedCoverID
    }
    
    // Adaptive Colors
       private var colors: AdaptiveColors {
           AdaptiveColors(colorScheme)
       }
    
    // COMPUTED PROPERTIES - KOMPLETT NEU
    var sortedProjects: [Project] {
        return dataManager?.fetchProjects() ?? []
    }
    
    var selectedProject: Project? {
        guard let selectedProjectID = selectedProjectID else {
            return nil
        }
        return sortedProjects.first { $0.id == selectedProjectID }
    }
    
    var selectedProjectIndex: Int {
        guard let selectedProject = selectedProject else { return 0 }
        return sortedProjects.firstIndex { $0.id == selectedProject.id } ?? 0
    }
    
    var selectedCategory: Category? {
        guard let selectedProject = selectedProject else { return nil }
        let sortedCategories = dataManager?.fetchCategories(for: selectedProject) ?? []
        
        if let selectedCategoryID = projectCategorySelections[selectedProject.id] {
            return sortedCategories.first { $0.id == selectedCategoryID }
        }
        return nil
    }
    
    var selectedCategoryIndex: Int {
        guard let selectedProject = selectedProject,
              let selectedCategory = selectedCategory else { return 0 }
        let sortedCategories = dataManager?.fetchCategories(for: selectedProject) ?? []
        return sortedCategories.firstIndex { $0.id == selectedCategory.id } ?? 0
    }
    
    // BODY - Navigation Gesture komplett neu
    var body: some View {
        GeometryReader { geometry in
            let centerX = geometry.size.width / 2
            let centerY = geometry.size.height / 2
            
            ZStack {
                backgroundGradient
                if let selectedCategory = selectedCategory {
                    minimalGlowEffect(centerX: centerX, centerY: centerY, color: selectedCategory.color)
                }
                
                // Cover nur anzeigen wenn Setup komplett ist
                if isInitialSetupComplete {
                    coversGrid(centerX: centerX, centerY: centerY)
                }
                
                // Drop Indicator Lines
                if dragState.isActive {
                    dropIndicatorLines(centerX: centerX, centerY: centerY, itemSize: 100, spacingX: 110, spacingY: 110)
                }
                
                // Kein Overlay mehr - Schließen über Menü-Button
            }
            .background(
                   // ADAPTIVE Haupthintergrund
                   colorScheme == .dark ?
                       Color.black.ignoresSafeArea(.all) :
                       Color(red: 0.97, green: 0.98, blue: 0.99).ignoresSafeArea(.all)
               )            .gesture(scrollGesture)
            .onAppear {
                // Setup OHNE Animation beim ersten Laden
                setupInitialSelection()
                
                // Konfiguriere TimerManager mit DataManager
                if let dataManager = dataManager {
                    timerManager.configure(dataManager: dataManager)
                }
                
                // Kurze Verzögerung, dann Cover anzeigen
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    isInitialSetupComplete = true
                }
                
                refreshTrigger.toggle()
            }
            .onChange(of: refreshTrigger) { _, _ in
                // Trigger für UI-Updates nach DataManager-Änderungen
            }
            .onChange(of: flippedCoverID) { _, newValue in
                // Nur reagieren wenn von außen (ContentView) zurückgesetzt wird
                if newValue == nil && isFlipped {
                    withAnimation(.easeInOut(duration: 1.2)) {
                        isFlipped = false
                    }
                }
            }
        }
    }
    
    // SCROLL GESTURE - komplett neu mit UUID-Navigation
    private var scrollGesture: some Gesture {
        DragGesture()
            .onEnded { value in
                guard !dragState.isActive && flippedCoverID == nil else { return }
                guard isInitialSetupComplete else { return } // Nur wenn Setup komplett
                
                let threshold: CGFloat = 40
                let projects = sortedProjects
                
                if abs(value.translation.height) > abs(value.translation.width) {
                    // Vertikale Bewegung - Projekt wechseln
                    let currentIndex = selectedProjectIndex
                    
                    if value.translation.height > threshold && currentIndex > 0 {
                        withAnimation(.spring(response: 0.8, dampingFraction: 0.7)) {
                            selectedProjectID = projects[currentIndex - 1].id
                        }
                    } else if value.translation.height < -threshold && currentIndex < projects.count - 1 {
                        withAnimation(.spring(response: 0.8, dampingFraction: 0.7)) {
                            selectedProjectID = projects[currentIndex + 1].id
                        }
                    }
                } else {
                    // Horizontale Bewegung - Kategorie wechseln
                    guard let selectedProject = selectedProject else { return }
                    let categories = dataManager?.fetchCategories(for: selectedProject) ?? []
                    let currentIndex = selectedCategoryIndex
                    
                    if value.translation.width > threshold && currentIndex > 0 {
                        withAnimation(.spring(response: 0.8, dampingFraction: 0.7)) {
                            projectCategorySelections[selectedProject.id] = categories[currentIndex - 1].id
                        }
                    } else if value.translation.width < -threshold && currentIndex < categories.count - 1 {
                        withAnimation(.spring(response: 0.8, dampingFraction: 0.7)) {
                            projectCategorySelections[selectedProject.id] = categories[currentIndex + 1].id
                        }
                    }
                }
            }
    }
    
    // SETUP FUNCTION - zentrierte Startposition KOMPLETT ohne Animation
    private func setupInitialSelection() {
        let projects = sortedProjects
        if !projects.isEmpty && selectedProjectID == nil {
            // Wähle mittleres Projekt als Default - SOFORT ohne Animation
            let middleProjectIndex = projects.count / 2
            selectedProjectID = projects[middleProjectIndex].id
            
            // Setup initial category selections - wähle mittlere Kategorien SOFORT
            for project in projects {
                let categories = dataManager?.fetchCategories(for: project) ?? []
                if !categories.isEmpty && projectCategorySelections[project.id] == nil {
                    let middleCategoryIndex = categories.count / 2
                    projectCategorySelections[project.id] = categories[middleCategoryIndex].id
                }
            }
        }
    }
    
    // DRAG OPERATIONS - auf DataManager umstellen
    private func moveProjectToIndex(from: Int, to: Int) {
        dataManager?.moveProject(from: from, to: to)
        refreshTrigger.toggle()
    }
    
    private func moveCategoryToIndex(in project: Project, from: Int, to: Int) {
        dataManager?.moveCategory(in: project, from: from, to: to)
        refreshTrigger.toggle()
    }
    
    // MARK: - Drag Zone Check
    private func isWithinDragZone(projectDisplayIndex: Int, categoryDisplayIndex: Int) -> Bool {
        let currentProjectIndex = selectedProjectIndex
        let currentCategoryIndex = selectedCategoryIndex
        
        // Projekt-Distanz: nur direkter Nachbar (±1) oder selbst (0)
        let projectDistance = abs(projectDisplayIndex - currentProjectIndex)
        
        // Kategorie-Distanz: nur direkter Nachbar (±1) oder selbst (0)  
        let categoryDistance = abs(categoryDisplayIndex - currentCategoryIndex)
        
        // Erlaube nur Cover die maximal 1 Position entfernt sind
        // Das sind: Zentrum + 4 direkte Nachbarn (oben, unten, links, rechts)
        return projectDistance <= 1 && categoryDistance <= 1
    }
    
    // HANDLE TAP - UUID-basiert mit Zentrierung und Flip-Logik
    private func handleTap(project: Project, category: Category, projectDisplayIndex: Int, categoryDisplayIndex: Int) {
        guard !dragState.isActive else { return }
        guard isInitialSetupComplete else { return } // Nur wenn Setup komplett
        
        let coverID = "\(project.id.uuidString)-\(category.id.uuidString)"
        
        // Wenn ein anderes Cover geflippt ist, erst zurückflipben
        if flippedCoverID != nil {
            flipBack()
            return
        }
        
        let projects = sortedProjects
        guard projectDisplayIndex < projects.count else { return }
        
        let categories = dataManager?.fetchCategories(for: project) ?? []
        guard categoryDisplayIndex < categories.count else { return }
        
        // Prüfen ob das Cover bereits zentriert ist
        let isProjectCentered = projectDisplayIndex == selectedProjectIndex
        let isCategoryCentered = categoryDisplayIndex == selectedCategoryIndex && project.id == selectedProjectID
        let isCentered = isProjectCentered && isCategoryCentered
        
        if isCentered {
            // Cover ist bereits zentriert - flippen
            flipCover(coverID: coverID)
        } else {
            // Cover ist nicht zentriert - zuerst zentrieren
            withAnimation(.spring(response: 0.8, dampingFraction: 0.7)) {
                selectedProjectID = project.id
                projectCategorySelections[project.id] = categories[categoryDisplayIndex].id
            }
        }
    }
    
    // NEU: Flip Functions - komplett vereinfacht und konsistent
    private func flipCover(coverID: String) {
        flippedCoverID = coverID
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8, blendDuration: 0)) {
            isFlipped = true
        }
    }
    
    private func flipBack() {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8, blendDuration: 0)) {
            isFlipped = false
        }
        // Warte bis Animation fertig ist
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            flippedCoverID = nil
        }
    }
    
    // MARK: - Background Components
    private var backgroundGradient: some View {
        (colorScheme == .dark ?
            Color.black :
            Color(red: 0.97, green: 0.98, blue: 0.99))
        .ignoresSafeArea(.all)
    }
    // MARK: - Drop Indicator Lines
    private func dropIndicatorLines(centerX: CGFloat, centerY: CGFloat, itemSize: CGFloat, spacingX: CGFloat, spacingY: CGFloat) -> some View {
        ZStack {
            // Project Drop Indicator (Horizontal Line für vertikale Bewegung)
            if let dropTargetProjectIndex = dragState.dropTargetProjectIndex {
                projectDropIndicator(
                    dropTargetProjectIndex: dropTargetProjectIndex,
                    centerX: centerX,
                    centerY: centerY,
                    itemSize: itemSize,
                    spacingY: spacingY
                )
            }
            
            // Category Drop Indicator (Vertikale Line für horizontale Bewegung)
            if let dropTargetCategoryIndex = dragState.dropTargetCategoryIndex,
               let draggedProjectIndex = dragState.draggedProjectIndex {
                categoryDropIndicator(
                    dropTargetCategoryIndex: dropTargetCategoryIndex,
                    draggedProjectIndex: draggedProjectIndex,
                    centerX: centerX,
                    centerY: centerY,
                    itemSize: itemSize,
                    spacingX: spacingX,
                    spacingY: spacingY
                )
            }
        }
    }


    // MARK: - ELEGANTE Category Drop Indicator Helper
    private func categoryDropIndicator(
        dropTargetCategoryIndex: Int,
        draggedProjectIndex: Int,
        centerX: CGFloat,
        centerY: CGFloat,
        itemSize: CGFloat,
        spacingX: CGFloat,
        spacingY: CGFloat
    ) -> some View {
        let draggedCategoryIndex = dragState.draggedCategoryIndex ?? selectedCategoryIndex
        let projectYPosition = centerY + CGFloat(Double(draggedProjectIndex - selectedProjectIndex) * spacingY)
        
        let indicatorX: CGFloat
        if dropTargetCategoryIndex > draggedCategoryIndex {
            // Moving right - Indikator NACH dem Ziel-Cover (rechts)
            let targetX = centerX + CGFloat(Double(dropTargetCategoryIndex - selectedCategoryIndex) * spacingX)
            let afterTargetX = centerX + CGFloat(Double(dropTargetCategoryIndex + 1 - selectedCategoryIndex) * spacingX)
            indicatorX = (targetX + afterTargetX) / 2
        } else {
            // Moving left - Indikator VOR dem Ziel-Cover (links)
            let beforeTargetX = centerX + CGFloat(Double(dropTargetCategoryIndex - 1 - selectedCategoryIndex) * spacingX)
            let targetX = centerX + CGFloat(Double(dropTargetCategoryIndex - selectedCategoryIndex) * spacingX)
            indicatorX = (beforeTargetX + targetX) / 2
        }
        
        return Rectangle()
            .fill(Color.white.opacity(0.8))
            .frame(width: 1, height: UIScreen.main.bounds.height * 0.8)
        .position(x: indicatorX, y: projectYPosition)
        .animation(.easeInOut(duration: 0.3), value: dropTargetCategoryIndex)
        .opacity(0.85)
    }

    // MARK: - Project Drop Indicator (Horizontal Line)
    private func projectDropIndicator(
        dropTargetProjectIndex: Int,
        centerX: CGFloat,
        centerY: CGFloat,
        itemSize: CGFloat,
        spacingY: CGFloat
    ) -> some View {
        let draggedProjectIndex = dragState.draggedProjectIndex ?? selectedProjectIndex
        
        let indicatorY: CGFloat
        if dropTargetProjectIndex > draggedProjectIndex {
            let targetY = centerY + CGFloat(Double(dropTargetProjectIndex - selectedProjectIndex) * spacingY)
            let afterTargetY = centerY + CGFloat(Double(dropTargetProjectIndex + 1 - selectedProjectIndex) * spacingY)
            indicatorY = (targetY + afterTargetY) / 2
        } else {
            let beforeTargetY = centerY + CGFloat(Double(dropTargetProjectIndex - 1 - selectedProjectIndex) * spacingY)
            let targetY = centerY + CGFloat(Double(dropTargetProjectIndex - selectedProjectIndex) * spacingY)
            indicatorY = (beforeTargetY + targetY) / 2
        }
        
        return Rectangle()
            .fill(Color.white.opacity(0.8))
            .frame(width: UIScreen.main.bounds.width * 0.8, height: 1)
            .position(x: centerX, y: indicatorY)
            .animation(.easeInOut(duration: 0.3), value: dropTargetProjectIndex)
    }
    
    // MARK: - OPTIONAL: Noch elegantere Alternative mit pulsierendem Effekt
    private func pulsingProjectDropIndicator(
        dropTargetProjectIndex: Int,
        centerX: CGFloat,
        centerY: CGFloat,
        itemSize: CGFloat,
        spacingY: CGFloat
    ) -> some View {
        let draggedProjectIndex = dragState.draggedProjectIndex ?? selectedProjectIndex
        
        let indicatorY: CGFloat
        if dropTargetProjectIndex > draggedProjectIndex {
            let targetY = centerY + CGFloat(Double(dropTargetProjectIndex - selectedProjectIndex) * spacingY)
            let afterTargetY = centerY + CGFloat(Double(dropTargetProjectIndex + 1 - selectedProjectIndex) * spacingY)
            indicatorY = (targetY + afterTargetY) / 2
        } else {
            let beforeTargetY = centerY + CGFloat(Double(dropTargetProjectIndex - 1 - selectedProjectIndex) * spacingY)
            let targetY = centerY + CGFloat(Double(dropTargetProjectIndex - selectedProjectIndex) * spacingY)
            indicatorY = (beforeTargetY + targetY) / 2
        }
        
        return ZStack {
            // Pulsierender Glow
            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .stroke(
                        Color.white.opacity(0.4 - Double(index) * 0.1),
                        lineWidth: 1
                    )
                    .frame(width: 200 + CGFloat(index * 20), height: 4 + CGFloat(index * 2))
                    .scaleEffect(1.0 + Double(index) * 0.1)
                    .animation(
                        .easeInOut(duration: 1.5)
                        .repeatForever(autoreverses: true)
                        .delay(Double(index) * 0.2),
                        value: dropTargetProjectIndex
                    )
            }
            
            // Kern-Linie
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.clear,
                            Color.white.opacity(0.8),
                            Color.white,
                            Color.white.opacity(0.8),
                            Color.clear
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 180, height: 2)
        }
        .position(x: centerX, y: indicatorY)
        .opacity(0.9)
    }
    // MARK: - MINIMAL GLOW EFFECT - Subtle
    private func minimalGlowEffect(centerX: CGFloat, centerY: CGFloat, color: Color) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: colorScheme == .dark ? [
                        // Dark Mode: Wie bisher
                        color.opacity(0.08),
                        color.opacity(0.04),
                        color.opacity(0.02),
                        Color.clear
                    ] : [
                        // Light Mode: Sanfterer Glow
                        color.opacity(0.03),
                        color.opacity(0.015),
                        color.opacity(0.008),
                        Color.clear
                    ],
                    center: .center,
                    startRadius: 60,
                    endRadius: 200
                )
            )
            .frame(width: 400, height: 400)
            .position(x: centerX, y: centerY)
            .blur(radius: colorScheme == .dark ? 10 : 15)
            .animation(.easeInOut(duration: 1.0), value: color)
    }
    
    // MARK: - Grid and Cover Logic
    private func coversGrid(centerX: CGFloat, centerY: CGFloat) -> some View {
        let itemSize: CGFloat = 100
        let spacingY: CGFloat = 110
        let spacingX: CGFloat = 110
        
        return ZStack {
            ForEach(Array(sortedProjects.enumerated()), id: \.element.id) { displayIndex, project in
                projectCovers(
                    project: project,
                    displayIndex: displayIndex,
                    centerX: centerX,
                    centerY: centerY,
                    itemSize: itemSize,
                    spacingY: spacingY,
                    spacingX: spacingX
                )
            }
        }
    }
    
    @ViewBuilder
    private func projectCovers(
        project: Project,
        displayIndex: Int,
        centerX: CGFloat,
        centerY: CGFloat,
        itemSize: CGFloat,
        spacingY: CGFloat,
        spacingX: CGFloat
    ) -> some View {
        let offsetY = Double(displayIndex - selectedProjectIndex)
        let yPosition = centerY + CGFloat(offsetY * spacingY)
        let isProjectSelected = displayIndex == selectedProjectIndex
        let sortedCategories = dataManager?.fetchCategories(for: project) ?? []
        
        ForEach(Array(sortedCategories.enumerated()), id: \.element.id) { categoryDisplayIndex, category in
            categoryCover(
                project: project,
                category: category,
                displayIndex: displayIndex,
                categoryDisplayIndex: categoryDisplayIndex,
                sortedCategories: sortedCategories,
                centerX: centerX,
                centerY: centerY,
                itemSize: itemSize,
                spacingX: spacingX,
                offsetY: offsetY,
                yPosition: yPosition,
                isProjectSelected: isProjectSelected
            )
        }
    }
    
    @ViewBuilder
    private func categoryCover(
        project: Project,
        category: Category,
        displayIndex: Int,
        categoryDisplayIndex: Int,
        sortedCategories: [Category],
        centerX: CGFloat,
        centerY: CGFloat,
        itemSize: CGFloat,
        spacingX: CGFloat,
        offsetY: Double,
        yPosition: CGFloat,
        isProjectSelected: Bool
    ) -> some View {
        let currentProjectCategorySelection = projectCategorySelections[project.id]
        let currentCategoryIndex = sortedCategories.firstIndex { $0.id == currentProjectCategorySelection } ?? 0
        let offsetX = Double(categoryDisplayIndex - currentCategoryIndex)
        let xPosition = centerX + CGFloat(offsetX * spacingX)
        let isCategorySelected = categoryDisplayIndex == currentCategoryIndex
        let isFullySelected = isProjectSelected && isCategorySelected
        let showCover = (offsetX == 0) || (offsetY == 0)
        
        if showCover {
            coverWithDropTargetLogic(
                project: project,
                category: category,
                xPosition: xPosition,
                yPosition: yPosition,
                itemSize: itemSize,
                isFullySelected: isFullySelected,
                offsetX: offsetX,
                offsetY: offsetY,
                displayIndex: displayIndex,
                categoryDisplayIndex: categoryDisplayIndex
            )
        }
    }
    
    private func coverWithDropTargetLogic(
        project: Project,
        category: Category,
        xPosition: CGFloat,
        yPosition: CGFloat,
        itemSize: CGFloat,
        isFullySelected: Bool,
        offsetX: Double,
        offsetY: Double,
        displayIndex: Int,
        categoryDisplayIndex: Int
    ) -> some View {
        
        let isProjectDropTarget = (dragState.dropTargetProjectIndex == displayIndex && 
                                  dragState.draggedProjectIndex != displayIndex &&
                                  dragState.isActive)
        let isCategoryDropTarget = (dragState.dropTargetCategoryIndex == categoryDisplayIndex &&
                                  dragState.draggedProjectIndex == displayIndex &&
                                  dragState.draggedCategoryIndex != categoryDisplayIndex &&
                                  dragState.isActive)
        
        // Weniger aggressive Verschiebung für bessere Visualisierung
        let adjustedX = isCategoryDropTarget ? xPosition + 20 : xPosition
        let adjustedY = isProjectDropTarget ? yPosition + 20 : yPosition
        
        return projectCategoryCover(
            project: project,
            category: category,
            x: adjustedX,
            y: adjustedY,
            size: itemSize,
            isSelected: isFullySelected,
            offsetX: offsetX,
            offsetY: offsetY,
            projectDisplayIndex: displayIndex,
            categoryDisplayIndex: categoryDisplayIndex,
            isProjectDropTarget: isProjectDropTarget,
            isCategoryDropTarget: isCategoryDropTarget
        )
    }
    
    // MARK: - Cover View - ERWEITERT mit Flip-Animation UND Animation-Schutz
    private func projectCategoryCover(
        project: Project,
        category: Category,
        x: CGFloat,
        y: CGFloat,
        size: CGFloat,
        isSelected: Bool,
        offsetX: Double,
        offsetY: Double,
        projectDisplayIndex: Int,
        categoryDisplayIndex: Int,
        isProjectDropTarget: Bool = false,
        isCategoryDropTarget: Bool = false
    ) -> some View {
        
        let coverID = "\(project.id.uuidString)-\(category.id.uuidString)"
        let isFlippedCover = flippedCoverID == coverID
        
        let distance = sqrt(offsetX * offsetX + offsetY * offsetY)
        let baseScale = isSelected ? 1.6 : max(0.6, 1.0 - distance * 0.1)
        let finalScale = isFlippedCover ? 3.0 : baseScale // 3x Vergrößerung beim Flip
        let opacity = isSelected ? 1.0 : max(0.3, 1.0 - distance * 0.15)
        let rotationY = offsetX * 15.0
        let rotationX = offsetY * 15.0
        
        let isDraggedItem = (dragState.draggedProjectIndex == projectDisplayIndex && dragState.draggedCategoryIndex == categoryDisplayIndex)
        let isAnyDropTarget = isProjectDropTarget || isCategoryDropTarget
        let dropTargetColor = isProjectDropTarget ? Color.blue : Color.green
        
        // Echter Single-Card-Flip - beide Seiten als EIN Objekt
        let isThisFlippedCover = (flippedCoverID == coverID)
        let rotationAngle: Double = isThisFlippedCover && isFlipped ? 180.0 : 0.0
        
        return ZStack {
            // Das gesamte Cover als eine Einheit
            ZStack {
                // Vorderseite MIT Gestures
                coverContent(project: project, category: category, size: size, isSelected: isSelected)
                    .onTapGesture {
                        // Reset drag state if active (safety measure)
                        if dragState.isActive {
                            print("🔄 Resetting drag state on tap")
                            resetDragState()
                            return
                        }
                        
                        handleTap(
                            project: project,
                            category: category,
                            projectDisplayIndex: projectDisplayIndex,
                            categoryDisplayIndex: categoryDisplayIndex
                        )
                    }
                    .onLongPressGesture(minimumDuration: 0.4) {
                        guard flippedCoverID == nil else { return }
                        guard isInitialSetupComplete else { return }
                        guard !dragState.isActive else { return } // Verhindere mehrfache Long Press
                        
                        // Nur die innersten 5 Cover können sortiert werden
                        guard isWithinDragZone(projectDisplayIndex: projectDisplayIndex, categoryDisplayIndex: categoryDisplayIndex) else {
                            print("🚫 Cover außerhalb der Drag-Zone - kein Sortieren möglich")
                            return
                        }
                        
                        print("🔄 Long press started for project \(projectDisplayIndex), category \(categoryDisplayIndex)")
                        
                        dragState.isActive = true
                        dragState.draggedProjectIndex = projectDisplayIndex
                        dragState.draggedCategoryIndex = categoryDisplayIndex
                        
                        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
                        impactFeedback.impactOccurred()
                        
                        // Safety timeout - reset drag state after 10 seconds if no drag happens
                        DispatchQueue.main.asyncAfter(deadline: .now() + 10.0) {
                            if dragState.isActive && dragState.currentOffset == .zero {
                                print("🚨 Drag timeout - resetting state")
                                resetDragState()
                            }
                        }
                    }
                    .simultaneousGesture(
                        flippedCoverID == nil && isInitialSetupComplete ? 
                        dragGesture(projectDisplayIndex: projectDisplayIndex) : nil
                    )
                
                // Rückseite OHNE Gestures (nur wenn dieses Cover geflippt ist)
                if isThisFlippedCover {
                    backContent(project: project, category: category, size: size)
                        .rotation3DEffect(
                            .degrees(180), // Rückseite ist dauerhaft um 180° gedreht
                            axis: (x: 0, y: 1, z: 0),
                            anchor: .center,
                            perspective: 0.1
                        )
                        // KEINE GESTURES hier!
                }
            }
            // Das gesamte Cover wird als Einheit gedreht
            .rotation3DEffect(
                .degrees(rotationAngle),
                axis: (x: 0, y: 1, z: 0),
                anchor: .center,
                anchorZ: 0,
                perspective: 1.0
            )
            .scaleEffect(
                // Geflippte Cover 30% kleiner, zentrierte Cover minimal größer
                (isThisFlippedCover && isFlipped) ? 1.0 :
                (isDraggedItem ? 1.2 :
                 (isAnyDropTarget ? 0.9 :
                  (isSelected ? 1.1 : max(0.6, 1.0 - distance * 0.1))))
            )
        }
        // KEINE GESTURES mehr auf dem äußeren ZStack!
        .scaleEffect(isDraggedItem ? 1.2 : (isAnyDropTarget ? 0.9 : finalScale))
        .opacity(isDraggedItem ? 0.8 : (isAnyDropTarget ? 0.6 : opacity))
        .rotation3DEffect(.degrees(isFlippedCover ? 0 : rotationX), axis: (x: 1, y: 0, z: 0), anchor: .center, perspective: 0.7)
        .rotation3DEffect(.degrees(isFlippedCover ? 0 : rotationY), axis: (x: 0, y: 1, z: 0), anchor: .center, perspective: 0.7)
        .position(
            x: isDraggedItem ? x + dragState.currentOffset.width : (isFlippedCover ? UIScreen.main.bounds.width / 2 : x),
            y: isDraggedItem ? y + dragState.currentOffset.height : (isFlippedCover ? UIScreen.main.bounds.height / 2 : y)
        )
        .zIndex(isDraggedItem ? 1000 : (isFlippedCover ? 999 : (isSelected ? 400 : Double(300 - distance * 10))))
        .shadow(
            color: {
                if colorScheme == .light {
                    // LIGHT MODE: Nur subtile schwarze Schatten, KEIN Glow
                    if isDraggedItem || isAnyDropTarget {
                        return Color.black.opacity(0.15)  // Leicht stärkere Schatten beim Dragging
                    } else if isFlippedCover {
                        return Color.black.opacity(0.0)  // Sanfte Schatten für geflippte Cover
                    } else {
                        return Color.clear  // Keine Schatten für normale Cover
                    }
                } else {
                    // DARK MODE: Behalte original Glow-Effekte
                    if isDraggedItem {
                        return category.color.opacity(0.8)
                    } else if isAnyDropTarget {
                        return dropTargetColor.opacity(0.7)
                    } else if isFlippedCover {
                        return category.color.opacity(0.9)
                    } else {
                        return Color.clear
                    }
                }
            }(),
            radius: {
                if colorScheme == .light {
                    // LIGHT MODE: Kleinere, sanftere Schatten
                    if isDraggedItem {
                        return CGFloat(8)
                    } else if isAnyDropTarget {
                        return CGFloat(6)
                    } else if isFlippedCover {
                        return CGFloat(10)
                    } else {
                        return CGFloat(0)
                    }
                } else {
                    // DARK MODE: Original Glow-Radien
                    if isDraggedItem {
                        return CGFloat(25)
                    } else if isAnyDropTarget {
                        return CGFloat(15)
                    } else if isFlippedCover {
                        return CGFloat(30)
                    } else {
                        return CGFloat(0)
                    }
                }
            }(),
            x: 0,
            y: {
                if colorScheme == .light {
                    // LIGHT MODE: Schatten nach unten (realistisch)
                    if isDraggedItem || isAnyDropTarget || isFlippedCover {
                        return CGFloat(4)
                    } else {
                        return CGFloat(0)
                    }
                } else {
                    // DARK MODE: Kein Y-Offset (Glow in alle Richtungen)
                    return CGFloat(0)
                }
            }()
        )
        // ANIMATIONS - Verbesserte Animation States
        .animation(
            isInitialSetupComplete ? 
            .spring(response: 0.3, dampingFraction: 0.8) : .none, 
            value: isAnyDropTarget
        )
        .animation(
            isInitialSetupComplete ? 
            .spring(response: 0.6, dampingFraction: 0.7) : .none, 
            value: isFlippedCover
        )
        .animation(
            isInitialSetupComplete && !dragState.isActive ? 
            .spring(response: 0.4, dampingFraction: 0.6) : .none, 
            value: x
        )
        .animation(
            isInitialSetupComplete && !dragState.isActive ? 
            .spring(response: 0.4, dampingFraction: 0.6) : .none, 
            value: y
        )
    }
    
    // MARK: - MINIMAL DESIGN COVER CONTENT
    private func coverContent(project: Project, category: Category, size: CGFloat, isSelected: Bool) -> some View {
        ZStack {
            minimalCoverBackground(project: project, category: category, size: size, isSelected: isSelected)
            minimalCoverText(project: project, category: category, size: size, isSelected: isSelected)
        }
    }
    
    private func minimalCoverBackground(project: Project, category: Category, size: CGFloat, isSelected: Bool) -> some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(
                colorScheme == .dark ?
                    AnyShapeStyle(LinearGradient(
                        colors: [
                            Color.black.opacity(0.95),
                            Color.black.opacity(0.98),
                            Color.black
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )) :
                    AnyShapeStyle(category.color.toPastelColor())
            )
            .stroke(
                colorScheme == .dark ? category.color : Color.white,
                lineWidth: isSelected ? 3 : 2
            )
            .frame(width: size, height: size)
            .shadow(
                color: colorScheme == .dark ?
                    (isSelected ? category.color.opacity(0.4) : Color.black.opacity(0.3)) :
                    Color.black.opacity(0.08),
                radius: isSelected ? (colorScheme == .dark ? 15 : 12) : 6,
                x: 0,
                y: isSelected ? (colorScheme == .dark ? 8 : 6) : 3
            )
    }
    
    // MARK: - ADAPTIVE Cover Text (ERSETZT bestehende Funktion)
        private func minimalCoverText(project: Project, category: Category, size: CGFloat, isSelected: Bool) -> some View {
            VStack(spacing: size * 0.08) {
                // Timer Function Icon - SF Symbol
                Image(systemName: timerFunctionIcon(for: category.timerFunction))
                    .font(.system(size: size * 0.25, weight: .medium))
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                
                // Category Name
                Text(category.name.uppercased())
                    .font(.system(size: size * 0.10, weight: .bold, design: .default))
                    .foregroundColor(colors.primaryText)  // 🎨 ADAPTIVE
                    .tracking(size * 0.02)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                
                // Project Name
                Text(project.name.uppercased())
                    .font(.system(size: size * 0.08, weight: .medium, design: .default))
                    .foregroundColor(colors.secondaryText)  // 🎨 ADAPTIVE
                    .tracking(size * 0.015)
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
            }
            .frame(width: size * 0.8, height: size * 0.8)
            .animation(
                isInitialSetupComplete ?
                .spring(response: 0.4, dampingFraction: 0.8) : .none,
                value: isSelected
            )
        }
        
        // MARK: - Timer Function Icon (SF SYMBOLS statt Emojis)
        private func timerFunctionIcon(for timerFunction: TimerFunction) -> String {
            switch timerFunction {
            case .timer:
                return "timer"           // SF Symbol
            case .stopwatch:
                return "stopwatch.fill"  // SF Symbol
            case .timeStamp:
                return "clock.badge"     // SF Symbol
            }
        }
    
    // MARK: - NEU: FUNKTIONALE BACK CONTENT basierend auf TimerFunction
    private func backContent(project: Project, category: Category, size: CGFloat) -> some View {
        ZStack {
            // ADAPTIVE Background für Rückseite
            if colorScheme == .dark {
                // DARK MODE: Original dunkler Hintergrund mit Glow
                RoundedRectangle(cornerRadius: 12)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.black.opacity(0.95),
                                Color.black.opacity(0.98),
                                Color.black
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .stroke(category.color, lineWidth: 3)
                    .frame(width: size, height: size)
                    .shadow(
                        color: category.color.opacity(0.4),  // Original Glow
                        radius: 15,
                        x: 0,
                        y: 8
                    )
                    .overlay(
                        // Innerer Rahmen
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                            .padding(2)
                    )
            } else {
                // LIGHT MODE: Weißer Hintergrund OHNE Glow
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white)
                    .stroke(Color(red: 0.9, green: 0.9, blue: 0.92), lineWidth: 2)
                    .frame(width: size, height: size)
                    .shadow(
                        color: Color.black.opacity(0.08),  // Sanfte graue Schatten
                        radius: 8,
                        x: 0,
                        y: 4
                    )
            }
            
            // Content basierend auf TimerFunction - bleibt unverändert
            switch category.timerFunction {
            case .timer:
                timerBackContent(category: category, size: size)
            case .stopwatch:
                stopwatchBackContent(category: category, size: size)
            case .timeStamp:
                timeStampBackContent(category: category, size: size)
            }
        }
    }
    
    // MARK: - TIMER Back Content (FIXED)
    private func timerBackContent(category: Category, size: CGFloat) -> some View {
        let todayMinutes = timerManager.getTodayMinutes(for: category.id)
        let todayQuota = getTodayQuota(for: category)
        
        return TimerBackView(
            category: category,
            todayMinutes: todayMinutes,
            todayQuota: todayQuota,
            size: size,
            timerManager: timerManager
        )
    }
    
    // MARK: - Enhanced Stopwatch Back View with Elegant Design (Matching Timer Style)
    struct StopwatchBackView: View {
        let category: Category
        let todayMinutes: Int
        let size: CGFloat
        let timerManager: TimerManager
        @Environment(\.colorScheme) private var colorScheme  // 🔄 NEU HINZUFÜGEN
        @State private var blinkingOpacity: Double = 1.0
        @State private var uiRefreshTrigger = 0
        
        // Current timer state from manager
        private var currentTimerState: TimerState {
            timerManager.getTimerState(for: category.id)
        }
        
        var body: some View {
                ZStack {
                    // ADAPTIVE Hintergrund
                    if colorScheme == .light {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.white)
                            .stroke(Color(red: 0.9, green: 0.9, blue: 0.92), lineWidth: 2)
                            .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                    }
                    
                    VStack(spacing: 6) {
                        elegantStopwatchInterface
                            .frame(width: size * 0.9, height: size * 0.75)
                    }
                }
                .frame(width: size, height: size)
                .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
                // Update UI every second when stopwatch is running
                if currentTimerState.isRunning {
                    uiRefreshTrigger += 1
                }
            }
        }
        
        // MARK: - Elegant Stopwatch Interface
        private var elegantStopwatchInterface: some View {
            ZStack {
                // Main Ring - Static for Stopwatch
                Circle()
                    .stroke(
                                        colorScheme == .dark ?
                                            Color.white.opacity(0.2) :
                                            Color(red: 0.9, green: 0.9, blue: 0.95).opacity(0.5),
                                        lineWidth: 3
                                    )
                                    .frame(width: size * 0.85, height: size * 0.85)
                // Progress Ring - Shows elapsed time as growing arc
                if currentTimerState.isRunning || currentTimerState.elapsedSeconds > 0 {
                    Circle()
                        .trim(from: 0, to: elapsedProgress)
                        .stroke(category.color.opacity(1.0), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .frame(width: size * 0.85, height: size * 0.85)
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut(duration: 0.5), value: elapsedProgress)
                }
                
                // Ring Indicators - Quarters
                ringIndicators
                
                // Center Content
                centerContent
            }
        }
        
        // ADAPTIVE Ring Indicators
            private var ringIndicators: some View {
                ZStack {
                    ForEach([0, 15, 30, 45], id: \.self) { second in
                        Rectangle()
                            .fill(
                                colorScheme == .dark ?
                                    Color.white.opacity(0.25) :
                                    Color(red: 0.6, green: 0.6, blue: 0.7).opacity(0.4)
                            )
                            .frame(width: 1.5, height: 4)
                            .offset(y: -(size * 0.85) / 2 + 3)
                            .rotationEffect(.degrees(Double(second) * 6 - 90))
                    }
                }
            }
        // MARK: - Progress Calculation
        private var elapsedProgress: CGFloat {
            // Show progress in 60-second cycles (one full circle = 1 minute)
            let secondsInCycle = currentTimerState.elapsedSeconds % 60
            return CGFloat(secondsInCycle) / 60.0
        }
        
        // MARK: - Center Content
        private var centerContent: some View {
            VStack(spacing: 6) {
                // Time Display
                timeDisplay
                
                // Control Buttons
                HStack(spacing: 8) {
                    // Start/Stop Button
                    Button {
                        handleStartStopAction()
                    } label: {
                        Image(systemName: currentTimerState.isRunning ? "stop.fill" : "play.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(
                                colorScheme == .dark ? Color.white : Color(red: 0.2, green: 0.2, blue: 0.3)
                            )
                            .frame(width: 18, height: 18)
                            .background(
                                Circle()
                                    .fill(
                                        colorScheme == .dark ?
                                            category.color.opacity(0.3) :
                                            (currentTimerState.isRunning ?
                                             Color(red: 1.0, green: 0.9, blue: 0.9) :  // Sanftes Rot für Stop
                                             category.color.toPastelColor())           // Pastell für Start
                                    )
                                    .stroke(
                                        colorScheme == .dark ? category.color : Color.white,
                                        lineWidth: 1.5
                                    )
                                    .shadow(
                                        color: colorScheme == .dark ? Color.clear : Color.black.opacity(0.05),
                                        radius: 2, x: 0, y: 1
                                    )
                            )
                    }
                    // Reset Button
                    Button {
                        resetStopwatch()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(
                                colorScheme == .dark ?
                                    Color.white.opacity(0.8) :
                                    Color(red: 0.4, green: 0.4, blue: 0.5)
                            )
                            .frame(width: 16, height: 16)
                            .background(
                                Circle()
                                    .fill(
                                        colorScheme == .dark ?
                                            Color.white.opacity(0.1) :
                                            Color(red: 0.95, green: 0.95, blue: 0.97)
                                    )
                                    .stroke(
                                        colorScheme == .dark ?
                                            Color.white.opacity(0.4) :
                                            Color(red: 0.9, green: 0.9, blue: 0.92),
                                        lineWidth: 1
                                    )
                                    .shadow(
                                        color: colorScheme == .dark ? Color.clear : Color.black.opacity(0.05),
                                        radius: 2, x: 0, y: 1
                                    )
                            )
                    }
                }
                
                // Statistics - ADAPTIVE
                           if todayMinutes > 0 {
                               Text("HEUTE: \(todayMinutes) MIN")
                                   .font(.system(size: 6, weight: .bold, design: .default))
                                   .foregroundColor(
                                       colorScheme == .dark ?
                                           category.color.opacity(0.8) :
                                           Color(red: 0.4, green: 0.4, blue: 0.5)
                                   )
                                   .tracking(0.5)
                           }
            }
        }
        
        // ADAPTIVE Time Display
            private var timeDisplay: some View {
                VStack(spacing: 2) {
                    // Main elapsed time
                    Text(formatElapsedTime(currentTimerState.elapsedSeconds))
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(
                            colorScheme == .dark ? Color.white : Color(red: 0.2, green: 0.2, blue: 0.3)
                        )
                    
                    // Running indicator - blinkende Punkte
                    if currentTimerState.isRunning {
                        HStack(spacing: 1) {
                            ForEach(0..<3) { index in
                                Circle()
                                    .fill(
                                        colorScheme == .dark ? category.color : category.color.toPastelColor()
                                    )
                                    .frame(width: 2, height: 2)
                                    .opacity(blinkingOpacity)
                                    .animation(
                                        .easeInOut(duration: 0.4)
                                        .repeatForever(autoreverses: true)
                                        .delay(Double(index) * 0.15),
                                        value: blinkingOpacity
                                    )
                            }
                        }
                    }
                }
            .onAppear {
                if currentTimerState.isRunning {
                    startRunningAnimation()
                }
            }
            .onChange(of: currentTimerState.isRunning) { _, isRunning in
                if isRunning {
                    startRunningAnimation()
                } else {
                    stopRunningAnimation()
                }
            }
        }
        
        // MARK: - Helper Functions
        private func formatElapsedTime(_ seconds: Int) -> String {
            let hours = seconds / 3600
            let minutes = (seconds % 3600) / 60
            let secs = seconds % 60
            
            if hours > 0 {
                return String(format: "%d:%02d:%02d", hours, minutes, secs)
            } else {
                return String(format: "%02d:%02d", minutes, secs)
            }
        }
        
        private func startRunningAnimation() {
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) {
                blinkingOpacity = 0.3
            }
        }
        
        private func stopRunningAnimation() {
            withAnimation(.linear(duration: 0.2)) {
                blinkingOpacity = 1.0
            }
        }
        
        private func handleStartStopAction() {
            if currentTimerState.isRunning {
                print("🟢 STOPPING stopwatch")
                timerManager.stopTimer(for: category.id)
            } else {
                print("🟢 STARTING stopwatch")
                timerManager.startStopwatch(for: category.id) { _ in
                    // UI updates automatically through currentTimerState
                }
            }
        }
        
        private func resetStopwatch() {
            print("🟢 RESETTING stopwatch")
            timerManager.resetTimer(for: category.id)
        }
    }

    // MARK: - Updated stopwatchBackContent function
    private func stopwatchBackContent(category: Category, size: CGFloat) -> some View {
        let todayMinutes = timerManager.getTodayMinutes(for: category.id)
        
        return StopwatchBackView(
            category: category,
            todayMinutes: todayMinutes,
            size: size,
            timerManager: timerManager
        )
    }
    
    // MARK: - TIMESTAMP Back Content
    private func timeStampBackContent(category: Category, size: CGFloat) -> some View {
        let todayMinutes = timerManager.getTodayMinutes(for: category.id)
        let todayQuota = getTodayQuota(for: category)
        
        return TimeStampBackView(
            category: category,
            todayMinutes: todayMinutes,
            todayQuota: todayQuota,
            size: size,
            timerManager: timerManager
        )
    }
    
    // MARK: - Helper Functions für Timer
    private func formatTime(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let seconds = seconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    private func formatClock(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    private func getTodayQuota(for category: Category) -> Int {
        let today = Calendar.current.component(.weekday, from: Date())
        let weekday: Weekday
        
        switch today {
        case 2: weekday = .monday
        case 3: weekday = .tuesday
        case 4: weekday = .wednesday
        case 5: weekday = .thursday
        case 6: weekday = .friday
        case 7: weekday = .saturday
        case 1: weekday = .sunday
        default: weekday = .monday
        }
        
        return category.getQuota(for: weekday)?.minutes ?? 0
    }
    
    private func dragGesture(projectDisplayIndex: Int) -> some Gesture {
        DragGesture()
            .onChanged { value in
                guard dragState.isActive else { return }
                
                dragState.currentOffset = value.translation
                updateDropTarget(draggedIndex: projectDisplayIndex, translation: value.translation)
            }
            .onEnded { value in
                defer {
                    resetDragState()
                }
                
                guard dragState.isActive else { return }
                
                handleDragEnd(
                    draggedProjectIndex: projectDisplayIndex,
                    draggedCategoryIndex: dragState.draggedCategoryIndex ?? 0,
                    translation: value.translation
                )
            }
    }
    
    // MARK: - Simplified Reset Drag State Helper
    private func resetDragState() {
        withAnimation(.easeInOut(duration: 0.2)) {
            dragState.reset()
        }
    }
    
    // MARK: - Drag Operations
    private func handleDragEnd(draggedProjectIndex: Int, draggedCategoryIndex: Int, translation: CGSize) {
        let threshold: CGFloat = 40
        
        // Prüfe ob genug Bewegung für Reorder
        guard abs(translation.width) > threshold || abs(translation.height) > threshold else {
            print("🔄 Drag ended but not enough movement for reorder")
            return
        }
        
        if abs(translation.width) > abs(translation.height) {
            // Horizontale Bewegung - Kategorie sortieren
            handleCategoryReorder(
                projectDisplayIndex: draggedProjectIndex,
                categoryDisplayIndex: draggedCategoryIndex,
                translation: translation
            )
        } else {
            // Vertikale Bewegung - Projekt sortieren
            handleProjectReorder(projectDisplayIndex: draggedProjectIndex, translation: translation)
        }
    }
    
    private func handleCategoryReorder(projectDisplayIndex: Int, categoryDisplayIndex: Int, translation: CGSize) {
        guard projectDisplayIndex < sortedProjects.count else {
            print("⚠️ Invalid project index: \(projectDisplayIndex)")
            return
        }
        
        let project = sortedProjects[projectDisplayIndex]
        let sortedCategories = dataManager?.fetchCategories(for: project) ?? []
        
        guard categoryDisplayIndex < sortedCategories.count else {
            print("⚠️ Invalid category index: \(categoryDisplayIndex)")
            return
        }
        
        // Berechne Ziel-Index basierend auf Drop Target (falls vorhanden)
        let targetIndex: Int
        if let dropTarget = dragState.dropTargetCategoryIndex {
            targetIndex = dropTarget
        } else {
            // Fallback: Berechne basierend auf Translation
            let spacingX: CGFloat = 110
            let steps = Int(round(translation.width / spacingX))
            targetIndex = categoryDisplayIndex + steps
        }
        
        // Validiere Ziel-Index
        guard targetIndex >= 0 && targetIndex < sortedCategories.count && targetIndex != categoryDisplayIndex else {
            print("⚠️ Invalid target index: \(targetIndex) for category reorder")
            return
        }
        
        print("🔄 Moving category from \(categoryDisplayIndex) to \(targetIndex) in project \(project.name)")
        
        // Verschiebe die Kategorie an die neue Position
        moveCategoryToIndex(in: project, from: categoryDisplayIndex, to: targetIndex)
    }
    
    private func handleProjectReorder(projectDisplayIndex: Int, translation: CGSize) {
        guard projectDisplayIndex < sortedProjects.count else {
            print("⚠️ Invalid project index: \(projectDisplayIndex)")
            return
        }
        
        // Berechne Ziel-Index basierend auf Drop Target (falls vorhanden)
        let targetIndex: Int
        if let dropTarget = dragState.dropTargetProjectIndex {
            targetIndex = dropTarget
        } else {
            // Fallback: Berechne basierend auf Translation
            let spacingY: CGFloat = 110
            let steps = Int(round(translation.height / spacingY))
            targetIndex = projectDisplayIndex + steps
        }
        
        // Validiere Ziel-Index
        guard targetIndex >= 0 && targetIndex < sortedProjects.count && targetIndex != projectDisplayIndex else {
            print("⚠️ Invalid target index: \(targetIndex) for project reorder")
            return
        }
        
        print("🔄 Moving project from \(projectDisplayIndex) to \(targetIndex)")
        
        // Verschiebe das Projekt an die neue Position
        moveProjectToIndex(from: projectDisplayIndex, to: targetIndex)
    }
    
    private func updateDropTarget(draggedIndex: Int, translation: CGSize) {
        let threshold: CGFloat = 25
        let spacingY: CGFloat = 110
        let spacingX: CGFloat = 110
        
        // Reset drop targets first
        dragState.dropTargetProjectIndex = nil
        dragState.dropTargetCategoryIndex = nil
        
        // Entscheide Richtung basierend auf größerer Bewegung
        if abs(translation.height) > abs(translation.width) && abs(translation.height) > threshold {
            // Vertikale Bewegung - Projekt-Sortierung
            let steps = Int(round(translation.height / spacingY))
            let targetIndex = draggedIndex + steps
            
            if targetIndex >= 0 && targetIndex < sortedProjects.count && targetIndex != draggedIndex {
                dragState.dropTargetProjectIndex = targetIndex
                print("🎯 Project drop target: \(targetIndex)")
            }
        } else if abs(translation.width) > threshold {
            // Horizontale Bewegung - Kategorie-Sortierung
            guard let draggedCat = dragState.draggedCategoryIndex,
                  draggedIndex < sortedProjects.count else { return }
            
            let project = sortedProjects[draggedIndex]
            let categories = dataManager?.fetchCategories(for: project) ?? []
            
            guard draggedCat < categories.count else { return }
            
            let steps = Int(round(translation.width / spacingX))
            let targetIndex = draggedCat + steps
            
            if targetIndex >= 0 && targetIndex < categories.count && targetIndex != draggedCat {
                dragState.dropTargetCategoryIndex = targetIndex
                print("🎯 Category drop target: \(targetIndex)")
            }
        }
    }
}

// MARK: - Enhanced Timer Back View with Elegant Design
struct TimerBackView: View {
    let category: Category
    // REMOVED: let timerState: TimerState  // Don't use static copy!
    let todayMinutes: Int
    let todayQuota: Int
    let size: CGFloat
    let timerManager: TimerManager
    
    // Timer Setting State - DREI BEREICHE
    @State private var settingHours = 0
    @State private var settingMinutes = 25
    @State private var settingSeconds = 0
    @State private var activeSegment: TimeSegment? = nil
    @State private var blinkingOpacity: Double = 1.0
    @State private var uiRefreshTrigger = 0
    @Environment(\.colorScheme) private var colorScheme  // 🔄 HINZUFÜGEN
    
    enum TimeSegment {
        case hours, minutes, seconds
        
        var maxValue: Int {
            switch self {
            case .hours: return 24      // 0-23 Stunden
            case .minutes: return 60    // 0-59 Minuten
            case .seconds: return 60    // 0-59 Sekunden
            }
        }
    }
    
    // FIXED: Always get current state from manager
    private var currentTimerState: TimerState {
        timerManager.getTimerState(for: category.id)
    }
    
    private var remainingQuotaMinutes: Int {
        max(0, todayQuota - todayMinutes)
    }
    
    // Progress-Farbe
    private var progressColor: Color {
        return category.color
    }
    
    var body: some View {
           ZStack {
               // ADAPTIVE Hintergrund
               if colorScheme == .dark {
                   // DARK MODE: Behalte originalen Stil (funktioniert bereits)
                   EmptyView()  // Kein expliziter Hintergrund in Dark Mode
               } else {
                   // LIGHT MODE: Weißer Hintergrund
                   RoundedRectangle(cornerRadius: 12)
                       .fill(Color.white)
                       .stroke(Color(red: 0.9, green: 0.9, blue: 0.92), lineWidth: 2)
                       .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
               }
               
               VStack(spacing: 6) {
                   elegantTimerInterface
                       .frame(width: size * 0.9, height: size * 0.75)
               }
           }
           .frame(width: size, height: size)
           .onAppear {
            loadCurrentSettings()
           }
           .onChange(of: category.id) { _, _ in
               // Lade Einstellungen neu wenn sich Kategorie ändert
               loadCurrentSettings()
           }
        }
    
    // ADAPTIVE Text-Farben in elegantTimerInterface
        private var elegantTimerInterface: some View {
            ZStack {
                // Ring - ADAPTIVE Farben
                Circle()
                    .stroke(
                        colorScheme == .dark ?
                            Color.white.opacity(activeSegment != nil ? 0.4 : 0.2) :
                            Color(red: 0.9, green: 0.9, blue: 0.95).opacity(0.5),
                        lineWidth: 3
                    )
                    .frame(width: size * 0.85, height: size * 0.85)
            
            // Progress when running OR Setting when not running
            // FIXED: Use currentTimerState
            if currentTimerState.isRunning {
                // Progress Ring - ZEIGT VERBLEIBENDE ZEIT ALS BOGEN
                Circle()
                    .trim(from: 0, to: remainingProgress)
                    .stroke(progressColor.opacity(1.0), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: size * 0.85, height: size * 0.85)
                    .rotationEffect(.degrees(-90))
            } else {
                // Setting Ring - zeigt aktuelles Segment
                if let segment = activeSegment, currentSegmentValue > 0 {
                    Circle()
                        .trim(from: 0, to: CGFloat(currentSegmentValue) / CGFloat(segment.maxValue))
                        .stroke(
                            category.color.opacity(1.0),
                            style: StrokeStyle(lineWidth: 4, lineCap: .round)
                        )
                        .frame(width: size * 0.85, height: size * 0.85)
                        .rotationEffect(.degrees(-90))
                }
            }
            
            // Ring Indicators
            ringIndicators
            
            // Center Time Display & Controls
            centerContent
        }
        .gesture(currentTimerState.isRunning ? nil : segmentRingGesture)
        .animation(.easeInOut(duration: 0.2), value: activeSegment)
        .onAppear {
            startBlinkingAnimation()
        }
        .onChange(of: activeSegment) { _, _ in
            // ALWAYS restart blinking when segment changes (if conditions are met)
            startBlinkingAnimation()
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            // Update UI every second when timer is running
            if currentTimerState.isRunning {
                uiRefreshTrigger += 1
            }
        }
    }
    
    // Ring Indicators - ADAPTIVE
    private var ringIndicators: some View {
        ZStack {
            ForEach([0, 15, 30, 45], id: \.self) { minute in
                Rectangle()
                    .fill(
                        colorScheme == .dark ?
                            Color.white.opacity(0.25) :
                            Color(red: 0.6, green: 0.6, blue: 0.7).opacity(0.4)
                    )
                    .frame(width: 1.5, height: 4)
                    .offset(y: -(size * 0.85) / 2 + 3)
                    .rotationEffect(.degrees(Double(minute) * 6 - 90))
            }
        }
    }    // MARK: - Progress-Berechnung (FIXED)
    private var remainingProgress: CGFloat {
        guard currentTimerState.totalSeconds > 0 else { return 0 }
        
        let progress = Double(currentTimerState.remainingSeconds) / Double(currentTimerState.totalSeconds)
        return CGFloat(progress)
    }
    
    // MARK: - Center Content
    private var centerContent: some View {
        VStack(spacing: 6) {
            // Tappable Time Display mit blinkenden Segmenten
            tappableTimeDisplay
            
            // Control Buttons
            HStack(spacing: 8) {
                // Start/Pause Button
                Button {
                    handleStartPauseAction()
                } label: {
                    Image(systemName: currentTimerState.isRunning ? "pause.fill" : "play.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(
                            colorScheme == .dark ? Color.white : Color(red: 0.2, green: 0.2, blue: 0.3)
                        )
                        .frame(width: 18, height: 18)
                        .background(
                            Circle()
                                .fill(
                                    colorScheme == .dark ?
                                        category.color.opacity(0.3) :
                                        category.color.toPastelColor()
                                )
                                .stroke(
                                    colorScheme == .dark ? category.color : Color.white,
                                    lineWidth: 1.5
                                )
                                .shadow(
                                    color: colorScheme == .dark ? Color.clear : Color.black.opacity(0.05),
                                    radius: 2, x: 0, y: 1
                                )
                        )
                }
                
                // Reset Button
                Button {
                    resetTimer()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(
                            colorScheme == .dark ?
                                Color.white.opacity(0.8) :
                                Color(red: 0.4, green: 0.4, blue: 0.5)
                        )
                        .frame(width: 16, height: 16)
                        .background(
                            Circle()
                                .fill(
                                    colorScheme == .dark ?
                                        Color.white.opacity(0.1) :
                                        Color(red: 0.95, green: 0.95, blue: 0.97)
                                )
                                .stroke(
                                    colorScheme == .dark ?
                                        Color.white.opacity(0.4) :
                                        Color(red: 0.9, green: 0.9, blue: 0.92),
                                    lineWidth: 1
                                )
                                .shadow(
                                    color: colorScheme == .dark ? Color.clear : Color.black.opacity(0.05),
                                    radius: 2, x: 0, y: 1
                                )
                        )
                }
            }
        }
    }
    
    // MARK: - Tappable Time Display mit Blinking (COMPLETE FIX)
    private var tappableTimeDisplay: some View {
        let displayHours: Int
        let displayMinutes: Int
        let displaySeconds: Int
        
        if currentTimerState.isRunning || timerManager.isTimerPaused(for: category.id) {
            // Show remaining time when timer is running or paused
            let remaining = currentTimerState.remainingSeconds
            displayHours = remaining / 3600
            displayMinutes = (remaining % 3600) / 60
            displaySeconds = remaining % 60
        } else {
            // Show setting values when timer is stopped
            displayHours = settingHours
            displayMinutes = settingMinutes
            displaySeconds = settingSeconds
        }
        
        return HStack(spacing: 1) {
            // Hours - ADAPTIVE
            Button {
                if !currentTimerState.isRunning && !timerManager.isTimerPaused(for: category.id) {
                    activeSegment = activeSegment == .hours ? nil : .hours
                    startBlinkingAnimation()
                }
            } label: {
                Text(String(format: "%02d", displayHours))
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(
                        colorScheme == .dark ? Color.white : Color(red: 0.2, green: 0.2, blue: 0.3)
                    )
                    .opacity((activeSegment == .hours && !currentTimerState.isRunning && !timerManager.isTimerPaused(for: category.id)) ? blinkingOpacity : 1.0)
            }
            .disabled(currentTimerState.isRunning || timerManager.isTimerPaused(for: category.id))
            
            Text(":")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(
                    colorScheme == .dark ?
                        Color.white.opacity(0.7) :
                        Color(red: 0.4, green: 0.4, blue: 0.5).opacity(0.7)
                )
            
            // Minutes - ADAPTIVE
            Button {
                if !currentTimerState.isRunning && !timerManager.isTimerPaused(for: category.id) {
                    activeSegment = activeSegment == .minutes ? nil : .minutes
                    startBlinkingAnimation()
                }
            } label: {
                Text(String(format: "%02d", displayMinutes))
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(
                        colorScheme == .dark ? Color.white : Color(red: 0.2, green: 0.2, blue: 0.3)
                    )
                    .opacity((activeSegment == .minutes && !currentTimerState.isRunning && !timerManager.isTimerPaused(for: category.id)) ? blinkingOpacity : 1.0)
            }
            .disabled(currentTimerState.isRunning || timerManager.isTimerPaused(for: category.id))
            
            Text(":")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(
                    colorScheme == .dark ?
                        Color.white.opacity(0.7) :
                        Color(red: 0.4, green: 0.4, blue: 0.5).opacity(0.7)
                )
            
            // Seconds - ADAPTIVE
            Button {
                if !currentTimerState.isRunning && !timerManager.isTimerPaused(for: category.id) {
                    activeSegment = activeSegment == .seconds ? nil : .seconds
                    startBlinkingAnimation()
                }
            } label: {
                Text(String(format: "%02d", displaySeconds))
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(
                        colorScheme == .dark ? Color.white : Color(red: 0.2, green: 0.2, blue: 0.3)
                    )
                    .opacity((activeSegment == .seconds && !currentTimerState.isRunning && !timerManager.isTimerPaused(for: category.id)) ? blinkingOpacity : 1.0)
            }
            .disabled(currentTimerState.isRunning || timerManager.isTimerPaused(for: category.id))
        }
    }
    
    // MARK: - Blinking Animation (PERFECT LOGIC)
    private func startBlinkingAnimation() {
        // ALWAYS stop existing animation first
        withAnimation(.linear(duration: 0)) {
            blinkingOpacity = 1.0
        }
        
        // ONLY start blinking if:
        // 1. Active segment exists (user selected a value)
        // 2. Timer is completely stopped (not running AND not paused)
        guard activeSegment != nil &&
              !currentTimerState.isRunning &&
              !timerManager.isTimerPaused(for: category.id) else {
            return
        }
        
        // Start new blink animation
        withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) {
            blinkingOpacity = 0.2
        }
    }
    
    // MARK: - Segment Ring Gesture (UPDATED - Removed duplicate updateTimerDuration call)
    private var segmentRingGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                guard let segment = activeSegment else { return }
                
                // Get center of the timer interface
                let centerX = (size * 0.9) / 2
                let centerY = (size * 0.75) / 2
                
                // Calculate angle
                let angle = atan2(
                    value.location.y - centerY,
                    value.location.x - centerX
                ) + .pi / 2
                
                let normalizedAngle = angle < 0 ? angle + 2 * .pi : angle
                let progress = normalizedAngle / (2 * .pi)
                
                // Update das aktive Segment (now includes live duration update)
                updateSegmentValue(segment: segment, progress: progress)
                
                // Haptic feedback
                let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                impactFeedback.impactOccurred()
            }
            .onEnded { _ in
                // Reset active segment after dragging to allow selecting other segments
                activeSegment = nil
                // updateTimerDuration() is now called in updateSegmentValue
            }
    }
    
    // MARK: - Segment Value Update (FIXED - No blinking restart during timer)
    private func updateSegmentValue(segment: TimeSegment, progress: CGFloat) {
        let newValue = Int(progress * Double(segment.maxValue))
        
        // Korrekte Limits anwenden
        let clampedValue: Int
        switch segment {
        case .hours:
            clampedValue = max(0, min(23, newValue))  // 0-23 Stunden
            settingHours = clampedValue
        case .minutes:
            clampedValue = max(0, min(59, newValue))  // 0-59 Minuten
            settingMinutes = clampedValue
        case .seconds:
            clampedValue = max(0, min(59, newValue))  // 0-59 Sekunden
            settingSeconds = clampedValue
        }
        
        // FIXED: Only update timer duration if timer is not running
        if !currentTimerState.isRunning {
            updateTimerDuration()
        }
    }
    
    // MARK: - Current Segment Value
    private var currentSegmentValue: Int {
        guard let segment = activeSegment else { return 0 }
        
        switch segment {
        case .hours: return settingHours
        case .minutes: return settingMinutes
        case .seconds: return settingSeconds
        }
    }
    
    // MARK: - Helper Functions (FIXED)
    private var displayTime: String {
        if currentTimerState.isRunning {
            return formatTime(currentTimerState.remainingSeconds)  // FIXED: Use current state
        } else if timerManager.isTimerPaused(for: category.id) {
            return formatTime(currentTimerState.remainingSeconds)  // FIXED: Use current state
        } else {
            // Nur Minuten-basierte Anzeige
            return formatTime(settingMinutes * 60)
        }
    }
    
    private func formatTime(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let secs = seconds % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        } else {
            return String(format: "%02d:%02d", minutes, secs)
        }
    }
    
    private func loadCurrentSettings() {
        print("🔵 LOAD START - Category: \(category.name)")
        
        let state = currentTimerState  // FIXED: Use computed property
        
        if state.totalSeconds == 0 {
            let defaultDuration = timerManager.getDefaultTimerDuration(for: category.id, category: category)
            
            print("🔵 LOAD DEFAULT - Raw Duration: \(defaultDuration) seconds")
            
            // KORRIGIERT: Korrekte Aufteilung in Stunden, Minuten, Sekunden
            settingHours = defaultDuration / 3600
            settingMinutes = (defaultDuration % 3600) / 60
            settingSeconds = defaultDuration % 60
            
            print("🔵 LOAD DEFAULT - Parsed: \(settingHours)h:\(settingMinutes)m:\(settingSeconds)s")
        } else {
            let totalSeconds = state.totalSeconds
            settingHours = totalSeconds / 3600
            settingMinutes = (totalSeconds % 3600) / 60
            settingSeconds = totalSeconds % 60
            
            print("🔵 LOAD EXISTING - Duration: \(totalSeconds)s = \(settingHours)h:\(settingMinutes)m:\(settingSeconds)s")
        }
    }
    
    private func updateTimerDuration() {
        let totalSeconds = (settingHours * 3600) + (settingMinutes * 60) + settingSeconds
        print("🔵 UPDATE - Setting timer to: \(totalSeconds)s")
        
        // NUR setzen wenn Timer nicht läuft
        if !currentTimerState.isRunning {
            timerManager.setTimerDuration(for: category.id, seconds: totalSeconds)
        }
        
        // REMOVED: No blinking restart here!
    }
    
    private func resetTimer() {
        timerManager.resetTimer(for: category.id)
        settingHours = 0
        settingMinutes = 0
        settingSeconds = 0
        activeSegment = nil
        updateTimerDuration()
    }
    
    private func handleStartPauseAction() {
        print("🔴 BUTTON PRESSED - currentState.isRunning: \(currentTimerState.isRunning)")
        
        if currentTimerState.isRunning {
            print("🔴 PAUSING timer")
            timerManager.pauseTimer(for: category.id)
        } else {
            if timerManager.isTimerPaused(for: category.id) {
                print("🔴 RESUMING timer")
                timerManager.resumeTimer(for: category.id, onTick: { _ in }, onComplete: {})
            } else {
                print("🔴 STARTING new timer")
                // Clear active segment when starting timer
                activeSegment = nil
                startTimerWithCurrentSettings()
            }
        }
    }
    
    private func startTimerWithCurrentSettings() {
        let totalSeconds = (settingHours * 3600) + (settingMinutes * 60) + settingSeconds
        if totalSeconds > 0 {
            timerManager.startTimer(for: category.id, duration: totalSeconds,
                onTick: { remainingSeconds in
                    // Force UI refresh happens automatically through currentTimerState
                },
                onComplete: {
                    print("Timer completed!")
                })
        }
    }
}

// MARK: - Color Extension for Complementary Color
extension Color {
    func complementary() -> Color {
        let uiColor = UIColor(self)
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0
        
        uiColor.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)
        
        // Calculate complementary hue (opposite on color wheel)
        let complementaryHue = hue + 0.5
        let normalizedHue = complementaryHue > 1.0 ? complementaryHue - 1.0 : complementaryHue
        
        return Color(UIColor(hue: normalizedHue, saturation: saturation, brightness: brightness, alpha: alpha))
    }
}

struct TimeStampBackView: View {
    let category: Category
    let todayMinutes: Int
    let todayQuota: Int
    let size: CGFloat
    let timerManager: TimerManager
    
    @State private var currentTime = Date()
    @State private var blinkingOpacity: Double = 1.0
    @Environment(\.colorScheme) private var colorScheme  // 🔄 NEU HINZUFÜGEN
    // Current timer state from manager
    private var currentTimerState: TimerState {
        timerManager.getTimerState(for: category.id)
    }
    
    private var isCurrentlyClockedIn: Bool {
        currentTimerState.isRunning
    }
    
    private var progressPercentage: Double {
        guard todayQuota > 0 else { return 0 }
        return min(1.0, Double(todayMinutes) / Double(todayQuota))
    }
    
    var body: some View {
            ZStack {
                // ADAPTIVE Hintergrund
                if colorScheme == .light {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white)
                        .stroke(Color(red: 0.9, green: 0.9, blue: 0.92), lineWidth: 2)
                        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                }
                
                VStack(spacing: 6) {
                    elegantTimeStampInterface
                        .frame(width: size * 0.9, height: size * 0.75)
                }
            }
            .frame(width: size, height: size)        .onAppear {
            startTimeUpdate()
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            currentTime = Date()
        }
    }
    
    // ADAPTIVE TimeStamp Interface
        private var elegantTimeStampInterface: some View {
            ZStack {
                // Simple ring - ADAPTIVE
                Circle()
                    .stroke(
                        colorScheme == .dark ?
                            Color.white.opacity(0.2) :
                            Color(red: 0.9, green: 0.9, blue: 0.95).opacity(0.5),
                        lineWidth: 3
                    )
                    .frame(width: size * 0.85, height: size * 0.85)
            
            // Center Content
            centerContent
        }
    }
    
    // ADAPTIVE Center Content
        private var centerContent: some View {
            VStack(spacing: 4) {
                // Current Time - ADAPTIVE
                timeDisplay
                
                // Stamp Button - ADAPTIVE
                clockButton
                
                
            }
        }
    // MARK: - Clock Status Icon (SIMPLIFIED - No running state)
    private var clockStatusIcon: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.1))
                .frame(width: 28, height: 28)
            
            Image(systemName: "clock")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(category.color)
        }
    }
    
    // ADAPTIVE Time Display
       private var timeDisplay: some View {
           VStack(spacing: 1) {
               Text(formatTime(currentTime))
                   .font(.system(size: 10, weight: .bold, design: .monospaced))
                   .foregroundColor(
                       colorScheme == .dark ? Color.white : Color(red: 0.2, green: 0.2, blue: 0.3)
                   )
           }
       }
    // ADAPTIVE Clock Button
      private var clockButton: some View {
          Button {
              handleStampAction()
          } label: {
              HStack(spacing: 3) {
                  Text("STEMPEL")
                      .font(.system(size: 7, weight: .bold, design: .default))
                      .foregroundColor(
                          colorScheme == .dark ? Color.white : Color(red: 0.2, green: 0.2, blue: 0.3)
                      )
                      .tracking(1.0)
              }
              .padding(.vertical, 3)
              .padding(.horizontal, 8)
              .background(
                  RoundedRectangle(cornerRadius: 6)
                      .fill(
                          colorScheme == .dark ?
                              category.color.opacity(0.3) :
                              category.color.toPastelColor()
                      )
                      .stroke(
                          colorScheme == .dark ?
                              category.color.opacity(0.6) :
                              Color.white,
                          lineWidth: 1
                      )
                      .shadow(
                          color: colorScheme == .dark ? Color.clear : Color.black.opacity(0.05),
                          radius: 2, x: 0, y: 1
                      )
              )
          }
      }
    
    // MARK: - Progress Summary (with quota)
    private var progressSummary: some View {
        VStack(spacing: 1) {
            Text("HEUTE")
                .font(.system(size: 5, weight: .bold, design: .default))
                .foregroundColor(.white.opacity(0.5))
                .tracking(1.0)
            
            Text("\(todayMinutes)/\(todayQuota) MIN")
                .font(.system(size: 6, weight: .bold, design: .default))
                .foregroundColor(
                    progressPercentage >= 1.0 ? .green : category.color.opacity(0.8)
                )
                .tracking(0.5)
            
            // Progress indicator
            if progressPercentage >= 1.0 {
                Text("✓ FERTIG")
                    .font(.system(size: 5, weight: .bold, design: .default))
                    .foregroundColor(.green)
                    .tracking(1.0)
            } else if progressPercentage > 0.8 {
                Text("FAST FERTIG")
                    .font(.system(size: 5, weight: .bold, design: .default))
                    .foregroundColor(.orange)
                    .tracking(1.0)
            }
        }
    }
    
    // MARK: - Today Summary (without quota)
    private var todaySummary: some View {
        VStack(spacing: 1) {
            Text("HEUTE")
                .font(.system(size: 5, weight: .bold, design: .default))
                .foregroundColor(.white.opacity(0.5))
                .tracking(1.0)
            
            Text("\(todayMinutes) MIN")
                .font(.system(size: 6, weight: .bold, design: .default))
                .foregroundColor(category.color.opacity(0.8))
                .tracking(0.5)
        }
    }
    
    // MARK: - Helper Functions
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }
    
    private func startTimeUpdate() {
        currentTime = Date()
    }
    
    private func startBlinkingAnimation() {
        withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
            blinkingOpacity = 0.4
        }
    }
    
    private func stopBlinkingAnimation() {
        withAnimation(.linear(duration: 0.2)) {
            blinkingOpacity = 1.0
        }
    }
    
    private func handleStampAction() {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy HH:mm:ss"
        let timestamp = formatter.string(from: Date())
        
        print("📋 TIMESTAMP: \(category.name) (\(category.id)) - \(timestamp)")
        
        // Erstelle sofort einen TimeEntry für den Stempel
        timerManager.createSingleTimeStamp(for: category.id)
        
        // Optional: Add visual feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
    }
}
// MARK: - Preview
struct TwoDimensionalPickerView_Previews: PreviewProvider {
    static var previews: some View {
        TwoDimensionalPickerView(flippedCoverID: .constant(nil))
            .preferredColorScheme(.dark)
    }
}
