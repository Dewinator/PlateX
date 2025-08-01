# SwiftData Implementation Guide für TrackYourLife - Detaillierte LLM-Anweisungen

## Kontext und Ziel

Die TrackYourLife App verwendet derzeit manuelle Arrays für Datenverwaltung. Das Ziel ist die vollständige Migration zu SwiftData für persistente Datenspeicherung. Die SwiftData Models sind bereits erstellt und der DataManager ist implementiert.

**Aktuelle Situation:**
- SwiftData Models: `Project`, `Category`, `TimeEntry`, `WeeklyQuota` (alle @Model)
- DataManager mit CRUD-Operationen vorhanden
- Views verwenden noch `@Binding var projects: [Project]`
- Sortierung basiert auf Array-Indices statt UUIDs

**Ziel:**
- Alle Views auf `@Environment(\.dataManager)` umstellen
- Persistente Datenspeicherung aktivieren
- ID-basierte Sortierung implementieren
- Relationships korrekt nutzen

## 📋 Schritt-für-Schritt Implementierung

### SCHRITT 1: TwoDimensionalPickerView komplett neu implementieren

**Aktueller Code zu ersetzen:**
```swift
struct TwoDimensionalPickerView: View {
    @Binding var projects: [Project]
    @State private var selectedProjectIndex = 2
    @State private var projectCategorySelections: [Int: Int] = [...]
    
    var sortedProjects: [Project] {
        projects.sorted { $0.sortIndex < $1.sortIndex }
    }
    // ... rest
}
```

**Neuer Code:**
```swift
struct TwoDimensionalPickerView: View {
    @Environment(\.dataManager) private var dataManager
    
    // State Management - KOMPLETT ÄNDERN
    @State private var selectedProjectID: UUID?
    @State private var projectCategorySelections: [UUID: UUID] = [:]  // ProjectID: CategoryID
    @State private var refreshTrigger = false
    
    // Drag & Scroll State (unverändert)
    @State private var isLongPressing = false
    @State private var draggedProjectIndex: Int? = nil
    @State private var draggedCategoryIndex: Int? = nil
    @State private var dragOffset: CGSize = .zero
    @State private var isDragging = false
    @State private var dropTargetProjectIndex: Int? = nil
    @State private var dropTargetCategoryIndex: Int? = nil
    
    // COMPUTED PROPERTIES - KOMPLETT NEU
    var sortedProjects: [Project] {
        dataManager.fetchProjects()
    }
    
    var selectedProject: Project? {
        guard let selectedProjectID = selectedProjectID else {
            // Wähle erstes Projekt als Default
            let projects = sortedProjects
            if !projects.isEmpty {
                DispatchQueue.main.async {
                    self.selectedProjectID = projects[0].id
                }
                return projects[0]
            }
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
        let sortedCategories = dataManager.fetchCategories(for: selectedProject)
        
        if let selectedCategoryID = projectCategorySelections[selectedProject.id] {
            return sortedCategories.first { $0.id == selectedCategoryID }
        } else if !sortedCategories.isEmpty {
            // Default: erste Kategorie
            DispatchQueue.main.async {
                self.projectCategorySelections[selectedProject.id] = sortedCategories[0].id
            }
            return sortedCategories[0]
        }
        return nil
    }
    
    var selectedCategoryIndex: Int {
        guard let selectedProject = selectedProject,
              let selectedCategory = selectedCategory else { return 0 }
        let sortedCategories = dataManager.fetchCategories(for: selectedProject)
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
                    neonGlowEffect(centerX: centerX, centerY: centerY, color: selectedCategory.color)
                }
                coversGrid(centerX: centerX, centerY: centerY)
            }
            .gesture(scrollGesture)
        }
        .onAppear {
            setupInitialSelection()
            refreshTrigger.toggle()
        }
        .onChange(of: refreshTrigger) { _, _ in
            // Trigger für UI-Updates nach DataManager-Änderungen
        }
    }
    
    // SCROLL GESTURE - komplett neu mit UUID-Navigation
    private var scrollGesture: some Gesture {
        DragGesture()
            .onEnded { value in
                guard !isLongPressing && !isDragging else { return }
                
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
                    let categories = dataManager.fetchCategories(for: selectedProject)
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
    
    // SETUP FUNCTION
    private func setupInitialSelection() {
        let projects = sortedProjects
        if !projects.isEmpty && selectedProjectID == nil {
            selectedProjectID = projects[0].id
            
            // Setup initial category selections
            for project in projects {
                let categories = dataManager.fetchCategories(for: project)
                if !categories.isEmpty && projectCategorySelections[project.id] == nil {
                    projectCategorySelections[project.id] = categories[0].id
                }
            }
        }
    }
    
    // DRAG OPERATIONS - auf DataManager umstellen
    private func moveProjectToIndex(from: Int, to: Int) {
        dataManager.moveProject(from: from, to: to)
        refreshTrigger.toggle()
    }
    
    private func moveCategoryToIndex(in project: Project, from: Int, to: Int) {
        dataManager.moveCategory(in: project, from: from, to: to)
        refreshTrigger.toggle()
    }
    
    // HANDLE TAP - UUID-basiert
    private func handleTap(projectDisplayIndex: Int, categoryDisplayIndex: Int) {
        guard !isDragging else { return }
        let projects = sortedProjects
        guard projectDisplayIndex < projects.count else { return }
        
        let project = projects[projectDisplayIndex]
        let categories = dataManager.fetchCategories(for: project)
        guard categoryDisplayIndex < categories.count else { return }
        
        selectedProjectID = project.id
        projectCategorySelections[project.id] = categories[categoryDisplayIndex].id
    }
}
```

