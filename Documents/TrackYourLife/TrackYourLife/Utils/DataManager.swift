import SwiftUI
import SwiftData
import Foundation

@Observable
class DataManager {
    private var modelContext: ModelContext
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        createSampleDataIfNeeded()
    }
    
    // MARK: - Project Operations
    
    func fetchProjects() -> [Project] {
        let descriptor = FetchDescriptor<Project>(sortBy: [SortDescriptor(\.sortIndex, order: .forward)])
        do {
            return try modelContext.fetch(descriptor)
        } catch {
            print("Error fetching projects: \(error)")
            return []
        }
    }
    
    @discardableResult
    func addProject(name: String, color: Color) -> Project {
        let maxSortIndex = fetchProjects().map { $0.sortIndex }.max() ?? -1
        let project = Project(name: name, color: color, sortIndex: maxSortIndex + 1)
        modelContext.insert(project)
        
        do {
            try modelContext.save()
        } catch {
            print("Error saving project: \(error)")
        }
        
        return project
    }
    
    // NEU: Projekt mit Kategorien erstellen (für ProjectEditView)
    @discardableResult
    func addProjectWithCategories(name: String, color: Color, categories: [(String, Color, TimerFunction)]) -> Project {
        let project = addProject(name: name, color: color)
        
        for (index, categoryData) in categories.enumerated() {
            let category = Category(
                name: categoryData.0,
                color: categoryData.1,
                timerFunction: categoryData.2,
                sortIndex: index
            )
            project.addCategory(category)
        }
        
        do {
            try modelContext.save()
        } catch {
            print("Error saving project with categories: \(error)")
        }
        
        return project
    }
    
    func updateProject(_ project: Project, name: String, color: Color) {
        project.name = name
        project.color = color
        
        do {
            try modelContext.save()
        } catch {
            print("Error updating project: \(error)")
        }
    }
    
    func deleteProject(_ project: Project) {
        modelContext.delete(project)
        
        do {
            try modelContext.save()
        } catch {
            print("Error deleting project: \(error)")
        }
    }
    
    func moveProject(from: Int, to: Int) {
        let projects = fetchProjects()
        guard from < projects.count && to < projects.count && from != to else { return }
        
        // Create a copy of the projects array to avoid modifying while iterating
        var projectsCopy = projects
        
        // Remove the moved project from its current position
        let movedProject = projectsCopy.remove(at: from)
        
        // Insert it at the new position
        projectsCopy.insert(movedProject, at: to)
        
        // Update all sortIndices to match the new order
        for (index, project) in projectsCopy.enumerated() {
            project.sortIndex = index
        }
        
        do {
            try modelContext.save()
        } catch {
            print("Error moving project: \(error)")
        }
    }
    
    // MARK: - Category Operations
    
    func fetchCategories(for project: Project) -> [Category] {
        return project.categories.sorted { $0.sortIndex < $1.sortIndex }
    }
    
    @discardableResult
    func addCategory(to project: Project, name: String, color: Color, timerFunction: TimerFunction) -> Category {
        let maxSortIndex = project.categories.map { $0.sortIndex }.max() ?? -1
        let category = Category(name: name, color: color, timerFunction: timerFunction, sortIndex: maxSortIndex + 1)
        
        project.categories.append(category)
        
        do {
            try modelContext.save()
        } catch {
            print("Error saving category: \(error)")
        }
        
        return category
    }
    
    func updateCategory(_ category: Category, name: String, color: Color, timerFunction: TimerFunction) {
        category.name = name
        category.color = color
        category.timerFunction = timerFunction
        
        do {
            try modelContext.save()
        } catch {
            print("Error updating category: \(error)")
        }
    }
    
    func deleteCategory(_ category: Category) {
        // Find parent project and remove category
        let projects = fetchProjects()
        for project in projects {
            if let index = project.categories.firstIndex(where: { $0.id == category.id }) {
                // GEÄNDERT: Zusätzliche Sicherheitsprüfung - mindestens eine Kategorie muss bleiben
                if project.categories.count > 1 {
                    project.categories.remove(at: index)
                } else {
                    print("Cannot delete last category in project: \(project.name)")
                    return
                }
                break
            }
        }
        
        do {
            try modelContext.save()
        } catch {
            print("Error deleting category: \(error)")
        }
    }
    
    func moveCategory(in project: Project, from: Int, to: Int) {
        let categories = fetchCategories(for: project)
        guard from < categories.count && to < categories.count && from != to else { return }
        
        // Create a copy of the categories array to avoid modifying while iterating
        var categoriesCopy = categories
        
        // Remove the moved category from its current position
        let movedCategory = categoriesCopy.remove(at: from)
        
        // Insert it at the new position
        categoriesCopy.insert(movedCategory, at: to)
        
        // Update all sortIndices to match the new order
        for (index, category) in categoriesCopy.enumerated() {
            category.sortIndex = index
        }
        
        do {
            try modelContext.save()
        } catch {
            print("Error moving category: \(error)")
        }
    }
    
    // MARK: - TimeEntry Operations
    
    func fetchTimeEntries() -> [TimeEntry] {
        let descriptor = FetchDescriptor<TimeEntry>(sortBy: [SortDescriptor(\.startTime, order: .reverse)])
        do {
            return try modelContext.fetch(descriptor)
        } catch {
            print("Error fetching time entries: \(error)")
            return []
        }
    }
    
    func fetchTimeEntries(for categoryId: UUID) -> [TimeEntry] {
        let predicate = #Predicate<TimeEntry> { entry in
            entry.categoryId == categoryId
        }
        let descriptor = FetchDescriptor<TimeEntry>(predicate: predicate, sortBy: [SortDescriptor(\.startTime, order: .reverse)])
        do {
            return try modelContext.fetch(descriptor)
        } catch {
            print("Error fetching time entries for category: \(error)")
            return []
        }
    }
    
    func fetchTodayTimeEntries(for categoryId: UUID) -> [TimeEntry] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? Date()
        
        let predicate = #Predicate<TimeEntry> { entry in
            entry.categoryId == categoryId &&
            entry.startTime >= today &&
            entry.startTime < tomorrow
        }
        let descriptor = FetchDescriptor<TimeEntry>(predicate: predicate, sortBy: [SortDescriptor(\.startTime, order: .reverse)])
        do {
            return try modelContext.fetch(descriptor)
        } catch {
            print("Error fetching today's time entries: \(error)")
            return []
        }
    }
    
    @discardableResult
    func addTimeEntry(projectId: UUID, categoryId: UUID, startTime: Date = Date(), timerFunction: TimerFunction, notes: String? = nil) -> TimeEntry {
        let timeEntry = TimeEntry(projectId: projectId, categoryId: categoryId, startTime: startTime, timerFunction: timerFunction)
        timeEntry.notes = notes
        modelContext.insert(timeEntry)
        
        do {
            try modelContext.save()
        } catch {
            print("Error saving time entry: \(error)")
        }
        
        return timeEntry
    }
    
    func completeTimeEntry(_ timeEntry: TimeEntry, endTime: Date = Date()) {
        timeEntry.endTime = endTime
        timeEntry.calculateDuration()
        
        do {
            try modelContext.save()
        } catch {
            print("Error completing time entry: \(error)")
        }
    }
    
    func updateTimeEntry(_ timeEntry: TimeEntry, duration: TimeInterval) {
        timeEntry.duration = duration
        
        do {
            try modelContext.save()
        } catch {
            print("Error updating time entry: \(error)")
        }
    }
    
    func updateTimeEntry(_ timeEntry: TimeEntry, categoryId: UUID, startTime: Date, duration: TimeInterval, timerFunction: TimerFunction) {
        timeEntry.categoryId = categoryId
        timeEntry.startTime = startTime
        timeEntry.duration = duration
        timeEntry.timerFunction = timerFunction
        
        do {
            try modelContext.save()
        } catch {
            print("Error updating time entry: \(error)")
        }
    }
    
    func deleteTimeEntry(_ timeEntry: TimeEntry) {
        modelContext.delete(timeEntry)
        
        do {
            try modelContext.save()
        } catch {
            print("Error deleting time entry: \(error)")
        }
    }
    
    func getTodayMinutes(for categoryId: UUID) -> Int {
        let todayEntries = fetchTodayTimeEntries(for: categoryId)
        let totalSeconds = todayEntries.reduce(0) { $0 + $1.duration }
        return Int(totalSeconds / 60)
    }
    
    // MARK: - Sample Data
    
    private func createSampleDataIfNeeded() {
        let projects = fetchProjects()
        if projects.isEmpty {
            createSampleData()
        }
    }
    
    private func createSampleData() {
        // Create sample projects with categories
        let project1 = addProject(name: "Sport", color: .blue)
        _ = addCategory(to: project1, name: "Joga", color: .red, timerFunction: .timer)
        _ = addCategory(to: project1, name: "Joggen", color: .orange, timerFunction: .stopwatch)
        _ = addCategory(to: project1, name: "Pause", color: .yellow, timerFunction: .timer)
        
        let project2 = addProject(name: "Arbeit", color: .green)
        _ = addCategory(to: project2, name: "Kommen", color: .cyan, timerFunction: .timeStamp)
        _ = addCategory(to: project2, name: "Pause", color: .mint, timerFunction: .timer)
        _ = addCategory(to: project2, name: "Gehen", color: .teal, timerFunction: .timeStamp)
        
      
        
       
    }
}

// MARK: - SwiftUI Environment
struct DataManagerKey: EnvironmentKey {
    static let defaultValue: DataManager? = nil
}

extension EnvironmentValues {
    var dataManager: DataManager? {
        get { self[DataManagerKey.self] }
        set { self[DataManagerKey.self] = newValue }
    }
}
