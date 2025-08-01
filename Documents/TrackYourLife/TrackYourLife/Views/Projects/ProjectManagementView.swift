import SwiftUI

struct ProjectManagementView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dataManager) private var dataManager: DataManager?
    @Environment(\.colorScheme) private var colorScheme // 🔄 AUTO DETECTION
    
    @State private var showingAddProject = false
    @State private var selectedProject: Project? = nil
    @State private var refreshTrigger = false
    @State private var editingProject: Project? = nil
    @State private var deletingProject: Project? = nil
    @State private var showingDeleteAlert = false
    @State private var projects: [Project] = []
    
    // Drag & Drop State
    @State private var draggedProject: Project? = nil
    @State private var isLongPressing = false
    @State private var isDragging = false
    @State private var dragOffset: CGSize = .zero
    @State private var dropTargetIndex: Int? = nil
    
    // Adaptive Colors basierend auf Color Scheme
    private var colors: AdaptiveColors {
        AdaptiveColors(colorScheme)
    }
    
    var sortedProjects: [Project] {
        projects
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // ADAPTIVE Background
                colors.background.ignoresSafeArea(.all)
                
                VStack(spacing: 0) {
                    headerSection
                    
                    if sortedProjects.isEmpty {
                        emptyStateView
                    } else {
                        projectsList
                    }
                    
                    // Bottom Navigation
                    bottomNavigation
                }
            }
            .navigationBarHidden(true)
            .navigationDestination(item: $selectedProject) { project in
                ProjectDetailView(project: project)
            }
        }
        .onAppear {
            loadProjects()
        }
        .sheet(isPresented: $showingAddProject, onDismiss: {
            // Reload projects when sheet is dismissed
            loadProjects()
        }) {
            ProjectEditView(
                project: nil,
                onSave: { name, color in
                    addProject(name: name, color: color)
                }
            )
        }
        .sheet(item: $editingProject, onDismiss: {
            // Reload projects when sheet is dismissed
            loadProjects()
        }) { project in
            ProjectEditView(
                project: project,
                onSave: { name, color in
                    updateProject(project, name: name, color: color)
                }
            )
        }
        .alert("Projekt löschen", isPresented: $showingDeleteAlert) {
            Button("Abbrechen", role: .cancel) {
                deletingProject = nil
            }
            Button("Löschen", role: .destructive) {
                if let project = deletingProject {
                    deleteProject(project)
                }
                deletingProject = nil
            }
        } message: {
            if let project = deletingProject {
                Text("Möchten Sie '\(project.name)' wirklich löschen? Alle Kategorien werden ebenfalls gelöscht.")
            }
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 25) {
            // Title Section - Centered
            VStack(spacing: 4) {
                Text("PROJEKTE")
                    .font(.system(size: 24, weight: .black, design: .default))
                    .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    .tracking(3.0)
                
                Rectangle()
                    .fill(colors.primaryText) // 🎨 ADAPTIVE
                    .frame(width: 120, height: 2)
            }
            .padding(.top, 60)
            
            // Stats Section
            HStack(spacing: 30) {
                VStack(spacing: 4) {
                    Text("\(sortedProjects.count)")
                        .font(.system(size: 20, weight: .black, design: .default))
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                    
                    Text("PROJEKTE")
                        .font(.system(size: 10, weight: .bold, design: .default))
                        .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                        .tracking(1.5)
                }
                
                Rectangle()
                    .fill(colors.borderColor) // 🎨 ADAPTIVE
                    .frame(width: 1, height: 30)
                
                VStack(spacing: 4) {
                    Text("\(totalCategories)")
                        .font(.system(size: 20, weight: .black, design: .default))
                        .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                    
                    Text("KATEGORIEN")
                        .font(.system(size: 10, weight: .bold, design: .default))
                        .foregroundColor(colors.secondaryText.opacity(0.7)) // 🎨 ADAPTIVE
                        .tracking(1.5)
                }
            }
        }
        .padding(.bottom, 30)
    }
    
    private var totalCategories: Int {
        sortedProjects.reduce(0) { total, project in
            total + (dataManager?.fetchCategories(for: project).count ?? 0)
        }
    }
    
    // MARK: - Empty State
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "folder.badge.plus")
                .font(.system(size: 60))
                .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
            
            Text("Noch keine Projekte")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
            
            Text("Erstellen Sie Ihr erstes Projekt, um mit der Zeiterfassung zu beginnen.")
                .font(.body)
                .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Projects List
    private var projectsList: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(Array(sortedProjects.enumerated()), id: \.element.id) { index, project in
                    projectRow(project: project, index: index)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 100)
        }
    }
    
    // MARK: - Project Row
    private func projectRow(project: Project, index: Int) -> some View {
        let isDraggedItem = draggedProject?.id == project.id
        let isDropTarget = dropTargetIndex == index && draggedProject?.id != project.id
        let categories = dataManager?.fetchCategories(for: project) ?? []
        
        return Button {
            // Navigation zur ProjectDetailView nur wenn nicht gedraggt wird
            if !isDragging {
                selectedProject = project
            }
        } label: {
            HStack(spacing: 20) {
                // Color Indicator - Schmalerer abgerundeter Balken am linken Rand
                RoundedRectangle(cornerRadius: 3)
                    .fill(colorScheme == .dark ? project.color : colors.coverColor(for: project.color))
                    .frame(width: 4, height: 60)
                
                // Project Info
                VStack(alignment: .leading, spacing: 8) {
                    // Project Name
                    Text(project.name)
                        .font(.system(size: 16, weight: .black, design: .default))
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                        .tracking(1.0)
                        .multilineTextAlignment(.leading)
                        .lineLimit(1)
                    
                    // Categories Count - Direkt unter dem Projekttitel
                    Text("\(categories.count) KATEGORIEN")
                        .font(.system(size: 12, weight: .bold, design: .default))
                        .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                        .tracking(1.2)
                }
                
                Spacer()
                
                // Quick Actions - Rechts positioniert wie im Screenshot
                HStack(spacing: 12) {
                    Button {
                        editingProject = project
                    } label: {
                        Image(systemName: "pencil")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(colors.secondaryText) // 🎨 ADAPTIVE
                            .frame(width: 44, height: 44)
                            .background(
                                Circle()
                                    .fill(colors.cardBackground) // 🎨 ADAPTIVE
                                    .stroke(colors.borderColor, lineWidth: 2) // 🎨 ADAPTIVE
                            )
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    Button {
                        deletingProject = project
                        showingDeleteAlert = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.red)
                            .frame(width: 44, height: 44)
                            .background(
                                Circle()
                                    .fill(Color.red.opacity(0.1))
                                    .stroke(Color.red.opacity(0.3), lineWidth: 2)
                            )
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
        }
        .buttonStyle(PlainButtonStyle())
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(colors.cardBackground) // 🎨 ADAPTIVE Card-Hintergrund
                .stroke(colors.borderColor, lineWidth: 2) // 🎨 ADAPTIVE Border
                .shadow(color: colors.shadowColor, radius: 8, x: 0, y: 4) // 🎨 ADAPTIVE Schatten
        )
        .scaleEffect(isDraggedItem ? 1.05 : 1.0)
        .opacity(isDraggedItem ? 0.8 : 1.0)
        .offset(isDraggedItem ? dragOffset : .zero)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: isDraggedItem)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: dragOffset)
        .onLongPressGesture(minimumDuration: 0.5) {
            startDragging(project)
        }
        .gesture(
            isDraggedItem ?
            DragGesture()
                .onChanged { value in
                    dragOffset = value.translation
                    updateDropTarget(for: value.location)
                }
                .onEnded { _ in
                    finishDragging()
                }
            : nil
        )
    }
    
    // MARK: - Bottom Navigation
    private var bottomNavigation: some View {
        VStack(spacing: 0) {
            // Subtle separator
            Rectangle()
                .fill(colors.borderColor) // 🎨 ADAPTIVE
                .frame(height: 1)
            
            HStack(spacing: 12) {
                // Zurück Button - Dismiss
                Button {
                    dismiss()
                } label: {
                    Text("Zurück")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.red.opacity(colorScheme == .dark ? 0.2 : 0.1)) // ADAPTIVE Rot
                                .stroke(Color.red.opacity(colorScheme == .dark ? 0.4 : 0.3), lineWidth: 1)
                        )
                }
                .frame(maxWidth: .infinity)
                
                // Projekt hinzufügen Button
                Button {
                    showingAddProject = true
                } label: {
                    Text("Projekt hinzufügen")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(colors.primaryText) // 🎨 ADAPTIVE
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.green.opacity(colorScheme == .dark ? 0.2 : 0.1)) // ADAPTIVE Grün
                                .stroke(Color.green.opacity(colorScheme == .dark ? 0.4 : 0.3), lineWidth: 1)
                        )
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .background(colors.cardBackground) // 🎨 ADAPTIVE Navigation-Hintergrund
        }
    }
    
    // MARK: - Data Management Functions
    private func loadProjects() {
        guard let dataManager = dataManager else { return }
        projects = dataManager.fetchProjects() // ✅ Korrekte Methode
        refreshTrigger.toggle()
    }
    
    private func addProject(name: String, color: Color) {
        guard let dataManager = dataManager else { return }
        _ = dataManager.addProject(name: name, color: color) // ✅ Korrekte Rückgabe
        loadProjects()
    }
    
    private func updateProject(_ project: Project, name: String, color: Color) {
        guard let dataManager = dataManager else { return }
        dataManager.updateProject(project, name: name, color: color) // ✅ Korrekte Methode
        loadProjects()
    }
    
    private func deleteProject(_ project: Project) {
        guard let dataManager = dataManager else { return }
        dataManager.deleteProject(project) // ✅ Korrekte Methode
        loadProjects()
    }
    
    // MARK: - Drag & Drop Functions
    private func startDragging(_ project: Project) {
        draggedProject = project
        isLongPressing = true
        isDragging = true
    }
    
    private func updateDropTarget(for location: CGPoint) {
        // Implementierung für Drop-Target-Update
        // (vereinfacht für dieses Beispiel)
    }
    
    private func finishDragging() {
        // Drag & Drop Logic hier implementieren
        // (vereinfacht für dieses Beispiel)
        
        // Reset state
        draggedProject = nil
        isLongPressing = false
        isDragging = false
        dragOffset = .zero
        dropTargetIndex = nil
    }
}

#Preview {
    ProjectManagementView()
        .preferredColorScheme(.light)
}