**Wichtige Änderungen für TwoDimensionalPickerView:**
1. `@Binding var projects` → `@Environment(\.dataManager)`
2. `selectedProjectIndex: Int` → `selectedProjectID: UUID?`
3. `projectCategorySelections: [Int: Int]` → `[UUID: UUID]`
4. Alle Array-Index-Operationen durch ID-basierte Suche ersetzen
5. `refreshTrigger` für UI-Updates nach Datenänderungen

### SCHRITT 2: MenuView anpassen

**Aktueller Code:**
```swift
struct MenuView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var projects: [Project]
    @State private var showingProjectManagement = false
    // ...
}
```

**Neuer Code:**
```swift
struct MenuView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dataManager) private var dataManager
    @State private var showingProjectManagement = false
    
    var body: some View {
        // ... bestehende UI ...
        .fullScreenCover(isPresented: $showingProjectManagement) {
            ProjectManagementView()
        }
    }
}
```

**Änderungen:**
- `@Binding var projects` entfernen
- `@Environment(\.dataManager)` hinzufügen
- Parameter aus `ProjectManagementView()` entfernen

### SCHRITT 3: ProjectManagementView komplett überarbeiten

**Kompletter neuer Code:**
```swift
struct ProjectManagementView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dataManager) private var dataManager
    
    @State private var showingAddProject = false
    @State private var showingEditProject: Project? = nil
    @State private var showingAddCategory: Project? = nil
    @State private var showingEditCategory: (Project, Category)? = nil
    @State private var refreshTrigger = false
    
    var sortedProjects: [Project] {
        dataManager.fetchProjects()
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea(.all)
                
                ScrollView {
                    LazyVStack(spacing: 20) {
                        headerSection
                        projectsList
                        addProjectButton
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 100)
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            refreshTrigger.toggle()
        }
        .sheet(isPresented: $showingAddProject) {
            ProjectEditView(
                project: nil,
                onSave: { name, color in
                    addProject(name: name, color: color)
                }
            )
        }
        .sheet(item: $showingEditProject) { project in
            ProjectEditView(
                project: project,
                onSave: { name, color in
                    updateProject(project, name: name, color: color)
                }
            )
        }
        .sheet(item: $showingAddCategory) { project in
            CategoryEditView(
                category: nil,
                project: project,
                onSave: { name, color, timerFunction in
                    addCategory(to: project, name: name, color: color, timerFunction: timerFunction)
                }
            )
        }
        .sheet(item: $showingEditCategory, id: \.1.id) { tuple in
            CategoryEditView(
                category: tuple.1,
                project: tuple.0,
                onSave: { name, color, timerFunction in
                    updateCategory(tuple.1, name: name, color: color, timerFunction: timerFunction)
                }
            )
        }
    }
    
    // ... UI Code bleibt gleich (headerSection, projectsList, etc.) ...
    
    // DATA MANAGEMENT - komplett auf DataManager umstellen
    private func addProject(name: String, color: Color) {
        _ = dataManager.addProject(name: name, color: color)
        refreshTrigger.toggle()
    }
    
    private func updateProject(_ project: Project, name: String, color: Color) {
        dataManager.updateProject(project, name: name, color: color)
        refreshTrigger.toggle()
    }
    
    private func deleteProject(_ project: Project) {
        dataManager.deleteProject(project)
        refreshTrigger.toggle()
    }
    
    private func addCategory(to project: Project, name: String, color: Color, timerFunction: TimerFunction) {
        _ = dataManager.addCategory(to: project, name: name, color: color, timerFunction: timerFunction)
        refreshTrigger.toggle()
    }
    
    private func updateCategory(_ category: Category, name: String, color: Color, timerFunction: TimerFunction) {
        dataManager.updateCategory(category, name: name, color: color, timerFunction: timerFunction)
        refreshTrigger.toggle()
    }
    
    private func deleteCategory(_ category: Category, from project: Project) {
        dataManager.deleteCategory(category)
        refreshTrigger.toggle()
    }
}
```

### SCHRITT 4: ProjectEditView anpassen

**Aktueller onSave Parameter:**
```swift
let onSave: (Project) -> Void
```

**Neuer onSave Parameter:**
```swift
let onSave: (String, Color) -> Void
```

**Komplette Anpassung:**
```swift
struct ProjectEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dataManager) private var dataManager
    
    let project: Project?
    let onSave: (String, Color) -> Void
    
    @State private var name: String = ""
    @State private var selectedColor: Color = .blue
    
    private var canSave: Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let existingProjects = dataManager.fetchProjects()
        
        return !trimmedName.isEmpty &&
        !existingProjects.contains { $0.name.lowercased() == trimmedName.lowercased() && $0.id != project?.id }
    }
    
    // ... UI Code bleibt größtenteils gleich ...
    
    private func saveProject() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        onSave(trimmedName, selectedColor)
        dismiss()
    }
}
```

### SCHRITT 5: CategoryEditView anpassen

**Aktueller onSave Parameter:**
```swift
let onSave: (Category) -> Void
```

**Neuer onSave Parameter:**
```swift
let onSave: (String, Color, TimerFunction) -> Void
```

**Komplette Anpassung:**
```swift
struct CategoryEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dataManager) private var dataManager
    
    let category: Category?
    let project: Project
    let onSave: (String, Color, TimerFunction) -> Void
    
    @State private var name: String = ""
    @State private var selectedColor: Color = .red
    @State private var selectedTimerFunction: TimerFunction = .timer
    
    private var canSave: Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let existingCategories = dataManager.fetchCategories(for: project)
        
        return !trimmedName.isEmpty &&
        !existingCategories.contains { $0.name.lowercased() == trimmedName.lowercased() && $0.id != category?.id }
    }
    
    // ... UI Code bleibt größtenteils gleich ...
    
    private func saveCategory() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        onSave(trimmedName, selectedColor, selectedTimerFunction)
        dismiss()
    }
}
```

### SCHRITT 6: ContentView finale Anpassung

**Neuer ContentView Code:**
```swift
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var showingMenu = false
    @State private var dataManager: DataManager?
    
    var body: some View {
        NavigationStack {
            ZStack {
                if let dataManager = dataManager {
                    TwoDimensionalPickerView()
                        .ignoresSafeArea(.all)
                        .environment(\.dataManager, dataManager)
                    
                    // Menu Button Overlay (unverändert)
                    VStack {
                        HStack {
                            Spacer()
                            Button(action: { showingMenu = true }) {
                                // ... Menu Button UI ...
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 60)
                        Spacer()
                    }
                } else {
                    // Loading State
                    VStack(spacing: 20) {
                        ProgressView().scaleEffect(1.5).tint(.white)
                        Text("App wird geladen...").font(.headline).foregroundColor(.white)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black)
                }
            }
        }
        .onAppear {
            if dataManager == nil {
                dataManager = DataManager(modelContext: modelContext)
            }
        }
        .fullScreenCover(isPresented: $showingMenu) {
            if let dataManager = dataManager {
                MenuView().environment(\.dataManager, dataManager)
            }
        }
    }
}
```

## 🔧 Kritische Implementierungsdetails

### UUID-basierte Navigation in coversGrid

**Wichtig:** Die `coversGrid` Funktion muss auch angepasst werden:

```swift
private func coversGrid(centerX: CGFloat, centerY: CGFloat) -> some View {
    let itemSize: CGFloat = 100
    let spacingY: CGFloat = 110
    let spacingX: CGFloat = 110
    let sorted = sortedProjects
    
    return ForEach(Array(sorted.enumerated()), id: \.element.id) { displayIndex, project in
        let offsetY = Double(displayIndex - selectedProjectIndex)
        let yPosition = centerY + CGFloat(offsetY * spacingY)
        let isProjectSelected = displayIndex == selectedProjectIndex
        let sortedCategories = dataManager.fetchCategories(for: project)
        
        ForEach(Array(sortedCategories.enumerated()), id: \.element.id) { categoryDisplayIndex, category in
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
    }
}
```

### Neon Glow Effect Anpassung

```swift
private func neonGlowEffect(centerX: CGFloat, centerY: CGFloat, color: Color) -> some View {
    Circle()
        .fill(
            RadialGradient(
                colors: [
                    color.opacity(0.25),
                    color.opacity(0.12),
                    color.opacity(0.06),
                    Color.clear
                ],
                center: .center,
                startRadius: 40,
                endRadius: 200
            )
        )
        .frame(width: 400, height: 400)
        .position(x: centerX, y: centerY)
        .blur(radius: 15)
        .animation(.easeInOut(duration: 1.0), value: color)
}
```

## 📝 Wichtige Validierungen

### Nach jeder Implementierung prüfen:

1. **App startet ohne Crash**
2. **Sample-Daten werden erstellt** (beim ersten Start)
3. **Navigation funktioniert** (Swipe hoch/runter/links/rechts)
4. **Projektverwaltung öffnet** (Menu Button)
5. **Projekte können erstellt werden**
6. **Kategorien können erstellt werden**
7. **Sortierung funktioniert** (Long Press + Drag)
8. **Daten bleiben nach App-Neustart** erhalten

### Debug-Tipps:

```swift
// In TwoDimensionalPickerView für Debugging:
.onAppear {
    print("Projects count: \(sortedProjects.count)")
    print("Selected project: \(selectedProject?.name ?? "none")")
    print("Selected category: \(selectedCategory?.name ?? "none")")
}
```

## 🚨 Häufige Fehlerquellen

1. **Vergessen `refreshTrigger.toggle()` nach DataManager-Operationen**
2. **UUID vs Int Verwechslung** in Selections
3. **Relationships nicht beide Seiten setzen** im DataManager
4. **Environment DataManager nicht weitergegeben** in Navigation
5. **ModelContainer in Previews vergessen**

## 🎯 Erfolgskriterien

✅ Alle Views verwenden `@Environment(\.dataManager)`  
✅ Keine `@Binding var projects` mehr vorhanden  
✅ Navigation funktioniert mit UUIDs statt Indices  
✅ Sortierung persistent in Datenbank  
✅ App startet mit Sample-Daten  
✅ Daten überleben App-Neustart  
✅ CRUD-Operationen funktionieren vollständig  
✅ Alle Previews kompilieren  

## 🔄 Implementierungsreihenfolge

1. **ZUERST:** TwoDimensionalPickerView komplett neu schreiben
2. **DANN:** MenuView Parameter entfernen
3. **DANACH:** ProjectManagementView auf DataManager umstellen
4. **ANSCHLIESSEND:** Edit Views anpassen
5. **ZULETZT:** ContentView finalisieren und testen

Diese Reihenfolge ist wichtig, da die Views aufeinander aufbauen!